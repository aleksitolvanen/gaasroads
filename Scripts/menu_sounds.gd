extends Node

# The menu's two sounds. An autoload, so the start notes play on while the
# level's scene replaces the menu's.

# Playback level of both menu sounds, under the files' own: about half the loudness
const MENU_VOLUME_DB := -6.0

var _tick := _player(preload("res://Sounds/menu_tick.wav"))
var _start := _player(preload("res://Sounds/level_start.wav"))

func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = MENU_VOLUME_DB
	add_child(p)
	return p

# The chosen world or row changed
func tick():
	if GameState.sfx_enabled:
		_tick.play()

# A level was started from the menu
func start():
	if GameState.sfx_enabled:
		_start.play()
