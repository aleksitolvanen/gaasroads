// The companies' names on The Grid: each sign is one quad out of one picture,
// so all of them are one draw. Each company has colors and a light of its own.
//
// INSTANCE_CUSTOM: r the name's row in the picture, g seed,
//                  b share of the row's width the name fills, a 1 on end
shader_type spatial;
render_mode unshaded, cull_back;

// grid_signs.png: R letters, G accent, B board
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;

varying flat vec4 v_i;

void vertex() {
	v_i = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 uv = v_i.a > 0.5 ? vec2(UV.y, 1.0 - UV.x) : UV;
	vec3 t = texture(atlas, vec2(uv.x * v_i.b, (v_i.r + uv.y) / 8.0)).rgb;
	if (max(t.r, max(t.g, t.b)) < 0.4) {
		discard;
	}
	float s = v_i.g * 9.0;
	vec3 ink;
	vec3 accent;
	vec3 board;
	if (v_i.r < 0.5) {
		// Tyrell: gilded capitals, and every 11 s a slow gleam that crosses them
		float gleam = smoothstep(0.10, 0.0, abs(uv.x + uv.y * 0.12 - fract(TIME * 0.09 + s) * 1.6 + 0.2));
		ink = mix(vec3(1.0, 0.76, 0.36), vec3(0.95, 0.50, 0.14), smoothstep(0.25, 0.75, uv.y)) + gleam * vec3(0.5, 0.45, 0.3);
		accent = vec3(0.42, 0.21, 0.06);
		board = vec3(0.02, 0.012, 0.008);
	} else if (v_i.r < 1.5) {
		// Envydia: white letters in a rim round which every hue runs in 3 s.
		// Where on the way round: 0 to 1 along the top, back to 2 along the foot
		float way = uv.y < 0.5 ? uv.x : 2.0 - uv.x;
		ink = vec3(0.92, 0.95, 1.0);
		accent = 0.55 + 0.55 * cos(6.2832 * (way * 0.5 - TIME * 0.35 + s) + vec3(0.0, 2.1, 4.2));
		board = vec3(0.02, 0.008, 0.035);
	} else if (v_i.r < 2.5) {
		// Misanthropic: black letter on a cold, pale light box whose light hardly moves
		ink = vec3(0.006, 0.006, 0.010);
		accent = vec3(0.08, 0.10, 0.14);
		board = vec3(0.66, 0.74, 0.84) * (0.92 + 0.08 * sin(TIME * 0.7 + s)) * (1.0 - 0.5 * abs(uv.y - 0.5));
	} else {
		// Obstacle: a road barrier whose two lamps blink in turn
		ink = vec3(1.0, 0.60, 0.02);
		accent = ink * 0.85;
		board = vec3(0.012, 0.012, 0.02);
		if (abs(uv.y - 0.5) < 0.24) {
			float on = step(0.5, fract(TIME * 0.8 + s + (uv.x > 0.5 ? 0.5 : 0.0)));
			accent = mix(vec3(0.16, 0.05, 0.0), vec3(1.0, 0.42, 0.04), on);
		}
	}
	ALBEDO = mix(mix(board, accent, t.g), ink, t.r);
}
