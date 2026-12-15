extends Node

# Debug status line (bottom right) plus the global toggles (N/B/P/E/G).
# Lives outside GameState so the save/session module stays UI-free.

# The line was rewritten, so its width may have changed
signal text_changed

var _label: Label
var _init := false
var _s_music := false
var _s_sfx := true
var _s_mode := false
var _s_ap := false
var _s_ship := -1
var _s_glow := true

func _ready():
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.anchor_left = 1
	_label.anchor_right = 1
	_label.anchor_top = 1
	_label.anchor_bottom = 1
	reset_size()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(_label)

func _process(_delta):
	# Rebuild the status line only when a flag actually changed
	if _init and Music.enabled == _s_music and GameState.sfx_enabled == _s_sfx \
			and GameState.classical_mode == _s_mode and GameState.autopilot == _s_ap \
			and GameState.ship_style == _s_ship and GameState.glow_enabled == _s_glow:
		return
	_init = true
	_s_music = Music.enabled
	_s_sfx = GameState.sfx_enabled
	_s_mode = GameState.classical_mode
	_s_ap = GameState.autopilot
	_s_ship = GameState.ship_style
	_s_glow = GameState.glow_enabled
	var music_str := "ON" if _s_music else "OFF"
	var sfx_str := "ON" if _s_sfx else "OFF"
	var mode_str := "Classical" if _s_mode else "Normal"
	var ap_str := " | AUTOPILOT" if _s_ap else ""
	var ship_str := "" if _s_ship == 0 else " | Ship: %s" % ShipDesigns.STYLE_NAMES[_s_ship]
	var glow_str := "ON" if _s_glow else "OFF"
	_label.text = "Music: %s | Sounds: %s | Glow: %s | Mode: %s%s%s" % [music_str, sfx_str, glow_str, mode_str, ap_str, ship_str]
	text_changed.emit()

# The line lists keyboard toggles, so a touch game in play hides it
func set_hidden(hidden: bool):
	_label.visible = not hidden

func line_width(font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

# The menu sizes the line with the rest of its text, wrapped to two lines when
# the window is narrower than the line.
func fit(font_size: int, lines: int, window_width: float):
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", Color(0.68, 0.68, 0.74))
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if lines > 1 else TextServer.AUTOWRAP_OFF
	_label.offset_left = -minf(60.0 * font_size, window_width - 0.7 * font_size)
	_label.offset_right = -0.7 * font_size
	_label.offset_top = -(0.5 + 1.4 * lines) * font_size

# The size it has everywhere but the menu
func reset_size():
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55, 0.7))
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.offset_left = -520
	_label.offset_right = 0
	_label.offset_top = -24
	_label.offset_bottom = 0

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_N:
			GameState.sfx_enabled = not GameState.sfx_enabled
		elif event.keycode == KEY_B:
			GameState.classical_mode = not GameState.classical_mode
		elif event.keycode == KEY_P:
			GameState.autopilot = not GameState.autopilot
		elif event.keycode == KEY_E:
			GameState.ship_style = (GameState.ship_style + 1) % ShipDesigns.STYLE_COUNT
		elif event.keycode == KEY_G:
			GameState.glow_enabled = not GameState.glow_enabled
