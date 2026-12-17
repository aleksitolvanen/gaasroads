# Nebula Run's slippery tiles (GROUP_SLIDE), on the real Ship.tscn over a flat
# floor at full speed: after the steering key is let go the ship drifts 1.35
# tiles there and stops at once in every other world, a jump keeps the sideways
# speed the ship really has, and a wall stops the slide.
#
# Run:  godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s tests/test_slide.gd
# Pass: "SLIDE OK", exit code 0.
extends SceneTree

const NEBULA := 1
const TILE := 2.0
# The slide asked for: tiles drifted after letting go at full speed
const DRIFT_TILES := 1.35

var _fails := 0

func _initialize():
	_run()

func _check(cond: bool, what: String):
	if not cond:
		_fails += 1
		printerr("FAIL: " + what)

func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	root.add_child(body)
	return body

func _run():
	await process_frame
	var gs = root.get_node("GameState")
	gs.autopilot = false
	gs.sfx_enabled = false
	gs.classical_mode = true
	_box(Vector3(200, 0.5, 2000), Vector3(0, 0.25, -900))

	for world in LevelGenerator.GROUP_GRAVITY.size():
		var ship := await _new_ship(world)
		await _hold("ui_right", 120)
		var at: float = ship.position.x
		await _ticks(1)
		var first: float = ship.position.x - at
		await _ticks(179)
		var drifted: float = (ship.position.x - at) / TILE
		if world == NEBULA:
			_check(absf(drifted - DRIFT_TILES) < 0.08, "Nebula Run: the ship drifts %.2f tiles after the key is let go (got %.2f)" % [DRIFT_TILES, drifted])
		else:
			_check(absf(first) < 0.001 and absf(drifted) < 0.001, "world %d: the ship stops sideways on the next tick (%.3f m, then %.3f tiles)" % [world, first, drifted])
		ship.queue_free()

	await _check_jump()
	await _check_wall()
	print("SLIDE %s" % ("OK" if _fails == 0 else "FAIL (%d checks)" % _fails))
	quit(0 if _fails == 0 else 1)

func _new_ship(world: int) -> CharacterBody3D:
	var ship: CharacterBody3D = load("res://Scenes/Ship.tscn").instantiate()
	ship.position = Vector3(0, 0.65, 0)
	ship.gravity = LevelGenerator.GROUP_GRAVITY[world]
	ship.jump_velocity = LevelGenerator.GROUP_JUMP_VELOCITY[world]
	ship.slide = LevelGenerator.GROUP_SLIDE[world]
	root.add_child(ship)
	ship.current_speed = ship.max_speed
	ship.frozen = false
	await _ticks(10)
	return ship

# physics_frame fires before the nodes' own tick, so n awaits after a change
# leave the ship n ticks further once process_frame has passed
func _ticks(n: int):
	for _i in n:
		await physics_frame
	await process_frame

func _hold(action: String, ticks: int):
	Input.action_press(action)
	await _ticks(ticks)
	Input.action_release(action)

# Six ticks of steering leave the ship well short of the key's speed; the jump
# carries that speed, whatever is steered in the air
func _check_jump():
	var ship := await _new_ship(NEBULA)
	Input.action_press("ui_right")
	await _ticks(6)
	var real: float = ship.velocity.x
	Input.action_press("ui_accept")
	await _ticks(2)
	Input.action_release("ui_accept")
	Input.action_release("ui_right")
	var locked: float = ship.velocity.x
	await _hold("ui_left", 20)
	var steered: float = ship.lateral_speed * 0.6
	_check(not ship.is_on_floor(), "the ship is in the air")
	_check(real > 1.0 and real < steered * 0.5, "after six ticks the ship is still gathering speed (%.2f of %.2f m/s)" % [real, steered])
	_check(locked >= real and locked < steered * 0.6, "the jump keeps the real sideways speed, not the key's (%.2f before, %.2f in the air)" % [real, locked])
	_check(is_equal_approx(ship.velocity.x, locked), "steering in the air changes nothing (%.2f, then %.2f)" % [locked, ship.velocity.x])
	ship.queue_free()

func _check_wall():
	var ship := await _new_ship(NEBULA)
	var wall := _box(Vector3(1, 4, 2000), Vector3(6, 2, -900))
	await _hold("ui_right", 120)
	_check(ship.position.x > 4.5 and ship.position.x < 5.5, "the ship is against the wall (x %.2f)" % ship.position.x)
	wall.free()
	var at: float = ship.position.x
	await _ticks(30)
	_check(absf(ship.position.x - at) < 0.02, "the wall stopped the slide (the ship went %.2f m on once it was gone)" % (ship.position.x - at))
	ship.queue_free()
