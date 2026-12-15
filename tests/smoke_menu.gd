# Menu smoke test.
#
# Every sub-screen opens and closes, settings rows adjust, and launching a track
# loads the game scene with the right group and level.
#
# Layout, from the owner's ask to rework the first menu, "tighter and clearer" at
# every window size, as the approved plan spells it out: at 156 window sizes no
# two texts overlap and none leaves the window, with each world chosen and
# opened, 12 tracks in a world and the longest status line. All eight names show,
# no text is under its floor in screen points, and the status line is as before
# once a level starts. From the same plan: with reduced motion nothing animates,
# and the names are drawn again only once a resize has rested.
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

var _font: Font = ThemeDB.fallback_font
var _failures: Array[String] = []
var _failed_states := 0

func _initialize():
	_run()

func _run():
	await process_frame
	var gs = root.get_node("GameState")
	gs.save_path = TEST_SAVE
	_fill_save(gs)
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	while not current_scene is Control:
		await process_frame
	var menu = current_scene

	_check(menu._home_names.size() == menu.GROUPS.size(), "one home entry per group")
	var settings := -1
	for g in menu.GROUPS.size():
		if menu.GROUPS[g]["kind"] == "settings":
			settings = g
			continue
		menu._open_group(g)
		_check(menu._sub_labels.size() > 0, "rows for group %d" % g)
		menu._close_sub()
	menu._open_group(settings)
	_check(menu._sub_labels.size() == 8, "8 settings rows")
	menu._adjust_custom(1)
	menu._adjust_custom(-1)
	menu._close_sub()

	await _check_motion(menu)
	await _check_resize_wait(menu)
	await _check_layout(menu)

	root.size = Vector2i(1280, 720)
	menu._open_group(0)
	menu._track = 1
	menu._start_game()
	while not current_scene is Node3D:
		await process_frame
	_check(gs.selected_group == 1, "nebula group expected, got %d" % gs.selected_group)
	_check(gs.selected_level == "res://Levels/nebula_2.txt", "wrong level: %s" % gs.selected_level)
	_check(gs.menu_group == 1 and gs.menu_track == 1, "save ids")
	var status: Label = root.get_node("StatusOverlay")._label
	_check(status.get_theme_font_size("font_size") == 11 and status.autowrap_mode == TextServer.AUTOWRAP_OFF,
			"the status line in a level is 11 px on one line")

	DirAccess.remove_absolute(TEST_SAVE)
	if _failures.is_empty():
		print("MENU SMOKE OK")
		quit(0)
		return
	for failure in _failures.slice(0, MAX_REPORTED):
		printerr("FAIL: " + failure)
	printerr("MENU SMOKE FAILED: %d failures, %d window states" % [_failures.size(), _failed_states])
	quit(1)

func _check(ok: bool, what: String):
	if not ok:
		_failures.append(what)

# Every track finished with a time and an endless best: the longest subtitles
# and a value on every row
func _fill_save(gs):
	for group in [1, 2, 3, 4, 6, 7, 8]:
		for track in 12:
			gs.elapsed_time = 754.32
			gs.mark_completed(group, track)
	gs.elapsed_time = 0.0
	gs.save_endless_best(12345.0)

func _wait(seconds: float):
	await create_timer(seconds).timeout

func _press(key: Key):
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	await process_frame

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
	var spare := ["Dead Reckoning", "Dandelion Clock", "Event Horizon", "Breaker's Yard", "Thistledown", "Perihelion"]
	for info in menu.groups:
		if info["kind"] == "tracks":
			while info["tracks"].size() < 12:
				info["tracks"].append(spare[info["tracks"].size() % spare.size()])
	# The longest status line the game writes, with the longest ship name
	root.get_node("Music").enabled = false
	var gs = root.get_node("GameState")
	gs.sfx_enabled = false
	gs.classical_mode = true
	gs.autopilot = true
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

func _check_size(menu, size: Vector2i, ratio: int):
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
				"" if shown == worlds else "only %d of %d names show" % [shown, worlds])
	for g in worlds:
		menu._open_group(g)
		# The last row, so that a long list has to scroll to it
		menu._track = menu._sub_labels.size() - 1
		menu._place()
		await process_frame
		var missing := "" if menu._sub_labels[menu._track].is_visible_in_tree() else "the chosen row is hidden"
		_check_state(menu, size, ratio, "%d opened" % g, missing)
		menu._close_sub()

func _check_state(menu, size: Vector2i, ratio: int, state: String, problem: String):
	var problems: Array[String] = []
	if problem != "":
		problems.append(problem)
	var texts := _texts(menu)
	for i in texts.size():
		var box: Rect2 = texts[i].box
		if not Rect2(-1, -1, size.x + 2, size.y + 2).encloses(box):
			problems.append("'%s' leaves the window" % texts[i].text)
		if texts[i].px < FLOORS[texts[i].kind] * ratio - 0.5:
			problems.append("'%s' is %d px" % [texts[i].text, texts[i].px])
		for j in range(i + 1, texts.size()):
			var common := box.intersection(texts[j].box)
			if common.size.x > 1.0 and common.size.y > 1.0:
				problems.append("'%s' overlaps '%s'" % [texts[i].text, texts[j].text])
	if not problems.is_empty():
		_failed_states += 1
		_failures.append("%dx%d @%d, %s: %s" % [size.x, size.y, ratio, state, ", ".join(problems.slice(0, 3))])

# Every text on screen with the box its ink takes
func _texts(menu) -> Array:
	var out := []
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
		return [label.text]
	var paragraph := TextParagraph.new()
	paragraph.width = label.size.x
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(label.text, _font, px)
	var lines := []
	for i in paragraph.get_line_count():
		var span := paragraph.get_line_range(i)
		lines.append(label.text.substr(span.x, span.y - span.x).strip_edges())
	return lines
