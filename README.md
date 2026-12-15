# GaasRoads

A 3D space racing game heavily inspired by [SkyRoads](https://en.wikipedia.org/wiki/SkyRoads_(video_game)) (1993) by BlueMoon Interactive.

This is a test project for recreating a classic game with GenAI (Claude Code).

Built with Godot 4.6 (GDScript, GL Compatibility renderer).

## Play

Web version: https://needlefi.itch.io/gaasroads, also at
https://tolvanen.dev/gaasroads/

## Features

- 26 authored tracks across 6 themed groups (Nebula Run, Solar Burn, Dark
  Matter, The Grid, The Graveyard, The Bloom). The last track of each group
  is a long, hard one of 850 to 975 rows, at least twice as long as any other
  track of its group
- Procedural presets, custom track settings and endless mode
- Track sharing: compact paste codes for generated tracks, raw text for the rest
- ASCII text file-based level design
- Speed control, jumping, lane-based elevation
- Per-group gravity tuning and visual themes
- Track completion tracking
- A finish gate at the end of every track, then a warp takeoff
- Shader-drawn worlds: cloudy star skies, depth haze, a banded nebula ring, a
  sun with a moving surface and corona, embers, fireflies, a fireball crash
- Optional full-screen glow
- Procedural ship and environment meshes; every effect is built in code

## Controls

- Arrow keys or WASD: steer left/right, speed up/down
- Space: jump. A tap up to 150 ms before landing or any time during the
  landing bounce jumps; holding Space jumps again on every landing
- C: share track — V (in menu): paste a shared track, L: load a track file
- M: mute or unmute the music
- G: glow on/off. It is on when the game starts; the status line at the bottom
  right shows it. Switching it for the first time in a world can pause the
  game for a moment while the browser builds the other set of shaders
- Escape or Q: back to menu
- Touch, phone held sideways: a stick under the left thumb steers (sideways)
  and gives gas or brake (up or down); the whole right half of the screen
  jumps, and holding it acts as holding Space. The pause button opens resume,
  restart and menu; GO ON skips the wait after a crash. The controls show once
  the screen is touched and hide on a key press.
- On a touch screen the menu works by touch: tap a world, tap a track to start
  it, drag a long list to scroll, and use the Back, Music and Sound buttons.
- A full-screen button sits beside them in the menu and in a level's pause
  screen, on touch screens only. Where the browser can do it (Android), it
  takes the page full screen and locks the screen sideways; leaving full screen
  ends both. iPhone Safari offers a page neither, so while the phone is held
  upright the button turns the game's own picture a quarter turn instead,
  with touches mapped to match; adding the page to the home screen removes
  Safari's bars. Held sideways, the iPhone shows no button.

## Web build

The Web export preset is single-threaded (`variant/thread_support=false`), so
the page needs no cross-origin isolation headers. A threaded build needs them,
and itch.io's header is not supported by Safari, so the threaded build could
not start there. Music and effects play as Web Audio samples, which stay low
latency without threads.

- Release: `.\release-web.ps1` — exports the `Web` preset headless and pushes
  it to itch.io with [butler](https://itch.io/docs/butler/) (one-time
  `butler login` first; Godot binary via `$env:GODOT` or the script default)
- tolvanen.dev: `python publish_web.py <tolvanen-dev checkout> --push` —
  exports the same preset, writes the `gaasroads/` folder of that checkout and
  pushes its `master`, which publishes it. The site's host refuses files over
  25 MiB, so the engine file is cut into parts and a small loader in the page
  joins them. Without `--push` the folder is only written. Godot comes from
  `--godot`, `$GODOT` or PATH
- The pack holds only the game's own files: the preset leaves out `tests/` and
  `Builds/` and takes level text from `Levels/` alone. Both publish scripts stop
  before publishing if `tests/check_pack.gd` finds anything else in the pack;
  a new game folder or root file has to be added to its list
- Manual fallback: export the `Web` preset into `Builds/`, package with
  `package-web.ps1`, upload the zip by hand
- Test locally with `python serve_web.py` (any static server works)

## Music

One song, `Music/pointless_return.ogg`, plays on repeat from the lobby on and
carries on between tracks. Browsers hold sound back until the first key press or
click on the page, so in the web build the song starts then.

## Testing

Headless tests (physics smokes, generator fairness, level completability
solver) are documented in [TESTING.md](TESTING.md).
