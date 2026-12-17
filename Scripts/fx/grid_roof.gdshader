// The roofs of The Grid's halls and towers: cooling fans that turn, with a lit
// rim, and a lit edge round the roof.
//
// Mesh: UV metres from the roof's middle, UV2 half its size, COLOR as in
//       grid_tower.gdshader
shader_type spatial;
render_mode unshaded;

uniform vec3 wall_col : source_color = vec3(0.10, 0.12, 0.165);
uniform vec3 seam_col : source_color = vec3(0.15, 0.6, 0.85);
uniform vec3 eye_col : source_color = vec3(1.0, 0.06, 0.04);

// A fan and its room, in metres
const float FAN = 5.2;

varying flat vec2 v_fans;
varying flat vec2 v_turn;
varying flat vec3 v_top;

void vertex() {
	float a = TIME * (2.0 + 2.0 * fract(COLOR.r * 371.3));
	v_turn = vec2(cos(a), sin(a));
	v_top = mix(wall_col * 0.8, eye_col, COLOR.g);
	// 0.8 m or more stay free round the fans, and a mast's top has none
	v_fans = floor((UV2 * 2.0 - 1.6) / FAN);
}

void fragment() {
	vec2 px = fwidth(UV);
	float aa = max(px.x, px.y);
	vec2 at = UV / FAN + v_fans * 0.5;
	vec2 cell = floor(at);
	vec2 f = (at - cell - 0.5) * FAN;
	// Neighbours turn against each other
	f.x *= 1.0 - 2.0 * mod(cell.x + cell.y, 2.0);
	float r = length(f);
	float s = (f.y * v_turn.x - f.x * v_turn.y) / max(r, 0.01);
	// sin(5a) of a blade's angle from its sine: five blades without an atan
	float blade = smoothstep(-0.2, 0.2, s * (5.0 + s * s * (16.0 * s * s - 20.0))) * smoothstep(0.4, 0.6, r);
	float sharp = clamp(1.5 - aa * 1.6, 0.0, 1.0);
	vec3 fan = mix(v_top, vec3(0.004, 0.006, 0.01) + wall_col * mix(0.6, blade * 1.2, sharp), 1.0 - smoothstep(2.0 - aa, 2.0 + aa, r));
	float rim = (1.0 - smoothstep(0.0, aa + 0.09, abs(r - 2.1))) * sharp;
	vec2 in_row = step(vec2(0.0), cell) * step(cell + 0.5, v_fans);
	vec2 room = (UV2 - abs(UV)) / max(px, vec2(1e-5));
	float edge = 1.0 - smoothstep(0.6, 1.8, min(room.x, room.y));
	float fans = in_row.x * in_row.y;
	ALBEDO = mix(v_top, fan, fans) + seam_col * ((rim * fans + edge) * 0.35);
}
