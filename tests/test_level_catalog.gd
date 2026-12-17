# Level catalog test: the menu's list and the Levels/ folder hold the same
# levels. From the plan for three levels per world: every listed level has its
# file, every file in Levels/ is listed, no two entries share a name to save
# under, and each world lists as many levels as the owner asked for. The worlds
# stand in the order the owner asked for, The Grid first.
#
# Run:  godot --headless --path . -s tests/test_level_catalog.gd
# Pass: "LEVEL CATALOG OK", exit code 0.
extends SceneTree

# The owner asked for three levels in every world, easiest first, then for one more
# in Solar Burn, whose road forks, and for a second and a fourth in every world.
# Another level in a world is a new decision, and that world's number changes with it.
const LEVELS := {"THE GRID": 5, "DARK MATTER": 5, "SOLAR BURN": 6, "THE GRAVEYARD": 5, "NEBULA RUN": 5, "THE BLOOM": 5}

func _initialize():
	var fails := 0
	var listed := {}
	var keys := {}
	var worlds := []
	for info in load("res://Scripts/main_menu.gd").GROUPS:
		var tracks: Array = info["tracks"]
		for track in tracks:
			var key := "%s_%s" % [info["prefix"], track["id"]]
			fails += _check(not keys.has(key), "%s is listed twice" % key)
			keys[key] = true
			fails += _check(track["name"] != "", "%s has no name to show" % key)
			if info["kind"] == "tracks":
				var path := "res://Levels/%s.txt" % key
				listed[path.get_file()] = true
				fails += _check(FileAccess.file_exists(path), "%s (%s) has no file %s" % [track["name"], info["name"], path])
		if info["kind"] == "tracks":
			worlds.append(info["name"])
			var asked: int = LEVELS.get(info["name"], 0)
			fails += _check(tracks.size() == asked,
					"%s lists %d levels, expected %d" % [info["name"], tracks.size(), asked])
	fails += _check(worlds == LEVELS.keys(), "the worlds stand in the order %s, expected %s" % [worlds, LEVELS.keys()])
	var files := 0
	for file in DirAccess.get_files_at("res://Levels"):
		if file.get_extension() != "txt":
			continue
		files += 1
		fails += _check(listed.has(file), "Levels/%s is in no world's list" % file)
	print("%d listed levels, %d level files" % [listed.size(), files])
	print("LEVEL CATALOG %s" % ("OK" if fails == 0 else "FAIL (%d checks)" % fails))
	quit(0 if fails == 0 else 1)

func _check(cond: bool, what: String) -> int:
	if cond:
		return 0
	printerr("FAIL: " + what)
	return 1
