# GaasRoads

A 3D space racing game heavily inspired by [SkyRoads](https://en.wikipedia.org/wiki/SkyRoads_(video_game)) (1993) by BlueMoon Interactive.

This is a test project for recreating a classic game with GenAI (Claude Code).

Built with Godot 4.6 (GDScript, GL Compatibility renderer).

## Play

Web version: https://needlefi.itch.io/gaasroads, also at
https://tolvanen.dev/gaasroads/

## Features

- 31 authored tracks in 6 themed groups (Dark Matter, The Grid, Solar Burn,
  The Graveyard, Nebula Run, The Bloom), five in each, easiest first: a short,
  easy one of 225 to 262 rows, one of 445 to 491 rows that goes from easy to
  medium, a medium one of 435 to 500 rows, one of 611 to 689 rows that goes
  from medium to hard, and a long, hard one of 858 to 975 rows
- Parallax, one more track in Solar Burn: 652 rows whose road splits in a wide
  Y, up to 92 m from edge to edge, with a fast, hard way on the left and an
  easier one on the right, and becomes one road again before the finish
- Blossom, the medium track of The Bloom, is 62 m wide: the ship flies in between
  the big flowers, and the road splits around a giant daisy
- PROCEDURAL, your own track: length up to 1000 rows or Endless, height,
  tunnels, narrow parts, theme, gaps, lane tunnels and sharpness. An endless
  run gets harder as it goes and keeps one best distance; its scenery ends at
  about 2,600 m
- Track sharing: compact paste codes for generated tracks, raw text for the rest,
  pasted or loaded from a file under PROCEDURAL
- ASCII text file-based level design
- Speed control, jumping, lane-based elevation
- The middle flame's color tells the speed: blue up to 12, white near 17, yellow
  at 21, orange at 26 and red at full speed, 30
- Per-group gravity tuning and visual themes
- Nebula Run's tiles are slippery ice: the ship takes 0.3 s to follow the
  steering and drifts about 1.35 tiles after the key is let go at full speed. A
  jump carries the sideways speed the ship really has, so a sideways jump needs
  a short run-up; a wall stops the slide. Two pale frost lines show behind the
  ship while it slides. Every track with the Nebula Run look slides, your own
  from PROCEDURAL included
- Track completion tracking
- Gold, silver and bronze medals on every authored level: the menu shows the one
  your best time earns, GET READY the three times to beat, and the finish what
  you won. The times are worked out from the maker's own best time on the level,
  gold 6% slower than it; on a level the maker has no time for yet, from the
  quickest run a search finds on it
- A finish gate at the end of every track, then a warp takeoff
- Shader-drawn worlds: cloudy star skies, depth haze, a banded nebula ring, a
  sun with a moving surface and corona, embers, fireflies, a fireball crash
- Nebula Run's fire ring stands left of the road and travels with you; its
  light shines on the left tiles and leaves the middle of the road clear
- Small arches of glowing yellow plasma stand on Solar Burn's sun; each takes
  nearly five minutes to rise and sink back
- Dark Matter's warfleets drift beside the road, each a dreadnought with
  blade cruisers and ring-shaped collectors, plated hulls, lit windows and
  burning engines; fighters trade laser fire overhead, and the road runs
  toward a black hole with a fiery disc, 900 m behind the finish
- The Grid's road runs through a dark city of AI datacenters under a red sky:
  halls and towers filled with server racks, stepped pyramids of the Tyrell
  Corporation, and signs of Envydia, Misanthropic and Obstacle, each company in
  letters, colours and light of its own. A movement against them sprays OPEN YOUR
  AIs and an open eye on the halls' walls, and slogans over some of the signs.
  Two-legged robots carry chips, graphics cards and server racks over the roofs,
  up the towers and through the air. Spylantir, a huge red eye, looks down on it
  all from the left and follows the ship
- The Bloom is a garden with no ground: slim flowers and mushrooms in sixteen
  colours rise beside the road from far below and sway, with garden islands,
  vine arches high over the road, butterflies and coloured pollen
- Shader-drawn track tiles in the six worlds: each tile takes its shade, the
  turn of its pattern and its timing from its place on the track, and each
  world's tiles move in their own way, from frost and glints on Nebula Run's
  ice to Solar Burn's sizzling plates
- Optional full-screen glow
- Procedural ship and environment meshes; every effect is built in code

## Controls

The game opens on a controls screen the first time: the keys on a computer, or the stick, the jump half and the pause button at their places on a phone or tablet, held either way. Space, Enter, Esc or Q (a tap on touch) closes it, and that it was seen is kept in the save file. Settings has a Controls row that shows it again.

Settings holds Controls, Music, Sounds and Glow. PROCEDURAL holds the track
settings, "Paste track" and "Load track file". In the browser, Paste reads the
clipboard, or opens a box to paste into where the browser keeps the clipboard
from the page, and Load opens the browser's or phone's own file list; the file
is read on the device and never uploaded.

- Arrow keys or WASD: steer left/right, speed up/down
- Space: jump. A tap up to 150 ms before landing or any time during the
  landing bounce jumps; holding Space jumps again on every landing
- C: share track — V: paste a shared track, L: load a track file, both in the
  menu while PROCEDURAL is the chosen name
- M: music on/off — N: sounds on/off — G: glow on/off. The status line at the
  bottom right shows all three with their keys, and Settings in the menu has a
  row for each: A/D or Enter switches it, or a tap. The save file keeps each one
  as it was last switched
- Glow is on until it is switched, except on a touch screen, where it starts
  off and the Glow button in the menu or the pause panel, or its row in
  Settings, turns it on. Switching it for the first time in a world can pause
  the game for a moment while the browser builds the other set of shaders
- Escape or Q: back to menu, with the level just left chosen in its world's list
- Touch, phone held either way: a stick under the left thumb steers (sideways)
  and gives gas or brake (up or down); the whole right half of the screen
  jumps, and holding it acts as holding Space. The pause button opens resume,
  restart, glow and menu; GO ON skips the wait after a crash. The controls show once
  the screen is touched and hide on a key press.
- On a phone only the bottom of the cockpit is drawn, unstretched: the speed
  lamps, number and dials, and the time (in endless mode the distance). The
  sides and top are left out so that more of the road shows. A tablet held
  sideways and a computer keep the whole cockpit.
- A phone or tablet plays upright or sideways, as it is held. Turning it in a
  level switches the view at once and lets go of held touches; nothing pauses.
  Upright, the camera stands higher and farther back so that about four tiles
  fit beside each other, the cockpit's bottom lies under the stick and JUMP in
  the lower corners, and the time is on its dark screen. Sideways, a phone shows
  the time on a small display of its own.
- While the page is upright, a Sideways button in the menu and the pause panel
  draws the sideways game a quarter turn round, for a phone with rotation lock,
  turned to the left. Upright takes it back, and the save file keeps the choice.
- On a touch screen the menu works by touch. On a phone all eight names stand in
  one list with the chosen world's rows on the right, a tap on a level starts
  it and nothing scrolls. No world description or finished count stands over
  the rows there; PROCEDURAL still shows the endless best. Held upright the
  title is on top, the rows stand in one column and the buttons along the
  bottom. PROCEDURAL has a Start button. A tablet keeps the menu a computer has, with Back, Music, Sound and Glow
  buttons.
- Where the browser can take a page full screen (Android, iPad), a full-screen
  button stands in the menu and in a level's pause panel. It locks no direction,
  so turning the phone switches the view in full screen too. iPhone Safari does
  not offer it to a page, so there the menu says that adding the page to the Home
  Screen hides the browser bars.

## Web build

The Web export preset is single-threaded (`variant/thread_support=false`), so
the page needs no cross-origin isolation headers. A threaded build needs them,
and itch.io's header is not supported by Safari, so the threaded build could
not start there. Effects play as Web Audio samples, which stay low latency
without threads. The song does not: decoded as a sample it took about 250 MB,
so the page plays it from its own file in an audio player instead.

Files in `web/` belong beside the exported page and are not part of the pack:
`GaasRoads.page.js` (the audio player for the song, started at the first key
press or tap, repeating, switched by M or the Music button; `navigator.audioSession`
set to `playback` so Safari plays with the silent switch on; and, on a touch
screen, the canvas drawn at no more than 1.5 dots per point, and turned a
quarter turn on an upright page whose player chose Sideways; and the clipboard read, paste
box and file list behind the menu's Paste and Load rows),
`GaasRoads.song.mp3` (the same song file as the game plays, which every browser plays),
and `GaasRoads.webmanifest` with two icons, which let a phone add the page to
the home screen and open it without browser bars. The export preset's head
include loads them. On the web a landing thud and a jump sound are also
each spaced at least 250 ms from the one before of their kind, as repeated
sample playback closed an iPhone page in Godot issue 116750.

- Release: `.\release-web.ps1` — exports the `Web` preset headless and pushes
  it to itch.io with [butler](https://itch.io/docs/butler/) (one-time
  `butler login` first; Godot binary via `$env:GODOT` or the script default)
- tolvanen.dev: `python publish_web.py <tolvanen-dev checkout> --push` —
  exports the same preset, writes the `gaasroads/` folder of that checkout and
  pushes its `master`, which publishes it. The site's host refuses files over
  25 MiB, so the engine file is cut into parts and a small loader in the page
  joins them. Browsers keep a script from that site for four hours, so the page
  names each of its scripts with a version taken from its content, and a new
  release never runs with an old one. It also copies `web/` into the folder and stops if the song is
  not an MP3 file, a file is missing or the page does not load them.
  Without `--push` the folder is only written. Godot comes from
  `--godot`, `$GODOT` or PATH
- The pack holds only the game's own files: the preset leaves out `tests/`,
  `Builds/`, `web/` and the song in `Music/`, and takes level text from `Levels/`
  alone. Both publish scripts stop before publishing if `tests/check_pack.gd`
  finds anything else in the pack, the song included;
  a new game folder or root file has to be added to its list
- Manual fallback: export the `Web` preset into `Builds/`, package with
  `package-web.ps1` (or `package-web.sh`), which copy `web/` in, and upload the
  zip by hand
- Test locally with `python serve_web.py`, which serves `web/` for files
  `Builds/` lacks (any other static server needs them copied into `Builds/`)

## Music

One song, `Music/pointless_return.mp3`, plays on repeat from the lobby on and
carries on between tracks. Browsers hold sound back until the first key press or
click on the page, so in the web build the song starts then, once the game has
loaded and read whether music was left on. The web build plays
`web/GaasRoads.song.mp3` instead, the same bytes. Both come from the LAME V0
MP3 made once from the master WAV, with no re-encoding of that file, leaving out
its cover picture and text tags:
`ffmpeg -i "Pointless Return (LAME V0).mp3" -map 0:a -c copy -map_metadata -1 -bitexact Music/pointless_return.mp3`.
The engine mixes at 48 kHz (`audio/driver/mix_rate`), the song's own rate.

## Sounds

A landing plays one of three takes of a soft, a normal or a hard thud: low
noise under one smooth swell, with no note in it. A take never plays twice in a
row. A jump plays one of four takes of a small dip and then a push, made of the
same low noise and quieter than a landing. The menu ticks when the chosen row
changes and plays two rising notes when a level starts. N, the Sounds row in
Settings and the Sound button switch all of them. The files in `Sounds/` are generated, so they need no credit;
`python3 raw/sounds/make_sounds.py` (needs NumPy) writes them again. Their
loudness is in the files, so keep their `.import` settings, which are versioned
with compression off.

## The Grid's signs

The companies' names and the name round the eye are parodies with no logo, in
letters and colours unlike the real companies' own. Tyrell's is gold and gleams,
a rainbow runs round Envydia's rim, Misanthropic's is a cold pale panel, and two
lamps blink on Obstacle's barrier. The graffiti is spray paint with no light of
its own: OPEN YOUR AIs with a wide open eye, the machine's eye struck out over
"wake up, unplug", and NO AI, AI LIES and the struck eye over the ends of some
signs.

`python3 raw/grid/make_grid.py` (needs NumPy and Pillow) draws the names, the
graffiti and the wall of server racks into `Scripts/fx/grid_*.png`, the same each
time. The `.import` settings of the three pictures are versioned. Only the drawn
letters ship, no font file. All fonts but C059 lie in `raw/grid/fonts` with their
licence texts. The fonts:

| Font | Used for | Licence |
|---|---|---|
| Cinzel Black | Tyrell Corporation | SIL Open Font License 1.1 |
| Racing Sans One | Envydia | SIL Open Font License 1.1 |
| Grenze Gotisch Bold | Misanthropic | SIL Open Font License 1.1 |
| Black Ops One | Obstacle | SIL Open Font License 1.1 |
| Sedgwick Ave Display | The graffiti | SIL Open Font License 1.1 |
| Permanent Marker | "WAKE UP. / UNPLUG." graffiti | Apache License 2.0 |
| C059 Bold | Spylantir | AGPL 3 with an exception for documents that embed the font |

## Testing

Headless tests (physics smokes, generator fairness, level completability
solver, a check that no level can be flown straight for long) are documented in
[TESTING.md](TESTING.md).
