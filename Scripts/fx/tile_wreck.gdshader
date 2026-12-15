// The Graveyard's tiles: hull plates. Each tile shows the plating turned its
// own way, rust spreads in patches that cross tile borders, and on one tile
// in four the seam still carries a failing light.
shader_type spatial;
#include "res://Scripts/fx/tile_common.gdshaderinc"

// R: panel seams. G: rivets and scratches.
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 plate_col : source_color = vec3(0.4, 0.31, 0.25);
uniform vec3 rust_col : source_color = vec3(0.5, 0.21, 0.08);
uniform vec3 ember_col : source_color = vec3(0.62, 0.24, 0.08);
uniform float energy = 0.24;
uniform float plate_rough = 0.82;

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

	// The gradients are the tile's own: a turned neighbour makes the
	// coordinates jump at the border, which would otherwise pick the
	// smallest mip there
	vec2 tx = textureGrad(detail_tex, turn(f, rnd), dFdx(q), dFdy(q)).rg * (top ? 1.0 : 0.0);
	float patches = texture(noise_tex, wp * 0.06).r;
	float fine = texture(noise_tex, wp * 0.7).r;
	float rust = smoothstep(0.56 - 0.12 * rnd, 0.68, patches + (fine - 0.5) * 0.35);

	float tint = 1.0 + (rnd2 - 0.5) * 0.26;
	vec3 alb = plate_col * (0.5 + 0.2 * fine) * tint;
	alb *= 1.0 - 0.5 * tx.r;
	alb += vec3(0.3, 0.28, 0.25) * tx.g;
	// Rust is weaker on the sides, where a wall's outline matters most
	alb = mix(alb, rust_col * (0.5 + 0.5 * fine), rust * (top ? 0.6 : 0.3));

	// Border: a worn light edge, a dark groove inside it. On a side the worn
	// edge runs under the top and a groove marks each height step.
	float worn = max(band(d.x, 0.022, aa.x), top ? band(d.y, 0.022, aa.y) : under_top(q, aa));
	float groove = max(band(d.x - 0.04, 0.012, aa.x), top ? band(d.y - 0.04, 0.012, aa.y) : band(abs(fract(q.y + 0.5) - 0.5), 0.05, aa.y)) * (1.0 - worn);
	alb = mix(alb, plate_col * 1.5 * (0.8 + 0.4 * fine), worn * (1.0 - 0.6 * rust));
	alb *= 1.0 - 0.6 * groove;

	// The failing light: steady glow broken by irregular dropouts
	float tick = floor(TIME * 9.0 + rnd * 40.0);
	float alive = step(0.75, rnd2) * (0.3 + 0.7 * step(0.3, hash12(vec2(tick, rnd * 91.0)))) * (0.75 + 0.25 * sin(TIME * 2.3 + rnd * 6.28));
	// A short strip along one side of the tile. It never outlines a tile,
	// which would read as a tile with a meaning of its own.
	vec2 g = turn(f, hash12(cell + 41.3));
	float strip = band(abs(g.y - 0.085), 0.012, max(aa.x, aa.y)) * smoothstep(0.12, 0.2, g.x) * smoothstep(0.62, 0.54, g.x) * (top ? 1.0 : 0.0);

	ALBEDO = alb;
	METALLIC = 0.6 * (1.0 - 0.6 * rust);
	SPECULAR = 0.45;
	ROUGHNESS = mix(plate_rough, 0.96, rust);
	EMISSION = ember_col * energy * (0.85 + 0.3 * (1.0 - rust)) + vec3(1.0, 0.45, 0.12) * strip * alive * 0.9;
}
