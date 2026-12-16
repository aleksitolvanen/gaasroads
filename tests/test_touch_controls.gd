# Touch play (GAAS-51 stick-and-jump plan): a stick under the left thumb steers
# and gives gas or brake, the right half of the screen jumps and holding it
# acts as a held Space, and every finger keeps its own role while others lift.
# Flies the real Ship.tscn over a flat floor with real touch events, then opens
# the real Game scene for the buttons, a phone turned mid-level and the cockpit's
# timer, with a keyboard and at 3 dots per point beside a notch.
# Sideways cockpit (GAAS-121 plan, from "the cockpit is stretched. I wonder if we
# could fix the cockpit or remove it in this mode?"): a phone shows only the
# cockpit's bottom, unstretched; a keyboard or a tablet shows the whole picture.
#
# Upright, from "lets make it playable in both direction without turning phone
# physically": a screen taller than wide, phone or tablet, has its own camera,
# the cockpit's bottom at its width, the time on the dark screen, the stick and
# JUMP in the corners clear of the dials, and turning mid-level switches the view
# and lets go of held fingers.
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
# The same phone held upright, between its browser's bars, and its insets
const UPRIGHT := Vector2i(1170, 1992)
const UPRIGHT_NOTCH := Vector4(0.0, 47.0, 0.0, 34.0)
# The three round dials, read off cockpit.png: centre and radius in its pixels
const DIALS := [[822.0, 868.0, 52.0], [960.0, 864.0, 52.0], [1097.0, 868.0, 52.0]]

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
	await _key(KEY_W)
	_check(not gs.touch_active, "a key press hides the controls")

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

# The dark screen under the dials is the lowest 11.5 % of the window, in the middle
func _check_timer(game, window: Vector2i, font_size: int):
	var l: Label = game._timer_label
	var rect := l.get_global_rect()
	var got := l.get_theme_font_size("font_size")
	_check(got == font_size, "%s: timer text is %d px, expected %d" % [window, got, font_size])
	_check(absf(rect.get_center().x - window.x * 0.5) <= 1.0 and rect.position.y >= window.y * 0.885 - 1.0 and rect.end.y <= window.y, "%s: timer on the dark screen, got %s" % [window, rect])

func _check_whole_cockpit(game, window: Vector2i, when: String):
	var whole := Rect2(Vector2.ZERO, window)
	_check(game._cockpit.visible and not game._dash.visible and game._cockpit.get_global_rect().is_equal_approx(whole) and game._meters.get_global_rect().is_equal_approx(whole), "%s: the whole cockpit and its meters fill the window, got %s and %s" % [when, game._cockpit.get_global_rect(), game._meters.get_global_rect()])

# Picture row 930, just under the dials, lies this many points above the lower edge
func _check_cockpit_bottom(game, home_bar: float, when: String):
	var dash: Rect2 = game._dash.get_global_rect()
	_check(game._dash.visible and not game._cockpit.visible, "%s: only the cockpit's bottom shows" % when)
	_check(is_equal_approx(dash.size.x, PHONE.x) and absf(dash.size.x / dash.size.y - 16.0 / 9.0) < 0.001, "%s: the picture spans the screen unstretched, got %s" % [when, dash.size])
	var row := dash.position.y + 930.0 * PHONE.x / 1920.0
	_check(absf(row - (PHONE.y - home_bar * DOTS)) < 0.5, "%s: row 930 is at %.1f, expected %.1f" % [when, row, PHONE.y - home_bar * DOTS])
	_check(game._meters.get_global_rect().is_equal_approx(dash), "%s: the meters lie on the picture, got %s on %s" % [when, game._meters.get_global_rect(), dash])

func _check_phone_cockpit(game, safe: Rect2):
	_check_cockpit_bottom(game, NOTCH.w, "first touch")
	var k := PHONE.x / 1920.0
	var at: Vector2 = game._dash.global_position
	var picture := func(r: Rect2) -> Rect2: return Rect2(at + r.position * k, r.size * k)
	var l: Label = game._timer_label
	var time := Rect2(l.get_global_rect().get_center() - l.get_minimum_size() * 0.5, l.get_minimum_size())
	# the time's display, the two lamp rows and the number, in picture pixels
	var display: Rect2 = picture.call(Rect2(486, 853, 232, 74))
	_check(display.encloses(time), "the time sits in its display: %s not in %s" % [time, display])
	var shown := {"time": time, "left lamps": picture.call(Rect2(762, 803, 140, 11)), "right lamps": picture.call(Rect2(1017, 803, 140, 11)), "number": picture.call(Rect2(925, 785, 69, 32))}
	var radius: float = _tc.px(_tc.STICK_RADIUS)
	for disc in [["stick", _tc.idle_stick_center()], ["JUMP", _tc.jump_center()]]:
		for what in shown:
			var r: Rect2 = shown[what]
			var nearest: Vector2 = disc[1].clamp(r.position, r.end)
			_check(nearest.distance_to(disc[1]) > radius, "%s does not cover the %s" % [disc[0], what])

	# The page reports the home bar only after the level is up
	_tc.insets = Vector4(NOTCH.x, 0.0, NOTCH.z, 0.0)
	await process_frame
	_check_cockpit_bottom(game, 0.0, "home bar gone")
	_tc.insets = NOTCH
	await process_frame
	_check_cockpit_bottom(game, NOTCH.w, "home bar back")

	await _key(KEY_W)
	_check_whole_cockpit(game, PHONE, "after a key press")
	_check_timer(game, PHONE, 37)
	await _tap(Vector2(300, 700))
	_check_cockpit_bottom(game, NOTCH.w, "touch after the key press")

	# A tablet held sideways, 1024 x 768 points
	root.size = Vector2i(3072, 2304)
	await process_frame
	await process_frame
	_check_whole_cockpit(game, root.size, "1024 x 768 touch screen")
	root.size = PHONE
	await process_frame
	await process_frame
	_check_cockpit_bottom(game, NOTCH.w, "back at phone size")

# The window at this size, with these insets, once the layout has followed
func _resize(size: Vector2i, insets: Vector4):
	root.size = size
	_tc.insets = insets
	await process_frame
	await process_frame

# The camera stands `eye` from the ship and looks at the point `aim` from it
func _check_camera(game, fov: float, eye: Vector3, aim: Vector3, when: String):
	await _ticks(2)
	var cam: Camera3D = game._camera
	var off: Vector3 = cam.global_position - game._ship.global_position
	var look := -cam.global_basis.z
	_check(is_equal_approx(cam.fov, fov) and off.distance_to(eye) < 0.05 and look.angle_to(aim - eye) < 0.01,
			"%s: camera fov %.1f at %s looking %s, expected %.1f at %s" % [when, cam.fov, off, look, fov, eye])

func _check_upright_cockpit(game, window: Vector2i, home_bar: float, when: String):
	var dash: Rect2 = game._dash.get_global_rect()
	var k := window.x / 1080.0
	var bottom := window.y - home_bar * DOTS
	_check(game._dash.visible and not game._cockpit.visible, "%s: only the cockpit's bottom shows" % when)
	_check(absf(dash.size.x - 1920.0 * k) < 0.5 and absf(dash.size.y - 1080.0 * k) < 0.5, "%s: the picture is unstretched at width / 1080, got %s" % [when, dash.size])
	_check(absf(dash.get_center().x - window.x * 0.5) < 0.5 and absf(dash.end.y - bottom) < 0.5, "%s: centred with its last row at %.1f, got %s" % [when, bottom, dash])
	_check(game._meters.get_global_rect().is_equal_approx(dash), "%s: the meters lie on the picture" % when)
	_check(is_equal_approx(game._dash.below, home_bar * DOTS), "%s: %s px under the picture are filled, expected %s" % [when, game._dash.below, home_bar * DOTS])
	var l: Label = game._timer_label
	var time := Rect2(l.get_global_rect().get_center() - l.get_minimum_size() * 0.5, l.get_minimum_size())
	_check(absf(time.get_center().x - window.x * 0.5) < 1.0 and absf(time.get_center().y - (dash.position.y + 1020.0 * k)) < 1.0, "%s: the time stands at picture row 1020, got %s" % [when, time])
	_check(l.get_theme_font_size("font_size") >= 14.0 * DOTS and game._meters.min_text == 14.0 * DOTS, "%s: time and speed number at least 14 points" % when)

	# Neither disc covers the dials, the lamps, the number or the time
	var at := dash.position
	var shown := {"time": time}
	for r in [["left lamps", Rect2(762, 803, 140, 11)], ["right lamps", Rect2(1017, 803, 140, 11)], ["number", Rect2(925, 785, 69, 32)]]:
		shown[r[0]] = Rect2(at + r[1].position * k, r[1].size * k)
	var radius: float = _tc.stick_radius()
	for disc in [["stick", _tc.idle_stick_center()], ["JUMP", _tc.jump_center()]]:
		for what in shown:
			var r: Rect2 = shown[what]
			_check(disc[1].clamp(r.position, r.end).distance_to(disc[1]) > radius, "%s: %s does not cover the %s" % [when, disc[0], what])
		for i in DIALS.size():
			var centre: Vector2 = at + Vector2(DIALS[i][0], DIALS[i][1]) * k
			_check(disc[1].distance_to(centre) >= radius + DIALS[i][2] * k, "%s: %s does not cover dial %d" % [when, disc[0], i + 1])

func _check_upright(game):
	var sm = root.get_node("ScreenMode")
	var gs = root.get_node("GameState")
	await _resize(UPRIGHT, UPRIGHT_NOTCH)
	_check_upright_cockpit(game, UPRIGHT, UPRIGHT_NOTCH.w, "390 x 664 upright")
	await _check_camera(game, 80.0, Vector3(0, 4.6, 7.6), Vector3(0, -1.5, -9), "upright")
	# The discs rest in the corners, inside the margins
	var r: float = _tc.px(56.0)
	_check(_tc.idle_stick_center().is_equal_approx(Vector2(12.0 * DOTS + r, UPRIGHT.y - 34.0 * DOTS - r)), "upright: the stick is in the lower left corner, at %s" % _tc.idle_stick_center())
	_check(_tc.jump_center().is_equal_approx(Vector2(UPRIGHT.x - 12.0 * DOTS - r, UPRIGHT.y - 34.0 * DOTS - r)), "upright: JUMP is in the lower right corner, at %s" % _tc.jump_center())
	game._portal_transit(true)
	await create_timer(0.6).timeout
	_check(is_equal_approx(game._camera.fov, 80.0), "a wormhole's zoom returns to the upright fov, not %.1f" % game._camera.fov)

	# A narrow page has smaller discs, 52 points at 360 wide
	for shape in [[Vector2i(360, 560), 52.0], [Vector2i(360, 640), 52.0], [Vector2i(320, 568), 45.5], [Vector2i(412, 785), 56.0]]:
		var window: Vector2i = shape[0] * int(DOTS)
		await _resize(window, Vector4.ZERO)
		_check(is_equal_approx(_tc.stick_radius(), shape[1] * DOTS), "%s: discs of %s points, got %s" % [shape[0], shape[1], _tc.stick_radius() / DOTS])
		_check_upright_cockpit(game, window, 0.0, "%s upright" % shape[0])

	# Turning mid-level, both ways: the view follows and held fingers let go
	await _resize(UPRIGHT, UPRIGHT_NOTCH)
	for step in [[PHONE, NOTCH, "turned sideways"], [UPRIGHT, UPRIGHT_NOTCH, "turned upright again"]]:
		var was: Vector2i = root.size
		await _touch(1, Vector2(was.x * 0.2, was.y * 0.6), true)
		await _drag(1, Vector2(was.x * 0.2 + 150.0, was.y * 0.6))
		await _touch(2, Vector2(was.x * 0.8, was.y * 0.6), true)
		_check(Input.is_action_pressed("ui_right") and Input.is_action_pressed("ui_accept"), "stick and jump are held before the screen is %s" % step[2])
		await _resize(step[0], step[1])
		_check(not Input.is_action_pressed("ui_right") and not Input.is_action_pressed("ui_accept"), "%s: held fingers let go" % step[2])
		_check(not paused, "%s: the level goes on" % step[2])
		await _touch(1, Vector2.ZERO, false)
		await _touch(2, Vector2.ZERO, false)
		if step[0] == PHONE:
			_check_cockpit_bottom(game, NOTCH.w, step[2])
			await _check_camera(game, 75.0, Vector3(0, 2.5, 4.2), Vector3(0, -1.5, -6), step[2])
		else:
			_check_upright_cockpit(game, UPRIGHT, UPRIGHT_NOTCH.w, step[2])

	# Paused, an upright page offers Sideways beside Full screen; the camera follows
	# a turn although the level stands still
	sm.upright_page = true
	sm.can_full = true
	await _tap(_tc.buttons().pause.rect.get_center())
	var buttons: Dictionary = _tc.buttons()
	_check(buttons.has("turn") and buttons.turn.label == "SIDEWAYS", "the pause panel of an upright page offers Sideways")
	if buttons.has("turn"):
		_check(is_equal_approx(buttons.turn.rect.position.y, buttons.screen.rect.position.y) and not buttons.turn.rect.intersects(buttons.screen.rect), "it shares a row with Full screen")
		gs.save_path = ""
		await _tap(buttons.turn.rect.get_center())
		_check(gs.settings.get("sideways") == true and paused, "the pause panel's Sideways button saves the choice and keeps the pause")
		gs.settings.erase("sideways")
	sm.can_full = false
	_check(_tc.buttons().has("turn"), "Sideways shows where there is no full screen")
	await _resize(PHONE, NOTCH)
	var off: Vector3 = game._camera.global_position - game._ship.global_position
	_check(paused and is_equal_approx(game._camera.fov, 75.0) and off.distance_to(Vector3(0, 2.5, 4.2)) < 0.05, "paused: the camera follows the turn, at %s" % off)
	sm.upright_page = false
	_check(not _tc.buttons().has("turn"), "a sideways page offers no turn")
	await _tap(_tc.buttons().resume.rect.get_center())

	# A tablet held upright, 768 x 1024 points
	await _resize(Vector2i(2304, 3072), Vector4.ZERO)
	_check_upright_cockpit(game, Vector2i(2304, 3072), 0.0, "768 x 1024 touch screen")
	await _check_camera(game, 80.0, Vector3(0, 4.6, 7.6), Vector3(0, -1.5, -9), "upright tablet")
	# A computer's window of the same shape keeps the whole cockpit and its camera
	await _key(KEY_W)
	_check_whole_cockpit(game, root.size, "keyboard in a tall window")
	await _check_camera(game, 75.0, Vector3(0, 2.5, 4.2), Vector3(0, -1.5, -6), "keyboard in a tall window")
	await _tap(Vector2(300, 700))
	await _resize(PHONE, NOTCH)

func _key(code: Key):
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key.pressed = false
	Input.parse_input_event(key)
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

	# Keyboard view: the key hints at their old size and place, the timer on the dark screen
	var hint: Label = game._share_hint
	_check(hint.visible and hint.get_theme_font_size("font_size") == 11 and is_equal_approx(hint.offset_left, 10.0), "keyboard game: share hint shown at its old size and place")
	_check(game._meters.min_text == 0.0, "keyboard game: the speed number has no point floor")
	_check_whole_cockpit(game, PHONE, "keyboard game in a phone-shaped window")
	_check_timer(game, PHONE, 37)
	# 3.2 % of the window's height, and never under 14 px
	for shape in [[Vector2i(1024, 768), 25], [Vector2i(640, 360), 14], [PHONE, 37]]:
		root.size = shape[0]
		await process_frame
		await process_frame
		_check_timer(game, shape[0], shape[1])
	_check(status._label.visible, "keyboard game: status line shown")

	# First touch: touch-sized text clear of the notch and home bar
	await _touch(1, Vector2(300, 700), true)
	await _touch(1, Vector2(300, 700), false)
	_check(gs.touch_active, "touch in the game shows the controls")
	var safe := Rect2(NOTCH.x * DOTS, NOTCH.y * DOTS, PHONE.x - (NOTCH.x + NOTCH.z) * DOTS, PHONE.y - (NOTCH.y + NOTCH.w) * DOTS)
	var l: Label = game._timer_label
	_check(l.get_theme_font_size("font_size") >= 14.0 * DOTS, "timer text is at least 14 points: %d px" % l.get_theme_font_size("font_size"))
	var used := Rect2(l.get_global_rect().get_center() - l.get_minimum_size() * 0.5, l.get_minimum_size())
	_check(safe.encloses(used), "timer sits inside the safe area: %s not in %s" % [used, safe])
	_check(not hint.visible, "the key hints are hidden on touch")
	_check(not status._label.visible, "the status line is hidden on touch")
	await _check_phone_cockpit(game, safe)
	_check(game._meters.min_text == 14.0 * DOTS, "the speed number asks for 14 points: %s px" % game._meters.min_text)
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
	sm.can_full = true
	_check(_tc.buttons().has("screen") and safe.encloses(_tc.buttons().screen.rect), "the pause panel offers the screen button inside the safe area")
	sm.can_full = false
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

	# The phone turns mid-level: the picture's axes move, so held fingers let go,
	# and nothing pauses or asks the player for anything
	await _touch(1, Vector2(400, 800), true)
	await _drag(1, Vector2(520, 800))
	await _touch(2, Vector2(PHONE.x - 500, 700), true)
	_check(Input.is_action_pressed("ui_right") and Input.is_action_pressed("ui_accept"), "stick and jump are held before the turn")
	for turned in [true, false]:
		sm.turned = turned
		sm.changed.emit()
		await process_frame
		_check(not Input.is_action_pressed("ui_right") and not Input.is_action_pressed("ui_accept"), "turning the phone lets go of held fingers")
		_check(not paused, "turning the phone does not pause the level")
	await _touch(1, Vector2(520, 800), false)
	await _touch(2, Vector2(PHONE.x - 500, 700), false)

	await _check_upright(game)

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
