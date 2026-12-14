# Jumping again right after a landing (GAAS-25): in every world, a tap from
# 150 ms before touchdown through the whole landing bounce jumps, and a Space
# held from anywhere in the air jumps on touchdown. Flies the real Ship.tscn
# over a flat floor with real key events.
#
# Run:  godot --headless --fixed-fps 60 --path . -s tests/test_jump_window.gd
# Pass: "JUMP WINDOW OK", exit code 0. --fixed-fps runs it faster than real
# time; without it the run takes about a quarter of an hour.
extends SceneTree

const WORLDS := ["Cosmic", "Nebula Run", "Solar Burn", "Dark Matter", "The Grid", "The Graveyard", "The Bloom", "Wormhole"]
# 150 ms at 60 ticks a second, the accepted tap buffer
const EARLY_TICKS := 9
const FLOOR_TOP := 0.5  # a height-1 tile
const REST_Y := 0.65    # ship centre resting on it

var _fails := 0

func _initialize():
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
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, FLOOR_TOP, 40)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, FLOOR_TOP / 2.0, 0)
	root.add_child(floor_body)

	for world in WORLDS.size():
		await _check_world(world)
	await _check_no_stale_hold()
	await _check_no_jump_off_an_edge(floor_body)
	await _check_normal_mode_height()

	print("JUMP WINDOW %s" % ("OK" if _fails == 0 else "FAIL (%d checks)" % _fails))
	quit(0 if _fails == 0 else 1)

func _key(pressed: bool):
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.physical_keycode = KEY_SPACE
	event.pressed = pressed
	Input.parse_input_event(event)

func _new_ship(world: int) -> CharacterBody3D:
	var ship: CharacterBody3D = load("res://Scenes/Ship.tscn").instantiate()
	ship.position = Vector3(0, 1.0, 0)
	ship.gravity = LevelGenerator.GROUP_GRAVITY[world]
	ship.jump_velocity = LevelGenerator.GROUP_JUMP_VELOCITY[world]
	root.add_child(ship)
	return ship

# Flies one ship. Space is down for the ticks in [down, up) of each pair in
# `presses`, counted as the ship reads them; tick 1 is the first flown tick.
# Returns the ticks the ship jumped on, the tick of each landing and the peak.
func _fly(ship: CharacterBody3D, presses: Array, ticks: int, on_tick := Callable()) -> Dictionary:
	var result := {"jumps": [], "landings": [], "peak": 0.0}
	# Let it settle on the floor before the clock starts
	ship.frozen = false
	for _i in 90:
		await physics_frame
	var down := false
	var airborne := false
	for tick in range(1, ticks + 1):
		var want := false
		for p in presses:
			want = want or (tick >= p[0] and tick < p[1])
		if want != down:
			down = want
			_key(down)
		if on_tick.is_valid():
			on_tick.call(tick)
		# physics_frame fires before the nodes' own tick: after the next one,
		# the ship has flown this tick
		await physics_frame
		await process_frame
		if is_equal_approx(ship.velocity.y, ship.jump_velocity):
			result.jumps.append(tick)
		if ship.is_on_floor() and airborne:
			result.landings.append(tick + 1)
		airborne = not ship.is_on_floor()
		result.peak = maxf(result.peak, ship.position.y)
	_key(false)
	for _i in 3:
		await physics_frame
	return result

# A fresh flight with these presses
func _flight(world: int, presses: Array, ticks: int) -> Dictionary:
	var ship := _new_ship(world)
	var result := await _fly(ship, presses, ticks)
	ship.queue_free()
	return result

func _check_world(world: int):
	var name: String = WORLDS[world]
	# One jump and no more input: when it lands, and when the bounce is over
	var single := await _flight(world, [[1, 2]], 400)
	if single.jumps != [1] or single.landings.size() < 2:
		_check(false, "%s: a single tap gives one jump and a bounce (jumps %s, landings %s)" % [name, single.jumps, single.landings])
		return
	var touchdown: int = single.landings[0]
	var bounce_end: int = single.landings[1]
	var after := touchdown + EARLY_TICKS + 2

	var lost: Array = []
	for tick in range(touchdown - EARLY_TICKS, bounce_end):
		var tap := await _flight(world, [[1, 2], [tick, tick + 1]], maxi(tick, touchdown) + 2)
		if tap.jumps != [1, maxi(tick, touchdown)]:
			lost.append(tick - touchdown)
	_check(lost.is_empty(), "%s: taps from 150 ms before touchdown through the bounce jump; lost at ticks %s from touchdown" % [name, lost])

	var early := await _flight(world, [[1, 2], [touchdown - EARLY_TICKS - 1, touchdown - EARLY_TICKS]], after)
	_check(early.jumps == [1], "%s: a tap more than 150 ms before touchdown does not jump (jumps %s)" % [name, early.jumps])

	for from in [3, touchdown / 2, touchdown - 1]:
		var held := await _flight(world, [[1, 2], [from, 1000]], after)
		_check(held.jumps == [1, touchdown], "%s: Space held from tick %d jumps on touchdown, tick %d (jumps %s)" % [name, from, touchdown, held.jumps])
	print("  %s: touchdown at tick %d, bounce over at %d" % [name, touchdown, bounce_end])

# Space held from the menu or the GET READY screen is not a press
func _check_no_stale_hold():
	var ship := _new_ship(1)
	_key(true)
	for _i in 3:
		await physics_frame
	var result := await _fly(ship, [[1, 60]], 60)
	_check(result.jumps == [], "Space held since before the run does not jump (jumps %s)" % [result.jumps])
	ship.queue_free()

# The bounce ends just below the landing height: bouncing off an edge into a
# gap gives no jump
func _check_no_jump_off_an_edge(floor_body: StaticBody3D):
	var single := await _flight(1, [[1, 2]], 120)
	var touchdown: int = single.landings[0]
	var ship := _new_ship(1)
	# Pull the floor away right after the bounce starts, then tap once the
	# ship is well below where it landed
	var gap := func(tick: int):
		if tick == touchdown + 1:
			floor_body.position.x = 100.0
	var late := touchdown + 40
	var result := await _fly(ship, [[1, 2], [late, late + 1]], late + 2, gap)
	_check(ship.position.y < REST_Y - 0.05, "the ship is below its landing height at the tap (y %.2f)" % ship.position.y)
	_check(result.jumps == [1], "no jump once the bounce has dropped into a gap (jumps %s)" % [result.jumps])
	ship.queue_free()
	floor_body.position.x = 0.0

# Jump heights are unchanged: in normal mode the coyote window covers the
# first ticks of a jump, and a held Space must not fire again there
func _check_normal_mode_height():
	root.get_node("GameState").classical_mode = false
	var tapped := await _flight(1, [[1, 2]], 40)
	var held := await _flight(1, [[1, 40]], 40)
	_check(absf(held.peak - tapped.peak) < 0.01, "normal mode: holding Space jumps no higher than a tap (tap %.2f, held %.2f)" % [tapped.peak, held.peak])
	root.get_node("GameState").classical_mode = true
