# Ship smoke test: flies a generated Worm-theme track on autopilot through a
# twin-bore jump, a crash and the restart, then presses E once and ends on the
# Hammer hull. Each check states a point agreed for the ship's redesign:
#   - a fresh start shows the new hull: one mesh instance, at most four
#     surfaces, under 1,000 triangles
#   - banking turns only the drawn hull (roll up to 15 degrees, yaw up to 6,
#     pitch -0.22 to 0.26 rad); the body and its collision box stay level
#   - wingtip ribbons live 0.11 s and never streak across a wormhole jump, a
#     crash or a restart
#   - a crash breaks the hull into separate flying pieces
#   - the nine older hulls follow in the E cycle, with no banking and no lights
# or for the owner's later ask, to tell the speed by the middle flame's color:
#   - blue at 12, yellow at 21, red at 30 and a mix in between, with the engine
#     glow in step, and blue again after a crash
#   - Hammer, the one hull with a flame between two others, changes that one only
#   - flames, engine glow and ribbons are drawn after Nebula Run's see-through
#     road, which used to hide them now and then
#
# Run:  godot --headless --path . -s tests/smoke_ship.gd
# Pass: "SHIP SMOKE OK", exit code 0.
extends SceneTree

# A Worm-theme track with twin bores, as the custom settings generate it
const WORM_PARAMS := {"length": 200, "min_height": 1, "max_height": 4, "tunnel_weight": 25, "narrow_weight": 10,
	"gap_weight": 5, "tunnel_lane_weight": 20, "sharpness": 0.10, "theme": 7, "seed": 4}
const MAX_ROLL := deg_to_rad(15.0)
const MAX_YAW := deg_to_rad(6.0)
const MIN_PITCH := -0.22
const MAX_PITCH := 0.26
const RIBBON_LIFE := 0.11  # seconds
# Units a ribbon's bounds may exceed the wingspan plus what its life covers:
# banking swings the tips. The shortest streak across a jump is 6 units.
const RIBBON_SLACK := 0.3
const ANGLE_EPS := 0.0005
const DEADLINE_TICKS := 3600  # a passing run takes about 900
# The colors agreed for a speed: core, middle and outer cone, engine glow
const FLAME_AT := {
	12: [Color(1, 1, 1), Color(0.4, 0.75, 1), Color(0.15, 0.35, 0.95), Color(0.35, 0.7, 1)],
	21: [Color(1, 1, 0.72), Color(1, 0.95, 0.15), Color(1, 0.8, 0), Color(1, 0.85, 0.12)],
	24: [Color(1, 0.97, 0.684), Color(1, 0.68, 0.09), Color(0.91, 0.368, 0), Color(1, 0.55, 0.084)],
	30: [Color(1, 0.68, 0.56), Color(1, 0.1, 0.05), Color(0.85, 0, 0.03), Color(1, 0.08, 0.04)],
}
const FLAME_SPEEDS := [12, 21, 24, 30]
const COLOR_EPS := 0.002
const NEBULA_RUN := 1

enum { LOAD, FLY_TO_JUMP, AFTER_JUMP, CRASHED, RESTARTED, FLAME_COLORS, OLD_HULL, HAMMER, DONE }

var _phase := LOAD
var _tick := 0
var _phase_tick := 0
var _fails := 0
var _reported := {}

var _shape_at_ready: Transform3D
var _hull_width := 0.0
var _max_roll := 0.0
var _roll_at_max := 0.0
var _sideways_at_max := 0.0
var _min_pitch := 0.0
var _max_pitch := 0.0
var _last_x := 0.0
var _last_delta := 0.0
var _ribbon_was_live := false
var _ribbon_live_after_restart := false
var _pieces: Array = []

func _check(cond: bool, what: String, found := ""):
	if cond or _reported.has(what):
		return
	_reported[what] = true
	_fails += 1
	printerr("FAIL: %s%s (tick %d)" % [what, found, _tick])

func _finish():
	_phase = DONE
	print("SHIP SMOKE %s" % ("OK" if _fails == 0 else "FAIL (%d checks)" % _fails))
	quit(0 if _fails == 0 else 1)

func _game():
	var game = current_scene
	if game == null or game.get_class() != "Node3D":
		return null
	return game

func _enter(phase: int):
	_phase = phase
	_phase_tick = _tick

func _triangles(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var index = arrays[Mesh.ARRAY_INDEX]
		if index != null and index.size() > 0:
			n += index.size() / 3
		else:
			n += arrays[Mesh.ARRAY_VERTEX].size() / 3
	return n

func _physics_process(_delta) -> bool:
	_tick += 1
	if _tick > DEADLINE_TICKS:
		_check(false, "finished in time", ", stuck in phase %d" % _phase)
		_finish()
		return true
	if _phase == LOAD:
		if _tick == 1:
			# Crash debris and exhaust flicker draw from the global RNG
			seed(20260)
			var gs = root.get_node("GameState")
			gs.is_endless = false
			gs.generated_content = LevelGenerator.generate(WORM_PARAMS)
			gs.selected_group = 7
			gs.autopilot = true
			change_scene_to_file("res://Scenes/Game.tscn")
		var loading = _game()
		if loading != null and loading._level_ready:
			_check_hull(loading._ship)
			_enter(FLY_TO_JUMP)
			# The rest of the flight reads the new hull's pivot and lights
			if _fails > 0:
				_finish()
		return false
	var game = _game()
	if game == null:
		return false
	var ship = game._ship
	match _phase:
		FLY_TO_JUMP:
			_check_banking(ship)
		AFTER_JUMP:
			_check_banking(ship)
			if _tick - _phase_tick == 20:
				_crash(ship)
		CRASHED:
			if _tick - _phase_tick == 30:
				_check_pieces_fly()
			if ship.visible:
				_check_flame(ship, 0, 12, "after a crash")
				_enter(RESTARTED)
		RESTARTED:
			_check_banking(ship)
			if _tick - _phase_tick == 150:
				print("banking: roll up to %.1f degrees, pitch %.2f to %.2f rad" % [rad_to_deg(_max_roll), _min_pitch, _max_pitch])
				_check(_ribbon_live_after_restart, "ribbons came back after the restart")
				_check(_max_roll > deg_to_rad(5.0), "hull rolled at least 5 degrees in a turn", ", most seen %.1f" % rad_to_deg(_max_roll))
				_check(signf(_roll_at_max) == -signf(_sideways_at_max), "hull rolls into the turn")
				_check(_max_pitch > 0.05 or _min_pitch < -0.05, "hull pitched with climb or fall")
				_check_limits(ship)
				_check_drawn_after_road(ship)
				_hold_speed(ship, FLAME_SPEEDS[0])
				_enter(FLAME_COLORS)
		FLAME_COLORS:
			var i := _tick - _phase_tick - 1
			_check_flame(ship, 0, FLAME_SPEEDS[i], "on the left")
			_check_flame(ship, 1, FLAME_SPEEDS[i], "on the right")
			if i + 1 < FLAME_SPEEDS.size():
				_hold_speed(ship, FLAME_SPEEDS[i + 1])
			else:
				_press_e()
				_enter(OLD_HULL)
		OLD_HULL:
			if _tick - _phase_tick < 3:
				return false
			_check(ship._ship_parts.size() > 1, "E switched to an older, many-part hull")
			_check(ship._lights == null, "older hull has no lights")
			_check(ship._visual.rotation == Vector3.ZERO, "older hull does not bank")
			_check(ship.rotation == Vector3.ZERO, "ship body stays level")
			if _tick - _phase_tick == 150:
				_check(ShipDesigns.STYLE_COUNT == 10, "E cycles ten hulls: the new one and the older nine")
				root.get_node("GameState").ship_style = ShipDesigns.STYLE_HAMMER
				_hold_speed(ship, 30)
				_enter(HAMMER)
		HAMMER:
			_check(ship._exhaust.get_child_count() == 3, "Hammer has three flames")
			_check_flame(ship, 0, 12, "of Hammer's left side at full speed")
			_check_flame(ship, 1, 30, "in Hammer's middle")
			_check_flame(ship, 2, 12, "of Hammer's right side at full speed")
			_finish()
	return false

func _process(delta) -> bool:
	var game = _game()
	if game == null or _phase == LOAD or _phase == DONE:
		return false
	var ship = game._ship
	var jumped := absf(ship.global_position.x - _last_x) > 3.0
	_last_x = ship.global_position.x
	if _phase == FLY_TO_JUMP and jumped:
		_check(_ribbon_was_live, "ribbons were lit going into the jump")
		_enter(AFTER_JUMP)
	if ship._lights != null:
		_check_ribbon(ship, maxf(delta, _last_delta))
	_last_delta = delta
	return false

func _check_hull(ship):
	_check(ship._ship_parts.size() == 1, "default hull is one mesh instance", ", found %d" % ship._ship_parts.size())
	var mesh: Mesh = ship._ship_parts[0].mesh
	_check(mesh.get_surface_count() <= 4, "hull has at most 4 surfaces", ", found %d" % mesh.get_surface_count())
	var triangles := _triangles(mesh)
	_check(triangles > 0 and triangles < 1000, "hull is under 1,000 triangles", ", found %d" % triangles)
	_check(ship._lights != null, "default hull has lights")
	_hull_width = mesh.get_aabb().size.x
	_shape_at_ready = ship.get_node("CollisionShape3D").transform
	_last_x = ship.global_position.x
	print("hull: %d surfaces, %d triangles, %.2f wide" % [mesh.get_surface_count(), triangles, _hull_width])

func _check_banking(ship):
	var turn: Vector3 = ship._visual.rotation
	_check(ship.rotation == Vector3.ZERO, "ship body stays level while the hull banks")
	_check(ship.get_node("CollisionShape3D").transform == _shape_at_ready, "collision box stays put while the hull banks")
	_check(absf(turn.z) <= MAX_ROLL + ANGLE_EPS, "roll stays within 15 degrees")
	_check(absf(turn.y) <= MAX_YAW + ANGLE_EPS, "yaw stays within 6 degrees")
	_check(turn.x >= MIN_PITCH - ANGLE_EPS and turn.x <= MAX_PITCH + ANGLE_EPS, "pitch stays within -0.22 to 0.26 rad")
	if absf(turn.z) > _max_roll:
		_max_roll = absf(turn.z)
		_roll_at_max = turn.z
		_sideways_at_max = ship.velocity.x
	_min_pitch = minf(_min_pitch, turn.x)
	_max_pitch = maxf(_max_pitch, turn.x)

# The autopilot's flight stays inside the limits; this holds the hull at full
# sideways speed in a climb, then a fall, far past them
func _check_limits(ship):
	ship._vertical_velocity = 40.0
	for i in 120:
		ship._bank(1.0, 1.0 / 60.0)
	var turn: Vector3 = ship._visual.rotation
	_check(absf(absf(turn.z) - MAX_ROLL) < ANGLE_EPS, "full sideways speed rolls the hull 15 degrees", ", found %.2f" % rad_to_deg(turn.z))
	_check(absf(absf(turn.y) - MAX_YAW) < ANGLE_EPS, "full sideways speed yaws the hull 6 degrees", ", found %.2f" % rad_to_deg(turn.y))
	_check(absf(turn.x - MAX_PITCH) < ANGLE_EPS, "a fast climb pitches the hull 0.26 rad", ", found %.3f" % turn.x)
	ship._vertical_velocity = -40.0
	for i in 120:
		ship._bank(-1.0, 1.0 / 60.0)
	turn = ship._visual.rotation
	_check(absf(turn.x - MIN_PITCH) < ANGLE_EPS, "a fast fall pitches the hull -0.22 rad", ", found %.3f" % turn.x)
	_check(ship.rotation == Vector3.ZERO, "ship body stays level at the limits")

# The next tick draws the ship at exactly this speed
func _hold_speed(ship, speed: float):
	ship.acceleration = 0.0
	ship.current_speed = speed

# colors_of names the speed whose agreed colors the flame must show
func _check_flame(ship, nozzle: int, colors_of: int, where: String):
	var expected: Array = FLAME_AT[colors_of]
	var found: Array = []
	for cone in ship._exhaust.get_child(nozzle).get_children():
		found.append(cone.mesh.material.albedo_color)
	if ship._lights != null:
		found.append(ship._lights._halos[nozzle].mesh.material.albedo_color)
	_check(found.size() >= 3, "flame %s has three cones" % where)
	for i in found.size():
		var off := Vector3(found[i].r - expected[i].r, found[i].g - expected[i].g, found[i].b - expected[i].b)
		_check(off.length() < COLOR_EPS, "flame %s, %s: the color agreed for speed %d" % [where, ["core", "middle cone", "outer cone", "engine glow"][i], colors_of],
			", found %s against %s" % [found[i], expected[i]])

func _check_drawn_after_road(ship):
	# Loaded here: LevelFx names an autoload, which is not there yet when this
	# script compiles
	var level_fx: GDScript = load("res://Scripts/fx/level_fx.gd")
	var road: int = level_fx.tile_material(NEBULA_RUN, 1, 0.0).render_priority
	for holder in ship._exhaust.get_children():
		for cone in holder.get_children():
			_check(cone.mesh.material.render_priority > road, "flame is drawn after the road")
	for halo in ship._lights._halos:
		_check(halo.mesh.material.render_priority > road, "engine glow is drawn after the road")
	_check(ship._lights.ribbon_material_in_use().render_priority > road, "ribbons are drawn after the road")

# A ribbon holds at most RIBBON_LIFE of flight (or one frame, when a frame
# takes longer than that), so its bounds are capped by the ship's top speeds
func _check_ribbon(ship, frame: float):
	var ribbon: ImmediateMesh = ship._lights._ribbon_mesh
	var live := ribbon.get_surface_count() > 0
	_ribbon_was_live = live
	if not live:
		return
	if _phase == RESTARTED:
		_ribbon_live_after_restart = true
	_check(_phase != CRASHED, "ribbons are cut while the ship is wrecked")
	var window := maxf(RIBBON_LIFE, frame)
	var box := ribbon.get_aabb()
	var widest := _hull_width + LevelGenerator.SHIP_LATERAL_SPEED * window + RIBBON_SLACK
	var longest := LevelGenerator.SHIP_MAX_SPEED * window + RIBBON_SLACK
	_check(box.size.x <= widest, "ribbon is no wider than its life allows", ": %.2f against %.2f" % [box.size.x, widest])
	_check(box.size.z <= longest, "ribbon is no longer than its life allows", ": %.2f against %.2f" % [box.size.z, longest])

func _crash(ship):
	ship.start_explosion()
	_check(ship._lights._ribbon_mesh.get_surface_count() == 0, "crash cuts the ribbons at once")
	for halo in ship._lights._halos:
		_check(not halo.visible, "crash puts the engine glow out")
	_pieces = ship._debris.duplicate()
	_check(_pieces.size() > 1, "crash breaks the hull into pieces", ", found %d" % _pieces.size())
	print("crash: %d pieces" % _pieces.size())
	_enter(CRASHED)

func _check_pieces_fly():
	var spread := 0.0
	for a in _pieces:
		for b in _pieces:
			spread = maxf(spread, a.global_position.distance_to(b.global_position))
	_check(spread > 1.0, "pieces fly apart", ", furthest pair %.2f apart" % spread)

func _press_e():
	var press := InputEventKey.new()
	press.keycode = KEY_E
	press.pressed = true
	Input.parse_input_event(press)
