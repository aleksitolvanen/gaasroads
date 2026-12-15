// Dark Matter's tiles: murky green slabs with faint currents under the
// surface and a sweep of light that runs down the track. The dimmest tiles.
shader_type spatial;
#include "res://Scripts/fx/tile_common.gdshaderinc"

uniform vec3 slab_col : source_color = vec3(0.3, 0.68, 0.45);
uniform vec3 vein_col : source_color = vec3(0.4, 1.0, 0.62);
uniform float glow = 0.28;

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

	float murk = texture(noise_tex, wp * 0.028 + vec2(TIME * 0.003, 0.0)).r;
	float flow = texture(noise_tex, wp * 0.15 + vec2(0.0, TIME * 0.022)).r;
	float fine = texture(noise_tex, wp * 0.8).r;

	float lift = 1.2 + 0.8 * level;
	float tint = 1.0 + (rnd - 0.5) * 0.24;
	vec3 slab = slab_col * vec3(1.0 + (rnd2 - 0.5) * 0.3, 1.0, 1.0 + (0.5 - rnd2) * 0.36);
	vec3 alb = slab * tint * lift * (0.77 + 0.5 * murk) * (0.92 + 0.12 * fine);

	// Currents: thin lighter lines where the flow noise crosses its middle
	float vein = (1.0 - smoothstep(0.0, 0.022, abs(flow - 0.5))) * smoothstep(0.42, 0.62, murk);
	// The sweep: a band of light about 6 m deep, one every 130 m, running
	// toward the ship at 23 m/s
	float sweep = pow(0.5 + 0.5 * sin(v_world.z * 0.048 + TIME * 1.1), 30.0);

	float seam = max(band(d.x, 0.03, aa.x), top ? band(d.y, 0.03, aa.y) : side_groove(q, aa));
	// Tile lines are fainter on the sides, so a block's corner stays bright
	if (!top) seam *= 0.6;
	float core = max(band(d.x, 0.008, aa.x), top ? band(d.y, 0.008, aa.y) : 0.0);
	float lip = max(band(d.x - 0.06, 0.016, aa.x), top ? band(d.y - 0.06, 0.016, aa.y) : 0.0) * (1.0 - seam);

	alb = mix(alb, alb * 0.4, seam);
	alb += lip * 0.14 * alb;
	if (!top) {
		alb *= 1.26 - 0.45 * under_top(q, aa);
	}
	ALBEDO = alb;
	ROUGHNESS = 0.8 + 0.2 * murk;
	vec3 em = slab_col * 0.3 * glow * (1.0 - seam);
	em += vein_col * (vein * (0.09 + 0.25 * sweep) * (1.0 - seam) + core * (0.05 + 0.9 * sweep) + sweep * 0.05);
	EMISSION = em;
}
