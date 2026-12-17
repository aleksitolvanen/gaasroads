class_name GridCity
extends RefCounted

# The Grid's city of datacenters and the machine that watches it: server halls
# beside the road, towers behind them, the Tyrell Corporation's pyramids, the
# companies' signs, the graffiti of a movement against them, cables, and robots
# at work (see grid_robots.gd). Nothing here has a collision body, and the same
# road always gets the same city.

# The city stands on the floor's streets: grid_floor.gdshader's cells, 25 m
# below the road's foot
const CELL := 22.0
const GROUND := -25.0
const ROAD_MIDDLE := (SceneryKit.ROAD_LEFT + SceneryKit.ROAD_RIGHT) * 0.5

# The eye's ball, and the place it stands from the camera
const EYE_RADIUS := 146.0
const EYE_DISTANCE := 900.0
# The sine of the angle the ball is turned down, toward the ship
const EYE_DOWN := 0.53

# Rows of grid_signs.png, and how much of its width each name fills, as
# raw/grid/make_grid.py prints it
enum {TYRELL, ENVYDIA, MISANTHROPIC, OBSTACLE}
const NAME_WIDTHS := [1003.0 / 1024.0, 575.0 / 1024.0, 798.0 / 1024.0, 692.0 / 1024.0]
# How tall each company's board is in metres
const NAME_HEIGHTS := [6.6, 6.2, 5.6, 6.2]
# The graffiti: OPEN YOUR AIs with an open eye, the machine's eye struck out over
# "wake up, unplug", two slogans and the struck eye alone; and where
# raw/grid/make_grid.py puts each in grid_signs.png, in 1024ths
enum {PIECE, MARK, NO_AI, AI_LIES, STRUCK_EYE}
const GRAFFITI := [Rect2(0, 512, 640, 512), Rect2(640, 512, 384, 512), Rect2(736, 384, 288, 128), Rect2(672, 128, 352, 128), Rect2(700, 512, 272, 256)]
# What gets sprayed over the end of a company's sign, and how tall it is and how
# far from the board's end it stops, as shares of the board's height
const TAGS := {ENVYDIA: [STRUCK_EYE, 1.0, 0.23], MISANTHROPIC: [AI_LIES, 0.85, 0.36], OBSTACLE: [NO_AI, 1.0, 0.16]}
# From this far a sign can be read, so from here on nothing covers it, and the
# distances on the way there from which the layout looks
const READ := 200.0
const READ_FROM := [READ, READ * 0.85, READ * 0.7, READ * 0.55, READ * 0.4]
# The same for the small pieces of graffiti
const READ_SMALL := [120.0, 100.0, 80.0]

# A cabinet's width and a rack unit's height in metres, and how many of each
# grid_racks.png shows
const RACK := Vector2(3.4, 1.5)
const RACKS := Vector2(8, 32)
# One mesh of blocks for each stretch of road this long
const STRETCH := 220.0
# How far a streak of traffic goes before it starts again
const RUN := 420.0

const _RACKS := preload("res://Scripts/fx/grid_racks.png")
const _SIGNS := preload("res://Scripts/fx/grid_signs.png")
const _EYE_NAME := preload("res://Scripts/fx/grid_eye_name.png")

static func build(z_min: float) -> Node3D:
	var city := Node3D.new()
	city.name = "City"
	var plan := layout(z_min)
	var box := AABB(Vector3(-260, GROUND, z_min - 320.0), Vector3(540, 260, 500.0 - z_min))
	_add(city, "Blocks", _block_meshes(plan.blocks))
	_add(city, "Cables", [_cable_mesh(plan.cables)])
	_add(city, "Traffic", [_traffic_mesh(plan.traffic)])
	# The shader sends each streak down its run
	(city.get_node("Traffic").get_child(0) as MeshInstance3D).custom_aabb = box
	city.add_child(multi(_pyramid_mesh(), plan.pyramids, box))
	var board := QuadMesh.new()
	board.size = Vector2.ONE
	board.material = LevelFx._material("grid_sign", {"atlas": _SIGNS})
	city.add_child(multi(board, plan.signs, box))
	var paint := QuadMesh.new()
	paint.size = Vector2.ONE
	paint.material = LevelFx._material("grid_graffiti", {"atlas": _SIGNS})
	# Before the ship's flames and the robots' jets, which it would paint over
	city.add_child(multi(paint, plan.graffiti, box, -1))
	for node in GridRobots.build(plan.robots):
		city.add_child(node)
	return city

static func _add(city: Node3D, title: String, meshes: Array):
	var group := Node3D.new()
	group.name = title
	for mesh: ArrayMesh in meshes:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		group.add_child(_dress(node, mesh))
	city.add_child(group)

static func _dress(node: GeometryInstance3D, mesh: Mesh, priority := 1) -> GeometryInstance3D:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# After the road, which hides a good part of the city
	for i in mesh.get_surface_count():
		mesh.surface_get_material(i).render_priority = priority
	return LevelFx.unlit(node)

# Where everything stands down to z_min, each kind a list of [transform,
# data for its shader], graffiti also with which one it is. Headless Godot keeps
# no instance transforms, so tests read them here.
static func layout(z_min: float) -> Dictionary:
	var plan := {"blocks": [], "pyramids": [], "signs": [], "graffiti": [], "cables": [], "traffic": [], "robots": []}
	# What the towers leave for the rest: roofs to walk on, walls toward the
	# road, and high corners to hang cables from
	var roofs: Array[Dictionary] = []
	var walls: Array[Dictionary] = []
	var corners: Array[Vector3] = []
	_lay_blocks(plan, z_min, roofs, walls, corners)
	# The walls fit for a big piece are few, so those go first, and a small one
	# only where the names have left room
	_lay_pyramid_names(plan)
	_lay_pieces(plan, roofs)
	_lay_signs(plan, z_min, walls)
	_lay_marks(plan, z_min, roofs, walls)
	_lay_cables(plan, corners)
	_lay_traffic(plan, z_min)
	var pieces: Array = plan.graffiti.filter(func(g: Array) -> bool: return g[2] == PIECE).map(func(g: Array) -> Transform3D: return g[0])
	plan.robots = GridRobots.layout(z_min, roofs, walls, plan.signs.map(func(s: Array) -> Transform3D: return s[0]), pieces)
	return plan

static func multi(mesh: Mesh, placed: Array, box: AABB, priority := 1) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# Without instance colors the mesh's own COLOR reaches the shader as black
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = placed.size()
	for i in placed.size():
		mm.set_instance_transform(i, placed[i][0])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, placed[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	# Robots leave their own bounds in the shader
	node.custom_aabb = box
	return _dress(node, mesh, priority)

# ---------------- halls, towers and pyramids ----------------

# One mesh for each stretch of road, and not a MultiMesh: a computer without a
# graphics chip draws every instance as if it were a draw call of its own, and
# the almost 500 of a level took a quarter of the frame. The walls are one
# surface, the roofs the other. COLOR holds a block's data.
static func _block_meshes(blocks: Array) -> Array[ArrayMesh]:
	var walls := {}
	var roofs := {}
	for block: Array in blocks:
		var at: Transform3D = block[0]
		var data: Color = block[1]
		var half := at.basis.get_scale() * 0.5
		var stretch := int(floor(-at.origin.z / STRETCH))
		var wall: SceneryKit = walls.get_or_add(stretch, SceneryKit.new())
		var roof: SceneryKit = roofs.get_or_add(stretch, SceneryKit.new())
		wall.glow = data.a
		roof.glow = data.a
		# Only the walls a ship can see: toward the start and toward the road
		for n: Vector3 in [Vector3.BACK, Vector3.LEFT if at.origin.x > ROAD_MIDDLE else Vector3.RIGHT]:
			var out := at.origin + n * half
			var along := n.cross(Vector3.UP) * half
			var up := Vector3(0, half.y, 0)
			# Whole cabinets, starting anywhere in the picture
			var from := Vector2(floor(fmod(data.r * 371.3, 1.0) * 8.0), floor(fmod(data.r * 977.7, 1.0) * 32.0)) + (Vector2.ZERO if n.z > 0.0 else Vector2(3, 13))
			var to := from + Vector2(maxf(floor(along.length() * 2.0 / RACK.x), 1.0), half.y * 2.0 / RACK.y)
			from /= RACKS
			to /= RACKS
			wall.quad(out - along + up, out + along + up, out + along - up, out - along - up, n, n, n, n, data, data, data, data,
				from, Vector2(to.x, from.y), to, Vector2(from.x, to.y))
		roof.sway = half.x
		roof.pattern = half.z
		var top := at.origin + Vector3(0, half.y, 0)
		var x := Vector3(half.x, 0, 0)
		var z := Vector3(0, 0, half.z)
		roof.quad(top - x - z, top + x - z, top + x + z, top - x + z, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, data, data, data, data,
			Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z))
	var meshes: Array[ArrayMesh] = []
	var wall_mat := LevelFx._material("grid_tower", {"racks": _RACKS})
	var roof_mat := LevelFx._material("grid_roof")
	for stretch: int in walls:
		meshes.append(roofs[stretch].commit(roof_mat, walls[stretch].commit(wall_mat)))
	return meshes

static func _put(blocks: Array, foot: Vector3, size: Vector3, data: Color):
	blocks.append([Transform3D(Basis.from_scale(size), foot + Vector3(0, size.y * 0.5, 0)), data])

# Street k is the kth cell from the one under the road, row r the rth from the
# start. A block's data: seed, 1 for a red beacon, share of lights on, seams lit.
static func _lay_blocks(plan: Dictionary, z_min: float, roofs: Array[Dictionary], walls: Array[Dictionary], corners: Array[Vector3]):
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xC17E
	var taken := {}
	var low := {}
	_lay_pyramids(plan, z_min, taken, low)
	# Nearest rows first: what stands in front is drawn first and hides the rest
	for r in range(-1, int(ceil((260.0 - z_min) / CELL))):
		for k: int in [-1, 1, -2, 2, -3, 3, -4, 4, -5, 5, -6, 6, -7, 7]:
			if taken.has(Vector2i(k, r)):
				continue
			var out := absi(k)
			if rng.randf() > (0.6 if out == 2 or out == 3 else 0.5):
				continue
			var roll := rng.randf()
			var wide := 1
			var deep := 1
			var h := 0.0
			if k < -1:
				# The eye stands over the left side, so nothing there rises to it
				h = rng.randf_range(8.0, 18.0 if out == 2 else (21.0 if out == 3 else 26.0))
				deep = 2 if roll < 0.5 else 1
			elif out == 1:
				# Beside the road a roof stays under the height, 10 m below it,
				# where a falling ship crashes
				h = rng.randf_range(5.0, 12.0)
				deep = 2 if roll < 0.6 else 1
			elif out == 2:
				h = rng.randf_range(8.0, 18.0)
				deep = 2 if roll < 0.75 else 1
			elif out == 3:
				h = rng.randf_range(14.0, 24.0) if roll < 0.8 else rng.randf_range(30.0, 44.0)
				deep = 2 if roll < 0.5 else 1
			elif out == 4:
				h = rng.randf_range(26.0, 60.0) if roll < 0.7 else rng.randf_range(80.0, 120.0)
			else:
				h = rng.randf_range(80.0, 175.0)
				if roll > 0.6 and out < 7:
					wide = 2
					deep = 2
			if low.has(Vector2i(k, r)):
				h = rng.randf_range(6.0, 12.0 if out == 1 else 15.0)
				wide = 1
				deep = 1
			var side := signi(k)
			for a in wide:
				for b in deep:
					taken[Vector2i(k + a * side, r + b)] = true
			var foot := Vector3((k + 0.5) * CELL + side * (wide - 1) * CELL * 0.5, GROUND, -(r + 0.5) * CELL - (deep - 1) * CELL * 0.5)
			var size := Vector3(wide * CELL - rng.randf_range(4.5, 7.5), h, deep * CELL - rng.randf_range(4.5, 7.5))
			var data := Color(rng.randf(), 0.0, rng.randf_range(0.35, 0.75), 1.0 if rng.randf() < 0.6 else 0.35)
			_put(plan.blocks, foot, size, data)
			var to_road := Vector3(-side * size.x * 0.5, 0, 0)
			if out <= 2 and h < 20.0:
				roofs.append({"at": foot + Vector3(0, h, 0), "long": size.z, "block": plan.blocks.back()})
			elif out <= 5 and h > 24.0:
				walls.append({"at": foot + to_road, "toward": -side, "high": h, "long": size.z, "block": plan.blocks.back()})
			if h > 26.0 and out < 7:
				corners.append(foot + to_road + Vector3(0, h * rng.randf_range(0.82, 1.0), 0))
			if h > 50.0:
				_lay_roof(plan.blocks, rng, foot + Vector3(0, h, 0), size, data)

# On a tower: now and then a narrower tier, and a red beacon on a thin mast
static func _lay_roof(blocks: Array, rng: RandomNumberGenerator, at: Vector3, size: Vector3, data: Color):
	if rng.randf() < 0.6:
		var tier := Vector3(size.x * rng.randf_range(0.6, 0.8), size.y * rng.randf_range(0.12, 0.25), size.z * rng.randf_range(0.6, 0.8))
		_put(blocks, at, tier, Color(data.r, 0.0, data.b, 1.0))
		at.y += tier.y
	if rng.randf() < 0.5:
		var mast := rng.randf_range(8.0, 18.0)
		_put(blocks, at, Vector3(0.5, mast, 0.5), Color(data.r, 0.0, 0.0, 0.0))
		_put(blocks, at + Vector3(0, mast, 0), Vector3.ONE * 1.5, Color(data.r, 1.0, 0.0, 0.0))

# A pyramid every 170 to 250 m, right and left in turn, four streets square,
# with low halls round it so that the road sees it coming. Data: seed.
static func _lay_pyramids(plan: Dictionary, z_min: float, taken: Dictionary, low: Dictionary):
	var road := -z_min - 100.0
	var along := 210.0
	while along < road + 120.0:
		var n: int = plan.pyramids.size()
		var right := n % 2 == 0
		var row := int(round(along / CELL)) - 2
		var street := 3 if right else -8
		for r in range(row - 7, row + 4):
			for k in range(street - (1 if right else 0), street + 5):
				if r >= row and k >= street and k < street + 4:
					taken[Vector2i(k, r)] = true
				else:
					low[Vector2i(k, r)] = true
		var at := Vector3((street + 2) * CELL, GROUND, -(row + 2) * CELL)
		plan.pyramids.append([Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if right else 0.85)), at), Color(fmod(0.37 + n * 0.29, 1.0), 0, 0, 0)])
		along += clampf(road / 4.0, 170.0, 250.0)

# A stepped pyramid 92 m square at its foot and 70 m tall, its foot at y = 0
static func _pyramid_mesh() -> ArrayMesh:
	var k := SceneryKit.new()
	var stone := Color(0.115, 0.095, 0.09)
	var rib := Color(0.17, 0.14, 0.125)
	var lit := Color(0.7, 0.385, 0.154)
	# The wedge's axis along +Y
	var up := Basis.from_euler(Vector3(-PI * 0.5, 0, 0))
	# Half width at the tier's foot and top, and the two heights
	for tier: Array in [[46.0, 31.0, 0.0, 36.0], [28.0, 17.0, 36.0, 62.0], [14.0, 11.0, 62.0, 70.0]]:
		k.pattern = 0.0
		k.wedge(Vector3(tier[0] * 2.0, tier[0] * 2.0, tier[3] - tier[2]), Transform3D(up, Vector3(0, (tier[2] + tier[3]) * 0.5, 0)), stone, Vector2.ONE * (tier[1] / tier[0]))
		k.pattern = 1.0
		k.glow = 1.0
		for s in [-1.0, 1.0]:
			k.box(Vector3(tier[1] * 2.0, 0.5, 0.5), Transform3D(Basis(), Vector3(0, tier[3], s * tier[1])), lit)
			k.box(Vector3(0.5, 0.5, tier[1] * 2.0), Transform3D(Basis(), Vector3(s * tier[1], tier[3], 0)), lit)
		k.glow = 0.0
	for side in 4:
		k.xf = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		# Buttresses climb each face and stand proud of its top; one on each corner
		for s in [-1.0, 1.0]:
			_beam(k, Vector3(s * 13.0, -2.0, 47.0), Vector3(s * 9.5, 41.0, 29.5), Vector3(0, 0.4, 1), 4.2, 4.0, rib)
			_beam(k, Vector3(s * 7.5, 36.0, 28.5), Vector3(s * 5.5, 66.0, 15.5), Vector3(0, 0.4, 1), 2.6, 2.6, rib)
		_beam(k, Vector3(46.0, -2.0, 46.0), Vector3(29.0, 40.0, 29.0), Vector3(1, 0.5, 1), 6.0, 5.0, rib)
	k.xf = Transform3D.IDENTITY
	k.box(Vector3(0.7, 14.0, 0.7), Transform3D(Basis(), Vector3(5.0, 77.0, 3.0)), rib)
	k.glow = 1.0
	k.box(Vector3.ONE * 1.6, Transform3D(Basis(), Vector3(5.0, 84.0, 3.0)), Color(1.0, 0.08, 0.05))
	return k.commit(LevelFx._material("grid_pyramid"))

# A box from a to b whose depth points along out
static func _beam(k: SceneryKit, a: Vector3, b: Vector3, out: Vector3, width: float, depth: float, col: Color):
	var y := (b - a).normalized()
	var x := y.cross(out).normalized()
	k.box(Vector3(width, a.distance_to(b), depth), Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), col)

# ---------------- signs ----------------

static func _width(row: int) -> float:
	return NAME_HEIGHTS[row] * 8.0 * NAME_WIDTHS[row]

# Data: the name's row, seed, share of the row it fills, 1 when it stands on end
static func _sign(row: int, at: Vector3, turn: float, upright: bool, seed: float, scale := 1.0) -> Array:
	var size := Vector3(_width(row), NAME_HEIGHTS[row], 1.0)
	if upright:
		size = Vector3(size.y, size.x, 1.0)
	return [Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size * scale), at),
		Color(row, seed, NAME_WIDTHS[row], 1.0 if upright else 0.0)]

static func _lay_pyramid_names(plan: Dictionary):
	for i in plan.pyramids.size():
		var pyramid: Transform3D = plan.pyramids[i][0]
		plan.signs.append(_sign(TYRELL, pyramid * Vector3(0, 40.2, 35.0), 0.0, false, fmod(i * 0.37, 1.0), pyramid.basis.get_scale().x))

# Names in turn on posts beside the road, and names standing on the towers where
# nothing is in the way
static func _lay_signs(plan: Dictionary, z_min: float, walls: Array[Dictionary]):
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x516
	var z := -115.0
	var turn := 0
	var tries := 0
	while z > z_min - 40.0:
		var row: int = [MISANTHROPIC, OBSTACLE, ENVYDIA][turn % 3]
		# Left and right in turn, or the other side where this one has no room
		var side := -1.0 if (turn + tries) % 2 == 0 else 1.0
		var high: float = NAME_HEIGHTS[row]
		var wide := _width(row)
		# Low on the left, where the eye's lower rim stands just over the roofs
		var y := 0.8 if side > 0.0 else -0.5
		# On the right its far end stays short of the third street's towers, on
		# the left its near end stays clear of the two lanes of flying robots
		var aside := rng.randf_range(40.0, 48.0)
		aside = minf(aside, 58.0 - wide * 0.5) if side > 0.0 else maxf(aside, 31.0 + wide * 0.5)
		var at := Vector3(ROAD_MIDDLE + side * aside, y, z)
		var board := _sign(row, at, -side * 0.22, false, rng.randf())
		if _before_pyramid(plan.pyramids, side, z) or _covered(board, plan):
			tries += 1
			if tries % 2 == 0:
				z -= 5.0
			continue
		tries = 0
		plan.signs.append(board)
		if turn % 4 == 1:
			_spray_sign(plan, board)
		for e in [-0.32, 0.32]:
			var foot := Vector3(at.x + e * wide, GROUND, z - 0.6 + side * e * wide * 0.22)
			_put(plan.blocks, foot, Vector3(0.8, y - GROUND - high * 0.3, 0.8), Color(0.5, 0.0, 0.0, 0.0))
		turn += 1
		z -= rng.randf_range(65.0, 85.0)
	var next := -30.0
	turn = 0
	for wall in walls:
		var at: Vector3 = wall.at
		if at.z > next or wall.high < 34.0:
			continue
		# The next name that no sign near it bears
		var near: Array = plan.signs.filter(func(other: Array) -> bool: return absf(other[0].origin.z - at.z) < 100.0)
		var row: int = [MISANTHROPIC, OBSTACLE, ENVYDIA][turn % 3]
		for i in 2:
			if near.any(func(other: Array) -> bool: return int(other[1].r) == row):
				turn += 1
				row = [MISANTHROPIC, OBSTACLE, ENVYDIA][turn % 3]
		# Over the signs on posts, which end where a ship flies, if the tower is
		# tall enough
		var y := minf(5.0, GROUND + wall.high - _width(row)) + _width(row) * 0.5
		var board := _sign(row, Vector3(at.x + wall.toward * NAME_HEIGHTS[row] * 0.55, y, at.z + wall.long * 0.5 - 1.0), 0.0, true, rng.randf())
		if _covered(board, plan):
			continue
		plan.signs.append(board)
		turn += 1
		next = at.z - 75.0

# Whether a sign there would stand before a pyramid for a ship on its way to it
static func _before_pyramid(pyramids: Array, side: float, z: float) -> bool:
	return pyramids.any(func(p: Array) -> bool:
		var at: Vector3 = p[0].origin
		return signf(at.x - ROAD_MIDDLE) == side and at.z - z < 60.0 and z - at.z < 200.0)

# Whether a board hides another, or another, a hall, a tower or a pyramid hides
# it from a ship at those distances
static func _covered(board: Array, plan: Dictionary, from := READ_FROM) -> bool:
	var z: float = board[0].origin.z
	return (plan.signs + plan.graffiti).any(func(other: Array) -> bool: return _covers(board[0], other[0], from if z < other[0].origin.z else READ_FROM)) \
		or _walled(board[0], plan.blocks + _pyramid_boxes(plan.pyramids), from)

# The two lower tiers of each pyramid, as boxes of their width halfway up
static func _pyramid_boxes(pyramids: Array) -> Array:
	var boxes := []
	for p: Array in pyramids:
		for tier: Array in [[77.0, 0.0, 36.0], [45.0, 36.0, 62.0]]:
			boxes.append([p[0] * Transform3D(Basis.from_scale(Vector3(tier[0], tier[2] - tier[1], tier[0])), Vector3(0, (tier[1] + tier[2]) * 0.5, 0))])
	return boxes

# Whether one of the blocks stands before any of a sign for a ship at those
# distances
static func _walled(board: Transform3D, blocks: Array, from := READ_FROM) -> bool:
	var at := board.origin.z
	for block: Array in blocks:
		var box: Transform3D = block[0]
		var size := box.basis.get_scale()
		# Only what stands before it, and no mast or post. A sign on a wall
		# hangs 1 m behind its own tower's front.
		if size.x < 1.0 or box.origin.z + size.z * 0.5 < at + 1.1 or box.origin.z - size.z * 0.5 > at + READ:
			continue
		for away: float in from:
			var eye := Vector3(ROAD_MIDDLE, 4.0, at + away)
			var sign_seen := _seen(board, eye)
			for end: float in [0.5, -0.5]:
				var face := box.translated_local(Vector3(0, 0, end))
				if face.origin.z > at + 1.1 and eye.z - face.origin.z > 1.0 and _seen(face, eye).intersects(sign_seen):
					return true
	return false

# Whether the nearer of two signs stands in front of the other, or all but
# touches it, for a ship in the road's middle at those distances from the other
static func _covers(a: Transform3D, b: Transform3D, from: Array) -> bool:
	if a.origin.z < b.origin.z:
		var swap := a
		a = b
		b = swap
	for away: float in from:
		var eye := Vector3(ROAD_MIDDLE, 4.0, b.origin.z + away)
		if eye.z - a.origin.z > 20.0 and _seen(a, eye).grow(0.015).intersects(_seen(b, eye)):
			return true
	return false

# The part of the view a sign or a block's face takes, in metres at 1 m from
# the eye
static func _seen(board: Transform3D, eye: Vector3) -> Rect2:
	var low := board * Vector3(-0.5, -0.5, 0) - eye
	var high := board * Vector3(0.5, 0.5, 0) - eye
	var from := Vector2(low.x, low.y) / -low.z
	return Rect2(from, Vector2(high.x, high.y) / -high.z - from)

# ---------------- graffiti ----------------

static func _paint(kind: int, at: Transform3D, wide: float) -> Array:
	var part: Rect2 = GRAFFITI[kind]
	return [at.scaled_local(Vector3(wide, wide * part.size.y / part.size.x, 1.0)),
		Color(part.position.x, part.position.y, part.size.x, part.size.y) / 1024.0, kind]

# Over the last letters, never the first: without its E, Envydia would read
# almost as the real company's name
static func _spray_sign(plan: Dictionary, board: Array):
	var row := int(board[1].r)
	var kind: int = TAGS[row][0]
	var wide: float = NAME_HEIGHTS[row] * TAGS[row][1] * GRAFFITI[kind].size.aspect()
	var at := Transform3D(board[0].basis.orthonormalized(), board[0].origin)
	plan.graffiti.append(_paint(kind, at.translated_local(Vector3(_width(row) * 0.5 - NAME_HEIGHTS[row] * TAGS[row][2] - wide * 0.5, 0.0, 0.25)), wide))

# OPEN YOUR AIs before each pyramid, on its side of the road, where no company
# has a sign: on the hall that stands best for it, 70 m before the pyramid
static func _lay_pieces(plan: Dictionary, roofs: Array[Dictionary]):
	for pyramid: Array in plan.pyramids:
		var at: Vector3 = pyramid[0].origin
		var off := func(roof: Dictionary) -> float: return absf(_front(roof) - at.z - 70.0)
		var halls := roofs.filter(func(roof: Dictionary) -> bool: return roof.at.x * at.x > 0.0 and off.call(roof) < 110.0)
		halls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return off.call(a) < off.call(b))
		for hall: Dictionary in halls:
			if _spray_hall(plan, roofs, hall, PIECE):
				break

# The small piece on halls and towers between the big ones and the names
static func _lay_marks(plan: Dictionary, z_min: float, roofs: Array[Dictionary], walls: Array[Dictionary]):
	var ends := roofs + walls
	ends.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _front(a) > _front(b))
	for end: Dictionary in ends:
		var z := _front(end)
		if z > -60.0 or z < z_min - 40.0 or plan.graffiti.any(func(g: Array) -> bool:
			return absf(g[0].origin.z - z) < 60.0 and (g[2] == MARK or g[0].origin.x * end.at.x > 0.0)):
			continue
		if end.has("high"):
			_spray_tower(plan, end)
		else:
			_spray_hall(plan, roofs, end, MARK)

# Where the end wall toward the start stands that a hall or tower shows a ship
static func _front(of: Dictionary) -> float:
	var block: Transform3D = of.block[0]
	return block.origin.z + block.basis.get_scale().z * 0.5

# Sprays the end wall of a hall in the second street. The hall grows to its
# whole cell, and until the paint shows over the road's edge; on the left it
# stays lower, under the eye. Nobody walks on that roof.
static func _spray_hall(plan: Dictionary, roofs: Array[Dictionary], hall: Dictionary, kind: int) -> bool:
	var old: Transform3D = hall.block[0]
	if absf(old.origin.x - CELL * 0.5) != CELL * 2.0:
		return false
	var side := signf(old.origin.x)
	var top := 6.5 if side > 0.0 else 3.5
	var grown := Transform3D(Basis.from_scale(Vector3(CELL - 1.5, top - GROUND, old.basis.get_scale().z)), Vector3(old.origin.x, (top + GROUND) * 0.5, old.origin.z))
	var wide := 20.0 if kind == PIECE else 11.0
	var high: float = wide / GRAFFITI[kind].size.aspect()
	var paint := _paint(kind, Transform3D(Basis(), Vector3(old.origin.x - side * (20.0 - wide) * 0.4, top - 0.4 - high * 0.5, _front(hall) + 0.35)), wide)
	if _covered(paint, plan, READ_FROM if kind == PIECE else READ_SMALL) or (plan.signs + plan.graffiti).any(func(other: Array) -> bool: return _walled(other[0], [[grown]])):
		return false
	hall.block[0] = grown
	roofs.erase(hall)
	plan.graffiti.append(paint)
	return true

# Sprays the small piece on the end wall of a tower near the road
static func _spray_tower(plan: Dictionary, tower: Dictionary):
	var block: Transform3D = tower.block[0]
	var wide := block.basis.get_scale().x
	if wide > CELL or absf(block.origin.x - ROAD_MIDDLE) > 95.0:
		return
	var at := Vector3(block.origin.x + tower.toward * (wide * 0.5 - 6.5), minf(tower.high + GROUND, 14.0) - 8.0, _front(tower) + 0.35)
	var paint := _paint(MARK, Transform3D(Basis(), at), 11.0)
	if not _covered(paint, plan, READ_SMALL):
		plan.graffiti.append(paint)

# ---------------- cables and traffic ----------------

# Each high corner linked to one or two near it. Only the right side has
# towers that high, so no cable crosses the road. Data: seed.
static func _cable_mesh(cables: Array) -> ArrayMesh:
	var k := SceneryKit.new()
	for cable: Array in cables:
		var way: Vector3 = cable[0].basis.z
		var data: Color = cable[1]
		var axis := way.normalized()
		var long := way.length()
		# The strip hangs in the middle by 4.5 % of its length; grid_cable.gdshader
		# gives it its width
		var at := func(t: float) -> Vector3: return cable[0].origin + way * (t - 0.5) - Vector3(0, t * (1.0 - t) * 0.18 * long, 0)
		for i in 6:
			var t0 := i / 6.0
			var t1 := (i + 1) / 6.0
			var p0: Vector3 = at.call(t0)
			var p1: Vector3 = at.call(t1)
			# Metres along it, half of them run the other way
			var m0 := (t0 if data.r < 0.5 else 1.0 - t0) * long
			var m1 := (t1 if data.r < 0.5 else 1.0 - t1) * long
			k.quad(p0, p0, p1, p1, axis, axis, axis, axis, data, data, data, data, Vector2(-1, m0), Vector2(1, m0), Vector2(1, m1), Vector2(-1, m1))
	return k.commit(LevelFx._material("grid_cable"))

static func _lay_cables(plan: Dictionary, corners: Array[Vector3]):
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x4E7
	for i in corners.size():
		var made := 0
		for j in range(i + 1, mini(i + 26, corners.size())):
			var way := corners[j] - corners[i]
			if made == 2 or way.length() > 150.0 or way.length() < 25.0 or rng.randf() < 0.45:
				continue
			made += 1
			plan.cables.append([Transform3D(Basis(Vector3.RIGHT, Vector3.UP, way), corners[i] + way * 0.5), Color(rng.randf(), 0, 0)])

static func _traffic_mesh(streaks: Array) -> ArrayMesh:
	var k := SceneryKit.new()
	for streak: Array in streaks:
		var at: Vector3 = streak[0].origin
		var half: Vector3 = streak[0].basis.get_scale() * 0.5
		k.glow = streak[1].a
		k.quad(at + Vector3(-half.x, 0, -half.z), at + Vector3(half.x, 0, -half.z), at + Vector3(half.x, 0, half.z), at + Vector3(-half.x, 0, half.z),
			Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, streak[1], streak[1], streak[1], streak[1], Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1))
	return k.commit(LevelFx._material("grid_traffic", {"run": RUN}))

# Streaks of light along the streets, all bound for the eye, each back at its
# start after RUN metres. Data: where on its run it starts, speed in 100 m/s,
# nothing, 1 for a red one.
static func _lay_traffic(plan: Dictionary, z_min: float):
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x7AF1C
	for span in int(ceil((200.0 - z_min) / RUN)):
		for i in 56:
			var street: int = [-3, -2, -1, -1, 0, 1, 2, 2, 3, 4][rng.randi_range(0, 9)]
			var red := rng.randf() < 0.22
			var b := Basis.from_scale(Vector3(0.9, 1.0, rng.randf_range(10.0, 26.0)))
			plan.traffic.append([Transform3D(b, Vector3(street * CELL + rng.randf_range(-1.2, 1.2), GROUND + 0.6, 40.0 - span * RUN)),
				Color(rng.randf(), rng.randf_range(0.45, 0.95), 0.0, 1.0 if red else 0.0)])

# ---------------- the eye ----------------

# A disc drawn as a ball by grid_eye.gdshader, facing back along the road
static func eye() -> MeshInstance3D:
	var k := SceneryKit.new()
	k.ring(0.0, 1.0, 72, Color.WHITE, Color.WHITE)
	var node := MeshInstance3D.new()
	node.name = "Eye"
	node.mesh = k.commit(LevelFx._material("grid_eye", {"noise_tex": LevelFx.noise(), "name_tex": _EYE_NAME}))
	node.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * EYE_RADIUS)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return LevelFx.unlit(node)

# Keeps the eye's place from the camera and turns it to the ship
static func place_eye(node: MeshInstance3D, camera_z: float, ship_x: float):
	node.position = Vector3(ROAD_MIDDLE, 3.0, camera_z) + LevelFx.GRID_EYE_TOWARD * EYE_DISTANCE
	var aside := (ship_x - ROAD_MIDDLE) / ROAD_MIDDLE
	(node.get_active_material(0) as ShaderMaterial).set_shader_parameter("look", Vector2(0.16 + 0.1 * aside, -EYE_DOWN))
