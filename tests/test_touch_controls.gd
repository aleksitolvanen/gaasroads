# Touch play (GAAS-51 stick-and-jump plan): a stick under the left thumb steers
# and gives gas or brake, the right half of the screen jumps and holding it
# acts as a held Space, and every finger keeps its own role while others lift.
# Flies the real Ship.tscn over a flat floor with real touch events, then opens
# the real Game scene for the buttons, the turn-your-phone hint and the cockpit
# text at 3 dots per point beside a notch.
#
# Run:  godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_touch_controls.gd
# Pass: "TOUCH CONTROLS OK", exit code 0.
extends SceneTree

const DOTS := 3.0
# A phone held sideways: 844 x 390 points
const PHONE := Vector2i(2532, 1170)
const FLOOR_TOP := 0.5
# Real notch and home bar of a phone held sideways, in points
const NOTCH := Vector4(47.0, 0.0, 47.0, 21.0)

var _fails := 0
var _tc

func _initialize():
	# No file: the glow button saves its switch, and the player's own save is not to be read or changed
	root.get_node("GameState").save_path = ""
	_run()

func _check(cond: bool, what: String):
	if not cond:
		_fails += 1
		printerr("FAIL: " + what)

func _run():
	await process_frame
	var gs = root.get_node("GameState")
	gs.autopilot = false
	gs.sfx_enabled = false
	gs.classical_mode = true
	_tc = root.get_node("TouchControls")
	_tc.scale_override = DOTS
	root.size = PHONE
	await process_frame

	_check_stick_decisions()
	await _check_fingers()
	await _check_game()

	print("TOUCH CONTROLS %s" % ("OK" if _fails == 0 else "FAIL (%d checks)" % _fails))
	quit(0 if _fails == 0 else 1)

# --- the stick's decisions -------------------------------------------------

func _check_stick_decisions():
	# Pushes slanted away from straight up or down must not change speed:
	# anything within 30 degrees of sideways, at any strength
	var changed: Array = []
	for deg in range(-30, 31, 5):
		for mag in [0.2, 0.4, 0.6, 0.8, 1.0]:
			var v: Vector2 = Vector2.from_angle(deg_to_rad(deg)) * mag
			if _tc.gas_for(v, 0) != 0:
				changed.append([deg, mag])
	_check(changed.is_empty(), "no gas or brake within 30 degrees of sideways (changed at %s)" % [changed])
	# a sideways push with the thumb's usual upward drift at the end of its reach
	_check(_tc.gas_for(Vector2(1.0, -0.6), 0) == 0, "a full right push drifting 0.6 up does not give gas")
	_check(_tc.gas_for(Vector2(0.0, -0.6), 0) == 1, "straight up past 0.55 gives gas")
	_check(_tc.gas_for(Vector2(0.0, 0.6), 0) == -1, "straight down past 0.55 gives brake")
	_check(_tc.gas_for(Vector2(0.0, -0.5), 0) == 0, "straight up under 0.55 gives none")
	_check(_tc.gas_for(Vector2(0.55, -0.55), 0) == 1, "a 45 degree push up and right gives gas")
	_check(_tc.gas_for(Vector2(0.0, -0.45), 1) == 1, "gas held stays on down to 0.40")
	_check(_tc.gas_for(Vector2(0.0, -0.35), 1) == 0, "gas ends under 0.40")
	_check(_tc.steer_for(0.3, 0) == 0 and _tc.steer_for(0.36, 0) == 1 and _tc.steer_for(-0.36, 0) == -1, "steering starts past 0.35")
	_check(_tc.steer_for(0.3, 1) == 1 and _tc.steer_for(0.2, 1) == 0, "steering held stays on down to 0.25")

# --- fingers on a flying ship -------------------------------------------------

func _touch(index: int, pos: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)
	await process_frame

func _drag(index: int, pos: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	Input.parse_input_event(e)
	await process_frame

func _ticks(n: int):
	for _i in n:
		await physics_frame
		await process_frame

func _pressed() -> Dictionary:
	var out := {}
	for a in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
		out[a] = Input.is_action_pressed(a)
	return out

func _check_fingers():
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, FLOOR_TOP, 2000)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, FLOOR_TOP / 2.0, -900)
	root.add_child(floor_body)
	var ship: CharacterBody3D = load("res://Scenes/Ship.tscn").instantiate()
	ship.position = Vector3(0, 1.0, 0)
	ship.gravity = LevelGenerator.GROUP_GRAVITY[1]
	ship.jump_velocity = LevelGenerator.GROUP_JUMP_VELOCITY[1]
	root.add_child(ship)
	ship.frozen = false
	ship.current_speed = 10.0
	await _ticks(90)

	var left := Vector2(400, 800)
	var right := Vector2(PHONE.x - 500, 700)
	var gs = root.get_node("GameState")
	_check(not gs.touch_active, "touch controls start hidden")

	# 1. a right-half touch is a press of jump, and the first touch shows the controls
	await _touch(2, right, true)
	var peak_vy := -100.0
	for _i in 3:
		await physics_frame
		peak_vy = maxf(peak_vy, ship.velocity.y)
	_check(gs.touch_active, "a touch shows the controls")
	_check(is_equal_approx(peak_vy, ship.jump_velocity), "a right-half touch jumps (peak vy %.2f)" % peak_vy)
	_check(_pressed().ui_accept, "holding the right half holds ui_accept")

	# 2. the left thumb steers right and pushes up while the right one stays down
	await _touch(1, left, true)
	await _drag(1, left + Vector2(120, -60))
	var p := _pressed()
	_check(p.ui_right and not p.ui_left and not p.ui_up and p.ui_accept, "a slanted push right steers without gas, jump still held: %s" % [p])
	await _drag(1, left + Vector2(120, -190))
	p = _pressed()
	_check(p.ui_right and p.ui_up and p.ui_accept, "a push up and right steers and gives gas: %s" % [p])
	var speed_before: float = ship.current_speed
	await _ticks(30)
	_check(ship.current_speed > speed_before, "gas raises the ship's speed (%.1f to %.1f)" % [speed_before, ship.current_speed])

	# 3. jump finger lifts, stick finger stays down
	await _touch(2, right, false)
	p = _pressed()
	_check(not p.ui_accept and p.ui_right and p.ui_up, "lifting the jump finger leaves the stick's actions held: %s" % [p])

	# 4. jump finger down again, the stick finger lifts, jump stays
	await _touch(3, right + Vector2(40, 0), true)
	await _touch(1, left, false)
	p = _pressed()
	_check(p.ui_accept and not p.ui_right and not p.ui_up and not p.ui_left and not p.ui_down, "lifting the stick finger leaves jump held: %s" % [p])

	# 5. two fingers on the right half: lifting one keeps jump held
	await _touch(4, right + Vector2(-60, 100), true)
	await _touch(3, right, false)
	_check(_pressed().ui_accept, "jump stays held while one of two right-half fingers is down")
	await _touch(4, right, false)
	_check(not _pressed().ui_accept, "jump ends when the last right-half finger lifts")

	# 6. brake from a push down
	await _touch(5, left, true)
	await _drag(5, left + Vector2(0, 170))
	_check(_pressed().ui_down and not _pressed().ui_up, "a push down brakes")
	await _touch(5, left, false)
	p = _pressed()
	_check(not p.ui_down and not p.ui_left and not p.ui_right and not p.ui_up and not p.ui_accept, "all fingers up releases every action: %s" % [p])

	# 7. a held finger is a held Space: it jumps again on landing
	await _ticks(300)
	var jumps := 0
	await _touch(6, right, true)
	for _t in 400:
		await physics_frame
		await process_frame
		if is_equal_approx(ship.velocity.y, ship.jump_velocity):
			jumps += 1
	await _touch(6, right, false)
	_check(jumps >= 2, "a finger held on the right half jumps on every landing (%d jumps)" % jumps)

	# 8. a key press hides the controls
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	_check(not gs.touch_active, "a key press hides the controls")
	key.pressed = false
	Input.parse_input_event(key)

	ship.queue_free()
	floor_body.queue_free()
	await process_frame

# --- the Game scene -----------------------------------------------------------

func _wait_ready(game) -> bool:
	var deadline := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if game._level_ready:
			return true
	return false

func _tap(pos: Vector2, index := 9):
	await _touch(index, pos, true)
	await _touch(index, pos, false)
	await process_frame

func _check_game():
	var gs = root.get_node("GameState")
	var status = root.get_node("StatusOverlay")
	gs.selected_level = "res://Levels/nebula_prelude.txt"
	gs.generated_content = ""
	gs.is_endless = false
	_tc.insets = NOTCH
	change_scene_to_file("res://Scenes/Game.tscn")
	await process_frame
	await process_frame
	var game = current_scene
	_check(await _wait_ready(game), "the Game scene reaches ready")
	var ship = game.get_node("Ship")

	# Keyboard view as before: keyboard sizes and offsets, the key hints shown
	var hint: Label = game._share_hint
	_check(hint.visible and hint.get_theme_font_size("font_size") == 11 and is_equal_approx(hint.offset_left, 10.0), "keyboard game: share hint shown at its old size and place")
	_check(game._speed_label.get_theme_font_size("font_size") == 14 and game._speed_title.get_theme_font_size("font_size") == 12, "keyboard game: speed text at 12 and 14")
	_check(is_equal_approx(game._gauge_container.offset_bottom, -15.0) and is_equal_approx(game._gauge_container.offset_left, -80.0), "keyboard game: gauge where it was")
	_check(is_equal_approx(game._timer_label.offset_top, -72.0) and is_equal_approx(game._timer_label.offset_bottom, -55.0), "keyboard game: timer where it was")
	_check(is_equal_approx(game._speed_gauge.offset_top, 18.0) and is_equal_approx(game._speed_label.offset_bottom, 50.0) and is_equal_approx(game._gauge_container.offset_top, -55.0), "keyboard game: gauge rows where they were")
	_check(status._label.visible, "keyboard game: status line shown")

	# First touch: touch-sized text clear of the notch and home bar
	await _touch(1, Vector2(300, 700), true)
	await _touch(1, Vector2(300, 700), false)
	_check(gs.touch_active, "touch in the game shows the controls")
	var safe := Rect2(NOTCH.x * DOTS, NOTCH.y * DOTS, PHONE.x - (NOTCH.x + NOTCH.z) * DOTS, PHONE.y - (NOTCH.y + NOTCH.w) * DOTS)
	for pair in [["speed", game._speed_label], ["speed title", game._speed_title], ["timer", game._timer_label]]:
		var l: Label = pair[1]
		_check(l.get_theme_font_size("font_size") >= 14.0 * DOTS, "%s text is at least 14 points: %d px" % [pair[0], l.get_theme_font_size("font_size")])
		var used := Rect2(l.get_global_rect().get_center() - l.get_minimum_size() * 0.5, l.get_minimum_size())
		_check(safe.encloses(used), "%s sits inside the safe area: %s not in %s" % [pair[0], used, safe])
	_check(not hint.visible, "the key hints are hidden on touch")
	_check(not status._label.visible, "the status line is hidden on touch")
	var gauge_rect: Rect2 = game._speed_gauge.get_global_rect()
	_check(safe.encloses(gauge_rect), "the speed bar sits inside the safe area")
	_check(ship.get_parent() == game and not _tc.buttons().is_empty(), "buttons are offered in the game")

	# Every control sits inside the safe area too
	for name in _tc.buttons():
		_check(safe.encloses(_tc.buttons()[name].rect), "button %s sits inside the safe area" % name)
	_check(safe.has_point(_tc.idle_stick_center() - Vector2.ONE * _tc.px(_tc.STICK_RADIUS)) and safe.has_point(_tc.jump_center() + Vector2.ONE * _tc.px(_tc.STICK_RADIUS)), "the stick and jump discs sit inside the safe area")

	# Pause, resume
	_check(not paused, "the game runs before the pause button")
	await _tap(_tc.buttons().pause.rect.get_center())
	_check(paused, "the pause button pauses the game")
	_check(_tc.buttons().has("restart") and _tc.buttons().has("menu") and _tc.buttons().has("resume"), "the pause panel offers resume, restart and menu")
	_check(not _tc.buttons().has("screen"), "no screen button where the browser cannot do it")
	var sm = root.get_node("ScreenMode")
	sm.mode = "fullscreen"
	_check(_tc.buttons().has("screen") and safe.encloses(_tc.buttons().screen.rect), "the pause panel offers the screen button inside the safe area")
	sm.mode = ""
	var glow_before: bool = gs.glow_enabled
	await _tap(_tc.buttons().glow.rect.get_center())
	_check(gs.glow_enabled != glow_before and paused, "the pause panel's glow button flips glow and keeps the pause")
	gs.glow_enabled = glow_before
	await _tap(_tc.buttons().resume.rect.get_center())
	_check(not paused, "resume continues the game")

	# Go on after a crash: skips the wait for the restart
	ship.start_explosion()
	await process_frame
	_check(_tc.buttons().has("go_on"), "a crash offers go on")
	await _tap(_tc.buttons().go_on.rect.get_center())
	await process_frame
	_check(not ship.is_waiting() and not _tc.buttons().has("go_on"), "go on restarts the ship at once")
	# the skipped timer must not end a later crash early
	ship.start_explosion()
	for _i in 30:
		await physics_frame
	_check(ship.is_waiting(), "a crash lasts its full 1.5 s after an earlier one was skipped")
	for _i in 100:
		await physics_frame
	_check(not ship.is_waiting(), "a crash restarts by itself after 1.5 s")

	# Upright phone: hint and a stopped game
	root.size = Vector2i(PHONE.y, PHONE.x)
	await process_frame
	await process_frame
	_check(_tc._portrait and paused, "an upright phone shows the hint and stops the game")
	# A phone held upright with its rotation locked still has a way forward
	var smode = root.get_node("ScreenMode")
	_check(_tc.buttons().is_empty(), "the hint offers no button where the browser can do nothing")
	smode.mode = "turn"
	smode.upright = true
	var b: Dictionary = _tc.buttons()
	_check(b.has("screen") and Rect2(Vector2.ZERO, Vector2(PHONE.y, PHONE.x)).encloses(b.screen.rect), "the hint offers the screen button inside the window")
	_check(b.screen.rect.position.y > float(PHONE.x) * 0.5 + _tc.text_px(20.0) * 1.2, "the button sits below the hint")
	smode.mode = ""
	smode.upright = false
	root.size = PHONE
	await process_frame
	await process_frame
	_check(not _tc._portrait and not paused, "turning the phone sideways carries on")

	# Restart reloads the level
	await _tap(_tc.buttons().pause.rect.get_center())
	await _tap(_tc.buttons().restart.rect.get_center())
	for _i in 3:
		await process_frame
	_check(not paused and current_scene != game and current_scene.scene_file_path == "res://Scenes/Game.tscn", "restart loads a fresh game and unpauses")
	game = current_scene
	_check(await _wait_ready(game), "the restarted game reaches ready")

	# Back to the menu, and the status line comes back
	await _tap(_tc.buttons().pause.rect.get_center())
	await _tap(_tc.buttons().menu.rect.get_center())
	for _i in 3:
		await process_frame
	_check(not paused and current_scene.scene_file_path == "res://Scenes/MainMenu.tscn", "the menu button goes back to the menu")
	# The touch menu has music and sound buttons in its place
	_check(status._label.visible == not gs.touch_active, "the status line returns with the menu")
	_check(_tc.buttons().is_empty(), "no game buttons in the menu")
