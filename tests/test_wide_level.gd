# Wide level test: a level wider than ten columns. Source: the owner's ask for
# a level whose road forks in a Y, goes much wider to the left and right than
# the ten columns of the others and comes back to one road for the finish, and
# the plan accepted for it.
#
# - A wide level grows to both sides of the road every level starts on. A
#   ten-column level stands where it always has, its first column at x = 0.
# - What is drawn is what the ship can land on, tile for tile. A wide level's
#   road is drawn as a few large meshes, and only a mesh that matches the
#   blocks shows the player where the road is. A ten-column level keeps one
#   mesh for each block.
# - The finish gate stands on the road's last row.
# - Solar Burn's star stands 38 m further out over the forked level, so the
#   left way does not run into it. Its light stays with it.
# - Blank columns on both sides change nothing: the autopilot steers the same,
#   road and bores stand at the same place, and a Wormhole bore sends the ship
#   to its twin.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_wide_level.gd
# Pass: "WIDE LEVEL OK", exit code 0.
extends SceneTree

# Level, its columns left of the ten every level has, the star's place, and
# the most meshes its road may take to draw (0: one for each block)
const LEVELS := [
	["solar_parallax", 19, Vector3(-158.0, 80.0, -600.0), 40],
	["solar_transit", 0, Vector3(-120.0, 80.0, -600.0), 0],
]
const RUNWAY_ROWS := 24
const TILE_M := 2.0
const STEP_M := 0.5
const SOLAR := 2
const WORMHOLE := 7
# Both levels end on columns 2 to 7, one step high
const GATE_X := 9.0
const GATE_Y := 0.5

# Pasted tracks of ten columns. A road that steps aside to the right:
const STEP_TRACK := "....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n............1.1.1.1.\n............1.1.1.1.\n............1.1.1.1.\n............1.1.1.1.\n............1.1.1.1."
# Twin bores in columns 2 and 7, from the third row on
const TWIN_TRACK := "....1.1.1.1.1.1.....\n....1.1.1.1.1.1.....\n....1T........1T....\n....1T........1T....\n....1T........1T....\n....1T........1T....\n....1.1.1.1.1.1....."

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
	while not current_scene._level_ready:
		await process_frame
	return current_scene

# Heights in steps by tile, (column, row) counted from the first of today's ten
# columns and the first row of the file
func _tiles_in_file(level: String, left: int) -> Dictionary:
	var tiles := {}
	var lines := FileAccess.get_file_as_string("res://Levels/%s.txt" % level).split("\n", false)
	for row in lines.size():
		for c in lines[row].length() / 2:
			if lines[row][c * 2] != ".":
				tiles[Vector2i(c - left, row)] = lines[row][c * 2].to_int()
	for row in range(-RUNWAY_ROWS, 0):
		for c in range(2, 8):
			tiles[Vector2i(c, row)] = 1
	return tiles

# Adds the tiles under a flat rectangle of road, from its corners in the world
func _add_top(tiles: Dictionary, lo: Vector3, hi: Vector3):
	var first := Vector2i(roundi((lo.x + 1.0) / TILE_M), roundi((-hi.z + 1.0) / TILE_M) - RUNWAY_ROWS)
	var last := Vector2i(roundi((hi.x - 1.0) / TILE_M), roundi((-lo.z - 1.0) / TILE_M) - RUNWAY_ROWS)
	for c in range(first.x, last.x + 1):
		for row in range(first.y, last.y + 1):
			tiles[Vector2i(c, row)] = roundi(hi.y / STEP_M)

func _run():
	for entry in LEVELS:
		await _check_level(entry[0], entry[1], entry[2], entry[3])
	await _check_padded_tracks()
	root.get_node("GameState").generated_content = ""
	unload_current_scene()
	if _failed:
		quit(1)
	else:
		print("WIDE LEVEL OK")
		quit(0)

func _check_level(level: String, left: int, star_at: Vector3, most_meshes: int):
	var game: Node = await _load(SOLAR, level)
	var solid := {}
	var drawn := {}
	var blocks := 0
	var meshes := 0
	for shape in game.get_node("Level").find_children("*", "CollisionShape3D", true, false):
		var half: Vector3 = shape.shape.size * 0.5
		_add_top(solid, shape.global_position - half, shape.global_position + half)
		blocks += 1
	for part in game.get_node("Level").find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		var faces: PackedVector3Array = part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a: Vector3 = part.global_transform * faces[i]
			var b: Vector3 = part.global_transform * faces[i + 1]
			var c: Vector3 = part.global_transform * faces[i + 2]
			# A top is two triangles, each with the whole top's extent
			if is_equal_approx(a.y, b.y) and is_equal_approx(a.y, c.y) and a.y > 0.0:
				_add_top(drawn, a.min(b).min(c), a.max(b).max(c))
	var file := _tiles_in_file(level, left)
	_check_same(level, "the ship can land on", solid, file)
	_check_same(level, "is drawn at", drawn, file)
	if most_meshes > 0:
		_check(meshes <= most_meshes, "%s: %d meshes draw its %d blocks, expected %d at most" % [level, meshes, blocks, most_meshes])
	else:
		_check(meshes == blocks, "%s: %d meshes draw its %d blocks, expected one for each" % [level, meshes, blocks])

	var gate: Vector3 = game._fx.gate_node().global_position
	_check(is_equal_approx(gate.x, GATE_X) and is_equal_approx(gate.y, GATE_Y), "%s: the finish gate stands at x %.1f, y %.1f, expected %.1f, %.1f" % [level, gate.x, gate.y, GATE_X, GATE_Y])

	var stars := 0
	for body in game.find_children("*", "MeshInstance3D", true, false):
		if body.mesh is SphereMesh and body.mesh.radius > 50.0:
			stars += 1
			_check(body.global_position.is_equal_approx(star_at), "%s: the star stands at %s, expected %s" % [level, body.global_position, star_at])
			var lit := false
			for light in game.find_children("*", "OmniLight3D", true, false):
				lit = lit or light.global_position.is_equal_approx(star_at)
			_check(lit, "%s: the star's light is not where the star is" % level)
	_check(stars == 1, "%s: expected one star, found %d" % [level, stars])
	print("%s: %d tiles, %d blocks drawn with %d meshes" % [level, file.size(), blocks, meshes])

func _check_same(level: String, what: String, found: Dictionary, file: Dictionary):
	var wrong := 0
	var first := ""
	for tile in file:
		if found.get(tile, 0) != file[tile]:
			wrong += 1
			if first == "":
				first = "column %d, row %d: height %d, expected %d" % [tile.x, tile.y, found.get(tile, 0), file[tile]]
	for tile in found:
		if not file.has(tile):
			wrong += 1
			if first == "":
				first = "column %d, row %d has a tile the file does not have" % [tile.x, tile.y]
	_check(wrong == 0, "%s: the road %s differs from the file in %d tiles, first at %s" % [level, what, wrong, first])

# The same track as ten columns and with five blank columns on each side
func _check_padded_tracks():
	var answers := []
	for track in [STEP_TRACK, _padded(STEP_TRACK)]:
		var game: Node = await _load(SOLAR, "solar_transit", track)
		game._ship.frozen = true
		# On the runway's last row, where the road ahead steps aside
		game._ship.global_position = Vector3(9.0, 0.65, -2.0 * 23.0)
		answers.append(game._ship._compute_autopilot())
	_check(answers[0]["dir"] > 0.0, "ten columns: the autopilot must turn right toward the road ahead, steers %.2f" % answers[0]["dir"])
	_check(answers[0] == answers[1], "the autopilot answers %s on ten columns and %s with blank columns beside them" % answers)

	var solid := []
	for track in [TWIN_TRACK, _padded(TWIN_TRACK)]:
		var game: Node = await _load(WORMHOLE, "nebula_prelude", track)
		game._ship.frozen = true
		var middles := []
		for shape in game.get_node("Level").find_children("*", "CollisionShape3D", true, false):
			middles.append(shape.global_position)
		middles.sort()
		solid.append(middles)
		# In the bore of column 2, whose twin is in column 7
		game._ship.global_position = Vector3(4.0, 0.65, -2.0 * 27.0)
		await process_frame
		await process_frame
		_check(is_equal_approx(game._ship.global_position.x, 14.0), "%d columns: a ship in the left bore comes out at x %.1f, expected 14.0" % [game._cols, game._ship.global_position.x])
	_check(solid[0] == solid[1], "the road and its bores stand at %s on ten columns and at %s with blank columns beside them" % solid)

func _padded(track: String) -> String:
	var lines := PackedStringArray()
	for line in track.split("\n"):
		lines.append("..........%s.........." % line)
	return "\n".join(lines)
