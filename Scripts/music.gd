extends Node

const SONG: AudioStream = preload("res://Music/pointless_return.ogg")

var enabled := true
var _player: AudioStreamPlayer

func _ready():
	_player = AudioStreamPlayer.new()
	_player.stream = SONG
	# Git ignores the .import file, where the loop flag would otherwise be set
	_player.stream.loop = true
	_player.volume_db = -8
	add_child(_player)
	# Browsers hold the sound back until the first key press or click; the song
	# then starts from its beginning.
	_player.play()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle()

func toggle():
	enabled = not enabled
	_player.stream_paused = not enabled
