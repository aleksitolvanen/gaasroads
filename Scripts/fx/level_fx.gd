class_name LevelFx
extends Node3D

# A level's effects beyond its scenery models. The static builders give the
# six worlds their sky, haze, glow, star sprites, centrepiece materials and
# track tiles; game.gd's world builders call them. One instance per level
# owns what happens during play: the crash and the finish gate.
#
# Every mesh and material is made at load, never at the moment it first
# shows: the shader warmup can only draw what exists behind GET READY.

const _DIR := "res://Scripts/fx/"

# Star and dust sprites are soft and round, so they are drawn this much
# larger than the hard square quads they replace
const STAR_SCALE := 2.2

const GATE_RING_RADIUS := 11.5
# The gate's centre above the top of the track's last row
const GATE_CENTRE_HEIGHT := 4.0
const CRASH_SHAKE_SEC := 0.35
const CRASH_SHAKE_M := 0.2

# Toward Nebula Run's fire ring: 16 degrees left of the road and 3 degrees up.
# The ring, the lamp and the sky's glow lobe all take their direction from
# here, so the shine on the ice always has its source in view. Farther left, an
# upright phone would cut the ring off.
const NEBULA_RING_TOWARD := Vector3(-0.27526, 0.05234, -0.95994)
const NEBULA_RING_DISTANCE := 600.0

# Toward The Grid's eye: 9.5 degrees left of the road and 8 degrees up, where
# the cockpit's window frame leaves its name free and an upright phone shows
# the whole ball. Its halo in the sky takes its place from here too.
const GRID_EYE_TOWARD := Vector3(-0.16344, 0.13917, -0.97669)

# theme -> sky colours, the direction of its glow lobe (toward the world's
# light, as seen from the start of the track), the lobe's glow_power where the
# sky shader's own spreads it too wide, the haze colour, and how strongly
# bright things bloom where that is not 0.8. The Grid has a sky shader of its
# own, so no sky colours.
const WORLDS := {
	1: {"deep": Color(0.01, 0.0, 0.03), "cloud_a": Color(0.2, 0.06, 0.3), "cloud_b": Color(0.55, 0.18, 0.45),
		"glow": Color(0.275, 0.11, 0.025), "glow_power": 10.0, "toward": NEBULA_RING_TOWARD, "haze": Color(0.1, 0.04, 0.16), "offset": Vector2(0.1, 0.0)},
	2: {"deep": Color(0.02, 0.005, 0.0), "cloud_a": Color(0.3, 0.09, 0.02), "cloud_b": Color(0.55, 0.25, 0.05),
		"glow": Color(0.9, 0.4, 0.08), "toward": Vector3(-129, 77, -600), "haze": Color(0.22, 0.08, 0.02), "offset": Vector2(0.4, 0.05)},
	3: {"deep": Color(0.0, 0.008, 0.008), "cloud_a": Color(0.02, 0.1, 0.06), "cloud_b": Color(0.12, 0.04, 0.18),
		"glow": Color(0.04, 0.16, 0.08), "toward": Vector3(21, 15, -350), "haze": Color(0.015, 0.05, 0.035), "offset": Vector2(0.7, 0.1)},
	4: {"haze": Color(0.06, 0.05, 0.085), "bloom": 0.5},
	5: {"deep": Color(0.01, 0.008, 0.006), "cloud_a": Color(0.1, 0.07, 0.05), "cloud_b": Color(0.26, 0.12, 0.06),
		"glow": Color(0.3, 0.2, 0.12), "toward": Vector3(131, 22, -900), "haze": Color(0.06, 0.045, 0.035), "offset": Vector2(0.55, 0.0)},
	6: {"deep": Color(0.0, 0.02, 0.05), "cloud_a": Color(0.04, 0.24, 0.3), "cloud_b": Color(0.62, 0.18, 0.46),
		"glow": Color(0.6, 0.3, 0.16), "toward": Vector3(-24, 19, -600), "haze": Color(0.05, 0.09, 0.08), "offset": Vector2(0.85, 0.2)},
}

# theme -> the shader that draws its track tiles. The other themes keep a
# plain material (see game.gd's _init_track_materials).
const TILE_SHADERS := {1: "tile_nebula", 2: "tile_solar", 3: "tile_dark", 4: "tile_grid", 5: "tile_wreck", 6: "tile_bloom"}

# Held for the session: a shader's compiled programs go with its last reference
static var _shaders := {}
static var _noise: ImageTexture
static var _tile_detail := {}
static var _ice_normal_tex: NoiseTexture2D

var _fire_mats: Array[ShaderMaterial] = []
var _fire_mesh: QuadMesh
var _spark_mesh: QuadMesh
var _spark_ramp: Gradient
var _crash_ring_mesh: PlaneMesh
var _gate: Node3D
var _gate_vortex: ShaderMaterial
var _gate_backing: ShaderMaterial
var _gate_frame: StandardMaterial3D
var _gate_light: OmniLight3D
var _gate_ring_mesh: QuadMesh
var _flash: ColorRect
# Untyped: it holds freed nodes until the next count
var _crash_nodes: Array = []
var _crash_light: OmniLight3D
var _crash_light_tween: Tween
var _shake_until_msec := 0
var _shake_rng := RandomNumberGenerator.new()

static func _material(shader: String, params := {}) -> ShaderMaterial:
	if not _shaders.has(shader):
		_shaders[shader] = load(_DIR + shader + ".gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shaders[shader]
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

# One seamless 256 x 256 noise texture feeds every shader that needs noise
static func noise() -> ImageTexture:
	if _noise == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.02
		fn.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn.fractal_octaves = 5
		fn.seed = 5
		var img := fn.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise

# Every shader in this folder but the tile shaders ignores lights. A node
# that draws only such materials goes on the render layer the level's omni
# lights are kept off, so each material needs one shader program instead of a
# second one for the moments an omni light reaches it (see shader_warmup.gd).
static func unlit(node: GeometryInstance3D) -> GeometryInstance3D:
	node.layers = ShaderWarmup.LAYER_UNLIT
	return node

# ---------------- the six worlds ----------------

# Glow covers the six worlds; the other themes keep their plain environment
static func has_glow(theme: int) -> bool:
	return WORLDS.has(theme)

# Sky, haze and glow of a world. Ambient light stays the flat colour the
# caller set.
static func dress_environment(env: Environment, theme: int):
	if not WORLDS.has(theme):
		return
	var w: Dictionary = WORLDS[theme]
	var sky := Sky.new()
	if theme == 4:
		sky.sky_material = _material("grid_sky", {"noise_tex": noise(), "glow_dir": GRID_EYE_TOWARD,
			"ball": asin(GridCity.EYE_RADIUS / GridCity.EYE_DISTANCE)})
	else:
		sky.sky_material = _material("space_sky", {
			"noise_tex": noise(), "col_deep": w.deep, "col_a": w.cloud_a, "col_b": w.cloud_b,
			"glow_col": w.glow, "glow_dir": (w.toward as Vector3).normalized(), "offset": w.offset})
	if w.has("glow_power"):
		sky.sky_material.set_shader_parameter("glow_power", w.glow_power)
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

	# Haze tints the far track and scenery; far centrepieces, the grid floor
	# and the finish gate opt out in their shaders
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = w.haze
	env.fog_light_energy = 1.0
	env.fog_density = 0.85
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 520.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.0

	# Only what is brighter than white spills light. Tonemapping stays linear.
	env.glow_intensity = w.get("bloom", 0.8)
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.9
	env.glow_hdr_scale = 2.0
	env.glow_enabled = GameState.glow_enabled

# Sprite mesh for a star or dust MultiMesh. quad_size is the side of the
# square quad it replaces.
static func star_mesh(quad_size: float, tint := Color.WHITE) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * quad_size * STAR_SCALE
	quad.material = _material("star_sprite", {"tint": tint})
	# Behind every other see-through thing
	quad.material.render_priority = -30
	return quad

static func nebula_ring_mesh() -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(118, 118)
	plane.material = _material("nebula_ring", {"noise_tex": noise()})
	plane.material.render_priority = -20
	return plane

# Surface of a star sphere; params override sun_surface.gdshader's defaults
static func star_surface(params := {}) -> ShaderMaterial:
	var all := {"noise_tex": noise()}
	all.merge(params)
	return _material("sun_surface", all)

# Corona billboard to stand at a star's centre. inner is the star's radius as
# a fraction of half the billboard's size.
static func corona(size: float, params: Dictionary) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var all := {"noise_tex": noise()}
	all.merge(params)
	quad.material = _material("corona", all)
	quad.material.render_priority = -20
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader turns the quad toward the camera, out of its own bounds
	node.extra_cull_margin = size
	return unlit(node)

# Arches of plasma that rise from a star's surface and sink back, to stand at
# the star's centre. One MultiMesh, so one draw; sun_flares.gdshader bends,
# moves and places the ribbons, three to each of its four arches.
static func sun_flares(star_radius: float) -> MultiMeshInstance3D:
	var strip := PlaneMesh.new()
	strip.size = Vector2.ONE
	strip.subdivide_width = 71
	strip.subdivide_depth = 3
	strip.material = _material("sun_flares", {"noise_tex": noise(), "star_r": star_radius})
	# After the corona, before the finish gate
	strip.material.render_priority = -15
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = strip
	multi.instance_count = 12
	for i in multi.instance_count:
		multi.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader moves the ribbons out to the star's surface and above it
	node.custom_aabb = AABB(Vector3.ONE * -1.45 * star_radius, Vector3.ONE * 2.9 * star_radius)
	return unlit(node)

# Camera-facing streak for a strip whose length runs along its local Z
static func bolt_material(col: Color, energy: float, width: float) -> ShaderMaterial:
	return _material("bolt", {"col": col, "energy": energy, "width": width})

static func grid_floor_material() -> ShaderMaterial:
	var m := _material("grid_floor")
	# After the road and the city, which hide most of it
	m.render_priority = 2
	return m

# Sprite mesh for a MultiMesh of drifting lights; params are
# drift_sprite.gdshader's uniforms
static func drift_mesh(size: float, params: Dictionary) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = _material("drift_sprite", params)
	return quad

# The Graveyard's embers: 260 sparks rising beside the track down to z_min
static func embers(z_min: float) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xE3BE5
	var rise_span := 45.0
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = drift_mesh(0.9, {"col": Color(1.0, 0.45, 0.12), "energy": 2.2, "rise": 2.2, "rise_span": rise_span, "sway": 2.0})
	multi.instance_count = 260
	for i in 260:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var at := Vector3(9.0 + side * rng.randf_range(16.0, 90.0), rng.randf_range(-40.0, -5.0), rng.randf_range(z_min - 60.0, 20.0))
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.6, 1.6)), at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader lifts each ember above where its instance stands
	node.custom_aabb = AABB(Vector3(-85.0, -42.0, z_min - 64.0), Vector3(188.0, 84.0 + rise_span, 88.0 - z_min))
	return unlit(node)

# ---------------- track tiles ----------------

# Material for the track blocks h tiles tall in one of the six worlds, null in
# any other theme. Each world has one lit shader; a height has its own
# material because a side face cannot tell how tall its block is. A tile's
# variance comes from its place on the track alone, so nothing is stored per
# tile and merged blocks still read as single tiles.
static func tile_material(theme: int, h: int, glow: float) -> ShaderMaterial:
	if not TILE_SHADERS.has(theme):
		return null
	var t := (h - 1) / 8.0
	var params := {"noise_tex": noise(), "top_y": h * 0.5, "level": t}
	match theme:
		1:
			params["glow"] = glow
			params["normal_tex"] = _ice_normal()
		2, 3:
			params["glow"] = glow
		4:
			params["detail_tex"] = _detail(4)
			params["base_col"] = Color(0.05, 0.09, 0.13).lerp(Color(0.09, 0.06, 0.14), t)
			params["trace_col"] = Color(0.12, 0.85, 1.0).lerp(Color(0.75, 0.3, 1.0), t * 0.5)
			params["energy"] = glow * (0.68 + 0.44 * t)
		5:
			params["detail_tex"] = _detail(5)
			params["plate_col"] = Color(0.4, 0.31, 0.25).lerp(Color(0.55, 0.51, 0.46), t)
			params["ember_col"] = Color(0.62, 0.24, 0.08).lerp(Color(0.5, 0.34, 0.18), t)
			params["energy"] = glow * (0.55 + 0.05 * h)
			params["plate_rough"] = 0.82 - 0.14 * t
		6:
			params["detail_tex"] = _detail(6)
			params["cast_col"] = Color(0.82 + 0.14 * t, 0.9 - 0.05 * t, 0.86 - 0.12 * t)
			params["vein_col"] = Color(1.0, 0.45, 0.62).lerp(Color(1.0, 0.78, 0.38), t)
			params["energy"] = glow * (0.85 + 0.06 * h)
	return _material(TILE_SHADERS[theme], params)

# Bumps for Nebula Run's ice
static func _ice_normal() -> NoiseTexture2D:
	if _ice_normal_tex == null:
		var fn := FastNoiseLite.new()
		fn.seed = 11
		fn.frequency = 0.12
		_ice_normal_tex = NoiseTexture2D.new()
		_ice_normal_tex.width = 128
		_ice_normal_tex.height = 128
		_ice_normal_tex.noise = fn
		_ice_normal_tex.as_normal_map = true
		_ice_normal_tex.bump_strength = 6.0
		_ice_normal_tex.generate_mipmaps = true
	return _ice_normal_tex

# Line art for a world's tiles, 128 x 128, drawn once a session. R is a
# line's strength and G how far along its line a pixel lies (0 to 1), which
# lets a shader send light along it.
static func _detail(theme: int) -> ImageTexture:
	if _tile_detail.has(theme):
		return _tile_detail[theme]
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	img.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new()
	match theme:
		4:
			# Circuit: twelve traces, each with one bend and a pad at both ends
			rng.seed = 0xCAFE
			for n in 12:
				var cx := rng.randi_range(18, 109)
				var cy := rng.randi_range(18, 109)
				var horiz := rng.randf() < 0.5
				var d1 := -1 if rng.randf() < 0.5 else 1
				var d2 := -1 if rng.randf() < 0.5 else 1
				var len1 := rng.randi_range(16, 38)
				var len2 := rng.randi_range(12, 30)
				var total := float(len1 + len2)
				_stamp(img, cx, cy, 2, 1.0, 0.0)
				for k in len1 + len2:
					if (k < len1) == horiz:
						cx = clampi(cx + (d1 if k < len1 else d2), 8, 119)
					else:
						cy = clampi(cy + (d1 if k < len1 else d2), 8, 119)
					_stamp(img, cx, cy, 0, 0.72, k / total)
					_stamp(img, cx + 1, cy + 1, 0, 0.72, k / total)
				_stamp(img, cx, cy, 2, 1.0, 1.0)
		5:
			# Plating: two seams across, one down each band, rivets, scratches.
			# Here G is the rivets' and scratches' strength.
			rng.seed = 0xDEAD5A17
			var downs := [80, 28, 100]
			for i in 128:
				for w in 2:
					_stamp(img, i, 42 + w, 0, 1.0, 0.0)
					_stamp(img, i, 85 + w, 0, 1.0, 0.0)
					_stamp(img, downs[mini(i / 43, 2)] + w, i, 0, 1.0, 0.0)
			for ry in [12, 36, 50, 78, 93, 116]:
				for rx in [12, 116, 68]:
					img.set_pixel(rx, ry, Color(0.0, 1.0, 0.0))
					img.set_pixel(rx + 1, ry, Color(0.0, 1.0, 0.0))
					img.set_pixel(rx + 1, ry + 1, Color(0.9, 0.0, 0.0))
					img.set_pixel(rx + 2, ry + 1, Color(0.9, 0.0, 0.0))
			for s in 9:
				var sx := rng.randi_range(10, 100)
				var sy := rng.randi_range(10, 100)
				var dy := -1 if rng.randf() < 0.5 else 1
				for k in rng.randi_range(12, 28):
					var px := sx + k
					var py := sy + k * dy / 2
					if px > 4 and px < 123 and py > 4 and py < 123:
						var c := img.get_pixel(px, py)
						img.set_pixel(px, py, Color(c.r, maxf(c.g, 0.45), 0.0))
		6:
			# Veins: nine, each wandering in from a border and fading
			rng.seed = 0xB100D
			for i in 9:
				var side := rng.randi_range(0, 3)
				var at := Vector2(rng.randf_range(8.0, 120.0), 2.0)
				var ang := PI * 0.5
				match side:
					1:
						at = Vector2(rng.randf_range(8.0, 120.0), 125.0)
						ang = -PI * 0.5
					2:
						at = Vector2(2.0, rng.randf_range(8.0, 120.0))
						ang = 0.0
					3:
						at = Vector2(125.0, rng.randf_range(8.0, 120.0))
						ang = PI
				var steps := rng.randi_range(30, 54)
				for k in steps:
					var fade := 1.0 - float(k) / steps
					_stamp(img, int(at.x), int(at.y), 1, 0.35 * fade, float(k) / steps)
					_stamp(img, int(at.x), int(at.y), 0, 0.95 * fade, float(k) / steps)
					_stamp(img, int(at.x) + 1, int(at.y), 0, 0.95 * fade, float(k) / steps)
					ang += rng.randf_range(-0.45, 0.45)
					at = (at + Vector2(cos(ang), sin(ang))).clamp(Vector2(2, 2), Vector2(125, 125))
	img.generate_mipmaps()
	_tile_detail[theme] = ImageTexture.create_from_image(img)
	return _tile_detail[theme]

# A square of side 2 r + 1 where the stronger value wins
static func _stamp(img: Image, x: int, y: int, r: int, strength: float, along: float):
	for py in range(maxi(y - r, 0), mini(y + r, 127) + 1):
		for px in range(maxi(x - r, 0), mini(x + r, 127) + 1):
			if img.get_pixel(px, py).r < strength:
				img.set_pixel(px, py, Color(strength, along, 0.0))

# ---------------- one level ----------------

func _init():
	# Effects animate in frame time, not on physics ticks
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fire_mesh = QuadMesh.new()
	_fire_mesh.size = Vector2.ONE
	for k in 2:
		_fire_mats.append(_material("fireball", {"noise_tex": noise(), "seed": 0.37 * k}))
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.07, 0.9)
	_spark_mesh.material = _material("spark")
	_spark_ramp = Gradient.new()
	_spark_ramp.set_color(0, Color(1.0, 0.95, 0.8, 1.0))
	_spark_ramp.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	_spark_ramp.add_point(0.4, Color(1.0, 0.6, 0.2, 1.0))
	_crash_ring_mesh = PlaneMesh.new()
	_crash_ring_mesh.size = Vector2.ONE
	_crash_ring_mesh.material = _material("shock_ring", {"col": Color(1.0, 0.55, 0.25)})
	# In the tree from the start, switched off: a level with no other omni
	# light still gets its omni-lit shader programs warmed
	_crash_light = OmniLight3D.new()
	_crash_light.light_color = Color(1.0, 0.6, 0.3)
	_crash_light.omni_range = 16.0
	_crash_light.shadow_enabled = false
	_crash_light.visible = false
	add_child(_crash_light)

# [material, instanced, lit] entries of what this level first draws during
# play, for the shader warmup. All of it is drawn on the unlit layer.
func late_uses() -> Array:
	var uses: Array = [[_fire_mats[0], false, false], [_fire_mats[1], false, false], [_spark_mesh.material, true, false],
		[_crash_ring_mesh.material, false, false]]
	if _gate_ring_mesh:
		uses.append([_gate_ring_mesh.material, false, false])
	return uses

# Flash, fireball that turns to smoke, sparks, shock ring, a light flash and
# a camera shake. All of it is over before the ship resets 1.5 s after the
# crash; a reset that comes sooner ends it through end_crash.
func crash(at: Vector3):
	_shake_until_msec = Time.get_ticks_msec() + int(CRASH_SHAKE_SEC * 1000.0)
	for k in 2:
		var fire := MeshInstance3D.new()
		fire.mesh = _fire_mesh
		var mat := _fire_mats[k]
		mat.set_shader_parameter("age", 0.0)
		fire.material_override = mat
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.position = at + Vector3(0.3 * k - 0.15, 0.5 + 0.3 * k, -0.4 * k)
		fire.scale = Vector3.ONE * (1.4 - 0.4 * k)
		_add_crash_node(fire)
		var tw := fire.create_tween().set_parallel(true)
		tw.tween_property(fire, "scale", Vector3.ONE * (6.0 - 1.8 * k), 1.0 + 0.2 * k).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(fire, "position:y", fire.position.y + 1.6, 1.3)
		tw.tween_method(func(a: float): mat.set_shader_parameter("age", a), 0.0, 1.0, 1.25 + 0.15 * k)
		tw.chain().tween_callback(fire.queue_free)

	var sparks := CPUParticles3D.new()
	sparks.mesh = _spark_mesh
	sparks.amount = 56
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.lifetime = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 100.0
	sparks.initial_velocity_min = 6.0
	sparks.initial_velocity_max = 17.0
	sparks.gravity = Vector3(0, -16, 0)
	sparks.particle_flag_align_y = true
	sparks.color_ramp = _spark_ramp
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.position = at + Vector3(0, 0.3, 0)
	_add_crash_node(sparks)
	sparks.emitting = true
	sparks.create_tween().tween_callback(sparks.queue_free).set_delay(1.4)

	var ring := MeshInstance3D.new()
	ring.mesh = _crash_ring_mesh
	var ring_mat: ShaderMaterial = _crash_ring_mesh.material
	ring_mat.set_shader_parameter("age", 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = at + Vector3(0, -0.2, 0)
	ring.scale = Vector3.ONE * 0.5
	_add_crash_node(ring)
	var rt := ring.create_tween().set_parallel(true)
	rt.tween_property(ring, "scale", Vector3(14, 1, 14), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rt.tween_method(func(a: float): ring_mat.set_shader_parameter("age", a), 0.0, 1.0, 0.5)
	rt.chain().tween_callback(ring.queue_free)

	_crash_light.position = at + Vector3(0, 1.0, 0)
	_crash_light.light_energy = 6.0
	_crash_light.visible = true
	_crash_light_tween = _crash_light.create_tween()
	_crash_light_tween.tween_property(_crash_light, "light_energy", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_crash_light_tween.tween_callback(_crash_light.hide)

# The ship resets: whatever is left of the crash goes with it, as the hull's
# debris does. The light's tween is killed so it cannot hide the next crash's.
func end_crash():
	for node in _crash_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_crash_nodes.clear()
	if _crash_light_tween and _crash_light_tween.is_valid():
		_crash_light_tween.kill()
	_crash_light_tween = null
	_crash_light.visible = false
	_shake_until_msec = 0

func _add_crash_node(node: GeometryInstance3D):
	add_child(unlit(node))
	_crash_nodes.append(node)

# How many of the last crash's effects are still in the level
func crash_effects_left() -> int:
	_crash_nodes = _crash_nodes.filter(func(n) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	return _crash_nodes.size() + (1 if _crash_light.visible else 0)

# Camera offset of the crash shake at this moment: at most CRASH_SHAKE_M,
# falling to nothing over CRASH_SHAKE_SEC
func shake_offset() -> Vector3:
	var left := _shake_until_msec - Time.get_ticks_msec()
	if left <= 0:
		return Vector3.ZERO
	var k := float(left) / (CRASH_SHAKE_SEC * 1000.0)
	# Its own generator: the hull pieces draw their paths from the global one
	return Vector3(_shake_rng.randf_range(-1.0, 1.0), _shake_rng.randf_range(-1.0, 1.0), 0.0).limit_length(1.0) * CRASH_SHAKE_M * k

# Stands the finish gate at base: a gold ring around a spinning vortex, the
# same in every world. It has no collision body. flash_layer is the canvas
# the screen flash is drawn on, behind everything already on it.
func build_gate(base: Vector3, flash_layer: CanvasLayer):
	_gate = Node3D.new()
	_gate.position = base
	add_child(_gate)
	var centre := Vector3(0, GATE_CENTRE_HEIGHT, 0)

	# A dark disc and rim behind the gate, so its whole outline also reads
	# where it stands in front of Solar Burn's sun
	var backing_quad := QuadMesh.new()
	var backing_radius := GATE_RING_RADIUS + 1.0
	backing_quad.size = Vector2.ONE * backing_radius * 2.0
	_gate_backing = _material("gate_backing", {"ring_r": GATE_RING_RADIUS / backing_radius})
	_gate_backing.render_priority = -1
	backing_quad.material = _gate_backing
	var backing := MeshInstance3D.new()
	backing.mesh = backing_quad
	backing.position = centre + Vector3(0, 0, -0.3)
	backing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gate.add_child(unlit(backing))

	_gate_frame = StandardMaterial3D.new()
	_gate_frame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gate_frame.albedo_color = Color(1.0, 0.85, 0.5) * 1.6
	_gate_frame.disable_fog = true
	var torus := TorusMesh.new()
	torus.inner_radius = GATE_RING_RADIUS - 0.9
	torus.outer_radius = GATE_RING_RADIUS
	torus.rings = 64
	torus.ring_segments = 10
	torus.material = _gate_frame
	var frame := MeshInstance3D.new()
	frame.mesh = torus
	frame.rotation_degrees = Vector3(90, 0, 0)
	frame.position = centre
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gate.add_child(unlit(frame))

	var vortex_quad := QuadMesh.new()
	vortex_quad.size = Vector2(22.0, 22.0)
	_gate_vortex = _material("portal_gate", {"noise_tex": noise()})
	vortex_quad.material = _gate_vortex
	var vortex := MeshInstance3D.new()
	vortex.mesh = vortex_quad
	vortex.position = centre
	vortex.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gate.add_child(unlit(vortex))

	_gate_light = OmniLight3D.new()
	_gate_light.shadow_enabled = false
	_gate_light.omni_range = 40.0
	_gate_light.light_energy = 2.0
	_gate_light.light_color = Color(1.0, 0.8, 0.5)
	_gate_light.position = Vector3(0, 3.0, 2.0)
	_gate.add_child(_gate_light)

	_gate_ring_mesh = QuadMesh.new()
	_gate_ring_mesh.size = Vector2.ONE
	_gate_ring_mesh.material = _material("shock_ring", {"col": Color(1.0, 0.85, 0.6), "energy": 2.5})

	_flash = ColorRect.new()
	_flash.anchor_right = 1
	_flash.anchor_bottom = 1
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_layer.add_child(_flash)
	flash_layer.move_child(_flash, 0)

func gate_node() -> Node3D:
	return _gate

# The ship went through: the gate flashes and dissolves, a shock ring grows
# from it and the screen flashes white.
func gate_hit():
	if _gate == null:
		return
	var tw := _gate.create_tween().set_parallel(true)
	tw.tween_method(func(a: float): _gate_vortex.set_shader_parameter("flash", a), 1.0, 0.0, 0.3)
	tw.tween_method(_set_gate_fade, 1.0, 0.0, 0.55).set_delay(0.12)
	var ring := MeshInstance3D.new()
	ring.mesh = _gate_ring_mesh
	var ring_mat: ShaderMaterial = _gate_ring_mesh.material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0, 3.0, 0.2)
	ring.scale = Vector3.ONE * 2.0
	_gate.add_child(unlit(ring))
	tw.tween_property(ring, "scale", Vector3.ONE * 40.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float): ring_mat.set_shader_parameter("age", a), 0.0, 1.0, 0.6)
	_flash.color.a = 0.38
	tw.tween_property(_flash, "color:a", 0.0, 0.3)
	tw.chain().tween_callback(_gate.hide)

func _set_gate_fade(a: float):
	_gate_vortex.set_shader_parameter("fade", a)
	_gate_backing.set_shader_parameter("fade", a)
	_gate_frame.albedo_color = Color(1.0, 0.85, 0.5) * 1.6 * a
	_gate_light.light_energy = 2.0 * a
