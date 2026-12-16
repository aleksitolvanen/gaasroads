# Music smoke test. Intent, from the owner's ask: one song, and only that song,
# plays on repeat; it is on by default, starts in the lobby, and M mutes it.
# "Heard" and "silent" are read from the master bus, after mixing.
#
# Run:  godot --headless --path . -s tests/smoke_music.gd
# Pass: "MUSIC SMOKE OK", exit code 0.
extends SceneTree

const SONG := "res://Music/pointless_return.mp3"
const HEARD_DB := -50.0
const SILENT_DB := -80.0
const TIMEOUT_MSEC := 15000

var _player: AudioStreamPlayer

func _initialize():
	# No file: M saves its switch, and the player's own save is not to be read or changed
	root.get_node("GameState").save_path = ""
	_run()

func _run():
	await process_frame
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	if not await _until(func(): return current_scene is Control, "the lobby opens"):
		return
	_player = root.get_node("Music")._player
	if not await _until(_heard, "music is heard in the lobby with no key pressed"):
		return
	if not _check(_player.stream.resource_path == SONG, "the lobby plays %s" % SONG):
		return

	# Far enough in that a restarted song could not reach this position in time
	_player.seek(60.0)
	if not await _until(func(): return _player.get_playback_position() >= 60.0, "the song reaches 60 s"):
		return
	for scene in ["res://Scenes/Game.tscn", "res://Scenes/MainMenu.tscn"]:
		change_scene_to_file(scene)
		if not await _until(func(): return current_scene != null and current_scene.scene_file_path == scene, "%s opens" % scene):
			return
		if not await _until(_heard, "music is heard in %s" % scene):
			return
		if not _check(_player.stream.resource_path == SONG and _player.get_playback_position() >= 60.0,
				"the same song plays on into %s" % scene):
			return

	_press_m()
	if not await _until(_silent, "M mutes the music"):
		return
	_press_m()
	if not await _until(_heard, "M brings the music back"):
		return

	_player.seek(_player.stream.get_length() - 0.5)
	if not await _until(func(): return _player.get_playback_position() > 180.0, "the song nears its end"):
		return
	if not await _until(func(): return _player.get_playback_position() < 10.0 and _heard(), "the song repeats after its end"):
		return
	print("MUSIC SMOKE OK")
	quit(0)

func _heard() -> bool:
	return AudioServer.get_bus_peak_volume_left_db(0, 0) > HEARD_DB

func _silent() -> bool:
	return AudioServer.get_bus_peak_volume_left_db(0, 0) < SILENT_DB

func _press_m():
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_M
		key.pressed = pressed
		Input.parse_input_event(key)

func _until(condition: Callable, what: String) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MSEC
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return _check(false, what)
		await process_frame
	return _check(true, what)

func _check(passed: bool, what: String) -> bool:
	if passed:
		print("ok: %s" % what)
	else:
		printerr("FAIL: %s" % what)
		quit(1)
	return passed
