# Full-screen button (GAAS-57, "a fullscreen button that goes sideways on
# iphone and android"). On an iPhone, which offers a page neither full screen
# nor a sideways lock, the game's picture is turned a quarter turn while the
# phone is held upright. This checks the touch mapping that makes the stick and
# the jump half land where they are drawn, the safe-area insets, and when the
# button is offered. The page script itself is checked in a browser.
#
# Run:  godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_screen_mode.gd
# Pass: "SCREEN MODE OK", exit code 0.
extends SceneTree

const DOTS := 3.0
# The sideways picture of a phone held upright, 664 x 390 points, with Safari's bars
const PICTURE := Vector2i(1992, 1170)

var _fails := 0

func _initialize():
	_run()

func _check(cond: bool, what: String):
	if not cond:
		_fails += 1
		printerr("FAIL: " + what)

# Where the browser reports a finger that is on this point of the turned picture:
# the picture's top is the screen's right edge, its left the screen's top
func _physical(game_pos: Vector2) -> Vector2:
	var size := Vector2(PICTURE)
	return Vector2((1.0 - game_pos.y / size.y) * size.x, game_pos.x / size.x * size.y)

func _touch(index: int, pos: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func _run():
	await process_frame
	var gs = root.get_node("GameState")
	var sm = root.get_node("ScreenMode")
	var tc = root.get_node("TouchControls")
	gs.autopilot = false
	tc.scale_override = DOTS
	root.size = PICTURE
	await process_frame

	# Mapping: corners and a round trip
	sm.mode = "turn"
	sm.on = true
	var corners := {Vector2(0, 0): Vector2(1992, 0), Vector2(1992, 1170): Vector2(0, 1170)}
	for g in corners:
		var m: Vector2 = sm.map_position(_physical(g))
		_check(m.distance_to(g) < 0.01, "a finger on %s of the turned picture maps back to it, got %s" % [g, m])
	_check(_physical(Vector2(0, 0)).is_equal_approx(Vector2(1992, 0)), "the picture's top left is the screen's top right")
	var rel: Vector2 = sm.map_relative(Vector2(0, 10))
	_check(is_equal_approx(rel.x, 10.0 * 1992.0 / 1170.0) and is_zero_approx(rel.y), "a drag down the screen moves right in the picture, got %s" % rel)
	sm.on = false
	_check(sm.map_position(Vector2(100, 200)) == Vector2(100, 200), "an unturned picture maps nothing")
	sm.on = true
	var ins: Vector4 = sm.map_insets(Vector4(1, 47, 3, 34))
	_check(ins == Vector4(47, 3, 34, 1), "insets turn with the picture, got %s" % ins)

	# The stick and the jump half, by finger on the turned picture
	var ship := Node.new()
	ship.add_to_group("ship")
	root.add_child(ship)
	gs.set_touch_active(true)
	await _touch(1, _physical(Vector2(1500, 600)), true)
	_check(Input.is_action_pressed("ui_accept"), "a finger on the right half of the turned picture jumps")
	await _touch(1, _physical(Vector2(1500, 600)), false)
	_check(not Input.is_action_pressed("ui_accept"), "lifting it ends the jump")
	await _touch(2, _physical(Vector2(300, 600)), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = _physical(Vector2(300 + 0.9 * tc.px(tc.STICK_RADIUS), 600))
	Input.parse_input_event(drag)
	await process_frame
	await process_frame
	_check(Input.is_action_pressed("ui_right") and not Input.is_action_pressed("ui_accept"), "a thumb pushed right of the picture's left half steers right")
	await _touch(2, drag.position, false)
	_check(not Input.is_action_pressed("ui_right"), "lifting the thumb stops steering")
	ship.queue_free()

	# When the button is offered
	var cases := [
		["", false, false, true, false],
		["fullscreen", false, false, true, true],
		["fullscreen", true, false, true, true],
		["fullscreen", false, false, false, false],
		["turn", false, true, true, true],
		["turn", false, false, true, false],
		["turn", true, false, true, true],
	]
	for c in cases:
		sm.mode = c[0]
		sm.on = c[1]
		sm.upright = c[2]
		gs.touch_active = c[3]
		_check(sm.button_shown() == c[4], "button shown for %s is %s" % [c, c[4]])
	sm.mode = "turn"
	sm.on = true
	sm.standalone = false
	gs.touch_active = true
	_check(sm.tip().contains("Home Screen"), "a turned picture tells the player about the home screen")
	sm.standalone = true
	_check(sm.tip() == "", "no line when the page already runs from the home screen")
	sm.mode = "fullscreen"
	_check(sm.tip() == "" and sm.button_label() == "Windowed", "full screen needs no line and offers to leave")

	print("SCREEN MODE %s" % ("OK" if _fails == 0 else "FAIL (%d checks)" % _fails))
	quit(0 if _fails == 0 else 1)
