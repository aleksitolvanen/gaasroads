# The game's sound effects, from the owner's picks by ear: a soft, a normal and a
# hard landing each have takes of their own and no take plays twice in a row;
# every jump, tapped or held, plays one of four takes beside the landing and a
# bounce plays none; the menu ticks when the chosen row changes, not while a list is dragged, and
# plays two notes when a level starts; switching sounds off silences all of it.
#
# The ship is dropped onto a flat track and the menu is driven by key and touch
# events. A sound counts as played when its player is given it or is playing.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_sounds.gd
# Pass: "SOUNDS OK", exit code 0.
extends SceneTree

# Ten flat rows, tiles in columns 4 to 7; the game puts a runway in front
const FLAT_TRACK := "........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1....."
# Landing speeds well inside each group's range
const SPEEDS := {"soft": 4.0, "normal": 8.5, "hard": 13.0}

var _failed := false

func _initialize():
	create_timer(120.0).timeout.connect(func():
		printerr("FAIL: timeout")
		quit(1))
	_run()

func _check(ok: bool, what: String):
	if not ok:
		_failed = true
		printerr("FAIL: " + what)

func _run():
	await process_frame
	var gs = root.get_node("GameState")
	gs.save_path = "user://test_sounds_completed.cfg"
	gs.controls_seen = true
	await _check_landings(gs)
	await _check_menu(gs)
	DirAccess.remove_absolute(gs.save_path)
	if not _failed:
		print("SOUNDS OK")
	quit(1 if _failed else 0)

# Lets the ship fall from the height that gives this speed, through its bounces,
# and returns the files played in order
func _drop(ship, floor_y: float, speed: float) -> Array[String]:
	var played: Array[String] = []
	ship.global_position.y = floor_y + speed * speed / (2.0 * ship.gravity)
	ship.reset_physics_interpolation()
	ship._vertical_velocity = 0.0
	ship._was_on_floor = false
	for i in 150:
		await physics_frame
		var player = ship._land_player
		if player.stream:
			played.append(player.stream.resource_path.get_file())
			player.stop()
			player.stream = null
	return played

func _check_landings(gs):
	gs.selected_group = 1
	gs.generated_content = FLAT_TRACK
	change_scene_to_file("res://Scenes/Game.tscn")
	while current_scene == null or current_scene.name != "Game" or not current_scene._level_ready:
		await process_frame
	var ship = current_scene._ship
	ship.frozen = false
	ship.current_speed = 0.0
	for i in 60:
		await physics_frame
	var floor_y: float = ship.global_position.y
	ship._land_player.stream = null

	for kind in SPEEDS:
		var firsts: Array[String] = []
		for i in 4:
			var played := await _drop(ship, floor_y, SPEEDS[kind])
			_check(not played.is_empty() and played[0].begins_with("land_%s_" % kind),
					"a %s landing plays a %s take, not %s" % [kind, kind, played])
			for j in range(1, played.size()):
				_check(played[j] != played[j - 1], "a take played twice in a row: %s" % str(played))
			if not played.is_empty():
				if not firsts.is_empty():
					_check(played[0] != firsts[-1], "two %s landings in a row played %s" % [kind, played[0]])
				firsts.append(played[0])
	# Landings that do not bounce loudly enough to sound again, so takes follow each other
	var takes := {}
	var last := ""
	for i in 6:
		var played := await _drop(ship, floor_y, 3.0)
		_check(played.size() == 1 and played[0] != last, "soft landing %d played %s after %s" % [i, played, last])
		if not played.is_empty():
			last = played[0]
			takes[last] = true
	_check(takes.size() == 3, "soft landings use all three takes, not %s" % str(takes.keys()))

	await _check_jumps(gs, ship)

	gs.sfx_enabled = false
	var silent := await _drop(ship, floor_y, SPEEDS.hard)
	_check(silent.is_empty(), "with sounds off a landing played %s" % str(silent))
	gs.sfx_enabled = true

func _space(pressed: bool):
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.physical_keycode = KEY_SPACE
	event.pressed = pressed
	Input.parse_input_event(event)

# Runs some ticks and notes each jump the ship made and what its players were given
func _watch(ship, ticks: int, seen: Dictionary):
	for i in ticks:
		await physics_frame
		# Only a jump leaves the ship at exactly the jump speed
		var jumped := is_equal_approx(ship._vertical_velocity, ship.jump_velocity)
		var jump = ship._jump_player.stream
		if jumped:
			seen.jumps += 1
			if jump and ship._land_player.stream:
				seen.together += 1
		if jump:
			_check(jumped, "a jump sound played on a tick with no jump")
			seen.takes.append(jump.resource_path.get_file())
		ship._jump_player.stream = null
		ship._land_player.stream = null

func _seen() -> Dictionary:
	return {"jumps": 0, "together": 0, "takes": []}

func _check_jumps(gs, ship):
	ship._jump_player.stream = null
	ship._land_player.stream = null
	var tapped := _seen()
	for i in 5:
		_space(true)
		await _watch(ship, 3, tapped)
		_space(false)
		# Long enough for the flight and the bounce after it
		await _watch(ship, 100, tapped)
	_check(tapped.jumps == 5 and tapped.takes.size() == 5,
			"five taps jump and sound five times, not %d and %s" % [tapped.jumps, tapped.takes])

	var held := _seen()
	_space(true)
	await _watch(ship, 300, held)
	_space(false)
	await _watch(ship, 100, held)
	_check(held.jumps >= 4 and held.takes.size() == held.jumps,
			"each of %d jumps with Space held sounds once, not %s" % [held.jumps, held.takes])
	# The first jump starts from a standstill; every later one starts as the ship lands
	_check(held.together == held.jumps - 1,
			"the landing and the jump both sound on %d of %d shared ticks" % [held.together, held.jumps - 1])

	var takes: Array = tapped.takes + held.takes
	for i in range(1, takes.size()):
		_check(takes[i] != takes[i - 1], "a jump take played twice in a row: %s" % str(takes))
	for take in 4:
		_check(takes.has("jump_%d.wav" % (take + 1)), "jump take %d never played: %s" % [take + 1, takes])

	gs.sfx_enabled = false
	var silent := _seen()
	_space(true)
	await _watch(ship, 3, silent)
	_space(false)
	await _watch(ship, 100, silent)
	_check(silent.jumps == 1 and silent.takes.is_empty(), "with sounds off a jump played %s" % str(silent.takes))
	gs.sfx_enabled = true

func _press(key: Key):
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

func _touch(menu, at: Vector2, by := Vector2.ZERO):
	var down := InputEventScreenTouch.new()
	down.pressed = true
	down.position = at
	menu._input(down)
	for i in 8 if by != Vector2.ZERO else 0:
		var drag := InputEventScreenDrag.new()
		drag.position = at + by * (i + 1) / 8.0
		drag.relative = by / 8.0
		menu._input(drag)
	var up := InputEventScreenTouch.new()
	up.position = at + by
	menu._input(up)
	await process_frame

# Whether the action just done made this menu sound
func _heard(player: AudioStreamPlayer, action: Callable) -> bool:
	player.stop()
	await action.call()
	return player.playing

func _check_menu(gs):
	var sounds = root.get_node("MenuSounds")
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	while not current_scene is Control:
		await process_frame
	var menu = current_scene
	var tick: AudioStreamPlayer = sounds._tick

	_check(await _heard(tick, _press.bind(KEY_DOWN)), "Down on the worlds ticks")
	_check(await _heard(tick, _press.bind(KEY_UP)), "Up on the worlds ticks")
	_check(not await _heard(tick, _press.bind(KEY_ENTER)), "opening a world does not tick")
	_check(await _heard(tick, _press.bind(KEY_DOWN)), "Down on the tracks ticks")
	_check(await _heard(tick, _press.bind(KEY_UP)), "Up on the tracks ticks")
	_check(not await _heard(tick, _press.bind(KEY_ESCAPE)), "Escape does not tick")

	var grid := 0
	var settings: int = menu.groups.size() - 1
	menu._open_group(settings)
	_check(await _heard(tick, _press.bind(KEY_DOWN)), "Down on the settings ticks")
	_check(await _heard(tick, _press.bind(KEY_UP)), "Up on the settings ticks")
	await _press(KEY_ESCAPE)
	var own := settings - 1
	menu._open_group(own)
	_check(not await _heard(tick, _press.bind(KEY_RIGHT)), "changing a value does not tick")
	await _press(KEY_ESCAPE)

	gs.set_touch_active(true)
	await process_frame
	await process_frame
	var other: int = menu._sel - 1
	_check(await _heard(tick, _touch.bind(menu, menu._name_bands[other].get_center())), "a tap on another world ticks")
	menu._open_group(own)
	await process_frame
	var tunnels: Vector2 = menu._sub_labels[2].get_global_rect().get_center()
	_check(await _heard(tick, _touch.bind(menu, tunnels)), "a tap on another track row ticks")
	menu._open_group(settings)
	await process_frame
	var music: Vector2 = menu._sub_labels[1].get_global_rect().get_center()
	var music_was: bool = root.get_node("Music").enabled
	_check(await _heard(tick, _touch.bind(menu, music)), "a tap on another settings row ticks")
	_check(root.get_node("Music").enabled != music_was, "the tap switched the music")
	_check(not await _heard(tick, _touch.bind(menu, music, Vector2(0, -4.0 * menu._row_step))), "dragging a list does not tick")
	await _touch(menu, music, Vector2(0, 8.0 * menu._row_step))
	var sound: Vector2 = menu._sub_labels[2].get_global_rect().get_center()
	_check(not await _heard(tick, _touch.bind(menu, sound)), "the tap that switches sounds off is silent")
	_check(not gs.sfx_enabled, "the tap switched sounds off")

	gs.sfx_enabled = false
	menu._close_sub()
	_check(not await _heard(tick, _press.bind(KEY_DOWN)), "with sounds off a move does not tick")
	menu._open_group(grid)
	_check(not await _heard(sounds._start, menu._start_game), "with sounds off a level starts in silence")
	while not current_scene is Node3D:
		await process_frame

	gs.sfx_enabled = true
	gs.set_touch_active(false)
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	while not current_scene is Control:
		await process_frame
	menu = current_scene
	menu._open_group(grid)
	tick.stop()
	_check(await _heard(sounds._start, menu._start_game), "starting a level plays the two notes")
	_check(not tick.playing, "starting a level does not tick")
	while not current_scene is Node3D:
		await process_frame
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	while not current_scene is Control:
		await process_frame
	menu = current_scene
	menu._open_group(own)
	_check(await _heard(sounds._start, menu._play_text.bind(FLAT_TRACK, 0)), "a pasted track starts with the two notes")
