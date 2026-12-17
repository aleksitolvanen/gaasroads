#!/usr/bin/env python3
"""Reachability solver: proves whether a level can be completed.

Ports the ship physics (Scripts/ship.gd) and searches the full input space
with a best-first sweep along the track, deduplicating states into buckets.
A COMPLETABLE verdict comes with a working input tape; NOT COMPLETABLE means
the entire (bucketed) state space drains before the goal, and the report
shows the row where every path dies. Margins are conservative, so
frame-perfect tricks may be rejected - by design.

Simulates CLASSICAL mode by default (the only mode players get): lateral speed
scales with throttle (25%-60% of 15 u/s), steering locks at takeoff for the
whole jump, and the coyote window is y < floor+0.4 with -2.5 < vy < 0. In
both modes the whole landing bounce, down to 0.05 below the landing height,
also allows a jump. Pass
--normal for the free-steering mode, kept in the code but not playable.

Nebula Run's tiles are slippery (GROUP_SLIDE): the sideways speed eases toward
the steering, and a jump locks the speed the ship really has.

A level of more than 400 rows is searched with a decision every 15 ticks
(250 ms; 9 ticks where the road slides) and a 300 s budget unless --k or
--budget says otherwise: at the usual 3 ticks the search of a level that long runs out of its limits before
the goal. A tape found at 15 ticks is also a run at 3, since each of its
inputs is five 3-tick inputs in a row.

--quickest looks for the fastest run instead of any run. A ship cannot win
back time it has lost against full throttle, since it cannot pass the top
speed, so every state more than L seconds behind is dropped: after one plain
run, L is bisected until no run is found or the steps run out. The result is
the fastest run found, not a proof that none is faster.

A level whose road forks marks the tiles only one way uses (see TESTING.md). It
is solved once for each way, with the other way's tiles left out: one run
through the whole level would prove only the way it happened to take.

Usage:
  python solve_level.py                    # all Levels/*.txt
  python solve_level.py Levels/nebula_prelude.txt --budget 120
  python solve_level.py file.txt --theme 2 --tape tape.txt --normal
  python solve_level.py Levels/grid_bootstrap.txt --quickest
"""
import argparse
import bisect
import glob
import heapq
import math
import sys
import time
from collections import deque
from pathlib import Path

DT = 1.0 / 60.0
ACCEL = 12.0
MAX_SPEED = 30.0
LAT_SPEED = 15.0
BOUNCE = 0.45
HALF_W = 0.35        # ship half width
HALF_L = 0.5         # ship half length
HALF_H = 0.15        # ship half height
SNAP = 0.12
WALL_EPS = 0.05
TOUCH = 1e-6         # how far into a face a fall must run to make contact
TUNNEL_OPEN = 0.55   # max |x - tunnel center| to fit through the arch
TUNNEL_CEIL = 1.1

GROUP_GRAVITY = [20.0, 20.0, 12.0, 8.0, 16.0, 24.0, 7.0, 14.0]
GROUP_JUMP = [8.0, 8.0, 10.0, 7.8, 8.5, 9.5, 7.0, 9.0]
# ship.gd's slide: seconds the sideways speed takes to catch up with the
# steering (Nebula Run's ice)
GROUP_SLIDE = [0.0, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
THEMES = {"cosmic": 0, "nebula": 1, "solar": 2, "dark": 3, "grid": 4, "wreck": 5, "bloom": 6, "wormhole": 7}

# A level is at least this many columns wide
STANDARD_COLS = 10

# Search defaults by level length (rows in the file, runway not counted):
# ticks each input is held, wall-clock seconds
LONG_LEVEL_ROWS = 400
DEFAULT_K, DEFAULT_BUDGET = 3, 60.0
LONG_K, LONG_BUDGET = 15, 300.0
# A long level on a slippery road needs finer decisions, and much longer
# without progress before giving up: at 15 ticks Syncopation finds no way
SLIDE_LONG_K, SLIDE_LONG_STALL = 9, 5_000_000
DEFAULT_STALL = 400_000
# --quickest: wall-clock seconds for the first, plain run and for each limited
# one (a long level or a shorter one), limited runs at most, and how close in
# seconds the limit is bisected
PLAIN_BUDGET = 400.0
QUICK_LONG_BUDGET, QUICK_BUDGET = 120.0, 45.0
QUICK_STEPS = 4
QUICK_RESOLUTION = 0.1

# thr, lat, jump
INPUTS = [(t, l, j) for t in (1, 0, -1) for l in (0, -1, 1) for j in (False, True)]


def load_level(path, way=None):
    """Rows of tile tops and of tunnel flags, the game's runway in front.

    way is "left" or "right": the tiles marked as the other way's are left out."""
    tops, tun = [], []
    lines = Path(path).read_text().splitlines()
    ncols = max([STANDARD_COLS] + [len(line.rstrip()) // 2 for line in lines])
    left = left_cols(ncols)
    other = {"left": "R", "right": "L"}.get(way)
    runway = [0.5 if 2 <= c - left <= 7 else 0.0 for c in range(ncols)]
    for _ in range(24):
        tops.append(runway)
        tun.append([False] * ncols)
    for line in lines:
        if not line.strip():
            continue
        row, trow = [0.0] * ncols, [False] * ncols
        for ci in range(0, min(len(line), 2 * ncols), 2):
            ch = line[ci]
            mark = line[ci + 1] if ci + 1 < len(line) else "."
            if "1" <= ch <= "9" and mark != other:
                row[ci // 2] = int(ch) * 0.5
            if mark in "Tt":
                trow[ci // 2] = True
        tops.append(row)
        tun.append(trow)
    return tops, tun


def left_cols(ncols):
    """Columns left of the standard ten: a wider level grows to both sides and
    keeps its middle at x = 9 (game.gd::_start_track)."""
    return (ncols - STANDARD_COLS) // 2


def ways_of(path):
    """The ways of a level whose road forks, from the marks on its tiles."""
    marks = {ch for line in Path(path).read_text().splitlines() for ch in line[1::2]}
    return [way for way, mark in (("left", "L"), ("right", "R")) if mark in marks]


def find_portal_swaps(tops, tun):
    """Wormhole twin bores: rows where exactly two tunnel runs both BEGIN.

    Entering either run teleports the ship laterally into the other
    (game.gd::_portal_swap). Returns {row: ((c0, c1, dx), (c0, c1, dx))}
    with dx in world units."""
    swaps = {}
    for r in range(len(tops)):
        runs = []
        c = 0
        while c < len(tun[r]):
            if tun[r][c]:
                start = c
                while c < len(tun[r]) and tun[r][c]:
                    c += 1
                entry = all(r == 0 or not tun[r - 1][cc] for cc in range(start, c))
                runs.append((start, c - 1, entry))
            else:
                c += 1
        if len(runs) == 2 and runs[0][2] and runs[1][2]:
            ca = (runs[0][0] + runs[0][1]) * 1.0
            cb = (runs[1][0] + runs[1][1]) * 1.0
            swaps[r] = (
                (runs[0][0], runs[0][1], cb - ca),
                (runs[1][0], runs[1][1], ca - cb),
            )
    return swaps


def solve(tops, tun, grav, jump_v, budget_s, k=3, max_states=4_000_000, strict=True, stall_limit=400_000, classical=True, trace_path=None, portal_swaps=None, slide=0.0, max_lag=None):
    """Verdict, distance reached, states searched and the winning tape.

    With max_lag, states more than that many seconds behind full throttle are
    dropped, and a completable run returns its time on the game's clock at the
    finish line in place of the distance."""
    # share of the way to the steered sideways speed the ship gets each tick
    grip = 1.0 - math.exp(-DT / slide) if slide > 0.0 else 1.0
    rows = len(tops)
    goal_u = (rows - 1) * 2.0
    ncols = len(tops[0])
    # x of the first column's middle; a row of ten starts at x = 0
    x0 = -2.0 * left_cols(ncols)

    def in_coyote(y, vy, lfy):
        if classical:
            return y < lfy + 0.4 and -2.5 < vy < 0.0
        return y < lfy + 0.55 and vy > -2.5

    def in_bounce(y, lfy, bn):
        return bn and y > lfy - 0.05

    def cols_at(x):
        c0 = int(math.floor((x - x0 - HALF_W + 1.0) / 2.0))
        c1 = int(math.floor((x - x0 + HALF_W + 1.0) / 2.0))
        return max(0, c0), min(ncols - 1, c1)

    def rows_at(u):
        r0 = int(math.floor((u - HALF_L + 1.0) / 2.0))
        r1 = int(math.floor((u + HALF_L + 1.0) / 2.0))
        return max(0, r0), min(rows - 1, r1)

    def bucket(s):
        u, x, y, vy, spd, cj, lfy, ja, lv, bn, vx = s
        ub = int(u * 2)
        xb = int(x * 2)
        sb = int(spd)
        bottom = y - HALF_H
        r0, r1 = rows_at(u)
        c0, c1 = cols_at(x)
        grounded = vy == 0.0 and any(
            abs(tops[r][c] - bottom) <= SNAP and tops[r][c] > 0.0
            for r in range(r0, r1 + 1) for c in range(c0, c1 + 1)
        )
        if grounded:
            return (1, ub, xb, sb, int(vx + 10.5) if slide else 0)
        latb = int((lv + 16.0) * 2) if ja else -1
        return (0, ub, xb, int((y + 11.0) * 2.5), int((vy + 31.0) / 1.5), sb, cj, int(lfy * 2), latb, bn,
                int(vx + 10.5) if slide and not ja else 0)

    def tick(s, thr, lat, jmp):
        # returns (state, dead, done)
        u, x, y, vy, spd, cj, lfy, ja, lv, bn, vx = s
        spd = min(MAX_SPEED, max(0.0, spd + thr * ACCEL * DT))
        # lateral velocity resolves before floor/jump logic, like the game:
        # classical scales steering with throttle and rides the locked value
        # while jump-airborne
        if classical:
            eff = lat * LAT_SPEED * (0.25 + 0.35 * spd / MAX_SPEED)
            latv = lv if ja else vx + (eff - vx) * grip if slide else eff
        else:
            eff = lat * LAT_SPEED
            latv = eff
        vx = latv
        bottom = y - HALF_H

        # support under current position; the full SNAP window mirrors the
        # game's floor snap, which only acts while GROUNDED (vy == 0 here).
        # Airborne motion is ballistic until real contact - the crossing
        # branch below stops the fall a hair inside the face - or bounces fire
        # a tick early and hop landings snap down from the apex. A move that
        # ends exactly on the face is not contact in the engine either: Solar's
        # and others' jump arcs end there, and the game lands a tick later
        snap_w = SNAP if vy == 0.0 else -TOUCH
        r0, r1 = rows_at(u)
        c0, c1 = cols_at(x)
        top = -1.0
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                t = tops[r][c]
                if t > 0.0 and bottom - snap_w <= t <= bottom + WALL_EPS and t > top:
                    top = t
        onf = top >= 0.0 and vy <= 0.0
        if onf:
            y = top + HALF_H
            lfy = y
            # Landing impacts bounce, exactly like ship.gd's floor branch
            # (the crossing tick below only stops the fall; the response
            # lands here on the next tick, mirroring move_and_slide)
            if vy < -1.0:
                vy = -vy * BOUNCE
                bn = True
            else:
                vy = 0.0
                bn = False
            cj = True
            ja = False
        else:
            vy -= grav * DT
            # ship.gd expires the banked jump with the coyote window; strict
            # mode (default) mirrors that. --exploits models the pre-fix
            # physics that banked one free air-jump forever.
            if strict and cj and not (in_coyote(y, vy, lfy) or in_bounce(y, lfy, bn)):
                cj = False

        in_tunnel = any(tun[r][c] for r in range(r0, r1 + 1) for c in range(c0, c1 + 1))
        # vy guard: no re-fire while still ascending from the previous jump;
        # the rise of a landing bounce is open, as in ship.gd
        bouncing = in_bounce(y, lfy, bn)
        if jmp and not in_tunnel and (vy <= 0.5 or bouncing) and (cj or onf or bouncing or in_coyote(y, vy, lfy)):
            vy = jump_v
            bn = False
            cj = False
            onf = False
            if classical:
                # ground takeoffs already moved with eff this frame; a
                # coyote re-jump keeps riding the old lock until next tick
                ja = True
                lv = vx if slide else eff

        nx = x + latv * DT
        ny = y + vy * DT
        nu = u + spd * DT
        nbottom = ny - HALF_H

        # lateral walls at current rows
        nc0, nc1 = cols_at(nx)
        for r in range(r0, r1 + 1):
            for c in range(nc0, nc1 + 1):
                if (c < c0 or c > c1) and tops[r][c] > bottom + WALL_EPS:
                    nx = x  # blocked sideways
                    vx = 0.0
                    nc0, nc1 = c0, c1
                    break

        # forward walls / tunnel arches on newly entered rows; judge by the
        # ship's height at the moment its front crosses the row's face, so a
        # descent onto a plateau counts as landing while a mid-tick rise
        # can't cheat over a wall
        nr0, nr1 = rows_at(nu)
        for r in range(r1 + 1, nr1 + 1):
            # wormhole twin bores: crossing into an entry row of a bore
            # pair teleports the ship laterally into the partner bore
            if portal_swaps and r in portal_swaps:
                for c0, c1, pdx in portal_swaps[r]:
                    if c0 * 2.0 - 1.0 <= nx - x0 <= c1 * 2.0 + 1.0:
                        nx += pdx
                        nc0, nc1 = cols_at(nx)
                        break
            f = 0.0
            if nu > u:
                f = max(0.0, min(1.0, (2.0 * r - 1.0 - (u + HALF_L)) / (nu - u)))
            cross_bottom = bottom + f * (nbottom - bottom) - 0.02
            blocked = False
            fatal_speed = 5.0
            for c in range(nc0, nc1 + 1):
                t = tops[r][c]
                if tun[r][c] and t > 0.0:
                    fatal_speed = 8.0
                    misaligned = abs(nx - x0 - c * 2.0) > TUNNEL_OPEN
                    if nbottom > t + WALL_EPS or misaligned or vy > 0.5:
                        blocked = True  # arch face, roof span, or bad approach
                elif t > cross_bottom + WALL_EPS:
                    blocked = True
            if blocked:
                if spd > fatal_speed:
                    return None, True, False
                # epsilon keeps the wall row out of next tick's overlap set
                nu = min(nu, 2.0 * r - 1.0 - HALF_L - 0.01)
                nr0, nr1 = rows_at(nu)
                break

        # tunnel ceiling
        if vy > 0.0:
            for r in range(nr0, nr1 + 1):
                for c in range(nc0, nc1 + 1):
                    if tun[r][c] and tops[r][c] > 0.0:
                        cap = tops[r][c] + TUNNEL_CEIL - HALF_H
                        if ny > cap:
                            ny = cap
                            vy = 0.0

        # landing: contact just stops the fall at the floor face - the
        # bounce/at-rest response, can_jump and steering unlock all happen
        # on the NEXT tick's floor branch above, the same two-frame split
        # the game has (move_and_slide stops, next _physics_process reacts)
        if vy < 0.0:
            land = -1.0
            for r in range(nr0, nr1 + 1):
                for c in range(nc0, nc1 + 1):
                    t = tops[r][c]
                    if t > 0.0 and ny - HALF_H <= t - TOUCH and t <= bottom + WALL_EPS and t > land:
                        land = t
            if land >= 0.0:
                ny = land + HALF_H - 2 * TOUCH

        # Below every possible floor top (min 0.5) minus snap: can never land
        if vy < 0.0 and ny - HALF_H < 0.5 - SNAP:
            return None, True, False
        if nu >= goal_u:
            return (nu, nx, ny, vy, spd, cj, lfy, ja, lv, bn, vx), False, True
        return (nu, nx, ny, vy, spd, cj, lfy, ja, lv, bn, vx), False, False

    # where full throttle would have the ship after each tick
    reach, speed = [0.0], 12.0
    while reach[-1] < goal_u + 5.0:
        speed = min(MAX_SPEED, speed + ACCEL * DT)
        reach.append(reach[-1] + speed * DT)

    def full_throttle_time(u):
        n = bisect.bisect_left(reach, u)
        if n == 0:
            return 0.0
        return (n - 1 + (u - reach[n - 1]) / (reach[n] - reach[n - 1])) * DT

    start = (0.0, 9.0, 1.0, 0.0, 12.0, True, 1.0, False, 0.0, False, 0.0)
    sb = bucket(start)
    visited = {sb}
    expanded = set()
    parents = {}
    heap = [(-0.0, 0, sb, start)]
    fifo = deque([(sb, start, 0)])
    best_u = 0.0
    states = 0
    stall = 0
    t0 = time.monotonic()

    while heap or fifo:
        if states % 2048 == 0 and time.monotonic() - t0 > budget_s:
            return "UNDECIDED", best_u, states, None
        if states > max_states:
            return "UNDECIDED", best_u, states, None
        if stall > stall_limit:
            return "LIKELY NOT COMPLETABLE", best_u, states, None
        # Mostly greedy by progress, but every 8th expansion is FIFO so early
        # branch points can't be starved by a hopeless far-ahead frontier
        key = None
        if fifo and (states % 8 == 0 or not heap):
            key, s, ticks = fifo.popleft()
        elif heap:
            _, ticks, key, s = heapq.heappop(heap)
        if key in expanded:
            continue
        expanded.add(key)
        states += 1
        # jump input is a no-op unless it can actually fire
        bouncing = in_bounce(s[2], s[6], s[9])
        can_fire = (s[3] <= 0.5 or bouncing) and (s[5] or bouncing or in_coyote(s[2], s[3], s[6]))
        for idx, (thr, lat, jmp) in enumerate(INPUTS):
            if jmp and not can_fire:
                continue
            cur = s
            dead = done = False
            spent = ticks
            for _ in range(k):
                cur, dead, done = tick(cur, thr, lat, jmp)
                spent += 1
                if dead or done:
                    break
            if dead:
                continue
            if max_lag is not None:
                if done:
                    # the finish line is 5 m past the last row
                    finish = spent * DT + (goal_u + 5.0 - cur[0]) / max(cur[4], 1e-6)
                    if finish - full_throttle_time(goal_u + 5.0) > max_lag:
                        continue
                elif spent * DT - full_throttle_time(cur[0]) > max_lag:
                    continue
            nkey = bucket(cur)
            if not done and nkey in visited:
                continue
            visited.add(nkey)
            parents[nkey] = (key, idx)
            if cur[0] > best_u:
                best_u = cur[0]
                stall = 0
            else:
                stall += 1
            if done:
                tape = []
                walk = nkey
                while walk != sb:
                    walk, i = parents[walk]
                    tape.append(i)
                tape.reverse()
                if trace_path:
                    # Re-run the winning tape through tick() and dump the
                    # per-entry trajectory - reference data for the engine
                    # replay harness (tests/test_tape_replay.gd)
                    lines = []
                    ts = start
                    for ei, ti in enumerate(tape):
                        lines.append("%d %.3f %.3f %.3f %.3f %.3f"
                                     % (ei, -ts[0], ts[1], ts[2], ts[3], ts[4]))
                        thr, lat, jmp = INPUTS[ti]
                        for _ in range(k):
                            ts, tdead, tdone = tick(ts, thr, lat, jmp)
                            if ts is None or tdone:
                                break
                        if ts is None:
                            break
                    Path(trace_path).write_text("\n".join(lines) + "\n")
                return "COMPLETABLE", cur[0] if max_lag is None else finish, states, tape
            heapq.heappush(heap, (-cur[0], ticks + k, nkey, cur))
            fifo.append((nkey, cur, ticks + k))

    return "NOT COMPLETABLE", best_u, states, None


def full_throttle(tops):
    """Seconds to the finish line at full throttle all the way: 1.5 s from 12
    to 30 m/s, then top speed to 5 m past the last row. No run is faster."""
    rows = len(tops) - 24
    return 1.5 + (2.0 * rows + 19.5) / MAX_SPEED


def quickest(f, theme, way, args):
    """The fastest run found of a level, or one way of it, in seconds, or None."""
    tops, tun = load_level(f, way)
    long_level = len(tops) - 24 > LONG_LEVEL_ROWS
    slide = GROUP_SLIDE[theme]
    k = args.k if args.k is not None else (
        (SLIDE_LONG_K if slide else LONG_K) if long_level else DEFAULT_K)
    stall = args.stall if args.stall is not None else (
        SLIDE_LONG_STALL if long_level and slide else DEFAULT_STALL)
    budget = args.budget if args.budget is not None else (QUICK_LONG_BUDGET if long_level else QUICK_BUDGET)
    swaps = find_portal_swaps(tops, tun) if theme == 7 else None

    def search(max_lag, seconds):
        return solve(tops, tun, GROUP_GRAVITY[theme], GROUP_JUMP[theme], seconds, k,
                     strict=not args.exploits, stall_limit=stall, classical=not args.normal,
                     portal_swaps=swaps, slide=slide, max_lag=max_lag)

    name = Path(f).name + (f" {way} way" if way else "")
    floor = full_throttle(tops)
    t0 = time.monotonic()
    # the plain search, as its limit drops nothing
    verdict, best, _, _ = search(math.inf, args.budget if args.budget is not None else PLAIN_BUDGET)
    if verdict != "COMPLETABLE":
        print(f"{name:<30} theme={theme} {verdict}: no run to shorten")
        return None
    none_below = 0.0  # lost seconds within which no run was found
    for _ in range(QUICK_STEPS):
        if best - floor - none_below <= QUICK_RESOLUTION:
            break
        limit = (none_below + best - floor) / 2.0
        verdict, found, _, _ = search(limit, budget)
        if verdict == "COMPLETABLE":
            best = min(best, found)
        else:
            none_below = limit
    print(f"{name:<30} theme={theme} quickest {best:.2f}s  full throttle {floor:.2f}s  "
          f"searched {time.monotonic() - t0:.0f}s")
    return best


def report(f, theme, way, args):
    """Solve a level, or one way of it, and print the verdict. True if completable."""
    tops, tun = load_level(f, way)
    long_level = len(tops) - 24 > LONG_LEVEL_ROWS
    long_k = SLIDE_LONG_K if GROUP_SLIDE[theme] else LONG_K
    k = args.k if args.k is not None else (long_k if long_level else DEFAULT_K)
    stall = args.stall if args.stall is not None else (
        SLIDE_LONG_STALL if long_level and GROUP_SLIDE[theme] else DEFAULT_STALL)
    budget = args.budget if args.budget is not None else (LONG_BUDGET if long_level else DEFAULT_BUDGET)
    t0 = time.monotonic()
    swaps = find_portal_swaps(tops, tun) if theme == 7 else None
    verdict, u, states, tape = solve(
        tops, tun, GROUP_GRAVITY[theme], GROUP_JUMP[theme], budget,
        k, strict=not args.exploits, stall_limit=stall,
        classical=not args.normal, trace_path=args.dump_trace,
        portal_swaps=swaps, slide=GROUP_SLIDE[theme]
    )
    dt = time.monotonic() - t0
    row = u / 2.0 - 24  # file-relative row reached
    if verdict == "COMPLETABLE":
        extra = f"tape {len(tape)} inputs ({len(tape) * k / 60.0:.1f}s)"
        if args.tape:
            keys = {1: "W", 0: ".", -1: "S"}
            lines = [
                keys[INPUTS[i][0]]
                + {0: ".", -1: "A", 1: "D"}[INPUTS[i][1]]
                + ("J" if INPUTS[i][2] else ".")
                for i in tape
            ]
            Path(args.tape).write_text("\n".join(lines) + "\n")
            extra += f" -> {args.tape}"
    else:
        extra = f"furthest row {row:.0f}"
    mode = "normal" if args.normal else "classical"
    name = Path(f).name + (f" {way} way" if way else "")
    print(f"{name:<30} theme={theme} {mode:<9} {verdict:<16} {dt:6.1f}s {states:>8} states  {extra}")
    return verdict == "COMPLETABLE"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="*")
    ap.add_argument("--theme", type=int, default=None)
    ap.add_argument("--budget", type=float, default=None,
                    help="wall-clock seconds per level (default 60; 300 for a level of more than 400 rows)")
    ap.add_argument("--k", type=int, default=None,
                    help="ticks each input is held (default 3; for a level of more than 400 rows 15, or 9 if it slides)")
    ap.add_argument("--tape", default=None)
    ap.add_argument("--dump-trace", default=None,
                    help="write the winning tape's per-entry trajectory (debug aid for tape replay)")
    ap.add_argument("--exploits", action="store_true",
                    help="allow banked air-jumps (pre-fix shipped physics)")
    ap.add_argument("--normal", action="store_true",
                    help="simulate normal mode (free air steering) instead of classical")
    ap.add_argument("--stall", type=int, default=None,
                    help="expansions without progress before giving up (default 400000; 5000000 for a long slippery level)")
    ap.add_argument("--quickest", action="store_true",
                    help="find the fastest run: the medal times are worked out from it; a forked level takes its faster way")
    ap.add_argument("--way", choices=("left", "right"), default=None,
                    help="solve only this way of a level whose road forks (default: each way, one after the other)")
    args = ap.parse_args()
    if args.quickest and (args.tape or args.dump_trace):
        ap.error("--quickest writes no tape")

    # expand wildcards ourselves - Windows shells pass them through literally
    files = []
    for pat in args.files:
        files.extend(sorted(glob.glob(pat)) or [pat])
    files = files or sorted(str(p) for p in Path("Levels").glob("*.txt"))
    any_fail = False
    for f in files:
        theme = args.theme
        if theme is None:
            theme = THEMES.get(Path(f).stem.split("_")[0], 0)
        try:
            ways = ways_of(f)
        except OSError as e:
            print(f"{Path(f).name:<26} unreadable: {e}", file=sys.stderr)
            any_fail = True
            continue
        if args.way and args.way not in ways:
            print(f"{Path(f).name:<26} has no tiles marked for the {args.way} way", file=sys.stderr)
            any_fail = True
            continue
        if len(ways) > 1 and not args.way and (args.tape or args.dump_trace):
            print(f"{Path(f).name:<26} has two ways: --tape and --dump-trace need --way", file=sys.stderr)
            any_fail = True
            continue
        each = [args.way] if args.way else ways or [None]
        if args.quickest:
            times = [quickest(f, theme, way, args) for way in each]
            any_fail |= None in times
            if len(each) > 1 and None not in times:
                print(f"{Path(f).name:<30} quickest {min(times):.2f}s, the {each[times.index(min(times))]} way")
            continue
        for way in each:
            any_fail |= not report(f, theme, way, args)
    sys.exit(1 if any_fail else 0)


if __name__ == "__main__":
    main()
