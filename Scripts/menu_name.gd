# One world's name in the main menu. Its letters are drawn once per size into a
# small texture (menu_bake.gdshader); each frame is then one rectangle drawn by
# menu_text.gdshader. Until the first texture is ready the name is plain text.
# The node's position is the foot of the letters.
class_name MenuName
extends Control

const TEXT_SHADER := preload("res://Scripts/menu_text.gdshader")
const BAKE_SHADER := preload("res://Scripts/menu_bake.gdshader")

# Room around the letters for halos, flames and fireflies, in ems
const PAD := Vector2(0.6, 0.0)
const EM_H := 2.0
const FOOT := 0.85  # from the rectangle's bottom edge to the foot of the letters

var text := ""
var mode := 0
var col := Color.WHITE
var font: Font
var px := 0  # the size last asked of bake()
var drawn_px := 0.0: set = _set_drawn
var live := 0.0: set = _set_live  # 0 a resting name, 1 the chosen one

var _mat := ShaderMaterial.new()
var _quad := ColorRect.new()
var _em := Vector2.ZERO      # of the texture on screen
var _mask: SubViewport       # holds the texture on screen
var _letters: SubViewport    # the next texture's first pass
var _next: SubViewport       # and its second
var _next_em := Vector2.ZERO

func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	_quad.mouse_filter = MOUSE_FILTER_IGNORE
	_mat.shader = TEXT_SHADER
	_quad.material = _mat
	_quad.visible = false
	add_child(_quad)

# Draws the texture again at another size. The one on screen stays until the new
# one is ready, two frames later.
func bake(new_px: int):
	if new_px == px:
		return
	px = new_px
	_drop_next()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / px
	_next_em = Vector2(width + PAD.x * 2.0, EM_H)
	var pixels := Vector2i((_next_em * px).ceil())

	_letters = _view(pixels, SubViewport.UPDATE_ONCE)
	var ink := Node2D.new()
	var baseline := Vector2(PAD.x, EM_H - FOOT) * px
	ink.draw.connect(func():
		ink.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, new_px, Color.WHITE))
	_letters.add_child(ink)

	_next = _view(pixels, SubViewport.UPDATE_DISABLED)
	var sheet := ColorRect.new()
	sheet.size = pixels
	var bake_mat := ShaderMaterial.new()
	bake_mat.shader = BAKE_SHADER
	bake_mat.set_shader_parameter("src", _letters.get_texture())
	bake_mat.set_shader_parameter("em", _next_em)
	sheet.material = bake_mat
	_next.add_child(sheet)
	_after_frame(_blur)

func set_time(t: float):
	_mat.set_shader_parameter("t", t)

func _view(pixels: Vector2i, update: SubViewport.UpdateMode) -> SubViewport:
	var view := SubViewport.new()
	view.size = pixels
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = update
	add_child(view)
	return view

# A signal connection, unlike await, ends with the node if the menu closes first
func _after_frame(step: Callable):
	for pending in [_blur, _show]:
		if RenderingServer.frame_post_draw.is_connected(pending):
			RenderingServer.frame_post_draw.disconnect(pending)
	RenderingServer.frame_post_draw.connect(step, CONNECT_ONE_SHOT)

func _blur():
	_next.render_target_update_mode = SubViewport.UPDATE_ONCE
	_after_frame(_show)

func _show():
	_mat.set_shader_parameter("mask", _next.get_texture())
	_mat.set_shader_parameter("em", _next_em)
	_mat.set_shader_parameter("mode", mode)
	_mat.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	if _mask:
		_mask.queue_free()
	_letters.queue_free()
	_mask = _next
	_em = _next_em
	_next = null
	_letters = null
	_quad.visible = true
	_set_drawn(drawn_px)

func _drop_next():
	for view in [_letters, _next]:
		if view:
			view.queue_free()
	_letters = null
	_next = null

func _draw():
	if not _quad.visible and drawn_px > 0.0:
		draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(drawn_px),
				col.lerp(Color.WHITE, 0.15))

func _set_drawn(v: float):
	drawn_px = v
	_quad.size = _em * v
	_quad.position = Vector2(-PAD.x, -(EM_H - FOOT)) * v
	queue_redraw()

func _set_live(v: float):
	live = v
	_mat.set_shader_parameter("live", v)
