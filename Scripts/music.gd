extends Node

const SONG_PATH := "res://Music/pointless_return.ogg"

var enabled := true
var _player: AudioStreamPlayer

func _ready():
	# On the web the page's own audio player plays the song from its own file
	# (web/GaasRoads.page.js): the engine's sample playback decoded it whole,
	# about 250 MB on a phone. The page starts it at the first key or tap, as
	# browsers hold sound back until then, and the pack leaves the song out.
	if OS.has_feature("web"):
		return
	_player = AudioStreamPlayer.new()
	_player.stream = load(SONG_PATH)
	# Git ignores the .import file, where the loop flag would otherwise be set
	_player.stream.loop = true
	_player.volume_db = -8
	add_child(_player)
	_player.play()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle()

func toggle():
	enabled = not enabled
	if _player:
		_player.stream_paused = not enabled
	else:
		JavaScriptBridge.eval("window.gaasSong && window.gaasSong.setOn(%s)" % str(enabled).to_lower())
