// Solar Burn's tiles: sun-baked plates that sizzle. Flecks of heat drift
// across them, specks pop, the seams glow and some tiles carry scorch marks.
shader_type spatial;
#include "res://Scripts/fx/tile_common.gdshaderinc"

uniform vec3 plate_col : source_color = vec3(1.0, 0.6, 0.24);
uniform vec3 scorch_col : source_color = vec3(0.5, 0.16, 0.04);
uniform vec3 hot_col : source_color = vec3(1.0, 0.7, 0.2);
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

	// Heat patches wider than a tile, drifting slowly
	float heat = texture(noise_tex, wp * 0.017 + vec2(0.0, TIME * 0.004)).r;
	// Fine grain in two layers that slide across each other: where both are
	// high a hot fleck shows, and it is gone again within a second
	float g1 = texture(noise_tex, wp * 0.9 + vec2(TIME * 0.11, -TIME * 0.07)).r;
	float g2 = texture(noise_tex, wp * 1.3 - vec2(TIME * 0.09, TIME * 0.13)).r;
	// Flecks belong to the tops: on a shadowed wall they would read as holes
	float fleck = smoothstep(0.36, 0.52, g1 * g2) * smoothstep(0.36, 0.6, heat) * (top ? 1.0 : 0.2);

	float lift = 1.2 + 0.8 * level;
	float tint = 1.0 + (rnd - 0.5) * 0.2;
	float warm = rnd2 - 0.5;
	vec3 plate = plate_col * vec3(1.0, 1.0 + warm * 0.22, 1.0 + warm * 0.3);
	// Scorched where the heat noise is low, and in one corner of some tiles
	float scorch = smoothstep(0.5, 0.36, heat) * 0.18 * (top ? 1.0 : 0.4);
	vec2 corner = abs(f - step(0.5, hash22(cell + 3.1)));
	scorch = max(scorch, smoothstep(0.62, 0.05, length(corner) + (g1 - 0.5) * 0.35) * 0.34 * step(0.6, rnd2) * (top ? 1.0 : 0.0));
	vec3 alb = mix(plate, scorch_col, scorch) * tint * lift * (1.04 + 0.16 * g1);

	// Seams: a dark groove with an ember line in it that glows where the
	// plate is hot and breathes at each tile's own pace
	float seam = max(band(d.x, 0.03, aa.x), top ? band(d.y, 0.03, aa.y) : side_groove(q, aa));
	// Tile lines are fainter on the sides, so a block's corner stays bright
	if (!top) seam *= 0.6;
	float core = max(band(d.x, 0.009, aa.x), top ? band(d.y, 0.009, aa.y) : 0.0);
	float lip = max(band(d.x - 0.06, 0.016, aa.x), top ? band(d.y - 0.06, 0.016, aa.y) : 0.0) * (1.0 - seam);
	float pulse = 0.5 + 0.5 * sin(TIME * (1.1 + rnd * 1.9) + rnd2 * 6.28);
	float ember = core * (0.25 + 0.75 * pulse) * smoothstep(0.42, 0.6, heat + (g2 - 0.5) * 0.5);

	// Specks that pop: a 6 x 6 grid on each tile; in each square one speck
	// flashes for about a tenth of a second, a third of the cycles
	vec2 sq = q * 6.0;
	vec2 sc = floor(sq);
	vec2 sr = hash22(sc);
	float clock = TIME * (0.5 + 0.5 * sr.x) + sr.y * 9.0;
	float when = fract(clock);
	float pop = smoothstep(0.0, 0.02, when) * smoothstep(0.14, 0.04, when) * step(0.66, hash12(sc + floor(clock)));
	float speck = smoothstep(0.13, 0.03, length(fract(sq) - 0.25 - 0.5 * sr)) * pop;
	// Gone where a speck would be smaller than a pixel
	speck *= clamp(0.1 / max(aa.x, aa.y), 0.0, 1.0) * (top ? 1.0 : 0.0);

	alb = mix(alb, alb * 0.52, seam);
	alb += lip * 0.22 * alb;
	if (!top) {
		// Any brighter and a block's top edge stands out less against its
		// own side than it did on the plain tiles
		alb *= 0.94 - 0.45 * under_top(q, aa);
	}
	ALBEDO = alb;
	ROUGHNESS = mix(0.88, 1.0, scorch);
	vec3 em = plate_col * 0.3 * glow * (1.0 - seam);
	em += hot_col * ((fleck * 0.3 + smoothstep(0.5, 0.75, heat) * 0.1) * (1.0 - seam) + ember * 1.3);
	em += vec3(1.0, 0.9, 0.6) * speck * 1.6;
	EMISSION = em;
}
