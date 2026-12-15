// The Grid's tiles: circuit boards. Each tile shows the board turned or
// mirrored its own way and lit at its own level, and a packet of light runs
// along the traces from pad to pad.
shader_type spatial;
#include "res://Scripts/fx/tile_common.gdshaderinc"

// R: trace or pad strength. G: how far along its trace a pixel is, 0 to 1.
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 base_col : source_color = vec3(0.05, 0.09, 0.13);
uniform vec3 trace_col : source_color = vec3(0.12, 0.85, 1.0);
uniform vec3 packet_col : source_color = vec3(1.0, 0.4, 0.95);
uniform float energy = 0.34;

void fragment() {
	bool top;
	vec2 q = tile_coords(top);
	vec2 cell = floor(q);
	vec2 f = q - cell;
	vec2 aa = fwidth(q);
	float rnd = hash12(cell);
	float rnd2 = hash12(cell + 19.7);
	vec2 d = min(f, 1.0 - f);

	// The gradients are the tile's own: a turned neighbour makes uv jump at
	// the border, which would otherwise pick the smallest mip there
	vec2 uv = turn(f, rnd);
	vec2 tx = textureGrad(detail_tex, uv, dFdx(q), dFdy(q)).rg * (top ? 1.0 : 0.0);
	float body = 0.16 * (1.0 + (rnd2 - 0.5) * 0.7);
	float edge = max(band(d.x, 0.016, aa.x), top ? band(d.y, 0.016, aa.y) : 0.0);
	edge = max(edge, max(band(d.x, 0.034, aa.x), top ? band(d.y, 0.034, aa.y) : 0.0) * 0.5);
	if (!top) {
		edge = max(edge, side_groove(q, aa) * 0.3);
	}
	float breathe = 0.82 + 0.18 * sin(TIME * (0.7 + rnd) + rnd2 * 6.28);
	// The packet: on two tiles in three, at each tile's own pace
	float phase = fract(TIME * (0.3 + 0.3 * rnd2) + rnd * 7.0) * 1.3 - 0.15;
	float packet = tx.r * smoothstep(0.09, 0.0, abs(tx.g - phase)) * step(0.33, rnd);

	float lit = max(body + tx.r * 0.56 * breathe, edge);
	ALBEDO = base_col * max(0.16 + tx.r * 0.7, edge);
	METALLIC = 0.65;
	ROUGHNESS = 0.32;
	// Sides: darkest right under the top edge
	float side = top ? 1.0 : 1.35 - 0.4 * under_top(q, aa);
	EMISSION = ((trace_col * (0.84 + body) + vec3(lit)) * energy + packet_col * packet * 1.3) * side;
}
