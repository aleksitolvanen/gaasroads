# The game's controls on one screen: keys for a keyboard, or the stick, the jump
# half and the pause button at their true places on a phone held sideways.
# Lies over the menu, which opens it and closes it.
class_name ControlsView
extends Control

const GOLD := Color(0.95, 0.82, 0.5)
const GREY := Color(0.78, 0.78, 0.84)
const LIT := Color(0.55, 0.8, 1.0, 0.5)
const EDGE := Color(0.8, 0.92, 1.0, 0.6)

# Keys, what they do, then notes in the order they give way when room runs out
const ROWS := [
	{"keys": [KEY_LEFT, KEY_RIGHT], "also": [KEY_A, KEY_D], "name": "Steer", "notes": ["A and D work too."]},
	{"keys": [KEY_UP, KEY_DOWN], "also": [KEY_W, KEY_S], "name": "Faster, slower",
			"notes": ["The speed stays when you let go.", "W and S work too."]},
	{"keys": [KEY_SPACE], "also": [], "name": "Jump",
			"notes": ["Steer first: you cannot turn in the air.", "Hold it to jump again on every landing."]},
	{"keys": [KEY_ESCAPE], "also": [KEY_Q], "name": "Back to the menu", "notes": []},
]

var first_time := true
var boxes: Array = []  # [text, Rect2, px] of every text drawn, for the layout check
var dots := 1.0
var _font: Font
var _lit := ""

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 1
	mouse_filter = MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func _process(_delta):
	var now := ""
	for row in ROWS:
		for key in row["keys"] + row["also"]:
			now += "1" if Input.is_key_pressed(key) else "0"
	if now != _lit:
		_lit = now
		queue_redraw()

func _text(at: Vector2, text: String, px: int, color: Color, align := 0.0) -> float:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pos := at - Vector2(w * align, 0.0)
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	boxes.append([text, Rect2(pos - Vector2(0, px * 0.8), Vector2(w, px * 1.02)), px])
	return w

func _width(text: String, px: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

func _draw():
	boxes.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0.01, 0.4))
	if not GameState.touch_active:
		_draw_keys()
	elif size.x > size.y:
		_draw_sideways()
	else:
		_draw_upright()

# ---------------- keyboard ----------------

func _draw_keys():
	var d := dots
	var s := minf(size.y / 720.0, size.x / 900.0)
	var at := func(at_720: float, floor_points: float) -> int: return roundi(maxf(at_720 * s, floor_points * d))
	var title: int = at.call(64.0, 26.0)
	var name_px: int = at.call(29.0, 15.0)
	var note: int = at.call(17.0, 12.0)
	var go: int = at.call(23.0, 14.0)
	var status: float = maxf(11.5 * minf(size.y / 720.0, size.x / 900.0), 11.0 * d) * 3.4
	var key: float = maxf(58.0 * s, 28.0 * d)
	var gap: float = key * 0.14
	var caps := key * 2.0 + gap
	var x := maxf(14.0 * d, minf((size.x - 820.0 * s) * 0.5, 214.0 * s))
	var text_x := x + caps + maxf(28.0 * s, 12.0 * d)
	var room := minf(size.x - text_x - 12.0 * d, maxf(400.0 * s, 250.0 * d))
	# Notes: one line of what fits, or two lines when the window is tall
	var lines := []
	var most := 0
	for row in ROWS:
		var own: Array = []
		var line := ""
		for part in row["notes"]:
			if _width(line + " " + part, note) <= room:
				line = (line + " " + part).strip_edges()
			else:
				if line != "":
					own.append(line)
				line = part if _width(part, note) <= room else ""
		if line != "":
			own.append(line)
		lines.append(own)
		most = maxi(most, own.size())
	var foot := go * 1.7 + status
	var top := maxf(34.0 * s, 8.0 * d)
	var show_title := true
	var pitch := 0.0
	while true:
		var head := title * 1.5 + note * 1.2 if show_title else 0.0
		var need := maxf(key * 1.18, name_px * 1.2 + note * 1.35 * most + note * 0.35)
		var left := size.y - top - head - foot
		pitch = minf(maxf(104.0 * s, need * 1.2), left / ROWS.size())
		if pitch >= need:
			top += (left - pitch * ROWS.size()) * 0.4
			break
		if show_title and most <= 1:
			show_title = false
		elif most > 0:
			most -= 1
		else:
			break
	if show_title:
		_text(Vector2(x - title * 0.04, top + title * 0.8), "GaasRoads", title, GOLD)
		_text(Vector2(x, top + title * 1.0 + note * 0.9), "a skyway racer", note, GREY)
		top += title * 1.5 + note * 1.2
	for i in ROWS.size():
		var y := top + i * pitch
		var row: Dictionary = ROWS[i]
		_keys(row, Vector2(x, y), key, gap, caps)
		var own: Array = lines[i].slice(0, most)
		var block: float = name_px + note * 1.35 * own.size()
		var ty: float = y + (key - block) * 0.5 + name_px * 0.8
		_text(Vector2(text_x, ty), row["name"], name_px, Color.WHITE)
		for j in own.size():
			_text(Vector2(text_x, ty + name_px * 0.3 + note * (1.0 + 1.35 * j)), own[j], note, GREY)
	_text(Vector2(x, size.y - status - go * 0.5), "Press Space to start" if first_time else "Press Space to go back", go, GOLD)

func _keys(row: Dictionary, at: Vector2, key: float, gap: float, caps: float):
	var keys: Array = row["keys"]
	for i in keys.size():
		var wide := caps if keys[i] == KEY_SPACE else key
		var rc := Rect2(at + Vector2(i * (key + gap), 0), Vector2(wide, key))
		var down: bool = Input.is_key_pressed(keys[i]) or (i < row["also"].size() and Input.is_key_pressed(row["also"][i]))
		var box := StyleBoxFlat.new()
		box.bg_color = LIT if down else Color(0.1, 0.14, 0.2, 0.92)
		box.border_color = EDGE
		box.set_border_width_all(maxi(1, roundi(key * 0.035)))
		box.border_width_bottom = maxi(2, roundi(key * 0.09))
		box.set_corner_radius_all(roundi(key * 0.16))
		draw_style_box(box, rc)
		var c := rc.get_center() - Vector2(0, key * 0.03)
		match keys[i]:
			KEY_LEFT: _arrow(c, Vector2.LEFT, key * 0.2)
			KEY_RIGHT: _arrow(c, Vector2.RIGHT, key * 0.2)
			KEY_UP: _arrow(c, Vector2.UP, key * 0.2)
			KEY_DOWN: _arrow(c, Vector2.DOWN, key * 0.2)
			_:
				var word := "Space" if keys[i] == KEY_SPACE else "Esc"
				var px := maxi(roundi(key * 0.34), roundi(10.0 * dots))
				draw_string(_font, c + Vector2(-_width(word, px) * 0.5, px * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)

func _arrow(c: Vector2, dir: Vector2, r: float, color := Color.WHITE):
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([c + dir * r, c - dir * r * 0.7 + side * r, c - dir * r * 0.7 - side * r]), color)

# ---------------- phone ----------------

func _draw_sideways():
	var d: float = TouchControls.dots()
	var m: Vector4 = TouchControls.margins()
	var r: float = TouchControls.px(TouchControls.STICK_RADIUS)
	var pt := func(p: float) -> int: return roundi(p * d)
	var mid := size.x * 0.5
	# The whole right half jumps, so the whole half is lit
	draw_rect(Rect2(mid, 0, mid, size.y), Color(0.55, 0.8, 1.0, 0.07))
	draw_line(Vector2(mid, 0), Vector2(mid, size.y), Color(EDGE, 0.25), d)
	TouchPaint.stick(self, TouchControls.idle_stick_center(), r, d)
	TouchPaint.jump(self, TouchControls.jump_center(), r, d, TouchControls.text_px(16.0))
	var b: float = TouchControls.px(TouchControls.BUTTON)
	var pause := Rect2(Vector2(size.x - m.z - b, m.y), Vector2(b, b))
	TouchPaint.pause_button(self, pause, d)
	var name_px: int = pt.call(20.0)
	var note: int = pt.call(14.0)
	var title: int = pt.call(30.0)
	var low := size.y < 350.0 * d
	var left := m.x + 16.0 * d
	var right := size.x - m.z - 16.0 * d
	_text(Vector2(pause.position.x - 10.0 * d, pause.get_center().y + note * 0.35), "Pause, restart, menu", note, GREY, 1.0)
	_text(Vector2(left, m.y + title * 0.95), "GaasRoads", title, GOLD)
	var notes_l := ["Push sideways to steer.", "Up is faster, down is slower.", "The speed stays when you let go."]
	var notes_r := ["Touch anywhere on this half.", "Steer first: you cannot turn in the air.", "Hold to jump again on every landing."]
	if low:
		notes_l.pop_back()
		notes_r.pop_back()
	var step := note * 1.45
	var y: float = TouchControls.idle_stick_center().y - r - 14.0 * d - step * (notes_l.size() - 1)
	_text(Vector2(left, y - note * 1.6), "Steer and speed", name_px, Color.WHITE)
	_text(Vector2(right, y - note * 1.6), "Jump", name_px, Color.WHITE, 1.0)
	for i in notes_l.size():
		_text(Vector2(left, y + i * step), notes_l[i], note, GREY)
		_text(Vector2(right, y + i * step), notes_r[i], note, GREY, 1.0)
	_go(Vector2(mid, size.y - m.w - 14.0 * d), pt.call(18.0), 12.0 * d)

func _go(at: Vector2, px: int, pad: float):
	var text := "Tap to start" if first_time else "Tap to go back"
	var w := _width(text, px)
	draw_rect(Rect2(at.x - w * 0.5 - pad, at.y - px * 0.8 - pad * 0.7, w + pad * 2.0, px + pad * 1.4), Color(0.02, 0.03, 0.06, 0.9))
	_text(at, text, px, GOLD, 0.5)

func _draw_upright():
	var d: float = TouchControls.dots()
	var m: Vector4 = TouchControls.margins()
	var pt := func(p: float) -> int: return roundi(p * d)
	var x := maxf(m.x, 22.0 * d)
	var wide := minf(size.x - x * 2.0, 520.0 * d)
	var title: int = pt.call(36.0)
	var name_px: int = pt.call(18.0)
	var note: int = pt.call(14.0)
	var phone_h := minf(wide * 0.47, size.y * 0.27)
	var phone := Rect2(0, 0, phone_h / 0.47, phone_h)
	var rows := [["Left thumb: steer and speed", ["Push sideways to steer.", "Up is faster, down is slower.", "The speed stays when you let go."]],
			["Right half: jump", ["Steer first: you cannot turn in the air.", "Hold to jump again on every landing."]],
			["Top right: pause, restart, menu", []]]
	var tall := func(keep: int) -> float:
		var h := title * 1.3 + name_px * 2.0 + phone_h + 20.0 * d
		for row in rows:
			h += name_px * 1.25 + note * 1.45 * mini(keep, row[1].size()) + 14.0 * d
		return h + 46.0 * d
	var keep := 3
	while keep > 0 and tall.call(keep) > size.y - m.y - m.w:
		keep -= 1
	var y: float = m.y + maxf(0.0, (size.y - m.y - m.w - tall.call(keep)) * 0.4)
	_text(Vector2(x, y + title * 0.9), "GaasRoads", title, GOLD)
	y += title * 1.3
	_text(Vector2(x, y + name_px), "Turn your phone sideways", name_px, Color.WHITE)
	y += name_px * 2.0
	phone.position = Vector2(x + (wide - phone.size.x) * 0.5, y)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.05, 0.1, 0.9)
	box.border_color = EDGE
	box.set_border_width_all(roundi(2.0 * d))
	box.set_corner_radius_all(roundi(14.0 * d))
	draw_style_box(box, phone)
	draw_rect(Rect2(phone.position + Vector2(phone.size.x * 0.5, 2.0 * d), Vector2(phone.size.x * 0.5 - 8.0 * d, phone.size.y - 4.0 * d)), Color(0.55, 0.8, 1.0, 0.1))
	var r := phone.size.y * 0.2
	TouchPaint.stick(self, phone.position + Vector2(r * 1.5, phone.size.y - r * 1.45), r, d * 0.5)
	TouchPaint.jump(self, phone.position + Vector2(phone.size.x - r * 1.5, phone.size.y - r * 1.45), r, d * 0.5, roundi(r * 0.5))
	var b := phone.size.y * 0.17
	TouchPaint.pause_button(self, Rect2(phone.position + Vector2(phone.size.x - b - 9.0 * d, 8.0 * d), Vector2(b, b)), d * 0.5)
	y = phone.end.y + 20.0 * d
	for row in rows:
		_text(Vector2(x, y + name_px), row[0], name_px, Color.WHITE)
		y += name_px * 1.25
		for i in mini(keep, row[1].size()):
			_text(Vector2(x, y + note * 1.1), row[1][i], note, GREY)
			y += note * 1.45
		y += 14.0 * d
	_go(Vector2(size.x * 0.5, size.y - m.w - 16.0 * d), pt.call(18.0), 12.0 * d)
