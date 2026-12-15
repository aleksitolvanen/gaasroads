# Track tile materials. Source: the owner's ask for livelier, more organic
# tiles in every world, and the plan accepted for it.
#
# - Each of the six worlds draws its track blocks with its own tile shader.
# - A block's material carries that block's height: the shader draws the line
#   under a side's top edge from it, so a wrong height puts the line in the
#   wrong place on every wall.
# - A tunnel's arch keeps its plain wall material.
# - Wormhole tracks keep the plain tiles they had (the owner's answer to the
#   plan's one question).
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_tile_materials.gd
# Pass: "TILE MATERIALS OK", exit code 0.
extends SceneTree

# world number, its short level, the shader file that draws its tiles
const WORLDS := [
	[1, "nebula_prelude", "tile_nebula"],
	[2, "solar_aphelion", "tile_solar"],
	[3, "dark_accretion", "tile_dark"],
	[4, "grid_bootstrap", "tile_grid"],
	[5, "wreck_flotsam", "tile_wreck"],
	[6, "bloom_bud", "tile_bloom"],
]
# One tile of height is half a metre
const TILE_HEIGHT_M := 0.5
const WORM_PARAMS := {"length": 60, "min_height": 1, "max_height": 4, "tunnel_weight": 25, "narrow_weight": 10,
	"gap_weight": 5, "tunnel_lane_weight": 20, "sharpness": 0.10, "theme": 7, "seed": 4321}

var _failed := false
var _deadline := 0

func _initialize():
	_run()

func _process(_delta) -> bool:
	if _deadline > 0 and Time.get_ticks_msec() > _deadline:
		printerr("FAIL: timeout")
		quit(1)
		return true
	return false

func _check(ok: bool, what: String):
	if not ok:
		_failed = true
		printerr("FAIL: " + what)

func _load(group: int, level: String, content := "") -> Node:
	var gs = root.get_node("GameState")
	gs.autopilot = false
	gs.record_key = ""
	gs.is_endless = false
	gs.selected_group = group
	gs.selected_level = "res://Levels/%s.txt" % level
	gs.generated_content = content
	_deadline = Time.get_ticks_msec() + 30000
	change_scene_to_file("res://Scenes/Game.tscn")
	await process_frame
	while current_scene == null or current_scene.name != "Game":
		await process_frame
	# The track is built over several frames behind GET READY
	while not current_scene._level_ready:
		await process_frame
	return current_scene

func _shader_name(mat: Material) -> String:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.resource_path.get_file().get_basename()
	return mat.get_class() if mat else "no material"

func _run():
	for world in WORLDS:
		var group: int = world[0]
		var level: String = world[1]
		var shader: String = world[2]
		var game: Node = await _load(group, level)

		# Heights 1 to 9: an endless run can bring one this level lacks
		for h in range(1, 10):
			var mat: Material = game._height_materials[h]
			_check(_shader_name(mat) == shader, "%s: height %d is drawn with %s, expected %s" % [level, h, _shader_name(mat), shader])
			if mat is ShaderMaterial:
				var top_y: float = mat.get_shader_parameter("top_y")
				_check(is_equal_approx(top_y, h * TILE_HEIGHT_M), "%s: the material of height %d says its top is at %.2f m, expected %.2f m" % [level, h, top_y, h * TILE_HEIGHT_M])

		# The blocks the level built: each stands on y = 0, so its box is as
		# tall as its top is high
		var blocks := 0
		var heights := {}
		var arches := 0
		for body in game.get_node("Level").get_children():
			var mesh_node := body.get_child(0) as MeshInstance3D if body.get_child_count() > 0 else null
			if mesh_node == null:
				continue
			if body.has_meta("tunnel_wall"):
				arches += 1
				var wall: Material = mesh_node.get_active_material(0)
				_check(wall is StandardMaterial3D, "%s: a tunnel arch is drawn with %s, expected its plain wall material" % [level, _shader_name(wall)])
				continue
			var box := mesh_node.mesh as BoxMesh
			if box == null:
				continue
			blocks += 1
			heights[box.size.y] = true
			var mat: Material = mesh_node.get_active_material(0)
			_check(_shader_name(mat) == shader, "%s: a block %.1f m tall is drawn with %s, expected %s" % [level, box.size.y, _shader_name(mat), shader])
			if mat is ShaderMaterial:
				var top_y: float = mat.get_shader_parameter("top_y")
				_check(is_equal_approx(top_y, box.size.y), "%s: a block %.1f m tall has a material whose top is at %.2f m" % [level, box.size.y, top_y])
		_check(blocks > 0 and heights.size() >= 3, "%s: expected blocks of three or more heights, found %d blocks of %d heights" % [level, blocks, heights.size()])
		if level == "dark_accretion":
			_check(arches > 0, "dark_accretion: expected tunnel arches, found none")
		print("%s: %d blocks of %d heights drawn with %s, %d tunnel arches" % [level, blocks, heights.size(), shader, arches])

	var game: Node = await _load(7, "nebula_prelude", load("res://Scripts/level_generator.gd").generate(WORM_PARAMS))
	var worm_blocks := 0
	for body in game.get_node("Level").get_children():
		var mesh_node := body.get_child(0) as MeshInstance3D if body.get_child_count() > 0 else null
		if mesh_node == null or not mesh_node.mesh is BoxMesh:
			continue
		worm_blocks += 1
		var mat: Material = mesh_node.get_active_material(0)
		_check(mat is StandardMaterial3D, "Wormhole: a block is drawn with %s, expected its plain material" % _shader_name(mat))
	_check(worm_blocks > 0, "Wormhole: expected blocks, found none")
	print("wormhole: %d blocks drawn with a plain material" % worm_blocks)

	root.get_node("GameState").generated_content = ""
	unload_current_scene()
	if _failed:
		quit(1)
	else:
		print("TILE MATERIALS OK")
		quit(0)
