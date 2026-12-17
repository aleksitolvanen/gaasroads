// The Grid's sky: near black under a lid of smoke, red round the eye, a dull
// red horizon and a far skyline of towers. It reads no clock (see
// space_sky.gdshader).
shader_type sky;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 col_top : source_color = vec3(0.004, 0.008, 0.02);
uniform vec3 col_low : source_color = vec3(0.16, 0.03, 0.035);
uniform vec3 smoke : source_color = vec3(0.10, 0.11, 0.17);
uniform vec3 halo : source_color = vec3(1.0, 0.10, 0.05);
uniform vec3 far_wall : source_color = vec3(0.016, 0.02, 0.035);
// Toward the eye, and its ball's radius as an angle
uniform vec3 glow_dir = vec3(0.0, 0.0, -1.0);
uniform float ball = 0.163;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

// The height of the roof at az in a row of n towers a radian
float roofs(float az, float n, float seed, float low, float high, out float id) {
	float x = az * n;
	id = floor(x);
	float h = hash11(id + seed);
	float tall = step(0.84, hash11(id * 1.7 + seed));
	return mix(low, high, h * h) * step(0.07, fract(x)) * (1.0 + tall * 0.9);
}

void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	if (up < -0.06) {
		// Under the far edge of the floor
		COLOR = col_top;
	} else {
		float az = atan(d.x, -d.z);
		float e = max(up, 0.0);
		// The seam of az sits straight behind the camera. The noise is read at
		// level 0, or the jump there would draw a line.
		vec2 uv = vec2(az * 0.15915, 0.5 - up * 0.33);
		float n1 = textureLod(noise_tex, uv * vec2(2.0, 1.5) + vec2(1.25, 0.15), 0.0).r;
		float n2 = textureLod(noise_tex, uv * vec2(5.0, 9.0) + 2.5 + n1 * 0.2, 0.0).r;
		float sm = smoothstep(0.35, 0.8, n2 * 0.6 + n1 * 0.5);
		// The angle to the eye, good to a hundredth where its light reaches
		float away = sqrt(max(2.0 - 2.0 * dot(d, glow_dir), 0.0));
		vec3 c = col_top + smoke * sm * 0.55 * smoothstep(0.0, 0.12, e);
		c += col_low * exp(-e * 8.0) * (0.35 + 0.65 * exp(-2.0 * away * away));
		// The eye's light caught by the smoke, and its halo
		c += vec3(0.55, 0.05, 0.03) * exp(-11.0 * away * away) * (0.25 + 0.75 * sm);
		c += halo * 0.3 * exp(-max(away / ball - 1.0, 0.0) * 3.2);
		if (up > 0.15) {
			vec3 sd = d * 420.0;
			float h = hash13(floor(sd));
			if (h > 0.998) {
				c += vec3(0.3, 0.375, 0.5) * smoothstep(0.42, 0.0, length(fract(sd) - 0.5)) * (1.0 - sm) * smoothstep(0.15, 0.4, up);
			}
		}
		if (up < 0.2) {
			float px = fwidth(up);
			vec3 haze = col_low * 0.45;
			float id;
			float back = roofs(az, 26.0, 11.0, 0.03, 0.075, id);
			c = mix(c, mix(far_wall, haze, 0.45), 1.0 - smoothstep(back - px, back + px, up));
			float front = roofs(az + 0.013, 17.0, 57.0, 0.02, 0.10, id);
			if (up < front + px) {
				vec2 pane = vec2(az * 260.0, up * 420.0);
				vec2 f = fract(pane);
				float lit = step(0.6, hash13(vec3(floor(pane), id))) * step(0.25, f.x) * step(0.5, f.y);
				vec3 w = mix(far_wall, haze, 0.12) + mix(vec3(0.048, 0.2, 0.26), vec3(0.28, 0.024, 0.016), step(0.88, hash11(id * 3.1))) * lit;
				c = mix(c, w, 1.0 - smoothstep(front - px, front + px, up));
			}
		}
		COLOR = c;
	}
}
