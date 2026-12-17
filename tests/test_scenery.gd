# Scenery of Nebula Run, Solar Burn, Dark Matter, The Grid and The Bloom.
# Sources: the owner's finding that Nebula Run's glow was in the middle and too
# bright, with no telling where the light came from; the ask for solar flares,
# "those arches coming from sun"; the one for nicer, more complex Dark Matter
# ships and a colourful Bloom with slimmer flowers and no floor; the one for a wide Bloom
# level "where the ship sort of goes between the flowers"; the one for a more
# interesting "city" and background in The Grid; the one for company signs that
# do not all look the same and an "Open your AIs" that is graffiti, some of it
# over the signs; and the plans accepted for them.
#
# Nebula Run
# - On every level and in an endless run the fire ring stands 16 degrees left
#   of the road and 600 m from the camera, at the start, late in the track and
#   while the ship warps out at the finish.
# - The lamp that lights the road and the sky's glow come from the ring.
# Solar Burn
# - On every level the sun has its arches: one node, drawn once, at the sun's
#   centre wherever the level puts the sun, its feet on a star of the sun's
#   size.
# Dark Matter
# - A fleet stands beside the road every 400 m from 200 m in, on alternate
#   sides, the first on the right: 1, 2, 2, 3 and 4 fleets on the five levels.
# - A fleet is a dreadnought about 105 m long and 85 m wide, four cruisers
#   and two collectors, 74 to 96 m from the road's middle and 2 to 20 m above
#   the road.
# - No ship of a fleet is over the road or within 15 m of its edge, wherever
#   its drift takes it.
# - The black hole stands 900 m behind the finish. Its shadow covers a tenth
#   to a seventh of the screen's width at the start and a fifth to a good
#   third at the finish: 10 to 15 % and 21 to 36 %.
# The Grid, on every level and in an endless run
# - The eye stands 9.5 degrees left of the road, 8 degrees up and 900 m from the
#   camera, at the start, late in the track and while the ship warps out, and
#   the sky glows round it.
# - Three or more Tyrell pyramids stand beside the road, right and left in turn.
# - Each pyramid bears Tyrell's name. A ship comes within 100 m of two signs or
#   more of Envydia, of Misanthropic and of Obstacle before it finishes; in the
#   short first level one of Envydia and of Obstacle will do. From 200 m on,
#   where a sign can be read, no other, no hall, no tower and no pyramid hides
#   any of it, and none stands within 150 m before a pyramid on its side.
# - OPEN YOUR AIs is sprayed on 2 walls or more before the finish of the first
#   level, 3, 3, 4 and 5 in the later ones. All graffiti lies on a hall's or
#   tower's wall or on a company's sign. Nothing that stands hides any of an
#   OPEN YOUR AIs from 200 m on, or of another piece on a wall from 120 m on.
# - Every level has a sign with graffiti on it. It stays on the board and
#   leaves the first half of the name alone: an Envydia without its E would
#   almost be the real company.
# - Robots carry chips, graphics cards and server racks. Two that fly past each
#   other are 5 m or more apart, none flies through a sign, and those on the
#   left stay below the camera, so none crosses the eye's name, and pass before
#   no OPEN YOUR AIs. None walks before a sign.
# - Nothing hangs over the road lower than 24 m. Where a ship that falls off the
#   road can come, every roof is lower than the 10 m below the road where it
#   crashes. On the left only the pyramids are taller than 26 m, and halls with
#   graffiti than 28.5, so the eye stands clear.
# The Bloom, on ten columns
# - Both sides of the road carry a flower or mushroom about every 10 m, of
#   eight kinds, in sixteen strong colours.
# - No part of a plant is within 6 m of the road's side, its sway included.
#   Only vine arches cross the road, 25 m or more above the tallest tile.
# - Every stem goes down to where it has thinned to nothing, 62 m below the
#   road.
# - A vine arch every 190 to 250 m; islands, butterflies, coloured pollen and
#   the flower behind the finish are there; the floor, fungi and rings are
#   not.
# - The garden is the one it was before Blossom grew wide.
# Blossom, The Bloom's wide level
# - Flowers and mushrooms stand close to the paths all along the level: a ship
#   at full speed never flies more than two seconds, 30 rows, without one less
#   than 6 m from a path. No part of one, its sway included, is where a ship
#   flies: within 3 m of a path's side, between the path and 5 m above it.
# - A head nearer to a path than the 6 m of the other levels stays 3 m clear of
#   it and hangs 5 m or more above it or stands wholly below it.
# - One giant daisy, about 33 m across, stands in the middle of the fork at row
#   336, its heart 15 m up.
# - Vine arches cross 5 m or more above the paths; butterflies, wandering 2.6 m,
#   and drifting lights keep clear of them.
# All five worlds: the scenery has no collision body.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_scenery.gd
# Pass: "SCENERY OK", exit code 0.
extends SceneTree

# The worlds' prefixes in Levels/
const NEBULA_PREFIX := "nebula_"
const SOLAR_PREFIX := "solar_"
# level, fleets
const DARK_LEVELS := [["dark_accretion", 1], ["dark_slingshot", 2], ["dark_photon_ring", 2], ["dark_lagrange_point", 3],
		["dark_event_horizon", 4]]
const GRID_PREFIX := "grid_"
const BLOOM_LEVELS := ["bloom_bud", "bloom_tendril", "bloom_fairy_ring", "bloom_dandelion_clock"]
const WIDE_BLOOM_LEVEL := "bloom_blossom"
# Bud's garden as it was before any garden grew between paths: its plants and
# the sums of their distances from the road's middle, heights, places along the
# road and sizes
const BUD_GARDEN := [204, 9447.43, 1358.46, -68966.07, 258.97]
const GIANTS := ["daisy", "poppy", "lily", "bells", "dandelion", "parasol", "bonnet", "trio"]
const ISLANDS := ["island0", "island1", "island2"]

# The road: ten tiles of 2 m, the first centred on x = 0; a tile's top is at
# most 4.5 m up
const ROAD_LEFT := -1.0
const ROAD_RIGHT := 19.0
const ROAD_MIDDLE := 9.0
const TALLEST_TILE := 4.5
# A ship that leaves the road's side at full speed drifts up to 9 m/s sideways
# for the two seconds until it is 10 m below the road
const FALL_REACH := 18.0
const CRASH_DEPTH := -10.0
# The Grid's ground, 25 m below the road's foot
const GRID_GROUND := -25.0
# The rows of grid_signs.png, and the kinds of load and of robot, by number
const GRID_NAMES := ["Tyrell Corporation", "Envydia", "Misanthropic", "Obstacle"]
const LOADS := ["a chip", "a graphics card", "a server rack"]
const WALKS := 0
const FLIES := 2
# How many OPEN YOUR AIs each level has at least, from the plan
const GRID_PIECES := {"grid_bootstrap": 2, "grid_crosstalk": 3, "grid_bitstream": 3, "grid_stack_overflow": 4, "grid_overclock": 5, "endless Grid": 2}
# From these distances a sign can be read
const READ_FROM := [200.0, 160.0, 120.0, 80.0]
# flora.gdshader's wind moves a vertex of sway weight w on a plant of scale s
# up to 1.4 * w * w * s metres to one side
const WIND := 1.4
# flora.gdshader marks a stem's vertices with pattern 7 in UV2.y
const STEM_PATTERN := 7.0
# and a leaf's with pattern 4
const LEAF_PATTERN := 4.0
# The ring on a parasol mushroom's stalk is this far or more below its cap
const PARASOL_RING := -4.0

const LEVEL_ROWS := 500
# Blossom's route, from its plan: each jump from the last row of one road to the
# first row of the next, [row, first column, last column, height in steps]
const BLOSSOM_LEFT := 11
const BLOSSOM_JUMPS := [
	[[37, 7, 12, 1], [54, -2, 3, 1]], [[67, -2, 3, 1], [83, -11, -6, 3]], [[98, -11, -6, 3], [111, -11, -5, 5]],
	[[126, -11, -5, 5], [140, -1, 5, 1]], [[156, -1, 5, 1], [169, 8, 13, 1]], [[261, 10, 14, 1], [280, 0, 9, 2]],
	[[293, 0, 9, 2], [308, -9, -4, 4]], [[323, -9, -4, 4], [338, -9, -4, 2]], [[350, -9, -4, 2], [367, 0, 9, 1]],
	[[293, 0, 9, 2], [310, 13, 18, 1]], [[324, 13, 18, 1], [338, 13, 18, 3]], [[350, 13, 18, 3], [367, 0, 9, 1]],
	[[411, -3, 2, 1], [427, 5, 10, 4]], [[439, 5, 10, 4], [459, 14, 19, 1]], [[471, 14, 19, 1], [488, 4, 10, 1]],
]
const FORK_MIDDLE := Vector3(9.0, 15.0, -720.0)
# The game's window is 16 wide to 9 high
const ASPECT := 16.0 / 9.0

var _failed := false
var _deadline := 0
# Loaded in _run: these scripts name autoloads, which do not exist yet when
# this script is compiled
var _fleet: GDScript
var _garden: GDScript
var _city: GDScript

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

func _load(group: int, level: String, endless := false) -> Node:
	var gs = root.get_node("GameState")
	gs.autopilot = false
	gs.record_key = ""
	gs.is_endless = endless
	gs.selected_group = group
	gs.selected_level = "res://Levels/%s.txt" % level
	gs.generated_content = ""
	if endless:
		gs.endless_params = {"length": 300, "min_height": 1, "max_height": 5, "tunnel_weight": 15, "narrow_weight": 20,
			"gap_weight": 12, "tunnel_lane_weight": 10, "sharpness": 0.10, "theme": group, "seed": 1234}
		gs.generated_content = load("res://Scripts/level_generator.gd").generate(gs.endless_params)
	_deadline = Time.get_ticks_msec() + 60000
	change_scene_to_file("res://Scenes/Game.tscn")
	await process_frame
	while current_scene == null or current_scene.name != "Game":
		await process_frame
	# The track is built over several frames behind GET READY
	while not current_scene._level_ready:
		await process_frame
	# One physics tick puts the camera behind the ship
	await physics_frame
	return current_scene

func _shader_name(mat: Material) -> String:
	if mat is ShaderMaterial and mat.shader:
		return mat.shader.resource_path.get_file().get_basename()
	return mat.get_class() if mat else "no material"

# How far outside the road's edge x is, on the side of the road it is on;
# negative over the road
func _outside(x: float) -> float:
	return x - ROAD_RIGHT if x > ROAD_MIDDLE else ROAD_LEFT - x

func _check_no_bodies(game: Node, level: String):
	for body in game.find_children("*", "CollisionObject3D", true, false):
		_check(body == game._ship or game.get_node("Level").is_ancestor_of(body),
			"%s: %s is a collision body outside the track" % [level, body.get_path()])

# The share of the screen's width that a span of width metres, centred on
# centre, covers for a camera standing at cam
func _screen_share(cam: Transform3D, fov_deg: float, centre: Vector3, width: float) -> float:
	var to_cam := cam.affine_inverse()
	var half_width := tan(deg_to_rad(fov_deg) * 0.5) * ASPECT
	var left := to_cam * (centre - Vector3(width * 0.5, 0, 0))
	var right := to_cam * (centre + Vector3(width * 0.5, 0, 0))
	return (right.x / -right.z - left.x / -left.z) / (2.0 * half_width)

# The names of a world's levels
func _levels(prefix: String) -> Array:
	var files := Array(DirAccess.get_files_at("res://Levels")).filter(func(f: String) -> bool: return f.begins_with(prefix) and f.ends_with(".txt"))
	_check(not files.is_empty(), "Levels/ holds no level named %s*" % prefix)
	return files.map(func(f: String) -> String: return f.get_basename())

func _run():
	_fleet = load("res://Scripts/fx/dark_fleet.gd")
	_garden = load("res://Scripts/fx/bloom_garden.gd")
	_city = load("res://Scripts/fx/grid_city.gd")
	for level: String in _levels(NEBULA_PREFIX):
		await _check_nebula(level)
	await _check_nebula("nebula_prelude", true)
	for level: String in _levels(SOLAR_PREFIX):
		await _check_solar(level)
	for spec in DARK_LEVELS:
		await _check_dark(spec[0], spec[1])
	for level: String in _levels(GRID_PREFIX):
		await _check_grid(level)
	await _check_grid("grid_bootstrap", true)
	for level in BLOOM_LEVELS:
		await _check_bloom(level)
	await _check_wide_bloom(WIDE_BLOOM_LEVEL)
	unload_current_scene()
	if _failed:
		quit(1)
	else:
		print("SCENERY OK")
		quit(0)

func _check_nebula(level: String, endless := false):
	var game: Node = await _load(1, level, endless)
	var run := "endless Nebula Run" if endless else level
	_check_no_bodies(game, run)
	var rings: Array[MeshInstance3D] = []
	for node: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if _shader_name(node.get_active_material(0)) == "nebula_ring":
			rings.append(node)
	# The other directional light is the fill from behind the cockpit
	var lamps: Array[DirectionalLight3D] = []
	for node: DirectionalLight3D in game.find_children("*", "DirectionalLight3D", true, false):
		if node.shadow_enabled:
			lamps.append(node)
	_check(rings.size() == 1 and lamps.size() == 1, "%s: %d fire rings and %d lamps, expected one of each" % [run, rings.size(), lamps.size()])
	if rings.size() != 1 or lamps.size() != 1:
		return
	# A light shines along its -Z
	var to_lamp := lamps[0].global_basis.z
	var to_sky_glow: Vector3 = (game._env.sky.sky_material as ShaderMaterial).get_shader_parameter("glow_dir")
	_check(rad_to_deg(to_sky_glow.angle_to(to_lamp)) <= 1.0, "%s: the sky glows %.1f degrees away from the lamp, expected the same direction" % [run, rad_to_deg(to_sky_glow.angle_to(to_lamp))])
	var at_start := _check_ring(run + " at the start", game, rings[0], to_lamp)
	game._ship.frozen = true
	# An endless run's other scenery ends at about 2,600 m
	game._ship.global_position.z = -3000.0 if endless else game._level_end_z + 20.0
	await physics_frame
	await physics_frame
	var late := _check_ring(run + " late in the track", game, rings[0], to_lamp)
	if not endless:
		game._start_finish()
		# The ship leaves 0.8 s into its warp; 2.2 s in it is some 60 m away
		game._ship._warp_tween.custom_step(2.2)
		await physics_frame
		await physics_frame
		_check_ring(run + " as the ship warps out", game, rings[0], to_lamp)
	print("%s: the fire ring is %.0f m away at the start and %.0f m late in the track" % [run, at_start, late])

# Holds the ring to its place as the camera sees it; returns its distance
func _check_ring(where: String, game: Node, ring: Node3D, to_lamp: Vector3) -> float:
	var to_ring := ring.global_position - (game._camera as Camera3D).global_position
	var left := rad_to_deg(atan2(-to_ring.x, -to_ring.z))
	# The ring keeps to the road's middle, so a ship at the road's side sees it
	# up to a degree off
	_check(absf(left - 16.0) <= 1.5, "%s: the fire ring is %.1f degrees left of straight ahead, expected 16" % [where, left])
	_check(absf(to_ring.length() - 600.0) <= 10.0, "%s: the fire ring is %.0f m away, expected 600" % [where, to_ring.length()])
	var apart := rad_to_deg(to_ring.angle_to(to_lamp))
	_check(apart <= 2.0, "%s: the lamp shines from %.1f degrees beside the fire ring, expected from the ring" % [where, apart])
	return to_ring.length()

func _check_solar(level: String):
	var game: Node = await _load(2, level)
	_check_no_bodies(game, level)
	var suns: Array[MeshInstance3D] = []
	for node: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if _shader_name(node.get_active_material(0)) == "sun_surface":
			suns.append(node)
	var flares: Array[MultiMeshInstance3D] = []
	for node: MultiMeshInstance3D in game.find_children("*", "MultiMeshInstance3D", true, false):
		if _shader_name(node.multimesh.mesh.surface_get_material(0)) == "sun_flares":
			flares.append(node)
	_check(suns.size() == 1 and flares.size() == 1, "%s: %d suns and %d nodes of arches, expected one of each" % [level, suns.size(), flares.size()])
	if suns.size() != 1 or flares.size() != 1:
		return
	var multi := flares[0].multimesh
	_check(flares[0].is_visible_in_tree() and multi.instance_count > 0 and multi.mesh.get_surface_count() == 1, "%s: the arches are %d ribbons of %d surfaces, visible: %s, expected one draw of some" % [level, multi.instance_count, multi.mesh.get_surface_count(), flares[0].is_visible_in_tree()])
	var apart := flares[0].global_position.distance_to(suns[0].global_position)
	_check(apart < 0.01, "%s: the arches' centre is %.2f m from the sun's, expected the same place" % [level, apart])
	var star_r: float = multi.mesh.surface_get_material(0).get_shader_parameter("star_r")
	var sun_r := (suns[0].mesh as SphereMesh).radius
	_check(is_equal_approx(star_r, sun_r), "%s: the arches stand on a star of %.1f m radius, the sun's is %.1f" % [level, star_r, sun_r])
	print("%s: %d ribbons of arches on the sun at %s" % [level, multi.instance_count, suns[0].global_position])

func _check_dark(level: String, expected_fleets: int):
	var game: Node = await _load(3, level)
	_check_no_bodies(game, level)

	var kinds := {}
	for kind: String in ["dreadnought", "cruiser", "collector"]:
		kinds[_fleet.mesh(kind)] = kind
	# A ship reaches furthest at a corner of its convex hull
	var corners := {}
	for mesh: ArrayMesh in kinds:
		corners[mesh] = mesh.create_convex_shape(true, false).points

	var size: Vector3 = _fleet.mesh("dreadnought").get_aabb().size
	_check(absf(size.z - 105.0) <= 5.0 and absf(size.x - 85.0) <= 5.0, "the dreadnought is %.1f m long and %.1f m wide, expected about 105 by 85" % [size.z, size.x])

	var fleets := game.find_children("Fleet*", "Node3D", false, false)
	_check(fleets.size() == expected_fleets, "%s: %d fleets, expected %d" % [level, fleets.size(), expected_fleets])
	var ships: Array[MeshInstance3D] = []
	for i in fleets.size():
		var fleet: Node3D = fleets[i]
		var side := 1.0 if i % 2 == 0 else -1.0
		var from_middle := (fleet.position.x - ROAD_MIDDLE) * side
		_check(is_equal_approx(fleet.position.z, -200.0 - 400.0 * i), "%s: fleet %d stands at z = %.1f, expected %.1f" % [level, i, fleet.position.z, -200.0 - 400.0 * i])
		_check(from_middle >= 74.0 and from_middle <= 96.0, "%s: fleet %d is %.1f m from the road's middle on its side, expected 74 to 96" % [level, i, from_middle])
		_check(fleet.position.y >= 2.0 and fleet.position.y <= 20.0, "%s: fleet %d is %.1f m above the road, expected 2 to 20" % [level, i, fleet.position.y])
		var count := {"dreadnought": 0, "cruiser": 0, "collector": 0}
		for ship: MeshInstance3D in fleet.get_children():
			_check(kinds.has(ship.mesh), "%s: fleet %d has a ship that is no dreadnought, cruiser or collector" % [level, i])
			count[kinds.get(ship.mesh, "dreadnought")] += 1
			_check(_shader_name(ship.get_active_material(0)) == "hull", "%s: a ship of fleet %d is drawn with %s" % [level, i, _shader_name(ship.get_active_material(0))])
			ships.append(ship)
		_check(count == {"dreadnought": 1, "cruiser": 4, "collector": 2}, "%s: fleet %d is %s, expected one dreadnought, four cruisers and two collectors" % [level, i, count])

	# The escorts drift for up to 15 s each way: step their tweens through a
	# whole round and measure every ship at each step
	var nearest := INF
	for step in 124:
		for ship in ships:
			for corner: Vector3 in ship.global_transform * (corners[ship.mesh] as PackedVector3Array):
				nearest = minf(nearest, _outside(corner.x))
		for tween in get_processed_tweens():
			tween.custom_step(0.25)
	_check(nearest >= 15.0, "%s: a fleet's ship comes within %.2f m of the road's edge, expected 15 m or more" % [level, nearest])

	var hole: MeshInstance3D = game._black_hole
	var behind: float = game._level_end_z - hole.position.z
	_check(absf(behind - 900.0) <= 5.0, "%s: the black hole is %.1f m behind the finish, expected 900" % [level, behind])
	var shadow: float = (hole.mesh as QuadMesh).size.x * 0.5 * hole.get_active_material(0).get_shader_parameter("hole") * 2.0
	var cam: Transform3D = game._camera.global_transform
	var at_start := _screen_share(cam, game._camera.fov, hole.position, shadow)
	# The camera follows the ship to the finish line, 5 m past the last row
	var to_finish := Vector3(0, 0, game._level_end_z - 5.0 - game._ship.global_position.z)
	var at_finish := _screen_share(cam.translated(to_finish), game._camera.fov, hole.position, shadow)
	_check(at_start >= 0.10 and at_start <= 0.15, "%s: the shadow covers %.1f %% of the screen's width at the start, expected 10 to 15" % [level, at_start * 100.0])
	_check(at_finish >= 0.21 and at_finish <= 0.36, "%s: the shadow covers %.1f %% of the screen's width at the finish, expected 21 to 36" % [level, at_finish * 100.0])
	print("%s: %d fleets, nearest ship %.1f m from the road's edge, shadow %.0f m across, %.1f %% of the width at the start and %.1f %% at the finish" % [level, fleets.size(), nearest, shadow, at_start * 100.0, at_finish * 100.0])

func _check_grid(level: String, endless := false):
	var game: Node = await _load(4, level, endless)
	var run := "endless Grid" if endless else level
	_check_no_bodies(game, run)
	var city: Node = game.get_node("City")
	# Where everything stands, [transform, data] each
	var plan: Dictionary = _city.layout(minf(-400.0, game._env_end_z - 100.0))

	# What the level draws is what the layout says
	var drawn := {}
	for node: MultiMeshInstance3D in city.find_children("*", "MultiMeshInstance3D", true, false):
		var shader := _shader_name(node.multimesh.mesh.surface_get_material(0))
		drawn[shader] = drawn.get(shader, 0) + node.multimesh.instance_count
	var placed := {"grid_pyramid": plan.pyramids.size(), "grid_sign": plan.signs.size(), "grid_graffiti": plan.graffiti.size(), "grid_robot": plan.robots.size()}
	_check(drawn == placed, "%s: the level draws %s, the layout places %s" % [run, drawn, placed])

	var sides: Array = plan.pyramids.map(func(p: Array) -> float: return signf(p[0].origin.x - ROAD_MIDDLE))
	_check(sides.size() >= 3, "%s: %d pyramids, expected 3 or more" % [run, sides.size()])
	for i in range(1, sides.size()):
		_check(sides[i] != sides[i - 1], "%s: pyramids %d and %d stand on the same side" % [run, i - 1, i])

	# Corners of every block drawn, and of the rest where the layout puts it
	var nearest_roof := -INF
	var left_roof := -INF
	for node: MeshInstance3D in city.get_node("Blocks").get_children():
		for at: Vector3 in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			_check_clear(run, "a block", at)
			if _outside(at.x) <= FALL_REACH:
				nearest_roof = maxf(nearest_roof, at.y)
			if at.x < ROAD_MIDDLE:
				left_roof = maxf(left_roof, at.y)
				var painted: bool = at.y - GRID_GROUND > 26.0 and plan.graffiti.any(func(g: Array) -> bool:
					return absf(at.x - g[0].origin.x) < 15.0 and at.z < g[0].origin.z and at.z > g[0].origin.z - 44.0)
				_check(at.y - GRID_GROUND <= (28.5 if painted else 26.0), "%s: a block on the left is %.1f m tall at %s, expected 26 at most, 28.5 with graffiti" % [run, at.y - GRID_GROUND, at])
	_check(nearest_roof < CRASH_DEPTH, "%s: a roof beside the road stands at %.1f m, expected under %.0f" % [run, nearest_roof, CRASH_DEPTH])
	for node: MeshInstance3D in city.get_node("Cables").get_children():
		for at: Vector3 in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			_check_clear(run, "a cable", at)
	var pyramid: AABB = _multi(city, "grid_pyramid").mesh.get_aabb()
	for p: Array in plan.pyramids:
		for i in 8:
			_check_clear(run, "a pyramid", p[0] * pyramid.get_endpoint(i))

	_check_grid_signs(run, plan, game._level_end_z)
	_check_grid_graffiti(run, plan, game._level_end_z)
	_check_grid_robots(run, plan, _multi(city, "grid_robot").mesh.get_aabb(), game._camera.global_position.y)

	var to_halo: Vector3 = (game._env.sky.sky_material as ShaderMaterial).get_shader_parameter("glow_dir")
	_check_eye(run + " at the start", game, to_halo)
	game._ship.frozen = true
	game._ship.global_position.z = -3000.0 if endless else game._level_end_z + 20.0
	await physics_frame
	await physics_frame
	_check_eye(run + " late in the track", game, to_halo)
	if not endless:
		game._start_finish()
		game._ship._warp_tween.custom_step(2.2)
		await physics_frame
		await physics_frame
		_check_eye(run + " as the ship warps out", game, to_halo)
	print("%s: %d pyramids, %d signs, %d graffiti, %d robots; roofs beside the road up to %.1f m, on the left %.1f m tall" % [run, plan.pyramids.size(), plan.signs.size(), plan.graffiti.size(), plan.robots.size(), nearest_roof, left_roof - GRID_GROUND])

func _multi(city: Node, shader: String) -> MultiMesh:
	for node: MultiMeshInstance3D in city.find_children("*", "MultiMeshInstance3D", true, false):
		if _shader_name(node.multimesh.mesh.surface_get_material(0)) == shader:
			return node.multimesh
	return null

func _check_clear(run: String, what: String, at: Vector3):
	_check(_outside(at.x) > 0.0 or at.y >= 24.0, "%s: %s reaches over the road at %s, expected 24 m up or more" % [run, what, at])

func _check_grid_signs(run: String, plan: Dictionary, finish: float):
	var names: Array = plan.signs.map(func(s: Array) -> int: return int(s[1].r))
	_check(names.count(0) == plan.pyramids.size(), "%s: %d Tyrell signs for %d pyramids" % [run, names.count(0), plan.pyramids.size()])
	var passed: Array = plan.signs.filter(func(s: Array) -> bool: return s[0].origin.z > finish - 100.0).map(func(s: Array) -> int: return int(s[1].r))
	for row in range(1, GRID_NAMES.size()):
		var least := 1 if run == "grid_bootstrap" and GRID_NAMES[row] != "Misanthropic" else 2
		_check(passed.count(row) >= least, "%s: a ship comes to %s on %d signs, expected %d or more" % [run, GRID_NAMES[row], passed.count(row), least])
	for sign_at: Array in plan.signs:
		var a: Transform3D = sign_at[0]
		var title := "%s at z = %.0f" % [GRID_NAMES[int(sign_at[1].r)], a.origin.z]
		for corner: Vector3 in [Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0)]:
			_check_clear(run, "a sign", a * corner)
		_check_seen(run, title, a, plan, READ_FROM)
		if int(sign_at[1].r) != 0:
			for p: Array in plan.pyramids:
				var before: float = a.origin.z - p[0].origin.z
				_check(signf(a.origin.x - ROAD_MIDDLE) != signf(p[0].origin.x - ROAD_MIDDLE) or before < 46.0 or before > 150.0,
					"%s: %s stands %.0f m before a pyramid" % [run, title, before])

# That no other sign, hall, tower or pyramid hides any of a sign or a piece of
# graffiti from a ship that far before it
func _check_seen(run: String, title: String, a: Transform3D, plan: Dictionary, from: Array):
	# A pyramid's lowest tier narrows from 92 m to 62 m over 36 m; here as a block
	# as wide as it is at the height of the sign
	var pyramids: Array = plan.pyramids.map(func(p: Array) -> Array:
		var up := clampf((p[0].affine_inverse() * a.origin).y / 36.0, 0.0, 1.0)
		var wide := lerpf(92.0, 62.0, up)
		return [p[0] * Transform3D(Basis.from_scale(Vector3(wide, 36.0, wide)), Vector3(0, 18.0, 0))])
	for away: float in from:
		var eye := Vector3(ROAD_MIDDLE, 4.0, a.origin.z + away)
		for other: Array in plan.signs:
			if other[0].origin.z > a.origin.z and eye.z - other[0].origin.z > 20.0:
				_check(not _seen(a, eye).intersects(_seen(other[0], eye)), "%s: %s at z = %.0f hides %s from %.0f m" % [
					run, GRID_NAMES[int(other[1].r)], other[0].origin.z, title, away])
		for block: Array in plan.blocks + pyramids:
			var size: Vector3 = block[0].basis.get_scale()
			# Masts and posts are too thin to hide a letter
			if size.x < 1.0:
				continue
			# A block's nearest and farthest face; a sign on a wall hangs 1 m
			# behind its own tower's front
			for end: float in [0.5, -0.5]:
				var face: Transform3D = block[0].translated_local(Vector3(0, 0, end))
				if face.origin.z > a.origin.z + 1.5 and eye.z - face.origin.z > 1.0:
					_check(not _seen(a, eye).intersects(_seen(face, eye)), "%s: a block at %s hides %s from %.0f m" % [run, face.origin, title, away])

func _check_grid_graffiti(run: String, plan: Dictionary, finish: float):
	var pieces := 0
	var tags := 0
	for paint: Array in plan.graffiti:
		var a: Transform3D = paint[0]
		var title := "the graffiti at %s" % a.origin
		for corner: Vector3 in [Vector3(-0.5, -0.5, 0), Vector3(0.5, 0.5, 0)]:
			_check_clear(run, title, a * corner)
		# The sign it lies on: its corners on the board, less than 1 m before it
		var boards: Array = plan.signs.filter(func(s: Array) -> bool: return _lies_on(a, s[0]))
		if not boards.is_empty():
			tags += int(a.origin.z > finish)
			var left: float = (boards[0][0].affine_inverse() * (a * Vector3(-0.5, 0, 0))).x
			_check(left >= 0.0, "%s: %s starts %.0f %% along the name %s, expected past its middle" % [run, title, (left + 0.5) * 100.0, GRID_NAMES[int(boards[0][1].r)]])
			continue
		_check(plan.blocks.any(func(b: Array) -> bool: return _lies_on(a, b[0].translated_local(Vector3(0, 0, 0.5)))), "%s: %s lies on no wall and no sign" % [run, title])
		if paint[2] == _city.PIECE:
			pieces += int(a.origin.z > finish)
			_check_seen(run, title, a, plan, READ_FROM)
		else:
			_check_seen(run, title, a, plan, [120.0, 80.0])
	_check(pieces >= GRID_PIECES[run], "%s: %d OPEN YOUR AIs before the finish, expected %d or more" % [run, pieces, GRID_PIECES[run]])
	_check(tags >= 1, "%s: no company sign before the finish has graffiti on it" % run)

# Whether all of a picture lies on a board or wall, up to half a metre before it
func _lies_on(a: Transform3D, board: Transform3D) -> bool:
	return [Vector3(-0.5, -0.5, 0), Vector3(0.5, 0.5, 0)].all(func(c: Vector3) -> bool:
		var on := board.affine_inverse() * (a * c)
		var before := on.z * board.basis.z.length()
		# A slogan may be as tall as its board, so leave room for rounding
		return absf(on.x) < 0.501 and absf(on.y) < 0.501 and before > 0.0 and before < 0.5)

# The part of the view a sign covers from eye, as tangents
func _seen(sign_at: Transform3D, eye: Vector3) -> Rect2:
	var corners: Array = [Vector3(-0.5, -0.5, 0), Vector3(0.5, 0.5, 0)].map(func(c: Vector3) -> Vector2:
		var to := sign_at * c - eye
		return Vector2(to.x, to.y) / -to.z)
	return Rect2(corners[0], corners[1] - corners[0]).abs()

func _check_grid_robots(run: String, plan: Dictionary, body: AABB, camera_y: float):
	var loads := {}
	var flyers: Array = []
	for robot: Array in plan.robots:
		var at: Transform3D = robot[0]
		loads[int(robot[1].a) / 4] = true
		# Its length and width come to the same in every way it turns
		var half := maxf(body.end.x, maxf(body.end.z, -body.position.z)) * at.basis.get_scale().x
		_check_clear(run, "a robot", at.origin + Vector3(half if at.origin.x < ROAD_MIDDLE else -half, 0, 0))
		if int(robot[1].a) % 4 == FLIES:
			if at.origin.x < ROAD_MIDDLE:
				var top := at.origin.y + body.end.y * at.basis.get_scale().y
				_check(top < camera_y, "%s: a robot on the left flies %.1f m up, above the camera at %.1f" % [run, top, camera_y])
			for other: Array in flyers:
				# Each flies from its place to as far ahead as its beat
				var apart: Vector3 = at.origin - other[0].origin
				if -apart.z < other[1].g and apart.z < robot[1].g:
					_check(Vector2(apart.x, apart.y).length() >= 5.0, "%s: robots flying from z = %.0f and %.0f pass %.1f m apart" % [run, at.origin.z, other[0].origin.z, Vector2(apart.x, apart.y).length()])
			var across := Rect2(at.origin.x - half, at.origin.y, half * 2.0, body.end.y * at.basis.get_scale().y)
			for sign_at: Array in plan.signs:
				var low: Vector3 = sign_at[0] * Vector3(-0.5, -0.5, 0)
				var high: Vector3 = sign_at[0] * Vector3(0.5, 0.5, 0)
				if low.z < at.origin.z and low.z > at.origin.z - robot[1].g:
					_check(not across.intersects(Rect2(low.x, low.y, high.x - low.x, high.y - low.y)), "%s: a robot %.0f m beside the road flies through %s at z = %.0f" % [
						run, _outside(at.origin.x), GRID_NAMES[int(sign_at[1].r)], low.z])
			if at.origin.x < ROAD_MIDDLE:
				for paint: Array in plan.graffiti:
					if paint[2] == _city.PIECE:
						_check_passes(run, robot, half, body.end.y, paint[0], "an OPEN YOUR AIs")
			flyers.append(robot)
		elif int(robot[1].a) % 4 == WALKS:
			for sign_at: Array in plan.signs:
				_check_passes(run, robot, half, body.end.y, sign_at[0], GRID_NAMES[int(sign_at[1].r)])
	for load_kind in LOADS.size():
		_check(loads.has(load_kind), "%s: no robot carries %s" % [run, LOADS[load_kind]])
	_check(not flyers.is_empty(), "%s: no robot flies" % run)

# That nowhere on its beat a robot hides any of a board from a ship that can
# read it
func _check_passes(run: String, robot: Array, half: float, high: float, board: Transform3D, title: String):
	var at: Transform3D = robot[0]
	var body := Transform3D(Basis.from_scale(Vector3(half * 2.0, high * at.basis.get_scale().y, 1.0)), at.origin + Vector3(0, high * at.basis.get_scale().y * 0.5, 0))
	for away: float in READ_FROM:
		var eye := Vector3(ROAD_MIDDLE, 4.0, board.origin.z + away)
		for i in 9:
			var there := body.translated(Vector3(0, 0, -robot[1].g * i / 8.0))
			if there.origin.z > board.origin.z and eye.z - there.origin.z > 1.0 and _seen(there, eye).intersects(_seen(board, eye)):
				_check(false, "%s: a robot at %s hides %s at %s from %.0f m" % [run, there.origin, title, board.origin, away])
				return

func _check_eye(where: String, game: Node, to_halo: Vector3):
	var eyes := game.find_children("*", "MeshInstance3D", true, false).filter(func(node: MeshInstance3D) -> bool: return _shader_name(node.get_active_material(0)) == "grid_eye")
	_check(eyes.size() == 1, "%s: %d eyes, expected one" % [where, eyes.size()])
	if eyes.size() != 1:
		return
	var to_eye: Vector3 = eyes[0].global_position - (game._camera as Camera3D).global_position
	var left := rad_to_deg(atan2(-to_eye.x, -to_eye.z))
	var up := rad_to_deg(asin(to_eye.normalized().y))
	_check(absf(left - 9.5) <= 1.5 and absf(up - 8.0) <= 1.0, "%s: the eye is %.1f degrees left and %.1f up, expected 9.5 and 8" % [where, left, up])
	_check(absf(to_eye.length() - 900.0) <= 10.0, "%s: the eye is %.0f m away, expected 900" % [where, to_eye.length()])
	var apart := rad_to_deg(to_eye.angle_to(to_halo))
	_check(apart <= 2.0, "%s: the sky glows %.1f degrees beside the eye, expected round it" % [where, apart])

# The plants of a loaded Bloom level, kind -> [[transform, colour], ...], after
# holding the scene to the garden's layout
func _bloom_plants(game: Node, level: String) -> Dictionary:
	_check_no_bodies(game, level)
	var garden: Node3D = game.get_node("Garden")

	# The Bloom has no floor, fungus or ring: besides its plants, butterflies
	# and sprites, which are MultiMeshes, it draws one mesh, the halo behind
	# the mother bloom
	for node: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if node == game._bg_quad or game._ship.is_ancestor_of(node) or game._camera.is_ancestor_of(node) or game._fx.is_ancestor_of(node) or game.get_node("Level").is_ancestor_of(node):
			continue
		_check(_shader_name(node.get_active_material(0)) == "corona", "%s: %s is a mesh drawn with %s in a garden of plants" % [level, node.get_path(), _shader_name(node.get_active_material(0))])

	# Headless Godot keeps no instance transforms, so where the plants stand
	# is read from the garden's layout, and the scene is held to it: one
	# MultiMesh for each kind in each stretch of road, with as many instances
	var z_min := minf(-400.0, game._level_end_z - 100.0)
	var placed: Dictionary = _garden.layout(z_min, game._paths)
	var plants := {}
	var expected := {}
	for key: Array in placed:
		var kind: String = key[0]
		if not plants.has(kind):
			plants[kind] = []
		for plant: Array in placed[key]:
			plants[kind].append([garden.global_transform * (plant[0] as Transform3D), plant[1]])
		var counts: Array = expected.get_or_add(_garden.mesh(kind), [])
		counts.append((placed[key] as Array).size())
	var drawn := {}
	var mothers: Array[Node3D] = []
	for node: MultiMeshInstance3D in garden.find_children("*", "MultiMeshInstance3D", true, false):
		var multi := node.multimesh
		var shader := _shader_name(multi.mesh.surface_get_material(0))
		drawn[shader] = drawn.get(shader, 0) + multi.instance_count
		if shader == "drift_sprite":
			_check(multi.use_colors and multi.instance_count == 260, "%s: the pollen is %d sprites, coloured: %s, expected 260 coloured ones" % [level, multi.instance_count, multi.use_colors])
		if shader != "flora":
			continue
		if multi.mesh == _garden.mesh("mother"):
			mothers.append(node)
			continue
		var counts: Array = expected.get(multi.mesh, [])
		_check(counts.has(multi.instance_count), "%s: %s draws %d plants, which the garden's layout does not hold" % [level, node.get_path(), multi.instance_count])
		counts.erase(multi.instance_count)
	for mesh: ArrayMesh in expected:
		_check((expected[mesh] as Array).is_empty(), "%s: the garden's layout holds plants that the scene does not draw" % level)
	_check(drawn.get("flutter", 0) >= 70, "%s: %d butterflies, expected 70 or more" % [level, drawn.get("flutter", 0)])
	_check(drawn.has("drift_sprite"), "%s: the garden has no pollen" % level)
	_check(mothers.size() == 1 and mothers[0].global_position.z < game._level_end_z, "%s: expected one flower behind the finish, found %d" % [level, mothers.size()])

	return plants

func _check_bloom(level: String):
	var game: Node = await _load(6, level)
	var plants := _bloom_plants(game, level)
	if level == "bloom_bud":
		var garden := [0, 0.0, 0.0, 0.0, 0.0]
		for kind: String in plants:
			for plant: Array in plants[kind]:
				var at: Transform3D = plant[0]
				garden[0] += 1
				garden[1] += absf(at.origin.x - ROAD_MIDDLE)
				garden[2] += at.origin.y
				garden[3] += at.origin.z
				garden[4] += at.basis.get_scale().x
		for i in garden.size():
			_check(absf(garden[i] - BUD_GARDEN[i]) <= 0.02, "%s: the garden sums up to %s, expected today's %s" % [level, garden, BUD_GARDEN])

	# No part of a plant near the road; a vine arch only high above it
	var nearest := INF
	var lowest_arch := INF
	var colours := {}
	for kind: String in plants:
		var arrays: Array = _garden.mesh(kind).surface_get_arrays(0)
		var local: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for plant: Array in plants[kind]:
			var at: Transform3D = plant[0]
			var s := at.basis.get_scale().y
			var world := at * local
			var foot := INF
			for v in world.size():
				var p := world[v]
				var w := uv2[v].x
				var room := _outside(p.x) - WIND * w * w * s
				if kind == "arch" and room < 6.0:
					lowest_arch = minf(lowest_arch, p.y)
				else:
					nearest = minf(nearest, room)
				if uv2[v].y == STEM_PATTERN:
					foot = minf(foot, p.y)
			if kind in GIANTS:
				_check(foot <= -62.0, "%s: a %s at z = %.0f has a stem that ends %.1f m below the road, in view, expected 62 m or more" % [level, kind, at.origin.z, -foot])
				var c: Color = plant[1]
				colours[Color(c.r, c.g, c.b)] = true
	# To the centimetre: the nearest plants are stood exactly 6 m out
	_check(nearest >= 5.99, "%s: a plant reaches within %.2f m of the road's side, expected 6 m or more" % [level, nearest])
	_check(lowest_arch >= TALLEST_TILE + 25.0, "%s: a vine arch crosses the road %.1f m above the tallest tile, expected 25 m or more" % [level, lowest_arch - TALLEST_TILE])

	# Eight kinds on both sides, one about every 10 m
	for side: float in [-1.0, 1.0]:
		var name := "right" if side > 0.0 else "left"
		var along: Array[float] = []
		var found := {}
		for kind: String in GIANTS:
			for plant: Array in plants.get(kind, []):
				var at: Transform3D = plant[0]
				if (at.origin.x - ROAD_MIDDLE) * side > 0.0 and at.origin.z <= 0.0 and at.origin.z >= game._level_end_z:
					along.append(at.origin.z)
					found[kind] = true
		_check(found.size() == 8, "%s: the %s side has %d kinds of flower and mushroom, expected 8" % [level, name, found.size()])
		along.sort()
		var widest := 0.0
		for i in range(1, along.size()):
			widest = maxf(widest, along[i] - along[i - 1])
		var apart: float = -game._level_end_z / maxf(along.size(), 1.0)
		_check(apart >= 8.0 and apart <= 12.0 and widest <= 14.0, "%s: the %s side has a plant every %.1f m with a widest gap of %.1f m, expected about every 10 m" % [level, name, apart, widest])
		var islands := 0
		for kind: String in ISLANDS:
			for plant: Array in plants.get(kind, []):
				if ((plant[0] as Transform3D).origin.x - ROAD_MIDDLE) * side > 0.0:
					islands += 1
		_check(islands >= 3, "%s: the %s side has %d garden islands, expected 3 or more" % [level, name, islands])

	# Sixteen colours and the dandelion clock's white; none of them muted or
	# pastel but the daisy's own white
	var strong := 0
	for c: Color in colours:
		if c.s >= 0.55 and c.v >= 0.8:
			strong += 1
	_check(colours.size() == 17 and strong == 15, "%s: the flowers and mushrooms come in %d colours, %d of them strong, expected 17 with 15 strong" % [level, colours.size(), strong])

	var arches: Array[float] = []
	for plant: Array in plants.get("arch", []):
		arches.append((plant[0] as Transform3D).origin.z)
	arches.sort()
	_check(arches.size() >= 2, "%s: %d vine arches, expected 2 or more" % [level, arches.size()])
	for i in range(1, arches.size()):
		var gap := arches[i] - arches[i - 1]
		_check(gap >= 190.0 and gap <= 250.0, "%s: two vine arches are %.0f m apart, expected 190 to 250" % [level, gap])

	print("%s: %d flowers and mushrooms in %d colours, nearest part %.3f m from the road's side, lowest arch %.1f m above the tallest tile" % [level, _count(plants, GIANTS), colours.size(), nearest, lowest_arch - TALLEST_TILE])

# For each row from the file's first, the paths over it: the road, and over a
# gap the jumps. [left x, right x, height]
func _blossom_paths() -> Array:
	var paths := []
	for line in FileAccess.get_file_as_string("res://Levels/bloom_blossom.txt").split("\n", false):
		var row := []
		var c := 0
		while c < line.length() / 2:
			var from := c
			while c < line.length() / 2 and line[c * 2] != "." and line[c * 2] == line[from * 2]:
				c += 1
			if c > from:
				row.append([(from - BLOSSOM_LEFT) * 2.0 - 1.0, (c - BLOSSOM_LEFT) * 2.0 - 1.0, line[from * 2].to_int() * 0.5])
			c = maxi(c, from + 1)
		paths.append(row)
	for jump: Array in BLOSSOM_JUMPS:
		var a: Array = jump[0]
		var b: Array = jump[1]
		for row in range(a[0] + 1, b[0]):
			var t: float = float(row - a[0]) / (b[0] - a[0])
			paths[row].append([lerpf(a[1], b[1], t) * 2.0 - 1.0, lerpf(a[2], b[2], t) * 2.0 + 1.0, lerpf(a[3], b[3], t) * 0.5])
	return paths

# [metres, path] for every path nearer than within to a point, seen from above
func _paths_near(paths: Array, p: Vector3, within: float) -> Array:
	var found := []
	var here := roundi(-p.z / 2.0) - 24
	var reach := int(within / 2.0) + 1
	for row in range(maxi(here - reach, 0), mini(here + reach + 1, paths.size())):
		var dz := maxf(absf(-2.0 * (row + 24) - p.z) - 1.0, 0.0)
		for path: Array in paths[row]:
			var away := Vector2(maxf(maxf(path[0] - p.x, p.x - path[1]), 0.0), dz).length()
			if away < within:
				found.append([away, path])
	return found

func _check_wide_bloom(level: String):
	var game: Node = await _load(6, level)
	var plants := _bloom_plants(game, level)
	var paths := _blossom_paths()
	var rows_with := {}
	var close := 0
	var giants := 0
	var lowest_arch := INF
	var nearest := INF
	for kind: String in plants:
		var arrays: Array = _garden.mesh(kind).surface_get_arrays(0)
		var local: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var name := kind.trim_prefix("near ").trim_prefix("fork ")
		for plant: Array in plants[kind]:
			var at: Transform3D = plant[0]
			var s := at.basis.get_scale().y
			var giant := at.origin.is_equal_approx(FORK_MIDDLE)
			var world := at * local
			# The head: how near it comes to a path, its height, and the
			# lowest and highest path less than 6 m from it
			var head_near := INF
			var head := Vector2(INF, -INF)
			var beside := Vector2(INF, -INF)
			var wide := Vector2(INF, -INF)
			var foot := INF
			var in_the_way := false
			for v in world.size():
				var p := world[v]
				var sways := WIND * uv2[v].x * uv2[v].x * s
				var stalk := uv2[v].y == STEM_PATTERN or uv2[v].y == LEAF_PATTERN or (name == "parasol" and local[v].y < PARASOL_RING)
				if uv2[v].y == STEM_PATTERN:
					foot = minf(foot, p.y)
				if not stalk:
					head = Vector2(minf(head.x, p.y), maxf(head.y, p.y))
					wide = Vector2(minf(wide.x, p.x), maxf(wide.y, p.x))
				for near: Array in _paths_near(paths, p, 6.0 + sways):
					var road: float = near[1][2]
					# To the centimetre: a plant is stood exactly 3 or 6 m out
					if near[0] - sways < 2.99 and p.y > road and p.y < road + 5.0:
						in_the_way = true
					if kind == "arch":
						# Its feet go down past the road's height, further out
						if p.y > road:
							lowest_arch = minf(lowest_arch, p.y - road)
					elif not stalk and near[0] - sways < 5.99:
						head_near = minf(head_near, near[0] - sways)
						beside = Vector2(minf(beside.x, road), maxf(beside.y, road))
			_check(not in_the_way, "%s: a %s at row %.0f reaches into the way of a ship" % [level, kind, -at.origin.z / 2.0 - 24.0])
			if name in GIANTS:
				_check(foot <= -62.0, "%s: a %s at z = %.0f has a stem that ends %.1f m below the road, in view, expected 62 m or more" % [level, kind, at.origin.z, -foot])
			if giant:
				giants += 1
				_check(name == "daisy" and wide.y - wide.x >= 30.0 and wide.y - wide.x <= 36.0, "%s: a %s %.1f m across stands in the fork, expected a daisy of about 33 m" % [level, kind, wide.y - wide.x])
			elif head_near < INF and kind != "arch":
				close += 1
				nearest = minf(nearest, head_near)
				rows_with[int(-at.origin.z / 2.0) - 24] = true
				_check(head_near >= 2.99, "%s: the head of a %s at row %.0f comes within %.2f m of a path, expected 3 m or more" % [level, kind, -at.origin.z / 2.0 - 24.0, head_near])
				_check(head.x >= beside.y + 4.99 or head.y <= beside.x, "%s: the head of a %s at row %.0f is %.1f to %.1f m up beside a path %.1f to %.1f m up" % [level, kind, -at.origin.z / 2.0 - 24.0, head.x, head.y, beside.x, beside.y])
	_check(giants == 1, "%s: %d flowers in the middle of the fork, expected one giant daisy" % [level, giants])
	_check(lowest_arch >= 5.0, "%s: a vine arch crosses a path %.1f m above it, expected 5 m or more" % [level, lowest_arch])
	var rows := rows_with.keys()
	rows.append_array([0, LEVEL_ROWS])
	rows.sort()
	var widest := 0
	for i in range(1, rows.size()):
		widest = maxi(widest, rows[i] - rows[i - 1])
	_check(widest <= 30, "%s: %d rows without a flower less than 6 m from a path, expected 30 at most" % [level, widest])
	print("%s: %d flowers and mushrooms less than 6 m from a path, the nearest %.2f m, at most %d rows apart, lowest arch %.1f m above a path" % [level, close, nearest, widest, lowest_arch])

	var z_min := minf(-400.0, game._level_end_z - 100.0)
	var butterfly := INF
	for place: Array in _garden.butterfly_places(z_min, game._paths):
		for near: Array in _paths_near(paths, (place[0] as Transform3D).origin, 6.0):
			butterfly = minf(butterfly, near[0])
	_check(butterfly - 2.6 >= 2.89, "%s: a butterfly comes within %.2f m of a path, expected 2.9 m or more" % [level, butterfly - 2.6])
	# Two metres up over the left way at row 315, over the gap beside it, and
	# over the same spot beside a road of ten columns
	var light := Vector3(-13.0, 2.0, -678.0)
	_check(is_equal_approx(_garden.drift_height(light, game._paths), 26.0), "%s: a light over the left way drifts %.1f m up, expected 26" % [level, _garden.drift_height(light, game._paths)])
	_check(is_equal_approx(_garden.drift_height(light + Vector3(22.0, 0, 0), game._paths), 2.0), "%s: a light in the middle of the fork must stay where it is" % level)
	_check(is_equal_approx(_garden.drift_height(light), 2.0), "a light beside a road of ten columns must stay where it is")

func _count(plants: Dictionary, kinds: Array) -> int:
	var n := 0
	for kind: String in kinds:
		n += (plants.get(kind, []) as Array).size()
	return n
