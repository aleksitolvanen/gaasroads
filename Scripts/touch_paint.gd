# How the touch controls look: the stick, the jump disc and the pause button.
# TouchControls draws them live and the controls screen draws them at rest, so
# the screen shows exactly what the player will see in a level.
class_name TouchPaint
extends RefCounted

const BASE := Color(0.55, 0.8, 1.0, 0.18)
const LIT := Color(0.55, 0.8, 1.0, 0.5)
const EDGE := Color(0.8, 0.92, 1.0, 0.6)

# o is the centre, r the radius, d the dots per point; vec is the thumb's
# offset as a share of r, gas is 1 for gas, -1 for brake
static func stick(ci: CanvasItem, o: Vector2, r: float, d: float, vec := Vector2.ZERO, gas := 0, active := false):
	ci.draw_circle(o, r, BASE)
	ci.draw_arc(o, r, 0, TAU, 48, EDGE, 2.0 * d, true)
	# Triangles mark gas above and brake below
	var tri := r * 0.2
	for s in [-1.0, 1.0]:
		var tip := o + Vector2(0, s * r * 0.8)
		var back := tip - Vector2(0, s * tri)
		var on: bool = (gas > 0 and s < 0.0) or (gas < 0 and s > 0.0)
		ci.draw_colored_polygon(PackedVector2Array([tip, back + Vector2(-tri, 0), back + Vector2(tri, 0)]), LIT if on else EDGE)
	ci.draw_circle(o + vec * r, r * 0.46, LIT if active else BASE)

static func jump(ci: CanvasItem, c: Vector2, r: float, d: float, font_px: int, held := false):
	var font := ThemeDB.fallback_font
	ci.draw_circle(c, r, LIT if held else BASE)
	ci.draw_arc(c, r, 0, TAU, 48, EDGE, 2.0 * d, true)
	var w := font.get_string_size("JUMP", HORIZONTAL_ALIGNMENT_CENTER, -1, font_px)
	ci.draw_string(font, c + Vector2(-w.x * 0.5, font_px * 0.35), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, Color.WHITE)

static func pause_button(ci: CanvasItem, rc: Rect2, d: float, held := false):
	ci.draw_rect(rc, LIT if held else Color(0.05, 0.08, 0.16, 0.7))
	ci.draw_rect(rc, EDGE, false, 2.0 * d)
	var bar := Vector2(rc.size.x * 0.14, rc.size.y * 0.4)
	for dx in [-0.17, 0.17]:
		ci.draw_rect(Rect2(rc.get_center() + Vector2(rc.size.x * dx, 0) - bar * 0.5, bar), Color.WHITE)
