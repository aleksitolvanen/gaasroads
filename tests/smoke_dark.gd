# Dark Matter theme smoke test: loads dark_accretion, checks the ship stays frozen
# behind GET READY while the build queue drains, then that fighters exist
# and the ship actually flies.
#
# The fighters, from the owner's ask for nicer, more complex Dark Matter
# ships and the plan accepted for it: eight of them, in the new shape, fly the
# paths and fire the lasers they did before it.
# - The first four stand where they stood before the new ships.
# - The last four circle 50 m ahead of the ship: 50, 60, 70 and 80 m to its
#   sides at most, 20, 28, 36 and 44 m above it.
# - Lasers are in flight 2.5 s into the level.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/smoke_dark.gd
# Pass: "DARK SMOKE OK".
extends SceneTree

# Where the build before the new ships stood the first four fighters
const STANDING := [Vector3(-3.250982, 35.25422, -189.7751), Vector3(-18.88129, 34.28545, -198.8297),
	Vector3(-10.18685, 27.39865, -213.8314), Vector3(34.07512, 39.7478, -214.0849)]

var _phase := 0
var _deadline := 0
var _t_ready := 0

func _process(_delta) -> bool:
	if _phase == 0:
		_phase = 1
		_deadline = Time.get_ticks_msec() + 10000
		var gs = root.get_node("GameState")
		gs.selected_level = "res://Levels/dark_accretion.txt"
		gs.selected_group = 3
		change_scene_to_file("res://Scenes/Game.tscn")
		return false
	if Time.get_ticks_msec() > _deadline:
		printerr("FAIL: timeout in phase %d" % _phase)
		quit(1)
		return true
	var game = current_scene
	if game == null or game.get_class() != "Node3D":
		return false
	if _phase == 1:
		if not game._level_ready:
			assert(game._ship.frozen, "ship must be frozen while building")
			return false
		print("ready: level nodes=%d, queue drained=%s" % [game.get_node("Level").get_child_count(), str(game._build_queue.is_empty())])
		assert(game.get_node("Level").get_child_count() > 0, "no level nodes built")
		assert(not game._ship.frozen, "ship still frozen after ready")
		var shape: Mesh = load("res://Scripts/fx/dark_fleet.gd").mesh("fighter")
		for i in game._fighters.size():
			var fighter: MeshInstance3D = game._fighters[i]
			assert(fighter.mesh == shape, "fighter %d is not drawn with the fleet's fighter mesh" % i)
			if i < STANDING.size():
				assert(fighter.global_position.distance_to(STANDING[i]) < 0.001, "fighter %d stands at %s, expected %s" % [i, fighter.global_position, STANDING[i]])
		_t_ready = Time.get_ticks_msec()
		_deadline = _t_ready + 10000
		_phase = 2
		return false
	if _phase == 2 and Time.get_ticks_msec() >= _t_ready + 2500:
		print("fighters: %d" % game._fighters.size())
		print("ship z after 2.5s: %.1f" % game._ship.global_position.z)
		assert(game._fighters.size() == 8, "fighters missing")
		assert(game._ship.global_position.z < -20.0, "ship did not move")
		var ship: Vector3 = game._ship.global_position
		for idx in 4:
			# Half a metre and 2 m of slack: a fighter is placed from where the
			# ship was one physics tick earlier
			var at: Vector3 = game._fighters[4 + idx].global_position
			assert(absf(at.y - ship.y - (20.0 + 8.0 * idx)) <= 0.5, "fighter %d flies %.1f m above the ship, expected %.0f" % [4 + idx, at.y - ship.y, 20.0 + 8.0 * idx])
			assert(absf(at.x - ship.x) <= 50.5 + 10.0 * idx, "fighter %d flies %.1f m to the ship's side, expected %.0f at most" % [4 + idx, absf(at.x - ship.x), 50.0 + 10.0 * idx])
			assert(at.z <= ship.z - 23.0 and at.z >= ship.z - 77.0, "fighter %d flies %.1f m ahead of the ship, expected 25 to 75" % [4 + idx, ship.z - at.z])
		var lasers := 0
		for node in game.get_children():
			if node is MeshInstance3D and node.mesh == game._laser_mesh:
				lasers += 1
		print("lasers in flight: %d" % lasers)
		assert(lasers > 0, "no laser in flight")
		print("DARK SMOKE OK")
		return true
	return false
