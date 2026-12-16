class_name CockpitDash
extends Control

# The bottom of the cockpit picture, for a phone and an upright tablet. The
# whole picture stretched over a phone's wide screen is squashed and hides the
# road, so this draws only the consoles, cut along their own outline. Its size
# is that of the whole picture at one scale in both directions, and whoever
# places it lets row `cut` lie on the screen's lower edge.
const PICTURE := Vector2(1920.0, 1080.0)
const LOWER_EDGE := 930.0  # just under the dials
# Left half of the outline in picture pixels, the right half mirrors it
const OUTLINE: Array[Vector2] = [Vector2(0, 788), Vector2(27, 762), Vector2(92, 746), Vector2(212, 758), Vector2(236, 790), Vector2(700, 790), Vector2(700, 778)]
const DISPLAY := Rect2(486, 853, 232, 74)  # for the time, over the left vent and switches
# Upright, the picture is this much of its width across the screen, down to its
# last row, and the time stands on the dark screen under the dials
const UPRIGHT_WIDTH := 1080.0
const UPRIGHT_TIME_ROW := 1020.0
const DARK_SCREEN := Color(0.000, 0.004, 0.016)

var texture: Texture2D
# Larger than LOWER_EDGE over a home bar: the part is lifted and the picture's
# own lower rows fill the gap
var cut := LOWER_EDGE:
	set(v):
		cut = v
		queue_redraw()
# Pixels under row `cut` to paint in the dark screen's color, over an upright
# screen's home bar, where the picture has no rows left
var below := 0.0:
	set(v):
		below = v
		queue_redraw()
# The time's own display; upright it has the dark screen
var show_display := true:
	set(v):
		show_display = v
		queue_redraw()

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	var k := size.x / PICTURE.x
	var outline := PackedVector2Array(OUTLINE)
	for i in range(OUTLINE.size() - 1, -1, -1):
		outline.append(Vector2(PICTURE.x - OUTLINE[i].x, OUTLINE[i].y))
	outline.append(Vector2(PICTURE.x, cut))
	outline.append(Vector2(0.0, cut))
	var at := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p in outline:
		at.append(p * k)
		uvs.append(p / PICTURE)
	draw_colored_polygon(at, Color.WHITE, uvs, texture)
	if below > 0.0:
		draw_rect(Rect2(0.0, cut * k, size.x, below), DARK_SCREEN)
	if not show_display:
		return

	var display := StyleBoxFlat.new()
	display.bg_color = Color(0.035, 0.028, 0.025)
	display.border_color = Color(0.62, 0.60, 0.57)
	display.set_border_width_all(maxi(1, roundi(2.4 * k)))
	display.set_corner_radius_all(roundi(6.0 * k))
	display.shadow_color = Color(0, 0, 0, 0.5)
	display.shadow_size = maxi(1, roundi(4.0 * k))
	draw_style_box(display, Rect2(DISPLAY.position * k, DISPLAY.size * k))
