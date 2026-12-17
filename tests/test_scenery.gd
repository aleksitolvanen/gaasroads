# Scenery of Nebula Run, Solar Burn, Dark Matter and The Bloom. Sources: the
# owner's finding that Nebula Run's glow was in the middle and too bright, with
# no telling where the light came from; the ask for solar flares, "those arches
# coming from sun"; the one for nicer, more complex Dark Matter ships and a
# colourful Bloom with slimmer flowers and no floor; and the plans accepted for
# all three.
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
# The Bloom
# - Both sides of the road carry a flower or mushroom about every 10 m, of
#   eight kinds, in sixteen strong colours.
# - No part of a plant is within 6 m of the road's side, its sway included.
#   Only vine arches cross the road, 25 m or more above the tallest tile.
# - Every stem goes down to where it has thinned to nothing, 62 m below the
#   road.
# - A vine arch every 190 to 250 m; islands, butterflies, coloured pollen and
#   the flower behind the finish are there; the floor, fungi and rings are
#   not.
# All four worlds: the scenery has no collision body.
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
const BLOOM_LEVELS := ["bloom_bud", "bloom_tendril", "bloom_blossom", "bloom_fairy_ring", "bloom_dandelion_clock"]
const GIANTS := ["daisy", "poppy", "lily", "bells", "dandelion", "parasol", "bonnet", "trio"]
const ISLANDS := ["island0", "island1", "island2"]

# The road: ten tiles of 2 m, the first centred on x = 0; a tile's top is at
# most 4.5 m up
const ROAD_LEFT := -1.0
const ROAD_RIGHT := 19.0
const ROAD_MIDDLE := 9.0
const TALLEST_TILE := 4.5
# flora.gdshader's wind moves a vertex of sway weight w on a plant of scale s
# up to 1.4 * w * w * s metres to one side
const WIND := 1.4
# flora.gdshader marks a stem's vertices with pattern 7 in UV2.y
const STEM_PATTERN := 7.0
# The game's window is 16 wide to 9 high
const ASPECT := 16.0 / 9.0

var _failed := false
var _deadline := 0
# Loaded in _run: these scripts name autoloads, which do not exist yet when
# this script is compiled
var _fleet: GDScript
var _garden: GDScript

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
	for level: String in _levels(NEBULA_PREFIX):
		await _check_nebula(level)
	await _check_nebula("nebula_prelude", true)
	for level: String in _levels(SOLAR_PREFIX):
		await _check_solar(level)
	for spec in DARK_LEVELS:
		await _check_dark(spec[0], spec[1])
	for level in BLOOM_LEVELS:
		await _check_bloom(level)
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

func _check_bloom(level: String):
	var game: Node = await _load(6, level)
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
	var placed: Dictionary = _garden.layout(z_min)
	# kind -> [[transform, colour], ...]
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

func _count(plants: Dictionary, kinds: Array) -> int:
	var n := 0
	for kind: String in kinds:
		n += (plants.get(kind, []) as Array).size()
	return n
