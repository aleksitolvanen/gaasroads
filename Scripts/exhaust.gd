class_name ShipExhaust
extends Node3D

# Engine exhaust: nested translucent flame cones per nozzle whose length
# tracks throttle and whose color tracks speed - the plume doubles as a speed
# gauge.

const NOZZLES := [Vector3(-0.24, -0.02, 0.6), Vector3(0.24, -0.02, 0.6)]

# Columns of HEAT
enum { CORE = 1, MIDDLE, OUTER, GLOW }
# The flame's colors by speed in units per second, a straight mix between rows:
# blue up to 12, where every run starts and the growing flame's tip reaches the
# dashboard, then white, yellow, orange and red at full speed. The rows are
# spaced so that equal steps of speed look about equally large. The outer cone
# turns red before the core, which keeps an edge on Solar Burn's orange road.
const HEAT := [
	[12.0, Color(1.0, 1.0, 1.0), Color(0.4, 0.75, 1.0), Color(0.15, 0.35, 0.95), Color(0.35, 0.7, 1.0)],
	[15.0, Color(1.0, 1.0, 1.0), Color(0.65, 0.85, 1.0), Color(0.5, 0.58, 0.85), Color(0.65, 0.8, 0.95)],
	[17.5, Color(1.0, 1.0, 0.92), Color(1.0, 0.95, 0.8), Color(0.95, 0.8, 0.6), Color(1.0, 0.9, 0.7)],
	[21.0, Color(1.0, 1.0, 0.72), Color(1.0, 0.95, 0.15), Color(1.0, 0.8, 0.0), Color(1.0, 0.85, 0.12)],
	[26.0, Color(1.0, 0.95, 0.66), Color(1.0, 0.5, 0.05), Color(0.85, 0.08, 0.0), Color(1.0, 0.35, 0.06)],
	[28.0, Color(1.0, 0.82, 0.6), Color(1.0, 0.26, 0.05), Color(0.85, 0.02, 0.01), Color(1.0, 0.2, 0.05)],
	[30.0, Color(1.0, 0.68, 0.56), Color(1.0, 0.1, 0.05), Color(0.85, 0.0, 0.03), Color(1.0, 0.08, 0.04)],
]
# Nebula Run's road is see-through, and see-through surfaces are sorted by
# their centers: without a priority above the road's 0, a piece of road is
# sometimes drawn over the flame that flies above it
const DRAW_PRIORITY := 1

var _cone_holders: Array[Node3D] = []
var _cone_mats: Array[StandardMaterial3D] = []
var _cone_base_alphas: Array[float] = []
var _cone_parts: Array[int] = []      # CORE, MIDDLE or OUTER
var _cone_shows_speed: Array[bool] = []
# This tick's random plume wobble, for effects that pulse with the plume
var flicker := 0.0

func _init(nozzles: Array = NOZZLES):
	# A hull with an engine on its center line shows the speed there, between
	# side flames that stay blue; any other hull shows it in all its flames
	var has_middle := nozzles.any(_on_center_line)
	for nozzle in nozzles:
		var shows_speed := not has_middle or _on_center_line(nozzle)
		var holder := Node3D.new()
		holder.position = nozzle
		add_child(holder)
		_cone_holders.append(holder)
		_add_cone(holder, CORE, shows_speed, 0.055, 0.55, Color(0.7, 0.9, 1.0), 4.0, 0.85)
		_add_cone(holder, MIDDLE, shows_speed, 0.09, 0.75, Color(0.25, 0.6, 1.0), 2.5, 0.4)
		_add_cone(holder, OUTER, shows_speed, 0.13, 1.0, Color(0.1, 0.25, 0.85), 1.5, 0.18)

static func _on_center_line(nozzle: Vector3) -> bool:
	return is_zero_approx(nozzle.x)

# part is a column of HEAT
static func color_at(speed: float, part: int) -> Color:
	if speed <= HEAT[0][0]:
		return HEAT[0][part]
	for i in range(1, HEAT.size()):
		if speed <= HEAT[i][0]:
			var t := inverse_lerp(HEAT[i - 1][0], HEAT[i][0], speed)
			return HEAT[i - 1][part].lerp(HEAT[i][part], t)
	return HEAT[-1][part]

# Called from ship._physics_process with throttle fraction 0..1 and the speed
# in units per second
func update(speed_t: float, speed: float):
	flicker = randf_range(-0.07, 0.07)
	var length := lerpf(0.45, 2.6, speed_t) * (1.0 + flicker)
	var vis := speed_t > 0.03
	for h in _cone_holders:
		h.visible = vis
		h.scale = Vector3(1.0 + flicker * 0.3, 1.0 + flicker * 0.3, length)
	for i in _cone_mats.size():
		var a: float = _cone_base_alphas[i] * lerpf(0.55, 1.0, speed_t) * (1.0 + flicker * 2.0)
		var color := color_at(speed if _cone_shows_speed[i] else 0.0, _cone_parts[i])
		_cone_mats[i].albedo_color = Color(color, clampf(a, 0.0, 1.0))

# Explosion: kill all output immediately
func shut_down():
	for h in _cone_holders:
		h.visible = false

func _add_cone(holder: Node3D, part: int, shows_speed: bool, radius: float, length: float, emission: Color, energy: float, alpha: float):
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color_at(0.0, part), alpha)
	# An unshaded material never shows its emission, so this blue tints no flame
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = DRAW_PRIORITY
	mesh.material = mat
	var cone := MeshInstance3D.new()
	cone.mesh = mesh
	# +90deg about X maps the cone's +Y apex to +Z: base at the nozzle,
	# tip trailing behind the ship
	cone.rotation_degrees = Vector3(90, 0, 0)
	cone.position = Vector3(0, 0, length / 2.0)
	holder.add_child(cone)
	_cone_mats.append(mat)
	_cone_base_alphas.append(alpha)
	_cone_parts.append(part)
	_cone_shows_speed.append(shows_speed)
