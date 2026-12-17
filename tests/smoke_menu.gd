# Menu smoke test.
#
# Every sub-screen opens and closes, and launching a track loads the game scene
# with the right group and level.
#
# Settings, from the owner's ask: the settings also have music, sounds and glow
# on/off, the bottom-right text names their keys, and only classical mode can be
# played. Each is switched by its row, its key and its touch button, and all of
# them and the status line then show the same state. No letter key leaves
# classical mode and the status line says nothing of modes.
# From a later ask, to take the autopilot away from players if it cannot easily
# be made to fly the levels: no letter key turns it on.
#
# Your own track, from the owner's ask to keep Settings for the game's settings,
# move "your own track" to PROCEDURAL in place of its preset levels, with V and L
# there for pasting and loading, and drop the "Enter: select" line: Settings has
# four rows; PROCEDURAL has the eight track settings, Paste track and Load track
# file; the list of worlds has no key hint; V and L work only while PROCEDURAL is
# the chosen name. From the approved plan: text that is no track starts nothing
# and its row says so, the menu comes back to the row a loaded track was started
# from, and Length ends in Endless, which starts an endless run with the other
# settings and saves its distance on every way out except on autopilot. The
# browser's paste and load are in test_web_touch.py.
#
# Layout, from the owner's ask to rework the first menu, "tighter and clearer" at
# every window size, as the approved plan spells it out: at 156 window sizes no
# two texts overlap and none leaves the window, with each world chosen and
# opened, 12 tracks in a world and the longest status line. All eight names show,
# no text is under its floor in screen points, and the status line is as before
# once a level starts. From the same plan: with reduced motion nothing animates,
# and the names are drawn again only once a resize has rested.
#
# Touch, from the ask to make the menu playable on a phone: with
# GameState.touch_active, tapping a world opens it, tapping a track starts it,
# and music, sound and glow are buttons. No key hint shows. A computer's menu has
# no touch buttons and keeps the hints of its opened pages.
#
# Phone, from the ask "the worlds should fit on the screen on one list and the
# levels listed on the right like desktop version": at 18 phone page sizes, with
# the game's own levels and the longest times, all eight names share the height,
# at most 54 points apart, the chosen world's description heads the right side,
# up to five rows stand in one column and more in two, at most 52 points apart,
# no text overlaps, leaves the window or is under 12 points, and there is no Back
# button and nothing to scroll.
#
# Medals, from the approved medal plan: a row shows a disc in the medal's colour
# before its best time, none slower than bronze or without a time, and the layout
# rules hold with a disc on every row. GET READY shows the level's three targets,
# and a finish that earns a medal shows it with the time.
#
# Upright phone, from the ask "lets make it playable in both direction without
# turning phone physically": at phone pages from 360 x 560 to 412 x 785, with and
# without the Sideways button, the title stands on top, all rows of a world in
# one column and the buttons along the bottom, under the same rules, with names
# at most 62 points apart. So do the
# sideways pictures such a button gives an upright page. A tap on Sideways saves
# the choice. The controls screen there shows no keyboard keys.
#
# Tablet: the menu keeps its Back button and rows 44 points apart, held either
# way. In a touch window too short for its lists that is neither, a square one,
# they scroll by dragging.
#
# Subtitle, from the owner's ask to make the worlds' descriptions shorter: each one,
# with its count of finished tracks, takes one line at every size checked here.
# From a bug: a text too long for one line wraps as soon as the menu opens on its
# world and when a resize takes the room away. It once ran past its column and off
# the side of an upright phone until another world was chosen.
# From a bug: a drag that takes the chosen world out of the list hides its
# description too, and dragging it back brings both. The description once stayed
# behind under another world's name.
# From a bug: the worlds and the rows beside them, dragged past their first one, stay
# there. With a later one chosen they once jumped back down to it.
#
# Coming back, from the owner's ask: the first world is chosen when the game opens, and
# after a level the menu has that level's world open with the level chosen, so Up and
# Down move between its levels with no key before them. Escape then shows the worlds.
# Checked with real key and touch events after leaving by Escape, by the finish gate
# and by the touch pause button, at a computer's size and both ways of holding a phone.
#
# Controls screen, from the ask "should we add initial screen where buttons are
# explained?": the game opens on it until it is closed once, over the menu. At the
# 156 window sizes, at two pixels per point and at phone sizes held both ways no
# two of its texts overlap or leave the window, and none is under 12 points. Space,
# Enter, Esc and Q close it, as does a finger lifting; the same press opens no world,
# and M still switches the music. Closing saves that it was seen. Settings has a
# first row that opens it again and Esc then returns to Settings.
#
# Run:  godot --headless --path . -s tests/smoke_menu.gd
# Pass: "MENU SMOKE OK". Uses a throwaway save file, never completed.cfg.
extends SceneTree

const TEST_SAVE := "user://smoke_menu_completed.cfg"
const WIDTHS := [360, 480, 640, 800, 960, 1152, 1280, 1366, 1536, 1920, 2560, 3840]
const HEIGHTS := [300, 360, 420, 480, 540, 600, 648, 720, 800, 900, 1080, 1440, 2160]
# Smallest size of each kind of text, in screen points
const FLOORS := {"title": 26, "chosen name": 20, "name": 15, "row": 14, "note": 12, "status": 11}
const MAX_REPORTED := 12
# Page sizes in points of phones held sideways. An "upright" one is the picture a
# phone held upright draws, between its browser's bars.
const PHONE_PAGES := [[664, 390], [750, 340], [739, 430], [814, 380], [629, 375], [712, 327], [553, 375], [667, 331], [844, 390],
		[839, 412], [863, 360], [863, 308], [915, 412], [660, 360], [780, 360], [780, 280], [658, 320], [460, 320]]
# The on/off rows of the settings in order, with the key and the touch button of each
const UPRIGHT_PAGES := [[360, 560], [360, 640], [375, 553], [375, 667], [390, 664], [390, 844], [412, 785]]
# The sideways pictures of upright pages, where the button offers to go back
const TURNED_PAGES := [[560, 360], [553, 375], [640, 360], [664, 390], [785, 412]]
const SWITCHES := [["Music", KEY_M, "music"], ["Sounds", KEY_N, "sound"], ["Glow", KEY_G, "glow"]]
# With its count it needs two lines in most windows and one at 640 x 300
const OWN_ROWS := ["Length", "Max Height", "Tunnels", "Narrow", "Theme", "Gaps", "Lane Tunnels", "Sharpness",
		"Paste track", "Load track file"]
# A share code as C copies it: 300 rows, Solar Burn's theme
const SHARE_CODE := "GAAS:300:4:10:15:10:8:0.10:2:777"
const LONG_SUB := "riding the datastream - narrow lanes, pixel-perfect jumps"

var _font: Font = ThemeDB.fallback_font
var _failures: Array[String] = []
var _failed_states := 0

func _initialize():
	_run()

func _run():
	await process_frame
	var gs = root.get_node("GameState")
	gs.save_path = TEST_SAVE
	gs.controls_seen = true  # the controls screen has its own checks, in _check_controls
	_fill_save(gs, load("res://Scripts/main_menu.gd").GROUPS)
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	while not current_scene is Control:
		await process_frame
	var menu = current_scene

	_check(menu._home_names.size() == menu.GROUPS.size(), "one home entry per group")
	_check(_chosen_world() == "DARK MATTER" and _chosen_row() == "", "the game opens on the worlds with Dark Matter chosen, not %s" % _chosen_world())
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	var settings := _world(menu, "custom")
	for g in menu.GROUPS.size():
		menu._open_group(g)
		_check(menu._sub_labels.size() > 0, "rows for group %d" % g)
		menu._close_sub()
	menu._open_group(settings)
	_check(_row_names(menu) == ["Controls", "Music", "Sounds", "Glow"], "the settings are the game's own, not %s" % [_row_names(menu)])
	menu._close_sub()
	menu._open_group(_world(menu, "gen"))
	_check(_row_names(menu) == OWN_ROWS, "PROCEDURAL holds your own track, not %s" % [_row_names(menu)])
	menu._close_sub()

	await _check_settings(menu, settings)
	if current_scene != menu:
		return
	await _check_medals(menu)
	await _check_hints(menu)
	await _check_length_keys(menu)
	await _check_motion(menu)
	await _check_resize_wait(menu)
	await _check_layout(menu)
	await _check_touch(menu)
	await _check_controls(gs)
	menu = current_scene

	root.size = Vector2i(1280, 720)
	menu._open_group(_world(menu, "nebula"))
	menu._track = 1
	menu._start_game()
	while not current_scene is Node3D:
		await process_frame
	_check(gs.selected_group == 1, "nebula group expected, got %d" % gs.selected_group)
	_check(gs.selected_level == "res://Levels/nebula_refrain.txt", "wrong level: %s" % gs.selected_level)
	_check(gs.record_key == "nebula_refrain", "the run is saved under its level's name, not %s" % gs.record_key)
	var status: Label = root.get_node("StatusOverlay")._label
	_check(status.get_theme_font_size("font_size") == 11 and status.autowrap_mode == TextServer.AUTOWRAP_OFF,
			"the status line in a level is 11 px on one line")

	await _press(KEY_ESCAPE)
	await _menu_opens(1.0)
	await _press(KEY_ESCAPE)
	await _check_return_by_keys(Vector2i(1280, 720), 1.0, false)
	await _check_return_by_keys(Vector2i(1280, 720), 1.0, true)
	await _check_return_by_keys(Vector2i(844, 390) * 3, 3.0, false)
	await _check_return_by_keys(Vector2i(390, 844) * 3, 3.0, false)
	await _check_return_by_touch()
	await _check_medals_in_level()
	await _check_paste_and_load()
	await _check_endless()

	await _check_long_subtitle(Vector2i(1280, 720))
	await _check_long_subtitle(Vector2i(360, 640))
	menu = current_scene
	root.size = Vector2i(640, 300)
	await process_frame
	await process_frame
	_check(menu._sub.get_line_count() == 1, "at 640 x 300 the long subtitle has room for one line")
	root.size = Vector2i(360, 640)
	await process_frame
	await process_frame
	_check(menu._sub.get_line_count() == 2, "a long subtitle wraps when the window gets too narrow for one line")

	DirAccess.remove_absolute(TEST_SAVE)
	if _failures.is_empty():
		print("MENU SMOKE OK")
		quit(0)
		return
	for failure in _failures.slice(0, MAX_REPORTED):
		printerr("FAIL: " + failure)
	printerr("MENU SMOKE FAILED: %d failures, %d window states" % [_failures.size(), _failed_states])
	quit(1)

func _world(menu, prefix: String) -> int:
	return menu.groups.find_custom(func(info): return info["prefix"] == prefix)

func _chosen_world() -> String:
	return current_scene._home_names[current_scene._sel].text

# The level marked on screen as the one Enter starts, or "" while the worlds are active
func _chosen_row() -> String:
	for label in current_scene._sub_labels:
		if label.is_visible_in_tree() and label.text.begins_with("> "):
			return label.text.trim_prefix("> ")
	return ""

func _menu_opens(ratio: float):
	while not current_scene is Control:
		await process_frame
	current_scene.pixel_ratio = ratio
	current_scene._layout()
	await process_frame

# From the list of worlds into Solar Burn's second level, out of it, and back to the worlds
func _check_return_by_keys(size: Vector2i, ratio: float, finish: bool):
	root.size = size
	await _menu_opens(ratio)
	for i in current_scene.groups.size():
		if _chosen_world() == "SOLAR BURN":
			break
		await _press(KEY_DOWN)
	for key in [KEY_ENTER, KEY_DOWN, KEY_ENTER]:
		await _press(key)
	while not current_scene is Node3D:
		await process_frame
	_check(root.get_node("GameState").selected_level == "res://Levels/solar_skip_entry.txt", "the keys start Skip Entry")
	if finish:
		while not current_scene._level_ready:
			await process_frame
		# Just past the finish line, which is 5 m past the last row
		current_scene._ship.global_position.z = current_scene._level_end_z - 5.5
	else:
		await _press(KEY_ESCAPE)
	await _menu_opens(ratio)
	await _check_back_on("SOLAR BURN", ["Aphelion", "Skip Entry", "Transit"], "THE GRAVEYARD",
			"after %s at %d x %d" % ["the finish" if finish else "Escape", size.x, size.y])

# A tap on a world and then on a track starts that track; the pause button leaves it
func _check_return_by_touch():
	var gs = root.get_node("GameState")
	var controls = root.get_node("TouchControls")
	controls.scale_override = 3.0
	gs.set_touch_active(true)
	root.size = Vector2i(844, 390) * 3
	await _menu_opens(3.0)
	var menu = current_scene
	var grid := _world(menu, "grid")
	await _tap(menu, menu._name_bands[grid].get_center())
	_check(menu._screen == menu.SCREEN_TRACKS and menu._sel == grid, "a tap on a world opens it on a phone")
	await _tap(menu, menu._sub_labels[1].get_global_rect().get_center())
	while not current_scene is Node3D:
		await process_frame
	_check(gs.selected_level == "res://Levels/grid_crosstalk.txt", "a tap on a track starts it: %s" % gs.selected_level)
	await process_frame
	for button in ["pause", "menu"]:
		var at: Vector2 = controls.buttons()[button].rect.get_center()
		for pressed in [true, false]:
			Input.parse_input_event(_event(0, pressed, at))
			await process_frame
	await _menu_opens(3.0)
	_check(gs.touch_active, "the menu is in touch mode after the pause button")
	await _check_back_on("THE GRID", ["Bootstrap", "Overclock", "Bitstream"], "SOLAR BURN", "after the pause button")
	controls.scale_override = 0.0

# The menu as it stands after the second of a world's levels, before any key;
# levels are that world's first three
func _check_back_on(world: String, levels: Array, next_world: String, when: String):
	_check(_chosen_world() == world and _chosen_row() == levels[1],
			"%s the menu is on %s, %s, not %s, '%s'" % [when, world, levels[1], _chosen_world(), _chosen_row()])
	await _press(KEY_DOWN)
	_check(_chosen_row() == levels[2], "%s Down chooses %s, not '%s'" % [when, levels[2], _chosen_row()])
	await _press(KEY_UP)
	await _press(KEY_UP)
	_check(_chosen_row() == levels[0], "%s Up chooses %s, not '%s'" % [when, levels[0], _chosen_row()])
	await _press(KEY_ESCAPE)
	_check(_chosen_world() == world and _chosen_row() == "", "%s Escape shows the worlds with %s chosen" % [when, world])
	await _press(KEY_DOWN)
	_check(_chosen_world() == next_world, "%s and Escape, Down chooses %s, not %s" % [when, next_world, _chosen_world()])

# The menu as it opens with The Grid chosen, before any key or touch, with a long
# text under that world
func _check_long_subtitle(size: Vector2i):
	root.size = size
	var menu = load("res://Scenes/MainMenu.tscn").instantiate()
	menu.groups[_world(menu, "grid")]["sub"] = LONG_SUB
	current_scene.free()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	_check(menu._sub.get_line_count() == 2, "a long subtitle takes two lines when the menu opens on it at %d x %d, not %d"
			% [size.x, size.y, menu._sub.get_line_count()])
	_check_state(menu, size, 1, "opened on a long subtitle", "")

func _check(ok: bool, what: String):
	if not ok:
		_failures.append(what)

# Every track finished with a time and an endless best: the longest subtitles
# and a value on every row
func _fill_save(gs, groups: Array):
	gs.elapsed_time = 754.32
	for info in groups:
		for track in info["tracks"]:
			gs.mark_completed("%s_%s" % [info["prefix"], track["id"]])
	gs.elapsed_time = 0.0
	gs.save_endless_best(12345.0)

func _wait(seconds: float):
	await create_timer(seconds).timeout

func _press(key: Key):
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await process_frame

func _is_on(i: int) -> bool:
	var gs = root.get_node("GameState")
	return [root.get_node("Music").enabled, gs.sfx_enabled, gs.glow_enabled][i]

# The row, the status line and the touch button of one setting against its state
func _check_shown(menu, i: int, on: bool, after: String):
	var name: String = SWITCHES[i][0]
	_check(_is_on(i) == on, "%s is %s after %s" % [name, "on" if on else "off", after])
	_check(menu._sub_labels[i + 1].text.trim_prefix("> ") == name and menu._values[i + 1].text == ("On" if on else "Off"),
			"the settings row says '%s' '%s' after %s" % [menu._sub_labels[i + 1].text, menu._values[i + 1].text, after])
	var status: String = root.get_node("StatusOverlay")._label.text
	var part := "%s (%s): %s" % [name, OS.get_keycode_string(SWITCHES[i][1]), "ON" if on else "OFF"]
	_check(part in status, "the status line must say '%s' after %s, says '%s'" % [part, after, status])
	var button: Label = menu._buttons[SWITCHES[i][2]]
	if button.visible:
		_check(button.text.ends_with(" on" if on else " off"), "the %s button says '%s' after %s" % [name, button.text, after])

func _row_names(menu) -> Array:
	return menu._sub_labels.map(func(label): return label.text.trim_prefix("> "))

# The Grid's first five rows: a gold, a silver, a bronze, too slow, and no time
func _check_medals(menu):
	var gs = root.get_node("GameState")
	var kept: Dictionary = gs._best_times.duplicate()
	var grid := _world(menu, "grid")
	var tracks: Array = menu.groups[grid]["tracks"]
	for i in 4:
		var times: Array = gs.medal_times(gs.par_of(tracks[i]))
		gs._best_times["grid_" + tracks[i]["id"]] = times[i] if i < 3 else times[2] + 1.0
	gs._best_times.erase("grid_" + tracks[4]["id"])
	menu._open_group(grid)
	await process_frame
	var shown: Array = menu._discs.map(func(disc): return disc.color if disc.visible else null)
	_check(shown == [Color("e2b33c"), Color("b9c3cd"), Color("c27a3e"), null, null],
			"the discs beside The Grid's times are %s" % [shown])
	menu._close_sub()
	gs._best_times = kept

# Bootstrap, whose targets are 0:20.8, 0:23.6 and 0:29.5, finished in 20 s
func _check_medals_in_level():
	var menu = current_scene
	menu._open_group(_world(menu, "grid"))
	menu._track = 0
	menu._start_game()
	while not current_scene is Node3D:
		await process_frame
	var game = current_scene
	var targets: Array = game._targets.get_children().map(func(target): return target.get_child(1).text)
	_check(game._targets.visible and targets == ["0:20.8", "0:23.6", "0:29.5"],
			"under GET READY stand %s" % [targets])
	while not game._level_ready:
		await process_frame
	_check(not game._targets.visible, "the targets leave with GET READY")
	root.get_node("GameState").elapsed_time = 20.0
	game._ship.global_position.z = game._level_end_z - 5.5
	while not game._finishing:
		await process_frame
	var won: Array = [] if game._finish_medal == null else game._finish_medal.find_children("*", "Label", false, false) \
			.map(func(label): return label.text)
	_check(won.size() == 2 and won[0] == "GOLD" and won[1].begins_with("0:20."), "the finish shows %s" % [won])
	await _menu_opens(1.0)
	await _press(KEY_ESCAPE)

# No line under the list of worlds; each opened page says its own keys
func _check_hints(menu):
	menu._sel = _world(menu, "gen")
	menu._update_home()
	_check(menu._hint.text == "", "the list of worlds shows no key hint, not '%s'" % menu._hint.text)
	menu._open_group(_world(menu, "gen"))
	for row in [[0, "A/D or Z/X: adjust   |   Enter: launch   |   Esc: back", "300"],
			[8, "Enter: paste and launch   |   Esc: back", "V"], [9, "Enter: choose a file   |   Esc: back", "L"]]:
		menu._track = row[0]
		menu._place()
		_check(menu._hint.text == row[1], "%s: the hint reads '%s'" % [OWN_ROWS[row[0]], menu._hint.text])
		if row[0] > 0:
			_check(menu._values[row[0]].text == row[2], "%s shows its key, not '%s'" % [OWN_ROWS[row[0]], menu._values[row[0]].text])
	menu._close_sub()
	menu._open_group(_world(menu, "custom"))
	_check(menu._hint.text == "A/D or Enter: switch   |   Esc: back", "the settings' hint reads '%s'" % menu._hint.text)
	menu._close_sub()

func _check_length_keys(menu):
	menu._open_group(_world(menu, "gen"))
	var length: String = menu._values[0].text
	await _press(KEY_RIGHT)
	_check(menu._sub_labels[0].text == "> Length" and menu._values[0].text != length, "Right changes your own track's length")
	await _press(KEY_LEFT)
	_check(menu._values[0].text == length, "Left changes it back")
	menu._close_sub()

func _load_dialog() -> FileDialog:
	for child in current_scene.get_children():
		if child is FileDialog and not child.is_queued_for_deletion():
			return child
	return null

func _pick(path: String):
	var dialog := _load_dialog()
	dialog.file_selected.emit(path)
	dialog.free()

func _leave_level():
	await _press(KEY_ESCAPE)
	await _menu_opens(1.0)

# The checks that follow need the menu, so a track that starts ends the run
func _stayed(menu, after: String) -> bool:
	if current_scene == menu:
		return true
	printerr("FAIL: %s started a track" % after)
	quit(1)
	return false

# A headless run has an empty clipboard, which is the "nothing copied" case
func _check_paste_and_load():
	var gs = root.get_node("GameState")
	root.size = Vector2i(1280, 720)
	await _menu_opens(1.0)
	var menu = current_scene
	menu._close_sub()
	menu._sel = _world(menu, "grid")
	menu._update_home()
	await _press(KEY_L)
	_check(_load_dialog() == null, "L opens nothing while THE GRID is the chosen name")
	await _press(KEY_V)
	menu._sel = _world(menu, "gen")
	menu._update_home()
	_check(_row_names(menu) == OWN_ROWS, "V did nothing while THE GRID was chosen: %s" % [_row_names(menu)])

	await _press(KEY_V)
	if not _stayed(menu, "V with nothing copied"):
		return
	_check(menu._sub_labels[8].text == "No track copied",
			"V with nothing copied says so, not '%s'" % menu._sub_labels[8].text)
	await _press(KEY_L)
	_pick("res://project.godot")
	await process_frame
	if not _stayed(menu, "a file that is no track"):
		return
	_check(menu._sub_labels[9].text == "Not a track file",
			"a file that is no track says so, not '%s'" % menu._sub_labels[9].text)

	var share := "user://smoke_menu_share.txt"
	var file := FileAccess.open(share, FileAccess.WRITE)
	file.store_string(SHARE_CODE + "\n")
	file.close()
	# A share code, a level's own rows, and the latter with Windows line ends
	var rows := FileAccess.get_file_as_string("res://Levels/nebula_prelude.txt").replace("\r", "")
	var windows := "user://smoke_menu_rows.txt"
	file = FileAccess.open(windows, FileAccess.WRITE)
	file.store_string(rows.replace("\n", "\r\n"))
	file.close()
	for case in [[share, 2], [windows, 1]]:
		await _press(KEY_L)
		_pick(case[0])
		while not current_scene is Node3D:
			await process_frame
		_check(gs.selected_group == case[1] and gs.record_key == "" and not gs.is_endless,
				"%s plays in theme %d with no record, not theme %d '%s'" % [case[0], case[1], gs.selected_group, gs.record_key])
		if case[0] == share:
			_check(gs.gen_params.get("seed") == 777, "the share code's own track plays")
		else:
			_check(gs.generated_content.replace("\r", "") == rows.strip_edges(false, true), "the file's own rows play")
		await _leave_level()
		menu = current_scene
		_check(_chosen_world() == "PROCEDURAL" and _chosen_row() == "Load track file",
				"after a loaded track the menu is on its row, not %s '%s'" % [_chosen_world(), _chosen_row()])
		DirAccess.remove_absolute(case[0])
	menu._close_sub()

# Flies the run to `dist` metres and leaves it by `way`; returns the saved best
func _endless_run(way: String, dist: float) -> float:
	var gs = root.get_node("GameState")
	var menu = current_scene
	menu._open_group(_world(menu, "gen"))
	await _press(KEY_ENTER)
	while not current_scene is Node3D:
		await process_frame
	while not current_scene._level_ready:
		await process_frame
	current_scene._ship.frozen = true
	current_scene._ship.position.z = -dist
	match way:
		"Escape":
			await _press(KEY_ESCAPE)
		"Q":
			var event := InputEventKey.new()
			event.physical_keycode = KEY_Q
			event.pressed = true
			Input.parse_input_event(event)
			await _menu_opens(1.0)
			event = event.duplicate()
			event.pressed = false
			Input.parse_input_event(event)
		_:
			var controls = root.get_node("TouchControls")
			gs.set_touch_active(true)
			await process_frame
			for button in ["pause", way]:
				var at: Vector2 = controls.buttons()[button].rect.get_center()
				for pressed in [true, false]:
					Input.parse_input_event(_event(0, pressed, at))
					await process_frame
			if way == "restart":
				while not (current_scene is Node3D and current_scene._level_ready):
					await process_frame
				await _press(KEY_ESCAPE)  # a key also puts the touch version away
	await _menu_opens(1.0)
	gs.set_touch_active(false)  # only now: the level left behind still listens until it is freed
	await process_frame
	var saved = load("res://Scripts/game_state.gd").new()
	saved.save_path = TEST_SAVE
	saved._load()
	var best: float = saved.endless_best_dist
	saved.free()
	return best

func _check_endless():
	var gs = root.get_node("GameState")
	root.size = Vector2i(1280, 720)
	await _menu_opens(1.0)
	current_scene._close_sub()
	var kept: Array = gs.custom_idx.duplicate()
	gs.custom_idx[0] = 6  # the seventh Length
	gs.custom_idx[4] = 5  # the sixth Theme, The Bloom's number 6
	current_scene._open_group(_world(current_scene, "gen"))
	_check(current_scene._values[0].text == "Endless", "the last Length is Endless, not '%s'" % current_scene._values[0].text)
	await _press(KEY_RIGHT)
	_check(current_scene._values[0].text == "100", "after Endless, Length starts over")
	await _press(KEY_LEFT)
	current_scene._close_sub()

	gs.endless_best_dist = 0.0
	var far := 100.0
	for way in ["Escape", "Q", "menu", "restart"]:
		var best: float = await _endless_run(way, far)
		_check(absf(best - far) < 1.0, "leaving an endless run by %s saves its %d m, not %d m" % [way, far, best])
		_check(gs.is_endless and gs.selected_group == 6 and gs.endless_params.get("theme") == 6,
				"Endless runs with the other settings, theme %d" % gs.selected_group)
		current_scene._close_sub()
		far += 100.0
	gs.autopilot = true
	var after: float = await _endless_run("Escape", 5000.0)
	gs.autopilot = false
	_check(absf(after - (far - 100.0)) < 1.0, "an autopilot run saves nothing, the best became %d m" % after)
	current_scene._close_sub()
	gs.custom_idx.assign(kept)
	gs.menu_group = "grid"  # the checks after these open on The Grid

func _check_settings(menu, settings: int):
	var gs = root.get_node("GameState")
	menu._open_group(settings)
	await _press(KEY_DOWN)  # past the Controls row, which has its own checks
	for i in SWITCHES.size():
		for key in [KEY_RIGHT, KEY_LEFT, KEY_ENTER, SWITCHES[i][1]]:
			var was := _is_on(i)
			await _press(key)
			if current_scene != menu:
				printerr("FAIL: %s on the %s row left the settings" % [OS.get_keycode_string(key), SWITCHES[i][0]])
				quit(1)
				return
			_check_shown(menu, i, not was, "%s on its row" % OS.get_keycode_string(key))
		await _press(KEY_DOWN)

	menu._track = 1  # off the Controls row, which D would open
	menu._place()
	var ship: int = gs.ship_style
	for key in range(KEY_A, KEY_Z + 1):
		# Q goes back to the worlds, where letters choose and open other worlds
		if key != KEY_Q:
			await _press(key)
			_check(gs.classical_mode, "%s turns classical mode off" % OS.get_keycode_string(key))
			gs.classical_mode = true
			_check(not gs.autopilot, "%s turns the autopilot on" % OS.get_keycode_string(key))
			gs.autopilot = false
	var status: String = root.get_node("StatusOverlay")._label.text
	_check(not status.contains("Mode") and not status.contains("Classical"), "the status line still names a mode: '%s'" % status)
	gs.ship_style = ship
	for i in SWITCHES.size():
		if not _is_on(i):
			await _press(SWITCHES[i][1])
	menu._close_sub()

func _check_motion(menu):
	var was: bool = menu.reduce_motion
	menu.reduce_motion = true
	var before: int = menu._sel
	await _press(KEY_DOWN)
	_check(menu._sel == (before + 1) % menu.GROUPS.size(), "Down chooses the next world")
	var name_node = menu._home_names[menu._sel]
	var size_at_once: float = name_node.drawn_px
	var time_at_once = name_node._mat.get_shader_parameter("t")
	await _wait(0.3)
	_check(name_node.drawn_px == size_at_once, "with reduced motion the chosen name grows at once")
	_check(name_node._mat.get_shader_parameter("t") == time_at_once, "with reduced motion the effect holds still")
	menu.reduce_motion = false
	await _press(KEY_UP)
	await _wait(0.3)
	var moving = menu._home_names[menu._sel]
	var still = menu._home_names[(menu._sel + 1) % menu.GROUPS.size()]
	var moving_t = moving._mat.get_shader_parameter("t")
	var still_t = still._mat.get_shader_parameter("t")
	await _wait(0.2)
	_check(moving._mat.get_shader_parameter("t") != moving_t, "the chosen name moves")
	_check(still._mat.get_shader_parameter("t") == still_t, "the other names keep still")
	menu.reduce_motion = was
	await _check_backdrop_motion(menu)

# From the plan "the menu background moves slowly, and holds still with reduced
# motion": the sky's clock, the ship and the engine light stay put with reduced
# motion, and all of them move without it.
func _check_backdrop_motion(menu):
	var back = menu._backdrop
	var seen := func() -> Array:
		return [back._mat.get_shader_parameter("clock"), back._ship.position, back._ship.rotation, back._flame.modulate, back._sky.position]
	menu.reduce_motion = true
	await _wait(0.2)
	var held: Array = seen.call()
	await _wait(0.5)
	_check(seen.call() == held, "with reduced motion the background holds still")
	menu.reduce_motion = false
	await _wait(0.2)
	var moving: Array = seen.call()
	await _wait(0.5)
	var later: Array = seen.call()
	for i in moving.size():
		_check(later[i] != moving[i], "the background moves: part %d" % i)
	# From the owner's ask to use only the blue black hole with the ship close to the camera
	for layer in [back._sky, back._ship, back._flame]:
		var picture: String = layer.texture.resource_path
		_check(picture.begins_with("res://Backdrop/b_"), "the menu shows the blue black hole, not %s" % picture)

func _event(index: int, pressed: bool, at: Vector2) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = at
	return event

func _tap(menu, at: Vector2):
	menu._input(_event(0, true, at))
	await process_frame
	menu._input(_event(0, false, at))
	await process_frame

# A finger down at `at`, moved by `by` in steps, then lifted
func _drag(menu, at: Vector2, by: Vector2):
	menu._input(_event(0, true, at))
	var pos := at
	for i in 10:
		var move := InputEventScreenDrag.new()
		move.index = 0
		move.relative = by / 10.0
		pos += move.relative
		move.position = pos
		menu._input(move)
		await process_frame
	menu._input(_event(0, false, pos))
	await process_frame

# The world a player reads the description as: the name right above it, or "" while
# no description shows
func _described_world(menu) -> String:
	if not menu._sub.is_visible_in_tree():
		return ""
	var above := ""
	var foot := -INF
	for name_node in menu._home_names:
		var y: float = name_node.global_position.y
		if name_node.is_visible_in_tree() and y > foot and y < menu._sub.global_position.y:
			above = name_node.text
			foot = y
	return above

# With `world` chosen and in view, a drag by `away` takes it out of the list
func _check_description_scrolls(menu, world: String, away: Vector2):
	_check(_chosen_world() == world and _described_world(menu) == world,
			"%s is chosen with its description under it, not under '%s'" % [world, _described_world(menu)])
	await _drag(menu, menu._name_bands[menu._names_top].get_center(), away)
	_check(not menu._home_names[menu._sel].is_visible_in_tree(), "the drag takes %s out of the list" % world)
	_check(_described_world(menu) == "", "with %s out of the list its description shows under %s" % [world, _described_world(menu)])
	await _drag(menu, menu._name_bands[menu._names_top].get_center(), -away)
	_check(_described_world(menu) == world, "dragged back, %s has its description under it, not '%s'" % [world, _described_world(menu)])

# The text of the topmost of a list's names or rows on screen
func _first_shown(list: Array) -> String:
	for entry in list:
		if entry.is_visible_in_tree():
			return entry.text
	return ""

func _check_touch(menu):
	var gs = root.get_node("GameState")
	var music = root.get_node("Music")
	var sm = root.get_node("ScreenMode")
	gs.set_touch_active(false)
	menu.pixel_ratio = 1.0
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	menu._open_group(0)
	_check(menu._hint.text != "", "a computer's menu keeps the key hint of an opened world")
	menu._close_sub()
	_check(not menu._buttons["music"].visible and not menu._buttons["back"].visible, "a computer's menu has no touch buttons")

	gs.set_touch_active(true)
	await process_frame
	var long_lists: Array = menu.groups
	menu.groups = menu.GROUPS.duplicate(true)  # the game's own lists again, not 12 tracks a world
	_fill_save(gs, menu.groups)
	# Each phone page twice: with the Fullscreen button, as on Android, and with
	# the home-screen line instead, as on an iPhone
	for can_full in [true, false]:
		sm.can_full = can_full
		sm.browser = true
		for page in PHONE_PAGES:
			for ratio in [1.5, 3.0]:
				if ratio == 3.0 and page != [750, 340]:
					continue
				menu.pixel_ratio = ratio
				await _check_size(menu, Vector2i(Vector2(page[0], page[1]) * ratio), ratio)
				_check(menu._fit.phone, "%s is a phone page" % [page])
				_check(menu._buttons["screen"].visible == false or can_full, "no screen button where the browser cannot do it")
	for can_full in [true, false]:
		sm.can_full = can_full
		sm.browser = true
		for offered in [true, false]:
			sm.upright_page = offered
			for page in UPRIGHT_PAGES:
				menu.pixel_ratio = 3.0 if page == [390, 664] else 1.5
				await _check_size(menu, Vector2i(Vector2(page[0], page[1]) * menu.pixel_ratio), menu.pixel_ratio)
				_check(menu._fit.phone, "%s is a phone page" % [page])
				_check(menu._buttons["turn"].visible == offered, "%s: the Sideways button shows only where it is offered" % [page])
		sm.upright_page = true
		sm.turned = true
		for page in TURNED_PAGES:
			menu.pixel_ratio = 1.5
			await _check_size(menu, Vector2i(Vector2(page[0], page[1]) * 1.5), 1.5)
			_check(menu._buttons["turn"].visible and menu._buttons["turn"].text == "Upright", "%s: a turned picture offers Upright" % [page])
		sm.turned = false
		sm.upright_page = false
	sm.can_full = false
	sm.browser = false
	menu.pixel_ratio = 1.0
	for size in [Vector2i(1024, 768), Vector2i(1180, 820), Vector2i(768, 1024), Vector2i(820, 1180)]:
		await _check_size(menu, size, 1)
		_check(not menu._fit.phone, "a tablet at %s keeps its menu" % size)

	await _check_tablet_taps(menu)
	await _check_phone_taps(menu)
	await _check_turn_tap(menu)
	menu.groups = long_lists
	await _check_scrolling(menu)
	menu.pixel_ratio = 1.0
	gs.set_touch_active(false)
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame

func _resize(menu, size: Vector2i, ratio: float):
	menu.pixel_ratio = ratio
	root.size = size
	menu._layout()
	await process_frame
	await process_frame

# On a tablet Back appears once a world is open, and music, sound and glow are buttons
func _check_tablet_taps(menu):
	var gs = root.get_node("GameState")
	var music = root.get_node("Music")
	await _resize(menu, Vector2i(1024, 768), 1.0)
	menu._sel = 0
	menu._update_home()
	menu._close_sub()
	await process_frame  # the list opens room under the chosen name
	var buttons: Dictionary = menu._buttons
	var second := _world(menu, "nebula")
	await _tap(menu, menu._name_bands[second].get_center())
	_check(menu._screen == menu.SCREEN_TRACKS and menu._sel == second, "a tap on a world opens it on a tablet")
	await _tap(menu, buttons["back"].get_global_rect().get_center())
	_check(menu._screen == menu.SCREEN_HOME, "Back closes the world")
	var was_music: bool = music.enabled
	var was_sound: bool = gs.sfx_enabled
	await _tap(menu, buttons["music"].get_global_rect().get_center())
	_check(music.enabled != was_music, "the music button toggles music")
	await _tap(menu, buttons["sound"].get_global_rect().get_center())
	_check(gs.sfx_enabled != was_sound, "the sound button toggles sounds")
	# Glow is off on a touch screen until its button turns it on, and the button says which
	var was_glow: bool = gs.glow_enabled
	await _tap(menu, buttons["glow"].get_global_rect().get_center())
	_check(gs.glow_enabled != was_glow, "the glow button toggles glow")
	_check(buttons["glow"].text == ("Glow on" if gs.glow_enabled else "Glow off"), "the glow button names its state")
	gs.glow_enabled = was_glow
	music.enabled = was_music
	music._player.stream_paused = not was_music
	gs.sfx_enabled = was_sound
	# After Back the rows stand beside the worlds and still take a tap
	menu._open_group(_world(menu, "gen"))
	await process_frame
	_check(buttons["start"].visible, "Start shows with your own track")
	menu._close_sub()
	menu._open_group(menu.groups.size() - 1)
	await process_frame
	_check(not buttons["start"].visible, "the settings have nothing to start")
	menu._close_sub()
	var music_on := _is_on(0)
	await _tap(menu, menu._sub_labels[1].get_global_rect().get_center())
	_check_shown(menu, 0, not music_on, "a tap on its row beside the worlds")
	music.toggle()

# On a phone nothing scrolls and the rows of the settings and of your own track
# take a tap each
func _check_phone_taps(menu):
	var gs = root.get_node("GameState")
	await _resize(menu, Vector2i(750, 340) * 3, 3.0)
	menu._open_group(0)
	await process_frame
	var name_at: float = menu._home_names[0].position.y
	var row_at: float = menu._sub_labels[0].position.y
	await _drag(menu, menu._name_bands[4].get_center(), Vector2(0, -menu._name_bands[0].size.y * 3))
	await _drag(menu, menu._sub_labels[2].get_global_rect().get_center(), Vector2(0, -menu._name_bands[0].size.y * 3))
	_check(menu._home_names[0].position.y == name_at and menu._sub_labels[0].position.y == row_at and menu._sel == 0,
			"a drag on a phone scrolls and chooses nothing")
	_check(current_scene == menu, "a drag on a phone starts nothing")
	await _tap(menu, menu._name_bands[menu.groups.size() - 1].get_center())
	_check(menu._screen == menu.SCREEN_SETTINGS, "a tap on Settings shows its rows")
	for i in SWITCHES.size():
		var on := _is_on(i)
		await _tap(menu, menu._sub_labels[i + 1].get_global_rect().get_center())
		_check_shown(menu, i, not on, "a tap on its row")
		await _tap(menu, menu._sub_labels[i + 1].get_global_rect().get_center())
		_check_shown(menu, i, on, "a second tap on its row")
	await _tap(menu, menu._name_bands[_world(menu, "gen")].get_center())
	for row in [0, 7]:  # Length and Sharpness, one in each column
		var before: int = menu._cidx(row)
		await _tap(menu, menu._sub_labels[row].get_global_rect().get_center())
		_check(menu._cidx(row) != before and menu._screen == menu.SCREEN_OWN, "a tap on your own track's row %d changes it" % row)
		gs.custom_idx[row] = before
	await _tap(menu, menu._sub_labels[8].get_global_rect().get_center())
	_check(menu._sub_labels[8].text == "No track copied", "a tap on Paste with nothing copied says so, not '%s'" % menu._sub_labels[8].text)
	_check(menu._buttons["start"].visible, "Start shows with your own track")

func _check_turn_tap(menu):
	var gs = root.get_node("GameState")
	var sm = root.get_node("ScreenMode")
	await _resize(menu, Vector2i(390, 664) * 3, 3.0)
	sm.upright_page = true
	menu._layout()
	await process_frame
	for wanted in [true, false]:
		await _tap(menu, menu._buttons["turn"].get_global_rect().get_center())
		_check(gs.settings.get("sideways") == wanted, "a tap on Sideways saves %s, not %s" % [wanted, gs.settings.get("sideways")])
	gs.settings.erase("sideways")
	sm.upright_page = false

# Where lists still scroll, a finger drags them and taps nothing
func _check_scrolling(menu):
	await _resize(menu, Vector2i(360, 360) * 3, 3.0)
	menu._sel = _world(menu, "grid")
	menu._update_home()
	menu._close_sub()
	_check(not menu._fit.phone and menu._fit.shown < menu.groups.size(), "the worlds need scrolling at 360 x 360")
	var top: int = menu._names_top
	await _drag(menu, menu._name_bands[top].get_center(), Vector2(0, -menu._names_step * 1.2))
	_check(menu._names_top == top + 1 and menu._screen == menu.SCREEN_HOME, "dragging up moves the world list one row")
	await _drag(menu, menu._name_bands[menu._names_top].get_center(), Vector2(0, menu._names_step * 1.2))
	_check(menu._names_top == top, "dragging down moves it back")
	var two_rows := Vector2(0, menu._names_step * 2.3)
	await _check_description_scrolls(menu, "THE GRID", -two_rows)
	menu._sel = _world(menu, "gen")
	menu._names_first = -1  # the list follows the chosen world again, as after a key
	menu._update_home()
	await process_frame
	await _check_description_scrolls(menu, "PROCEDURAL", two_rows)
	await _drag(menu, menu._name_bands[menu._names_top].get_center(), Vector2(0, menu._names_step * (menu._names_top + 1.3)))
	_check(_first_shown(menu._home_names) == "DARK MATTER",
			"dragged one row past the first, the worlds start at DARK MATTER, not %s" % _first_shown(menu._home_names))
	# A 12-track list scrolls under the finger and starts nothing
	await _resize(menu, Vector2i(1024, 540), 1.0)
	menu._open_group(0)
	await process_frame
	_check(menu._rows_top == 0 and menu._sub_labels[0].visible, "the list opens at its first row")
	var rows: Rect2 = menu._rows_rect
	await _drag(menu, rows.get_center(), Vector2(0, -menu._row_step * 2.3))
	_check(menu._rows_top == 2 and menu._screen == menu.SCREEN_TRACKS, "dragging up moves the track list two rows")
	_check(not menu._sub_labels[0].visible and menu._sub_labels[2].visible, "the rows follow the drag")
	menu._open_group(_world(menu, "gen"))
	await process_frame
	await _drag(menu, menu._rows_rect.get_center(), Vector2(0, -menu._row_step * menu._sub_labels.size()))
	var gs = root.get_node("GameState")
	var sharpness: int = menu._cidx(7)
	await _tap(menu, menu._sub_labels[7].get_global_rect().get_center())
	_check(_chosen_row() == "Sharpness", "a tap chooses the last of the track settings, not '%s'" % _chosen_row())
	gs.custom_idx[7] = sharpness
	await _drag(menu, menu._rows_rect.get_center(), Vector2(0, menu._row_step * (menu._rows_top + 1.3)))
	_check(_first_shown(menu._sub_labels).trim_prefix("> ") == "Length",
			"dragged one row past the first, your own track starts at Length, not %s" % _first_shown(menu._sub_labels))
	menu._close_sub()

func _check_resize_wait(menu):
	root.size = Vector2i(1280, 720)
	await _wait(0.4)
	var drawn_at: int = menu._home_names[0].px
	root.size = Vector2i(1920, 1080)
	await process_frame
	await process_frame
	_check(menu._home_names[0].px == drawn_at, "names are not drawn again while the window is changing")
	await _wait(0.4)
	_check(menu._home_names[0].px > drawn_at, "names are drawn again once the window rests")

func _check_layout(menu):
	# Real track names from all worlds, to lengthen each list to 12
	var spare := ["Photon Ring", "Dandelion Clock", "Event Horizon", "Breaker's Yard", "Interlude", "Perihelion"]
	for info in menu.groups:
		if info["kind"] == "tracks":
			while info["tracks"].size() < 12:
				var n: int = info["tracks"].size()
				info["tracks"].append({"id": "spare_%d" % n, "name": spare[n % spare.size()]})
			# The longest time the save holds earns gold, so every row is at its
			# widest: a disc and ten minutes and more
			for i in info["tracks"].size():
				info["tracks"][i] = info["tracks"][i].merged({"par": 754.32}, true)
	var gs = root.get_node("GameState")
	_fill_save(gs, menu.groups)
	# The longest status line the game writes, with the longest ship name
	root.get_node("Music").enabled = false
	gs.sfx_enabled = false
	gs.glow_enabled = false
	var names: Array = load("res://Scripts/ship_designs.gd").STYLE_NAMES
	for i in range(1, names.size()):
		if names[i].length() > names[gs.ship_style].length() or gs.ship_style == 0:
			gs.ship_style = i
	await process_frame
	await process_frame
	menu.reduce_motion = true

	for w in WIDTHS:
		for h in HEIGHTS:
			await _check_size(menu, Vector2i(w, h), 1)
	# Two pixels per point: the same floors, in points
	menu.pixel_ratio = 2.0
	for w in [360, 640, 1280]:
		for h in [300, 480, 720]:
			await _check_size(menu, Vector2i(w, h) * 2, 2)
	menu.pixel_ratio = 1.0
	print("layout checked at %d window sizes" % (WIDTHS.size() * HEIGHTS.size() + 9))

func _check_size(menu, size: Vector2i, ratio: float):
	root.size = size
	# A layout pass at an unchanged size too, for a new pixel ratio
	menu._layout()
	var worlds: int = menu.groups.size()
	for g in worlds:
		menu._sel = g
		menu._update_home()
		await process_frame
		var shown := 0
		for name_node in menu._home_names:
			shown += int(name_node.is_visible_in_tree())
		_check_state(menu, size, ratio, "%d chosen" % g,
				"" if shown == worlds or _scrolls(menu, shown) else "only %d of %d names show" % [shown, worlds])
		# An upright phone's column may wrap a description once
		var most := 2 if menu._fit.phone and size.y > size.x else 1
		_check(menu._sub.get_line_count() <= most, "%dx%d @%.1f: '%s' takes %d lines"
				% [size.x, size.y, ratio, menu._sub.text, menu._sub.get_line_count()])
	for g in worlds:
		menu._open_group(g)
		var kind: String = menu.groups[g]["kind"]
		var settings: bool = kind == "settings"
		if kind == "own":
			# The longest rows: both say they started no track
			menu._source_note = ["No track copied", "Not a track file"]
		if settings:
			# The layout a key like M makes while an on/off row and its short hint show
			menu._layout()
			await process_frame
			_check_state(menu, size, ratio, "settings on an on/off row", "")
		# The last row, so that a long list has to scroll to it
		menu._track = menu._sub_labels.size() - 1
		menu._place()
		await process_frame
		var missing := "" if menu._sub_labels[menu._track].is_visible_in_tree() else "the chosen row is hidden"
		_check_state(menu, size, ratio, "%d opened" % g, missing)
		menu._close_sub()
		if settings:
			await process_frame
			_check_state(menu, size, ratio, "settings closed again", "")

# On touch a short window keeps names 44 points apart and scrolls the rest
func _scrolls(menu, shown: int) -> bool:
	return root.get_node("GameState").touch_active and shown == menu._fit.shown and shown >= 5

func _check_state(menu, size: Vector2i, ratio: float, state: String, problem: String):
	var problems: Array[String] = []
	if problem != "":
		problems.append(problem)
	if root.get_node("GameState").touch_active:
		_check_touch_state(menu, ratio, problems)
	var sky: TextureRect = menu._backdrop._sky
	if not sky.get_global_rect().encloses(Rect2(0, 0, size.x, size.y)):
		problems.append("the sky does not cover the window")
	if absf(sky.size.x / sky.size.y - sky.texture.get_width() / float(sky.texture.get_height())) > 0.001:
		problems.append("the sky is squashed")
	var texts := _texts(menu)
	var phone: bool = root.get_node("GameState").touch_active and menu._fit.phone
	for i in texts.size():
		var box: Rect2 = texts[i].box
		if not Rect2(-1, -1, size.x + 2, size.y + 2).encloses(box):
			problems.append("'%s' leaves the window" % texts[i].text)
		if texts[i].px < (12 if phone else FLOORS[texts[i].kind]) * ratio - 0.5:
			problems.append("'%s' is %d px" % [texts[i].text, texts[i].px])
		for j in range(i + 1, texts.size()):
			var common := box.intersection(texts[j].box)
			if common.size.x > 1.0 and common.size.y > 1.0:
				problems.append("'%s' overlaps '%s'" % [texts[i].text, texts[j].text])
	if not problems.is_empty():
		_failed_states += 1
		_failures.append("%dx%d @%.1f, %s: %s" % [size.x, size.y, ratio, state, ", ".join(problems.slice(0, 3))])

func _check_touch_state(menu, ratio: float, problems: Array[String]):
	if menu._fit.phone:
		_check_phone_state(menu, ratio, problems)
		return
	if menu._hint.text != "":
		problems.append("a hint shows on touch")
	_check_buttons(menu, ["music", "sound", "glow"], ratio, problems)
	var last := -1.0
	for label in menu._sub_labels:
		if label.visible:
			if last >= 0.0 and absf(label.position.y - last - 44.0 * ratio) > 1.0:
				problems.append("rows are not 44 points apart")
				break
			last = label.position.y

func _check_buttons(menu, ids: Array, ratio: float, problems: Array[String]):
	for id in ids:
		var b: Label = menu._buttons[id]
		if not b.visible or b.size.y < 44.0 * ratio - 1.0 or b.size.x < 44.0 * ratio - 1.0:
			problems.append("the %s button is missing or under 44 points" % id)

func _check_phone_state(menu, ratio: float, problems: Array[String]):
	var sm = root.get_node("ScreenMode")
	var own_track: bool = menu.groups[menu._sel]["kind"] == "own"
	var up: bool = menu.size.y > menu.size.x
	var tip: String = "" if own_track and not up else sm.tip()
	if menu._hint.text.replace("\n", " ") != tip or menu._hint.is_visible_in_tree() != (tip != ""):
		problems.append("the home-screen line reads '%s'" % menu._hint.text)
	if menu._buttons["back"].visible:
		problems.append("a phone has a Back button")
	var buttons: Array = ["music", "sound", "glow"] + (["screen"] if sm.button_shown() else []) \
			+ (["turn"] if sm.turn_shown() else []) + (["start"] if own_track else [])
	_check_buttons(menu, buttons, ratio, problems)
	var window := Rect2(Vector2.ZERO, menu.size)
	for i in buttons.size():
		var rect: Rect2 = menu._buttons[buttons[i]].get_rect()
		if not window.encloses(rect):
			problems.append("the %s button leaves the window" % buttons[i])
		for j in range(i + 1, buttons.size()):
			if rect.intersects(menu._buttons[buttons[j]].get_rect()):
				problems.append("the %s button covers %s" % [buttons[i], buttons[j]])
	if up:
		var title: Label = menu._title
		if not title.is_visible_in_tree() or title.get_rect().end.y > menu._name_bands[0].position.y:
			problems.append("the title does not stand on top")
	if not own_track and menu._buttons["start"].visible:
		problems.append("Start shows with nothing to start")
	for i in range(1, menu._home_names.size()):
		var apart: float = menu._name_bands[i].position.y - menu._name_bands[i - 1].position.y
		if apart > (62.0 if up else 54.0) * ratio + 1.0 or absf(apart - menu._name_bands[0].size.y) > 1.0:
			problems.append("the names are %.1f points apart" % (apart / ratio))
			break
	var columns := {}
	var first: float = INF
	for i in menu._sub_labels.size():
		var label: Label = menu._sub_labels[i]
		if not label.is_visible_in_tree():
			problems.append("row %d needs scrolling" % i)
		columns[roundi(label.position.x)] = true
		first = minf(first, label.position.y)
		# Paste and Load stand 10 points under your own track's settings
		var under := 10.0 if own_track and i == menu.CUSTOM_NAMES.size() else 0.0
		if columns.size() == 1 and i > 0 and label.position.y - menu._sub_labels[i - 1].position.y > (52.0 + under) * ratio + 1.0:
			problems.append("rows are over 52 points apart")
	var wanted := 2 if menu._sub_labels.size() > 5 and not up else 1
	if columns.size() != wanted:
		problems.append("%d rows stand in %d columns" % [menu._sub_labels.size(), columns.size()])
	# From the ask to hide the short text and the finished count on the phone
	# version, which were confusing: only the endless best heads the right side
	var sub: Label = menu._sub
	var best: bool = own_track and root.get_node("GameState").endless_best_dist > 0.0
	if sub.is_visible_in_tree() != best or (best and not sub.text.begins_with("endless best")):
		problems.append("over the levels stands '%s'" % (sub.text if sub.is_visible_in_tree() else ""))
	elif best and (sub.position.y >= first or absf(sub.position.x - menu._sub_labels[0].position.x) > 1.0):
		problems.append("the endless best does not head the right side")

# Every text on screen with the box its ink takes
func _texts(menu) -> Array:
	var out := []
	# A medal's disc takes room like a text of its row's size
	for i in menu._discs.size():
		if menu._discs[i].is_visible_in_tree():
			out.append({"text": "medal %d" % i, "px": menu._values[i].get_theme_font_size("font_size"),
					"kind": "row", "box": menu._discs[i].get_global_rect()})
	var labels: Array = menu.find_children("*", "Label", true, false)
	var status: Label = root.get_node("StatusOverlay")._label
	labels.append(status)
	for label: Label in labels:
		if not label.is_visible_in_tree() or label.text == "" or label.modulate.a < 0.05 or label.is_queued_for_deletion():
			continue
		var px := label.get_theme_font_size("font_size")
		var rect := label.get_global_rect()
		var kind := "note"
		if label == status:
			kind = "status"
		elif label == menu._title:
			kind = "title"
		elif label in menu._sub_labels or label in menu._values:
			kind = "row"
		var y := rect.position.y
		if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
			y += (rect.size.y - _font.get_height(px) * _lines(label, px).size()) * 0.5
		for line in _lines(label, px):
			var width := _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var x := rect.position.x
			if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
				x += (rect.size.x - width) * 0.5
			elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
				x += rect.size.x - width
			var descent := 0.0
			for letter in "gjpqy,|":
				if letter in line:
					descent = 0.2
			out.append({"text": line, "px": px, "kind": kind,
					"box": Rect2(x, y + _font.get_ascent(px) - 0.72 * px, width, (0.72 + descent) * px)})
			y += _font.get_height(px)
	for name_node in menu._home_names:
		if not name_node.is_visible_in_tree():
			continue
		var px: float = name_node.drawn_px
		var width := _font.get_string_size(name_node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(px)).x
		out.append({"text": name_node.text, "px": roundi(px),
				"kind": "chosen name" if name_node == menu._home_names[menu._sel] else "name",
				"box": Rect2(name_node.global_position - Vector2(0, 0.72 * px), Vector2(width, 0.72 * px))})
	return out

func _lines(label: Label, px: int) -> Array:
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return Array(label.text.split("\n"))
	var paragraph := TextParagraph.new()
	paragraph.width = label.size.x
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(label.text, _font, px)
	var lines := []
	for i in paragraph.get_line_count():
		var span := paragraph.get_line_range(i)
		lines.append(label.text.substr(span.x, span.y - span.x).strip_edges())
	return lines

# ---------------- controls screen ----------------

const PHONES := [[844, 390], [932, 430], [915, 412], [667, 375], [640, 360], [568, 320], [1024, 768], [1180, 820],
		[390, 844], [430, 932], [412, 915], [375, 667], [360, 640], [320, 568], [768, 1024]]

func _frames(n: int):
	for i in n:
		await process_frame

func _open_menu():
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	await _frames(4)

# Every text of the screen against the window, the others and the status line
func _look(tag: String, ratio: float, min_texts := 5):
	var view = current_scene._controls
	view.queue_redraw()
	await _frames(2)
	var texts: Array = view.boxes.duplicate()
	var overlay = root.get_node("StatusOverlay")
	if overlay._label.visible:
		var line: Rect2 = overlay._label.get_global_rect()
		var px: float = overlay._label.get_theme_font_size("font_size")
		var wide := minf(overlay.line_width(px), line.size.x)
		texts.append(["status", Rect2(line.end.x - wide, line.position.y, wide, line.size.y), px])
	var why := ""
	if texts.size() < min_texts:
		why = " only %d texts" % texts.size()
	for i in texts.size():
		if not Rect2(Vector2.ZERO, view.size).grow(0.5).encloses(texts[i][1]):
			why += " [%s outside]" % texts[i][0]
		if texts[i][2] < 11.0 * ratio - 0.5:
			why += " [%s under its floor]" % texts[i][0]
		for j in range(i + 1, texts.size()):
			if texts[i][1].intersects(texts[j][1]):
				why += " [%s over %s]" % [texts[i][0], texts[j][0]]
	_check(why == "", "controls screen at %s:%s" % [tag, why])

func _key_event(code: int, pressed := true):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await _frames(2)

func _check_controls(gs):
	var music = root.get_node("Music")
	var touch = root.get_node("TouchControls")
	gs.set_touch_active(false)
	gs.controls_seen = false
	root.size = Vector2i(1280, 720)
	await _open_menu()
	var menu = current_scene
	_check(menu._controls != null, "a first visit opens on the controls")
	var drawn := menu.find_children("*", "MenuBackdrop", true, false).filter(func(b): return b.is_visible_in_tree())
	_check(drawn.size() == 1 and menu._controls.is_ancestor_of(drawn[0]), "the controls screen draws one copy of the background, its own")
	for ratio in [1.0, 2.0]:
		for w in WIDTHS:
			for h in HEIGHTS:
				if ratio == 2.0 and (w > 1920 or h > 1080):
					continue
				root.size = Vector2i(w * ratio, h * ratio)
				await _frames(1)
				menu.pixel_ratio = ratio
				menu._layout()
				await _look("%d x %d at %d px per point" % [w, h, ratio], ratio)
	root.size = Vector2i(1280, 720)
	menu.pixel_ratio = 1.0
	await _frames(2)

	var selected: int = menu._sel
	var was: bool = music.enabled
	await _press(KEY_M)
	_check(music.enabled != was and menu._controls != null, "M switches the music and leaves the controls up")
	await _press(KEY_M)
	await _key_event(KEY_RIGHT)
	_check(menu._controls._lit.contains("1"), "a held arrow lights its key")
	await _key_event(KEY_RIGHT, false)
	await _press(KEY_DOWN)
	await _press(KEY_P)
	_check(menu._controls != null and menu._sel == selected, "arrows and letters neither close it nor move the list behind it")
	await _press(KEY_SPACE)
	_check(menu._controls == null and menu._screen == 0, "Space closes it and opens no world")
	gs.controls_seen = false
	gs._load()
	_check(gs.controls_seen, "closing it saved that it was seen")
	await _open_menu()
	menu = current_scene
	_check(menu._controls == null, "the next visit opens on the worlds")

	for key in [KEY_ENTER, KEY_ESCAPE, KEY_Q]:
		menu._open_controls(true)
		await _press(key)
		_check(menu._controls == null and menu._screen == 0, "%s closes it" % OS.get_keycode_string(key))

	menu._open_group(menu.groups.size() - 1)
	await _frames(2)
	_check(menu._sub_labels[0].text.trim_prefix("> ") == "Controls" and menu._values[0].text == "Show", "Settings has Controls with the value Show as its first row")
	await _press(KEY_ENTER)
	_check(menu._controls != null and not menu._controls.first_time, "Enter on the Controls row opens it again, to go back")
	await _press(KEY_ESCAPE)
	_check(menu._controls == null and menu._screen == menu.SCREEN_SETTINGS, "Esc returns to Settings")
	menu._close_sub()

	# A phone, held both ways
	gs.start_on_device(true)
	gs.controls_seen = false
	for ratio in [1.5, 3.0]:
		touch.scale_override = ratio
		for p in PHONES:
			root.size = Vector2i(p[0] * ratio, p[1] * ratio)
			await _open_menu()
			current_scene.pixel_ratio = ratio
			current_scene._layout()
			await _look("phone %d x %d at %.1f px per point" % [p[0], p[1], ratio], ratio, 4)
			var said := " ".join(current_scene._controls.boxes.map(func(box): return box[0]))
			_check(not said.contains("Space") and said.contains("Pause") and said.contains("Steer and speed"),
					"the touch controls screen at %s shows no keyboard keys, got '%s'" % [p, said])
	root.size = Vector2i(1266, 585)
	touch.scale_override = 1.5
	await _open_menu()
	menu = current_scene
	menu.pixel_ratio = 1.5
	menu._layout()
	await _frames(2)
	menu._input(_event(0, true, Vector2(300, 150)))
	await process_frame
	_check(menu._controls != null, "a finger down does not close it yet")
	menu._input(_event(0, false, Vector2(300, 150)))
	await process_frame
	_check(menu._controls == null and menu._screen == 0, "a finger lifting closes it and opens nothing under it")
	gs.start_on_device(false)
	gs.controls_seen = false
	touch.scale_override = 0.0
	await _open_menu()
	menu = current_scene
	menu._input(_event(0, true, Vector2(300, 150)))
	await process_frame
	menu._input(_event(0, false, Vector2(300, 150)))
	await process_frame
	_check(menu._controls != null and gs.touch_active, "on a computer the first touch only brings up the touch version")
	gs.set_touch_active(false)
	gs.controls_seen = true
	root.size = Vector2i(1280, 720)
	await _open_menu()
