class_name DarkFleet
extends RefCounted

# Dark Matter's armada: a dreadnought with its escorts, the fighters and the
# black hole behind the finish. Every ship is one mesh of one surface and all
# of them share one material, drawn by hull.gdshader: a ship is one draw call
# and the armada one shader program. Ships fly nose first toward -Z, like the
# player. Nothing here has a collision body.

# No ship of a fleet comes nearer the road's edge than this, drift included
const CLEAR := 15.0
# The black hole stands this far behind the finish
const HOLE_BEHIND := 900.0
# Radius of the hole's shadow, as a share of half its quad's width
const SHADOW := 0.2

const HULL := Color(0.36, 0.33, 0.46)
const DARK := Color(0.21, 0.19, 0.29)
const ARMOUR := Color(0.2, 0.35, 0.37)
const BONE := Color(0.56, 0.54, 0.62)
const GREEN := Color(0.25, 1.0, 0.5)
const RED := Color(1.0, 0.16, 0.08)
const VIOLET := Color(0.62, 0.3, 1.0)
const WHITE := Color(0.9, 0.97, 1.0)
const AMBER := Color(1.0, 0.6, 0.12)

static var _meshes := {}
static var _material: ShaderMaterial

# One material for every ship: the shader warmup draws each material it finds
static func material() -> ShaderMaterial:
	if _material == null:
		_material = LevelFx._material("hull")
	return _material

static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var k := SceneryKit.new()
		match kind:
			"dreadnought":
				_dreadnought(k)
			"cruiser":
				_cruiser(k)
			"collector":
				_collector(k)
			_:
				_fighter(k)
		_meshes[kind] = k.commit(material())
	return _meshes[kind]

static func _t(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))

# A wedge's narrow end forward
static func _nose(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), at)

# A wedge's narrow end out to one side; roll lifts (+) or drops (-) the tip
static func _out(side: float, at: Vector3, lift := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, side * lift) * Basis(Vector3.UP, side * PI * 0.5), at)

# A wedge's narrow end up; its y size runs fore and aft
static func _up(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at)

static func _light(k: SceneryKit, size: Vector3, at: Vector3, col: Color, pulsing := false):
	k.glow = 1.0
	k.pattern = 3.0 if pulsing else 2.0
	k.box(size, Transform3D(Basis(), at), col)
	k.glow = 0.0
	k.pattern = 0.0

static func _ball(k: SceneryKit, at: Vector3, r: float, col: Color, sides := 12):
	var prof := PackedVector2Array()
	var cols := []
	for i in 9:
		var a := PI * i / 8.0
		prof.append(Vector2(r * sin(a), -r * cos(a)))
		cols.append(col)
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(), at)
	k.glow = 1.0
	k.pattern = 3.0
	k.lathe(prof, sides, cols)
	k.glow = 0.0
	k.pattern = 0.0
	k.xf = keep

# A hoop of tube around centre; axis 0 lies flat, 1 stands across the ship,
# 2 stands along it
static func _hoop(k: SceneryKit, centre: Vector3, r: float, thick: float, axis: int, col: Color, steps := 24, sides := 6):
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in steps + 1:
		var a := TAU * i / steps
		var c := cos(a) * r
		var s := sin(a) * r
		match axis:
			0:
				path.append(centre + Vector3(c, 0, s))
			1:
				path.append(centre + Vector3(c, s, 0))
			_:
				path.append(centre + Vector3(0, s, c))
		radii.append(thick)
	k.tube(path, radii, sides, col, col)

# An engine bell opening aft, with its fire inside
static func _engine(k: SceneryKit, at: Vector3, r: float, depth: float, fire: Color):
	var keep := k.xf
	k.xf = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	k.lathe(PackedVector2Array([Vector2(r * 0.7, 0.0), Vector2(r, depth)]), 10, [DARK, BONE])
	k.glow = 1.0
	k.pattern = 3.0
	k.ring(0.0, r * 0.84, 10, Color(1.0, 0.85, 0.7), fire, depth * 0.6)
	k.glow = 0.0
	k.pattern = 0.0
	k.xf = keep

static func _dreadnought(k: SceneryKit):
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xD4EAD
	# Three hulls stacked, each tapering to the prow
	k.pattern = 1.0
	k.wedge(Vector3(24, 7, 62), _nose(Vector3(0, 0, -1)), HULL, Vector2(0.42, 0.5))
	k.pattern = 0.0
	k.wedge(Vector3(13, 5, 52), _nose(Vector3(0, -5.6, 3)), DARK, Vector2(0.3, 0.4), Vector2(0, 1.2))
	k.wedge(Vector3(15, 3.2, 40), _nose(Vector3(0, 4.8, 6)), ARMOUR, Vector2(0.45, 0.6), Vector2(0, -0.6))

	for side in [-1.0, 1.0]:
		# The forked prow and the lance rails inside it
		k.box(Vector3(5.5, 4.4, 9), _t(side * 8.2, -0.4, -27), ARMOUR)
		k.wedge(Vector3(3.8, 3.2, 38), _nose(Vector3(side * 8.2, -0.4, -45)), HULL, Vector2(0.2, 0.3), Vector2(side * 1.4, 0))
		k.wedge(Vector3(1.6, 5.0, 16), _nose(Vector3(side * 8.2, 1.4, -36)), ARMOUR, Vector2(0.4, 0.15), Vector2(side * 0.6, -2.0))
		_light(k, Vector3(0.35, 0.8, 28), Vector3(side * 6.0, -0.4, -44), GREEN, true)
		_light(k, Vector3(1.1, 1.1, 1.1), Vector3(side * 6.8, -0.4, -64.2), GREEN)

		# Wings in three tiers
		k.wedge(Vector3(30, 1.8, 30), _out(side, Vector3(side * 26, 0.2, 8)), HULL, Vector2(0.3, 0.45), Vector2(-side * 12.0, 0))
		k.wedge(Vector3(20, 0.9, 16), _out(side, Vector3(side * 19, 1.5, 7)), ARMOUR, Vector2(0.4, 1.0), Vector2(-side * 6.0, 0))
		k.wedge(Vector3(16, 1.2, 22), _out(side, Vector3(side * 20, 7.0, 18), 0.3), ARMOUR, Vector2(0.3, 0.5), Vector2(-side * 8.0, 0))
		k.wedge(Vector3(13, 1.0, 20), _out(side, Vector3(side * 16.5, -6.5, 14), -0.5), DARK, Vector2(0.25, 0.5), Vector2(-side * 7.0, 0))
		for i in 4:
			_light(k, Vector3(1.3, 0.3, 1.3), Vector3(side * (15.0 + i * 6.5), -0.85, 7.0 + i * 2.6), GREEN)
		# Wingtip pod with its own engine
		k.wedge(Vector3(3.6, 3.6, 22), _nose(Vector3(side * 41, 0.2, 19)), ARMOUR, Vector2(0.15, 0.15))
		_engine(k, Vector3(side * 41, 0.2, 30), 1.7, 2.0, RED)
		_light(k, Vector3(0.9, 0.9, 0.9), Vector3(side * 41, 0.2, 7.6), WHITE)

		# Turrets on the main deck
		for tz in [8.0, 21.0]:
			k.box(Vector3(3.2, 1.3, 3.2), _t(side * 8.2, 4.1, tz), DARK)
			k.box(Vector3(0.45, 0.45, 5.5), _t(side * 8.9, 4.4, tz - 3.6), BONE)
			k.box(Vector3(0.45, 0.45, 5.5), _t(side * 7.5, 4.4, tz - 3.6), BONE)
		# Hangar slots in the flanks
		_light(k, Vector3(0.6, 2.2, 9.0), Vector3(side * 10.7, -0.8, 19), Color(0.45, 1.0, 0.75))

	# The lance emitter between the forks
	_ball(k, Vector3(0, -0.4, -35.5), 2.5, VIOLET)
	k.box(Vector3(13, 1.2, 2.2), _t(0, -0.4, -33.6), DARK)

	# Citadel: a stepped tower with the bridge window and three spires
	k.pattern = 1.0
	k.box(Vector3(10, 5, 14), _t(0, 8.6, 13), HULL)
	k.box(Vector3(7, 4.5, 9), _t(0, 13.2, 14.5), ARMOUR)
	k.pattern = 0.0
	k.wedge(Vector3(5, 3, 7), _nose(Vector3(0, 16.8, 15)), DARK, Vector2(0.5, 0.3))
	_light(k, Vector3(7.3, 0.9, 0.4), Vector3(0, 14.2, 9.9), GREEN)
	for s in [[-3.0, 19.0, 17.0, 9.0], [3.0, 19.0, 17.0, 9.0], [0.0, 23.5, 19.0, 15.0]]:
		k.wedge(Vector3(0.9, 0.9, s[3]), _up(Vector3(s[0], s[1], s[2])), BONE, Vector2(0.12, 0.12))
		_light(k, Vector3(0.6, 0.6, 0.6), Vector3(s[0], s[1] + s[3] * 0.5 + 0.2, s[2]), RED, true)

	# Deck machinery
	for i in 18:
		var sz := Vector3(rng.randf_range(1.5, 4.5), rng.randf_range(0.8, 2.4), rng.randf_range(2.0, 6.0))
		var z := rng.randf_range(-12.0, 4.0)
		var reach := 2.0 + (z + 14.0) * 0.14
		k.box(sz, _t(rng.randf_range(-reach, reach), 6.2 + sz.y * 0.5, z), [HULL, DARK, ARMOUR][i % 3])

	# The dark-matter core under the keel, in its cage
	var core := Vector3(0, -13.2, 6)
	_ball(k, core, 4.0, VIOLET, 14)
	_hoop(k, core, 9.5, 0.9, 0, HULL)
	_hoop(k, core, 5.3, 0.3, 1, DARK, 20, 5)
	_hoop(k, core, 5.3, 0.3, 2, DARK, 20, 5)
	for a in 4:
		var ang := PI * 0.25 + a * PI * 0.5
		var foot := Vector3(cos(ang) * 9.5, 0, sin(ang) * 9.5)
		k.tube(PackedVector3Array([core + foot, Vector3(foot.x * 0.42, -8.0, 6 + foot.z * 0.6)]), PackedFloat32Array([0.7, 0.9]), 6, HULL, DARK)
		_light(k, Vector3(0.8, 0.8, 0.8), core + foot * 1.1, VIOLET, true)

	# Belly lights
	for bz in [-17.0, -10.0, 21.0, 26.0]:
		_light(k, Vector3(4.0 if bz < 0.0 else 8.0, 0.3, 0.9), Vector3(0, -8.0 + (0.5 if bz < 0.0 else 0.0), bz), GREEN)

	# Engine block: three great bells and two small
	k.box(Vector3(22, 9, 9), _t(0, -0.5, 33), DARK)
	k.box(Vector3(26, 2.0, 5), _t(0, -0.5, 33), ARMOUR)
	for e in [[-7.0, 1.4, 2.7], [0.0, 1.4, 2.7], [7.0, 1.4, 2.7], [-3.5, -3.4, 1.7], [3.5, -3.4, 1.7]]:
		_engine(k, Vector3(e[0], e[1], 37.5), e[2], 3.2, RED)

static func _cruiser(k: SceneryKit):
	k.pattern = 1.0
	k.wedge(Vector3(6, 2.6, 24), _nose(Vector3(0, 0, -3)), HULL, Vector2(0.12, 0.3))
	k.box(Vector3(7, 3.4, 7), _t(0, 0, 11), DARK)
	k.pattern = 0.0
	k.wedge(Vector3(4, 1.2, 14), _nose(Vector3(0, 1.6, 0)), ARMOUR, Vector2(0.3, 0.5))
	k.box(Vector3(2.6, 1.6, 3.6), _t(0, 2.6, 8), HULL)
	_light(k, Vector3(2.7, 0.4, 0.3), Vector3(0, 2.9, 6.1), GREEN)
	# Dorsal fin, swept back
	k.wedge(Vector3(0.5, 8, 6), _up(Vector3(0, 5.4, 11)), ARMOUR, Vector2(0.6, 0.3), Vector2(0, -3))
	for side in [-1.0, 1.0]:
		# Outriggers on struts, and a blade canted down under each
		k.wedge(Vector3(1.8, 1.8, 14), _nose(Vector3(side * 6.2, -0.8, 5)), HULL, Vector2(0.15, 0.2))
		k.box(Vector3(4.5, 0.5, 3), _t(side * 3.6, -0.6, 8), DARK)
		k.wedge(Vector3(5, 0.4, 6), _out(side, Vector3(side * 5.5, -2.6, 9), -0.7), ARMOUR, Vector2(0.3, 1.0), Vector2(-side * 2.0, 0))
		_engine(k, Vector3(side * 6.2, -0.8, 12), 0.8, 0.9, RED)
		_light(k, Vector3(0.5, 0.5, 0.5), Vector3(side * 6.2, -0.8, -2.2), WHITE)
	_engine(k, Vector3(-1.7, 0, 14.5), 1.3, 1.4, RED)
	_engine(k, Vector3(1.7, 0, 14.5), 1.3, 1.4, RED)
	_light(k, Vector3(0.7, 0.4, 0.7), Vector3(0, -1.5, -2), AMBER)
	_light(k, Vector3(0.7, 0.4, 0.7), Vector3(0, -1.9, 9), AMBER)
	_light(k, Vector3(0.5, 0.5, 1.2), Vector3(0, 0, -15.3), GREEN, true)

# A collector: a ring of vanes around a spine, gathering dark matter
static func _collector(k: SceneryKit):
	k.pattern = 1.0
	k.wedge(Vector3(3.4, 3.4, 22), _nose(Vector3.ZERO), HULL, Vector2(0.3, 0.3))
	k.pattern = 0.0
	k.box(Vector3(4.4, 4.4, 4), _t(0, 0, 9), DARK)
	var hub := Vector3(0, 0, 2)
	_hoop(k, hub, 8.0, 0.8, 1, ARMOUR)
	_hoop(k, hub + Vector3(0, 0, 1.6), 6.6, 0.35, 1, DARK, 20, 5)
	for i in 8:
		var a := TAU * i / 8.0
		var at := Vector3(cos(a) * 8.0, sin(a) * 8.0, 2)
		if i % 2 == 0:
			# Spokes
			k.tube(PackedVector3Array([Vector3(cos(a) * 1.5, sin(a) * 1.5, 2), at]), PackedFloat32Array([0.55, 0.4]), 5, DARK, ARMOUR)
		k.wedge(Vector3(1.1, 1.1, 7), _nose(at + Vector3(0, 0, -2.5)), HULL, Vector2(0.2, 0.2))
		_light(k, Vector3(0.5, 0.5, 0.5), at * 0.86 + Vector3(0, 0, 0.3), VIOLET, true)
	_ball(k, Vector3(0, 0, -12.2), 1.5, VIOLET, 10)
	_engine(k, Vector3(0, 0, 11), 1.7, 1.6, RED)

static func _fighter(k: SceneryKit):
	k.wedge(Vector3(1.9, 0.8, 5.6), _nose(Vector3(0, 0, -0.4)), HULL, Vector2(0.12, 0.35))
	k.wedge(Vector3(1.0, 0.6, 2.0), _nose(Vector3(0, 0.6, 0.3)), DARK, Vector2(0.4, 0.3))
	_light(k, Vector3(0.6, 0.16, 1.0), Vector3(0, 0.86, 0.0), Color(0.6, 1.0, 0.8))
	for side in [-1.0, 1.0]:
		# Twin prongs, swept wings and canted tail fins
		k.wedge(Vector3(0.44, 0.36, 4.2), _nose(Vector3(side * 1.8, -0.05, -1.9)), ARMOUR, Vector2(0.2, 0.3))
		k.wedge(Vector3(2.9, 0.16, 2.3), _out(side, Vector3(side * 1.7, 0, 1.1)), HULL, Vector2(0.35, 1.0), Vector2(-side * 1.1, 0))
		k.wedge(Vector3(0.14, 1.7, 1.4), Transform3D(Basis(Vector3.BACK, -side * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(side * 0.95, 0.85, 1.9)), DARK, Vector2(0.5, 0.4), Vector2(0, -0.6))
		_light(k, Vector3(0.24, 0.24, 0.36), Vector3(side * 1.8, -0.05, -4.1), GREEN)
	_light(k, Vector3(1.1, 0.42, 0.24), Vector3(0, 0, 2.5), GREEN, true)

static func _ship(kind: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 1100.0
	return LevelFx.unlit(node) as MeshInstance3D

static func fighter() -> MeshInstance3D:
	var node := _ship("fighter")
	node.visibility_range_end = 0.0
	return node

# One fleet under ship_root, which stands on the given side of the road (+1
# right, -1 left): the dreadnought and six escorts adrift around it. Draws
# from rng in the order the mothership it replaces did, so everything made
# after it stays where it was.
static func fleet(ship_root: Node3D, rng: RandomNumberGenerator, side: float):
	ship_root.add_child(_ship("dreadnought"))
	# x runs away from the road
	var offsets := [
		Vector3(-38, 14, -58), Vector3(44, -6, -20), Vector3(-30, 34, 30),
		Vector3(60, 26, 34), Vector3(-46, -14, 44), Vector3(20, 44, -50),
	]
	for i in offsets.size():
		var escort := _ship("collector" if i % 3 == 2 else "cruiser")
		escort.rotation_degrees = Vector3(rng.randf_range(-8, 8), rng.randf_range(-40, 40) * 0.35, rng.randf_range(-8, 8))
		var drift_offset := Vector3(rng.randf_range(-8, 8), rng.randf_range(-4, 4), rng.randf_range(-6, 6))
		var drift_time := rng.randf_range(8.0, 15.0)
		var home: Vector3 = offsets[i] * Vector3(side, 1, 1)
		# An escort on the road's side of the dreadnought is moved straight out
		# from the road until both ends of its drift stand clear of it
		var short := 0.0
		for at: Vector3 in [home, home + drift_offset]:
			var box := ship_root.transform * Transform3D(escort.basis, at) * escort.mesh.get_aabb()
			short = maxf(short, _short(box, side))
		home += ship_root.basis.inverse() * Vector3(side * short, 0, 0)
		escort.position = home
		ship_root.add_child(escort)
		var drift := escort.create_tween().set_loops()
		drift.tween_property(escort, "position", home + drift_offset, drift_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		drift.tween_property(escort, "position", home, drift_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# How far a box in world space is short of standing CLEAR metres outside the
# road's edge on its side; zero when it stands clear
static func _short(box: AABB, side: float) -> float:
	if side > 0.0:
		return maxf(SceneryKit.ROAD_RIGHT + CLEAR - box.position.x, 0.0)
	return maxf(box.end.x - (SceneryKit.ROAD_LEFT - CLEAR), 0.0)

# The black hole: one quad facing down the road, HOLE_BEHIND metres behind
# the finish at end_z. It has no pull and nothing to hit.
static func black_hole(end_z: float) -> MeshInstance3D:
	# The hole grows as the finish nears. A longer road starts further from
	# it, so it is made larger there: its shadow is big from the first metre.
	var grown := sqrt((absf(end_z) + HOLE_BEHIND) / 1400.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2600.0 * grown
	quad.material = LevelFx._material("black_hole", {"noise_tex": LevelFx.noise(), "hole": SHADOW})
	quad.material.render_priority = -30
	var node := MeshInstance3D.new()
	node.mesh = quad
	# Right of the road's middle and above it: the road runs into the shadow's
	# lower half, under the disc that crosses in front
	node.position = Vector3(30.0 * grown, 130.0 * grown, end_z - HOLE_BEHIND)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return LevelFx.unlit(node) as MeshInstance3D
