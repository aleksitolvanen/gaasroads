# Testing

Headless tests for physics, level generation, and level completability.

**Prerequisites**: Godot 4.6 (the plain build, not mono, if you also want to
export) and Python 3.10+. The commands below assume `godot` on PATH —
substitute the full path to the editor binary. All commands run from the
repo root.

## Test inventory

### 1. Autopilot regression — `tests/test_autopilot.gd`

Simulates the shared `Autopilot` heuristic (`Scripts/autopilot.gd` — the same
code the in-game P-key autopilot runs) against the first two authored levels
of each group, under each group's real gravity/jump physics.

    godot --headless --path . -s tests/test_autopilot.gd

Prints a per-level result and a success rate; exits non-zero below 4/6. This
tests the *autopilot heuristic*, not level completability — a failure here
means the autopilot is weak, not that the level is broken (use the solver for
that).

### 2. Generator constraints — `tests/gen_constraints.gd`

Generates 80 tracks per theme at maximum difficulty settings and
statically verifies the invariants the generator guarantees: climbable steps,
gaps within the run-up/air-time budget, landings at or below takeoff height,
and tunnel bores that are flat, gap-free and enterable without a jump.

    godot --headless --path . -s tests/gen_constraints.gd

Pass: `checked N tracks, 0 violations`. Limits come from
`LevelGenerator.jump_limits()` / `_max_gap_rows()` — the generator's own
formulas — and the ship performance constants (`SHIP_ACCEL`,
`SHIP_MAX_SPEED`, `SHIP_LATERAL_SPEED`) are asserted against `ship.gd`'s
export defaults, so constant drift fails this test instead of hiding.

### 3. Gameplay smokes — `tests/smoke_*.gd`

End-to-end scene tests: build pipeline, GET READY gating, music playback,
endless chunking/cleanup/death-reset, the ship's hull and effects, the level
effects (finish gate, crash, glow key), and that the shader warmup draws
every material each theme shows.

    godot --headless --path . -s tests/smoke_music.gd
    godot --headless --path . -s tests/smoke_dark.gd
    godot --headless --path . -s tests/smoke_endless.gd
    godot --headless --path . -s tests/smoke_menu.gd
    godot --headless --path . -s tests/smoke_ship.gd
    godot --headless --path . -s tests/smoke_warmup.gd
    godot --headless --path . -s tests/smoke_effects.gd

Each prints `... SMOKE OK` on success.

`smoke_menu.gd` opens every menu screen, launches a track, and checks the
layout at 156 window sizes from 360 x 300 to 3840 x 2160 (and nine more at two
pixels per point), with each world chosen and opened, 12 tracks in a world and
the longest status line: no two texts overlap or leave the window, all eight
names show, the chosen row is in view and no text is under its smallest size. It
also checks that only the chosen name moves, that reduced motion holds it still,
and that names are redrawn only once a resize has rested. With
`GameState.touch_active` it repeats the layout checks at 844 x 390 and 390 x 844
points (three pixels per point) and two more sizes, requiring rows 44 points
apart, no key hint and 44-point music and sound buttons, and it taps, drags and
presses the buttons. On touch, a window too short for eight names 44 points
apart scrolls them instead. About 20 seconds. It
writes a throwaway save file, never `completed.cfg`. Headless runs draw nothing,
so look at the menu in a window after changing `Scripts/menu_text.gdshader`.

`smoke_warmup.gd` loads one level of each theme, a generated Worm-theme track
and an endless run, sets off the finish and then the crash effects, and fails
if anything on screen uses a material the GET READY warmup did not draw, or
did not draw within an omni light's reach although one of the level's omni
lights can reach it. A headless run compiles no shaders, so it proves the
list, not the compile: a new effect material also needs one look at a real
browser run with an empty cache.

`smoke_effects.gd` checks where the finish gate stands (4 m past the last
row, centred on that row's tiles, on its top, no collision body, none in
endless), that the gate hit fires at the finish line and not before, that
a crash's effects are gone when the ship resets, also when the wait is
skipped, and its camera shake stays within 0.2 m and 0.35 s, and that G
switches glow at once, shows it in the status line and warms the other glow
state's shaders once, within three frames of the first press.

`smoke_ship.gd` flies a generated Worm-theme track (seed 4, the custom
settings' Worm theme) on autopilot through a twin-bore jump, a
forced crash and the restart, then presses E. It holds the default hull to
its build budget (one mesh instance, at most four surfaces, under 1,000
triangles), requires banking to turn only the drawn hull — never the body or
its collision box — within its roll, yaw and pitch limits, and fails if a
wingtip ribbon ever spans more than its 0.11 s of flight (a streak across a
jump, crash or restart), if a crash leaves the hull in one piece, or if an
older hull banks or carries lights.

### 3a. Lighter web page — `tests/test_web_page.gd`, `tests/test_publish_web.py`

    godot --headless --audio-driver Dummy --path . -s tests/test_web_page.gd
    python tests/test_publish_web.py

The first checks that a session starts with glow off on a touch screen and on
on a computer, and that on the web a landing thud 100 ms after another is
dropped while one 300 ms after plays (the computer keeps every thud). The
second checks that `publish_web.py` refuses a page folder without the song, with
a song that is not an MP3 file, a page that does not load the script or
manifest, or a manifest that opens with browser bars or names an unpublished
icon. The page's own script, the audio player and the 1.5 dots per point cap run
only in a browser; they were checked in Chrome at 844 x 390 points with three
dots per point (see the pull request).

### 3b. Touch controls — `tests/test_touch_controls.gd`

Real touch events on the real ship and Game scene at 844 x 390 points and 3
dots per point: the stick's dead zones and the slanted-push rule, the right
half jumping and holding like Space, several fingers lifting independently,
pause/restart/menu/go-on, the turn-your-phone hint, and speed and timer text of
at least 14 points inside a notch's safe area. Also checks that the keyboard
HUD keeps its old sizes and places.

    godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_touch_controls.gd

Pass: `TOUCH CONTROLS OK`. About 2 seconds of fixed-step time per run.

### 3b2. Cockpit speed needle — `tests/test_cockpit_needle.gd`

Checks that the needle on the cockpit's right dial points lower left at speed 0,
straight up at 15 and lower right at 30.

    godot --headless --audio-driver Dummy --path . -s tests/test_cockpit_needle.gd

Pass: `COCKPIT NEEDLE OK`. The cockpit picture's sources are in `raw/cockpit/`.

### 3c. Full-screen button — `tests/test_screen_mode.gd`

The turned picture an iPhone gets instead of full screen: touches on it land
where they are drawn (stick, jump half), safe-area insets turn with it, and the
button shows only where it can do something. The page script (full screen plus
sideways lock on Android, the quarter turn on iPhone) runs only in a browser:
export the web build, serve it with `serve_web.py` and open it with touch
emulation at 844 x 390 and 390 x 844.

    godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_screen_mode.gd

Pass: `SCREEN MODE OK`. `smoke_menu.gd` also lays the menu out with the button
at six phone sizes.

### 4. Save/session state — `tests/test_save_state.gd`

Save-file round-trip (completions, best-time ordering, custom settings,
endless best) and share-code decode validation (malformed and hostile
codes), against a throwaway save file.

    godot --headless --path . -s tests/test_save_state.gd

Pass: `SAVE STATE OK`, exit code 0.

`tests/test_perf_monitor.gd` stalls one frame and checks that the F3 monitor
reports its real length (`PERF MONITOR OK`).

    godot --headless --path . -s tests/test_perf_monitor.gd

### 5. Reachability solver — `solve_level.py`

Proves whether a level can be completed by searching the full input space
against a Python port of the ship physics. `COMPLETABLE` always comes with a
working input tape and is trustworthy; `LIKELY NOT COMPLETABLE` /
`UNDECIDED` are budget-relative (see caveats).

Simulates **classical mode by default** (the game's default): steering
scales with throttle (25-60% of 15 u/s), locks at takeoff for the whole
jump, and the coyote window is `y < floor+0.4, -2.5 < vy < 0`. In both modes
a jump is also allowed through the whole landing bounce, down to 0.05 below the
landing height (the game's tap buffer and held Space only choose when to press,
so the solver, which presses on any tick, needs neither). Use
`--normal` for the free-steering dev mode. Classical abilities are a
strict subset of normal, so classical-`COMPLETABLE` implies normal too.

    python solve_level.py                          # all Levels/*.txt
    python solve_level.py Levels/nebula_1.txt --budget 120
    python solve_level.py track.txt --theme 2 --tape tape.txt

Flags:

| Flag | Meaning |
|---|---|
| `--theme N` | 0 Cosmic, 1 Nebula, 2 Solar, 3 Dark, 4 Grid, 5 Graveyard, 6 Bloom, 7 Wormhole (default: from filename prefix) |
| `--budget S` | wall-clock seconds per level (default 60; 300 for a level of more than 500 rows) |
| `--k N` | ticks each input is held; 3 = 20 Hz decisions (lower = superhuman precision). Default 3; 15 for a level of more than 500 rows |
| `--stall N` | expansions without frontier progress before giving up (default 400k) |
| `--exploits` | allow the banked air-jump (pre-fix shipped physics; the game now expires it with the coyote window) |
| `--normal` | simulate normal mode (free air steering) instead of classical |
| `--tape F` | write the winning input tape (`W/S` + `A/D` + `J` per line) |
| `--dump-trace F` | write the winning tape's per-entry trajectory (reference for the tape-replay harness) |

Expected: all 26 authored levels report `COMPLETABLE`, and the whole run
takes about four minutes. The 20 levels of up to 428 rows mostly take a few
seconds each; the slowest of them is `bloom_2` at about 30 s.

**Long levels**: the last track of each group is 850 to 975 rows long. A
level of more than 500 rows is searched with a decision every 250 ms and a
300 s budget, the same as `--k 15 --budget 300`; either flag still sets its
own half. At 50 ms decisions and 60 s the search runs out of its limits
before the goal on `solar_6`, `dark_6` and `bloom_3`. A tape found at 15
ticks per input is also a run at 3 ticks, since each of its inputs is five
3-tick inputs in a row. Search times: `nebula_6` about 5 s, `solar_6` 14 s,
`dark_6` 80 s, `grid_2` 5 s, `wreck_3` 2 s and `bloom_3` 55 s.

**Caveats**: routes that need deep movement tech (bounce chains, coyote-delay
jumps) can hide behind millions of states — before trusting a "no" on a
suspicious level, retry with `--stall 5000000 --budget 600`. State bucketing
can in principle cause a false "no", never a false "yes". On a level of more
than 500 rows a "no" is also relative to the coarse default decisions: retry
with `--k 5` or `--k 3` as well.

### 6. Track texture analyzer — `analyze_levels.py`

Quantifies how "eventful" a track is row by row, for tuning the generator
against the extracted SkyRoads roads (`tests/skyroads/`, local only). The
headline metric is the *dull run*: consecutive wide, flat, unfragmented,
unchanged rows — long dull runs are the boring stretches.

    godot --headless --path . -s tests/dump_tracks.gd
    python analyze_levels.py "tests/samples/*.txt" --summary
    python analyze_levels.py "tests/skyroads/road_*.txt" --summary

SkyRoads reference (mean): dullmax ~5.6, dull8% ~4, gap ~8%, frag ~31%,
tun ~16%, w_avg ~3.0 *on a 7-wide grid* (≈4.2 scaled to our 10), ev/row
~0.74. Generator output should sit in that neighbourhood: dullmax under
~10 on every track, dull8% near zero, ev/row 0.55+.

Authored sets are regenerated reproducibly with fixed seeds:

    godot --headless --path . -s tests/regen_levels.gd

then re-verify with the solver (step 5) — every regenerated level must be
`COMPLETABLE`. Originals live in `raw/levels_original/`.

`regen_levels.gd` writes only tracks 1 to 5 of the nebula, solar and dark
sets. Eight levels are drawn by hand and have no seed, so nothing regenerates
them — edit the text files directly and never overwrite them with generator
output:

| File | Track | What it asks of the player |
|---|---|---|
| `Levels/wreck_2.txt` | The Graveyard 2, Dead Reckoning | speed control: a walled bend that punishes full throttle, a choice between a slow trench and a climb, then three gaps between short wrecks that are comfortable at around two thirds speed |
| `Levels/bloom_2.txt` | The Bloom 2, Thistledown | long low-gravity glides whose length is set with the throttle in the air, including two pads that each stand higher than the last and a long drop from the top |
| `Levels/nebula_6.txt` | Nebula Run 6, Cadence | rhythm and direction: held Space jumps on every landing, so the pads set the beat, and the arrow held at takeoff picks the next pad as the pads change sides, climb, sweep across three lanes and run in two broken lines |
| `Levels/solar_6.txt` | Solar Burn 6, Perihelion | height as timing: walls up to eight tiles tall want an early jump, and every drop ends in a bounce to jump from |
| `Levels/dark_6.txt` | Dark Matter 6, Event Horizon | precision: a bore lets through only a ship that is lined up and settled, and a glide of 14 to 22 rows onto a small pod follows it |
| `Levels/grid_2.txt` | The Grid 2, Overclock | speed chosen by the gap: one-tile rails whose spacing, side and height set the speed to fly at |
| `Levels/wreck_3.txt` | The Graveyard 3, Breaker's Yard | short, sharp hops under heavy gravity that keep the speed up: over ribs across the deck and holes in it, up onto hull plates and off them, from beam to beam and across plates at three heights; every section but the last can be flown at full throttle |
| `Levels/bloom_3.txt` | The Bloom 3, Dandelion Clock | two-second glides onto pods four to six rows long, where the throttle in the air picks the landing spot |

The last six are the long levels, each the last track of its group. Each
builds one idea over six to nine sections, has one fork whose two ways both
lead on, and has its shortest landings, four to six rows, in its last
section. Cadence and Breaker's Yard are carried by their jumps: an obstacle
comes only now and then, and nothing makes the player slow down for long.
Those two and Overclock have places to breathe, short bends without a jump
between some of their sections.

After editing one, rerun the solver on it and the tape replay (step 8).

For a long level the tape replay says less. At 15 ticks per input its 50
compared entries span 12.5 s instead of 2.5 s, far enough for the open-loop
drift step 8 describes. It passes on `nebula_6`, `solar_6` and `wreck_3` and
fails on `dark_6`, `grid_2` and `bloom_3`, where the solver's run leans on
moves the game does not repeat without correction, such as riding the
outermost centimetres of a plate's side or stopping to hop at the road's
edge. Those three failures come from the solver's run, not from the level.
When the long levels were added, and again when Cadence, Overclock and
Breaker's Yard were changed, each was flown from the menu to the finish in
the real game by a scripted pilot that corrects speed and line toward a
planned run. That pilot is not part of this repository, so after editing a
long level, play it.

### 7. Adversarial probes — `tests/make_adversarial.py`

Corner-case levels for validating the *solver* (and for documenting what the
movement system really allows):

    python tests/make_adversarial.py
    python solve_level.py tests/adversarial/wall_h4.txt --theme 0 --budget 120

Expected verdicts under current mechanics (theme 0, `--budget 120`).
Classical (default) kills every trick that needed mid-air steering or the
loose normal-mode coyote window; the normal column preserves the old
movement-tech snapshot (run with `--normal`):

| Level | Classical | Normal | Why |
|---|---|---|---|
| wall_h4 | COMPLETABLE | COMPLETABLE | 1.5u step, apex crossing at low speed |
| wall_h5 | COMPLETABLE | COMPLETABLE | 2.0u step: bounce + coyote jump (classical since the full-impact bounce model) |
| gap_20 | LIKELY NOT | LIKELY NOT | 40u gap, beyond all tech in either mode |
| pogo | COMPLETABLE | COMPLETABLE | 1-row pad between gaps, straight bounce chain |
| lateral_ok | COMPLETABLE | COMPLETABLE | committed drift covers it |
| lateral_far | LIKELY NOT | COMPLETABLE | needed lip-bounce double-arc air steering |
| zigzag | COMPLETABLE | COMPLETABLE | corner-to-corner tiles are drivable slowly |
| tunnel_ok | COMPLETABLE | COMPLETABLE | positive control: forced flat tunnel; classical needs `--stall 3000000` |
| tunnel_climb | LIKELY NOT | LIKELY NOT | height step inside a tunnel; no jumping under the roof |
| speed_tight | COMPLETABLE | COMPLETABLE | bounce-touch chaining (classical since the full-impact bounce model) |
| speed_ok | COMPLETABLE | COMPLETABLE | run-up sized for the jump |
| bounce_gate | LIKELY NOT | COMPLETABLE | normal needs `--stall 5000000 --budget 600`; coyote-delay tech |

If a verdict here changes after a mechanics tweak, that is the point — the
table is a movement-tech regression snapshot, not a pass/fail suite.

### 8. Tape replay — `tests/test_tape_replay.gd`

The executable guard on the solver's physics port: feeds a solver-produced
input tape to the real ship (a `J` entry holds Space) and requires the engine trajectory to match the
solver's own predicted trace for the opening 50 entries (runway, first
bounces, first jumps) within a few centimetres. Any rule-level drift between
`solve_level.py` and `ship.gd` — a constant, the coyote window, the bounce
rule — desyncs the trace within a few entries and fails loudly.

    python solve_level.py Levels/nebula_1.txt --tape tests/tapes/nebula_1.tape --dump-trace tests/tapes/nebula_1.ref
    godot --headless --path . -s tests/test_tape_replay.gd -- Levels/nebula_1.txt tests/tapes/nebula_1.tape tests/tapes/nebula_1.ref

Pass: `TAPE REPLAY OK`, exit code 0. The level's group, and so its gravity
and jump, comes from the filename prefix (all eight are known: cosmic,
nebula, solar, dark, grid, wreck, bloom, wormhole). Run at least one level
per group after any physics change (non-default `--k` goes as a fourth
argument; the tape of a level of more than 500 rows holds each input for 15
ticks unless `--k` said otherwise). Full-tape survival is deliberately not
required: engine contact resolution differs from the analytic port by
millimetres per touch, which accumulates into open-loop desync deep into a
level — expected, and not what this guards.

### 9. Jump after landing — `tests/test_jump_window.gd`

Flies the real ship over a flat floor with real key events, in every world: a
tap from 150 ms before touchdown through the whole bounce jumps, an earlier one
does not, and a Space held from anywhere in the air jumps on touchdown. Also: a
Space held since before the run does not jump, a bounce that drops into a gap
gives no jump, and holding Space in normal mode jumps no higher than a tap.

    godot --headless --fixed-fps 60 --path . -s tests/test_jump_window.gd

Pass: `JUMP WINDOW OK`, exit code 0. About half a minute with `--fixed-fps`,
which runs the physics faster than real time.

### 10. Web pack contents — `tests/check_pack.gd`

Lists an exported `.pck` and fails on any path outside the game's folders.
`release-web.ps1` and `publish_web.py` run it before publishing; after a
manual export:

    godot --headless --path . -s tests/check_pack.gd -- Builds/GaasRoads.pck

Pass: `PACK OK`, exit code 0.

## When game mechanics change

The ship physics is intentionally mirrored in several places. Change one,
sync the rest, rerun everything. (The autopilot *heuristic* is not mirrored —
`Scripts/autopilot.gd` is shared by the game and the sim; only the physics
loop around it is.)

| What changed | Update |
|---|---|
| Ship movement (`Scripts/ship.gd`: accel, max/lateral speed, bounce, coyote rule, bounce jump window, jump handling, banked-jump expiry) | accel / max speed / lateral speed live as `LevelGenerator.SHIP_*` consts and `tests/gen_constraints.gd` asserts `ship.gd` matches; `solve_level.py` header constants + `tick()` logic; the sim loop in `tests/test_autopilot.gd` (the autopilot never jumps from a bounce, so the sim has no bounce window) |
| Which Space presses jump (`ship.gd`: tap buffer, held Space) | `tests/test_jump_window.gd`; the tape replay feeder, which holds Space for `J` |
| Classical-mode rules (`ship.gd`: throttle-scaled steering, takeoff lock, classical coyote window) | `in_coyote()` + the classical branches in `solve_level.py::tick()`; the sim in `tests/test_autopilot.gd`; the rail-hop spacing cap in `LevelGenerator._pat_rails()` |
| Per-group gravity/jump | `LevelGenerator.GROUP_GRAVITY` / `GROUP_JUMP_VELOCITY` (single source for game + generator), and the same two arrays in `solve_level.py` |
| Ship collision box (`Scenes/Ship.tscn`) | `HALF_W/HALF_L/HALF_H` in `solve_level.py` |
| Tile size / tunnel arch geometry (`Scripts/game.gd`) | `TUNNEL_OPEN` / `TUNNEL_CEIL` and tile math in `solve_level.py`; `TILE_SIZE`-derived constants in `tests/test_autopilot.gd` and `Scripts/autopilot.gd` |
| Runway prelude (24 rows, cols 2-7, height 1 — `game.gd::_start_track`) | the runway copies in `tests/test_autopilot.gd` and `solve_level.py::load_level` (incl. its `- 24` row offset when reporting) |
| Wormhole twin-bore teleport rule (`game.gd::_portal_swap`; no authored level uses it, only generated Worm-theme tracks) | `solve_level.py::find_portal_swaps` + the crossing-row swap in `tick()`; the twin pattern in `LevelGenerator._pat_tunnel` |
| Generator segment shapes | invariants in `tests/gen_constraints.gd` |

Then, in order:

1. `godot --headless --path . -s tests/gen_constraints.gd` — generator still
   provably fair under the new physics.
2. `python solve_level.py` — all authored levels still completable. If one
   fails, the report names the row where every path dies; fix the level or
   the physics.
3. Tape replay (step 8), one level per group — proves the solver's port
   still matches the engine, not just itself.
4. `python tests/make_adversarial.py` + spot-check the table above — shows
   what the new movement tech allows; update the table.
5. The smokes, for general breakage.

The solver's `tick()` is ~100 lines and is the ground-truth mirror of
`ship.gd::_physics_process` — when in doubt, diff those two side by side.

## Web build

- `python serve_web.py` — serves `Builds/` for a local check of the web export
  (no isolation headers needed; see README).
