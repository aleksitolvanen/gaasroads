// Space sky of one world: two noise reads for clouds, a hash grid for
// pin-point stars and one glow lobe toward the world's light. It reads no
// clock: a sky that uses TIME is redrawn into its radiance map every frame.
shader_type sky;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 col_deep : source_color = vec3(0.0, 0.0, 0.02);
uniform vec3 col_a : source_color = vec3(0.3, 0.1, 0.4);
uniform vec3 col_b : source_color = vec3(0.9, 0.4, 0.2);
uniform float cloud_amount = 0.6;
uniform float cloud_b_amount = 0.4;
uniform float star_amount = 1.0;
uniform vec3 glow_dir = vec3(0.0, 0.2, -1.0);
uniform vec3 glow_col : source_color = vec3(0.4, 0.2, 0.1);
uniform float glow_power = 6.0;
uniform vec2 offset = vec2(0.0);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 d = EYEDIR;
	// Equirectangular; the seam sits straight behind the camera. The angle
	// jumps there, and a mipmap level chosen from that jump would draw a
	// line, so the noise is read at level 0.
	vec2 uv = vec2(atan(d.x, -d.z) / 6.2831853 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.14159265);
	float n1 = textureLod(noise_tex, uv * vec2(2.0, 1.0) + offset, 0.0).r;
	float n2 = textureLod(noise_tex, uv * vec2(5.0, 2.5) + offset * 1.7 + n1 * 0.15, 0.0).r;
	float clouds = smoothstep(0.42, 0.85, n1 * 0.75 + n2 * 0.4);
	float wisps = pow(smoothstep(0.5, 0.95, n2 * 0.6 + n1 * 0.5), 2.0);
	vec3 c = col_deep;
	c = mix(c, col_a, clouds * cloud_amount);
	c += col_b * wisps * cloud_b_amount;
	c += glow_col * pow(max(dot(d, normalize(glow_dir)), 0.0), glow_power);
	// One star candidate per cell of a grid over the view direction
	vec3 sd = d * 420.0;
	float h = hash13(floor(sd));
	if (h > 0.9965) {
		float r = length(fract(sd) - 0.5);
		float b = (h - 0.9965) / 0.0035;
		c += vec3(smoothstep(0.42, 0.0, r) * (0.35 + 1.6 * b * b)) * star_amount;
	}
	COLOR = c;
}
