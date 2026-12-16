extends Node

const SONG_PATH := "res://Music/pointless_return.mp3"

var enabled := true
var _player: AudioStreamPlayer

func _ready():
	enabled = GameState.settings.get("music", true)
	# On the web the page's own audio player plays the song from its own file
	# (web/GaasRoads.page.js): the engine's sample playback decoded it whole,
	# about 250 MB on a phone. The page starts it at the first key or tap, as
	# browsers hold sound back until then, and the pack leaves the song out.
	if OS.has_feature("web"):
		_apply()
		return
	_player = AudioStreamPlayer.new()
	_player.stream = load(SONG_PATH)
	# Git ignores the .import file, where the loop flag would otherwise be set
	_player.stream.loop = true
	_player.volume_db = -8
	add_child(_player)
	_apply()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle()

func toggle():
	enabled = not enabled
	GameState.save_setting("music", enabled)
	_apply()

func _apply():
	if not _player:
		JavaScriptBridge.eval("window.gaasSong && window.gaasSong.setOn(%s)" % str(enabled).to_lower())
	elif enabled and not _player.has_stream_playback():
		# Not started before it is on: pausing a started song fades it out, which is heard
		_player.play()
	else:
		_player.stream_paused = not enabled
