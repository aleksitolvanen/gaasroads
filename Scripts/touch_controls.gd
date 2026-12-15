extends CanvasLayer

# Touch play for a phone held sideways: a stick under the left thumb steers
# (sideways) and gives gas or brake (up and down), and the whole right half of
# the screen jumps, held like Space. It presses the same ui_* actions the
# keyboard does, so the ship cannot tell the difference.
#
# Every finger is followed by its own index: one lifting never affects the
# role of the others. Also owns GameState.touch_active (set by a touch, cleared
# by a key press), the pause/restart/menu/go-on buttons and the turn-your-phone
# hint.

const STICK_RADIUS := 56.0  # points the thumb travels for a full push
# Stick thresholds as a share of that travel; the on value is where an action
# starts, the lower off value where it ends, so a wobble around one does not flicker.
const STEER_ON := 0.35
const STEER_OFF := 0.25
const PEDAL_ON := 0.55
const PEDAL_OFF := 0.40
# Gas or brake also needs the push to be at least this much up or down against
# its sideways part. A thumb steering hard sideways drifts upward at the end of
# its reach, and without this that drift changed speed in mid-jump.
const PEDAL_ON_SLANT := 0.75
const PEDAL_OFF_SLANT := 0.5

const BUTTON := 48.0  # touch targets in points
const PANEL_BUTTON := Vector2(220.0, 52.0)
const MIN_MARGIN := 12.0
const MIN_TEXT := 14.0
const GAME_SCENE := "res://Scenes/Game.tscn"
const MENU_SCENE := "res://Scenes/MainMenu.tscn"

# Safe-area insets in points (left, top, right, bottom): the notch, rounded
# corners and the home bar. Tests set these.
var insets := Vector4.ZERO
# Dots per point; 0 reads it from the display. Tests set this.
var scale_override := 0.0

var _stick_id := -1
var _origin := Vector2.ZERO
var _vec := Vector2.ZERO
var _steer := 0.0  # -1, 0 or 1
var _gas := 0
var _jump_ids := {}   # finger index -> true
var _button_ids := {} # finger index -> button name
var _held := {}       # action -> true while this layer presses it
var _paused := false
var _portrait := false
var _tree_held := false
var _view: Control
var _insets_msec := -100000

func _ready():
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Touches reach the game as screen events only; a mouse click copy of
	# each would also press the menu's and dialogs' buttons.
	Input.emulate_mouse_from_touch = false
	_view = TouchView.new()
	_view.owner_layer = self
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)

# Dots per point, as the HUD and these controls size themselves
func dots() -> float:
	if scale_override > 0.0:
		return scale_override
	return maxf(1.0, DisplayServer.screen_get_scale())

# A size in points as pixels, at least MIN_TEXT points when it is text
func px(points: float) -> float:
	return points * dots()

func text_px(points: float) -> int:
	return roundi(maxf(points, MIN_TEXT) * dots())

# Free space to keep from each edge in pixels, left, top, right, bottom
func margins() -> Vector4:
	var d := dots()
	var m := Vector4(MIN_MARGIN, MIN_MARGIN, MIN_MARGIN, MIN_MARGIN)
	return Vector4(maxf(m.x, insets.x), maxf(m.y, insets.y), maxf(m.z, insets.z), maxf(m.w, insets.w)) * d

func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _playing() -> bool:
	return get_tree().get_first_node_in_group("ship") != null

func _in_game() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == GAME_SCENE

func _ship():
	return get_tree().get_first_node_in_group("ship")

func _input(event):
	if event is InputEventKey:
		if event.pressed and not event.echo:
			GameState.set_touch_active(false)
		return
	if event is InputEventScreenTouch:
		var at := ScreenMode.map_position(event.position)
		if event.canceled or not event.pressed:
			_touch_up(event.index, at, not event.canceled)
		else:
			GameState.set_touch_active(true)
			_touch_down(event.index, at)
		_sync()
	elif event is InputEventScreenDrag:
		_touch_move(event.index, ScreenMode.map_position(event.position))
		_sync()

func _touch_down(index: int, pos: Vector2):
	if _stick_id == index or _jump_ids.has(index) or _button_ids.has(index):
		return
	var name := _button_at(pos)
	if name != "":
		_button_ids[index] = name
		return
	if not _playing() or _paused or _portrait:
		return
	if pos.x < _viewport_size().x * 0.5:
		if _stick_id == -1:
			_stick_id = index
			_origin = pos
			_vec = Vector2.ZERO
	else:
		_jump_ids[index] = true

func _touch_move(index: int, pos: Vector2):
	if index != _stick_id:
		return
	var reach := px(STICK_RADIUS)
	var off := pos - _origin
	# Past full travel the origin follows the thumb, so reversing needs only
	# the stick's own travel rather than the whole slide back
	if off.length() > reach:
		_origin = pos - off.normalized() * reach
		off = pos - _origin
	_vec = off / reach

func _touch_up(index: int, pos: Vector2, inside_counts: bool):
	if index == _stick_id:
		_stick_id = -1
		_vec = Vector2.ZERO
	_jump_ids.erase(index)
	if _button_ids.has(index):
		var name: String = _button_ids[index]
		_button_ids.erase(index)
		if inside_counts and _button_at(pos) == name:
			_activate(name)

# The decisions from the stick vector; hysteresis keeps what is already on
func steer_for(x: float, held: int) -> int:
	var ax := absf(x)
	var on := ax >= (STEER_OFF if held != 0 and signf(x) == held else STEER_ON)
	return int(signf(x)) if on else 0

func gas_for(v: Vector2, held: int) -> int:
	var ay := absf(v.y)
	var live := held != 0 and signf(-v.y) == held
	var need := PEDAL_OFF if live else PEDAL_ON
	var slant := PEDAL_OFF_SLANT if live else PEDAL_ON_SLANT
	if ay >= need and ay >= slant * absf(v.x):
		return int(signf(-v.y))
	return 0

func _sync():
	_steer = steer_for(_vec.x, _steer) if _stick_id != -1 else 0
	_gas = gas_for(_vec, _gas) if _stick_id != -1 else 0
	_set_action("ui_left", _steer < 0)
	_set_action("ui_right", _steer > 0)
	_set_action("ui_up", _gas > 0)
	_set_action("ui_down", _gas < 0)
	_set_action("ui_accept", not _jump_ids.is_empty())
	_view.queue_redraw()

func _set_action(action: String, on: bool):
	if _held.has(action) == on:
		return
	if on:
		_held[action] = true
		Input.action_press(action)
	else:
		_held.erase(action)
		Input.action_release(action)

func _release_all():
	_stick_id = -1
	_vec = Vector2.ZERO
	_jump_ids.clear()
	_button_ids.clear()
	_sync()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()

func _process(_delta):
	_read_insets()
	var size := _viewport_size()
	# The menu has its own touch layout for either orientation
	var upright := GameState.touch_active and size.y > size.x and _in_game()
	if upright != _portrait:
		_portrait = upright
		_release_all()
	# The game stands still while the phone is upright, as when paused
	# Set only when it changes: the share dialog pauses the tree on its own
	var want := _paused or _portrait
	if _in_game() and want != _tree_held:
		_tree_held = want
		get_tree().paused = want
	if not _playing() and (not _held.is_empty() or _stick_id != -1 or not _jump_ids.is_empty()):
		_release_all()
	_view.visible = GameState.touch_active and (_playing() or _portrait)
	if _view.visible:
		_view.queue_redraw()

# CSS safe-area insets, which a browser reports only to the page, not to the engine
func _read_insets():
	if not OS.has_feature("web") or Time.get_ticks_msec() - _insets_msec < 1000:
		return
	_insets_msec = Time.get_ticks_msec()
	var probe = JavaScriptBridge.eval("(function(){var d=document.createElement('div');d.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-left) env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom)';document.body.appendChild(d);var s=getComputedStyle(d);var r=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat).join(',');d.remove();return r;})()")
	var parts := str(probe).split(",")
	if parts.size() == 4:
		insets = ScreenMode.map_insets(Vector4(parts[0].to_float(), parts[1].to_float(), parts[2].to_float(), parts[3].to_float()))

# Buttons now on screen: name -> {rect, label}, in pixels
func buttons() -> Dictionary:
	var out := {}
	var size := _viewport_size()
	if _portrait and GameState.touch_active and ScreenMode.button_shown():
		# Under the turn-your-phone hint, for a phone whose rotation is locked
		var pb := PANEL_BUTTON * dots()
		var hint_bottom := size.y * 0.5 + text_px(20.0) * 1.2
		out["screen"] = {"rect": Rect2(Vector2((size.x - pb.x) * 0.5, hint_bottom + px(16.0)), pb), "label": ScreenMode.button_label().to_upper()}
		return out
	if not GameState.touch_active or not _playing() or _portrait:
		return out
	var m := margins()
	var b := px(BUTTON)
	if _paused:
		var pb := PANEL_BUTTON * dots()
		var gap := px(12.0)
		var list := [["resume", "RESUME"], ["restart", "RESTART"], ["glow", "GLOW ON" if GameState.glow_enabled else "GLOW OFF"], ["menu", "MENU"]]
		if ScreenMode.button_shown():
			list.append(["screen", ScreenMode.button_label().to_upper()])
		var y := size.y * 0.5 - (pb.y * list.size() + gap * (list.size() - 1)) * 0.5
		for n in list:
			out[n[0]] = {"rect": Rect2(Vector2((size.x - pb.x) * 0.5, y), pb), "label": n[1]}
			y += pb.y + gap
		return out
	if _in_game():
		out["pause"] = {"rect": Rect2(Vector2(size.x - m.z - b, m.y), Vector2(b, b)), "label": ""}
	var ship = _ship()
	if ship and ship.has_method("is_waiting") and ship.is_waiting():
		var gb := Vector2(160.0, 52.0) * dots()
		out["go_on"] = {"rect": Rect2(Vector2((size.x - gb.x) * 0.5, m.y), gb), "label": "GO ON"}
	return out

func _button_at(pos: Vector2) -> String:
	var b := buttons()
	var slop := px(6.0)
	for n in b:
		if b[n].rect.grow(slop).has_point(pos):
			return n
	return ""

func _activate(name: String):
	match name:
		"pause":
			_paused = true
			_release_all()
		"resume":
			_paused = false
		"glow":
			GameState.glow_enabled = not GameState.glow_enabled
		"restart":
			_paused = false
			_release_all()
			get_tree().paused = false
			get_tree().reload_current_scene()
		"screen":
			ScreenMode.toggle()
		"menu":
			_paused = false
			_release_all()
			get_tree().paused = false
			get_tree().change_scene_to_file(MENU_SCENE)
		"go_on":
			var ship = _ship()
			if ship and ship.has_method("skip_wait"):
				ship.skip_wait()
	_view.queue_redraw()

# Where the stick rests before a thumb lands, and the jump disc, in pixels
func idle_stick_center() -> Vector2:
	var size := _viewport_size()
	var m := margins()
	var r := px(STICK_RADIUS)
	return Vector2(m.x + r + px(16.0), size.y - m.w - r - px(16.0))

func jump_center() -> Vector2:
	var size := _viewport_size()
	var m := margins()
	var r := px(STICK_RADIUS)
	return Vector2(size.x - m.z - r - px(16.0), size.y - m.w - r - px(16.0))

class TouchView extends Control:
	var owner_layer

	func _draw():
		var t = owner_layer
		var d: float = t.dots()
		var font := ThemeDB.fallback_font
		var base := Color(0.55, 0.8, 1.0, 0.18)
		var lit := Color(0.55, 0.8, 1.0, 0.5)
		var edge := Color(0.8, 0.92, 1.0, 0.6)
		var size := get_viewport_rect().size
		if t._portrait:
			_draw_turn_hint(t, font, size)
			_draw_buttons(t, d, font, lit, edge)
			return
		if not t._playing():
			return
		if t._paused:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
			var tip: String = ScreenMode.tip()
			if tip != "" and t.buttons().has("screen"):
				var low: Rect2 = t.buttons()["screen"].rect
				var tfs: int = t.text_px(14.0)
				var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_CENTER, -1, tfs).x
				draw_string(font, Vector2(maxf(0.0, (size.x - tw) * 0.5), low.end.y + tfs * 1.6), tip, HORIZONTAL_ALIGNMENT_LEFT, size.x, tfs, Color(0.8, 0.85, 0.95))
		else:
			_draw_stick(t, d, base, lit, edge)
			_draw_jump(t, d, font, base, lit, edge)
		_draw_buttons(t, d, font, lit, edge)

	func _draw_buttons(t, d: float, font: Font, lit: Color, edge: Color):
		var held_buttons: Dictionary = {}
		for i in t._button_ids:
			held_buttons[t._button_ids[i]] = true
		var buttons: Dictionary = t.buttons()
		for n in buttons:
			var rc: Rect2 = buttons[n].rect
			draw_rect(rc, lit if held_buttons.has(n) else Color(0.05, 0.08, 0.16, 0.7))
			draw_rect(rc, edge, false, 2.0 * d)
			if n == "pause":
				var bar := Vector2(rc.size.x * 0.14, rc.size.y * 0.4)
				for dx in [-0.17, 0.17]:
					draw_rect(Rect2(rc.get_center() + Vector2(rc.size.x * dx, 0) - bar * 0.5, bar), Color.WHITE)
			else:
				var fs: int = t.text_px(16.0)
				var w := font.get_string_size(buttons[n].label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
				draw_string(font, rc.get_center() + Vector2(-w.x * 0.5, fs * 0.35), buttons[n].label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

	func _draw_stick(t, d: float, base: Color, lit: Color, edge: Color):
		var r: float = t.px(t.STICK_RADIUS)
		var active: bool = t._stick_id != -1
		var o: Vector2 = t._origin if active else t.idle_stick_center()
		draw_circle(o, r, base)
		draw_arc(o, r, 0, TAU, 48, edge, 2.0 * d, true)
		# Triangles mark gas above and brake below
		var tri := r * 0.2
		for s in [-1.0, 1.0]:
			var tip := o + Vector2(0, s * r * 0.8)
			var back := tip - Vector2(0, s * tri)
			var on: bool = (t._gas > 0 and s < 0.0) or (t._gas < 0 and s > 0.0)
			draw_colored_polygon(PackedVector2Array([tip, back + Vector2(-tri, 0), back + Vector2(tri, 0)]), lit if on else edge)
		draw_circle(o + t._vec * r, r * 0.46, lit if active else base)

	func _draw_jump(t, d: float, font: Font, base: Color, lit: Color, edge: Color):
		var r: float = t.px(t.STICK_RADIUS)
		var c: Vector2 = t.jump_center()
		draw_circle(c, r, lit if not t._jump_ids.is_empty() else base)
		draw_arc(c, r, 0, TAU, 48, edge, 2.0 * d, true)
		var fs: int = t.text_px(16.0)
		var w := font.get_string_size("JUMP", HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, c + Vector2(-w.x * 0.5, fs * 0.35), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

	func _draw_turn_hint(t, font: Font, size: Vector2):
		var fs: int = t.text_px(20.0)
		var text := "Turn your phone sideways"
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		var pad := float(fs)
		var box := Rect2(Vector2((size.x - w.x) * 0.5 - pad, size.y * 0.5 - fs * 1.2), Vector2(w.x + pad * 2.0, fs * 2.4))
		box.position.x = maxf(box.position.x, 0.0)
		box.size.x = minf(box.size.x, size.x)
		draw_rect(box, Color(0.03, 0.05, 0.12, 0.92))
		draw_rect(box, Color(0.8, 0.92, 1.0, 0.6), false, 2.0 * t.dots())
		draw_string(font, Vector2(box.position.x + (box.size.x - w.x) * 0.5, box.get_center().y + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, fs, Color(0.9, 0.8, 0.5))
