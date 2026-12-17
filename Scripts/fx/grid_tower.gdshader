// The walls of The Grid's halls, towers, masts and sign posts. Their server
// racks are a picture, which costs less than working out each light. The roofs
// have a shader of their own (grid_roof).
//
// Mesh: UV place in the picture, COLOR.r seed, g 1 on a red beacon,
//       b share of lights on, a how bright the lit seams are
shader_type spatial;
render_mode unshaded;

// grid_racks.png: 8 cabinets by 32 units. R the wall, G steady lights,
// B blinking lights, A red lights
uniform sampler2D racks : filter_linear_mipmap, repeat_enable;
uniform vec3 wall_col : source_color = vec3(0.10, 0.12, 0.165);
uniform vec3 led_a : source_color = vec3(0.25, 0.85, 1.0);
uniform vec3 led_b : source_color = vec3(0.35, 1.0, 0.6);
uniform vec3 warn_col : source_color = vec3(1.0, 0.16, 0.08);
uniform vec3 seam_col : source_color = vec3(0.15, 0.6, 0.85);
uniform vec3 eye_col : source_color = vec3(1.0, 0.06, 0.04);

// A cabinet's width in metres, how many the picture shows, and the ground
const float CABINET = 3.4;
const float CABINETS = 8.0;
const float GROUND = -25.0;

// Across in lit seams, up in runs of the light on them
varying vec2 v_seam;
varying vec3 v_eye;
varying flat vec3 v_led;
varying flat vec3 v_warn;
varying flat vec3 v_wall;
varying flat vec3 v_seam_col;
varying flat float v_seam_wide;
varying flat vec2 v_blink;

void vertex() {
	float high = VERTEX.y - GROUND;
	vec3 rnd = fract(COLOR.r * vec3(371.3, 977.7, 91.9));
	v_blink = fract(TIME * vec2(0.5, 0.83) + rnd.xy);
	// A lit seam on every second, third or fourth cabinet edge
	float every = 2.0 + floor(rnd.z * 3.0);
	v_seam = vec2((UV.x * CABINETS + floor(rnd.x * 4.0)) / every, high / 46.0 - TIME * (0.18 + 0.2 * rnd.y));
	v_seam_wide = every * CABINET;
	v_seam_col = seam_col * COLOR.a;
	v_led = (rnd.z < 0.7 ? led_a : led_b) * COLOR.b * 1.7;
	v_warn = warn_col * COLOR.b * 1.7;
	v_wall = wall_col * (abs(NORMAL.x) > 0.5 ? 1.0 : 1.7) * (1.0 - COLOR.g);
	// The eye's light on what stands high, and a beacon's own
	v_eye = eye_col * mix(0.035 * smoothstep(0.0, 60.0, high), 0.7 + 0.9 * step(0.5, fract(TIME * 0.6 + rnd.x)), COLOR.g);
}

void fragment() {
	vec4 rack = texture(racks, UV, -0.6);
	// Blinking lights go out in waves up the wall, the red ones against them
	vec2 on = step(vec2(0.35), fract(v_blink + UV.y * vec2(1.8, -3.4)));
	vec3 c = v_wall * rack.r + v_led * (rack.g + rack.b * on.x) + v_warn * (rack.a * on.y);
	// Light runs up each seam in its own time
	float nth = floor(v_seam.x + 0.5);
	float off = abs(v_seam.x - nth) * v_seam_wide;
	float line = clamp(1.0 - (off - 0.05) / (0.07 + fwidth(v_seam.x) * v_seam_wide), 0.0, 1.0);
	float run = fract(v_seam.y + nth * 0.37);
	ALBEDO = c + v_seam_col * (line * (0.28 + max(run * 6.8 - 5.1, 0.0))) + v_eye;
}
