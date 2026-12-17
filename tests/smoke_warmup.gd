# Shader warmup smoke test. The browser build compiles a shader at its first
# draw, so anything a level shows that GET READY did not draw freezes the game
# mid-round. For every theme and for endless: loads a level (the Worm theme
# comes as a generated track, as the custom settings build it), lets it play, sets
# off the late effects (lasers, portal flash, the finish with its gate hit and
# warp, then the crash effects) and checks that each material on screen was
# warmed, for instanced drawing where it is instanced and for an omni light's
# reach where one of the level's omni lights can reach its node.
#
# The scenery of Dark Matter and The Bloom is drawn with four shaders of its
# own (the plan accepted for the owner's ask for nicer ships and a colourful
# garden): the warmup of each of the two worlds must have drawn its two. Solar
# Burn's must have drawn the one of the sun's arches (the owner's ask for solar
# flares), and The Grid's the ten of its city and eye (the plans accepted for
# the owner's asks for a more interesting background there and for graffiti).
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/smoke_warmup.gd
# Pass: "WARMUP SMOKE OK".
extends SceneTree

# Photon Ring for Dark Matter: the medium level, with a fleet on each side of
# the road
const LEVELS := ["nebula_prelude", "solar_aphelion", "dark_photon_ring", "grid_bootstrap", "wreck_flotsam", "bloom_bud"]
# Generated Worm-theme track (twin bores), then one endless run
const WORM_PARAMS := {"length": 200, "min_height": 1, "max_height": 4, "tunnel_weight": 25, "narrow_weight": 10,
	"gap_weight": 5, "tunnel_lane_weight": 20, "sharpness": 0.10, "theme": 7, "seed": 4321}
const PLAY_MSEC := 2500
# level -> the shaders its scenery is drawn with: the sun's arches, ships and
# black hole, the city and its eye, plants and butterflies
const SCENERY_SHADERS := {"solar_aphelion": ["sun_flares"], "dark_photon_ring": ["hull", "black_hole"], "bloom_bud": ["flora", "flutter"],
	"grid_bootstrap": ["grid_floor", "grid_tower", "grid_roof", "grid_pyramid", "grid_sign", "grid_graffiti", "grid_cable", "grid_traffic", "grid_robot", "grid_eye"]}

var _case := 0  # LEVELS, then the Worm track, then one endless run
var _loading := false
var _warmed := {}
var _deadline := 0
var _t_ready := 0

func _process(_delta) -> bool:
	if not _loading:
		_start()
		return false
	if Time.get_ticks_msec() > _deadline:
		printerr("FAIL: timeout in %s" % _name())
		quit(1)
		return true
	var game = current_scene
	if game == null or game.name != "Game":
		return false
	if _warmed.is_empty() and game._warmup:
		for entry in game._warmup.queue:
			_warmed[entry] = true
	if not game._level_ready:
		return false
	if _t_ready == 0:
		_t_ready = Time.get_ticks_msec()
	if Time.get_ticks_msec() < _t_ready + PLAY_MSEC:
		return false

	game._start_finish()
	if _fail_unwarmed(game, "finish"):
		return true
	# The ship's own signal, not start_explosion(): a ship that is warping
	# out refuses to crash, and a crashed one rebuilds its hull with new
	# material objects
	game._ship.crashed.emit()
	if game._fx.crash_effects_left() == 0:
		printerr("FAIL: %s showed no crash effects" % _name())
		quit(1)
		return true
	if _fail_unwarmed(game, "crash"):
		return true
	for shader: String in SCENERY_SHADERS.get(_name(), []):
		if not _warmed_shader(shader):
			printerr("FAIL: the warmup of %s did not draw the %s shader" % [_name(), shader])
			quit(1)
			return true
	print("%s: %d warmed uses cover the level" % [_name(), _warmed.size()])
	_case += 1
	_loading = false
	unload_current_scene()
	if _case > LEVELS.size() + 1:
		print("WARMUP SMOKE OK")
		return true
	return false

func _fail_unwarmed(game: Node, moment: String) -> bool:
	var missed := _unwarmed(game)
	if _warmed.is_empty() or not missed.is_empty():
		printerr("FAIL: %s draws materials at its %s the warmup did not: %s" % [_name(), moment, ", ".join(missed)])
		quit(1)
		return true
	return false

func _warmed_shader(shader: String) -> bool:
	for entry: Array in _warmed:
		var mat: Material = entry[0]
		if mat is ShaderMaterial and mat.shader.resource_path.get_file() == shader + ".gdshader":
			return true
	return false

func _name() -> String:
	if _case < LEVELS.size():
		return LEVELS[_case]
	return "worm" if _case == LEVELS.size() else "endless"

func _start():
	_loading = true
	_warmed = {}
	_t_ready = 0
	_deadline = Time.get_ticks_msec() + 30000
	var gs = root.get_node("GameState")
	gs.autopilot = true
	gs.record_key = ""
	if _case < LEVELS.size():
		gs.selected_group = _case + 1
		gs.selected_level = "res://Levels/%s.txt" % LEVELS[_case]
	elif _case == LEVELS.size():
		gs.selected_group = 7
		gs.generated_content = load("res://Scripts/level_generator.gd").generate(WORM_PARAMS)
	else:
		var params := {"length": 300, "min_height": 1, "max_height": 5, "tunnel_weight": 15, "narrow_weight": 20,
			"gap_weight": 12, "tunnel_lane_weight": 10, "sharpness": 0.10, "theme": 3, "seed": 1234}
		gs.is_endless = true
		gs.endless_params = params.duplicate()
		gs.selected_group = 3
		gs.generated_content = load("res://Scripts/level_generator.gd").generate(params)
	change_scene_to_file("res://Scenes/Game.tscn")

func _unwarmed(game: Node) -> Array:
	var warmup: Node = root.get_node("ShaderWarmup")
	var omni_reach := 0
	for omni: OmniLight3D in game.find_children("*", "OmniLight3D", true, false):
		if not _in_rig(omni):
			omni_reach |= omni.light_cull_mask
	var missed := {}
	for node in game.find_children("*", "GeometryInstance3D", true, false):
		if _in_rig(node):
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
			if mat == null:
				continue
			var warmed := _warmed.has([mat, instanced, warmup.LAYER_PLAIN])
			if warmed and node.layers & omni_reach != 0:
				warmed = _warmed.has([mat, instanced, warmup.LAYER_OMNI])
			if not warmed:
				missed["%s (%s)" % [node.get_class(), node.get_parent().name]] = true
	return missed.keys()

# The rig's own quads and light
func _in_rig(node: Node) -> bool:
	var parent := node.get_parent()
	return parent.get_script() != null and parent.get("queue") != null
