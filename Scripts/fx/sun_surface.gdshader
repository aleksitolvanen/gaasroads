// Star surface for a sphere: two layers of slowly drifting granulation and a
// darker limb.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 core_col : source_color = vec3(1.0, 0.85, 0.45);
uniform vec3 limb_col : source_color = vec3(1.0, 0.35, 0.05);
uniform float energy = 2.4;
varying vec3 v_obj;

void vertex() {
	v_obj = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 d = normalize(v_obj);
	vec2 uv = vec2(atan(d.x, d.z) / 6.2831853, acos(d.y) / 3.14159);
	// Level 0: the angle jumps at its seam (see space_sky.gdshader)
	float g1 = textureLod(noise_tex, uv * vec2(6.0, 3.0) + vec2(TIME * 0.004, 0.0), 0.0).r;
	float g2 = textureLod(noise_tex, uv * vec2(14.0, 7.0) - vec2(TIME * 0.007, TIME * 0.003), 0.0).r;
	float gran = 0.75 + 0.5 * (g1 * 0.6 + g2 * 0.6 - 0.5);
	vec3 c = mix(limb_col, core_col, pow(facing, 0.6)) * gran;
	ALBEDO = c * energy * mix(0.55, 1.0, facing);
}
