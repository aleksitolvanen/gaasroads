extends Node

# Held here so the textures stay cached for the whole session instead of
# being re-decoded on every scene change.
var cockpit_texture: Texture2D = preload("res://cockpit.png")
var _backdrop_pictures := {}

var selected_level := "res://Levels/nebula_prelude.txt"
var selected_group := 1
var generated_content := ""
var is_endless := false
var endless_params := {}
var gen_params := {}
var elapsed_time := 0.0
var endless_best_dist := 0.0
var controls_seen := false
var custom_idx := [2, 2, 1, 1, 0, 2, 1, 2]
var sfx_enabled := true
# The only mode players get: no key, setting or saved value turns it off. The
# free-steering code in ship.gd stays, and tests reach it through this flag.
var classical_mode := true
# No key turns it on: its column scoring cannot time the long jumps of the
# levels in Levels/ and crashes on nearly all of them. Tests fly with it
# through this flag.
var autopilot := false
# Prefix of the world the menu opens on
var menu_group := "grid"
# Row of that world's list the menu opens on, -1 to open on the list of worlds
var menu_track := -1
var ship_style := 0
# True from the first screen touch until the next key press. The one shared
# check for showing touch controls, touch-sized text and the lighter page.
var touch_active := false
signal touch_active_changed
# Full-screen glow in the six worlds (G, or a button on touch). Until the player
# switches it: on at a computer, off on a touch screen, where it costs speed.
var glow_enabled := true
# The switches the player has changed: "music", "sounds" and "glow" -> on. One
# never changed is missing here and in the save, so it follows its default.
var settings := {}
# The name a run's done mark and best time are saved under: world prefix and
# level id, such as nebula_cadence. Empty for a track with no place in the menu
# (pasted, loaded from a file, custom settings), which records nothing.
var record_key := ""

# Saves made while records were keyed by world number and place in the list,
# for the levels and presets that had names when records took them; the menu no
# longer lists the presets. An id is never given to another
# level, so a record stays with its level when the list is reordered.
const OLD_KEYS := {
	"1_5": "nebula_cadence", "2_5": "solar_perihelion", "3_5": "dark_event_horizon",
	"6_1": "grid_overclock", "7_2": "wreck_breakers_yard", "8_2": "bloom_dandelion_clock",
	"4_0": "gen_sprint", "4_1": "gen_marathon", "4_2": "gen_labyrinth",
	"4_3": "gen_tightrope", "4_4": "gen_gauntlet",
}

# A level's medal times are its par x a step, rounded up to 0.1 s; the steps are
# Trackmania's from a map maker's own run. A level's par is the owner's best time
# on it, "par" in main_menu.gd's GROUPS. A level the owner has not finished takes
# its quickest run x the pace: how much slower than that run the owner plays, the
# middle value over the 27 levels they had finished by Dec 17, 2026.
const MEDAL_PACE := 1.04
const MEDAL_STEPS := [1.06, 1.2, 1.5]  # gold, silver, bronze
const MEDAL_NAMES := ["GOLD", "SILVER", "BRONZE"]
const MEDAL_COLORS := [Color("e2b33c"), Color("b9c3cd"), Color("c27a3e")]
# The par of the level record_key names
var record_par := 0.0

var save_path := "user://completed.cfg"
var _completed: Dictionary = {}
var _best_times: Dictionary = {}

func _ready():
	_load()
	# A phone or tablet starts in touch mode, so the first tap already lands on the menu
	if OS.has_feature("web"):
		start_on_device(bool(JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches")))
	else:
		start_on_device(DisplayServer.is_touchscreen_available())

# What a session starts with on a touch screen or not
func start_on_device(touch: bool):
	touch_active = touch
	glow_enabled = settings.get("glow", not touch)

func set_touch_active(on: bool):
	if touch_active == on:
		return
	touch_active = on
	touch_active_changed.emit()

func is_completed(key: String) -> bool:
	return _completed.get(key, false)

func get_best_time(key: String) -> float:
	return _best_times.get(key, 0.0)

func format_time(t: float) -> String:
	if t <= 0.0:
		return ""
	var mins := int(t) / 60
	var secs := int(t) % 60
	var ms := int(fmod(t, 1.0) * 100)
	return "%d:%02d.%02d" % [mins, secs, ms]

# A GROUPS track's par in seconds
static func par_of(track: Dictionary) -> float:
	return track["par"] if track.has("par") else track["quickest"] * MEDAL_PACE

# Gold, silver and bronze in seconds
static func medal_times(par: float) -> Array:
	# the hair taken off keeps a product that lands on a tenth from rounding past it
	return MEDAL_STEPS.map(func(step): return ceilf(par * step * 10.0 - 0.000001) / 10.0)

# 0 gold, 1 silver, 2 bronze, -1 none. The time counts as format_time shows it,
# cut to hundredths, so a time that reads as the target earns the medal.
static func medal_for(time: float, par: float) -> int:
	if time <= 0.0 or par <= 0.0:
		return -1
	var shown := int(time) * 100 + int(fmod(time, 1.0) * 100)
	var times := medal_times(par)
	for i in times.size():
		if shown <= roundi(times[i] * 100.0):
			return i
	return -1

func encode_share_code(params: Dictionary) -> String:
	# Format: GAAS:length:max_height:tunnel_weight:narrow_weight:gap_weight:tunnel_lane_weight:sharpness:theme:seed
	return "GAAS:%d:%d:%d:%d:%d:%d:%.2f:%d:%d" % [
		params.get("length", 200),
		params.get("max_height", 4),
		params.get("tunnel_weight", 10),
		params.get("narrow_weight", 15),
		params.get("gap_weight", 10),
		params.get("tunnel_lane_weight", 8),
		params.get("sharpness", 0.12),
		params.get("theme", 0),
		params.get("seed", 0),
	]

func decode_share_code(code: String) -> Dictionary:
	var parts := code.strip_edges().split(":")
	if parts.size() < 10 or parts[0] != "GAAS":
		return {}
	# Share codes are pasted clipboard text: clamp every field to the ranges
	# the settings screen offers, or a hostile length hangs the generator.
	return {
		"length": clampi(parts[1].to_int(), 1, 2000),
		"max_height": clampi(parts[2].to_int(), 2, 8),
		"tunnel_weight": clampi(parts[3].to_int(), 0, 50),
		"narrow_weight": clampi(parts[4].to_int(), 0, 50),
		"gap_weight": clampi(parts[5].to_int(), 0, 50),
		"tunnel_lane_weight": clampi(parts[6].to_int(), 0, 50),
		"sharpness": clampf(parts[7].to_float(), 0.01, 0.5),
		"theme": clampi(parts[8].to_int(), 0, LevelGenerator.GROUP_GRAVITY.size() - 1),
		"seed": parts[9].to_int(),
		"min_height": 1,
	}

func save_endless_best(dist: float):
	if dist > endless_best_dist:
		endless_best_dist = dist
		_save()

func mark_completed(key: String):
	_completed[key] = true
	if elapsed_time > 0.0:
		var prev: float = _best_times.get(key, 0.0)
		if prev <= 0.0 or elapsed_time < prev:
			_best_times[key] = elapsed_time
	_save()

func save_controls_seen():
	if not controls_seen:
		controls_seen = true
		_save()

func save_custom_idx():
	_save()

func flip_sounds():
	sfx_enabled = not sfx_enabled
	save_setting("sounds", sfx_enabled)

func flip_glow():
	glow_enabled = not glow_enabled
	save_setting("glow", glow_enabled)

func save_setting(id: String, on: bool):
	settings[id] = on
	_save()

func _save():
	var config := ConfigFile.new()
	for key in _completed:
		config.set_value("completed", key, true)
	for key in _best_times:
		config.set_value("times", key, _best_times[key])
	for i in custom_idx.size():
		config.set_value("custom", str(i), custom_idx[i])
	if endless_best_dist > 0.0:
		config.set_value("endless", "best_dist", endless_best_dist)
	if controls_seen:
		config.set_value("seen", "controls", true)
	for id in settings:
		config.set_value("settings", id, settings[id])
	config.save(save_path)

func _load():
	var config := ConfigFile.new()
	if config.load(save_path) == OK:
		if config.has_section("completed"):
			for key in config.get_section_keys("completed"):
				_completed[key] = true
		if config.has_section("times"):
			for key in config.get_section_keys("times"):
				_best_times[key] = config.get_value("times", key)
		if config.has_section("custom"):
			for i in custom_idx.size():
				if config.has_section_key("custom", str(i)):
					custom_idx[i] = config.get_value("custom", str(i))
		controls_seen = config.get_value("seen", "controls", false)
		if config.has_section("settings"):
			for id in config.get_section_keys("settings"):
				settings[id] = config.get_value("settings", id)
			sfx_enabled = settings.get("sounds", true)
		if config.has_section_key("endless", "best_dist"):
			endless_best_dist = config.get_value("endless", "best_dist")
	# The old keys stay in the file, read by nothing else: a removed level's
	# record is kept, and a newer record under the name is never overwritten.
	for old in OLD_KEYS:
		var key: String = OLD_KEYS[old]
		if _completed.has(old) and not _completed.has(key):
			_completed[key] = true
		if _best_times.has(old) and not _best_times.has(key):
			_best_times[key] = _best_times[old]

# One layer of the menu's background ("sky", "ship", "flame" or "flow"), decoded
# once per session.
func backdrop_picture(part: String) -> Texture2D:
	if not _backdrop_pictures.has(part):
		_backdrop_pictures[part] = load("res://Backdrop/b_%s.png" % part)
	return _backdrop_pictures[part]
