extends Node

# Draws everything a level can show while GET READY is up. The GL Compatibility
# renderer cannot precompile shaders: it builds each program at its first draw,
# which freezes a browser for a tenth of a second or more.
#
# One material can need several programs. Instanced drawing (MultiMesh,
# particles) takes a different one from a plain mesh, and so does being within
# reach of an OmniLight3D, which scenery and the ship only meet part way down a
# track. Shadow and additive light passes follow from the level's own lights,
# so the rig draws inside the level rather than in a viewport of its own.

# Render layers only the rig uses. The level's omni lights are kept off both,
# so the rig alone decides which of its copies an omni light reaches.
const LAYER_PLAIN := 1 << 18
const LAYER_OMNI := 1 << 19
# Render layer for nodes that draw only materials which ignore lights (see
# LevelFx.unlit). The level's omni lights are kept off it too, so such a
# material never comes within an omni light's reach and needs one program,
# not two.
const LAYER_UNLIT := 1 << 17

# [theme, glow] -> materials. BaseMaterial3D frees a shader with the last
# material that uses it, so holding one set per theme keeps its programs across
# scene changes. Full-screen glow moves tonemapping out of every scene shader,
# which makes glow on and glow off two sets of programs to warm.
var _kept := {}

# extra: [material, instanced] pairs for what the level draws later and is not
# in the tree yet; a third element false marks a use drawn on LAYER_UNLIT.
# skip: a subtree whose materials are all listed in extra.
# glow: whether the level's environment has glow on while the rig draws.
func create_rig(theme: int, level: Node3D, skip: Node, extra: Array, glow := false) -> Rig:
	var rig := Rig.new()
	rig.theme = theme
	rig.glow = glow
	rig.first_visit = not is_warm(theme, glow)
	rig.paced = rig.first_visit

	# [material id, instanced] -> [material, instanced, lit]
	var uses := {}
	for use in extra + _drawn_materials(level, skip):
		var key := [use[0].get_instance_id(), use[1]]
		var lit: bool = use.size() < 3 or use[2]
		if uses.has(key):
			uses[key][2] = uses[key][2] or lit
		else:
			uses[key] = [use[0], use[1], lit]

	var omnis := level.find_children("*", "OmniLight3D", true, false)
	for omni: OmniLight3D in omnis:
		omni.light_cull_mask &= ~(LAYER_PLAIN | LAYER_OMNI | LAYER_UNLIT)
	# A camera that sees only the rig's layers drops lights on other layers too
	for light: Light3D in level.find_children("*", "Light3D", true, false):
		light.layers |= LAYER_PLAIN | LAYER_OMNI
	for use: Array in uses.values():
		rig.queue.append([use[0], use[1], LAYER_PLAIN])
		if use[2] and not omnis.is_empty():
			rig.queue.append([use[0], use[1], LAYER_OMNI])
	return rig

func is_warm(theme: int, glow: bool) -> bool:
	return _kept.has([theme, glow])

func keep(theme: int, glow: bool, materials: Array):
	_kept[[theme, glow]] = materials

func _drawn_materials(level: Node3D, skip: Node) -> Array:
	var found: Array = []
	for node in level.find_children("*", "GeometryInstance3D", true, false):
		if skip.is_ancestor_of(node):
			continue
		var mesh: Mesh = null
		var instanced := false
		if node is MeshInstance3D:
			mesh = node.mesh
		elif node is MultiMeshInstance3D:
			mesh = node.multimesh.mesh
			instanced = true
		elif node is CPUParticles3D:
			mesh = node.mesh
			instanced = true
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var mat: Material = node.material_override
			if mat == null and node is MeshInstance3D:
				mat = node.get_active_material(i)
			if mat == null:
				mat = mesh.surface_get_material(i)
			if mat != null:
				found.append([mat, instanced, node.layers != LAYER_UNLIT])
	return found

# Child of the camera. Each entry is one sub-pixel quad in front of it, drawn
# for one frame.
class Rig extends Node3D:
	var theme := 0
	var glow := false
	var first_visit := true
	# One entry a frame; otherwise every entry in the first frame
	var paced := true
	var queue: Array = []  # [material, instanced, render layer]
	var _next := 0
	var _shown: Array[Node] = []

	func _init():
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func _ready():
		var light := OmniLight3D.new()
		light.layers = LAYER_OMNI
		light.light_cull_mask = LAYER_OMNI
		light.light_energy = 0.001
		light.omni_range = 0.5
		light.position = Vector3(0, 0, -1.8)
		add_child(light)

	func progress() -> float:
		return float(_next) / maxi(1, queue.size())

	# Call once per frame. True once every entry has been on screen. A browser
	# runs a compile some frames after the draw that asks for it, so frame times
	# cannot pace this: a first visit gets one entry a frame, which keeps GET
	# READY moving. Later visits find their programs built and take one frame.
	# The level turns pacing off for a rig it starts during play.
	func step() -> bool:
		for node in _shown:
			node.queue_free()
		_shown.clear()
		if _next >= queue.size():
			return true
		for _i in (1 if paced else queue.size()):
			_show(queue[_next])
			_next += 1
		return false

	func materials() -> Array:
		return queue.map(func(entry): return entry[0])

	func _show(entry: Array):
		var quad := QuadMesh.new()
		quad.size = Vector2(0.001, 0.001)
		var node: GeometryInstance3D
		if entry[1]:
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = quad
			multi.instance_count = 1
			multi.set_instance_transform(0, Transform3D.IDENTITY)
			var instances := MultiMeshInstance3D.new()
			instances.multimesh = multi
			node = instances
		else:
			var single := MeshInstance3D.new()
			single.mesh = quad
			node = single
		node.material_override = entry[0]
		node.layers = entry[2]
		node.position = Vector3(0, 0, -2)
		add_child(node)
		_shown.append(node)
