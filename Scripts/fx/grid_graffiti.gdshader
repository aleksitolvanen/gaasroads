// Spray paint on The Grid's walls and signs, all of it one draw. Paint has no
// light of its own, so it stays darker than anything that blooms.
//
// INSTANCE_CUSTOM: the part of the picture to show, its corner and its size
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

// grid_signs.png: R white paint, G red paint, B the black paint under both
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;

varying flat vec4 v_part;

void vertex() {
	v_part = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 paint = texture(atlas, v_part.xy + UV * v_part.zw).rgb;
	// Each coat over the one before: black, white, red
	float bare = (1.0 - paint.b * 0.94) * (1.0 - paint.r) * (1.0 - paint.g);
	vec3 coats = vec3(0.80, 0.78, 0.70) * paint.r * (1.0 - paint.g) + vec3(0.86, 0.02, 0.012) * paint.g;
	ALPHA = 1.0 - bare;
	ALBEDO = coats / max(ALPHA, 0.001);
}
