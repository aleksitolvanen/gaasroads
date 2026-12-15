// The Bloom's tiles: moss with glowing veins. Each tile's veins lie their own
// way, the moss changes shade in patches, light travels along the veins and
// spores glow and fade.
shader_type spatial;
#include "res://Scripts/fx/tile_common.gdshaderinc"

// R: vein strength. G: how far along its vein a pixel is, 0 at the border.
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 moss_a : source_color = vec3(0.16, 0.30, 0.24);
uniform vec3 moss_b : source_color = vec3(0.24, 0.40, 0.28);
uniform vec3 cast_col : source_color = vec3(0.86, 0.88, 0.8);
uniform vec3 vein_col : source_color = vec3(1.0, 0.45, 0.62);
uniform float energy = 0.36;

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
	float fine = texture(noise_tex, wp * 1.1).r;
	float patches = texture(noise_tex, wp * 0.045).r;

	float tint = 1.0 + (rnd2 - 0.5) * 0.26;
	vec3 moss = mix(moss_a, moss_b, smoothstep(0.3, 0.7, fine));
	// Patches lean yellow-green or blue-green
	float lean = (patches - 0.5) * 2.0;
	moss *= vec3(1.0 + 0.35 * lean, 1.0 + 0.1 * lean, 1.0 - 0.35 * lean);
	moss = mix(moss, vec3(0.4, 0.55, 0.38), smoothstep(0.7, 0.78, fine) * 0.3);
	vec3 alb = mix(moss * tint, vec3(0.95, 0.42, 0.58), tx.r * 0.75) * cast_col * 1.09;

	float seam = max(band(d.x, 0.03, aa.x), top ? band(d.y, 0.03, aa.y) : side_groove(q, aa));
	// Tile lines are fainter on the sides, so a block's corner stays bright
	if (!top) seam *= 0.6;
	alb *= 1.0 - 0.65 * seam;
	if (!top) {
		alb *= 1.2 - 0.45 * under_top(q, aa);
	}

	// Light runs along each vein from the border inward, and the whole
	// track breathes in a slow wave
	float run = 0.5 + 0.5 * sin(tx.g * 7.0 - TIME * 2.4 + rnd * 6.28);
	float breath = 0.5 + 0.5 * sin(TIME * 0.9 + v_world.z * 0.07);
	float veins = tx.r * (0.45 + 0.4 * run + 0.3 * breath);

	// Spores: a 5 x 5 grid on each tile, one in eight glowing for a moment
	vec2 sq = q * 5.0;
	vec2 sc = floor(sq);
	vec2 sr = hash22(sc);
	float clock = TIME * (0.16 + 0.12 * sr.x) + sr.y * 9.0;
	float when = fract(clock);
	float spore = smoothstep(0.2, 0.05, length(fract(sq) - 0.25 - 0.5 * sr)) * sin(when * 3.14159) * step(0.88, hash12(sc + floor(clock)));
	// Gone where a spore would be smaller than a pixel
	spore *= clamp(0.1 / max(aa.x, aa.y), 0.0, 1.0) * (top ? 1.0 : 0.0) * (1.0 - seam);

	ALBEDO = alb;
	ROUGHNESS = 0.85;
	EMISSION = vein_col * energy * (moss * (1.0 - seam) + veins * 1.15) + vec3(1.0, 0.85, 0.45) * spore * 0.6;
}
