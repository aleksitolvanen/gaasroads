// Crash fireball billboard. age 0..1 runs white flash, orange fire, dark
// smoke, with noise eating the edge.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float age = 0.0;
uniform float seed = 0.0;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// Level 0: the angle jumps at its seam (see space_sky.gdshader)
	float n = textureLod(noise_tex, vec2(a / 6.2831853 * 2.0 + seed, r * 0.6 - age * 0.5), 0.0).r;
	float n2 = texture(noise_tex, UV * 1.5 + vec2(seed, age * 0.3)).r;
	float edge = 1.0 - age * 0.35;
	float shape = smoothstep(edge, edge - 0.35, r + (n - 0.5) * 0.6);
	float heat = clamp(1.0 - age * 1.6 + (n2 - 0.5) * 0.5 - r * 0.5, 0.0, 1.0);
	vec3 fire = mix(vec3(1.0, 0.25, 0.04), vec3(1.0, 0.8, 0.45), heat);
	fire = mix(fire, vec3(1.4, 1.35, 1.25), smoothstep(0.75, 1.0, heat));
	float burn = smoothstep(0.15, 0.45, heat + 0.2 * (1.0 - age));
	ALBEDO = mix(vec3(0.08, 0.07, 0.07), fire * (2.5 - age * 1.5), burn);
	ALPHA = shape * (1.0 - smoothstep(0.7, 1.0, age)) * mix(0.75, 1.0, burn);
}
