# A medal as a filled circle: drawn, so it needs no glyph in the font.
class_name MedalDisc
extends Control

var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	draw_circle(size * 0.5, minf(size.x, size.y) * 0.5, color, true, -1.0, true)
