# Save/session state test: config round-trip, best-time ordering, and
# share-code decode validation - the only persistent user data in the game.
# Uses a throwaway save file, never the real user://completed.cfg.
#
# Also, from the plan for three levels per world: a save made while records
# were keyed by world number and place in the list shows its long-level and
# preset records under the levels' names, shows nothing under any other level,
# and keeps every old key in the file.
#
# From the plan for the controls screen: whether it was seen is kept in the save,
# and a save from before it loads as not seen, so every player sees it once.
#
# From the ask to remember the settings: music, sounds and glow come back as the
# player left them, one never changed follows its default (glow is on at a
# computer and off on a phone), a save from before this loads as it did, and
# music left off is not started, not even for an instant.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_save_state.gd
# Pass: "SAVE STATE OK", exit code 0.
extends SceneTree

const TEST_SAVE := "user://test_completed.cfg"

# A save file as the game wrote it before levels had names: Haze, Storm and
# Cadence in Nebula Run, Ember and Perihelion, Omega without a time and Event
# Horizon, both Grid levels, Dead Reckoning and Breaker's Yard, Pollenfall and
# Dandelion Clock, the Sprint and Labyrinth presets, and an endless best.
const OLD_SAVE := """[completed]

1_0=true
1_1=true
1_5=true
2_0=true
2_5=true
3_4=true
3_5=true
6_0=true
6_1=true
7_1=true
7_2=true
8_0=true
8_2=true
4_0=true
4_2=true

[times]

1_0=38.42
1_1=41.07
1_5=71.3
2_0=44.9
2_5=80.12
3_5=95.5
6_0=52.2
6_1=69.8
7_1=48.3
7_2=66.6
8_0=50.0
8_2=82.4
4_0=12.3
4_2=33.3

[custom]

0=2
1=2
2=1
3=1
4=0
5=2
6=1
7=2

[endless]

best_dist=1234.0
"""
# What that save holds for levels and presets that still exist, by name
const OLD_SAVE_TIMES := {
	"nebula_cadence": 71.3, "solar_perihelion": 80.12, "dark_event_horizon": 95.5,
	"grid_overclock": 69.8, "wreck_breakers_yard": 66.6, "bloom_dandelion_clock": 82.4,
	"gen_sprint": 12.3, "gen_labyrinth": 33.3,
}

func _initialize():
	var fails := 0
	var gs_script := load("res://Scripts/game_state.gd")

	var a = gs_script.new()
	a.save_path = TEST_SAVE
	a.elapsed_time = 61.5
	a.mark_completed("nebula_prelude")
	a.elapsed_time = 45.0
	a.mark_completed("nebula_prelude")  # faster: overwrites
	a.elapsed_time = 50.0
	a.mark_completed("nebula_prelude")  # slower: must NOT overwrite
	a.elapsed_time = 0.0
	a.mark_completed("dark_photon_ring")  # no time recorded, completion only
	a.save_endless_best(123.4)
	a.custom_idx[0] = 5
	a.save_custom_idx()
	fails += _check(not a.controls_seen, "a new player has not seen the controls")

	var b = gs_script.new()
	b.save_path = TEST_SAVE
	b._load()
	fails += _check(b.is_completed("nebula_prelude"), "completion of nebula_prelude survives reload")
	fails += _check(b.is_completed("dark_photon_ring"), "completion of dark_photon_ring survives reload")
	fails += _check(not b.is_completed("solar_aphelion"), "unmarked track stays incomplete")
	fails += _check(absf(b.get_best_time("nebula_prelude") - 45.0) < 0.001, "best time keeps the faster run")
	fails += _check(b.get_best_time("dark_photon_ring") == 0.0, "no best time without a timed run")
	fails += _check(absf(b.endless_best_dist - 123.4) < 0.001, "endless best survives reload")
	fails += _check(b.custom_idx[0] == 5, "custom settings survive reload")
	fails += _check(not b.controls_seen, "a save made before the controls screen loads as not seen")
	a.save_controls_seen()
	b._load()
	fails += _check(b.controls_seen, "that the controls were seen survives reload")
	fails += _check(b.is_completed("nebula_prelude") and b.custom_idx[0] == 5, "marking the controls seen keeps the rest of the save")

	fails += _check_old_save(gs_script)
	fails += _check_switches(gs_script)

	var good: Dictionary = a.decode_share_code("GAAS:300:4:10:15:10:8:0.10:2:777")
	fails += _check(good.get("length", 0) == 300 and good.get("theme", -1) == 2, "valid share code decodes")
	fails += _check(good.get("seed", 0) == 777, "seed survives decode")
	fails += _check(a.decode_share_code("not a code").is_empty(), "garbage rejected")
	fails += _check(a.decode_share_code("GAAS:1:2:3").is_empty(), "short code rejected")
	fails += _check(a.decode_share_code("SAAG:300:4:10:15:10:8:0.10:2:777").is_empty(), "wrong prefix rejected")
	var hostile: Dictionary = a.decode_share_code("GAAS:2000000000:99:999:999:999:999:9.9:9:1")
	fails += _check(not hostile.is_empty() and hostile["length"] <= 2000, "hostile length clamped")
	fails += _check(hostile["max_height"] <= 8, "hostile max height clamped")
	fails += _check(hostile["sharpness"] <= 0.5, "hostile sharpness clamped")
	# The top theme comes from the group physics table, so adding a category
	# moves this expectation with it; theme 9 must land on the last real group.
	var top_theme: int = LevelGenerator.GROUP_GRAVITY.size() - 1
	fails += _check(hostile["theme"] == top_theme, "hostile theme clamped to the last theme (%d)" % top_theme)

	# Round trip: encode(decode(code)) reproduces the code
	var code := "GAAS:300:4:10:15:10:8:0.10:2:777"
	fails += _check(a.encode_share_code(a.decode_share_code(code)) == code, "encode/decode round-trips")

	a.free()
	b.free()
	fails += await _check_music_left_off(gs_script)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("SAVE STATE %s" % ("OK" if fails == 0 else "FAIL (%d checks)" % fails))
	quit(0 if fails == 0 else 1)

func _check_old_save(gs_script: GDScript) -> int:
	var fails := 0
	var path := ProjectSettings.globalize_path(TEST_SAVE)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(OLD_SAVE)
	file.close()

	var c = gs_script.new()
	c.save_path = TEST_SAVE
	c._load()
	# Every level and preset the menu lists: the ones the old save holds show
	# their record, all others show none
	for info in load("res://Scripts/main_menu.gd").GROUPS:
		for track in info["tracks"]:
			var key := "%s_%s" % [info["prefix"], track["id"]]
			var want: float = OLD_SAVE_TIMES.get(key, 0.0)
			fails += _check(absf(c.get_best_time(key) - want) < 0.001,
					"%s shows %.2f s from an old save, expected %.2f" % [key, c.get_best_time(key), want])
			fails += _check(c.is_completed(key) == OLD_SAVE_TIMES.has(key),
					"%s done from an old save: %s" % [key, c.is_completed(key)])
	fails += _check(absf(c.endless_best_dist - 1234.0) < 0.001, "the endless best of an old save is kept")
	c.start_on_device(true)
	fails += _check(c.sfx_enabled and not c.glow_enabled, "an old save starts a phone with sounds on and glow off")
	c.start_on_device(false)
	fails += _check(c.sfx_enabled and c.glow_enabled, "an old save starts a computer with sounds and glow on")

	# A faster run saved under the name, then two more loads and saves
	c.elapsed_time = 60.0
	c.mark_completed("nebula_cadence")
	var after_first := _keys(path)
	for old in ["1_0", "1_1", "1_5", "3_4", "6_0", "7_1", "8_0", "4_2"]:
		fails += _check(after_first["completed"].has(old), "old key %s stays in the saved file" % old)
	fails += _check(after_first["times"].has("1_0") and after_first["times"].has("1_5"), "old times stay in the saved file")
	c.free()
	var d = gs_script.new()
	d.save_path = TEST_SAVE
	d._load()
	fails += _check(absf(d.get_best_time("nebula_cadence") - 60.0) < 0.001,
			"a newer time under the name is not replaced by the old key's 71.3 s, shows %.2f" % d.get_best_time("nebula_cadence"))
	d.save_custom_idx()
	fails += _check(_keys(path) == after_first, "a second load and save leaves the file's keys as they were")
	fails += _check(d.settings.is_empty(), "a save made without touching a switch holds none: %s" % d.settings)
	d.free()
	return fails

# On the old save's file: sounds switched off, then glow switched on a phone
func _check_switches(gs_script: GDScript) -> int:
	var fails := 0
	var e = _loaded(gs_script)
	e.flip_sounds()
	e.free()
	e = _loaded(gs_script)
	e.start_on_device(false)
	fails += _check(not e.sfx_enabled, "sounds switched off are off after a reload")
	fails += _check(e.glow_enabled, "switching sounds leaves a computer's glow on")
	e.start_on_device(true)
	fails += _check(not e.glow_enabled, "switching sounds leaves a phone's glow off")
	e.flip_glow()
	e.flip_sounds()
	e.free()
	e = _loaded(gs_script)
	e.start_on_device(true)
	fails += _check(e.glow_enabled, "glow switched on on a phone is on after a reload")
	fails += _check(e.sfx_enabled, "sounds switched back on are on after a reload")
	e.flip_glow()
	e.free()
	e = _loaded(gs_script)
	e.start_on_device(false)
	fails += _check(not e.glow_enabled, "glow switched off is off after a reload, also on a computer")
	fails += _check(absf(e.get_best_time("solar_perihelion") - 80.12) < 0.001, "switching keeps the best times")
	e.free()
	return fails

# The game's own start, with music left off in the save it reads. Autoloads get
# ready on the first frame, so the path set here is the one they load.
func _check_music_left_off(gs_script: GDScript) -> int:
	var fails := 0
	var before = _loaded(gs_script)
	before.save_setting("music", false)
	before.free()
	root.get_node("GameState").save_path = TEST_SAVE
	await process_frame
	var music = root.get_node("Music")
	fails += _check(not music.enabled, "music left off is off when the game starts")
	fails += _check(not music._player.has_stream_playback(), "a song left off is not started")
	music.toggle()
	fails += _check(music._player.playing, "switching music on starts the song")
	var after = _loaded(gs_script)
	fails += _check(after.settings.get("music") == true, "music switched on is saved as on")
	after.free()
	return fails

func _loaded(gs_script: GDScript):
	var gs = gs_script.new()
	gs.save_path = TEST_SAVE
	gs._load()
	return gs

# The keys of the two record sections of a save file
func _keys(path: String) -> Dictionary:
	var config := ConfigFile.new()
	config.load(path)
	return {"completed": Array(config.get_section_keys("completed")), "times": Array(config.get_section_keys("times"))}

func _check(cond: bool, what: String) -> int:
	if cond:
		return 0
	printerr("FAIL: " + what)
	return 1
