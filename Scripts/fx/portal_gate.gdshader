// Finish gate's vortex on a quad inside the gate ring: swirling arms around a
// bright eye. flash 1..0 when the ship goes through, fade 1..0 as it dissolves.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 col_a : source_color = vec3(0.3, 0.8, 1.0);
uniform vec3 col_b : source_color = vec3(1.0, 0.85, 0.4);
uniform float energy = 1.4;
uniform float flash = 0.0;
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	float swirl = a + 0.35 / (r + 0.15) - TIME * 0.25;
	// Level 0: the angle jumps at its seam (see space_sky.gdshader)
	float n = textureLod(noise_tex, vec2(swirl * 2.0, r * 0.8 - TIME * 0.2), 0.0).r;
	float n2 = textureLod(noise_tex, vec2(swirl * 5.0 + 0.3, r * 2.0 - TIME * 0.5), 0.0).r;
	float arms = pow(n * 0.7 + n2 * 0.5, 2.2);
	float disc = smoothstep(1.0, 0.86, r);
	vec3 c = mix(col_a, col_b, smoothstep(0.7, 0.1, r)) * arms * 1.6;
	c += col_b * exp(-r * r * 9.0) * 1.2;
	c += col_a * exp(-pow((r - 0.93) / 0.05, 2.0)) * 1.5;
	c *= disc * (0.55 + 0.45 * r);
	c += vec3(flash * disc * 0.9);
	ALBEDO = c * energy * fade;
}
