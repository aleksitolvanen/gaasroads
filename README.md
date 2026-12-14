# GaasRoads

A 3D space racing game heavily inspired by [SkyRoads](https://en.wikipedia.org/wiki/SkyRoads_(video_game)) (1993) by BlueMoon Interactive.

This is a test project for recreating a classic game with GenAI (Claude Code).

Built with Godot 4.6 (GDScript, GL Compatibility renderer).

## Play

Web version: https://needlefi.itch.io/gaasroads

## Features

- 22 authored tracks across 7 themed groups (Nebula Run, Solar Burn, Dark
  Matter, The Grid, The Graveyard, The Bloom, Wormhole)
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
- Space: jump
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
- The pack holds only the game's own files: the preset leaves out `tests/` and
  `Builds/` and takes level text from `Levels/` alone. `release-web.ps1` stops
  before publishing if `tests/check_pack.gd` finds anything else in the pack;
  a new game folder or root file has to be added to its list
- Manual fallback: export the `Web` preset into `Builds/`, package with
  `package-web.ps1`, upload the zip by hand
- Test locally with `python serve_web.py` (any static server works)

Music tracks in `Music/` are baked with `python bake_music.py` (needs ffmpeg).

## Testing

Headless tests (physics smokes, generator fairness, level completability
solver) are documented in [TESTING.md](TESTING.md).
