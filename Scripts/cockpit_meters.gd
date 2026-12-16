class_name CockpitMeters
extends Control

# Both speed meters, drawn into places the cockpit picture has for them: the
# needle on the right dial, and the lamps and number on the ledge over the middle
# dial. Everything is measured in the picture's own 1920 x 1080 pixels and stretched
# with it, so the meters sit in their frames however the window is shaped.
const PICTURE := Vector2(1920.0, 1080.0)
const MAX_SPEED := 30.0
const RED_FROM := 26  # the dial's own ticks turn red here
const AMBER := Color(1.0, 0.62, 0.16)
const RED := Color(1.0, 0.20, 0.10)
const UNLIT := Color(0.30, 0.20, 0.10, 0.55)
const NEEDLE := Color(1.0, 0.47, 0.13)
const DIGITS := Color(1.0, 0.80, 0.42)

# The right dial's face leans back in the picture: centre, then where one face
# radius to the right and one down land. Fitted to the painted ticks.
const FACE := Transform2D(Vector2(42.88, 0.0), Vector2(3.8, 35.19), Vector2(1095.44, 868.25))
const NEEDLE_TIP := 0.80  # short of the tick ring, which runs to 0.86
const SWEEP := 0.92       # the thin painted line outside the ticks

# Smallest size for the number, in pixels; a touch screen asks for 14 points
var min_text := 0.0
var speed := 0.0:
	set(v):
		speed = v
		queue_redraw()

func _init():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

static func angle(spd: float) -> float:
	return deg_to_rad(135.0 + 270.0 * clampf(spd / MAX_SPEED, 0.0, 1.0))

# Where the needle ends in a picture stretched to this size
static func tip(spd: float, picture_size: Vector2) -> Vector2:
	return FACE * (Vector2.from_angle(angle(spd)) * NEEDLE_TIP) * picture_size / PICTURE

func _face(v: Vector2) -> Vector2:
	return FACE * v * size / PICTURE

func _r(x0: float, y0: float, x1: float, y1: float) -> Rect2:
	var k := size / PICTURE
	return Rect2(Vector2(x0, y0) * k, Vector2(x1 - x0, y1 - y0) * k)

func _draw():
	_draw_dial()
	_draw_strip(_r(762, 803, 902, 814), 1, 15)
	_draw_strip(_r(1017, 803, 1157, 814), 16, 30)
	_draw_number(_r(925, 785, 994, 817))

func _draw_dial():
	var a := angle(speed)
	var unit := size.y / PICTURE.y
	# The painted line lights up as far as the needle has come
	var arc := PackedVector2Array()
	var from := angle(0.0)
	var steps := maxi(2, int((a - from) * 16.0))
	for i in steps + 1:
		var t := lerpf(from, a, float(i) / steps)
		arc.append(_face(Vector2(cos(t), sin(t)) * SWEEP))
	if speed > 0.2:
		draw_polyline(arc, Color(NEEDLE, 0.28), 4.5 * unit, true)
		draw_polyline(arc, Color(NEEDLE, 0.95), maxf(1.0, 1.6 * unit), true)
	var dir := Vector2(cos(a), sin(a))
	var side := Vector2(-dir.y, dir.x)
	var blade := PackedVector2Array([
		_face(dir * NEEDLE_TIP + side * 0.018), _face(dir * NEEDLE_TIP - side * 0.018),
		_face(-side * 0.095), _face(side * 0.095)])
	var drop := Vector2(1.6, 2.4) * unit
	var shadow := PackedVector2Array()
	for p in blade:
		shadow.append(p + drop)
	_fill(shadow, Color(0, 0, 0, 0.6))
	var glow := PackedVector2Array([_face(Vector2.ZERO), _face(dir * NEEDLE_TIP)])
	draw_polyline(glow, Color(NEEDLE, 0.22), 7.0 * unit, true)
	_fill(blade, NEEDLE)
	draw_line(_face(dir * 0.1), _face(dir * (NEEDLE_TIP - 0.05)), Color(1.0, 0.80, 0.55, 0.8), maxf(1.0, 1.2 * unit), true)
	_fill(_disc(0.19), Color(0.05, 0.05, 0.055))
	_fill(_disc(0.145), Color(0.42, 0.41, 0.39))
	_fill(_disc(0.085), Color(0.16, 0.16, 0.165))

func _disc(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 24:
		out.append(_face(Vector2.from_angle(TAU * i / 24.0) * r))
	return out

# A filled shape with a soft edge
func _fill(shape: PackedVector2Array, color: Color):
	draw_colored_polygon(shape, color)
	var edge := shape.duplicate()
	edge.append(shape[0])
	draw_polyline(edge, color, 1.0, true)

# One lamp per unit of speed, in whole pixels so every lamp is the same width.
# The leading lamp brightens as the speed climbs through its unit.
func _draw_strip(box: Rect2, first: int, last: int):
	var count := last - first + 1
	var pitch := maxf(2.0, floorf(box.size.x / count))
	var gap := maxf(1.0, roundf(pitch * 0.18))
	var top := roundf(box.position.y)
	var high := roundf(box.end.y) - top
	var left := roundf(box.get_center().x - (pitch * count - gap) * 0.5)
	var reach := clampf(speed - float(first - 1), 0.0, float(count)) * pitch
	if reach > 0.0:
		var halo := StyleBoxFlat.new()
		halo.draw_center = false
		halo.shadow_color = Color(AMBER, 0.26)
		halo.shadow_size = maxi(2, int(high * 0.8))
		draw_style_box(halo, Rect2(left, top, reach, high))
	for n in range(first, last + 1):
		var lit := clampf(speed - float(n - 1), 0.0, 1.0)
		var on := RED if n >= RED_FROM else AMBER
		var off := Color(on.r * 0.22, on.g * 0.16, on.b * 0.16)
		var at := Rect2(left + (n - first) * pitch, top, pitch - gap, high)
		draw_rect(at, off.lerp(on, lit))
		if lit > 0.0:
			draw_rect(Rect2(at.position.x, top + floorf(high * 0.2), at.size.x, maxf(1.0, roundf(high * 0.35))), Color(1, 0.93, 0.75, 0.42 * lit))

func _draw_number(box: Rect2):
	var font := ThemeDB.fallback_font
	var text := "%d" % speed
	# Digits stand 0.714 of the font size tall; they never outgrow the box
	var fs := int(minf(maxf(box.size.y * 0.80, min_text * 0.714), box.size.y * 0.97) / 0.714)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var cap := fs * 0.714
	var at := Vector2(box.get_center().x - w * 0.5, box.get_center().y + cap * 0.5)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, int(fs * 0.22)), Color(AMBER, 0.16))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DIGITS)
