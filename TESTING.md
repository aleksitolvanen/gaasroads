# Testing

Headless tests for physics, level generation, and level completability.

**Prerequisites**: Godot 4.6 (the plain build, not mono, if you also want to
export) and Python 3.10+. The commands below assume `godot` on PATH —
substitute the full path to the editor binary. All commands run from the
repo root.

## Test inventory

### 1. Autopilot regression — `tests/test_autopilot.gd`

Simulates the shared `Autopilot` heuristic (`Scripts/autopilot.gd` — the same
code that flies the ship in the scene tests below) against six generated
tracks, two each for Nebula Run, Solar Burn and Dark Matter, under each group's
real gravity/jump physics. The test generates them from fixed seeds, so every
run flies the same six. Players cannot turn the autopilot on: it crashes on
nearly every level in `Levels/`, whose long jumps it does not plan. A test sets
`GameState.autopilot`.

    godot --headless --path . -s tests/test_autopilot.gd

Prints a per-track result and a success rate; exits non-zero below 4/6. This
tests the *autopilot heuristic*, not level completability — a failure here
means the autopilot is weak, not that a level is broken (use the solver for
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
effects (finish gate, crash, glow key, the black hole's distance), and that
the shader warmup draws every material each theme shows.

    godot --headless --path . -s tests/smoke_music.gd
    godot --headless --path . -s tests/smoke_dark.gd
    godot --headless --path . -s tests/smoke_endless.gd
    godot --headless --path . -s tests/smoke_menu.gd
    godot --headless --path . -s tests/smoke_ship.gd
    godot --headless --path . -s tests/smoke_warmup.gd
    godot --headless --path . -s tests/smoke_effects.gd

Each prints `... SMOKE OK` on success.

`smoke_dark.gd` loads Dark Matter's short level: the ship stays frozen behind
GET READY and then flies, and the eight fighters stand at their fixed places
or circle above the ship at their four heights, with lasers in flight.

`smoke_menu.gd` checks the medal discs beside the best times (with the layout
rules on a disc in every row), the targets under GET READY and the medal at the
finish. It opens every menu screen, launches a track, holds Settings to
its four rows and PROCEDURAL to your own track's ten, requires no key hint
under the list of worlds and V and L only while PROCEDURAL is chosen, pastes and
loads (text that is no track says so on its row, a share code and a level's rows
play and the menu returns to that row), runs Endless from the menu and leaves it
by Escape, Q and the pause panel's menu and restart, each saving the distance
and autopilot saving none, switches music,
sounds and glow by their settings rows, keys and touch buttons (the row, the
button and the status line must agree after each), presses every letter key to
check that none leaves classical mode or turns the autopilot on, checks the
controls screen (at the same
window sizes, at two pixels per point and at fifteen phone sizes held both
ways: no overlap, nothing outside the window, no text under its floor; the
closing keys and a finger lifting, that M still works over it, the Settings row
and the saved mark), and checks the
layout at 156 window sizes from 360 x 300 to 3840 x 2160 (and nine more at two
pixels per point), with each world chosen and opened, 12 tracks in a world and
the longest status line: no two texts overlap or leave the window, all eight
names show, the chosen row is in view and no text is under its smallest size. It
also checks that only the chosen name moves, that reduced motion holds it still,
that names are redrawn only once a resize has rested, that the menu's background
covers the window unsquashed at every size and holds still with reduced motion
(it moves otherwise), that it is the blue black hole, and that the controls
screen draws one copy of it. With
`GameState.touch_active` it lays the phone menu out at 18 phone page sizes,
with the game's own levels, once with the full-screen button and once with the
home-screen line: all names share the height, the levels stand on the right in
one column (two for more than five rows), nothing needs scrolling, there is no
Back button and no text is under 12 points. It does the same at seven upright
phone pages from 360 x 560 to 412 x 785, with and without the Sideways button
(title on top, one column of rows, buttons along the bottom), and at the
sideways pictures that button gives, and a tap on it saves the choice. At four
tablet sizes, held both ways, it requires the computer's layout with rows 44
points apart, and it taps and presses the buttons. The upright touch controls
screen must show no keyboard keys. In a square touch window, where lists still
scroll, a
chosen world dragged out of the list must take its description with it and
bring it back, and a list dragged past its first row, with a later one chosen,
must stay there. A phone must show no world
description or finished count, only the endless best over PROCEDURAL. Every
world's description must take
one line at all these sizes, so keep a new one to a few words. A longer text,
which the test puts in itself, must wrap when the menu opens on its world and
when a resize leaves no room for one line. It also starts a level and leaves it
by Escape (at 1280 x 720 and two phone sizes), by the finish gate and by the
touch pause button, and requires the menu to come back with that level chosen in
its world's list, where Up and Down move between the levels at once. About 45
seconds. It writes a throwaway save file, never `completed.cfg`. Headless runs
draw nothing, so look at the menu in a window after changing
`Scripts/menu_text.gdshader`.

`smoke_warmup.gd` loads one level of each theme, a generated Worm-theme track
and an endless run, sets off the finish and then the crash effects, and fails
if anything on screen uses a material the GET READY warmup did not draw, or
did not draw within an omni light's reach although one of the level's omni
lights can reach it. The warmup of Solar Burn must have drawn the shader of the
sun's arches, Dark Matter's those of its ships and black hole, The Grid's those
of its city and eye, The Bloom's those of its plants and butterflies. A headless
run compiles no shaders, so it proves the list, not the compile: a new effect
material also needs one look at a real browser run with an empty cache.

`smoke_effects.gd` checks where the finish gate stands (4 m past the last
row, centred on that row's tiles, on its top, no collision body, none in
endless), that the gate hit fires at the finish line and not before, that
a crash's effects are gone when the ship resets, also when the wait is
skipped, and its camera shake stays within 0.2 m and 0.35 s, and that G
switches glow at once, shows it in the status line and warms the other glow
state's shaders once, within three frames of the first press. In an endless
Dark Matter run it puts the ship past the black hole's place and requires the
hole to keep 900 m ahead.

`smoke_ship.gd` flies a generated Worm-theme track (seed 4, the custom
settings' Worm theme) on autopilot through a twin-bore jump, a forced crash and
the restart, then presses E and ends on the Hammer hull. It holds the default
hull to its build budget (one mesh instance, at most four surfaces, under 1,000
triangles), requires banking to turn only the drawn hull — never the body or
its collision box — within its roll, yaw and pitch limits, and fails if a
wingtip ribbon ever spans more than its 0.11 s of flight (a streak across a
jump, crash or restart), if a crash leaves the hull in one piece, or if an
older hull banks or carries lights. The flame must show the colors agreed for
speeds 12, 21, 24 and 30 (Hammer's side flames stay blue) and be drawn after
the road.

`test_sounds.gd` drops the ship onto a flat track from the heights of a soft,
a normal and a hard landing and checks that each plays a take of its own group,
that no take plays twice in a row and that sounds off silences it. It then
jumps by tap and by held Space: each jump plays one of four takes, none twice in
a row, the bounce after a landing plays none, the landing and the jump both sound
when they start together and sounds off silences the jump. In the menu
it checks a tick for every move of the chosen row by key and tap, none for
opening, Escape, a changed value or a drag, the two notes when a level starts,
and silence with sounds off. It reads the sound players, so nothing need be
heard. About a minute.

    godot --headless --audio-driver Dummy --path . -s tests/test_sounds.gd

Pass: `SOUNDS OK`, exit code 0.

### 3-1. Track tile materials — `tests/test_tile_materials.gd`

Loads the short level of each of the six worlds and checks that every block
is drawn with that world's tile shader (`Scripts/fx/tile_*.gdshader`), that a
block's material carries the block's own height, which the shader draws the
line under a side's top edge from, and that a tunnel's arch keeps its plain
wall material. A generated Worm-theme track must keep its plain tiles.

    godot --headless --audio-driver Dummy --path . -s tests/test_tile_materials.gd

Pass: `TILE MATERIALS OK`, exit code 0. A headless run draws nothing, so after
changing a tile shader look at its world in a window, and check that a block's
edges still stand out against its side and the sky.

### 3-2. Scenery of Nebula Run, Solar Burn, Dark Matter, The Grid and The Bloom — `tests/test_scenery.gd`

Loads every level of the five worlds. In Nebula Run, also in an endless run: the
fire ring 16 degrees left of the road and 600 m from the camera at the start,
late in the track and while the ship warps out at the finish; the lamp shining
from the ring and the sky glowing toward it, all three from
`LevelFx.NEBULA_RING_TOWARD`. In Solar Burn: one node of arches on the
sun, drawn once, at the sun's own centre and sized to its radius, so a level
that moves the sun keeps them on it. In Dark Matter: a fleet every 400 m from
200 m in, on alternate sides, the first on the right (1, 2, 2, 3 and 4 fleets);
each one dreadnought, four cruisers and two collectors, 74 to 96 m from the
road's middle and 2 to 20 m above the road; no ship within 15 m of the road's
edge at any point of its drift; the black hole 900 m behind the finish, its
shadow 10 to 15 % of a 16:9 screen's width at the start and 21 to 36 % at the
finish. In The Grid, also in an endless run: the eye 9.5 degrees left, 8 degrees
up and 900 m from the camera at the start, late in the track and while the ship
warps out, with the sky glowing round it; three or more Tyrell pyramids, right
and left in turn; two or more signs of each other company that a ship comes
within 100 m of, in the first level one of Envydia and of Obstacle, none hidden
by another, a hall, a tower or a pyramid from 200 m on and none within 150 m
before a pyramid; OPEN YOUR AIs sprayed on at least 2, 3, 3, 4 and 5 walls of
the five levels, as clear to see, and the smaller pieces from 120 m on; graffiti
on a company's sign in every level, on the board and past the middle of the
name, and no graffiti anywhere but on a sign or a wall; robots with chips,
graphics cards and server racks, the flying ones 5 m or more apart, through no
sign, and on the left below the camera and never before an OPEN YOUR AIs, the
walking ones never before a sign; nothing over the road lower than 24 m; every
roof that a falling ship can reach below the 10 m under the road where it
crashes; and nothing on the left, where the eye stands, taller than 26 m but the
pyramids and the halls with graffiti, which reach 28.5. In The Bloom: a flower
or mushroom about every 10 m on both sides, of eight kinds, in sixteen strong
colours and the dandelion clock's white; no part of a plant within 6 m of the
road's side, its sway in the wind included; vine arches 190 to 250 m apart that
cross the road 25 m or more above the tallest tile; every stem reaching 62 m
below the road, where the shader has thinned it to nothing; islands,
butterflies, coloured pollen and one flower behind the finish; and no other
mesh, so no floor. Bud's garden is also pinned to its sums as they were before
any garden grew between paths: a change made for a wide level must not move a
ten-column level's plants. In all five worlds only the track and the ship may be
collision bodies.

Blossom is wider than ten columns, and there the garden grows between the paths,
the jumps and both ways of the fork included. The test works the paths out from
the level file and its own list of jumps, and checks that no part of a plant,
its sway included, comes within 3 m of a path anywhere from the path's height to
5 m above it; that every head less than 6 m from a path stays 3 m clear of it
and hangs 5 m or more above it or stands wholly below it; that a ship at full
speed never flies more than two seconds without such a flower beside it; that
one daisy of about 33 m stands in the middle of the fork, its heart 15 m up; and
that vine arches, butterflies and drifting lights keep clear of the paths. After
moving a platform of Blossom, correct the test's `BLOSSOM_JUMPS`.

    godot --headless --audio-driver Dummy --path . -s tests/test_scenery.gd

Pass: `SCENERY OK`, exit code 0. Headless Godot keeps no instance transforms,
so the test reads where the plants stand from `BloomGarden.layout()` and where
The Grid's pyramids, signs, graffiti and robots stand from `GridCity.layout()`,
and holds the scene's MultiMeshes to them by kind and count. It draws nothing:
after changing a scenery mesh or one of `nebula_ring`, `sun_flares`, `hull`,
`black_hole`, `flora`, `flutter` and The Grid's `grid_*.gdshader`, look at the
world in a window, with glow on and off. On The Grid look also on an upright
phone: the eye's name must be readable there and under a computer's window
frame, the four companies must look different from each other, the graffiti must
look sprayed and not lit, and the road ahead must not turn white. After moving
Nebula Run's ring or changing its lamp, look also on an upright phone, where the
ring just fits at the left edge, and check that a raised block's top still
stands out from its side: the lamp lights the tops. The arches' shader moves and
places them: the tallest stays under 30 m, 14 m on the road's side, and none
comes within 35 m of the road.

### 3a. Lighter web page — `tests/test_web_page.gd`, `tests/test_publish_web.py`

    godot --headless --audio-driver Dummy --path . -s tests/test_web_page.gd
    python tests/test_publish_web.py

The first checks that a session starts with glow off on a touch screen and on
on a computer, and that on the web a landing thud 100 ms after another is
dropped while one 300 ms after plays (the computer keeps every thud), and the
same for the jump sound, which a landing on the same tick does not hold back. The
second checks that `publish_web.py` refuses a page folder without the song, with
a song that is not an MP3 file, a page that does not load the script or
manifest, or a manifest that opens with browser bars or names an unpublished
icon, and that a changed page script is published at a new address, which a phone
holding the old script has to fetch. The page's own script, the audio player and the 1.5 dots per point cap run
only in a browser; they were checked in Chrome at 844 x 390 points with three
dots per point (see the pull request).

### 3b. Touch controls — `tests/test_touch_controls.gd`

Real touch events on the real ship and Game scene at 844 x 390 points and 3
dots per point: the stick's dead zones and the slanted-push rule, the right
half jumping and holding like Space, several fingers lifting independently,
pause/restart/menu/go-on, a phone turned mid-level (held fingers let go and the
level goes on), a speed number that asks for
14 points and timer text of at least 14 points inside a notch's safe area. Also
checks the key hints and the timer on the cockpit's dark screen with a
keyboard, also after the window is resized.
On the phone it checks that only the cockpit's bottom shows, unstretched and
above a home bar (also one the page reports late), with the meters on it, the
time in its display, and the stick and JUMP clear of time, lamps and number; a
key press and a 1024 x 768 touch screen bring back the whole cockpit.
Upright, at phone sizes and a 768 x 1024 tablet, it checks the camera, the
cockpit at width / 1080 with a filled home bar, the time on the dark screen, the
discs in the corners and clear of the dials, lamps, number and time (smaller
below 390 points wide), turning mid-level both ways, and the pause panel's
Sideways button, after which a paused camera still follows a turn.

    godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_touch_controls.gd

Pass: `TOUCH CONTROLS OK`. About 2 seconds of fixed-step time per run.

### 3b2. Cockpit speed meters — `tests/test_cockpit_needle.gd`

Checks that the needle on the cockpit's right dial points lower left at speed 0,
straight up at 15 and lower right at 30, stays on the dial's face at every
speed and stretches with the picture. The lamps, number and timer are drawn
only: after moving them, look at the game in a wide, a 4:3 and a sideways phone
window.

    godot --headless --audio-driver Dummy --path . -s tests/test_cockpit_needle.gd

Pass: `COCKPIT NEEDLE OK`. The cockpit picture's sources are in `raw/cockpit/`.

### 3c. Turned picture and full screen — `tests/test_screen_mode.gd`, `tests/test_web_touch.py`

The first checks that touches on the turned picture land where they are drawn
(stick, jump half), that safe-area insets turn with it, when the Sideways and
full-screen buttons and the home-screen line are offered, and that the Sideways
choice is saved.

    godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_screen_mode.gd

Pass: `SCREEN MODE OK`.

The second runs the page script for real. It exports a copy of the game with
`tests/web_probe.gd` added, serves it on this computer and drives Chrome, posing
as a phone, with touch events: the menu's rows, the stick and jump half upright,
turning the phone in mid-level, the safe areas, the pause button, the Sideways
and Upright buttons and the saved choice, that full screen locks no direction, and
PROCEDURAL's Paste and Load with the clipboard granted and refused; then V and
Esc as a computer. It needs Godot's web export templates and Chrome or Chromium
(`$CHROME` or PATH), and takes a few minutes.

    python tests/test_web_touch.py

Pass: `WEB TOUCH OK`. Real full screen is not in it, since headless Chrome has
none; try it on an Android phone.

If a `.gd` test never ends, look at its output for a script error: the script
stops before it can quit. A fresh checkout first needs
`godot --headless --path . --import`.

### 3d. Slippery tiles — `tests/test_slide.gd`

Flies the real ship over a flat floor at full speed. In Nebula Run it must drift
1.35 tiles after the steering key is let go, a jump must keep the sideways speed
the ship really has and a wall must stop the slide. In every other world the
ship must stop sideways on the next tick.

    godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_slide.gd

Pass: `SLIDE OK`, exit code 0.

### 4. Save/session state — `tests/test_save_state.gd`

Save-file round-trip (completions, best-time ordering, custom settings,
endless best, whether the controls screen was seen, the music, sounds and glow
switches) and share-code decode validation (malformed and hostile
codes), against a throwaway save file. A switch never changed must follow its
default, and the game started with music left off must not start the song. It also loads a save written while
records were kept by world number and place in the list: its times must show
under the six long levels by name, nothing may show under any other level, and
its old entries, the removed presets' included, must stay in the file.

    godot --headless --audio-driver Dummy --path . -s tests/test_save_state.gd

Pass: `SAVE STATE OK`, exit code 0.

`tests/test_perf_monitor.gd` stalls one frame and checks that the F3 monitor
reports its real length (`PERF MONITOR OK`).

    godot --headless --path . -s tests/test_perf_monitor.gd

### 4a. Level catalog — `tests/test_level_catalog.gd`

The menu's list and `Levels/` hold the same levels: every listed level has its
file, every file is listed, no two entries share a name to save under, each
world lists as many levels as was asked for (six in Solar Burn, five in every
other), and the worlds stand in the order asked for, Dark Matter first. Every
level also has a `quickest` run no faster than full throttle, and a `par`, where
it has one, no faster than that either, with its medal times in order.

    godot --headless --path . -s tests/test_level_catalog.gd

Pass: `LEVEL CATALOG OK`, exit code 0.

`tests/test_medals.gd` holds the medal times (par x step, rounded up to 0.1 s;
a level without a `par` takes its quickest run x the pace; the pace and steps
are in `Scripts/game_state.gd`) and which best time earns which medal:

    godot --headless --path . -s tests/test_medals.gd

Pass: `MEDALS OK`, exit code 0.

### 4b. Wide levels — `tests/test_wide_level.gd`, `tests/test_solve_wide.py`

A level whose road forks is wider than ten columns. `test_wide_level.gd` loads
Parallax, Blossom and Transit in the game and compares them with their files,
tile for tile: where the ship can land, and what is drawn. The roads of Parallax
and Blossom must take at most 40 meshes each; Transit, ten columns wide, keeps
one for each block. It also checks that the finish gate stands on the last row,
that Solar Burn's star and its light stand 38 m further out over Parallax and
where they always were over Transit, and that a ten-column track with blank
columns on both sides has the same road and bores and the same Wormhole teleport
as without them.

    godot --headless --path . -s tests/test_wide_level.gd

Pass: `WIDE LEVEL OK`, exit code 0.

`test_solve_wide.py` holds the solver to the same: blank columns on both sides
of Aphelion change neither its search nor its tape, and a fork with a hole too
long to jump in its right way fails, although its left way can be flown. About
ten seconds.

    python tests/test_solve_wide.py

Pass: `OK`, exit code 0.

### 5. Reachability solver — `solve_level.py`

Proves whether a level can be completed by searching the full input space
against a Python port of the ship physics. `COMPLETABLE` always comes with a
working input tape and is trustworthy; `LIKELY NOT COMPLETABLE` /
`UNDECIDED` are budget-relative (see caveats).

Simulates **classical mode by default**, the only mode players can use: steering
scales with throttle (25-60% of 15 u/s), locks at takeoff for the whole
jump, and the coyote window is `y < floor+0.4, -2.5 < vy < 0`. In both modes
a jump is also allowed through the whole landing bounce, down to 0.05 below the
landing height (the game's tap buffer and held Space only choose when to press,
so the solver, which presses on any tick, needs neither). Nebula Run's slide is
simulated too (`GROUP_SLIDE`, the same table as `level_generator.gd`). Use
`--normal` for the free-steering mode, which is kept in the code
(`GameState.classical_mode = false`) with no key or setting for it. Classical abilities are a
strict subset of normal, so classical-`COMPLETABLE` implies normal too.

    python solve_level.py                          # all Levels/*.txt
    python solve_level.py Levels/nebula_prelude.txt --budget 120
    python solve_level.py track.txt --theme 2 --tape tape.txt
    python solve_level.py Levels/grid_bootstrap.txt --quickest

Flags:

| Flag | Meaning |
|---|---|
| `--theme N` | 0 Cosmic, 1 Nebula, 2 Solar, 3 Dark, 4 Grid, 5 Graveyard, 6 Bloom, 7 Wormhole (default: from filename prefix) |
| `--budget S` | wall-clock seconds per level (default 60; 300 for a level of more than 400 rows) |
| `--k N` | ticks each input is held; 3 = 20 Hz decisions (lower = superhuman precision). Default 3; for a level of more than 400 rows 15, or 9 in Nebula Run |
| `--stall N` | expansions without frontier progress before giving up (default 400k; 5M for a Nebula Run level of more than 400 rows) |
| `--exploits` | allow the banked air-jump (pre-fix shipped physics; the game now expires it with the coyote window) |
| `--normal` | simulate normal mode (free air steering) instead of classical |
| `--tape F` | write the winning input tape (`W/S` + `A/D` + `J` per line) |
| `--dump-trace F` | write the winning tape's per-entry trajectory (reference for the tape-replay harness) |
| `--quickest` | find the fastest run instead of any run (see below); writes no tape |
| `--way left`, `--way right` | solve only that way of a level whose road forks (default: both, one after the other) |

**Quickest run**: the medal times of a level with no `par` in `GROUPS`
(`Scripts/main_menu.gd`) are worked out from its `quickest`. `--quickest` runs
the plain search (up to 400 s), then drops every state more than L seconds behind full
throttle and bisects L, at most four times (45 s each, 120 s for a level of
more than 400 rows). Lost time cannot be won back at top speed, so the limit
never throws away a faster run. It prints the fastest run found and the
full-throttle time, and for a forked road both ways and the faster one. A step
that runs out of time counts as no run, so a faster run may exist; over all
levels the search takes about two and a half hours one level at a time, and its results
move a little with the computer's speed. `test_solve_quickest.py` holds it to a
flat straight level and to one that forces the ship to slow down:

    python tests/test_solve_quickest.py

**Forked roads**: a solver that may take either way proves only the one it
took. The level file therefore marks the tiles that belong to one way (see
"Adding a level"), and the solver runs once for each way with the other way's
tiles left out. Each run prints its own line and both must say `COMPLETABLE`.
`--tape` and `--dump-trace` write one file, so on such a level they need
`--way`.

Expected: all 31 authored levels report `COMPLETABLE`, Parallax and Blossom once
for each way, and the whole run takes about eleven minutes. The six short
levels, of up to 262 rows, take about three seconds or less each, but
`bloom_bud` about 6 s and `dark_accretion` about 30 s.

**Medium and long levels**: in every group the second track is 445 to 491 rows
long, the third 435 to 500, the fourth 611 to 689 and the last 858 to 975. A
level of more than 400 rows is searched with a decision every 250 ms and a 300
s budget, the same as `--k 15 --budget 300`; either flag still sets its own
half. At 50 ms decisions and 60 s the search runs out of its limits before the
goal on `grid_bitstream` of the medium levels and on `solar_perihelion`,
`dark_event_horizon` and `bloom_dandelion_clock` of the long ones. A tape found
at 15 ticks per input is also a run at 3 ticks, since each of its inputs is
five 3-tick inputs in a row. Nebula Run's ice needs finer decisions: its long
levels are searched every 9 ticks, since at 15 the search finds no way through
Syncopation. Search times there: `nebula_refrain` and `nebula_interlude` about
40 s, `nebula_cadence` and `nebula_syncopation` about 150 s. Search times of the
other second levels: `solar_skip_entry`, `grid_crosstalk` and
`wreck_anchor_chain` up to 4 s, `dark_slingshot` 20 to 25 s and `bloom_tendril`
25 to 35 s. Of the medium levels: `grid_bitstream` and `wreck_salvage` 1 to 5 s,
`dark_photon_ring` 50 s, `solar_transit` 65 s, and `bloom_blossom` 40 s for its
left way and 25 s for its right. Of the long ones: `solar_perihelion` 13 s,
`dark_event_horizon` 90 s, `grid_overclock` 7 s, `wreck_breakers_yard` 2 s and
`bloom_dandelion_clock` 45 s. Of the fourth
levels: `wreck_list_to_port` 1 s, `solar_eclipse` 3
to 7 s, `grid_stack_overflow` 9 to 13 s, `bloom_fairy_ring` 37 to 46 s and
`dark_lagrange_point` 65 to 87 s. `solar_parallax`, as long as a fourth level,
takes 25 s for its left way and 15 s for its right.

**Caveats**: routes that need deep movement tech (bounce chains, coyote-delay
jumps) can hide behind millions of states — before trusting a "no" on a
suspicious level, retry with `--stall 5000000 --budget 600`. State bucketing
can in principle cause a false "no", never a false "yes". On a level of more
than 400 rows a "no" is also relative to the coarse default decisions: retry
with `--k 5` or `--k 3` as well.

### 5a. Straight parts — `straight_level.py`, `tests/test_straight_level.py`

Measures how long a level can be flown at full speed without left or right. It
flies every line of a level, the middle of each column and the seam between
each two, jumping wherever that helps, and prints the longest part one line
gets through; of a forked road, once for each way. It uses the solver's
physics.

    python straight_level.py                        # all Levels/*.txt
    python straight_level.py Levels/grid_overclock.txt --all 7

`--all S` lists every part of `S` seconds or more, and `--limit S` sets the
length that fails. Expected: no level over the limit of 13 s, exit code 0, in
about five seconds. The longest part is 12.9 s, on the right way of Parallax;
the other levels stay within about 12 s.

It finds a line a player could hold, not every trick: a part that only a jump
from the top of a landing bounce joins up is not found.

    python tests/test_straight_level.py

Holds every authored level to the limit, and the measurement itself to
Bootstrap with its bends taken out, which is one straight part from start to
gate, and with a hole too long to jump, which ends the part. Pass: `OK`, exit
code 0.

### 6. Track texture analyzer — `analyze_levels.py`

Quantifies how "eventful" a track is row by row, for tuning the generator
against the extracted SkyRoads roads (`tests/skyroads/`, local only). The
headline metric is the *dull run*: consecutive wide, flat, unfragmented,
unchanged rows — long dull runs are the boring stretches.
It reads ten columns, so its numbers say nothing about a wider level such as
Parallax or Blossom.

    godot --headless --path . -s tests/dump_tracks.gd
    python analyze_levels.py "tests/samples/*.txt" --summary
    python analyze_levels.py "tests/skyroads/road_*.txt" --summary

SkyRoads reference (mean): dullmax ~5.6, dull8% ~4, gap ~8%, frag ~31%,
tun ~16%, w_avg ~3.0 *on a 7-wide grid* (≈4.2 scaled to our 10), ev/row
~0.74. Generator output should sit in that neighbourhood: dullmax under
~10 on every track, dull8% near zero, ev/row 0.55+.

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

    python solve_level.py Levels/nebula_prelude.txt --tape tests/tapes/nebula_prelude.tape --dump-trace tests/tapes/nebula_prelude.ref
    godot --headless --path . -s tests/test_tape_replay.gd -- Levels/nebula_prelude.txt tests/tapes/nebula_prelude.tape tests/tapes/nebula_prelude.ref

Pass: `TAPE REPLAY OK`, exit code 0. The level's group, and so its gravity
and jump, comes from the filename prefix (all eight are known: cosmic,
nebula, solar, dark, grid, wreck, bloom, wormhole). Run at least one level
per group after any physics change (non-default `--k` goes as a fourth
argument; the tape of a level of more than 400 rows holds each input for 15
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

## The authored levels

Thirty-one levels, listed in the menu easiest first. Each world has a short
one, an easy to medium one, a medium one, a medium to hard one and a long one,
and Solar Burn also has Parallax. The roads of Parallax and Blossom fork in a
wide Y. All are drawn by hand and none has a seed, so nothing regenerates them —
edit the text files directly and never overwrite them with generator output.

| File | Track | Rows | What it asks of the player |
|---|---|---|---|
| `Levels/nebula_prelude.txt` | Nebula Run 1, Prelude | 225 | one hop at a time on wide pads that lie to one side and the other: how far a jump carries, a step up, a step aside, then three hops in a row |
| `Levels/nebula_refrain.txt` | Nebula Run 2, Refrain | 464 | one figure of three hops, on, up and down, that comes back seven times with one thing in it changed |
| `Levels/nebula_interlude.txt` | Nebula Run 3, Interlude | 435 | pads that step aside, climb and drop, so no two hops in a row are the same |
| `Levels/nebula_syncopation.txt` | Nebula Run 4, Syncopation | 689 | a beat that swings: a quick hop up and a long hop down, which then change places and change sides |
| `Levels/nebula_cadence.txt` | Nebula Run 5, Cadence | 885 | rhythm and direction: held Space jumps on every landing, so the pads set the beat, and the arrow held at takeoff picks the next pad as the pads change sides, climb, sweep across three lanes and run in two broken lines |
| `Levels/solar_aphelion.txt` | Solar Burn 1, Aphelion | 258 | long, high jumps between bends: an early jump for a wall six tiles tall, and a jump from the top that flies a long way |
| `Levels/solar_skip_entry.txt` | Solar Burn 2, Skip Entry | 491 | a hard landing that bounces the ship on by itself, so one jump carries it over two gaps |
| `Levels/solar_transit.txt` | Solar Burn 3, Transit | 489 | the height of the next top sets how far a jump goes: a high top comes sooner, a low one later. Between two jumps a slalom past posts |
| `Levels/solar_eclipse.txt` | Solar Burn 4, Eclipse | 611 | walls that hide the road behind them: fly over each one and land in its shadow |
| `Levels/solar_parallax.txt` | Solar Burn 5, Parallax | 652 | a choice: the road splits into two ways, up to 92 m from edge to edge, that meet again before the finish. The left way is harder and about 1.8 s faster |
| `Levels/solar_perihelion.txt` | Solar Burn 6, Perihelion | 860 | a slalom of 60 rows without a jump, then height as timing: walls up to eight tiles tall want an early jump, towers stand to one side and the other, and every drop ends in a bounce to jump from |
| `Levels/dark_accretion.txt` | Dark Matter 1, Accretion | 246 | a bore as a doorway one tile wide: line up early, drive through, and it aims the next jump |
| `Levels/dark_slingshot.txt` | Dark Matter 2, Slingshot | 454 | climbs step by step and a leap off the top: the higher the start, the further the fall carries |
| `Levels/dark_photon_ring.txt` | Dark Matter 3, Photon Ring | 500 | a road that weaves between posts, bores that set the line and pods that break a glide in two: aim, float, touch down, float again |
| `Levels/dark_lagrange_point.txt` | Dark Matter 4, Lagrange Point | 667 | two roads, one at each edge, and neither goes all the way: every other glide crosses over |
| `Levels/dark_event_horizon.txt` | Dark Matter 5, Event Horizon | 975 | precision: a bore lets through only a ship that is lined up and settled, and a glide of 14 to 22 rows onto a small pod follows it |
| `Levels/grid_bootstrap.txt` | The Grid 1, Bootstrap | 262 | a lane that bends from one side to the other: stay on it, hop its holes, and try one hop across to the next lane |
| `Levels/grid_crosstalk.txt` | The Grid 2, Crosstalk | 473 | two lanes side by side: hop across before yours ends, while the stretch they share gets shorter |
| `Levels/grid_bitstream.txt` | The Grid 3, Bitstream | 496 | lanes that end and start again on the other side: hold the turn at takeoff and time each jump |
| `Levels/grid_stack_overflow.txt` | The Grid 4, Stack Overflow | 681 | lanes that climb as they swap sides, then one long drop back across |
| `Levels/grid_overclock.txt` | The Grid 5, Overclock | 858 | speed chosen by the gap: one-tile rails whose spacing, side and height set the speed to fly at, and one bend to steer along instead of a jump |
| `Levels/wreck_flotsam.txt` | The Graveyard 1, Flotsam | 225 | loose hull plates at different heights and two ribs across the deck: hop up, hop down, hop over |
| `Levels/wreck_anchor_chain.txt` | The Graveyard 2, Anchor Chain | 457 | links that lie long and thin, then short and wide: the thin ones want aim, the wide ones timing |
| `Levels/wreck_salvage.txt` | The Graveyard 3, Salvage | 477 | ribs to hop, plates to climb and beams that swap sides: read each one on landing and jump again before the speed goes |
| `Levels/wreck_list_to_port.txt` | The Graveyard 4, List to Port | 653 | plates that lie askew: the side the ship leaves from decides how far it has to fly |
| `Levels/wreck_breakers_yard.txt` | The Graveyard 5, Breaker's Yard | 858 | short, sharp hops under heavy gravity that keep the speed up: over ribs across the deck and holes in it, up onto hull plates and off them, from beam to beam and across plates at three heights; every section but the last can be flown at full throttle |
| `Levels/bloom_bud.txt` | The Bloom 1, Bud | 250 | a jump that floats for two seconds: jump early, watch the shadow, and land on a long meadow |
| `Levels/bloom_tendril.txt` | The Bloom 2, Tendril | 445 | vines that curl toward the next leaf: stay in the turn at takeoff and the glide carries on the same way |
| `Levels/bloom_blossom.txt` | The Bloom 3, Blossom | 500 | a way between the big flowers, 62 m from edge to edge: aim each jump far to one side, onto a pod above that comes sooner or one below that comes later, and choose a way around a giant daisy |
| `Levels/bloom_fairy_ring.txt` | The Bloom 4, Fairy Ring | 682 | two ways on from every high cap: roll off and drop to the cap below, or leap over it to the next |
| `Levels/bloom_dandelion_clock.txt` | The Bloom 5, Dandelion Clock | 899 | two-second glides onto pods four to six rows long, where the throttle in the air picks the landing spot |

All thirty-one are mostly jumping, with jumps that differ from one to the next,
places to breathe, and nothing that makes the player slow down for long. None
can be flown straight ahead for long either: the road bends, swings from side
to side or narrows, and a few parts are a slalom without a jump. Step 5a holds
every level to at most 13 s at full speed without steering.

A short level has four or five sections and shows its world's jump on long,
wide landings. Held at full throttle it takes 5 to 13 jumps, none of which
needs a turn held in the air, and its shortest landing is 8 rows. Every
section still has a run when each platform is three rows shorter at both ends.

An easy to medium level, the second in its world, has six sections. It starts
about as easy as the first level and ends about as hard as the third. One or
two sections have no jumps, and every section still has a run with two or
three rows cut from both ends of each platform.

A medium level has five to seven sections. One of them has no jumps, a place
to breathe, and one is a fork whose two ways both lead on. Its shortest
landings are 6 to 8 rows, 12 in Blossom, and every section still has a run with
two or three rows cut from both ends of each platform.

A medium to hard level, the fourth in its world, has seven to nine sections.
It starts about as hard as the third level and goes toward the last. One
section is a fork whose two ways both lead on, and two have no jumps. Every
section still has a run with one to three rows cut from both ends of each
platform, and no section is tighter than the last.

Levels of these two kinds can be flown at full throttle from start to finish.
One way is much harder like that: on the right of Fairy Ring's fork, full
throttle leaves about 0.05 s to press one of the jumps. Easing off there makes
it an ordinary jump.

A long level builds one idea over six to nine sections, has one fork whose two
ways both lead on, and has its shortest landings, four to six rows, in its
last section. Cadence and Breaker's Yard are carried by their jumps: an
obstacle comes only now and then, and nothing makes the player slow down for
long. Those two and Overclock have places to breathe, short bends without a
jump between some of their sections, and Perihelion opens with one.

Parallax starts as one road with two jumps. At row 104 the road splits in front
of a tower nine tiles tall, and the two ways part in long bends without a jump.
They meet again at row 446, and one road with six jumps leads to the gate. The
left way has ten jumps of its own and the right way seven.

Blossom opens with a calm bend and five jumps that swing out to the left, climb
and come back. A slalom of 93 rows without a jump follows, and at the jump from row 293
the road splits around the giant daisy. Both ways have three jumps and are
equally long. They meet at row 367, and one road with another calm bend and
three jumps leads to the gate.

After editing one, rerun the solver on it, the straight-part check (step 5a)
and the tape replay (step 8).

For a level of more than 400 rows the tape replay says less. At 15 ticks per
input its 50 compared entries span 12.5 s instead of 2.5 s, far enough for the
open-loop drift step 8 describes. It passes on all six short levels, on
`solar_transit`, `nebula_cadence` (at its 9 ticks), `grid_overclock`,
`wreck_breakers_yard`, `bloom_dandelion_clock`, `grid_crosstalk`,
`grid_stack_overflow`, `solar_skip_entry`, `solar_eclipse`,
`wreck_list_to_port`, `bloom_tendril`, `bloom_fairy_ring` and both ways of
`solar_parallax` and `bloom_blossom`, and fails on `dark_photon_ring`,
`grid_bitstream`, `wreck_salvage`, `dark_event_horizon`, `solar_perihelion`,
`dark_slingshot`, `dark_lagrange_point` and
`wreck_anchor_chain`, where the solver's run leans on moves the game does not
repeat without correction, such as riding the outermost centimetres of a
plate's side or stopping to hop at the road's edge. Those eight failures come
from the solver's run, not from the level; `dark_photon_ring`,
`wreck_salvage`, `dark_lagrange_point` and
`wreck_anchor_chain` pass with a tape found at `--k 3`, `grid_bitstream` with
one found at `--k 5` and `dark_slingshot` with one found at `--k 12`. It has
not been run on Refrain, Interlude or Syncopation since Nebula Run's tiles
became slippery. When the levels were added, and again when Cadence, Overclock,
Breaker's Yard and Blossom were changed, each was flown to the finish in the
real game by a
scripted pilot that corrects speed and line toward a planned run. That pilot is
not part of this repository, so after editing a level, play it.

### Adding a level

1. Draw `Levels/<prefix>_<id>.txt`, the prefix being the world's: one line for
   each row, first row first, ten columns of two characters each. The first
   character is the height in tiles, `1` to `9`, or `.` for no tile; the
   second is `T` for a tunnel over the tile, else `.`. The game puts a 24-row
   runway before the first row and the finish gate after the last, centred on
   the last row's tiles.

   A road that forks needs more columns: add as many on the left as on the
   right, in every row. The game and the solver count the extra columns and
   keep the middle of the level where the runway is. Mark the tiles that only
   the left way uses with `L` as their second character and those of the right
   way with `R`, and leave the road both ways share unmarked. The game ignores
   the marks and the solver needs them. A marked tile cannot have a tunnel. A
   level has at most one fork of this kind, and its road must be one again
   before the last row, where the finish gate stands.

   Scenery beside a wider level: The Bloom's garden grows around its paths by
   itself (`Scripts/level_paths.gd`), and Solar Burn's star moves out. The other
   worlds still place theirs for ten columns.
2. Add `{"id": "<id>", "name": "<name on screen>"}` to the world's `tracks` in
   `GROUPS` (`Scripts/main_menu.gd`), at its place in play order, easiest
   first. The file and the saved record are both named `<prefix>_<id>`. Pick
   an id no level of that world has had, and never change it afterwards or
   give it to another level: players' records are kept under it. The name on
   screen and the order can change freely.
3. Run the solver on the file. It must say `COMPLETABLE`, and for a road that
   forks it must say so for each way. Run the straight-part check on it (step
   5a): where it can be flown straight for more than 13 s, bend the road or
   move a platform. Then run the tape replay (step 8), for a fork with one tape
   for each way (`--way left`, `--way right`).
4. Run `python solve_level.py Levels/<prefix>_<id>.txt --quickest` and put the
   time in the level's `GROUPS` entry as `"quickest"`. Do the same after any
   change to the level or to how the ship flies: the medal times come from it
   until the level has a `"par"`, the maker's own best time on it as the menu
   shows it. A changed level's `"par"` is set again from the maker's play.
5. Run the catalog test (step 4a). It holds every world to its number of
   levels, so another level in a world also changes `LEVELS` in that test.
6. Play it from the menu to the finish gate, in its own world, and see its
   time on its row afterwards. Play a fork once each way. The solver's
   landings come a tick or two later than the game's, so a jump that clears an
   edge by a hair in the solver can hit it in the game.
7. Add its row to the table above, and correct the counts and row ranges here
   and in `README.md`.

To remove a level, delete its file and its entry, and point the tests that
load it by name at a level that exists (`grep -rn "<prefix>_<id>" tests`);
`smoke_effects.gd` also holds the finish gate of two levels to their last
rows. Its record stays in players' save files, unread.

### Adding a world

A world is a theme number, a file prefix and a look. Share codes carry theme
numbers, so a new world takes the next free number and no number moves.

1. Physics: its gravity and jump strength at its theme number in
   `GROUP_GRAVITY` and `GROUP_JUMP_VELOCITY` (`Scripts/level_generator.gd`),
   the same two values in `GROUP_GRAVITY` and `GROUP_JUMP` of
   `solve_level.py`, how slippery its tiles are (0 for none) in `GROUP_SLIDE`
   of both files, and its prefix in `THEMES` of `solve_level.py` and
   `tests/test_tape_replay.gd`.
2. Look: its sky, scenery, lights and tile colour where `Scripts/game.gd`
   reads `GameState.selected_group`, and its sky and glow in `WORLDS` of
   `Scripts/fx/level_fx.gd`. Its tiles are plain unless it gets a tile shader
   of its own: a `Scripts/fx/tile_<world>.gdshader` named in `TILE_SHADERS`
   and given its colours in `tile_material`, both in `level_fx.gd`.
3. Menu: its entry in `GROUPS` (`Scripts/main_menu.gd`) with name, subtitle,
   colour, prefix, theme, kind `tracks` and its tracks. To offer it to custom
   tracks as well, add it to the Theme row of `CUSTOM_OPTIONS` and
   `CUSTOM_DISPLAY`.
4. Levels: five, each by the checklist above.
5. Tests: its name in `WORLDS` of `tests/test_jump_window.gd` and, at its place
   in the menu, in `WORLDS` of `tests/test_level_catalog.gd`, a case of its own
   in `tests/smoke_warmup.gd`, which loads one level of each theme, and, if it
   has a tile shader, its row in `WORLDS` of `tests/test_tile_materials.gd`.
   `tests/gen_constraints.gd` and the catalog test pick it up from the tables.
6. Run everything under "When game mechanics change" below, then look at the
   menu and one level of the world in a window, and in a browser with an
   empty cache for the shader warmup.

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
