class_name MenuBackdrop
extends Control

# The menu's background in three layers: the sky, the ship and its engine light.
# The ship is the Kestrel's own mesh, rendered ahead of time (raw/menu).

# focus: the share of the picture kept in view when the window cuts it (x, y);
# tall_x: the part that stands in the middle of an upright window
const SCENES := {
	"a": {"ship": Vector2(0.795, 0.735), "ship_w": 0.30, "focus": Vector2(0.70, 0.50), "tall_x": 0.70, "flow": 0.018, "pace": 0.085, "live": 0, "rows": Vector2(0.30, 0.72), "sway": 1.0},
	"b": {"ship": Vector2(0.765, 0.70), "ship_w": 0.46, "focus": Vector2(0.70, 0.50), "tall_x": 0.74, "flow": 0.020, "pace": 0.075, "live": 0, "rows": Vector2(0.45, 0.74), "sway": 1.6},
	"c": {"ship": Vector2(0.79, 0.60), "ship_w": 0.26, "focus": Vector2(0.70, 0.50), "tall_x": 0.72, "flow": 0.0, "pace": 1.0, "live": 1, "rows": Vector2(0.45, 0.66), "sway": 0.8},
	"d": {"ship": Vector2(0.789, 0.735), "ship_w": 0.26, "focus": Vector2(0.70, 0.55), "tall_x": 0.72, "flow": 0.0, "pace": 1.0, "live": 2, "rows": Vector2(0.50, 0.74), "sway": 1.0},
}

var scene: Dictionary
# With reduced motion nothing moves; the menu sets it every frame
var still := false:
	set(v):
		if v != still:
			still = v
			_move()
var calm := false  # behind the controls screen, whose words cross the whole window
var _sky := TextureRect.new()
var _mat := ShaderMaterial.new()
var _ship := TextureRect.new()
var _flame := TextureRect.new()
var _rows := ColorRect.new()
var _rows_mat := ShaderMaterial.new()
var _clock := 0.0
var _box := Rect2()

func _init(id: String):
	scene = SCENES[id]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [[_sky, "sky"], [_ship, "ship"], [_flame, "flame"]]:
		var r: TextureRect = part[0]
		r.texture = GameState.backdrop_picture(id, part[1])
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	_mat.shader = load("res://Scripts/menu_backdrop.gdshader")
	if scene["flow"] > 0.0:
		_mat.set_shader_parameter("flow", GameState.backdrop_picture(id, "flow"))
	_sky.material = _mat
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flame.material = add
	var soft := Shader.new()
	soft.code = "shader_type canvas_item; uniform vec2 box = vec2(400.0, 200.0); uniform float fade = 60.0; uniform float strength = 0.7;
void fragment() { vec2 e = min(UV, 1.0 - UV) * box / fade; vec2 k = smoothstep(vec2(0.0), vec2(1.0), e); COLOR = vec4(0.0, 0.0, 0.01, strength * k.x * k.y); }"
	_rows_mat.shader = soft
	_rows.material = _rows_mat
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)

# wide: the window is wider than tall; dark_to/clear_from: where the dark
# behind the list ends and where the picture shows clear, as shares of the window
func place(window: Vector2, wide: bool, dark_to: float, clear_from: float, touch: bool):
	size = window
	var tex := _sky.texture.get_size()
	var k := maxf(window.x / tex.x, window.y / tex.y) * 1.02
	var pic := tex * k
	var f: Vector2 = scene["focus"]
	var at := (window - pic) * f
	if not wide:
		at.x = clampf(window.x * 0.5 - pic.x * scene["tall_x"], window.x - pic.x, 0.0)
	_box = Rect2(at, pic)
	_mat.set_shader_parameter("window", window)
	_mat.set_shader_parameter("shade_x", Vector2(dark_to, clear_from))
	_mat.set_shader_parameter("shade", 0.84 if wide else 0.82)
	_mat.set_shader_parameter("shade_far", 0.0 if wide else 0.78)
	# Where fingers play, the buttons stand on the picture's foot
	_mat.set_shader_parameter("foot", 0.80 if touch else 0.55)
	_mat.set_shader_parameter("foot_y", Vector2(0.76, 0.88) if touch else Vector2(0.86, 0.97))
	_ship.modulate.v = 1.0 if wide else 0.42
	if calm:
		_mat.set_shader_parameter("shade_far", 0.62)
		_ship.modulate.v = 0.5
	_move()

func shade_rows(rect: Rect2, fade: float, long: bool):
	var strength: float = scene["rows"].y if long else scene["rows"].x
	_rows.visible = rect.size.x > 1.0 and strength > 0.0
	var r := rect.grow(fade)
	_rows.position = r.position
	_rows.size = r.size
	_rows_mat.set_shader_parameter("box", r.size)
	_rows_mat.set_shader_parameter("fade", fade)
	_rows_mat.set_shader_parameter("strength", strength)

func _process(delta: float):
	if not still:
		_clock += delta
		_move()

func _move():
	var t := _clock
	var h := _box.size.y
	var drift := Vector2(sin(t * 0.11), sin(t * 0.083 + 1.0)) * h * 0.004
	_sky.position = _box.position + drift
	_sky.size = _box.size
	_mat.set_shader_parameter("clock", t * scene["pace"] + 0.5)
	_mat.set_shader_parameter("flow_by", 0.0 if still else scene["flow"])
	_mat.set_shader_parameter("live", 0 if still else scene["live"])
	var sway: float = scene["sway"]
	var w: float = scene["ship_w"] * _box.size.x
	var ship_size := Vector2(w, w * _ship.texture.get_height() / _ship.texture.get_width())
	var off := Vector2(sin(t * 0.37) + 0.4 * sin(t * 0.91 + 2.0), sin(t * 0.53 + 0.6) + 0.35 * sin(t * 1.27)) * h * 0.0045 * sway
	for r in [_ship, _flame]:
		r.size = ship_size
		r.pivot_offset = ship_size * 0.5
		r.position = _box.position + _box.size * scene["ship"] - ship_size * 0.5 + off
		r.rotation = sin(t * 0.29 + 0.4) * 0.011 * sway
	_flame.modulate = Color(1, 1, 1) * (0.90 + 0.07 * sin(t * 23.0) + 0.05 * sin(t * 37.0 + 1.0)) * _ship.modulate.v if not still else Color(1, 1, 1) * 0.9 * _ship.modulate.v
