class_name GridRobots
extends RefCounted

# The Grid's robots: one two-legged machine that walks on the halls' roofs,
# rides lifts up the towers or flies beside the road, with a load in its arms.
# grid_robot.gdshader moves the legs, the jets and the whole machine, so no
# script runs for them.

enum Way {WALKS, RIDES, FLIES}
enum Cargo {CHIP, GRAPHICS_CARD, SERVER_RACK}

# One draw for each stretch of road this long, shown while it is this near
const STRETCH := 100.0
const SEE := 330.0

# The mesh's parts, as the shader knows them from UV2.y
const _BODY := 0.0
const _THIGH := 1.0  # and 2 for the right one
const _SHIN := 3.0  # and 4
const _CARGO := 6.0
const _HEAD := 7.0
const _JET := 8.0
const _LIFT := 9.0

static func build(robots: Array) -> Array[MultiMeshInstance3D]:
	var stretches := {}
	for robot: Array in robots:
		var at: Vector3 = robot[0].origin
		# A walker or flyer is filed under the middle of its beat
		if _way(robot) != Way.RIDES:
			at.z -= robot[1].g * 0.5
		(stretches.get_or_add(int(floor(-at.z / STRETCH)), []) as Array).append(robot)
	var nodes: Array[MultiMeshInstance3D] = []
	var mesh := _mesh()
	for key: int in stretches:
		# A flyer's beat reaches up to 95 m out of its stretch
		var node := GridCity.multi(mesh, stretches[key], AABB(Vector3(-190, GridCity.GROUND, -(key + 1) * STRETCH - 100.0), Vector3(400, 120, STRETCH + 200.0)))
		node.visibility_range_end = SEE
		nodes.append(node)
	return nodes

static func _way(robot: Array) -> int:
	return int(robot[1].a) % 4

static func cargo(robot: Array) -> int:
	return int(robot[1].a) / 4

# Data: where on its beat it starts, the beat in metres, speed in m/s, its way
# of moving + 4 x its cargo
static func _robot(rng: RandomNumberGenerator, at: Transform3D, beat: float, speed: float, way: Way) -> Array:
	return [at, Color(rng.randf(), beat, speed, way + 4 * rng.randi_range(0, 2))]

# No walker may hide one of the names or of the pieces, the big graffiti. A flyer
# passes in a moment, so only on the left it keeps clear, and of the pieces alone.
static func layout(z_min: float, roofs: Array[Dictionary], walls: Array[Dictionary], names: Array, pieces: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xB06
	var robots: Array = []
	for roof in roofs:
		var s := rng.randf_range(1.25, 1.55)
		var beat: float = roof.long - 4.5 * s
		if beat < 8.0 or rng.randf() < 0.35:
			continue
		var at: Vector3 = roof.at + Vector3(rng.randf_range(-3.0, 3.0), 0.0, beat * 0.5)
		var walker := _robot(rng, Transform3D(Basis.from_scale(Vector3.ONE * s), at), beat, rng.randf_range(2.6, 4.0), Way.WALKS)
		if not _hides(walker[0], beat, names + pieces):
			robots.append(walker)
	for wall in walls:
		if rng.randf() < 0.4:
			continue
		var s := rng.randf_range(1.5, 1.9)
		# Facing the road, its back to the wall
		var b := Basis(Vector3.UP, -wall.toward * PI * 0.5) * Basis.from_scale(Vector3.ONE * s)
		var at: Vector3 = wall.at + Vector3(wall.toward * 1.5 * s, 6.0, rng.randf_range(-4.0, 4.0))
		robots.append(_robot(rng, Transform3D(b, at), minf(wall.high - 18.0, 60.0), rng.randf_range(4.0, 7.0), Way.RIDES))
	# Flyers, each beat in a lane no other shares. On the right eight lanes
	# above the signs; on the left two low ones, so none crosses the eye's name,
	# and only where none passes before a big piece of graffiti
	var lane := [0, 0]
	var z := -10.0
	while z > z_min:
		var right := rng.randf() < 0.5
		var share := rng.randf()
		var b := Basis.from_scale(Vector3.ONE * rng.randf_range(1.15, 1.4))
		var l: int = lane[0]
		var at := Vector3(-12.0 - 5.5 * l, -5.0, z)
		var beat := lerpf(45.0, 68.0, share)
		if right or _hides(Transform3D(b, at), beat, pieces):
			l = lane[1]
			lane[1] = (l + 3) % 8
			at = Vector3(31.0 + 6.0 * (l % 4), 8.5 + 7.5 * (l / 4), z)
			beat = lerpf(110.0, 190.0, share)
		else:
			lane[0] = 1 - l
		robots.append(_robot(rng, Transform3D(b, at), beat, rng.randf_range(14.0, 22.0), Way.FLIES))
		z -= rng.randf_range(35.0, 60.0)
	return robots

# Whether a robot passes before one of the boards anywhere on its beat, for a
# ship on the road that can read the board
static func _hides(at: Transform3D, beat: float, boards: Array) -> bool:
	# A little more than its body, which ends 5 m up
	var body := at * Transform3D(Basis.from_scale(Vector3(4.6, 6.0, 1.0)), Vector3(0, 2.8, 0))
	var steps := ceili(beat / 5.0)
	for board: Transform3D in boards:
		if at.origin.z < board.origin.z or at.origin.z - beat > board.origin.z + GridCity.READ:
			continue
		for away: float in GridCity.READ_FROM:
			var eye := Vector3(GridCity.ROAD_MIDDLE, 4.0, board.origin.z + away)
			var board_seen := GridCity._seen(board, eye)
			for i in steps + 1:
				var there := body.translated(Vector3(0, 0, -beat * i / steps))
				if there.origin.z > board.origin.z and eye.z - there.origin.z > 1.0 and GridCity._seen(there, eye).intersects(board_seen):
					return true
	return false

# One robot, 5 m tall before its scale, its feet at y = 0, facing -Z
static func _mesh() -> ArrayMesh:
	var k := SceneryKit.new()
	var steel := Color(0.32, 0.35, 0.41)
	var plate := Color(0.23, 0.255, 0.31)
	var dark := Color(0.085, 0.095, 0.12)
	var worn := Color(0.50, 0.215, 0.045)
	# The wedge's axis along +Y
	var up := Basis.from_euler(Vector3(-PI * 0.5, 0, 0))
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis(), Vector3(x, y, z))
	k.pattern = _BODY
	# Pelvis, waist, chest, neck
	k.box(Vector3(1.25, 0.5, 0.85), at.call(0, 2.4, 0), dark)
	k.box(Vector3(0.75, 0.4, 0.6), at.call(0, 2.8, 0), dark)
	k.wedge(Vector3(1.35, 0.95, 1.35), Transform3D(up, Vector3(0, 3.6, 0)), steel, Vector2(1.5, 1.2))
	k.box(Vector3(0.5, 0.25, 0.5), at.call(0, 4.35, -0.05), dark)
	# Power pack
	k.box(Vector3(1.35, 1.15, 0.5), at.call(0, 3.65, 0.78), plate)
	for side: float in [-1.0, 1.0]:
		# Its nozzle
		k.xf = at.call(side * 0.4, 2.7, 0.8)
		k.lathe(PackedVector2Array([Vector2(0.3, 0), Vector2(0.17, 0.4)]), 6, [dark, dark])
		k.xf = Transform3D.IDENTITY
		# An arm, bent round the load
		k.box(Vector3(0.75, 0.8, 1.0), at.call(side * 1.42, 4.0, 0.0), worn)
		k.box(Vector3(0.42, 0.95, 0.46), at.call(side * 1.5, 3.2, 0.05), dark)
		var elbow := Vector3(side * 1.5, 2.75, 0.15)
		var hand := Vector3(side * 1.22, 2.7, -1.75)
		k.wedge(Vector3(0.44, 0.46, elbow.distance_to(hand)), Transform3D(Basis.looking_at(hand - elbow), (elbow + hand) * 0.5), steel, Vector2(1.35, 1.35))
	for leg in 2:
		var side := -1.0 if leg == 0 else 1.0
		k.pattern = _THIGH + leg
		k.box(Vector3(0.58, 1.0, 0.66), at.call(side * 0.55, 1.8, 0), plate)
		k.pattern = _SHIN + leg
		k.wedge(Vector3(0.78, 0.86, 1.1), Transform3D(up, Vector3(side * 0.58, 0.85, 0)), steel, Vector2(0.72, 0.72))
		k.box(Vector3(0.85, 0.34, 1.35), at.call(side * 0.58, 0.17, -0.2), dark)
	k.pattern = _HEAD
	k.wedge(Vector3(0.95, 0.9, 0.7), Transform3D(up, Vector3(0, 4.8, -0.1)), steel, Vector2(0.8, 0.8))
	k.pattern = _JET
	for side: float in [-1.0, 1.0]:
		k.xf = at.call(side * 0.4, 0.9, 0.8)
		k.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.2, 1.3), Vector2(0.26, 1.85)]), 5, [dark, dark, dark])
	k.xf = Transform3D.IDENTITY
	k.pattern = _LIFT
	k.box(Vector3(4.0, 0.35, 3.8), at.call(0, -0.18, -0.5), dark)
	# A unit box, which the shader shapes into the chip, the card or the rack
	k.pattern = _CARGO
	k.box(Vector3.ONE, Transform3D.IDENTITY, dark)
	return k.commit(LevelFx._material("grid_robot"))
