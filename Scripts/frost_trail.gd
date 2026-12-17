class_name FrostTrail
extends MeshInstance3D

# Two pale lines the ship leaves on the road while it slides. They lie where
# the ship has been and fade with the distance flown since.

const MIN_SLIP := 0.7       # m/s between steering and sideways speed that shows
const FULL_SLIP := 4.0      # m/s at which the lines are at their brightest
const LENGTH := 13.0        # m behind the ship where they are gone
const SIDE := 0.32          # m from the ship's middle to each line
const HALF_WIDTH := 0.04
const BACK := 0.7           # m behind the ship's middle where they begin
const DROP := 0.13          # below the ship's middle: just above the tile
const COLOR := Color(0.93, 0.96, 1.0, 0.85)
const MAX_POINTS := 400

var material := StandardMaterial3D.new()
var _mesh := ImmediateMesh.new()
var _points := PackedVector3Array()
var _strengths := PackedFloat32Array()  # 0 ends a stretch

func _init():
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	# Vertices are world positions: the mesh stays put while the ship moves
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _mesh

# Once a physics tick: where the ship is, and whether it slides there
func mark(ship_at: Vector3, sliding: bool, slip: float):
	if not sliding and (_strengths.is_empty() or _strengths[-1] == 0.0):
		return
	_points.append(ship_at + Vector3(0, -DROP, BACK))
	_strengths.append(clampf(slip / FULL_SLIP, 0.25, 1.0) if sliding else 0.0)
	if _points.size() > MAX_POINTS:
		_points = _points.slice(100)
		_strengths = _strengths.slice(100)

func clear():
	_points.clear()
	_strengths.clear()
	_mesh.clear_surfaces()

func _process(_delta):
	_mesh.clear_surfaces()
	if _points.size() < 2:
		return
	global_transform = Transform3D.IDENTITY
	var ship_z: float = get_parent().get_global_transform_interpolated().origin.z
	var corners: Array = []
	for i in _points.size() - 1:
		if _strengths[i] == 0.0 or _strengths[i + 1] == 0.0:
			continue
		var from := _color(i, ship_z)
		var to := _color(i + 1, ship_z)
		if from.a <= 0.0 and to.a <= 0.0:
			continue
		for side: float in [-SIDE, SIDE]:
			var a := _points[i] + Vector3(side, 0, 0)
			var b := _points[i + 1] + Vector3(side, 0, 0)
			var w := Vector3(HALF_WIDTH, 0, 0)
			corners.append_array([[a - w, from], [a + w, from], [b + w, to], [a - w, from], [b + w, to], [b - w, to]])
	if corners.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for corner in corners:
		_mesh.surface_set_color(corner[1])
		_mesh.surface_add_vertex(corner[0])
	_mesh.surface_end()

func _color(i: int, ship_z: float) -> Color:
	var behind := _points[i].z - ship_z
	return Color(COLOR, COLOR.a * _strengths[i] * clampf(1.0 - behind / LENGTH, 0.0, 1.0))
