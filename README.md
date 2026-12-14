# GaasRoads

A 3D space racing game heavily inspired by [SkyRoads](https://en.wikipedia.org/wiki/SkyRoads_(video_game)) (1993) by BlueMoon Interactive.

This is a test project for recreating a classic game with GenAI (Claude Code).

Built with Godot 4.6 (GDScript, GL Compatibility renderer).

## Play

Web version: https://needlefi.itch.io/gaasroads, also at
https://tolvanen.dev/gaasroads/

## Features

- 20 authored tracks across 6 themed groups (Nebula Run, Solar Burn, Dark
  Matter, The Grid, The Graveyard, The Bloom)
- Procedural presets, custom track settings and endless mode
- Track sharing: compact paste codes for generated tracks, raw text for the rest
- ASCII text file-based level design
- Speed control, jumping, lane-based elevation
- Per-group gravity tuning and visual themes
- Track completion tracking
- Warp takeoff animation on level completion
- Procedural ship and environment meshes

## Controls

- Arrow keys or WASD: steer left/right, speed up/down
- Space: jump. A tap up to 150 ms before landing or any time during the
  landing bounce jumps; holding Space jumps again on every landing
- C: share track — V (in menu): paste a shared track, L: load a track file
- Escape or Q: back to menu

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

Music tracks in `Music/` are baked offline: The Grid's electronic loop with
`python bake_grid_music.py` (needs numpy and ffmpeg), the chiptune loops with
`python bake_music.py` (needs ffmpeg).

## Testing

Headless tests (physics smokes, generator fairness, level completability
solver) are documented in [TESTING.md](TESTING.md).
