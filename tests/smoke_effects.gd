# Level effects smoke test. Source of each fact: the accepted effects plan
# (finish gate, crash, glow key).
#
# - Finish gate: stands 4 m past the last row, centred on that row's tiles, on
#   its top; has no collision body; endless runs get none.
# - Gate hit: fires at the finish line (5 m past the last row), not before;
#   the screen flash is over in 0.3 s and the gate is gone within 0.67 s.
# - Crash: its effects appear at the crash and are gone when the ship resets,
#   also when the wait is skipped (the touch GO ON button) and the reset comes
#   early; the camera shake stays within 0.2 m and ends within 0.35 s.
# - Glow: on at the start of a session in the six worlds, G switches it at
#   once, the status line says which, and a state the theme has not drawn yet
#   has its shaders warmed within the frames of the key press, so a crash
#   right after it waits on no compile. The Worm theme has no glow.
# - Black hole, from the plan accepted for Dark Matter's new ships: it is
#   never nearer than 900 m. In an endless run, which has no finish for it to
#   stand behind, it keeps 900 m ahead of the ship.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/smoke_effects.gd
# Pass: "EFFECTS SMOKE OK".
extends SceneTree

# Pasted tracks; the game puts a 24-row runway in front of each.
# Ten flat rows, tiles in columns 4 to 7: the ship flies it without steering.
const FLAT_TRACK := "........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1.....\n........1.1.1.1....."
# Six rows, the last one three tiles high in columns 2 to 5
const RAISED_END_TRACK := "....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n....3.3.3.3........."

var _failed := false
var _deadline := 0

func _initialize():
	# No file: G saves its switch, and the player's own save is not to be read or changed
	root.get_node("GameState").save_path = ""
	_run()

func _process(_delta) -> bool:
	if _deadline > 0 and Time.get_ticks_msec() > _deadline:
		printerr("FAIL: timeout")
		quit(1)
		return true
	return false

func _check(ok: bool, what: String):
	if not ok:
		_failed = true
		printerr("FAIL: " + what)

func _load(group: int, level: String, content := "", endless := false) -> Node:
	var gs = root.get_node("GameState")
	gs.autopilot = false
	gs.record_key = ""
	gs.selected_group = group
	gs.selected_level = "res://Levels/%s.txt" % level
	gs.generated_content = content
	gs.is_endless = endless
	if endless:
		gs.endless_params = {"length": 300, "min_height": 1, "max_height": 5, "tunnel_weight": 15, "narrow_weight": 20,
			"gap_weight": 12, "tunnel_lane_weight": 10, "sharpness": 0.10, "theme": group, "seed": 1234}
		gs.generated_content = load("res://Scripts/level_generator.gd").generate(gs.endless_params)
	_deadline = Time.get_ticks_msec() + 30000
	change_scene_to_file("res://Scenes/Game.tscn")
	await process_frame
	while current_scene == null or current_scene.name != "Game":
		await process_frame
	return current_scene

func _wait_ready(game: Node):
	while not game._level_ready:
		await process_frame

func _wait_msec(msec: int):
	var until := Time.get_ticks_msec() + msec
	while Time.get_ticks_msec() < until:
		await process_frame

func _press_g():
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_G
		key.pressed = pressed
		Input.parse_input_event(key)
	await process_frame
	await process_frame

func _run():
	var gs = root.get_node("GameState")
	_check(gs.glow_enabled, "glow must be on when a session starts")

	# --- Finish gate placement
	# nebula_prelude: 225 rows after the runway, last row has tiles in columns 0 to 5
	var game: Node = await _load(1, "nebula_prelude")
	_check_gate(game, Vector3(5.0, 0.5, -500.0), "nebula_prelude")
	# bloom_blossom: 500 rows, last row has tiles in columns 4 to 10
	game = await _load(6, "bloom_blossom")
	_check_gate(game, Vector3(14.0, 0.5, -1050.0), "bloom_blossom")
	game = await _load(2, "solar_aphelion", RAISED_END_TRACK)
	_check_gate(game, Vector3(7.0, 1.5, -62.0), "track with a raised last row")
	game = await _load(3, "dark_accretion", "", true)
	_check(game._fx.gate_node() == null, "an endless run must have no finish gate")

	# --- Black hole in that endless run: put the ship 100 m past where the
	# hole was built
	await _wait_ready(game)
	var hole: Node3D = game._black_hole
	var built_at := hole.position.z
	_check(game._ship.global_position.z - built_at >= 900.0, "the black hole must start 900 m or more ahead, starts %.0f m ahead" % (game._ship.global_position.z - built_at))
	game._ship.global_position.z = built_at - 100.0
	await physics_frame
	await physics_frame
	var ahead: float = game._ship.global_position.z - hole.position.z
	# A metre of slack: the ship flies on in the tick the hole is placed
	_check(hole.position.z < built_at and ahead >= 899.0, "the black hole must keep 900 m ahead of a ship that reaches it, is %.0f m ahead" % ahead)

	# --- Glow key, in Nebula Run
	game = await _load(1, "nebula_prelude")
	await _wait_ready(game)
	await process_frame
	var status: Label = root.get_node("StatusOverlay")._label
	_check(game._env.glow_enabled, "Nebula Run must start with glow on")
	_check(status.text.contains("Glow (G): ON"), "status line must say Glow (G): ON, says: " + status.text)
	_check(game._warmup == null, "no warmup may run once the level is ready")
	var warmup: Node = root.get_node("ShaderWarmup")
	_check(warmup.is_warm(1, true) and not warmup.is_warm(1, false), "GET READY must have warmed glow on and not glow off")
	var kept_on: Array = warmup._kept[[1, true]]
	await _press_g()
	_check(not gs.glow_enabled and not game._env.glow_enabled, "G must switch glow off at once")
	_check(status.text.contains("Glow (G): OFF"), "status line must say Glow (G): OFF, says: " + status.text)
	_check(game._camera.cull_mask == 0xFFFFF, "a warmup during play must leave the world in view")
	await process_frame
	_check(warmup.is_warm(1, false) and game._warmup == null, "the first switch to glow off must warm that state within three frames of the key press")
	await _press_g()
	_check(gs.glow_enabled and game._env.glow_enabled, "G must switch glow back on at once")
	_check(status.text.contains("Glow (G): ON"), "status line must say Glow (G): ON again, says: " + status.text)
	await process_frame
	_check(is_same(warmup._kept[[1, true]], kept_on) and game._warmup == null, "glow on was warmed behind GET READY: switching back must start no warmup")

	# --- Crash, in the same level
	var ship: Node = game._ship
	var reset := [false]
	ship.exploded.connect(func(): reset[0] = true)
	_check(game._fx.crash_effects_left() == 0, "no crash effect may exist before a crash")
	ship.start_explosion()
	# Two fireballs, the sparks, the shock ring and the light flash
	_check(game._fx.crash_effects_left() == 5, "a crash must show its 5 effects, shows %d" % game._fx.crash_effects_left())
	var crash_msec := Time.get_ticks_msec()
	var shake_max := 0.0
	var shake_late := 0.0
	while not reset[0]:
		var shake: float = game._fx.shake_offset().length()
		if Time.get_ticks_msec() - crash_msec <= 350:
			shake_max = maxf(shake_max, shake)
		else:
			shake_late = maxf(shake_late, shake)
		await process_frame
	_check(shake_max > 0.0 and shake_max <= 0.2001, "the crash shake must move the camera by at most 0.2 m, moved %.3f" % shake_max)
	_check(shake_late == 0.0, "the crash shake must end within 0.35 s")
	_check(game._fx.crash_effects_left() == 0, "crash effects must be gone when the ship resets, %d left" % game._fx.crash_effects_left())

	# --- Crash with the wait skipped at once, while every effect still shows
	ship.start_explosion()
	_check(game._fx.crash_effects_left() == 5 and game._fx.shake_offset() != Vector3.ZERO, "a second crash must show its effects and shake")
	reset[0] = false
	ship.skip_wait()
	_check(reset[0], "skipping the crash wait must reset the ship at once")
	_check(game._fx.crash_effects_left() == 0, "crash effects must be gone when a skipped wait resets the ship, %d left" % game._fx.crash_effects_left())
	_check(game._fx.shake_offset() == Vector3.ZERO, "the crash shake must stop when a skipped wait resets the ship")

	# --- Gate hit: fly the flat track through its finish line at z = -71
	# (24 + 10 rows of 2 m, the line 5 m past the last row)
	game = await _load(4, "grid_bootstrap", FLAT_TRACK)
	await _wait_ready(game)
	var gate: Node3D = game._fx.gate_node()
	_check(gate.position.is_equal_approx(Vector3(11.0, 0.5, -70.0)), "flat track gate stands at %s" % gate.position)
	var flash: ColorRect = game._fx._flash
	var early := false
	while game._ship.global_position.z >= -71.0:
		if flash.color.a > 0.0 or not gate.visible or game._finishing:
			early = true
		await process_frame
	_check(not early, "the gate hit must not fire before the finish line")
	await process_frame
	_check(game._finishing, "the finish must start at the finish line")
	_check(flash.color.a > 0.0 and flash.color.a <= 0.38, "the screen must flash at up to 38%% white, alpha %.2f" % flash.color.a)
	_check(gate.visible, "the gate must still show as it flashes")
	await _wait_msec(400)
	_check(flash.color.a == 0.0, "the screen flash must be over 0.3 s after the hit, alpha %.2f" % flash.color.a)
	await _wait_msec(400)
	_check(not gate.visible, "the gate must be gone 0.67 s after the hit")
	_check(game._ship._state == game._ship.State.WARPING, "the warp-out must run after the gate hit")

	# --- The Worm theme has no glow
	gs.generated_content = ""
	game = await _load(7, "nebula_prelude", load("res://Scripts/level_generator.gd").generate({"length": 60, "min_height": 1,
		"max_height": 4, "tunnel_weight": 25, "narrow_weight": 10, "gap_weight": 5, "tunnel_lane_weight": 20,
		"sharpness": 0.10, "theme": 7, "seed": 4321}))
	_check(gs.glow_enabled and not game._env.glow_enabled, "the Worm theme must stay without glow")

	gs.generated_content = ""
	unload_current_scene()
	if _failed:
		quit(1)
	else:
		print("EFFECTS SMOKE OK")
		quit(0)

func _check_gate(game: Node, at: Vector3, track: String):
	var gate: Node3D = game._fx.gate_node()
	_check(gate != null and gate.position.is_equal_approx(at), "%s: gate must stand at %s, stands at %s" % [track, at, gate.position if gate else "nowhere"])
	if gate:
		_check(gate.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s: the gate must have no collision body" % track)
