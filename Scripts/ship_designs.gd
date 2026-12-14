class_name ShipDesigns

# Swappable procedural ship hulls: E cycles styles, the status overlay names
# the active one. Style 0, the default, is the Kestrel: one mesh lofted with
# HullKit, which banks, glows and trails ribbons. The other styles build from
# primitive meshes and fly rigid.
#
# Every design adds its meshes via add_part(mesh, pos, rot_deg, scl) ->
# MeshInstance3D and returns {"engine_mat": StandardMaterial3D, "nozzles":
# Array[Vector3]} - the engine material is throttle-tinted by ship.gd, the
# nozzle positions anchor the exhaust cones. A design may also return:
#   "banks": bool            ship.gd leans the hull into turns and jumps
#   "pieces": Array          HullKit.pieces() - what a one-mesh hull breaks into
#   "halo": Color            nozzle glow billboards (ShipLights)
#   "ribbon_tips": Array[Vector3], "ribbon": Color    wingtip light ribbons
# Nose points -Z, rear +Z; keep the visual roughly inside the
# collision box (0.7 wide, 0.3 tall, 1.0 long, centered at the origin).

enum { STYLE_KESTREL, STYLE_CLASSIC, STYLE_RAPTOR, STYLE_MANTA, STYLE_HAMMER, STYLE_COMET, STYLE_OUTRIDER, STYLE_SHARD, STYLE_WRAITH, STYLE_SWIFT, STYLE_COUNT }
const STYLE_NAMES := ["Kestrel", "Classic", "Raptor", "Manta", "Hammer", "Comet", "Outrider", "Shard", "Wraith", "Swift"]

const PAINT_SHADER := preload("res://Scripts/ship_paint.gdshader")

# The Kestrel's meshes never change, so they are lofted once per session:
# every restart after a crash rebuilds the ship
static var _kestrel := {}
# Share of the Kestrel's paint that glows by itself, per theme group; the
# shader's default serves the rest. Nebula Run's low orange sun turns the
# ivory tan at the default.
const KESTREL_SELF_LIT := {1: 0.7}

# theme is the track's group; a design may tune its paint to that group's light
static func build(style: int, p: Callable, theme := 0) -> Dictionary:
	match style:
		STYLE_CLASSIC:
			return _build_classic(p)
		STYLE_RAPTOR:
			return _build_raptor(p)
		STYLE_MANTA:
			return _build_manta(p)
		STYLE_HAMMER:
			return _build_hammer(p)
		STYLE_COMET:
			return _build_comet(p)
		STYLE_OUTRIDER:
			return _build_outrider(p)
		STYLE_SHARD:
			return _build_shard(p)
		STYLE_WRAITH:
			return _build_wraith(p)
		STYLE_SWIFT:
			return _build_swift(p)
		_:
			return _build_kestrel(p, theme)

static func _mat(albedo: Color, metallic: float, roughness: float, emission := Color(0, 0, 0), energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m

# The nozzle material ship.gd animates with throttle (dark at rest,
# glowing hot at speed) - every design routes its nozzles through one
static func _engine_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.05)
	m.emission_enabled = true
	m.emission = Color(0, 0, 0)
	m.emission_energy_multiplier = 0.0
	return m

# Arrow interceptor: wedge hull, cranked delta wing with winglets, twin
# canted tails. About 1.35 wide, 1.45 long, 0.45 tall.
static func _build_kestrel(p: Callable, theme: int) -> Dictionary:
	var nozzles := [Vector3(-0.105, 0.035, 0.63), Vector3(0.105, 0.035, 0.63)]
	var cyan := Color(0.45, 0.95, 1.0)
	if _kestrel.is_empty():
		_kestrel = _loft_kestrel(nozzles, cyan)
	_kestrel.paint.set_shader_parameter("self_lit", KESTREL_SELF_LIT.get(theme))
	p.call(_kestrel.mesh, Vector3.ZERO)
	return {
		"engine_mat": _kestrel.engine_mat, "nozzles": nozzles,
		"banks": true, "pieces": _kestrel.pieces,
		"halo": Color(0.35, 0.7, 1.0),
		"ribbon_tips": [Vector3(-0.672, 0.13, 0.55), Vector3(0.672, 0.13, 0.55)],
		"ribbon": cyan,
	}

static func _loft_kestrel(nozzles: Array, cyan: Color) -> Dictionary:
	var k := HullKit.new()
	var ivory := Color(0.95, 0.94, 0.90)
	var orange := Color(1.0, 0.47, 0.05)
	var graphite := Color(0.15, 0.16, 0.20)
	var steel := Color(0.42, 0.44, 0.50)
	# Crash pieces; a left-hand part is its right-hand id + 1
	const NOSE := 0
	const REAR := 1
	const CANOPY := 2
	const WING := 3
	const FIN := 5
	const NOZZLE := 7

	# Fuselage sections, nose to tail:
	# z, chine half-width, chine y, deck y, deck half-width, keel depth, keel half-width
	var sections := [
		[-0.82, 0.008, -0.040, -0.032, 0.004, 0.048, 0.004],
		[-0.62, 0.058, -0.038, 0.000, 0.020, 0.066, 0.028],
		[-0.38, 0.112, -0.035, 0.042, 0.042, 0.086, 0.054],
		[-0.12, 0.158, -0.030, 0.086, 0.058, 0.100, 0.078],
		[0.16, 0.192, -0.026, 0.124, 0.072, 0.102, 0.098],
		[0.44, 0.204, -0.020, 0.152, 0.084, 0.092, 0.108],
		[0.56, 0.186, -0.014, 0.142, 0.080, 0.072, 0.100],
	]
	var hull: Array = []
	for s in sections:
		hull.append(HullKit.hull_ring(s[0], s[1], s[2], s[3], s[4], s[5], s[6]))
	# Graphite nose tip and belly, orange stripe down the deck, ivory flanks
	var hull_paint := func(i: int, j: int) -> Color:
		if i == 0:
			return graphite
		if j == 0:
			return orange
		if j == 3 or j == 4 or j == 5:
			return graphite
		return ivory
	const BREAK := 4  # the fuselage snaps at this section in a crash
	k.skin(HullKit.PAINT, hull, hull_paint, [0, 1, 1, 2, 3, 4, 5, 5], false,
		[NOSE, NOSE, NOSE, NOSE, REAR, REAR])
	k.piece(NOSE)
	k.cap(HullKit.PAINT, hull[BREAK], Vector3(0, 0, 1), graphite, true)
	k.piece(REAR)
	k.cap(HullKit.PAINT, hull[BREAK], Vector3(0, 0, -1), graphite, true)
	k.cap(HullKit.PAINT, hull[hull.size() - 1], Vector3(0, 0, 1), graphite)

	# Half-dome canopy sunk a little into the deck: z, half-width, height
	k.piece(CANOPY)
	var dome: Array = []
	for row in [[-0.52, 0.004, 0.004], [-0.42, 0.040, 0.036], [-0.26, 0.058, 0.058],
			[-0.10, 0.056, 0.052], [0.04, 0.036, 0.028], [0.12, 0.004, 0.004]]:
		var z: float = row[0]
		var hw: float = row[1]
		var h: float = row[2]
		var y0 := _deck_height(sections, z) - 0.006
		dome.append(PackedVector3Array([
			Vector3(-hw, y0, z), Vector3(-hw * 0.72, y0 + h * 0.74, z),
			Vector3(0, y0 + h, z),
			Vector3(hw * 0.72, y0 + h * 0.74, z), Vector3(hw, y0, z),
			Vector3(0, y0 - 0.01, z),
		]))
	k.skin(HullKit.GLASS, dome, Color.WHITE, HullKit.ROUND)

	# Cranked delta wing, root to tip: leading-edge point, chord, thickness
	var wing: Array = []
	for w in [
		[Vector3(0.10, -0.008, -0.30), 0.76, 0.056],
		[Vector3(0.36, -0.002, 0.03), 0.47, 0.036],
		[Vector3(0.50, 0.002, 0.17), 0.355, 0.026],
		[Vector3(0.64, 0.006, 0.31), 0.24, 0.014],
	]:
		wing.append(HullKit.foil_ring(w[0], w[1], w[2]))
	# Steel leading edge, ivory top with an orange tip band, graphite underside
	var wing_paint := func(i: int, j: int) -> Color:
		if j >= 3:
			return graphite
		if j == 0:
			return steel
		if i == 2:
			return orange
		return ivory if j == 1 else steel
	var winglet := [
		HullKit.foil_ring(Vector3(0.635, 0.004, 0.33), 0.215, 0.014, Vector3.RIGHT),
		HullKit.foil_ring(Vector3(0.672, 0.125, 0.45), 0.10, 0.008, Vector3.RIGHT),
	]

	# Twin tails canted outward
	var lean := Vector3(0.9, -0.43, 0).normalized()
	var fin_base := Vector3(0.125, 0.105, 0.12)
	var fin_top := Vector3(0.245, 0.345, 0.43)
	var fin := [
		HullKit.foil_ring(fin_base, 0.42, 0.034, lean),
		HullKit.foil_ring(fin_base.lerp(fin_top, 0.62), lerpf(0.42, 0.15, 0.62), 0.02, lean),
		HullKit.foil_ring(fin_top, 0.15, 0.012, lean),
	]
	var fin_paint := func(i: int, _j: int) -> Color:
		return orange if i == 1 else ivory

	for left in 2:
		var sx := -1.0 if left == 1 else 1.0
		var across := Vector3(sx, 0, 0)
		var side := func(rings: Array) -> Array:
			return HullKit.mirror(rings) if left == 1 else rings

		k.piece(WING + left)
		var w: Array = side.call(wing)
		k.skin(HullKit.PAINT, w, wing_paint)
		k.cap(HullKit.PAINT, w[w.size() - 1], across, orange)
		k.cap(HullKit.PAINT, w[0], -across, graphite, true)
		var wl: Array = side.call(winglet)
		k.skin(HullKit.PAINT, wl, orange)
		k.cap(HullKit.PAINT, wl[1], Vector3.UP, orange)
		# Light bars on the trailing edge and the winglet tip
		k.bar(HullKit.GLOW, Vector3(sx * 0.13, 0.004, 0.474), Vector3(sx * 0.36, 0.008, 0.506), 0.016, 0.014, cyan, Vector3(0, 0, 1))
		k.bar(HullKit.GLOW, Vector3(sx * 0.672, 0.13, 0.46), Vector3(sx * 0.672, 0.13, 0.548), 0.012, 0.012, cyan)

		k.piece(FIN + left)
		var f: Array = side.call(fin)
		k.skin(HullKit.PAINT, f, fin_paint)
		k.cap(HullKit.PAINT, f[2], Vector3.UP, orange)
		k.cap(HullKit.PAINT, f[0], Vector3.DOWN, ivory, true)
		k.bar(HullKit.GLOW, Vector3(sx * 0.245, 0.35, 0.44), Vector3(sx * 0.245, 0.35, 0.575), 0.012, 0.012, cyan)

		k.piece(NOZZLE + left)
		k.nozzle(Vector3(sx * absf(nozzles[0].x), nozzles[0].y, nozzles[0].z), 0.086, 0.13, steel)

	var paint := ShaderMaterial.new()
	paint.shader = PAINT_SHADER
	var glass := _mat(Color(0.02, 0.035, 0.06), 0.1, 0.06, Color(0.1, 0.4, 0.6), 0.3)
	glass.rim_enabled = true
	glass.rim = 1.0
	glass.rim_tint = 0.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	var engine := _engine_mat()
	var materials := [paint, glass, glow, engine]
	return {"mesh": k.mesh(materials), "pieces": k.pieces(materials), "paint": paint, "engine_mat": engine}

# Deck height of the fuselage at z, between its sections
static func _deck_height(sections: Array, z: float) -> float:
	for i in sections.size() - 1:
		if z <= sections[i + 1][0]:
			var t: float = clampf((z - sections[i][0]) / (sections[i + 1][0] - sections[i][0]), 0.0, 1.0)
			return lerpf(sections[i][3], sections[i + 1][3], t)
	return sections[sections.size() - 1][3]

static func _build_classic(p: Callable) -> Dictionary:
	var body_mat := _mat(Color(0.72, 0.12, 0.12), 0.35, 0.45)
	var accent_mat := _mat(Color(0.85, 0.85, 0.9), 0.5, 0.35)
	var dark_mat := _mat(Color(0.16, 0.16, 0.2), 0.6, 0.5)
	var canopy_mat := _mat(Color(0.2, 0.45, 0.6), 0.8, 0.15, Color(0.1, 0.3, 0.45), 0.6)
	var engine := _engine_mat()

	# Fuselage: flattened capsule, wide and low
	var hull := CapsuleMesh.new()
	hull.radius = 0.16
	hull.height = 1.05
	hull.material = body_mat
	p.call(hull, Vector3(0, 0, 0.02), Vector3(90, 0, 0), Vector3(1.5, 1.0, 0.75))

	# Nose cone
	var nose := CylinderMesh.new()
	nose.top_radius = 0.0
	nose.bottom_radius = 0.13
	nose.height = 0.38
	nose.radial_segments = 12
	nose.material = accent_mat
	p.call(nose, Vector3(0, -0.01, -0.62), Vector3(-90, 0, 0), Vector3(1.5, 1.0, 0.7))

	# Cockpit canopy
	var canopy := SphereMesh.new()
	canopy.radius = 0.11
	canopy.height = 0.22
	canopy.material = canopy_mat
	p.call(canopy, Vector3(0, 0.12, -0.16), Vector3.ZERO, Vector3(1.1, 0.7, 1.7))

	# Swept wings with tip fins
	var wing := BoxMesh.new()
	wing.size = Vector3(0.5, 0.045, 0.34)
	wing.material = body_mat
	p.call(wing, Vector3(-0.42, -0.03, 0.16), Vector3(0, -18, -4), Vector3.ONE)
	p.call(wing, Vector3(0.42, -0.03, 0.16), Vector3(0, 18, 4), Vector3.ONE)
	var fin := BoxMesh.new()
	fin.size = Vector3(0.045, 0.15, 0.22)
	fin.material = accent_mat
	p.call(fin, Vector3(-0.62, 0.03, 0.24), Vector3(0, -18, 0), Vector3.ONE)
	p.call(fin, Vector3(0.62, 0.03, 0.24), Vector3(0, 18, 0), Vector3.ONE)

	# Twin engine pods with glow nozzles
	var pod := CylinderMesh.new()
	pod.top_radius = 0.085
	pod.bottom_radius = 0.07
	pod.height = 0.45
	pod.radial_segments = 10
	pod.material = dark_mat
	p.call(pod, Vector3(-0.24, -0.02, 0.36), Vector3(90, 0, 0), Vector3.ONE)
	p.call(pod, Vector3(0.24, -0.02, 0.36), Vector3(90, 0, 0), Vector3.ONE)
	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.062
	nozzle.bottom_radius = 0.062
	nozzle.height = 0.05
	nozzle.radial_segments = 10
	nozzle.material = engine
	p.call(nozzle, Vector3(-0.24, -0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE)
	p.call(nozzle, Vector3(0.24, -0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE)

	# Dorsal fin, apex leaning back
	var dfin := PrismMesh.new()
	dfin.size = Vector3(0.34, 0.2, 0.04)
	dfin.left_to_right = 0.8
	dfin.material = body_mat
	p.call(dfin, Vector3(0, 0.17, 0.3), Vector3(0, -90, 0), Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(-0.24, -0.02, 0.6), Vector3(0.24, -0.02, 0.6)]}

static func _build_raptor(p: Callable) -> Dictionary:
	var hull_mat := _mat(Color(0.25, 0.27, 0.3), 0.85, 0.35)
	var accent_mat := _mat(Color(0.88, 0.87, 0.84), 0.55, 0.4)
	var glow_mat := _mat(Color(0.04, 0.1, 0.12), 0.3, 0.5, Color(0.25, 0.85, 1.0), 2.6)
	var glass_mat := _mat(Color(0.05, 0.07, 0.1), 0.7, 0.12)
	var engine := _engine_mat()

	var blade := PrismMesh.new()
	blade.size = Vector3(1.3, 1.23, 0.05)
	blade.left_to_right = 0.5
	blade.material = hull_mat
	p.call(blade, Vector3(0, 0, -0.065), Vector3(-90, 0, 0), Vector3.ONE)

	var spine := PrismMesh.new()
	spine.size = Vector3(0.4, 1.15, 0.16)
	spine.left_to_right = 0.5
	spine.material = hull_mat
	p.call(spine, Vector3(0, 0.09, -0.02), Vector3(-90, 0, 0), Vector3.ONE)

	var keel := PrismMesh.new()
	keel.size = Vector3(0.26, 0.8, 0.12)
	keel.left_to_right = 0.5
	keel.material = hull_mat
	p.call(keel, Vector3(0, -0.075, 0.08), Vector3(-90, 0, 0), Vector3.ONE)

	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.05
	spike.height = 0.28
	spike.radial_segments = 8
	spike.material = accent_mat
	p.call(spike, Vector3(0, 0.03, -0.58), Vector3(-90, 0, 0), Vector3.ONE)

	var canopy := BoxMesh.new()
	canopy.size = Vector3(0.17, 0.05, 0.36)
	canopy.material = glass_mat
	p.call(canopy, Vector3(0, 0.175, -0.1), Vector3(-6, 0, 0), Vector3.ONE)

	var edge := BoxMesh.new()
	edge.size = Vector3(0.05, 0.03, 1.28)
	edge.material = accent_mat
	p.call(edge, Vector3(0.3, 0.02, -0.05), Vector3(0, 28, 0), Vector3.ONE)
	p.call(edge, Vector3(-0.3, 0.02, -0.05), Vector3(0, -28, 0), Vector3.ONE)

	var strip := BoxMesh.new()
	strip.size = Vector3(0.035, 0.028, 1.1)
	strip.material = glow_mat
	p.call(strip, Vector3(0.25, 0.028, -0.025), Vector3(0, 28, 0), Vector3.ONE)
	p.call(strip, Vector3(-0.25, 0.028, -0.025), Vector3(0, -28, 0), Vector3.ONE)

	var tail_strip := BoxMesh.new()
	tail_strip.size = Vector3(0.42, 0.024, 0.035)
	tail_strip.material = glow_mat
	p.call(tail_strip, Vector3(0.4, 0.028, 0.505), Vector3.ZERO, Vector3.ONE)
	p.call(tail_strip, Vector3(-0.4, 0.028, 0.505), Vector3.ZERO, Vector3.ONE)

	var fin := PrismMesh.new()
	fin.size = Vector3(0.34, 0.22, 0.03)
	fin.left_to_right = 0.12
	fin.material = hull_mat
	p.call(fin, Vector3(0.155, 0.24, 0.38), Vector3(22, 90, 0), Vector3.ONE)
	p.call(fin, Vector3(-0.155, 0.24, 0.38), Vector3(-22, 90, 0), Vector3.ONE)

	var pod := BoxMesh.new()
	pod.size = Vector3(0.15, 0.11, 0.32)
	pod.material = hull_mat
	p.call(pod, Vector3(0.16, -0.04, 0.41), Vector3.ZERO, Vector3.ONE)
	p.call(pod, Vector3(-0.16, -0.04, 0.41), Vector3.ZERO, Vector3.ONE)

	var collar := TorusMesh.new()
	collar.inner_radius = 0.04
	collar.outer_radius = 0.08
	collar.material = accent_mat
	p.call(collar, Vector3(0.16, -0.04, 0.575), Vector3(90, 0, 0), Vector3.ONE)
	p.call(collar, Vector3(-0.16, -0.04, 0.575), Vector3(90, 0, 0), Vector3.ONE)

	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.06
	nozzle.bottom_radius = 0.05
	nozzle.height = 0.07
	nozzle.radial_segments = 10
	nozzle.material = engine
	p.call(nozzle, Vector3(0.16, -0.04, 0.605), Vector3(90, 0, 0), Vector3.ONE)
	p.call(nozzle, Vector3(-0.16, -0.04, 0.605), Vector3(90, 0, 0), Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(-0.16, -0.04, 0.605), Vector3(0.16, -0.04, 0.605)]}

static func _build_manta(p: Callable) -> Dictionary:
	var hull_mat := _mat(Color(0.28, 0.18, 0.42), 0.15, 0.3)
	var teal_mat := _mat(Color(0.09, 0.22, 0.26), 0.2, 0.35)
	var glow_mat := _mat(Color(0.2, 0.7, 0.65), 0.0, 0.4, Color(0.1, 0.9, 0.8), 3.0)
	var canopy_mat := _mat(Color(0.05, 0.1, 0.14), 0.1, 0.08, Color(0.1, 0.9, 0.8), 0.5)
	var engine := _engine_mat()

	# Central body: wide squashed sphere
	var body := SphereMesh.new()
	body.radius = 0.32
	body.height = 0.3
	body.material = hull_mat
	p.call(body, Vector3(0, 0.06, 0.02), Vector3.ZERO, Vector3(1.1, 1.0, 1.5))

	# Nose dome blending into the body front
	var nose := SphereMesh.new()
	nose.radius = 0.22
	nose.height = 0.15
	nose.material = hull_mat
	p.call(nose, Vector3(0, 0.03, -0.42), Vector3.ZERO, Vector3(1.25, 1.0, 1.35))

	# Teal underbelly mass
	var belly := SphereMesh.new()
	belly.radius = 0.26
	belly.height = 0.2
	belly.material = teal_mat
	p.call(belly, Vector3(0, 0.0, 0.04), Vector3.ZERO, Vector3(1.05, 1.0, 1.5))

	# Wing arc: flattened ellipsoids, swept back, tips drooped
	var wing := SphereMesh.new()
	wing.radius = 0.3
	wing.height = 0.11
	wing.material = hull_mat
	p.call(wing, Vector3(0.33, 0.045, 0.06), Vector3(0, -10, -7), Vector3(1.05, 1.0, 0.8))
	p.call(wing, Vector3(-0.33, 0.045, 0.06), Vector3(0, 10, 7), Vector3(1.05, 1.0, 0.8))

	# Drooped wingtip pods
	var tip_pod := SphereMesh.new()
	tip_pod.radius = 0.05
	tip_pod.height = 0.075
	tip_pod.material = teal_mat
	p.call(tip_pod, Vector3(0.59, 0.0, 0.08), Vector3.ZERO, Vector3(1.0, 1.0, 1.8))
	p.call(tip_pod, Vector3(-0.59, 0.0, 0.08), Vector3.ZERO, Vector3(1.0, 1.0, 1.8))

	# Raised smooth cockpit dome (dark glass, faint inner glow)
	var dome := SphereMesh.new()
	dome.radius = 0.13
	dome.height = 0.2
	dome.material = canopy_mat
	p.call(dome, Vector3(0, 0.16, -0.14), Vector3.ZERO, Vector3(1.0, 1.0, 1.35))

	# Bioluminescent gill ring half-sunk behind the cockpit
	var gill := TorusMesh.new()
	gill.inner_radius = 0.14
	gill.outer_radius = 0.18
	gill.material = glow_mat
	p.call(gill, Vector3(0, 0.08, 0.16), Vector3(90, 0, 0), Vector3(1.3, 1.0, 1.0))

	# Tapering tail spine reaching back between the nozzles
	var spine := CylinderMesh.new()
	spine.top_radius = 0.0
	spine.bottom_radius = 0.055
	spine.height = 0.55
	spine.radial_segments = 12
	spine.material = hull_mat
	p.call(spine, Vector3(0, 0.08, 0.4), Vector3(90, 0, 0), Vector3.ONE)

	# Lure bulb capping the tail spine
	var tail_bulb := SphereMesh.new()
	tail_bulb.radius = 0.03
	tail_bulb.height = 0.06
	tail_bulb.material = glow_mat
	p.call(tail_bulb, Vector3(0, 0.08, 0.64), Vector3.ZERO, Vector3.ONE)

	# Twin engine pods flowing out of the trailing edge
	var pod := SphereMesh.new()
	pod.radius = 0.12
	pod.height = 0.17
	pod.material = teal_mat
	p.call(pod, Vector3(0.22, 0.0, 0.33), Vector3.ZERO, Vector3(0.85, 1.0, 1.75))
	p.call(pod, Vector3(-0.22, 0.0, 0.33), Vector3.ZERO, Vector3(0.85, 1.0, 1.75))

	# Nozzles
	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.08
	nozzle.bottom_radius = 0.08
	nozzle.height = 0.06
	nozzle.radial_segments = 12
	nozzle.material = engine
	p.call(nozzle, Vector3(0.22, 0.0, 0.55), Vector3(90, 0, 0), Vector3.ONE)
	p.call(nozzle, Vector3(-0.22, 0.0, 0.55), Vector3(90, 0, 0), Vector3.ONE)

	# Anglerfish lure line: glow dots along the wing leading edges
	var lure := SphereMesh.new()
	lure.radius = 0.028
	lure.height = 0.056
	lure.material = glow_mat
	p.call(lure, Vector3(0.15, 0.11, -0.36), Vector3.ZERO, Vector3.ONE)
	p.call(lure, Vector3(-0.15, 0.11, -0.36), Vector3.ZERO, Vector3.ONE)
	p.call(lure, Vector3(0.33, 0.065, -0.15), Vector3.ZERO, Vector3.ONE)
	p.call(lure, Vector3(-0.33, 0.065, -0.15), Vector3.ZERO, Vector3.ONE)
	p.call(lure, Vector3(0.48, 0.05, -0.04), Vector3.ZERO, Vector3.ONE)
	p.call(lure, Vector3(-0.48, 0.05, -0.04), Vector3.ZERO, Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(-0.22, 0.0, 0.55), Vector3(0.22, 0.0, 0.55)]}

static func _build_hammer(p: Callable) -> Dictionary:
	var hull_mat := _mat(Color(0.85, 0.45, 0.1), 0.3, 0.6)
	var steel_mat := _mat(Color(0.55, 0.57, 0.6), 0.7, 0.4)
	var dark_mat := _mat(Color(0.07, 0.07, 0.08), 0.25, 0.8)
	var white_mat := _mat(Color(0.9, 0.9, 0.87), 0.2, 0.55)
	var visor_mat := _mat(Color(0.2, 0.12, 0.05), 0.1, 0.4, Color(1.0, 0.65, 0.2), 1.5)
	var engine := _engine_mat()

	var hull := BoxMesh.new()
	hull.size = Vector3(0.62, 0.26, 0.92)
	hull.material = hull_mat
	p.call(hull, Vector3(0, 0, 0.08), Vector3.ZERO, Vector3.ONE)

	var upper := BoxMesh.new()
	upper.size = Vector3(0.46, 0.15, 0.68)
	upper.material = hull_mat
	p.call(upper, Vector3(0, 0.155, 0.1), Vector3.ZERO, Vector3.ONE)

	var prow := BoxMesh.new()
	prow.size = Vector3(1.3, 0.22, 0.24)
	prow.material = hull_mat
	p.call(prow, Vector3(0, 0, -0.6), Vector3.ZERO, Vector3.ONE)

	var prow_face := BoxMesh.new()
	prow_face.size = Vector3(1.14, 0.15, 0.05)
	prow_face.material = dark_mat
	p.call(prow_face, Vector3(0, 0, -0.71), Vector3.ZERO, Vector3.ONE)

	var neck := BoxMesh.new()
	neck.size = Vector3(0.36, 0.2, 0.34)
	neck.material = steel_mat
	p.call(neck, Vector3(0, 0, -0.42), Vector3.ZERO, Vector3.ONE)

	var pod := BoxMesh.new()
	pod.size = Vector3(0.24, 0.2, 0.56)
	pod.material = steel_mat
	p.call(pod, Vector3(-0.43, -0.02, 0.14), Vector3.ZERO, Vector3.ONE)
	p.call(pod, Vector3(0.43, -0.02, 0.14), Vector3.ZERO, Vector3.ONE)

	var grille := BoxMesh.new()
	grille.size = Vector3(0.2, 0.14, 0.06)
	grille.material = dark_mat
	p.call(grille, Vector3(-0.43, -0.02, -0.13), Vector3.ZERO, Vector3.ONE)
	p.call(grille, Vector3(0.43, -0.02, -0.13), Vector3.ZERO, Vector3.ONE)

	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.024
	pipe.bottom_radius = 0.024
	pipe.height = 0.66
	pipe.radial_segments = 8
	pipe.material = steel_mat
	p.call(pipe, Vector3(-0.17, 0.245, 0.09), Vector3(90, 0, 0), Vector3.ONE)
	p.call(pipe, Vector3(0.17, 0.245, 0.09), Vector3(90, 0, 0), Vector3.ONE)

	var visor := BoxMesh.new()
	visor.size = Vector3(0.32, 0.05, 0.06)
	visor.material = visor_mat
	p.call(visor, Vector3(0, 0.16, -0.25), Vector3.ZERO, Vector3.ONE)

	var mast := CylinderMesh.new()
	mast.top_radius = 0.012
	mast.bottom_radius = 0.012
	mast.height = 0.11
	mast.radial_segments = 6
	mast.material = steel_mat
	p.call(mast, Vector3(-0.16, 0.285, 0.32), Vector3.ZERO, Vector3.ONE)

	var tip := SphereMesh.new()
	tip.radius = 0.016
	tip.height = 0.032
	tip.material = white_mat
	p.call(tip, Vector3(-0.16, 0.33, 0.32), Vector3.ZERO, Vector3.ONE)

	var tank := CapsuleMesh.new()
	tank.radius = 0.055
	tank.height = 0.4
	tank.material = steel_mat
	p.call(tank, Vector3(0.43, 0.11, 0.18), Vector3(90, 0, 0), Vector3.ONE)

	var prow_stripe := BoxMesh.new()
	prow_stripe.size = Vector3(0.12, 0.014, 0.2)
	prow_stripe.material = white_mat
	p.call(prow_stripe, Vector3(-0.3, 0.115, -0.6), Vector3.ZERO, Vector3.ONE)
	p.call(prow_stripe, Vector3(0.3, 0.115, -0.6), Vector3.ZERO, Vector3.ONE)

	var hull_stripe := BoxMesh.new()
	hull_stripe.size = Vector3(0.47, 0.014, 0.07)
	hull_stripe.material = dark_mat
	p.call(hull_stripe, Vector3(0, 0.235, 0.3), Vector3.ZERO, Vector3.ONE)

	var housing := BoxMesh.new()
	housing.size = Vector3(0.64, 0.18, 0.12)
	housing.material = dark_mat
	p.call(housing, Vector3(0, 0, 0.56), Vector3.ZERO, Vector3.ONE)

	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.07
	nozzle.bottom_radius = 0.05
	nozzle.height = 0.09
	nozzle.radial_segments = 12
	nozzle.material = engine
	p.call(nozzle, Vector3(-0.22, 0, 0.65), Vector3(90, 0, 0), Vector3.ONE)
	p.call(nozzle, Vector3(0, 0, 0.65), Vector3(90, 0, 0), Vector3.ONE)
	p.call(nozzle, Vector3(0.22, 0, 0.65), Vector3(90, 0, 0), Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(-0.22, 0, 0.65), Vector3(0, 0, 0.65), Vector3(0.22, 0, 0.65)]}

static func _build_comet(p: Callable) -> Dictionary:
	var body_mat := _mat(Color(0.85, 0.82, 0.78), 0.7, 0.25)
	var chrome_mat := _mat(Color(0.9, 0.92, 0.95), 1.0, 0.12)
	var red_mat := _mat(Color(0.8, 0.1, 0.12), 0.45, 0.35)
	var glass_mat := _mat(Color(0.16, 0.22, 0.3), 0.85, 0.1)
	var bell_mat := _mat(Color(0.35, 0.36, 0.4), 0.9, 0.3)
	var porthole_mat := _mat(Color(1.0, 0.92, 0.75), 0.1, 0.4, Color(1.0, 0.85, 0.55), 1.5)
	var engine := _engine_mat()

	var hull := CapsuleMesh.new()
	hull.radius = 0.21
	hull.height = 1.3
	hull.material = body_mat
	p.call(hull, Vector3(0, 0.03, -0.05), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.75))

	var nose := SphereMesh.new()
	nose.radius = 0.16
	nose.height = 0.32
	nose.material = chrome_mat
	p.call(nose, Vector3(0, 0.03, -0.62), Vector3.ZERO, Vector3(1.05, 0.78, 0.8))

	var nose_ring := TorusMesh.new()
	nose_ring.inner_radius = 0.18
	nose_ring.outer_radius = 0.235
	nose_ring.material = red_mat
	p.call(nose_ring, Vector3(0, 0.03, -0.4), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.75))

	var canopy := SphereMesh.new()
	canopy.radius = 0.12
	canopy.height = 0.24
	canopy.material = glass_mat
	p.call(canopy, Vector3(0, 0.14, -0.22), Vector3.ZERO, Vector3(0.9, 0.8, 1.25))

	var fin := PrismMesh.new()
	fin.size = Vector3(0.5, 0.3, 0.035)
	fin.left_to_right = 0.0
	fin.material = red_mat
	p.call(fin, Vector3(0, 0.19, 0.4), Vector3(0, 90, 0), Vector3.ONE)
	p.call(fin, Vector3(-0.139, -0.05, 0.4), Vector3(-60, -90, 180), Vector3.ONE)
	p.call(fin, Vector3(0.139, -0.05, 0.4), Vector3(60, -90, 180), Vector3.ONE)

	var collar := TorusMesh.new()
	collar.inner_radius = 0.145
	collar.outer_radius = 0.205
	collar.material = chrome_mat
	p.call(collar, Vector3(0, 0.02, 0.5), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.78))

	var bell := CylinderMesh.new()
	bell.top_radius = 0.14
	bell.bottom_radius = 0.08
	bell.height = 0.18
	bell.radial_segments = 14
	bell.material = bell_mat
	p.call(bell, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE)

	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.12
	nozzle.bottom_radius = 0.12
	nozzle.height = 0.06
	nozzle.radial_segments = 12
	nozzle.material = engine
	p.call(nozzle, Vector3(0, 0.02, 0.66), Vector3(90, 0, 0), Vector3.ONE)

	var porthole := SphereMesh.new()
	porthole.radius = 0.022
	porthole.height = 0.044
	porthole.material = porthole_mat
	p.call(porthole, Vector3(-0.202, 0.07, -0.18), Vector3.ZERO, Vector3.ONE)
	p.call(porthole, Vector3(-0.202, 0.07, 0.0), Vector3.ZERO, Vector3.ONE)
	p.call(porthole, Vector3(-0.202, 0.07, 0.18), Vector3.ZERO, Vector3.ONE)
	p.call(porthole, Vector3(0.202, 0.07, -0.18), Vector3.ZERO, Vector3.ONE)
	p.call(porthole, Vector3(0.202, 0.07, 0.0), Vector3.ZERO, Vector3.ONE)
	p.call(porthole, Vector3(0.202, 0.07, 0.18), Vector3.ZERO, Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(0, 0.02, 0.66)]}

static func _build_outrider(p: Callable) -> Dictionary:
	var bronze := _mat(Color(0.65, 0.4, 0.2), 0.85, 0.3)
	var dark := _mat(Color(0.1, 0.1, 0.12), 0.6, 0.45)
	var glass := _mat(Color(0.05, 0.14, 0.18), 0.9, 0.08)
	var plasma := _mat(Color(0.1, 0.9, 1.0), 0.0, 0.3, Color(0.2, 0.95, 1.0), 3.5)
	var engine := _engine_mat()

	var hull := CapsuleMesh.new()
	hull.radius = 0.16
	hull.height = 1.2
	hull.material = bronze
	p.call(hull, Vector3(0.42, 0.06, 0.0), Vector3(90, 0, 0), Vector3.ONE)
	p.call(hull, Vector3(-0.42, 0.06, 0.0), Vector3(90, 0, 0), Vector3.ONE)

	var spinner := CylinderMesh.new()
	spinner.top_radius = 0.0
	spinner.bottom_radius = 0.12
	spinner.height = 0.24
	spinner.radial_segments = 16
	spinner.material = dark
	p.call(spinner, Vector3(0.42, 0.06, -0.62), Vector3(-90, 0, 0), Vector3.ONE)
	p.call(spinner, Vector3(-0.42, 0.06, -0.62), Vector3(-90, 0, 0), Vector3.ONE)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.2
	ring.material = plasma
	p.call(ring, Vector3(0.42, 0.06, -0.5), Vector3(90, 0, 0), Vector3.ONE)
	p.call(ring, Vector3(-0.42, 0.06, -0.5), Vector3(90, 0, 0), Vector3.ONE)

	var arc := CylinderMesh.new()
	arc.top_radius = 0.02
	arc.bottom_radius = 0.02
	arc.height = 0.84
	arc.radial_segments = 8
	arc.material = plasma
	p.call(arc, Vector3(0.0, 0.06, -0.56), Vector3(0, 0, 90), Vector3.ONE)

	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.13
	nozzle.bottom_radius = 0.09
	nozzle.height = 0.16
	nozzle.radial_segments = 16
	nozzle.material = engine
	p.call(nozzle, Vector3(0.42, 0.06, 0.58), Vector3(90, 0, 0), Vector3.ONE)
	p.call(nozzle, Vector3(-0.42, 0.06, 0.58), Vector3(90, 0, 0), Vector3.ONE)

	var pod := CapsuleMesh.new()
	pod.radius = 0.09
	pod.height = 0.5
	pod.material = dark
	p.call(pod, Vector3(0.0, -0.02, 0.18), Vector3(90, 0, 0), Vector3.ONE)

	var canopy := SphereMesh.new()
	canopy.radius = 0.07
	canopy.height = 0.14
	canopy.material = glass
	p.call(canopy, Vector3(0.0, 0.05, 0.08), Vector3.ZERO, Vector3(0.9, 0.6, 1.7))

	var pylon := BoxMesh.new()
	pylon.size = Vector3(0.34, 0.028, 0.07)
	pylon.material = bronze
	p.call(pylon, Vector3(0.24, 0.02, -0.02), Vector3(0, -18, 12), Vector3.ONE)
	p.call(pylon, Vector3(0.24, 0.02, 0.36), Vector3(0, 18, 12), Vector3.ONE)
	p.call(pylon, Vector3(-0.24, 0.02, -0.02), Vector3(0, 18, -12), Vector3.ONE)
	p.call(pylon, Vector3(-0.24, 0.02, 0.36), Vector3(0, -18, -12), Vector3.ONE)

	var fin := PrismMesh.new()
	fin.size = Vector3(0.03, 0.24, 0.3)
	fin.material = dark
	p.call(fin, Vector3(0.42, 0.2, 0.4), Vector3(18, 0, 0), Vector3.ONE)
	p.call(fin, Vector3(-0.42, 0.2, 0.4), Vector3(18, 0, 0), Vector3.ONE)

	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.05
	spike.height = 0.14
	spike.radial_segments = 12
	spike.material = bronze
	p.call(spike, Vector3(0.0, -0.02, 0.47), Vector3(90, 0, 0), Vector3.ONE)

	return {
		"engine_mat": engine,
		"nozzles": [Vector3(0.42, 0.06, 0.65), Vector3(-0.42, 0.06, 0.65)]
	}

static func _build_shard(p: Callable) -> Dictionary:
	var obsidian := _mat(Color(0.08, 0.06, 0.12), 0.6, 0.25)
	var obsidian_lt := _mat(Color(0.14, 0.10, 0.20), 0.7, 0.2)
	var glow := _mat(Color(0.5, 0.08, 0.42), 0.1, 0.4, Color(1.0, 0.2, 0.9), 3.0)
	var core_mat := _mat(Color(1.0, 0.55, 0.95), 0.0, 0.3, Color(1.0, 0.2, 0.9), 4.6)
	var engine := _engine_mat()

	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.17
	spike.height = 0.92
	spike.radial_segments = 4
	spike.material = obsidian
	p.call(spike, Vector3(0.0, 0.04, -0.26), Vector3(-90.0, 0.0, 0.0), Vector3.ONE)
	p.call(spike, Vector3(0.16, -0.02, -0.05), Vector3(-84.0, -14.0, 0.0), Vector3(0.55, 0.6, 0.55))
	p.call(spike, Vector3(-0.3, 0.1, -0.12), Vector3(-82.0, 10.0, 0.0), Vector3(0.45, 0.75, 0.45))
	p.call(spike, Vector3(-0.26, 0.06, 0.38), Vector3(86.0, -14.0, 0.0), Vector3(0.4, 0.45, 0.4))
	p.call(spike, Vector3(0.24, 0.1, 0.34), Vector3(94.0, 10.0, 0.0), Vector3(0.35, 0.55, 0.35))

	var plate := PrismMesh.new()
	plate.size = Vector3(0.2, 0.26, 0.8)
	plate.left_to_right = 0.3
	plate.material = obsidian
	p.call(plate, Vector3(-0.26, 0.06, 0.06), Vector3(8.0, -22.0, -28.0), Vector3.ONE)
	p.call(plate, Vector3(0.28, 0.02, 0.16), Vector3(-6.0, 15.0, 35.0), Vector3(0.9, 0.85, 0.9))
	p.call(plate, Vector3(0.05, 0.16, 0.1), Vector3(8.0, -6.0, 72.0), Vector3(0.8, 0.75, 0.85))
	p.call(plate, Vector3(0.0, 0.05, 0.28), Vector3(-4.0, 6.0, 180.0), Vector3(0.9, 0.8, 0.6))

	var knife := BoxMesh.new()
	knife.size = Vector3(0.07, 0.2, 0.64)
	knife.material = obsidian
	p.call(knife, Vector3(-0.12, 0.14, 0.3), Vector3(10.0, -18.0, -35.0), Vector3.ONE)
	p.call(knife, Vector3(0.14, 0.12, 0.34), Vector3(-8.0, 26.0, 30.0), Vector3(0.9, 0.8, 1.1))
	p.call(knife, Vector3(-0.38, 0.0, 0.3), Vector3(5.0, 30.0, 60.0), Vector3(0.8, 0.7, 0.9))
	p.call(knife, Vector3(0.4, 0.08, 0.02), Vector3(-12.0, -20.0, -50.0), Vector3(0.7, 0.9, 0.8))
	p.call(knife, Vector3(0.03, -0.07, 0.12), Vector3(4.0, 10.0, 88.0), Vector3(1.1, 0.6, 1.2))

	var shardlet := PrismMesh.new()
	shardlet.size = Vector3(0.1, 0.18, 0.36)
	shardlet.left_to_right = 0.6
	shardlet.material = obsidian_lt
	p.call(shardlet, Vector3(-0.58, 0.18, -0.02), Vector3(18.0, -35.0, 40.0), Vector3.ONE)
	p.call(shardlet, Vector3(0.56, 0.14, 0.3), Vector3(-25.0, 28.0, -15.0), Vector3(0.85, 0.9, 1.1))
	p.call(shardlet, Vector3(0.24, 0.21, -0.3), Vector3(30.0, 10.0, -60.0), Vector3(0.7, 0.8, 0.8))

	var crack := BoxMesh.new()
	crack.size = Vector3(0.02, 0.1, 0.5)
	crack.material = glow
	p.call(crack, Vector3(-0.16, 0.1, 0.12), Vector3(10.0, -20.0, -30.0), Vector3.ONE)
	p.call(crack, Vector3(0.18, 0.05, 0.02), Vector3(-6.0, 16.0, 40.0), Vector3(0.9, 1.1, 0.85))

	var core := SphereMesh.new()
	core.radius = 0.11
	core.height = 0.22
	core.material = core_mat
	p.call(core, Vector3(0.0, 0.07, 0.06), Vector3.ZERO, Vector3.ONE)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.09
	ring.outer_radius = 0.13
	ring.material = glow
	p.call(ring, Vector3(0.0, 0.05, 0.5), Vector3(90.0, 0.0, 0.0), Vector3.ONE)

	var vent := CylinderMesh.new()
	vent.top_radius = 0.1
	vent.bottom_radius = 0.05
	vent.height = 0.16
	vent.radial_segments = 4
	vent.material = engine
	p.call(vent, Vector3(0.0, 0.05, 0.48), Vector3(90.0, 0.0, 0.0), Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(0.0, 0.05, 0.57)]}

static func _build_wraith(p: Callable) -> Dictionary:
	var hull := _mat(Color(0.04, 0.04, 0.05), 0.6, 0.3)
	var glass := _mat(Color(0.02, 0.03, 0.05), 1.0, 0.05)
	var edge := _mat(Color(0.08, 0.04, 0.02), 0.0, 0.6, Color(1.0, 0.45, 0.1), 3.5)
	var engine := _engine_mat()

	# Main wing blades: needle nose at z=-0.7 sweeping to tips at (+/-0.69, 0.22)
	var wing := BoxMesh.new()
	wing.size = Vector3(1.12, 0.06, 0.36)
	wing.material = hull
	p.call(wing, Vector3(0.213, 0.0, -0.124), Vector3(0.0, -53.6, 0.0), Vector3.ONE)
	p.call(wing, Vector3(-0.213, 0.0, -0.124), Vector3(0.0, 53.6, 0.0), Vector3.ONE)

	# Center spine running nose to engine shelf
	var spine := BoxMesh.new()
	spine.size = Vector3(0.28, 0.075, 1.1)
	spine.material = hull
	p.call(spine, Vector3(0.0, 0.0, -0.1), Vector3.ZERO, Vector3.ONE)

	# Rear engine shelf: flat center bar of the W trailing edge
	var shelf := BoxMesh.new()
	shelf.size = Vector3(0.5, 0.07, 0.4)
	shelf.material = hull
	p.call(shelf, Vector3(0.0, 0.0, 0.30), Vector3.ZERO, Vector3.ONE)

	# Needle nose spike
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.045
	spike.height = 0.34
	spike.radial_segments = 6
	spike.material = hull
	p.call(spike, Vector3(0.0, 0.0, -0.57), Vector3(-90.0, 0.0, 0.0), Vector3.ONE)

	# Sawtooth teeth: 45-degree diamonds poking rear points out of the trailing edge
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.3, 0.055, 0.3)
	tooth.material = hull
	p.call(tooth, Vector3(0.37, 0.0, 0.31), Vector3(0.0, 45.0, 0.0), Vector3.ONE)
	p.call(tooth, Vector3(-0.37, 0.0, 0.31), Vector3(0.0, -45.0, 0.0), Vector3.ONE)

	# Low glass blister sunk into the spine
	var canopy := SphereMesh.new()
	canopy.radius = 0.12
	canopy.height = 0.08
	canopy.material = glass
	p.call(canopy, Vector3(0.0, 0.03, -0.2), Vector3.ZERO, Vector3(1.0, 1.0, 1.7))

	# Blazing outline: leading edges
	var strip_le := BoxMesh.new()
	strip_le.size = Vector3(1.06, 0.02, 0.05)
	strip_le.material = edge
	p.call(strip_le, Vector3(0.345, 0.0, -0.22), Vector3(0.0, -53.6, 0.0), Vector3.ONE)
	p.call(strip_le, Vector3(-0.345, 0.0, -0.22), Vector3(0.0, 53.6, 0.0), Vector3.ONE)

	# Blazing outline: raked wingtip edges
	var strip_tip := BoxMesh.new()
	strip_tip.size = Vector3(0.36, 0.02, 0.05)
	strip_tip.material = edge
	p.call(strip_tip, Vector3(0.539, 0.0, 0.319), Vector3(0.0, 36.4, 0.0), Vector3.ONE)
	p.call(strip_tip, Vector3(-0.539, 0.0, 0.319), Vector3(0.0, -36.4, 0.0), Vector3.ONE)

	# Blazing outline: forward-swept trailing edges, glowing through the notches
	var strip_te := BoxMesh.new()
	strip_te.size = Vector3(0.68, 0.02, 0.05)
	strip_te.material = edge
	p.call(strip_te, Vector3(0.2, 0.0, 0.148), Vector3(0.0, -53.6, 0.0), Vector3.ONE)
	p.call(strip_te, Vector3(-0.2, 0.0, 0.148), Vector3(0.0, 53.6, 0.0), Vector3.ONE)

	# Blazing outline: sawtooth rear edges of both teeth
	var strip_tooth := BoxMesh.new()
	strip_tooth.size = Vector3(0.32, 0.02, 0.05)
	strip_tooth.material = edge
	p.call(strip_tooth, Vector3(0.476, 0.0, 0.416), Vector3(0.0, 45.0, 0.0), Vector3.ONE)
	p.call(strip_tooth, Vector3(0.264, 0.0, 0.416), Vector3(0.0, -45.0, 0.0), Vector3.ONE)
	p.call(strip_tooth, Vector3(-0.476, 0.0, 0.416), Vector3(0.0, -45.0, 0.0), Vector3.ONE)
	p.call(strip_tooth, Vector3(-0.264, 0.0, 0.416), Vector3(0.0, 45.0, 0.0), Vector3.ONE)

	# Twin flat wide nozzles half-buried in the shelf's rear face
	var nozzle := BoxMesh.new()
	nozzle.size = Vector3(0.18, 0.05, 0.12)
	nozzle.material = engine
	p.call(nozzle, Vector3(0.2, 0.0, 0.48), Vector3.ZERO, Vector3.ONE)
	p.call(nozzle, Vector3(-0.2, 0.0, 0.48), Vector3.ZERO, Vector3.ONE)

	return {
		"engine_mat": engine,
		"nozzles": [Vector3(0.2, 0.0, 0.55), Vector3(-0.2, 0.0, 0.55)],
	}

static func _build_swift(p: Callable) -> Dictionary:
	var pearl := _mat(Color(0.92, 0.9, 0.86), 0.4, 0.3)
	var gold := _mat(Color(0.9, 0.7, 0.2), 0.9, 0.2)
	var crimson := _mat(Color(0.72, 0.08, 0.1), 0.3, 0.35)
	var glass := _mat(Color(0.08, 0.1, 0.14), 0.9, 0.1)
	var amber := _mat(Color(1.0, 0.75, 0.3), 0.0, 0.4, Color(1.0, 0.55, 0.12), 2.5)
	var engine := _engine_mat()

	var hull := CapsuleMesh.new()
	hull.radius = 0.14
	hull.height = 1.0
	hull.material = pearl
	p.call(hull, Vector3(0, 0.03, 0.0), Vector3(90, 0, 0), Vector3.ONE)

	var beak := CylinderMesh.new()
	beak.top_radius = 0.0
	beak.bottom_radius = 0.14
	beak.height = 0.42
	beak.radial_segments = 24
	beak.material = pearl
	p.call(beak, Vector3(0, 0.01, -0.52), Vector3(-103, 0, 0), Vector3.ONE)

	var throat := BoxMesh.new()
	throat.size = Vector3(0.12, 0.05, 0.24)
	throat.material = crimson
	p.call(throat, Vector3(0, -0.075, -0.42), Vector3(-12, 0, 0), Vector3.ONE)

	var canopy := SphereMesh.new()
	canopy.radius = 0.095
	canopy.height = 0.13
	canopy.material = glass
	p.call(canopy, Vector3(0, 0.16, -0.14), Vector3.ZERO, Vector3(0.85, 1.0, 1.7))

	var wing_in := BoxMesh.new()
	wing_in.size = Vector3(0.36, 0.035, 0.20)
	wing_in.material = pearl
	p.call(wing_in, Vector3(0.267, 0.05, 0.235), Vector3(0, 30, 0), Vector3.ONE)
	p.call(wing_in, Vector3(-0.267, 0.05, 0.235), Vector3(0, -30, 0), Vector3.ONE)

	var wing_out := BoxMesh.new()
	wing_out.size = Vector3(0.48, 0.03, 0.14)
	wing_out.material = pearl
	p.call(wing_out, Vector3(0.545, 0.05, -0.046), Vector3(0, 55, 0), Vector3.ONE)
	p.call(wing_out, Vector3(-0.545, 0.05, -0.046), Vector3(0, -55, 0), Vector3.ONE)

	var trim_in := BoxMesh.new()
	trim_in.size = Vector3(0.34, 0.014, 0.11)
	trim_in.material = gold
	p.call(trim_in, Vector3(0.267, 0.072, 0.235), Vector3(0, 30, 0), Vector3.ONE)
	p.call(trim_in, Vector3(-0.267, 0.072, 0.235), Vector3(0, -30, 0), Vector3.ONE)

	var trim_out := BoxMesh.new()
	trim_out.size = Vector3(0.44, 0.014, 0.075)
	trim_out.material = gold
	p.call(trim_out, Vector3(0.545, 0.068, -0.046), Vector3(0, 55, 0), Vector3.ONE)
	p.call(trim_out, Vector3(-0.545, 0.068, -0.046), Vector3(0, -55, 0), Vector3.ONE)

	var tip_light := SphereMesh.new()
	tip_light.radius = 0.04
	tip_light.height = 0.06
	tip_light.material = amber
	p.call(tip_light, Vector3(0.665, 0.055, -0.245), Vector3.ZERO, Vector3.ONE)
	p.call(tip_light, Vector3(-0.665, 0.055, -0.245), Vector3.ZERO, Vector3.ONE)

	var fork := BoxMesh.new()
	fork.size = Vector3(0.14, 0.03, 0.34)
	fork.material = pearl
	p.call(fork, Vector3(0.22, 0.06, 0.56), Vector3(0, 28, 0), Vector3.ONE)
	p.call(fork, Vector3(-0.22, 0.06, 0.56), Vector3(0, -28, 0), Vector3.ONE)

	var trim_fork := BoxMesh.new()
	trim_fork.size = Vector3(0.10, 0.014, 0.28)
	trim_fork.material = gold
	p.call(trim_fork, Vector3(0.22, 0.082, 0.56), Vector3(0, 28, 0), Vector3.ONE)
	p.call(trim_fork, Vector3(-0.22, 0.082, 0.56), Vector3(0, -28, 0), Vector3.ONE)

	var collar := TorusMesh.new()
	collar.inner_radius = 0.10
	collar.outer_radius = 0.145
	collar.material = gold
	p.call(collar, Vector3(0, 0.03, 0.45), Vector3(90, 0, 0), Vector3.ONE)

	var nozzle := CylinderMesh.new()
	nozzle.top_radius = 0.13
	nozzle.bottom_radius = 0.10
	nozzle.height = 0.14
	nozzle.radial_segments = 20
	nozzle.material = engine
	p.call(nozzle, Vector3(0, 0.03, 0.52), Vector3(90, 0, 0), Vector3.ONE)

	return {"engine_mat": engine, "nozzles": [Vector3(0, 0.03, 0.59)]}
