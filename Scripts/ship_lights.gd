class_name ShipLights
extends Node3D

# A hull's light effects: one additive glow billboard per engine nozzle, and
# light ribbons drawn from the wingtips. The billboards stand in for bloom -
# a full-screen glow pass costs fill rate the web build cannot spare. The
# ribbons hang in the air where the tips were, so steering bends them and a
# jump draws its arc.
#
# Lives under the ship's visual pivot, so glows and ribbon roots follow the
# banking hull.

const RIBBON_LIFE := 0.11     # seconds a ribbon point stays lit
const RIBBON_HALF_WIDTH := 0.024
const HALO_SIZE := 0.62
const HALO_IDLE := 0.45       # share of full size at zero throttle

static var _halo_texture: GradientTexture2D

var _halos: Array[MeshInstance3D] = []
var _halo_mat := halo_material()
var _tips: Array = []
var _ribbon_color: Color
var _ribbon_strength := 0.0
var _ribbon := MeshInstance3D.new()
var _ribbon_mesh := ImmediateMesh.new()
var _ribbon_mat := ribbon_material()
# Per tip, newest last: where the tip was (world space) and how long ago
var _trail: Array[PackedVector3Array] = []
var _age: Array[PackedFloat32Array] = []
var _cut_frame := -1

static func halo_material() -> StandardMaterial3D:
	if _halo_texture == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		grad.add_point(0.25, Color(1, 1, 1, 0.45))
		grad.add_point(0.6, Color(1, 1, 1, 0.08))
		_halo_texture = GradientTexture2D.new()
		_halo_texture.gradient = grad
		_halo_texture.width = 64
		_halo_texture.height = 64
		_halo_texture.fill = GradientTexture2D.FILL_RADIAL
		_halo_texture.fill_from = Vector2(0.5, 0.5)
		_halo_texture.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _halo_texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# Billboarding drops the node's scale unless told to keep it, and the
	# glow's size is its throttle gauge
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = ShipExhaust.DRAW_PRIORITY
	return mat

static func ribbon_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = ShipExhaust.DRAW_PRIORITY
	return mat

func ribbon_material_in_use() -> StandardMaterial3D:
	return _ribbon_mat

# nozzles and tips are positions in the hull's space
func _init(nozzles: Array, tips: Array, ribbon_color: Color):
	_halo_mat.albedo_color = ShipExhaust.color_at(0.0, ShipExhaust.GLOW)
	var quad := QuadMesh.new()
	quad.size = Vector2(HALO_SIZE, HALO_SIZE)
	quad.material = _halo_mat
	for nozzle in nozzles:
		var halo := MeshInstance3D.new()
		halo.mesh = quad
		halo.position = nozzle + Vector3(0, 0.03, 0.04)
		halo.scale = Vector3.ONE * HALO_IDLE
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(halo)
		_halos.append(halo)

	_tips = tips
	_ribbon_color = ribbon_color
	for tip in tips:
		_trail.append(PackedVector3Array())
		_age.append(PackedFloat32Array())
	# Ribbon vertices are world positions: the mesh must not move, bank or
	# be interpolated with the ship
	_ribbon.top_level = true
	_ribbon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ribbon.mesh = _ribbon_mesh
	add_child(_ribbon)

# Called from ship._physics_process: throttle fraction 0..1, the speed in units
# per second and the exhaust's flicker for this tick, so the glow pulses and
# changes color with the plume
func update(speed_t: float, speed: float, flicker: float):
	_halo_mat.albedo_color = ShipExhaust.color_at(speed, ShipExhaust.GLOW)
	var size := lerpf(HALO_IDLE, 1.0, speed_t) * (1.0 + flicker * 0.85)
	for halo in _halos:
		halo.visible = speed_t > 0.03
		halo.scale = Vector3.ONE * size
	_ribbon_strength = smoothstep(0.45, 0.95, speed_t) * 0.75

# Explosion: kill all output immediately
func shut_down():
	for halo in _halos:
		halo.visible = false
	_ribbon_strength = 0.0
	cut_ribbons()

func cut_ribbons():
	for i in _trail.size():
		_trail[i].clear()
		_age[i].clear()
	_ribbon_mesh.clear_surfaces()
	# The engine refreshes interpolated transforms once per frame: until the
	# next frame, the one _process reads still says where the ship was
	_cut_frame = Engine.get_process_frames()

func _notification(what: int):
	# The game resets interpolation whenever it moves the ship in one step
	# (wormhole swap, restart); a ribbon must not streak across that jump.
	# A hull swapped in mid-flight has no interpolated transform yet either.
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION or what == NOTIFICATION_ENTER_TREE:
		cut_ribbons()

func _process(delta: float):
	if _ribbon_strength <= 0.01 or Engine.get_process_frames() == _cut_frame:
		cut_ribbons()
		return
	_ribbon_mesh.clear_surfaces()
	_ribbon.global_transform = Transform3D.IDENTITY
	var here := get_global_transform_interpolated()
	var drawable := false
	for i in _tips.size():
		var points := _trail[i]
		var ages := _age[i]
		for j in ages.size():
			ages[j] += delta
		while ages.size() > 1 and ages[0] > RIBBON_LIFE:
			ages.remove_at(0)
			points.remove_at(0)
		points.append(here * _tips[i])
		ages.append(0.0)
		_trail[i] = points
		_age[i] = ages
		if ages.size() >= 2:
			drawable = true
	if not drawable:
		return
	_ribbon_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ribbon_mat)
	for i in _tips.size():
		var points := _trail[i]
		for j in points.size() - 1:
			_ribbon_quad(points[j], points[j + 1], _age[i][j], _age[i][j + 1])
	_ribbon_mesh.surface_end()

# One ribbon segment lying flat, from the older point a to the newer b
func _ribbon_quad(a: Vector3, b: Vector3, age_a: float, age_b: float):
	var side := (b - a).cross(Vector3.UP)
	if side.length_squared() < 1e-8:
		side = Vector3.RIGHT
	side = side.normalized() * RIBBON_HALF_WIDTH
	var fa := clampf(age_a / RIBBON_LIFE, 0.0, 1.0)
	var fb := clampf(age_b / RIBBON_LIFE, 0.0, 1.0)
	var ca := Color(_ribbon_color, _ribbon_strength * pow(1.0 - fa, 1.6))
	var cb := Color(_ribbon_color, _ribbon_strength * pow(1.0 - fb, 1.6))
	var wa := side * (1.0 - fa * 0.7)
	var wb := side * (1.0 - fb * 0.7)
	for corner in [[a - wa, ca], [a + wa, ca], [b + wb, cb], [a - wa, ca], [b + wb, cb], [b - wb, cb]]:
		_ribbon_mesh.surface_set_color(corner[1])
		_ribbon_mesh.surface_add_vertex(corner[0])
