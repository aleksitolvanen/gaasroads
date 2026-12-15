// The Bloom's plants: flowers, mushrooms, leaves, vines and garden islands,
// always drawn through a MultiMesh. It ignores the level's lights: one fixed
// light direction is worked out per vertex, so a plant costs one shader
// program and a fragment costs a few multiplies.
//
// Mesh:      COLOR.rgb paint, COLOR.a glow mask, UV pattern coordinates,
//            UV2.x sway weight (0 rooted .. 1 free), UV2.y pattern:
//            0 plain  1 petal in the instance colour  2 cap in the instance
//            colour  3 gills  4 leaf  5 petal of the mother bloom
//            6 petal in its own paint  7 long stem, its radius in UV.x
//            8 the mother bloom's stem, likewise
// Instance:  INSTANCE_CUSTOM.rgb colour, .a a random number
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;

uniform vec3 light_dir = vec3(-0.25, 0.6, -0.75);
uniform vec3 light_col : source_color = vec3(1.0, 0.94, 0.82);
uniform vec3 shade_col : source_color = vec3(0.42, 0.34, 0.6);
uniform float glow_energy = 1.3;
uniform float sway_amp = 1.0;
// 0 = still colours, 1 = strong drift
uniform float psy = 0.35;
// Stems fade out between these heights: there is no ground to stand on
uniform float fade_top = -24.0;
uniform float fade_bottom = -62.0;
// A stem is never thinner or thicker than this, however small or large its
// plant is scaled (radius, metres)
uniform float stem_min = 0.2;
uniform float stem_max = 0.8;

varying vec3 v_col;
varying vec3 v_alt;
varying vec3 v_uvp;
varying float v_fade;
varying float v_ph;

vec3 hue(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	float cs = cos(a);
	return c * cs + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cs);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float rnd = INSTANCE_CUSTOM.a;
	float ph = rnd * 6.2831853;
	float size = length(MODEL_MATRIX[1].xyz);
	float w = UV2.x;
	// Wind: a slow lean and a quicker nod, the same for a whole plant. The
	// garden keeps plants clear of the track by this reach (BloomGarden.SWAY).
	vec3 off = vec3(sin(TIME * 0.6 + ph) + 0.4 * sin(TIME * 1.5 + ph * 2.3), 0.0, cos(TIME * 0.47 + ph * 1.3));
	VERTEX += off * (w * w * sway_amp * size);

	float pat = UV2.y;
	// A slow wave of colour rolls down the garden: 0.748 radians a unit of
	// psy, which is 15 degrees of hue either way at 0.35
	float drift = psy * 0.748 * sin(TIME * 0.21 + origin.z * 0.011 + ph);
	vec3 tint = clamp(hue(INSTANCE_CUSTOM.rgb, drift), 0.0, 1.0);
	vec3 paint = COLOR.rgb;
	if ((pat > 0.5 && pat < 2.5) || (pat > 4.5 && pat < 5.5)) {
		paint *= tint;
	} else if (pat > 5.5 && pat < 6.5) {
		paint = clamp(hue(paint, drift + (rnd - 0.5) * 0.5), 0.0, 1.0);
	}
	// The second colour of cap rings and of the mother bloom's bands: a
	// neighbouring hue that sways 15 degrees either way
	v_alt = clamp(hue(tint, 0.9 + 0.26 * sin(TIME * 0.13 + ph)), 0.0, 1.0);

	vec3 n = normalize(NORMAL);
	float nl = dot(n, normalize(light_dir));
	bool thin = (pat > 0.5 && pat < 1.5) || (pat > 3.5 && pat < 4.5) || (pat > 5.5 && pat < 6.5);
	// Petals and leaves let light through; solid things turn away from it
	float l = thin ? 0.62 + 0.38 * abs(nl) : 0.5 + 0.5 * nl;
	l = l * l * (3.0 - 2.0 * l);
	float pulse = 0.82 + 0.18 * sin(TIME * 1.1 + ph * 3.0);
	v_col = paint * mix(shade_col, light_col, l) + paint * COLOR.a * glow_energy * pulse;
	v_uvp = vec3(UV, pat);
	v_fade = smoothstep(fade_bottom, fade_top, VERTEX.y);
	if (pat > 6.5) {
		// A long stem thins to nothing as it leaves the view, and keeps its
		// colour: a stem faded to black reads as a dark strand on a bright sky
		float built = UV.x * size;
		float kept = pat < 7.5 ? clamp(built, stem_min, stem_max) : built;
		VERTEX -= n * (built - kept * v_fade);
		v_fade = 0.55 + 0.45 * v_fade;
	}
	v_ph = ph;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec3 c = v_col;
	float pat = v_uvp.z;
	if (pat > 1.5 && pat < 2.5) {
		// Cap: rings that travel outward, and pale spots
		float rings = 0.5 + 0.5 * sin(v_uvp.x * 30.0 - TIME * 0.8 + v_ph);
		c = mix(c, v_alt * (0.4 + 0.9 * dot(v_col, vec3(0.34))), rings * rings * (0.25 + 0.75 * psy) * 0.8);
		vec2 g = vec2(v_uvp.x * 4.0 + 0.5, v_uvp.y * 11.0);
		vec2 cell = floor(g);
		float h = hash12(cell + v_ph);
		float d = length((fract(g) - 0.5 - (vec2(h, fract(h * 7.3)) - 0.5) * 0.45) * vec2(1.0, 0.6 + v_uvp.x));
		c = mix(c, vec3(1.0, 0.95, 0.82) * (0.5 + 0.6 * dot(v_col, vec3(0.34))), smoothstep(0.3, 0.2, d) * step(0.3, h) * step(0.12, v_uvp.x));
	} else if (pat > 2.5 && pat < 3.5) {
		// Gills: fine lines from the stem to the rim
		c *= 0.62 + 0.38 * smoothstep(-0.2, 0.6, sin(v_uvp.y * 6.2831853 * 44.0));
	} else if ((pat > 0.5 && pat < 1.5) || (pat > 5.5 && pat < 6.5)) {
		// Petal: a darker fold down the middle, lighter toward the edges
		float across = abs(v_uvp.y - 0.5) * 2.0;
		c *= 0.84 + 0.22 * across;
	} else if (pat > 3.5 && pat < 4.5) {
		// Leaf: a pale midrib
		float across = abs(v_uvp.y - 0.5) * 2.0;
		c *= 1.0 + 0.35 * (1.0 - smoothstep(0.0, 0.16, across));
	} else if (pat > 4.5 && pat < 5.5) {
		// The mother bloom: bands of colour travel out along her petals
		float band = 0.5 + 0.5 * sin(v_uvp.x * 9.0 - TIME * 0.7);
		c = mix(c, v_alt * 1.1, band * band * band * (0.2 + 0.6 * psy));
	}
	ALBEDO = c * v_fade;
}
