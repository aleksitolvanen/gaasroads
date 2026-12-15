// Nebula Run's tiles: see-through ice blocks. Frost creeps in from each
// tile's border by its own amount, each block has its own cracks, glints
// come and go as the view moves, and a slow colour drifts through the ice.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://Scripts/fx/tile_common.gdshaderinc"

uniform vec3 ice_col : source_color = vec3(0.76, 0.72, 1.0);
uniform vec3 deep_col : source_color = vec3(0.45, 0.32, 0.78);
uniform vec3 drift_col : source_color = vec3(0.25, 0.75, 0.9);
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float glow = 0.4;

void fragment() {
	bool top;
	vec2 q = tile_coords(top);
	vec2 cell = floor(q);
	vec2 f = q - cell;
	vec2 aa = fwidth(q);
	float rnd = hash12(cell);
	float rnd2 = hash12(cell + 19.7);
	vec2 d = min(f, 1.0 - f);
	vec2 wp = top ? v_world.xz : vec2(q.x * 2.0, v_world.y);

	float rough = texture(noise_tex, wp * 0.45).r;
	float wide = texture(noise_tex, wp * 0.02 + vec2(TIME * 0.006, TIME * 0.004)).r;

	// Frost: brightest on the border, reaching inward unevenly, farther on
	// some tiles than others. On a side it also marks each height step.
	float e = top ? min(d.x, d.y) : min(d.x, abs(fract(q.y + 0.5) - 0.5) * 0.5);
	float reach = (0.05 + 0.13 * rnd) * (0.5 + rough);
	float frost = smoothstep(reach, 0.0, e);
	float rim = max(band(d.x, 0.016, aa.x), top ? band(d.y, 0.016, aa.y) : 0.0);

	// Cracks: thin pale lines, a different piece of the noise for each tile.
	// The gradients are the tile's own: the jump of cuv at a tile border
	// would otherwise pick the smallest mip there and draw a line.
	vec2 cuv = turn(f, rnd) * 0.1 + hash22(cell + 5.3);
	float cn = textureGrad(noise_tex, cuv, dFdx(q) * 0.1, dFdy(q) * 0.1).r;
	float crack = (1.0 - smoothstep(0.0, 0.012, abs(cn - 0.5))) * step(0.4, rnd2) * (top ? 1.0 : 0.0);

	// Glints: a 12 x 12 grid of crystals on each tile, each lit only from
	// its own direction, so they flash as the ship moves
	vec2 gq = q * 12.0;
	vec2 gc = floor(gq);
	vec2 gr = hash22(gc);
	vec3 facet = normalize(vec3(gr.x - 0.5, 1.2, gr.y - 0.5));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - v_world);
	float glint = pow(max(dot(facet, normalize(to_eye + vec3(0.25 * sin(TIME * 0.7 + gr.x * 6.28), 1.0, 0.0))), 0.0), 220.0);
	// Gone where a crystal would be smaller than a pixel
	glint *= smoothstep(0.26, 0.06, length(fract(gq) - 0.5)) * clamp(0.06 / max(aa.x, aa.y), 0.0, 1.0) * (top ? 1.0 : 0.0);

	float tint = 1.0 + (rnd - 0.5) * 0.16;
	vec3 alb = ice_col * (0.9 + 0.32 * level) * tint * (0.48 + 0.2 * rough);
	// The drift: a teal cast that wanders through the lavender
	float cast = smoothstep(0.5, 0.72, wide) * 0.5;
	alb = mix(alb, drift_col * (0.9 + 0.32 * level) * 0.4, cast * 0.6);
	alb = mix(alb, vec3(0.5, 0.5, 0.86), max(frost * 0.75, rim * 0.95));
	alb = mix(alb, vec3(0.62, 0.68, 0.95), crack * 0.8);
	ALBEDO = alb;
	ALPHA = clamp(0.62 + 0.22 * max(frost, rim) + 0.2 * crack, 0.0, 1.0);
	ROUGHNESS = mix(0.05, 0.5, frost);
	NORMAL_MAP = texture(normal_tex, wp * 0.5).rgb;
	NORMAL_MAP_DEPTH = 0.6 * (1.0 - frost);
	SPECULAR = 0.8;
	RIM = 0.5;
	RIM_TINT = 0.3;
	vec3 em = mix(deep_col, drift_col, cast) * 0.3 * glow * (1.0 + 0.6 * cast);
	em += vec3(0.85, 0.9, 1.0) * glint * 1.8;
	EMISSION = em;
}
