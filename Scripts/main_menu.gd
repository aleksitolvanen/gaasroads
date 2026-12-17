extends Control

# A world's tracks are listed in play order, easiest first. A track's id names
# its file, Levels/<prefix>_<id>.txt, and its saved record, <prefix>_<id>, so the
# name on screen and the order can change without moving a record. An id is
# never reused for another level. "quickest" is the fastest run in seconds that
# solve_level.py --quickest found. "par" is the owner's best time on the level as
# the menu shows it, from the save of Dec 17, 2026; the medal times are worked out
# from it, or from the quickest run on a level without one (GameState.par_of).
const GROUPS := [
	{
		"name": "DARK MATTER",
		"sub": "floaty jumps",
		"color": Color(0.4, 0.9, 0.6),
		"prefix": "dark", "theme": 3, "kind": "tracks",
		"tracks": [
			{"id": "accretion", "name": "Accretion", "quickest": 18.82, "par": 18.71},
			{"id": "slingshot", "name": "Slingshot", "quickest": 33.14, "par": 35.64},
			{"id": "photon_ring", "name": "Photon Ring", "quickest": 35.93, "par": 36.01},
			{"id": "lagrange_point", "name": "Lagrange Point", "quickest": 50.41, "par": 53.62},
			{"id": "event_horizon", "name": "Event Horizon", "quickest": 73.51, "par": 74.43},
		],
	},
	{
		"name": "THE GRID",
		"sub": "narrow lanes",
		"color": Color(0.25, 0.95, 1.0),
		"prefix": "grid", "theme": 4, "kind": "tracks",
		"tracks": [
			{"id": "bootstrap", "name": "Bootstrap", "quickest": 19.62, "par": 19.61},
			{"id": "crosstalk", "name": "Overclock", "quickest": 34.40, "par": 38.48},
			{"id": "bitstream", "name": "Bitstream", "quickest": 38.49, "par": 36.64},
			{"id": "stack_overflow", "name": "Stack Overflow", "quickest": 53.57, "par": 55.59},
			{"id": "overclock", "name": "Gaaspack", "quickest": 60.42},
		],
	},
	{
		"name": "SOLAR BURN",
		"sub": "low gravity, high jumps",
		"color": Color(1.0, 0.6, 0.25),
		"prefix": "solar", "theme": 2, "kind": "tracks",
		"tracks": [
			{"id": "aphelion", "name": "Aphelion", "quickest": 19.35, "par": 19.57},
			{"id": "skip_entry", "name": "Skip Entry", "quickest": 34.90, "par": 47.12},
			{"id": "transit", "name": "Transit", "quickest": 38.89, "par": 39.03},
			{"id": "eclipse", "name": "Eclipse", "quickest": 43.58},
			{"id": "parallax", "name": "Parallax", "quickest": 45.99, "par": 49.44},
			{"id": "perihelion", "name": "Perihelion", "quickest": 66.85, "par": 74.55},
		],
	},
	{
		"name": "THE GRAVEYARD",
		"sub": "bones of a broken fleet",
		"color": Color(0.84, 0.47, 0.28),
		"prefix": "wreck", "theme": 5, "kind": "tracks",
		"tracks": [
			{"id": "flotsam", "name": "Flotsam", "quickest": 17.15, "par": 17.40},
			{"id": "anchor_chain", "name": "Anchor Chain", "quickest": 32.69, "par": 34.64},
			{"id": "salvage", "name": "Salvage", "quickest": 35.07, "par": 36.54},
			{"id": "list_to_port", "name": "List to Port", "quickest": 45.90, "par": 48.99},
			{"id": "breakers_yard", "name": "Breaker's Yard", "quickest": 63.57, "par": 65.86},
		],
	},
	{
		"name": "NEBULA RUN",
		"sub": "ethereal skies",
		"color": Color(0.7, 0.4, 0.9),
		"prefix": "nebula", "theme": 1, "kind": "tracks",
		"tracks": [
			{"id": "prelude", "name": "Prelude", "quickest": 17.15, "par": 18.70},
			{"id": "refrain", "name": "Refrain", "quickest": 33.27},
			{"id": "interlude", "name": "Interlude", "quickest": 32.04, "par": 33.64},
			{"id": "syncopation", "name": "Syncopation", "quickest": 49.59},
			{"id": "cadence", "name": "Cadence", "quickest": 74.36, "par": 76.50},
		],
	},
	{
		"name": "THE BLOOM",
		"sub": "a garden that dreams",
		"color": Color(0.98, 0.6, 0.72),
		"prefix": "bloom", "theme": 6, "kind": "tracks",
		"tracks": [
			{"id": "bud", "name": "Bud", "quickest": 18.82, "par": 19.47},
			{"id": "tendril", "name": "Tendril", "quickest": 33.36, "par": 34.87},
			{"id": "blossom", "name": "Blossom", "quickest": 36.08, "par": 36.49},
			{"id": "fairy_ring", "name": "Fairy Ring", "quickest": 51.76, "par": 55.40},
			{"id": "dandelion_clock", "name": "Dandelion Clock", "quickest": 65.30, "par": 86.45},
		],
	},
	{
		"name": "PROCEDURAL",
		"sub": "your own track",
		"color": Color(0.85, 0.75, 0.35),
		"prefix": "gen", "theme": -1, "kind": "own",
		"tracks": [],
	},
	{
		"name": "SETTINGS",
		"sub": "controls, sound, glow",
		"color": Color(0.6, 0.6, 0.68),
		"prefix": "custom", "theme": -1, "kind": "settings",
		"tracks": [],
	},
]

# The settings' on/off rows, by the id of the touch button that flips the same
# state
const SWITCHES := ["controls", "music", "sound", "glow"]
const SWITCH_NAMES := ["Controls", "Music", "Sounds", "Glow"]

const CUSTOM_NAMES := ["Length", "Max Height", "Tunnels", "Narrow", "Theme", "Gaps", "Lane Tunnels", "Sharpness"]
# Under the track's own settings: a track from somewhere else
const SOURCES := ["Paste track", "Load track file"]
const SOURCE_KEYS := ["V", "L"]
const SOURCE_REFUSED := ["No track copied", "Not a track file"]
# Endless stands last, so a saved choice keeps its place
const CUSTOM_OPTIONS := [
	[100, 200, 300, 500, 700, 1000, 0],  # 0: endless
	[2, 3, 4, 5, 6, 8],
	[0, 8, 15, 25],
	[0, 10, 20, 35],
	[1, 2, 3, 4, 5, 6, 7],
	[0, 5, 10, 20],
	[0, 5, 12, 25],
	[0.05, 0.08, 0.12, 0.20],
]
const CUSTOM_DISPLAY := [
	["100", "200", "300", "500", "700", "1000", "Endless"],
	["2", "3", "4", "5", "6", "8"],
	["None", "Low", "Mid", "High"],
	["None", "Low", "Mid", "High"],
	["Nebula", "Solar", "Dark", "Grid", "Wreck", "Bloom", "Worm"],
	["None", "Low", "Mid", "High"],
	["None", "Low", "Mid", "High"],
	["Gentle", "Normal", "Sharp", "Extreme"],
]

enum { SCREEN_HOME, SCREEN_TRACKS, SCREEN_SETTINGS, SCREEN_OWN }

# World prefix -> the look menu_text.gdshader gives that world's name
const FX := {"nebula": 1, "solar": 2, "dark": 3, "grid": 4, "wreck": 5, "bloom": 6, "gen": 7, "custom": 8}
# Seconds the chosen name takes to grow
const GROW_TIME := 0.14
# Seconds after the last window size change before the names are drawn again
const REDRAW_WAIT := 0.2
# Touch: points from one row to the next, and the height of a button
const TOUCH_ROW := 44.0
# Touch: a finger that moves this many points is scrolling, not tapping
const TAP_SLOP := 10.0

# GROUPS is read-only; the menu reads this copy, so a test can lengthen a track list
var groups: Array = GROUPS.duplicate(true)
# Screen pixels per point: the text floors are set in points
var pixel_ratio := 1.0
var reduce_motion := false

var _screen := SCREEN_HOME
var _sel := 0
var _track := 0
var _clock := 0.0
var _fit: Fit
var _backdrop: MenuBackdrop
var _title: Label
var _tag: Label
var _sub: Label
var _hint: Label
var _more: Label
var _credit: Label  # the inspiration, over the bottom row
var _rule: ColorRect
var _controls: ControlsView
var _split: ColorRect  # above the paste and load rows
var _source_note := ["", ""]  # what a paste or a load that started no track says
var _page_answer: JavaScriptObject  # held while the page may still call it
var _home_names: Array[MenuName] = []
var _grow: Array[float] = []
var _sub_labels: Array[Label] = []
var _values: Array[Label] = []
var _discs: Array[MedalDisc] = []  # one a row, before its time
var _redraw: Timer
# Touch: buttons by id (back, start, music, sound, glow), what the lists show and
# where a finger lands. A first row of -1 follows the chosen row.
var _buttons := {}
var _bar_state := ""
var _names_first := -1
var _names_top := 0
var _names_step := 1.0
var _name_bands: Array[Rect2] = []
var _rows_first := -1
var _rows_top := 0
var _row_step := 1.0
var _rows_rect := Rect2()
var _touch_frame := -1
var _cells: Array[Rect2] = []  # on a phone, where each level or settings row takes a tap
var _played := -1              # on a phone, the row of the level just left
var _controls_finger := -1  # the finger that went down on the controls screen
var _pressed := false
var _finger := 0
var _press_pos := Vector2.ZERO
var _press_in_rows := false
var _dragging := false
var _drag_acc := 0.0

# Sizes and places for the current window, in pixels
class Fit:
	var scale: float
	var beside: bool   # tracks stand beside the list, else they replace it
	var title: int
	var big: int       # chosen name
	var small: int     # other names
	var sub: int
	var note: int      # tagline, hint, "more below"
	var row: int
	var status: int
	var status_lines: int
	var show_title: bool
	var show_tag: bool
	var shown: int     # names that fit in the list
	var pitch: float   # from one name to the next
	var chosen: float  # room for the chosen name with a one-line subtitle
	var tall: float    # the same with a two-line subtitle
	var x: float
	var x2: float      # left edge of the tracks beside the list
	var rows_width: float
	var sub_width: float
	var y_title: float
	var title_height: float
	var tag_height: float
	var y_list: float
	var list_height: float
	var y_hint: float
	var y_credit: float  # top of the credit line, over the hint
	var touch: bool
	var phone: bool    # every name in one list, the levels on the right
	var columns: int   # of the level or settings rows on a phone
	var step: float    # from one of those rows to the next on a phone
	var bar_y: float   # top of the touch buttons
	var bar_h: float

func _ready():
	if OS.has_feature("web"):
		pixel_ratio = maxf(1.0, DisplayServer.screen_get_scale())
		reduce_motion = bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches"))
	else:
		reduce_motion = DisplayServer.accessibility_should_reduce_animation() == 1
	_build()
	for g in groups.size():
		if groups[g]["prefix"] == GameState.menu_group:
			_sel = g
		_grow.append(0.0)
	_grow[_sel] = 1.0
	# Back from a level of a world's list: that world is open on it. Taken once, so a
	# pasted or loaded track, which is in no list, comes back to the worlds.
	if GameState.menu_track >= 0:
		_track = GameState.menu_track
		_screen = _sub_screen(_sel)
		if _screen == SCREEN_TRACKS:
			_played = _track
		GameState.menu_track = -1
	_redraw = Timer.new()
	_redraw.one_shot = true
	_redraw.wait_time = REDRAW_WAIT
	_redraw.timeout.connect(_redraw_names)
	add_child(_redraw)
	resized.connect(_layout)
	StatusOverlay.text_changed.connect(_layout)
	GameState.touch_active_changed.connect(_on_touch_active_changed)
	ScreenMode.changed.connect(_layout)
	TouchControls.insets_changed.connect(_layout)
	_layout()
	if not GameState.controls_seen:
		_open_controls(true)

func _open_controls(first: bool):
	_credit.visible = false  # the controls screen has its own line
	_controls = ControlsView.new()
	_controls.first_time = first
	_controls.dots = pixel_ratio
	add_child(_controls)
	_show_controls_backdrop()

# The controls screen shows the same background, darker. Only this copy draws
# while the screen is up: the menu's own is hidden, so the sky is not drawn twice.
func _show_controls_backdrop():
	for c in _controls.get_children():
		c.queue_free()
	var c := MenuBackdrop.new()
	c.still = reduce_motion
	c.show_behind_parent = true
	c.calm = true
	_controls.add_child(c)
	c.place(size, size.x > size.y * 1.2, 0.34, 0.60, _fit.touch)
	_backdrop.visible = false

func _close_controls():
	_controls_finger = -1
	GameState.save_controls_seen()
	_controls.queue_free()
	_controls = null
	_backdrop.visible = true
	_credit.visible = true

func _input_controls(event):
	if event is InputEventKey:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or _key(event, KEY_Q):
			_close_controls()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if not GameState.touch_active:
				GameState.set_touch_active(true)
			else:
				_controls_finger = event.index
		elif event.index == _controls_finger and not event.canceled:
			_close_controls()

func _exit_tree():
	StatusOverlay.text_changed.disconnect(_layout)
	GameState.touch_active_changed.disconnect(_on_touch_active_changed)
	ScreenMode.changed.disconnect(_layout)
	TouchControls.insets_changed.disconnect(_layout)
	StatusOverlay.reset_size()
	StatusOverlay.set_hidden(false)

func _on_touch_active_changed():
	_touch_frame = Engine.get_process_frames()
	_layout()

func _build():
	_backdrop = MenuBackdrop.new()
	add_child(_backdrop)

	_title = _label("GaasRoads", Color(0.95, 0.82, 0.5))
	_tag = _label("a skyway racer", Color(0.68, 0.68, 0.74))
	_sub = _label("", Color(0.86, 0.86, 0.91))
	_hint = _label("", Color(0.68, 0.68, 0.74))
	_more = _label("", Color(0.68, 0.68, 0.74))
	_credit = _label("Inspired by SkyRoads by BlueMoon Software", Color(0.78, 0.78, 0.84, 0.7))
	_rule = ColorRect.new()
	add_child(_rule)
	_split = ColorRect.new()
	_split.color = Color(1, 1, 1, 0.22)
	add_child(_split)
	for info in groups:
		var n := MenuName.new()
		n.text = info["name"]
		n.mode = FX[info["prefix"]]
		n.col = info["color"]
		n.font = ThemeDB.fallback_font
		add_child(n)
		_home_names.append(n)
	for id in ["back", "start", "music", "sound", "glow", "screen", "turn"]:
		var b := _label("", Color.WHITE)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.12)
		box.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", box)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.visible = false
		_buttons[id] = b

func _label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _process(delta: float):
	_clock += delta
	_backdrop.still = reduce_motion
	var moved := false
	for i in _home_names.size():
		var goal := 1.0 if i == _sel else 0.0
		if _grow[i] != goal:
			_grow[i] = goal if reduce_motion else move_toward(_grow[i], goal, delta / GROW_TIME)
			moved = true
		# Only the chosen name moves; with reduced motion the clock stays at 0
		if _grow[i] > 0.0 and not reduce_motion:
			_home_names[i].set_time(_clock + i * 3.7)
	if moved:
		_place()
	elif _fit and GameState.touch_active and _bar_state != _bar_key():
		_place_bar()

# ---------------- layout ----------------
# One scale for the whole block, from the window's height and width. Text never
# goes under a floor set in the screen's own points; what no longer fits at the
# floor is left out in a fixed order, and lists scroll.

func _layout():
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	var f := Fit.new()
	var font := ThemeDB.fallback_font
	var d := pixel_ratio
	# Widest name per pixel of font size; the chosen one needs a little air
	var wide := 0.0
	for info in groups:
		wide = maxf(wide, font.get_string_size(info["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0)
	wide *= 1.06

	# Sizes below are for a window 720 high
	var margin := 56.0
	var gap := 70.0
	var list_width := wide * 50.0
	var rows_width := 360.0
	var by_height := h / 720.0
	var with_rows := minf(by_height, w / (margin * 2.0 + list_width + gap + rows_width))
	# Beside the list only if names stay readable and the text shrinks little
	f.beside = with_rows * 29.0 >= 14.5 * d and with_rows > by_height * 0.74
	f.scale = with_rows if f.beside else minf(by_height, w / (list_width + margin * 1.1))
	var at := func(at_720: float, floor_points: float) -> int:
		return roundi(maxf(at_720 * f.scale, floor_points * d))
	f.small = at.call(29.0, 15.0)
	f.big = maxi(at.call(50.0, 20.0), int(f.small * 1.25))
	f.big = mini(f.big, int((w - 24.0 * d) / wide))
	f.sub = at.call(16.5, 12.0)
	f.note = at.call(14.0, 12.0)
	f.title = at.call(64.0, 26.0)
	f.row = at.call(23.0, 14.0)
	f.status = at.call(11.5, 11.0)
	f.touch = GameState.touch_active
	# On a phone, held either way, all names stand in one list, the chosen one's
	# levels on the right, and nothing scrolls. A square window is neither way
	f.phone = f.touch and w != h and minf(w, h) < TouchControls.PHONE_HEIGHT * d
	if f.phone:
		_fit_phone(f, wide)
		_finish_layout(f)
		return

	f.x = maxf(margin * f.scale * (1.0 if w > h else 0.6), 14.0 * d)
	if not f.beside and w > h * 1.2:
		f.x = maxf(f.x, w * 0.09)
	var left := list_width * f.scale
	if f.beside:
		left = maxf(left, f.sub * 23.0)
		rows_width = minf(maxf(rows_width * f.scale, f.row * 13.0), w - f.x * 2.0 - left - gap * f.scale)
		f.x = maxf(margin * f.scale, (w - left - gap * f.scale - rows_width) * 0.5)
		f.x2 = f.x + left + gap * f.scale
		f.rows_width = rows_width
		f.sub_width = left + gap * 0.35 * f.scale
	else:
		f.x2 = f.x
		f.rows_width = maxf(minf(w - f.x * 2.0, 420.0 * f.scale), minf(w - f.x * 2.0, f.row * 15.0))
		f.sub_width = w - f.x * 2.0

	f.status_lines = 1 if StatusOverlay.line_width(f.status) < w - 2.0 * f.status else 2
	StatusOverlay.fit(f.status, f.status_lines, w)
	# The buttons show the music and sound state, so the line has no job here
	StatusOverlay.set_hidden(f.touch)
	_fit_height(f, h)
	_finish_layout(f)

# A phone held sideways: the list takes the whole height, its rows as tall as
# they can be, and the buttons stand under the levels on the right. Held upright
# the title is on top, the levels stand in one column and the buttons take the
# whole bottom, under the home-screen line.
func _fit_phone(f: Fit, wide: float):
	var d := pixel_ratio
	var m: Vector4 = TouchControls.margins()
	var pad := 8.0 * d
	var count := groups.size()
	StatusOverlay.set_hidden(true)
	_hint.text = ""
	f.beside = true
	f.show_title = false
	f.show_tag = false
	f.shown = count
	var up := size.y > size.x
	f.bar_h = TOUCH_ROW * d
	f.bar_y = size.y - (maxf(pad, m.w) if up else pad) - f.bar_h
	f.note = roundi(12.0 * d)
	var top := pad
	var bottom := size.y - pad
	if up:
		var head := clampf(size.y * 0.15, 56.0 * d, 110.0 * d)
		f.title = roundi(minf(head * 0.46, 46.0 * d))
		top = m.y + head
		bottom = f.bar_y - 8.0 * d
		if ScreenMode.tip() != "":
			bottom -= f.note * 2.0
		bottom -= f.note * 1.5  # the credit line
	f.pitch = minf((bottom - top) / count, (62.0 if up else 54.0) * d)
	f.list_height = f.pitch * count
	f.y_list = top + (bottom - top - f.list_height) * 0.5
	f.tall = f.pitch
	f.chosen = f.pitch
	f.small = roundi(clampf(f.pitch * 0.44, 15.0 * d, 21.0 * d))
	f.big = roundi(clampf(f.pitch * 0.62, 19.0 * d, 29.0 * d))
	f.sub = roundi(14.0 * d)
	f.row = roundi(17.0 * d)
	# A short phone keeps its width for the levels
	var narrow := size.x < 600.0 * d
	if narrow:
		f.big = roundi(f.small * 1.12)
	if up:
		# The names take at most 46% of the width, the levels need the rest
		f.big = mini(f.big, int(size.x * 0.46 / wide))
		f.small = roundi(f.big / 1.12)
	var gap := (16.0 if up else (24.0 if narrow else 30.0)) * d
	var left := wide * f.big
	var side := maxf(m.x, 16.0 * d)
	var far := maxf(m.z, 16.0 * d)
	f.rows_width = minf(size.x - side - left - gap - far, 440.0 * d)
	var spare := size.x - side - left - gap - f.rows_width - far
	f.x = side + spare * 0.4
	f.x2 = f.x + left + gap + spare * 0.2
	f.sub_width = f.rows_width
	f.scale = f.small / 29.0

func _finish_layout(f: Fit):
	_fit = f
	_font(_title, f.title)
	for l in [_tag, _hint, _more, _credit]:
		_font(l, f.note)
	_font(_sub, f.sub)
	# The first textures are drawn at once; later sizes wait for the window to rest
	if _home_names[0].px == 0:
		_redraw_names()
	elif _home_names[0].px != f.big:
		_redraw.start()
	_place_backdrop()
	if _controls:
		_controls.dots = pixel_ratio
		_show_controls_backdrop()
		_controls.queue_redraw()
	_build_rows()
	_place()

# What gives way as the window gets lower, in order: the tagline, the space
# between names, the title, and last the list itself, which then scrolls.
func _fit_height(f: Fit, h: float):
	var font := ThemeDB.fallback_font
	f.pitch = maxf(45.0 * f.scale, f.small * 1.34)
	if f.touch:
		f.pitch = maxf(f.pitch, TOUCH_ROW * pixel_ratio)
	f.chosen = f.big * 1.2 + f.sub * 1.5 + f.pitch * 0.3
	# Any world's subtitle may take two lines; reserve for it so nothing above moves
	var wraps := range(groups.size()).any(func(g): return _text_width(_group_subtitle(g), f.sub) > f.sub_width)
	f.tall = f.chosen + (font.get_height(f.sub) if wraps else 0.0)

	_set_hint(f)
	# The hint and the status line share the bottom row when both fit on it. Another
	# screen or row changes the hint without a new layout, so the widest one counts.
	var hint_width := 0.0
	for hint in _key_hints():
		hint_width = maxf(hint_width, _text_width(hint, f.note))
	var apart := hint_width + StatusOverlay.line_width(f.status) + f.x + 30.0 * pixel_ratio < size.x
	var status_height := f.status * (0.6 + 1.4 * f.status_lines)
	var hint_height := maxf(f.note * 1.5 + status_height * 0.5, status_height) if apart \
			else f.note * 1.45 + status_height
	if f.touch:
		f.bar_h = TOUCH_ROW * pixel_ratio
		f.bar_y = size.y - f.bar_h - 10.0 * pixel_ratio
		hint_height = size.y - f.bar_y + 6.0 * pixel_ratio
		if _hint.text != "":
			hint_height += f.note * 1.5
	var pad := maxf(34.0 * f.scale, 8.0 * pixel_ratio)
	f.show_title = true
	f.show_tag = true
	var room := func() -> float:
		f.title_height = f.title * 1.12 if f.show_title else 0.0
		f.tag_height = f.note * 1.5 if f.show_tag else 0.0
		var under_title := maxf(26.0 * f.scale, 8.0 * pixel_ratio) if f.show_title else 0.0
		f.y_list = pad + f.title_height + f.tag_height + under_title
		return h - f.y_list - hint_height - f.note * 1.5 - pad * 0.4

	var others := groups.size() - 1
	var left: float = room.call()
	if f.pitch * others + f.tall > left:
		f.show_tag = false
		left = room.call()
	if f.pitch * others + f.tall > left and not f.touch:
		f.pitch = maxf(f.small * 1.15, (left - f.tall) / others)
	if f.pitch * others + f.tall > left:
		f.show_title = false
		left = room.call()
	f.shown = groups.size()
	while f.shown > 1 and f.pitch * (f.shown - 1) + f.tall > left:
		f.shown -= 1
	var slack := maxf(0.0, left - f.pitch * (f.shown - 1) - f.tall)
	f.y_title = pad + slack * 0.42
	f.y_list += slack * 0.42
	f.list_height = f.pitch * (f.shown - 1) + f.tall
	f.y_hint = h - hint_height
	f.y_credit = f.y_hint - f.note * 1.5

# Cover the window without squashing the picture; the dark behind the list ends
# where the rows' column does
func _place_backdrop():
	var wide := size.x > size.y * 1.2
	var left_edge := (_fit.x2 - 22.0 * _fit.scale) / size.x if _fit.beside else 0.5
	_backdrop.place(size, wide, left_edge - 0.16, left_edge + 0.02, _fit.touch)

func _redraw_names():
	for n in _home_names:
		n.bake(_fit.big)

func _text_width(text: String, px: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

func _font(l: Label, px: int):
	l.add_theme_font_size_override("font_size", px)

# The key hint of each screen in the SCREEN_ order, then those for the paste and
# load rows
func _key_hints() -> Array[String]:
	if size.x > 620.0 * pixel_ratio:
		return ["",
				"Enter: launch   |   Esc: back",
				"A/D or Enter: switch   |   Esc: back",
				"A/D or Z/X: adjust   |   Enter: launch   |   Esc: back",
				"Enter: paste and launch   |   Esc: back",
				"Enter: choose a file   |   Esc: back"]
	return ["",
			"Enter: launch   |   Esc: back",
			"A/D or Enter: switch  |  Esc: back",
			"A/D: adjust  |  Enter: launch  |  Esc: back",
			"Enter: paste and launch  |  Esc: back",
			"Enter: choose a file  |  Esc: back"]

func _set_hint(f: Fit):
	if f.touch:
		# On a window this low the line would cost the list a name; the pause screen has it
		_hint.text = ScreenMode.tip() if size.y >= 340.0 * pixel_ratio else ""
		return
	var row := _row_source() if _screen == SCREEN_OWN else -1
	_hint.text = _key_hints()[_screen if row < 0 else SCREEN_OWN + 1 + row]

func _rows() -> Array:
	match groups[_sel]["kind"]:
		"settings":
			return SWITCH_NAMES
		"own":
			return CUSTOM_NAMES + range(SOURCES.size()).map(
					func(i): return SOURCES[i] if _source_note[i] == "" else _source_note[i])
	return groups[_sel]["tracks"].map(func(track): return track["name"])

func _level_key(info: Dictionary, track: int) -> String:
	return "%s_%s" % [info["prefix"], info["tracks"][track]["id"]]

func _build_rows():
	for l in _sub_labels + _values + _discs:
		l.queue_free()
	_sub_labels.clear()
	_values.clear()
	_discs.clear()
	for i in _rows().size():
		var label := _label("", Color.WHITE)
		var value := _label("", Color.WHITE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_font(label, _fit.row)
		_font(value, _fit.row)
		_sub_labels.append(label)
		_values.append(value)
		var disc := MedalDisc.new()
		disc.visible = false
		add_child(disc)
		_discs.append(disc)

# Put everything where the current fit, selection and screen say
func _place():
	var f := _fit
	if f.phone:
		_place_phone()
		return
	var opened := _screen != SCREEN_HOME
	var replaced := opened and not f.beside  # no room beside the list: rows take its place
	_title.visible = f.show_title
	_tag.visible = f.show_tag
	_hint.visible = true
	_title.position = Vector2(f.x - f.title * 0.04, f.y_title - f.title * 0.18)
	_tag.position = Vector2(f.x, f.y_title + f.title_height)

	_sub.text = _group_subtitle(_sel)
	var y := f.y_list
	var first := clampi(_sel - f.shown / 2, 0, groups.size() - f.shown)
	if _names_first >= 0:
		first = clampi(_names_first, 0, groups.size() - f.shown)
		_names_first = first
	_names_top = first
	_names_step = f.pitch
	var band_right := f.x2 - 22.0 * f.scale if f.beside else size.x
	_name_bands.clear()
	_name_bands.resize(groups.size())
	for i in _home_names.size():
		var n := _home_names[i]
		n.visible = i >= first and i < first + f.shown and (not replaced or i == _sel)
		if i == _sel:
			_sub.visible = n.visible
		if not n.visible:
			continue
		var grown := smoothstep(0.0, 1.0, _grow[i])
		var px := lerpf(f.small, f.big, grown)
		if replaced:
			y = f.y_list
		n.drawn_px = px
		n.live = grown
		# A name's position is the foot of its letters
		n.position = Vector2(f.x, y + lerpf(f.pitch * 0.5 + px * 0.36, px, grown))
		n.modulate.a = 0.9 if opened and i != _sel else 1.0
		var two_lines := _text_width(_group_subtitle(i), f.sub) > f.sub_width
		if i == _sel:
			_sub.position = Vector2(f.x, y + f.big * 1.2)
			_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if two_lines else TextServer.AUTOWRAP_OFF
			# Setting the font or the position caches the label's least width, and a new
			# wrapping mode does not clear it: the size below would stay as wide as the
			# unwrapped text
			_sub.update_minimum_size()
			_sub.size = Vector2(f.sub_width if two_lines else 0.0, 0.0)
			# Only once the list has opened room for it, so it never crosses a name
			_sub.modulate.a = clampf(grown * 4.0 - 3.0, 0.0, 1.0)
		var band := lerpf(f.pitch, f.tall if two_lines else f.chosen, grown)
		_name_bands[i] = Rect2(0.0, y, band_right, band)
		y += band

	_place_rows(opened, replaced)
	_place_bar()
	_set_hint(f)
	_hint.position = Vector2(f.x, f.y_hint)
	_hint.size = Vector2.ZERO
	_place_credit(Vector2(size.x * 0.5, f.y_credit), size.x)

func _place_phone():
	var f := _fit
	var d := pixel_ratio
	var info: Dictionary = groups[_sel]
	var font := ThemeDB.fallback_font
	for l in [_title, _tag, _hint, _more]:
		l.visible = false
	var up := size.y > size.x
	if up:
		var m: Vector4 = TouchControls.margins()
		_title.visible = true
		_title.position = Vector2(f.x - f.title * 0.04, (m.y + f.y_list - font.get_height(f.title)) * 0.5)
		_title.size = Vector2.ZERO  # a label keeps a larger screen's size otherwise
	_names_top = 0
	_name_bands.clear()
	for i in _home_names.size():
		var n := _home_names[i]
		var grown := smoothstep(0.0, 1.0, _grow[i])
		var y := f.y_list + i * f.pitch
		n.visible = true
		n.modulate.a = 1.0
		n.drawn_px = lerpf(f.small, f.big, grown)
		n.live = grown
		n.position = Vector2(f.x, y + f.pitch * 0.5 + n.drawn_px * 0.36)
		_name_bands.append(Rect2(0.0, y, f.x2 - 22.0 * d, f.pitch))

	# A phone leaves out the world's description and finished count, which read as
	# confusing there. The endless best stays: nothing else shows it.
	var own_track: bool = info["kind"] == "own"
	var best := own_track and GameState.endless_best_dist > 0.0
	_sub.visible = best
	_sub.modulate.a = 1.0
	_sub.text = "endless best %dm" % int(GameState.endless_best_dist) if best else ""
	_sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	_font(_sub, f.sub)
	_sub.position = Vector2(f.x2, f.y_list + 3.0 * d)
	_sub.size = Vector2.ZERO
	var top := f.y_list + (30.0 * d if best else 0.0)
	var room := f.bar_y - 8.0 * d - top

	# Up to five levels make one column; more, and the settings, make two
	var names := _rows()
	f.columns = 2 if names.size() > 5 and not up else 1
	var lines := ceili(names.size() / float(f.columns))
	var tip := "" if own_track and not up else ScreenMode.tip()  # ten rows leave no room for it
	var tip_room := size.x - 2.0 * f.x if up else f.rows_width
	if _text_width(tip, f.note) > tip_room:
		tip = tip.replace(" to hide", "\nto hide")
	var tip_height := f.note * (0.6 + 1.4 * (tip.count("\n") + 1)) if tip != "" else 0.0
	# The home-screen line and the credit stand over the buttons, the rows above them
	room -= tip_height + f.note * 1.5
	var own := 10.0 * d if own_track else 0.0  # space above the paste and load rows
	f.step = minf((room - own) / lines, 52.0 * d)
	var col_gap := (26.0 if f.rows_width > 340.0 * d else 14.0) * d
	var col := (f.rows_width - col_gap * (f.columns - 1)) / f.columns
	_cells.clear()
	var px := mini(f.row, roundi(f.step * 0.5))
	var widest := 0.0
	for i in names.size():
		var value := _row_value(i)
		# Room for the mark on every row, so the size does not change with it
		widest = maxf(widest, _text_width("> %s" % names[i], px)
				+ (_text_width(value, px) + 8.0 * d if value != "" else 0.0)
				+ (_disc_room(px) if _row_medal(i) >= 0 else 0.0))
	px = _shrink(px, widest, col)
	for i in names.size():
		var line := i / f.columns
		var below := own if own_track and i >= CUSTOM_NAMES.size() else 0.0
		var cell := Rect2(f.x2 + (i % f.columns) * (col + col_gap), top + line * f.step + below, col, f.step)
		_cells.append(cell)
		var label := _sub_labels[i]
		var value := _values[i]
		var chosen := i == _played
		var color := Color.WHITE if chosen else Color(0.84, 0.84, 0.89)
		label.visible = true
		value.visible = true
		_font(label, px)
		_font(value, px)
		label.text = ("> %s" if chosen else "%s") % names[i]
		value.text = _row_value(i)
		label.position = cell.position + Vector2(0.0, (f.step - font.get_height(px)) * 0.5)
		value.size = Vector2(col, 0.0)
		value.position = label.position
		label.add_theme_color_override("font_color", color)
		value.add_theme_color_override("font_color", Color(color, 0.8))
		_place_disc(i, px)
	_rows_rect = Rect2(f.x2, top, f.rows_width, f.step * lines + own)
	var head := top - f.y_list  # the endless best over the rows
	_backdrop.shade_rows(Rect2(f.x2, f.y_list, f.rows_width, f.step * lines + own + head), 70.0 * d, names.size() > 3)
	_rule.visible = true
	_rule.color = Color(info["color"], 0.9)
	_rule.position = Vector2(f.x2 - 16.0 * d, f.y_list + 4.0 * d)
	_rule.size = Vector2(2.0 * d, head - 4.0 * d + f.step * lines + own)
	_split.visible = own_track
	_split.position = Vector2(f.x2, top + f.step * CUSTOM_NAMES.size() / 2.0 + own * 0.5)
	_split.size = Vector2(f.rows_width, maxf(1.0, d))
	_place_bar()
	_hint.text = tip
	_hint.visible = tip != ""
	_hint.position = Vector2(f.x if up else f.x2, f.bar_y - tip_height)
	_hint.size = Vector2.ZERO
	var credit_y := f.bar_y - tip_height - f.note * 1.5
	if up:
		_place_credit(Vector2(size.x * 0.5, credit_y), size.x)
	else:
		_place_credit(Vector2(f.x2 + f.rows_width * 0.5, credit_y), f.rows_width)

# Centred in a column of the given width, its top at y
func _place_credit(centre: Vector2, width: float):
	_credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credit.position = Vector2(centre.x - width * 0.5, centre.y)
	_credit.size = Vector2(width, 0.0)

# The size at which a text this wide at px fits the room, never under 12 points
func _shrink(px: int, width: float, room: float) -> int:
	return px if width <= room else maxi(roundi(12.0 * pixel_ratio), floori(px * room / width))

# The chosen world's tracks or the settings: beside the list, or under the
# world's name once opened in a narrow window.
func _place_rows(opened: bool, replaced: bool):
	var f := _fit
	var info: Dictionary = groups[_sel]
	var names := _rows()
	var shown := f.beside or replaced
	var top_y := f.y_list if f.beside else f.y_list + f.tall + f.row * 0.5
	var bottom := f.y_list + f.list_height if f.beside else f.y_hint
	if replaced and not f.touch:
		bottom -= f.note * 0.7  # the last row stands clear of the key hint
	var height := bottom - top_y
	var count := names.size()
	var step := clampf(height / maxi(1, count), f.row * 1.35, f.row * 1.75)
	if f.touch:
		step = TOUCH_ROW * pixel_ratio
	var more_height := f.note * 1.6 if step * count > height + 1.0 else 0.0
	var fit := clampi(int((height - more_height) / step), 1, count)
	var current := _track if opened else 0
	var top := clampi(current - fit / 2, 0, count - fit)
	if _rows_first >= 0:
		top = clampi(_rows_first, 0, count - fit)
		_rows_first = top
	_rows_top = top
	_row_step = step
	_rows_rect = Rect2(f.x2 - 12.0 * pixel_ratio, top_y, f.rows_width + 24.0 * pixel_ratio, step * fit) if shown else Rect2()
	_backdrop.shade_rows(_rows_rect, 120.0 * f.scale, count > 3)

	_rule.visible = f.beside
	_rule.color = Color(info["color"], 0.9 if opened else 0.35)
	_rule.position = Vector2(f.x2 - 22.0 * f.scale, top_y)
	_rule.size = Vector2(maxf(2.0, 2.0 * f.scale), step * fit)
	var above := CUSTOM_NAMES.size() - top
	_split.visible = shown and info["kind"] == "own" and above > 0 and above < fit
	_split.position = Vector2(f.x2, top_y + above * step)
	_split.size = Vector2(f.rows_width, maxf(1.0, pixel_ratio))

	for i in count:
		var label := _sub_labels[i]
		var value := _values[i]
		label.visible = shown and i >= top and i < top + fit
		value.visible = label.visible
		_discs[i].visible = false
		if not label.visible:
			continue
		var chosen := opened and i == _track
		var color := Color.WHITE if chosen else Color(0.72, 0.72, 0.78)
		label.text = ("> %s" if chosen else "%s") % names[i]
		# On touch each row is a band, its text in the middle
		var lift := (step - ThemeDB.fallback_font.get_height(f.row)) * 0.5 if f.touch else 0.0
		label.position = Vector2(f.x2, top_y + (i - top) * step + lift)
		value.text = _row_value(i)
		value.size = Vector2(f.rows_width, 0.0)
		value.position = label.position
		label.add_theme_color_override("font_color", color)
		value.add_theme_color_override("font_color", color)
		_place_disc(i, f.row)

	_more.visible = shown and fit < count
	_more.text = "%d of %d  -  more below" % [current + 1, count] if top + fit < count \
			else "%d of %d" % [current + 1, count]
	_more.position = Vector2(f.x2, top_y + fit * step)

func _bar_key() -> String:
	return str(_sel) + "|%d|%d|%d|%d|%s|%s|%s" % [_screen, int(Music.enabled), int(GameState.sfx_enabled), int(GameState.glow_enabled),
			_fit.bar_y, ScreenMode.button_label(), ScreenMode.button_shown()] \
			+ "|%s|%s" % [ScreenMode.turn_label(), ScreenMode.turn_shown()]

# The touch buttons along the bottom: back and start on the left, music, sound
# and glow on the right
func _place_bar():
	var f := _fit
	_bar_state = _bar_key()
	var d := pixel_ratio
	var texts := {
		"back": "Back", "start": "Start",
		"music": "Music on" if Music.enabled else "Music off",
		"sound": "Sound on" if GameState.sfx_enabled else "Sound off",
		"glow": "Glow on" if GameState.glow_enabled else "Glow off",
		"screen": ScreenMode.button_label(),
		"turn": ScreenMode.turn_label(),
	}
	var shown := {"back": _screen != SCREEN_HOME, "start": _screen == SCREEN_OWN,
			"music": true, "sound": true, "glow": true, "screen": ScreenMode.button_shown(),
			"turn": ScreenMode.turn_shown()}
	var from := 0.0
	var upto := size.x
	if f.phone:
		# Nothing to go back from
		shown["back"] = false
		shown["start"] = groups[_sel]["kind"] == "own"
		from = f.x2
		upto = f.x2 + f.rows_width
		if size.y > size.x:
			from = 8.0 * d
			upto = size.x - 8.0 * d
	var gap := 8.0 * d
	var pad := 20.0 * d
	var widths := {}
	var total := -gap
	for pass_no in 4:
		widths.clear()
		total = -gap
		for id in _buttons:
			_buttons[id].visible = f.touch and shown[id]
			if _buttons[id].visible:
				var px := roundi(14.0 * d) if f.phone else f.row
				_font(_buttons[id], px)
				_buttons[id].text = texts[id]
				# A short word such as "Full" still gets a finger's width
				widths[id] = maxf(_text_width(texts[id], px) + pad, TOUCH_ROW * d)
				total += widths[id] + gap
		# A narrow phone gets the short word on the screen button
		if total + (0.0 if f.phone else 28.0 * d) <= upto - from:
			break
		texts["screen"] = ScreenMode.button_label(true)
		pad = 12.0 * d
		if pass_no == 1:
			# Off still shows dimmed, as it always has
			texts["music"] = "Music"
			texts["sound"] = "Sound"
			texts["glow"] = "Glow"
		elif pass_no == 2:
			gap = 4.0 * d
			pad = 8.0 * d
	var margin := f.x if total + 2.0 * f.x <= size.x else 14.0 * d
	# Upright the buttons stand in the middle of the bottom
	if f.phone and size.y > size.x:
		from = (size.x - total) * 0.5
	var left := from if f.phone else margin
	var right := from + total if f.phone else size.x - margin
	for id in ["back", "start"]:
		if _buttons[id].visible:
			_buttons[id].position = Vector2(left, f.bar_y)
			_buttons[id].size = Vector2(widths[id], f.bar_h)
			left += widths[id] + gap
	var on := {"music": Music.enabled, "sound": GameState.sfx_enabled, "glow": GameState.glow_enabled, "screen": true, "turn": true}
	for id in ["turn", "screen", "glow", "sound", "music"]:
		if _buttons[id].visible:
			right -= widths[id]
			_buttons[id].position = Vector2(right, f.bar_y)
			_buttons[id].size = Vector2(widths[id], f.bar_h)
			right -= gap
			var dim := Color(0.72, 0.72, 0.78) if on[id] else Color(0.55, 0.55, 0.6)
			_buttons[id].add_theme_color_override("font_color", dim)

func _row_value(i: int) -> String:
	var info: Dictionary = groups[_sel]
	if info["kind"] == "settings":
		if SWITCHES[i] == "controls":
			return "Show"
		return "On" if _is_on(SWITCHES[i]) else "Off"
	if info["kind"] == "own":
		if i < CUSTOM_NAMES.size():
			return CUSTOM_DISPLAY[i][_cidx(i)]
		return "" if GameState.touch_active else SOURCE_KEYS[i - CUSTOM_NAMES.size()]
	var key := _level_key(info, i)
	var best := GameState.get_best_time(key)
	if best > 0.0:
		return GameState.format_time(best)
	return "done" if GameState.is_completed(key) else ""

# The medal of a row's best time, -1 for none and for a row that is no level
func _row_medal(i: int) -> int:
	var info: Dictionary = groups[_sel]
	if info["kind"] != "tracks":
		return -1
	return GameState.medal_for(GameState.get_best_time(_level_key(info, i)), GameState.par_of(info["tracks"][i]))

# The width a medal's disc and its gap take before the time
func _disc_room(px: int) -> float:
	return px * 1.05

# Just before the row's time, which ends at the right edge of its value
func _place_disc(i: int, px: int):
	var medal := _row_medal(i)
	var disc := _discs[i]
	disc.visible = medal >= 0
	if medal < 0:
		return
	var value := _values[i]
	disc.color = GameState.MEDAL_COLORS[medal]
	disc.size = Vector2.ONE * roundf(px * 0.6)
	disc.position = Vector2(value.position.x + value.size.x - _text_width(value.text, px) - _disc_room(px),
			value.position.y + (ThemeDB.fallback_font.get_height(px) - disc.size.y) * 0.5)

func _key(event, keycode) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode

func _input(event):
	if _controls:
		_input_controls(event)
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_input_touch(event)
		return
	if event is InputEventKey and event.pressed:
		_names_first = -1
		_rows_first = -1
	match _screen:
		SCREEN_HOME:
			_input_home(event)
		SCREEN_TRACKS:
			_input_tracks(event)
		SCREEN_SETTINGS, SCREEN_OWN:
			_input_settings(event)
	# While PROCEDURAL is the chosen name, opened or not, its two keys work
	if groups[_sel]["kind"] == "own":
		if _key(event, KEY_V):
			_import_share_code()
		elif _key(event, KEY_L):
			_open_load_dialog()

# A finger that stays put taps; one that moves scrolls the list it started on
func _input_touch(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if _pressed:
				return  # a second finger

			if not GameState.touch_active:
				# The first touch only brings up the touch controls
				GameState.set_touch_active(true)
				return
			if _touch_frame == Engine.get_process_frames():
				return
			_pressed = true
			_finger = event.index
			_dragging = false
			_drag_acc = 0.0
			_press_pos = ScreenMode.map_position(event.position)
			_press_in_rows = _rows_rect.has_point(_press_pos)
		elif _pressed and event.index == _finger:
			if not _dragging:
				_tap(_press_pos)
			_pressed = false
	elif _pressed and event.index == _finger:
		if not _dragging and ScreenMode.map_position(event.position).distance_to(_press_pos) > TAP_SLOP * pixel_ratio:
			_dragging = true
		if _dragging:
			_drag(ScreenMode.map_relative(event.relative).y)

func _drag(dy: float):
	if _fit.phone:
		return  # everything is on the screen
	var rows := _press_in_rows
	if not rows and _screen != SCREEN_HOME and not _fit.beside:
		return
	var unit := _row_step if rows else _names_step
	# The list follows the finger one whole row at a time
	_drag_acc -= dy
	while absf(_drag_acc) >= unit:
		var dir := 1 if _drag_acc > 0.0 else -1
		_drag_acc -= dir * unit
		var first := (_rows_top if rows else _names_top) + dir
		if first < 0:
			continue  # stored, -1 would send the list back to the chosen row
		if rows:
			_rows_first = first
		else:
			_names_first = first
		_place()

func _tap(at: Vector2):
	for id in _buttons:
		var b: Label = _buttons[id]
		if b.visible and Rect2(b.position, b.size).has_point(at):
			_press_button(id)
			return
	if _fit.phone:
		for i in _cells.size():
			if _cells[i].grow_individual(8.0 * pixel_ratio, 0.0, 8.0 * pixel_ratio, 0.0).has_point(at):
				_track = i
				_take_row()
				return
	elif _rows_rect.has_point(at):
		var row := _rows_top + int((at.y - _rows_rect.position.y) / _row_step)
		# Rows carry a mark only once their world is open
		var moved := _screen in [SCREEN_SETTINGS, SCREEN_OWN] and row != _track
		_track = row
		_take_row()
		# After a switch, so the Sounds row has the say; a paste or load row
		# starts a track or nothing
		if moved and _row_source() < 0:
			MenuSounds.tick()
		return
	for i in _name_bands.size():
		if _name_bands[i].has_point(at):
			if i != _sel:
				MenuSounds.tick()
			if _screen == SCREEN_HOME or i != _sel:
				_open_group(i)
			return

# A tap on the row _track
func _take_row():
	if groups[_sel]["kind"] == "tracks":
		_start_game()
	elif _row_source() >= 0:
		_take_source(_row_source())
	else:
		_adjust_setting(1)

func _press_button(id: String):
	match id:
		"back":
			_close_sub()
		"start":
			_start_game()
		"screen":
			ScreenMode.toggle()
		"turn":
			ScreenMode.turn()
		_:
			_flip(id)
	_place_bar()

func _is_on(id: String) -> bool:
	match id:
		"music":
			return Music.enabled
		"sound":
			return GameState.sfx_enabled
	return GameState.glow_enabled

func _flip(id: String):
	match id:
		"controls":
			_open_controls(false)
		"music":
			Music.toggle()
		"sound":
			GameState.flip_sounds()
		"glow":
			GameState.flip_glow()

func _input_home(event):
	if event.is_action_pressed("ui_down") or _key(event, KEY_S):
		_sel = (_sel + 1) % groups.size()
		_update_home()
		MenuSounds.tick()
	elif event.is_action_pressed("ui_up") or _key(event, KEY_W):
		_sel = (_sel - 1 + groups.size()) % groups.size()
		_update_home()
		MenuSounds.tick()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right") or _key(event, KEY_D):
		_open_group(_sel)

func _input_tracks(event):
	var count := _rows().size()
	if event.is_action_pressed("ui_down") or _key(event, KEY_S):
		_track = (_track + 1) % count
		_place()
		MenuSounds.tick()
	elif event.is_action_pressed("ui_up") or _key(event, KEY_W):
		_track = (_track - 1 + count) % count
		_place()
		MenuSounds.tick()
	elif event.is_action_pressed("ui_accept"):
		_start_game()
	elif event.is_action_pressed("ui_cancel") or _key(event, KEY_Q) or event.is_action_pressed("ui_left") or _key(event, KEY_A):
		_close_sub()

func _input_settings(event):
	var rows := _rows().size()
	if event.is_action_pressed("ui_down") or _key(event, KEY_S):
		_track = (_track + 1) % rows
		_place()
		MenuSounds.tick()
	elif event.is_action_pressed("ui_up") or _key(event, KEY_W):
		_track = (_track - 1 + rows) % rows
		_place()
		MenuSounds.tick()
	elif event.is_action_pressed("ui_right") or _key(event, KEY_D) or _key(event, KEY_X):
		_adjust_setting(1)
	elif event.is_action_pressed("ui_left") or _key(event, KEY_A) or _key(event, KEY_Z):
		_adjust_setting(-1)
	elif event.is_action_pressed("ui_accept"):
		if _screen == SCREEN_SETTINGS:
			_adjust_setting(1)
		elif _row_source() >= 0:
			_take_source(_row_source())
		else:
			_start_game()
	elif event.is_action_pressed("ui_cancel") or _key(event, KEY_Q):
		_close_sub()

# The paste or load row under the cursor as its place in SOURCES, or -1
func _row_source() -> int:
	return maxi(-1, _track - CUSTOM_NAMES.size()) if groups[_sel]["kind"] == "own" else -1

func _take_source(source: int):
	if source == 0:
		_import_share_code()
	else:
		_open_load_dialog()

func _adjust_setting(dir: int):
	# The chosen world's kind, not _screen: on touch the rows also take a tap
	# while the worlds are in charge
	if groups[_sel]["kind"] == "settings":
		_flip(SWITCHES[_track])
	elif _track < CUSTOM_NAMES.size():
		var opts: int = CUSTOM_OPTIONS[_track].size()
		GameState.custom_idx[_track] = (_cidx(_track) + dir + opts) % opts
		GameState.save_custom_idx()
	_place()

func _cidx(row: int) -> int:
	return clampi(GameState.custom_idx[row], 0, CUSTOM_OPTIONS[row].size() - 1)

# ---------------- screens ----------------

func _group_subtitle(g: int) -> String:
	var info: Dictionary = groups[g]
	var sub: String = info["sub"]
	var total: int = info["tracks"].size()
	if total > 0:
		var done := 0
		for t in total:
			if GameState.is_completed(_level_key(info, t)):
				done += 1
		if done > 0:
			# The no-break space keeps the count with its dash when the line wraps
			sub += "  -\u00a0%d/%d" % [done, total]
	if info["kind"] == "own" and GameState.endless_best_dist > 0.0:
		sub += "  -  endless best %dm" % int(GameState.endless_best_dist)
	return sub

# A new selection: its rows replace the old ones
func _update_home():
	_source_note = ["", ""]
	_build_rows()
	_place()

func _open_group(g: int):
	if g != _sel:
		_played = -1
	_sel = g
	GameState.menu_group = groups[g]["prefix"]
	_track = 0
	_rows_first = -1
	_source_note = ["", ""]
	_screen = _sub_screen(g)
	_build_rows()
	_place()

func _sub_screen(g: int) -> int:
	return {"settings": SCREEN_SETTINGS, "own": SCREEN_OWN}.get(groups[g]["kind"], SCREEN_TRACKS)

func _close_sub():
	_screen = SCREEN_HOME
	_place()

# ---------------- launching ----------------

func _start_game():
	MenuSounds.start()
	GameState.is_endless = false
	GameState.generated_content = ""
	GameState.endless_params = {}
	GameState.gen_params = {}
	GameState.menu_track = _track

	var info: Dictionary = groups[_sel]
	# A track of the player's own has no stable identity to record against
	GameState.record_key = "" if info["kind"] == "own" else _level_key(info, _track)
	GameState.record_par = 0.0 if info["kind"] == "own" else GameState.par_of(info["tracks"][_track])
	if info["kind"] == "own":
		var params := {
			"length": CUSTOM_OPTIONS[0][_cidx(0)],
			"min_height": 1,
			"max_height": CUSTOM_OPTIONS[1][_cidx(1)],
			"tunnel_weight": CUSTOM_OPTIONS[2][_cidx(2)],
			"narrow_weight": CUSTOM_OPTIONS[3][_cidx(3)],
			"gap_weight": CUSTOM_OPTIONS[5][_cidx(5)],
			"tunnel_lane_weight": CUSTOM_OPTIONS[6][_cidx(6)],
			"sharpness": CUSTOM_OPTIONS[7][_cidx(7)],
			"theme": CUSTOM_OPTIONS[4][_cidx(4)],
			"seed": randi(),
		}
		GameState.selected_group = params["theme"]
		if params["length"] == 0:
			GameState.is_endless = true
			params["length"] = 300  # the first piece; the level adds more as it is flown
			GameState.endless_params = params.duplicate()
		GameState.gen_params = params.duplicate()
		GameState.generated_content = LevelGenerator.generate(params)
	else:
		GameState.selected_group = info["theme"]
		GameState.selected_level = "res://Levels/%s.txt" % GameState.record_key

	get_tree().change_scene_to_file("res://Scenes/Game.tscn")

func _open_load_dialog():
	if OS.has_feature("web"):
		_ask_page("load", 1)
		return
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.txt ; Track Files"])
	dialog.title = "Load Track"
	dialog.size = Vector2i(600, 400)
	dialog.file_selected.connect(func(path: String): _play_text(FileAccess.get_file_as_string(path), 1))
	add_child(dialog)
	dialog.popup_centered()

func _import_share_code():
	if OS.has_feature("web"):
		_ask_page("paste", 0)
		return
	_play_text(DisplayServer.clipboard_get(), 0)

# The browser hands over the copied text or the picked file later, through the
# page's script
func _ask_page(what: String, source: int):
	_page_answer = JavaScriptBridge.create_callback(func(args):
		if args[0] != null:
			_play_text.call_deferred(str(args[0]), source))
	# Called directly: JavaScriptObject's call() would reach JavaScript's own
	# Function.call and lose the callback
	var page := JavaScriptBridge.get_interface("gaasTrack")
	if what == "paste":
		page.paste(_page_answer)
	else:
		page.load(_page_answer)

# A share code or a track's own rows; anything else starts nothing, and the row
# it came from says so
func _play_text(text: String, source: int):
	text = text.strip_edges(false, true)
	var params := GameState.decode_share_code(text)
	if params.is_empty() and not _is_track(text):
		# A narrow window shows no rows beside the worlds, so the world opens
		if _screen == SCREEN_HOME and not _fit.beside:
			_open_group(_sel)
		_source_note[source] = SOURCE_REFUSED[source]
		_place()
		return
	GameState.record_key = ""
	GameState.record_par = 0.0
	GameState.is_endless = false
	GameState.gen_params = params.duplicate()
	GameState.selected_group = params.get("theme", 1)
	GameState.generated_content = text if params.is_empty() else LevelGenerator.generate(params)
	GameState.menu_group = groups[_sel]["prefix"]
	GameState.menu_track = CUSTOM_NAMES.size() + source
	MenuSounds.start()
	get_tree().change_scene_to_file("res://Scenes/Game.tscn")

# Rows of tiles, two characters each: a height (a dot, a space or 1 to 9) and a
# mark (a dot, a space or T)
func _is_track(text: String) -> bool:
	var row := RegEx.create_from_string("^([. 1-9][. Tt])+$")
	var floors := 0
	for line in text.replace("\r", "").split("\n"):
		if line.strip_edges() == "":
			continue
		if row.search(line) == null:
			return false
		floors += 1
	return floors > 0 and text.length() > 2
