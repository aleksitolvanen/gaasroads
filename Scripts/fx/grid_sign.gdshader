// The companies' names and the protest poster on The Grid: each sign is one
// quad out of one picture, so all of them are one draw.
//
// INSTANCE_CUSTOM: r the name's row in the picture, 4 for the poster, g seed,
//                  b share of the row's width the name fills, a 1 on end
shader_type spatial;
render_mode unshaded, cull_back;

// grid_signs.png: R letters or black ink, G red ink, B the poster's paper
uniform sampler2D atlas : filter_linear_mipmap_anisotropic;
uniform vec3 paper : source_color = vec3(0.80, 0.72, 0.10);

varying flat vec4 v_i;

void vertex() {
	v_i = INSTANCE_CUSTOM;
}

void fragment() {
	bool poster = v_i.r > 3.5;
	vec2 uv = v_i.a > 0.5 ? vec2(UV.y, 1.0 - UV.x) : UV;
	// Read once and outside the branches, where the mipmap level is defined
	vec4 t = texture(atlas, poster ? vec2(UV.x, 0.5 + 0.5 * UV.y) : vec2(uv.x * v_i.b, (v_i.r + uv.y) / 8.0));
	if (poster) {
		if (t.b < 0.5) {
			discard;
		}
		vec3 c = paper * (0.41 + 0.09 * sin(UV.x * 9.0 + UV.y * 5.0 + v_i.g * 9.0));
		c = mix(c, vec3(0.02, 0.018, 0.02), t.r);
		ALBEDO = mix(c, vec3(0.75, 0.05, 0.03), t.g);
	} else {
		vec3 col = v_i.r < 0.5 ? vec3(1.0, 0.66, 0.28) : (v_i.r < 1.5 ? vec3(0.62, 0.36, 1.0) : (v_i.r < 2.5 ? vec3(0.72, 0.90, 1.0) : vec3(1.0, 0.42, 0.62)));
		// A worn tube: now and then a name flickers
		float n = fract(sin(floor(TIME * 11.0) * 12.9 + v_i.g * 78.2) * 43758.5);
		float buzz = fract(TIME * 0.07 + v_i.g) < 0.06 ? step(0.45, n) : 1.0;
		// A thin frame, but none round a pyramid's name
		vec2 px = fwidth(uv);
		vec2 e = min(uv, 1.0 - uv);
		float frame = v_i.r < 0.5 ? 0.0 : 1.0 - step(0.035, e.y) * step(0.035 * px.x / max(px.y, 1e-5), e.x);
		ALBEDO = vec3(0.012, 0.014, 0.022) + col * (t.r * mix(0.25, 1.0, buzz) + frame * 0.22);
	}
}
