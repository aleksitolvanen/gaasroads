// Corona billboard around a star: radial falloff with slowly turning
// streamers, see-through inside the star's limb.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 col : source_color = vec3(1.0, 0.55, 0.15);
uniform float inner = 0.3;
uniform float energy = 1.4;
uniform float rays = 1.0;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float a = atan(p.y, p.x) / 6.2831853;
	// Level 0: the angle jumps at its seam (see space_sky.gdshader)
	float streak = textureLod(noise_tex, vec2(a * 4.0 + TIME * 0.003, r * 0.4 - TIME * 0.01), 0.0).r;
	streak = mix(1.0, 0.4 + 1.2 * streak * streak, rays);
	float fall = pow(clamp((1.0 - r) / (1.0 - inner), 0.0, 1.0), 2.2);
	float edge = smoothstep(inner * 0.9, inner * 1.05, r);
	ALBEDO = col * fall * streak * edge * energy;
}
