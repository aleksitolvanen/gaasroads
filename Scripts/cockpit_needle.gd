class_name CockpitNeedle
extends Control

# The right dial of the cockpit picture, as fractions of the picture so the
# needle stretches with it however the window is shaped.
const CENTER := Vector2(814.0 / 1428.0, 703.0 / 862.0)
const RADIUS := Vector2(30.5 / 1428.0, 33.0 / 862.0)
const MAX_SPEED := 30.0
const COLOR := Color(1.0, 0.45, 0.12)

var speed := 0.0:
	set(v):
		speed = v
		queue_redraw()

# Degrees clockwise from the right: lower left at 0, straight up at 15,
# lower right at 30.
static func angle_deg(spd: float) -> float:
	return 135.0 + 270.0 * clampf(spd / MAX_SPEED, 0.0, 1.0)

static func tip(spd: float, size: Vector2) -> Vector2:
	var a := deg_to_rad(angle_deg(spd))
	return (CENTER + Vector2(cos(a), sin(a)) * RADIUS) * size

func _init():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	var hub := CENTER * size
	var width := maxf(2.0, size.x * 0.0028)
	draw_line(hub, tip(speed, size), COLOR, width, true)
	draw_circle(hub, width * 1.1, COLOR)
