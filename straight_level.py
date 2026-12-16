#!/usr/bin/env python3
"""How long can a level be flown without steering?

Flies a ship at full speed along every line of a level - the middle of each
column and the seam between each two - and prints the longest part of the level
that one line gets through without left or right. The ship may jump wherever
there is floor under it, or not at all. Long straight parts are where a player
has nothing to steer for.

A part may start on any floor, since the player may have steered to it. It ends
on the last floor the ship gets to on its line.

The flight is solve_level.py's, along one line and with one simplification: a
jump from within a landing bounce starts from the floor's height, so a straight
part that only a jump from the top of a bounce joins up is not found.

On a level whose road forks, each way is measured with the other way's tiles
left out.

Usage:
  python straight_level.py                             # all Levels/*.txt
  python straight_level.py Levels/grid_overclock.txt --all 7
  python straight_level.py --limit 10

Exits with 1 if a level has a longer straight part than --limit seconds.
"""
import argparse
import glob
import sys
from pathlib import Path

from solve_level import (
    DT, GROUP_GRAVITY, GROUP_JUMP, HALF_L, MAX_SPEED, SNAP, THEMES, TOUCH,
    WALL_EPS, left_cols, load_level, ways_of,
)

# The longest straight part of the authored levels is Parallax's, 12.9 s
DEFAULT_LIMIT = 13.0

RUNWAY = 24                    # rows
ROW = 2.0                      # metres
STEP = MAX_SPEED * DT          # metres flown in a tick
COYOTE_FALL = 2.5              # m/s: a ship falling faster has lost its jump
ENTER_RISE = 0.5               # m/s: a ship rising faster hits a bore's arch


class Line:
    """What a ship on one line of a level meets at each tick of its flight."""

    def __init__(self, tops, tun, cols):
        last = len(tops) - 1
        self.ticks = int(last * ROW / STEP)
        under = [sorted({row[c] for c in cols if row[c] > 0.0}, reverse=True) for row in tops]
        bore = [any(tun[r][c] and row[c] > 0.0 for c in cols) for r, row in enumerate(tops)]
        self.floors, self.bore = [], []
        # the height of a wall the ship's front reaches before the next tick,
        # and the floor of a bore it reaches
        self.wall = [0.0] * (self.ticks + 1)
        self.door = [None] * (self.ticks + 1)
        front = 0
        for t in range(self.ticks + 1):
            r0 = max(0, int((t * STEP - HALF_L + 1.0) // ROW))
            r1 = min(last, int((t * STEP + HALF_L + 1.0) // ROW))
            self.floors.append(sorted(set(under[r0] + under[r1]), reverse=True))
            self.bore.append(bore[r0] or bore[r1])
            if t and r1 != front:
                if bore[r1]:
                    # on a seam the ship runs into the pillar between two arches
                    self.door[t - 1] = under[r1][0] if len(cols) == 1 else -1.0
                elif under[r1]:
                    self.wall[t - 1] = under[r1][0]
            front = r1

    def fly(self, t, bottom, vy, gravity):
        """Where a ship in the air comes down: (tick, floor). The floor is None
        at the end of the level; the answer is None if the ship is lost."""
        while t < self.ticks:
            after = bottom + vy * DT
            if self.door[t] is not None:
                if vy > ENTER_RISE or after > self.door[t] + WALL_EPS:
                    return None
            elif self.wall[t] > bottom + WALL_EPS:
                return None
            t += 1
            if vy < 0.0:
                for top in self.floors[t]:
                    if after <= top - TOUCH and top <= bottom + WALL_EPS:
                        return t, top
                if after < 0.5 - SNAP:
                    return None
            bottom = after
            vy -= gravity * DT
        return t, None

    def moves(self, t, floor, gravity, jump):
        """Where the ship can be next from a floor: (tick, floor, jumps)."""
        if floor in self.floors[t + 1]:
            door = self.door[t]
            if self.wall[t] <= floor + WALL_EPS if door is None else door == floor:
                yield t + 1, floor, 0
        else:
            yield from self.off_the_edge(t + 1, floor, gravity, jump)
        if not self.bore[t]:
            landing = self.fly(t, floor, jump, gravity)
            if landing:
                yield *landing, 1

    def off_the_edge(self, t, bottom, gravity, jump):
        """Past the edge of a floor: fall, or jump in the short time the game still allows it."""
        landing = self.fly(t, bottom, -gravity * DT, gravity)
        if landing:
            yield *landing, 0
        end = landing[0] if landing else self.ticks
        vy = -gravity * DT
        while t < end and vy > -COYOTE_FALL and self.door[t] is None and self.wall[t] <= bottom + WALL_EPS:
            landing = self.fly(t, bottom, jump, gravity)
            if landing:
                yield *landing, 1
            bottom += vy * DT
            vy -= gravity * DT
            t += 1

    def parts(self, gravity, jump):
        """The furthest tick and the jumps on the way there, by starting tick."""
        furthest = {}
        # for each tick the floors the ship can be on, with the earliest start
        reached = [{} for _ in range(self.ticks + 1)]
        for t in range(self.ticks):
            if self.floors[t] and not self.bore[t]:
                reached[t].setdefault(self.floors[t][0], (t, 0))
            for floor, (start, jumps) in reached[t].items():
                furthest[start] = (t, jumps)
                for at, top, jumped in self.moves(t, floor, gravity, jump):
                    if top is None:
                        top = 0.0   # over the finish line in the air
                    known = reached[at].get(top)
                    if known is None or start < known[0]:
                        reached[at][top] = (start, jumps + jumped)
        for start, jumps in reached[self.ticks].values():
            furthest[start] = (self.ticks, jumps)
        return furthest


def straight_parts(tops, tun, gravity, jump):
    """The straight parts of a level, longest first, as (seconds, first row,
    last row, column, jumps). A part inside a longer one is left out."""
    ncols = len(tops[0])
    found = []
    for half in range(2 * ncols - 1):
        line = Line(tops, tun, sorted({half // 2, (half + 1) // 2}))
        for start, (end, jumps) in line.parts(gravity, jump).items():
            rows = [int(tick * STEP / ROW) - RUNWAY for tick in (start, end)]
            found.append(((end - start) * DT, *rows, half / 2.0 - left_cols(ncols), jumps))
    found.sort(key=lambda part: (-part[0], part[1]))
    parts = []
    for part in found:
        if not any(p[1] <= part[1] and part[2] <= p[2] for p in parts):
            parts.append(part)
    return parts


def main():
    ap = argparse.ArgumentParser(description="The longest part of each level that needs no steering")
    ap.add_argument("files", nargs="*", help="level files (default: all Levels/*.txt)")
    ap.add_argument("--all", type=float, metavar="S", help="list every straight part of S seconds or more")
    ap.add_argument("--limit", type=float, default=DEFAULT_LIMIT, metavar="S",
                    help="fail above S seconds (default %(default)g)")
    args = ap.parse_args()
    files = [f for pattern in args.files for f in sorted(glob.glob(pattern)) or [pattern]]
    too_long = False
    for f in files or sorted(glob.glob("Levels/*.txt")):
        name = Path(f).name
        theme = THEMES.get(name.split("_")[0], 0)
        for way in ways_of(f) or [None]:
            parts = straight_parts(*load_level(f, way), GROUP_GRAVITY[theme], GROUP_JUMP[theme])
            too_long |= parts[0][0] > args.limit
            shown = parts[:1] if args.all is None else [p for p in parts if p[0] >= args.all]
            for seconds, first, last, column, jumps in shown:
                print(f"{name + (f' {way} way' if way else ''):<30} {seconds:5.1f} s  rows {first}..{last}"
                      f"  column {column:g}  {jumps} jumps{'  TOO LONG' if seconds > args.limit else ''}")
    sys.exit(1 if too_long else 0)


if __name__ == "__main__":
    main()
