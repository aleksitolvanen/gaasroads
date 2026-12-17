class_name BloomGarden
extends RefCounted

# The Bloom's scenery: a garden with no ground. Slim giant flowers and
# mushrooms rise out of the depths on both sides of the road, small garden
# islands float below it, vine arches cross over it and the mother bloom
# stands behind its end. Everything is built in code and drawn through
# MultiMeshes with one material, by flora.gdshader. Nothing here has a
# collision body.

# A plant's axis stands at least this far from the road's side
const NEAREST := 16.0
# and no part of it comes nearer than this, swaying included. Only a vine
# arch crosses the road, 25 m or more above the tallest tile.
const CLEAR := 6.0
# On a wide level the ship flies between the flowers (see _between). A flower
# close to a path keeps this clear of the ship, swaying included,
const NEAR := 3.0
# and its whole head hangs this high above the path, a jump's height and
# more, or stands below it.
const ABOVE := 5.0
# A butterfly stays this far from a path, and a drifting light either this far
# or high above it
const BUTTERFLY_CLEAR := 5.5
const DRIFT_CLEAR := 7.0
const ROAD_MIDDLE := (SceneryKit.ROAD_LEFT + SceneryKit.ROAD_RIGHT) * 0.5
# How far flora.gdshader's wind carries a plant's free end to one side, in
# metres for a plant of scale 1
const SWAY := 1.4
const CHUNK := 260.0
# A chunk is drawn while its middle is nearer than this; the haze has taken
# almost everything by then
const SEE := 700.0
# A stem hangs this far below its head. flora.gdshader has thinned a stem to
# nothing by FADED metres below the road, so a head stands low enough for its
# stem to reach that depth.
const STEM := 130.0
const FADED := 62.0
# Stem sections, in metres below the head: short where the stem is in view
const _DEPTHS := [0.0, 3.0, 7.0, 12.0, 18.0, 26.0, 36.0, 48.0, 62.0, 80.0, 104.0, STEM]

# flora.gdshader's patterns
const PLAIN := 0.0
const PETAL := 1.0
const CAP := 2.0
const GILLS := 3.0
const LEAF := 4.0
const MOTHER_PETAL := 5.0
const OWN_PETAL := 6.0
const STEM_TUBE := 7.0
const MOTHER_STEM := 8.0

# Meadow colours: poppy, marigold, buttercup, fuchsia, rose, iris, cornflower,
# forget-me-not, daisy white, coral
const PETALS := [Color(0.93, 0.09, 0.07), Color(1.0, 0.42, 0.04), Color(1.0, 0.8, 0.06), Color(0.88, 0.08, 0.5),
	Color(1.0, 0.4, 0.6), Color(0.5, 0.2, 0.88), Color(0.2, 0.36, 0.96), Color(0.28, 0.66, 1.0),
	Color(0.97, 0.95, 0.88), Color(1.0, 0.33, 0.27)]
# Fly agaric, chanterelle, amethyst deceiver, blue pinkgill, rosy bonnet, sulphur tuft
const CAPS := [Color(0.9, 0.1, 0.07), Color(1.0, 0.55, 0.08), Color(0.55, 0.25, 0.85), Color(0.12, 0.5, 0.9),
	Color(0.95, 0.3, 0.55), Color(0.95, 0.8, 0.15)]
const STEM_LOW := Color(0.05, 0.3, 0.12)
const STEM_HIGH := Color(0.25, 0.62, 0.16)
const LEAF_A := Color(0.08, 0.42, 0.13)
const LEAF_B := Color(0.38, 0.74, 0.16)
const CREAM := Color(0.95, 0.9, 0.76)
const GOLD := Color(1.0, 0.78, 0.1)

# [kind, weight, palette (0 petals, 1 caps), smallest and largest scale]
const GIANTS := [["daisy", 24, 0, 0.8, 1.5], ["poppy", 17, 0, 0.8, 1.45], ["lily", 12, 0, 0.8, 1.4], ["bells", 11, 0, 0.9, 1.5],
	["dandelion", 8, 0, 0.9, 1.4], ["parasol", 12, 1, 0.75, 1.6], ["bonnet", 8, 1, 0.8, 1.5], ["trio", 8, 1, 0.8, 1.4]]

# The kinds that stand close to the paths of a wide level, as often as listed.
# A flower there has a mesh of its own, with its leaves short and low and its
# face turned down to the ship; a mushroom needs none.
const NEAR_KINDS := ["near daisy", "near poppy", "near lily", "near bells", "near daisy", "parasol", "near dandelion", "near poppy", "bonnet", "near lily"]
# One giant daisy stands in the fork of Blossom, halfway between its ways: its
# place along the road (row 336), its scale, and its heart's height. It is
# 33 m across, so its petals reach the edge of both ways, and the wind moves
# them 3.5 m further. Its face is turned down by this angle only, half as far
# as the other flowers close to a path, which keeps its petals ABOVE both ways.
const FORK_Z := -720.0
const FORK_SCALE := 2.5
const FORK_HEIGHT := 15.0
const FORK_TILT := 0.5

# kind -> ArrayMesh, built once a session
static var _meshes := {}
# kind -> the mesh's outline seen from above, and the furthest that outline
# reaches from the plant's axis
static var _outlines := {}
static var _reach := {}
# kind -> how far its head and leaves reach from its axis, and its head's
# lowest and highest point
static var _heads := {}
static var _material: ShaderMaterial

# One material for every plant: the shader warmup draws each material it finds
static func material() -> ShaderMaterial:
	if _material == null:
		_material = LevelFx._material("flora")
	return _material

# ---------------- plant parts ----------------

# A stem from STEM metres down up to the origin, where the head sits. lean.x
# gives it a slow S, wave turns of it, and lean.y pulls its foot along z.
# flare widens its top. Returns its path, foot first.
static func _stem(k: SceneryKit, lean: Vector2, wave: float, r_low: float, r_high: float, sides: int, c_low: Color, c_high: Color, flare := 0.0) -> PackedVector3Array:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in range(_DEPTHS.size() - 1, -1, -1):
		var depth: float = _DEPTHS[i]
		# The lean is done 80 m down, where the stem is out of sight
		var d := minf(depth / 80.0, 1.0)
		path.append(Vector3(lean.x * sin(d * wave) * d, -depth, lean.y * d * d))
		radii.append(lerpf(r_high, r_low, d) + (flare if i == 0 else 0.0))
	k.pattern = STEM_TUBE
	k.glow = 0.0
	k.tube(path, radii, sides, c_low, c_high, 0.0, 1.0, true)
	k.pattern = PLAIN
	return path

# Leaves along a flower's stem, 6 to 27 m below its head; near a path 11 to
# 17 m below it, where they are out of the ship's way
static func _leaves(k: SceneryKit, path: PackedVector3Array, count: int, rng: RandomNumberGenerator, near: bool):
	k.pattern = LEAF
	var lowest := 17.0 if near else 27.0
	var span := 6.0 if near else 21.0
	var long := 0.6 if near else 1.0
	var wide := 0.75 if near else 1.0
	for i in count:
		var depth := lowest - span * (i + rng.randf() * 0.6) / count
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		# A leaf moves with the stem where it grows from it
		var hold := 1.0 - depth / STEM
		k.petal(_at_depth(path, depth), out, Vector3.UP, rng.randf_range(7.0, 11.0) * long, rng.randf_range(2.0, 3.0) * wide, rng.randf_range(0.5, 0.9), -rng.randf_range(0.8, 1.4), 4,
			LEAF_A, LEAF_B, 0.4, 0.25, hold, minf(hold + 0.1, 1.0))
	k.pattern = PLAIN

# The point of a stem's path at depth metres below its head
static func _at_depth(path: PackedVector3Array, depth: float) -> Vector3:
	for i in range(path.size() - 1, 0, -1):
		if -path[i - 1].y >= depth:
			return path[i].lerp(path[i - 1], inverse_lerp(-path[i].y, -path[i - 1].y, depth))
	return path[0]

# The frame of a flower head at the origin, its axis tipped by tilt toward +Z
static func _head(tilt: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, tilt), Vector3.ZERO)

static func _whorl(k: SceneryKit, count: int, r0: float, length: float, width: float, pitch: float, curl: float, segs: int,
		c0: Color, c1: Color, turn := 0.0, fat := 0.45, cup := 0.18):
	for i in count:
		var a := TAU * (i + turn) / count
		var out := Vector3(cos(a), 0.0, sin(a))
		k.petal(out * r0, out, Vector3.UP, length, width, pitch, curl, segs, c0, c1, fat, cup)

static func _dome(k: SceneryKit, r: float, h: float, sides: int, c0: Color, c1: Color, y := 0.0):
	k.lathe(PackedVector2Array([Vector2(r, y), Vector2(r * 0.9, y + h * 0.45), Vector2(r * 0.55, y + h * 0.85), Vector2(0.0, y + h)]),
		sides, [c0, c0.lerp(c1, 0.4), c0.lerp(c1, 0.8), c1])

static func _sepals(k: SceneryKit, r: float):
	k.pattern = PLAIN
	k.glow = 0.0
	k.lathe(PackedVector2Array([Vector2(0.4, -1.6), Vector2(r * 0.7, -0.7), Vector2(r, 0.05)]), 6, [STEM_HIGH, STEM_HIGH, LEAF_A])

# A mushroom cap from its profile, tip first, with gills underneath that run
# from the stem at gill_y out to the rim
static func _cap(k: SceneryKit, profile: PackedVector2Array, gill_y: float, stem_r: float, sides: int):
	var cols: Array = []
	for i in profile.size():
		cols.append(Color.WHITE.lerp(Color(0.78, 0.74, 0.74), float(i) / (profile.size() - 1)))
	k.pattern = CAP
	k.glow = 0.12
	k.lathe(profile, sides, cols)
	var rim := profile[profile.size() - 1]
	k.pattern = GILLS
	k.glow = 0.55
	k.lathe(PackedVector2Array([Vector2(stem_r, gill_y), Vector2(rim.x * 0.55, gill_y + (rim.y - gill_y) * 0.3), rim]), sides,
		[CREAM, Color(1.0, 0.95, 0.85), Color(0.9, 0.82, 0.7)], Vector2.ONE, true)
	k.pattern = PLAIN
	k.glow = 0.0

# ---------------- the plants ----------------

static func _daisy(k: SceneryKit, rng: RandomNumberGenerator, near: bool, tilt: float):
	_leaves(k, _stem(k, Vector2(5.0, -3.0), 2.6, 0.5, 0.3, 6, STEM_LOW, STEM_HIGH), 3, rng, near)
	k.start_head()
	k.xf = _head(tilt)
	k.sway = 1.0
	_sepals(k, 1.5)
	k.pattern = PETAL
	_whorl(k, 14, 1.2, 5.4, 1.75, 0.12, -0.6, 4, Color(1.0, 0.85, 0.62), Color.WHITE)
	_whorl(k, 14, 1.0, 4.2, 1.5, 0.42, -0.35, 3, Color(0.92, 0.78, 0.6), Color(0.94, 0.94, 0.94), 0.5)
	k.pattern = PLAIN
	k.glow = 0.55
	_dome(k, 1.55, 1.0, 9, Color(0.95, 0.55, 0.05), GOLD, 0.1)

static func _poppy(k: SceneryKit, rng: RandomNumberGenerator, near: bool):
	_leaves(k, _stem(k, Vector2(-4.0, 4.0), 2.6, 0.45, 0.28, 6, STEM_LOW, STEM_HIGH), 2, rng, near)
	k.start_head()
	k.xf = _head(0.92 if near else 0.42)
	k.sway = 1.0
	_sepals(k, 1.2)
	k.pattern = PETAL
	_whorl(k, 5, 0.5, 5.2, 5.4, 0.72, 0.75, 4, Color(0.55, 0.5, 0.5), Color.WHITE, 0.0, 0.62, 0.3)
	_whorl(k, 4, 0.4, 4.2, 4.4, 1.0, 0.6, 4, Color(0.5, 0.45, 0.45), Color(0.95, 0.95, 0.95), 0.5, 0.62, 0.3)
	k.pattern = PLAIN
	k.glow = 0.15
	_dome(k, 0.9, 1.1, 8, Color(0.08, 0.1, 0.05), Color(0.2, 0.32, 0.08), 0.2)
	k.glow = 0.7
	for i in 12:
		var a := TAU * i / 12.0
		var b := Vector3(cos(a) * 0.9, 0.5, sin(a) * 0.9)
		k.tube(PackedVector3Array([b, b * 1.5 + Vector3(0, 0.8, 0)]), PackedFloat32Array([0.07, 0.16]), 3, GOLD, GOLD, 1.0, 1.0)

static func _lily(k: SceneryKit, rng: RandomNumberGenerator, near: bool):
	_leaves(k, _stem(k, Vector2(3.5, 5.0), 2.6, 0.48, 0.3, 6, STEM_LOW, STEM_HIGH), 4, rng, near)
	k.start_head()
	k.xf = _head(1.25 if near else 0.75)
	k.sway = 1.0
	_sepals(k, 1.0)
	k.pattern = PETAL
	_whorl(k, 6, 0.5, 7.4, 2.7, 1.05, -1.75, 5, Color(1.0, 0.92, 0.7), Color.WHITE, 0.0, 0.4, 0.3)
	k.pattern = PLAIN
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var tip := out * 1.5 + Vector3(0, 4.4, 0)
		k.glow = 0.0
		k.tube(PackedVector3Array([out * 0.2, out * 0.7 + Vector3(0, 2.3, 0), tip]), PackedFloat32Array([0.08, 0.07, 0.06]), 3, LEAF_B, CREAM, 1.0, 1.0)
		k.glow = 0.9
		k.box(Vector3(0.24, 0.24, 0.75), Transform3D(Basis.looking_at(out, Vector3.UP), tip), Color(1.0, 0.6, 0.08))

# Bellflowers: the stem ends in four arching stalks, a bell hanging from each
static func _bells(k: SceneryKit, rng: RandomNumberGenerator, near: bool):
	_leaves(k, _stem(k, Vector2(-5.0, -4.0), 2.6, 0.46, 0.3, 6, STEM_LOW, STEM_HIGH), 3, rng, near)
	k.start_head()
	k.sway = 1.0
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var out := Vector3(cos(a), 0.0, sin(a))
		var reach := 3.4 + 1.2 * (i % 2)
		var lower := Vector3(0, -1.2 * i, 0)
		var top := out * reach * 0.55 + Vector3(0, 3.0 - 0.8 * i, 0) + lower
		var end := out * reach + Vector3(0, 1.1 - 0.9 * i, 0) + lower
		k.pattern = PLAIN
		k.glow = 0.0
		k.tube(PackedVector3Array([Vector3(0, -1.6 * i, 0), top, end]), PackedFloat32Array([0.22, 0.14, 0.1]), 4, STEM_HIGH, LEAF_B, 1.0, 1.0)
		k.xf = Transform3D(Basis(Vector3(out.z, 0, -out.x).normalized(), 0.25), end)
		k.pattern = PETAL
		k.lathe(PackedVector2Array([Vector2(0.15, 0.0), Vector2(1.0, -0.35), Vector2(1.45, -1.5), Vector2(1.55, -2.7), Vector2(2.2, -3.6)]), 8,
			[Color(0.7, 0.9, 0.6), Color(0.85, 0.85, 0.85), Color.WHITE, Color.WHITE, Color(1.0, 0.96, 0.92)])
		k.pattern = PLAIN
		k.glow = 0.9
		_dome(k, 0.36, -0.7, 5, GOLD, Color(1.0, 0.9, 0.5), -2.5)
		k.xf = Transform3D.IDENTITY

# A dandelion clock: a ball of seeds, each a spoke with a tuft
static func _dandelion(k: SceneryKit, rng: RandomNumberGenerator, near: bool):
	_leaves(k, _stem(k, Vector2(2.5, -2.5), 2.6, 0.36, 0.24, 6, STEM_LOW, STEM_HIGH), 2, rng, near)
	k.start_head()
	k.sway = 1.0
	k.xf = Transform3D(Basis(), Vector3(0, 0.6, 0))
	k.glow = 0.1
	_dome(k, 0.8, 0.8, 6, Color(0.55, 0.5, 0.3), Color(0.75, 0.7, 0.5), -0.2)
	var n := 30
	for i in n:
		# Even directions over the ball, a few missing where seeds have flown
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var r := sqrt(1.0 - y * y)
		var a := i * 2.399963
		var d := Vector3(cos(a) * r, y, sin(a) * r)
		if d.y < -0.72:
			continue
		var tip := d * 4.4 + Vector3(0, 0.3, 0)
		k.pattern = PLAIN
		k.glow = 0.25
		k.tube(PackedVector3Array([d * 0.7, tip]), PackedFloat32Array([0.05, 0.035]), 3, Color(0.8, 0.8, 0.7), Color.WHITE, 1.0, 1.0)
		k.pattern = OWN_PETAL
		k.glow = 0.5
		var side := d.cross(Vector3(0.3, 1.0, 0.2)).normalized()
		for s: Vector3 in [side, d.cross(side).normalized()]:
			k.petal(tip, s, d, 0.95, 0.5, 0.55, 0.4, 2, Color.WHITE, Color(0.96, 0.98, 1.0))
			k.petal(tip, -s, d, 0.95, 0.5, 0.55, 0.4, 2, Color.WHITE, Color(0.96, 0.98, 1.0))

# A tall parasol mushroom: slender stalk, a ring under a wide flat cap
static func _parasol(k: SceneryKit, _rng: RandomNumberGenerator):
	_stem(k, Vector2(-4.0, 3.0), 2.2, 0.5, 0.36, 7, Color(0.62, 0.55, 0.42), CREAM, 0.1)
	k.sway = 1.0
	k.lathe(PackedVector2Array([Vector2(0.4, -5.0), Vector2(1.9, -6.4), Vector2(2.2, -7.0)]), 8, [CREAM, CREAM, Color(0.85, 0.78, 0.62)])
	k.start_head()
	_cap(k, PackedVector2Array([Vector2(0.0, 2.3), Vector2(1.4, 2.55), Vector2(3.6, 2.1), Vector2(6.0, 1.2), Vector2(7.6, 0.1), Vector2(7.8, -0.55)]), 0.2, 0.45, 14)

# A tall bonnet: a pointed bell of a cap on a thin wavy stalk
static func _bonnet(k: SceneryKit, _rng: RandomNumberGenerator):
	_stem(k, Vector2(3.0, -2.5), 5.0, 0.42, 0.3, 6, Color(0.5, 0.45, 0.5), Color(0.92, 0.88, 0.9))
	k.sway = 1.0
	k.start_head()
	_cap(k, PackedVector2Array([Vector2(0.0, 6.6), Vector2(0.8, 6.2), Vector2(1.7, 4.6), Vector2(2.9, 2.4), Vector2(4.1, 0.6), Vector2(4.9, -0.5), Vector2(5.2, -0.9)]), 0.4, 0.3, 12)

# Three round toadstools of different heights from one foot
static func _trio(k: SceneryKit, _rng: RandomNumberGenerator):
	var tops := [Vector3(0, 0, 0), Vector3(6.5, -9.0, 2.0), Vector3(-5.0, -15.0, -3.0)]
	var sizes := [1.0, 0.72, 0.55]
	for m in 3:
		var top: Vector3 = tops[m]
		var s: float = sizes[m]
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in range(_DEPTHS.size() - 1, -1, -1):
			var depth: float = _DEPTHS[i]
			var t := 1.0 - minf(depth / 80.0, 1.0)
			path.append(Vector3(top.x * t * t, top.y * t - depth, top.z * t * t))
			radii.append((lerpf(0.5, 0.36, t) + (0.1 if i == 0 else 0.0)) * s)
		k.xf = Transform3D.IDENTITY
		k.pattern = STEM_TUBE
		k.tube(path, radii, 6, Color(0.6, 0.52, 0.4), CREAM, 0.0, 1.0, true)
		k.sway = 1.0
		k.xf = Transform3D(Basis.from_scale(Vector3.ONE * s), top)
		_cap(k, PackedVector2Array([Vector2(0.0, 4.4), Vector2(2.0, 4.1), Vector2(3.9, 3.1), Vector2(5.2, 1.5), Vector2(5.6, 0.0), Vector2(5.2, -0.7)]), 0.3, 0.5, 12)
	k.xf = Transform3D.IDENTITY

# A small flower for an island or a vine: count petals of radius r on a
# stalk. own.a above a half keeps the petals in own; otherwise they take the
# instance's colour.
static func _floret(k: SceneryKit, at: Vector3, up: Vector3, stalk: float, r: float, count: int, own: Color, sway: float):
	var side := up.cross(Vector3(0.2, 0.3, 1.0)).normalized()
	var fwd := side.cross(up).normalized()
	var top := at + up * stalk
	k.sway = sway
	if stalk > 0.01:
		k.pattern = PLAIN
		k.glow = 0.0
		k.tube(PackedVector3Array([at, top]), PackedFloat32Array([0.09, 0.06]), 3, STEM_LOW, STEM_HIGH, sway * 0.4, sway)
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis(side, up, fwd), top)
	if own.a > 0.5:
		k.pattern = OWN_PETAL
		_whorl(k, count, r * 0.2, r, r * 0.62, 0.25, -0.5, 2, own.darkened(0.15), own)
	else:
		k.pattern = PETAL
		_whorl(k, count, r * 0.2, r, r * 0.62, 0.25, -0.5, 2, Color(1.0, 0.86, 0.66), Color.WHITE)
	k.pattern = PLAIN
	k.glow = 0.6
	_dome(k, r * 0.3, r * 0.22, 5, Color(0.95, 0.55, 0.05), GOLD, 0.02)
	k.glow = 0.0
	k.xf = keep

static func _toadstool(k: SceneryKit, at: Vector3, h: float, r: float, sway: float):
	k.sway = sway
	k.pattern = PLAIN
	k.glow = 0.0
	k.tube(PackedVector3Array([at, at + Vector3(0.1 * h, h * 0.55, 0), at + Vector3(0, h, 0)]), PackedFloat32Array([r * 0.3, r * 0.2, r * 0.22]), 5, Color(0.7, 0.62, 0.48), CREAM, 0.0, sway)
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis.from_scale(Vector3.ONE * r), at + Vector3(0, h, 0))
	_cap(k, PackedVector2Array([Vector2(0.0, 0.75), Vector2(0.55, 0.62), Vector2(0.92, 0.25), Vector2(1.0, -0.08)]), 0.0, 0.2, 9)
	k.xf = keep

# A garden island: a clump of soil with moss on top, roots hanging below,
# and flowers, toadstools and grass growing on it
static func _island(k: SceneryKit, rng: RandomNumberGenerator, variant: int):
	var r := 5.2 + variant * 0.9
	var squash := Vector2(1.0, 0.74 + 0.1 * variant)
	var soil_a := Color(0.2, 0.11, 0.07)
	var soil_b := Color(0.42, 0.25, 0.13)
	k.lathe(PackedVector2Array([Vector2(0.0, -6.0 - variant), Vector2(r * 0.3, -3.8), Vector2(r * 0.66, -1.9), Vector2(r * 0.93, -0.6), Vector2(r, 0.0)]), 11,
		[soil_a, soil_a, soil_b, soil_b, Color(0.2, 0.42, 0.12)], squash)
	k.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.9, 0.45), Vector2(r * 0.5, 0.7), Vector2(0.0, 0.8)]), 11,
		[Color(0.2, 0.5, 0.12), Color(0.3, 0.66, 0.16), Color(0.42, 0.76, 0.2), Color(0.5, 0.8, 0.24)], squash)
	for i in 5:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.15, 0.6) * r
		var from := Vector3(cos(a) * d * squash.x, -2.2 - 2.0 * (1.0 - d / r), sin(a) * d * squash.y)
		var drop := rng.randf_range(4.0, 9.0)
		k.tube(PackedVector3Array([from, from + Vector3(rng.randf_range(-1, 1), -drop * 0.5, rng.randf_range(-1, 1)), from + Vector3(rng.randf_range(-1.5, 1.5), -drop, rng.randf_range(-1.5, 1.5))]),
			PackedFloat32Array([0.16, 0.09, 0.03]), 3, soil_b, Color(0.55, 0.4, 0.25), 0.0, 0.5)
	var own_cols := [PETALS[8], PETALS[2], PETALS[7], PETALS[4]]
	for i in 5 + variant:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.1, 0.82) * r
		var at := Vector3(cos(a) * d * squash.x, 0.55, sin(a) * d * squash.y)
		var up := (Vector3.UP + Vector3(cos(a), 0, sin(a)) * 0.25).normalized()
		var own: Color = own_cols[rng.randi() % own_cols.size()]
		own.a = 1.0 if i % 2 == 0 else 0.0
		_floret(k, at, up, rng.randf_range(1.6, 3.4), rng.randf_range(0.8, 1.15), 7, own, 0.35)
	for i in 2 + variant:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 0.75) * r
		_toadstool(k, Vector3(cos(a) * d * squash.x, 0.5, sin(a) * d * squash.y), rng.randf_range(1.2, 2.6), rng.randf_range(0.7, 1.2), 0.2)
	k.pattern = LEAF
	for i in 12:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 0.95) * r
		var out := Vector3(cos(a + 1.0), 0.0, sin(a + 1.0))
		k.petal(Vector3(cos(a) * d * squash.x, 0.4, sin(a) * d * squash.y), out, Vector3.UP, rng.randf_range(1.2, 2.2), 0.3, 1.2, -0.7, 2, LEAF_A, LEAF_B, 0.3, 0.1, 0.0, 0.35)

# The arch's circle, and the angle from its top within which a part of it can
# come over the road or within CLEAR of its side, however layout() stands it
const _ARCH_RADIUS := 50.0
const _ARCH_OVER_ROAD := 22.0

# A vine arch over the road: two vines wound around each other, with leaves
# and blossoms along them and tendrils with bells hanging from them. Its
# middle is the centre of its circle.
static func _arch(k: SceneryKit, rng: RandomNumberGenerator):
	var segs := 46
	for v in 2:
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in segs + 1:
			var t := float(i) / segs
			var a := deg_to_rad(lerpf(-38.0, 218.0, t))
			var tw := t * TAU * 5.0 + v * PI
			var rr := _ARCH_RADIUS + cos(tw) * 1.5
			path.append(Vector3(cos(a) * rr, sin(a) * rr, sin(tw) * 1.5))
			radii.append(0.5 - 0.32 * absf(t - 0.5) * 2.0 + 0.1)
		k.pattern = STEM_TUBE
		k.glow = 0.0
		k.sway = 0.0
		k.tube(path, radii, 5, Color(0.1, 0.3, 0.1), Color(0.16, 0.4, 0.12), 0.0, 0.0, true)
		for i in range(2, segs - 1, 2):
			var at := path[i]
			var radial := Vector3(at.x, at.y, 0.0).normalized()
			var out := (radial * rng.randf_range(-0.3, 1.0) + Vector3(0, 0, 1.0 if rng.randf() < 0.5 else -1.0)).normalized()
			if (i + v) % 3 == 0:
				_floret(k, at, out, 0.9, rng.randf_range(1.3, 1.9), 6, Color(0, 0, 0, 0), 0.0)
			else:
				k.pattern = LEAF
				k.petal(at, out, radial, rng.randf_range(3.2, 4.8), rng.randf_range(1.4, 2.0), 0.3, -0.6, 3, LEAF_A, LEAF_B, 0.4, 0.2)
	# Tendrils: short ones from the top, long ones from the flanks, and none
	# in between, where a long one would hang low beside the road
	var bells := [Color(0.3, 0.5, 1.0), Color(1.0, 0.45, 0.7), Color(1.0, 0.85, 0.2), Color(0.7, 0.4, 1.0)]
	var from_top := [-58.0, -44.0, -12.0, 0.0, 12.0, 44.0, 58.0]
	for i in from_top.size():
		var turn: float = from_top[i] + rng.randf_range(-2.0, 2.0)
		var a := deg_to_rad(90.0 + turn)
		var from := Vector3(cos(a), sin(a), 0.0) * (_ARCH_RADIUS - 1.0)
		var drop := rng.randf_range(1.5, 5.0) if absf(from_top[i]) < _ARCH_OVER_ROAD else rng.randf_range(5.0, 13.0)
		var end := from + Vector3(rng.randf_range(-1, 1), -drop, rng.randf_range(-1, 1))
		k.pattern = PLAIN
		k.glow = 0.0
		k.tube(PackedVector3Array([from, from.lerp(end, 0.5) + Vector3(0.6, 0, 0), end]), PackedFloat32Array([0.14, 0.1, 0.07]), 3, Color(0.14, 0.38, 0.12), LEAF_B, 0.0, 0.5)
		k.xf = Transform3D(Basis(), end)
		k.sway = 0.5
		k.pattern = OWN_PETAL
		var bell: Color = bells[i % bells.size()]
		k.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.7, -0.3), Vector2(1.0, -1.2), Vector2(1.1, -2.0), Vector2(1.6, -2.7)]), 7,
			[bell.darkened(0.3), bell, bell, bell, bell.lightened(0.3)])
		k.pattern = PLAIN
		k.glow = 1.0
		_dome(k, 0.3, -0.6, 4, GOLD, GOLD, -1.9)
		k.xf = Transform3D.IDENTITY

# The mother bloom: three whorls of petals around a glowing heart, on a stem
# with two great leaves
static func _mother(k: SceneryKit):
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 9:
		var t := i / 8.0
		var d := 1.0 - t
		path.append(Vector3(30.0 * sin(d * 2.4) * d, -150.0 * d - 6.0, -50.0 * d * d - 8.0 * (1.0 - d)))
		radii.append(lerpf(5.0, 2.6, t))
	k.pattern = MOTHER_STEM
	k.tube(path, radii, 8, STEM_LOW, STEM_HIGH, 0.0, 0.3, true)
	k.pattern = LEAF
	k.petal(path[5], Vector3(-1, 0, 0.3), Vector3.UP, 70.0, 22.0, 0.5, -1.0, 6, LEAF_A, LEAF_B, 0.4, 0.25, 0.1, 0.4)
	k.petal(path[4], Vector3(1, 0, 0.5), Vector3.UP, 62.0, 20.0, 0.6, -1.1, 6, LEAF_A, LEAF_B, 0.4, 0.25, 0.1, 0.4)
	# Her face is turned to the road's start
	k.xf = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(68.0)), Vector3.ZERO)
	k.sway = 0.3
	k.pattern = PLAIN
	k.lathe(PackedVector2Array([Vector2(2.6, -9.0), Vector2(11.0, -4.5), Vector2(17.0, 0.2)]), 10, [STEM_HIGH, STEM_HIGH, LEAF_A])
	k.pattern = MOTHER_PETAL
	k.glow = 0.28
	_whorl(k, 16, 12.0, 60.0, 24.0, 0.16, -0.35, 6, Color(1.0, 0.72, 0.42), Color.WHITE, 0.0, 0.5, 0.22)
	k.glow = 0.34
	_whorl(k, 12, 9.0, 44.0, 21.0, 0.55, 0.1, 6, Color(1.0, 0.8, 0.5), Color(1.0, 0.92, 0.95), 0.5, 0.5, 0.25)
	k.glow = 0.42
	_whorl(k, 9, 6.0, 28.0, 17.0, 0.95, 0.5, 5, Color(1.0, 0.86, 0.55), Color(1.0, 0.9, 0.9), 0.25, 0.55, 0.3)
	k.pattern = PLAIN
	k.glow = 1.6
	_dome(k, 12.5, 8.5, 14, Color(1.0, 0.6, 0.12), Color(1.0, 0.86, 0.4), 0.5)

static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		var k := SceneryKit.new()
		var near := kind.begins_with("near ")
		match kind.trim_prefix("near "):
			"daisy": _daisy(k, rng, near, 1.0 if near else 0.5)
			"fork daisy": _daisy(k, rng, true, FORK_TILT)
			"poppy": _poppy(k, rng, near)
			"lily": _lily(k, rng, near)
			"bells": _bells(k, rng, near)
			"dandelion": _dandelion(k, rng, near)
			"parasol": _parasol(k, rng)
			"bonnet": _bonnet(k, rng)
			"trio": _trio(k, rng)
			"island0": _island(k, rng, 0)
			"island1": _island(k, rng, 1)
			"island2": _island(k, rng, 2)
			"arch": _arch(k, rng)
			_: _mother(k)
		var outline := k.outline()
		var reach := 0.0
		for p in outline:
			reach = maxf(reach, p.length())
		_outlines[kind] = outline
		_reach[kind] = reach
		_heads[kind] = k.head_extent(STEM_TUBE)
		_meshes[kind] = k.commit(material())
	return _meshes[kind]

# ---------------- the garden ----------------

# Where every plant, island and arch of a garden reaching to z_min stands:
# [kind, chunk] -> [[transform, custom colour], ...], a chunk being CHUNK
# metres of the road. z_min is the far end of the scenery. The same garden
# every time. On ten columns it stands on both sides of the road; given the
# paths of a wide level, it fills the space between them too.
static func layout(z_min: float, paths: LevelPaths = null) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xB100
	var placed := {}
	var total := 0
	for g in GIANTS:
		total += g[1]

	for side: float in [-1.0, 1.0]:
		var z := 34.0
		while z > z_min - 50.0:
			z -= rng.randf_range(6.5, 12.5)
			var roll := rng.randi() % total
			var g: Array = GIANTS[0]
			for cand in GIANTS:
				if roll < cand[1]:
					g = cand
					break
				roll -= cand[1]
			var away := NEAREST + 62.0 * pow(rng.randf(), 1.7)
			var s := rng.randf_range(g[3], g[4]) * (0.85 + away / 140.0)
			var y := minf(rng.randf_range(-9.0, 24.0) + away * 0.18, STEM * s - FADED - 2.0)
			# The head leans toward the road and the ship coming up it
			var yaw := atan2(-side * (away + 10.0), 55.0) + rng.randf_range(-0.45, 0.45)
			var pal: Array = PETALS if g[2] == 0 else CAPS
			var col: Color = pal[rng.randi() % pal.size()]
			if g[0] == "dandelion":
				col = Color.WHITE
			_place(placed, g[0], side, away, Vector3(0.0, y, z), Basis(Vector3.UP, yaw), s, col, rng)

		# Garden islands, lower than the road
		z = 20.0
		while z > z_min - 30.0:
			z -= rng.randf_range(20.0, 38.0)
			var away := NEAREST + 30.0 * pow(rng.randf(), 1.4)
			var y := rng.randf_range(-17.0, -7.0) - away * 0.12
			var s := rng.randf_range(0.8, 1.5)
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			_place(placed, "island%d" % (rng.randi() % 3), side, away, Vector3(0.0, y, z), turn, s, PETALS[rng.randi() % PETALS.size()], rng)

	# A vine arch every 190 to 250 m. Its tilt and its place across the road
	# stay within what _arch() allows for.
	var az := -95.0
	while az > z_min + 60.0:
		var basis := Basis(Vector3.BACK, deg_to_rad(rng.randf_range(-5.0, 5.0))) * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12))
		var at := Transform3D(basis, Vector3(9.0 + rng.randf_range(-4.0, 4.0), -8.0, az))
		_add(placed, "arch", at, PETALS[rng.randi() % PETALS.size()], rng)
		az -= rng.randf_range(190.0, 250.0)
	return placed if paths == null else _between(placed, paths)

# The garden of a wide level: the one beside a ten-column road with every
# plant that stood in a path's way moved out or left out, the arches over the
# paths, and flowers close to every path
static func _between(beside: Dictionary, paths: LevelPaths) -> Dictionary:
	var placed := {}
	# [place, radius] of each plant, for the next ones to keep out of
	var stood: Array = []
	for key: Array in beside:
		var kind: String = key[0]
		for plant: Array in beside[key]:
			var at: Transform3D = plant[0]
			if kind == "arch":
				# It is 13 m deep as it stands a little turned
				at.origin.x += paths.middle(at.origin.z, 6.5) - ROAD_MIDDLE
			else:
				var s := at.basis.get_scale().x
				var need: float = (_reach[kind] + SWAY) * s + CLEAR
				var x := _moved_out(paths, at.origin, signf(at.origin.x - ROAD_MIDDLE), need, 4.0, 12)
				if is_nan(x):
					continue
				at.origin.x = x
				stood.append([at.origin, _reach[kind] * s * 0.6])
			_put(placed, kind, at, plant[1])

	var rng := RandomNumberGenerator.new()
	rng.seed = 0xB10E
	var ways := paths.at(FORK_Z)
	if ways.size() == 2 and (ways[1][0] - ways[0][1]) * 0.5 >= _head_of("fork daisy").x * FORK_SCALE - NEAR:
		var at := Vector3((ways[0][1] + ways[1][0]) * 0.5, FORK_HEIGHT, FORK_Z)
		stood.append([at, _head_of("fork daisy").x * FORK_SCALE])
		# Nothing hides her face from a ship on its way to the fork
		stood.append([at + Vector3(0.0, -3.0, 30.0), 14.0])
		_add(placed, "fork daisy", Transform3D(Basis.from_scale(Vector3.ONE * FORK_SCALE), at), PETALS[4], rng)

	# Along both sides of every path, from the runway's last rows to a little
	# past the gate: more high heads than low ones, which hide the road ahead
	# less
	for r in range(20, paths.rows.size() + 4, 2):
		for path: Array in paths.at(-2.0 * r):
			for side: float in [-1.0, 1.0]:
				for high: bool in [true, false]:
					if rng.randf() < (0.4 if high else 0.24):
						_plant_near(placed, stood, paths, path, side, high, r, rng)
	return placed

# One flower close to a path, on its given side, if there is room for it
static func _plant_near(placed: Dictionary, stood: Array, paths: LevelPaths, path: Array, side: float, high: bool, r: int, rng: RandomNumberGenerator):
	var kind: String = NEAR_KINDS[rng.randi() % NEAR_KINDS.size()]
	var s := rng.randf_range(1.45, 2.3) if high else rng.randf_range(1.1, 1.7)
	var head := _head_of(kind)
	var need := (head.x + SWAY) * s + NEAR
	var at := Vector3(path[1] if side > 0.0 else path[0], 0.0, -2.0 * r + rng.randf_range(-1.5, 1.5))
	at.x += side * (need + 4.0 * rng.randf() * rng.randf())
	at.x = _moved_out(paths, at, side, need, 1.5, 5)
	if is_nan(at.x):
		return
	# Every road less than CLEAR from the head counts, so that none has it at
	# the height its ship flies at
	var roads := paths.heights(at.x, at.z, need - NEAR + CLEAR)
	roads = Vector2(minf(roads.x, path[2]), maxf(roads.y, path[2]))
	if high:
		at.y = roads.y + ABOVE - head.y * s + 7.0 * rng.randf()
	else:
		at.y = roads.x - head.z * s - 1.0 - 7.0 * rng.randf()
	for other: Array in stood:
		var apart: Vector3 = at - other[0]
		# Heads are wider than they are tall
		apart.y *= 1.2
		if apart.length() < (head.x * s + other[1]) * 0.95:
			return
	stood.append([at, head.x * s])
	var pal: Array = CAPS if kind in ["parasol", "bonnet"] else PETALS
	# Three steps through the palette at a time, so that neighbours differ
	var col: Color = Color.WHITE if kind == "near dandelion" else pal[(stood.size() * 3 + rng.randi() % 2) % pal.size()]
	var yaw := clampf(atan2(-side * 10.0, 30.0) + rng.randf_range(-0.3, 0.3), -0.7, 0.7)
	_add(placed, kind, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at), col, rng)

static func _head_of(kind: String) -> Vector3:
	mesh(kind)
	return _heads[kind]

# The x at which a plant at this place keeps need metres from every path,
# moved out step by step to its side, or NAN if no place is found
static func _moved_out(paths: LevelPaths, at: Vector3, side: float, need: float, step: float, tries: int) -> float:
	for i in tries:
		var x := at.x + side * step * i
		if paths.distance(x, at.z, need) >= need:
			return x
	return NAN

# Plants the garden under root and returns the mother bloom, standing at
# bloom_pos, which the caller makes breathe
static func build(root: Node3D, z_min: float, bloom_pos: Vector3, paths: LevelPaths = null) -> Node3D:
	var placed := layout(z_min, paths)
	for key: Array in placed:
		var list: Array = placed[key]
		root.add_child(_instances(key[0], list, 8.0, SEE))

	# The mother bloom, alone in a MultiMesh so that she shares the shader
	# program of every other plant
	var mother := _instances("mother", [[Transform3D.IDENTITY, Color(1.0, 0.36, 0.6, 0.37)]], 40.0, 0.0)
	mother.position = bloom_pos
	root.add_child(mother)
	return mother

# Stands a plant of the given kind beside the road: its axis away metres from
# the road's side, or further out when it would otherwise reach nearer the
# road than CLEAR
static func _place(placed: Dictionary, kind: String, side: float, away: float, at: Vector3, turn: Basis, s: float, col: Color, rng: RandomNumberGenerator):
	mesh(kind)
	var basis := turn.scaled(Vector3.ONE * s)
	var spare := away - SWAY * s - CLEAR
	if spare < _reach[kind] * s:
		var toward := 0.0
		for p: Vector2 in _outlines[kind]:
			toward = maxf(toward, -side * (basis * Vector3(p.x, 0.0, p.y)).x)
		away += maxf(toward - spare, 0.0)
	at.x = SceneryKit.ROAD_RIGHT + away if side > 0.0 else SceneryKit.ROAD_LEFT - away
	_add(placed, kind, Transform3D(basis, at), col, rng)

static func _add(placed: Dictionary, kind: String, at: Transform3D, col: Color, rng: RandomNumberGenerator):
	_put(placed, kind, at, Color(col.r, col.g, col.b, rng.randf()))

static func _put(placed: Dictionary, kind: String, at: Transform3D, custom: Color):
	var key := [kind, int(floor(-at.origin.z / CHUNK))]
	if not placed.has(key):
		placed[key] = []
	placed[key].append([at, custom])

# list holds [transform, custom colour] for each instance
static func _instances(kind: String, list: Array, cull_margin: float, see: float) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh(kind)
	multi.instance_count = list.size()
	for i in list.size():
		multi.set_instance_transform(i, list[i][0])
		multi.set_instance_color(i, Color.WHITE)
		multi.set_instance_custom_data(i, list[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The wind moves a plant out of its mesh's bounds
	node.extra_cull_margin = cull_margin
	node.visibility_range_end = see
	return LevelFx.unlit(node) as MultiMeshInstance3D

# Where each butterfly wanders, its size and its colour: beside the road, or
# beside the paths of a wide level, between z = -10 and z_min
static func butterfly_places(z_min: float, paths: LevelPaths = null) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xF1A7
	var wings := [Color(1.0, 0.55, 0.05), Color(0.2, 0.55, 1.0), Color(1.0, 0.9, 0.2), Color(0.95, 0.95, 0.9), Color(0.95, 0.2, 0.45), Color(0.55, 0.9, 0.3)]
	var places := []
	for i in clampi(int(absf(z_min) / 5.0), 70, 360):
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		# flutter.gdshader lets one wander 2.6 m: none comes over the road
		var away := rng.randf_range(BUTTERFLY_CLEAR, 21.0)
		var x := SceneryKit.ROAD_LEFT - away if side < 0.0 else SceneryKit.ROAD_RIGHT + away
		var at := Vector3(x, rng.randf_range(0.5, 9.0), rng.randf_range(z_min, -10.0))
		if paths != null:
			var here := paths.at(at.z)
			if not here.is_empty():
				var path: Array = here[i % here.size()]
				at.x = path[0] - away if side < 0.0 else path[1] + away
			var free := _moved_out(paths, at, side, BUTTERFLY_CLEAR, 2.0, 20)
			if is_nan(free):
				free = paths.left - away if side < 0.0 else paths.right + away
			at.x = free
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.7))
		var c: Color = wings[rng.randi() % wings.size()]
		places.append([Transform3D(basis, at), Color(c.r, c.g, c.b, rng.randf())])
	return places

static func butterflies(z_min: float, paths: LevelPaths = null) -> MultiMeshInstance3D:
	var k := SceneryKit.new()
	for s: float in [-1.0, 1.0]:
		var n := Vector3.UP
		var pale := Color(0.8, 0.8, 0.8)
		k.quad(Vector3(0, 0, -0.1), Vector3(s * 0.55, 0, -0.5), Vector3(s * 0.62, 0, 0.05), Vector3(0, 0, 0.1), n, n, n, n,
			Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Vector2(0, 0), Vector2(s, 0), Vector2(s, 1), Vector2(0, 1))
		k.quad(Vector3(0, 0, 0.1), Vector3(s * 0.62, 0, 0.05), Vector3(s * 0.4, 0, 0.5), Vector3(0, 0, 0.3), n, n, n, n,
			pale, pale, pale, pale, Vector2(0, 0), Vector2(s, 0), Vector2(s, 1), Vector2(0, 1))
	var places := butterfly_places(z_min, paths)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = k.commit(LevelFx._material("flutter"))
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i][0])
		multi.set_instance_color(i, Color.WHITE)
		multi.set_instance_custom_data(i, places[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They wander out of the bounds their instances give
	var left := SceneryKit.ROAD_LEFT if paths == null else paths.left
	var right := SceneryKit.ROAD_RIGHT if paths == null else paths.right
	node.custom_aabb = AABB(Vector3(left - 27.0, -4.0, z_min - 6.0), Vector3(right - left + 54.0, 20.0, absf(z_min) + 12.0))
	return LevelFx.unlit(node) as MultiMeshInstance3D

# The height of a drifting light at this place: 24 m up if it would float
# low over the road or close beside it
static func drift_height(at: Vector3, paths: LevelPaths = null) -> float:
	var over := at.x > -8.0 and at.x < 28.0 if paths == null else paths.distance(at.x, at.z, DRIFT_CLEAR) < DRIFT_CLEAR
	return at.y + 24.0 if over and at.y < 10.0 else at.y
