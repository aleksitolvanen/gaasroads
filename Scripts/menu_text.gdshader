// One shader draws every menu name, `mode` picking the world's look. Mask
// channels: r = letters, g = narrow blur (edges), b = wide blur (halo). Lengths
// are in ems. At t = 0 every moving part is off the letters or whole, which is
// the frame reduced motion holds.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D mask : filter_linear, repeat_disable;
uniform int mode = 0;
uniform vec2 em = vec2(8.0, 2.0);
uniform float t = 0.0;
uniform float live = 1.0;   // 0 resting name, 1 chosen name
uniform vec3 col = vec3(1.0);

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 3.1) * 0.15; }

vec4 fx(sampler2D m, vec2 uv, vec2 p) {
	// p: x from the left edge, y up from the foot of the letters, in ems
	vec3 k = texture(m, uv).rgb;
	float a = k.r;
	float rim = a * (1.0 - smoothstep(0.55, 0.95, k.g));
	vec3 c = col;
	vec3 add = vec3(0.0);
	if (mode == 1) { // Nebula Run: gas clouds drift through the letters
		float n = fbm(p * 1.3 + vec2(-t * 0.36, t * 0.08) + fbm(p * 1.1 + t * 0.12) * 1.6);
		c = mix(vec3(0.25, 0.62, 1.0), vec3(0.55, 0.27, 1.0), smoothstep(0.28, 0.42, n));
		c = mix(c, vec3(1.0, 0.4, 0.82), smoothstep(0.4, 0.58, n));
		c = mix(c, vec3(1.0, 0.86, 0.72), smoothstep(0.56, 0.8, n));
		vec2 g = p * 5.0; vec2 gi = floor(g);
		float s = h1(gi + 3.0);
		float tw = pow(0.5 + 0.5 * sin(t * (1.0 + 2.0 * s) + s * 40.0), 6.0) * step(0.8, s);
		c += vec3(1.0) * tw * smoothstep(0.35, 0.0, length(fract(g) - 0.5)) * live;
		float smoke = fbm(p * 0.9 + vec2(-t * 0.3, -t * 0.07));
		add = mix(vec3(0.4, 0.14, 0.85), vec3(0.95, 0.3, 0.6), smoke) * k.b * (0.35 + 1.5 * smoke);
	} else if (mode == 2) { // Solar Burn: white-hot feet, flames off the top
		float n = fbm(vec2(p.x * 2.4, p.y * 1.7 - t * 1.1));
		float heat = clamp(1.12 - p.y * 0.95 + (n - 0.5) * 1.0, 0.0, 1.0);
		c = mix(vec3(0.97, 0.3, 0.05), vec3(1.0, 0.66, 0.14), smoothstep(0.12, 0.5, heat));
		c = mix(c, vec3(1.0, 0.96, 0.74), smoothstep(0.55, 0.95, heat));
		float lick = fbm(vec2(p.x * 3.2 + sin(t * 1.3 + p.x) * 0.15, p.y * 1.5 - t * 1.7));
		float up = texture(m, uv + vec2((lick - 0.5) * 0.16 / em.x, (0.16 + 0.34 * lick) / em.y)).b;
		float fl = smoothstep(0.2, 0.62, up * (0.5 + 1.1 * lick)) * (1.0 - a) * smoothstep(0.25, 0.7, p.y);
		add = mix(vec3(0.9, 0.2, 0.02), vec3(1.0, 0.65, 0.2), fl) * fl * 0.9 + vec3(0.8, 0.25, 0.03) * k.b * 0.5;
	} else if (mode == 3) { // Dark Matter: a lens passes; letters go dark inside a lit edge
		float cx = mod(t * 1.1, em.x + 3.0) - 1.5;
		vec2 d = p - vec2(cx, 0.36);
		float r = length(d * vec2(1.0, 0.8));
		float pull = live * exp(-r * r * 2.2);
		vec2 q = uv - vec2(d.x / em.x, -d.y / em.y) * pull * 0.42;
		k = mix(k, texture(m, q).rgb, step(0.01, pull)); a = k.r;
		rim = a * (1.0 - smoothstep(0.5, 0.92, k.g));
		float void_ = 0.5 + 0.5 * fbm(p * 1.6 - vec2(t * 0.12, 0.0));
		c = mix(vec3(0.1, 0.4, 0.26) * void_ * 1.5, vec3(0.62, 1.0, 0.78), smoothstep(0.1, 0.65, rim));
		c = mix(c, c * 0.45 + vec3(0.1, 0.5, 0.3) * rim, pull);
		add = vec3(0.1, 0.75, 0.4) * k.b * 0.5 * (1.0 - pull) + vec3(0.3, 1.0, 0.6) * smoothstep(0.07, 0.0, abs(r - 0.62)) * 0.4 * live * k.b * 2.0;
	} else if (mode == 4) { // The Grid: neon tube, scan lines, a pulse down the lane
		float g = step(0.965, h1(vec2(floor(t * 9.0), 4.0))) * live;
		float band = step(0.5, h1(vec2(floor(p.y * 7.0), floor(t * 9.0))));
		k = texture(m, uv + vec2(g * band * 0.09 / em.x, 0.0)).rgb; a = k.r;
		rim = a * (1.0 - smoothstep(0.55, 0.9, k.g));
		float scan = 0.72 + 0.28 * step(0.45, fract(p.y * 11.0 + t * 0.5));
		c = mix(vec3(0.02, 0.4, 0.55) * scan, vec3(0.55, 1.0, 1.0), smoothstep(0.08, 0.55, rim));
		float x = mod(t * 3.2, em.x + 5.0) - 1.0;
		float pulse = live * smoothstep(1.5, 0.15, x - p.x) * smoothstep(-0.12, 0.12, x - p.x);
		c = mix(c, vec3(1.0, 0.35, 0.95), pulse * 0.85);
		add = mix(vec3(0.0, 0.55, 0.75), vec3(0.95, 0.15, 0.85), pulse) * k.b * (0.55 + pulse * 0.6);
	} else if (mode == 5) { // The Graveyard: rusted plate, one failing lamp, embers
		float n = fbm(p * 2.6); float s = vn(p * vec2(26.0, 5.0));
		c = mix(vec3(0.5, 0.47, 0.45), vec3(0.95, 0.45, 0.2), smoothstep(0.34, 0.6, n));
		c = mix(c, vec3(0.42, 0.17, 0.08), smoothstep(0.62, 0.78, n));
		c *= 0.85 + 0.3 * s;
		float cell = floor(p.x / 1.35); float tick = floor(t * 11.0);
		float bad = step(0.62, h1(vec2(cell, floor(t * 0.45)))) * live;
		float lamp = 1.0 - bad * 0.6 * step(0.45, h1(vec2(tick, cell)));
		c = c * lamp + vec3(0.35, 0.12, 0.03) * rim * live;
		vec2 e = vec2(p.x * 2.6, p.y * 2.0 - t * 0.7); vec2 ei = floor(e);
		float es = h1(ei + 11.0);
		vec2 ep = fract(e) - vec2(0.5 + 0.3 * sin(t * 1.5 + es * 20.0), 0.5);
		add = vec3(1.0, 0.45, 0.1) * step(0.72, es) * smoothstep(0.14, 0.0, length(ep * vec2(1.0, 1.3))) * (0.4 + 0.6 * sin(t * 5.0 + es * 60.0)) * smoothstep(1.7, 0.4, p.y) * 1.3
			+ vec3(0.6, 0.22, 0.06) * k.b * 0.4 * lamp;
	} else if (mode == 6) { // The Bloom: petals sway, fireflies wake
		float sway = sin(t * 1.1 + p.x * 0.9) * 0.05 * clamp(p.y + 0.2, 0.0, 1.0) * live;
		k = texture(m, uv + vec2(sway, 0.018 * sin(t * 0.9 + p.x * 1.3) * live) / em).rgb; a = k.r;
		float n = fbm(p * 1.5 + vec2(t * 0.08, 0.0));
		c = mix(vec3(0.98, 0.42, 0.62), vec3(1.0, 0.84, 0.86), clamp(p.y * 0.9 + (n - 0.5) * 1.1, 0.0, 1.0));
		vec3 ff = vec3(0.0);
		for (int i = 0; i < 7; i++) {
			float fi = float(i); float s = h1(vec2(fi, 2.0));
			vec2 q = vec2(1.0 + (em.x - 2.0) * fract(s * 7.0 + 0.02 * sin(t * 0.3 + fi)), 0.35 + 0.55 * sin(t * (0.25 + s * 0.3) + fi * 2.4));
			q.x += 0.35 * sin(t * 0.4 + fi * 1.7);
			float b = pow(0.5 + 0.5 * sin(t * (0.9 + s) + fi * 2.0), 2.0);
			float dd = length(p - q);
			ff += vec3(0.85, 1.0, 0.55) * b * (smoothstep(0.06, 0.0, dd) + 0.16 * exp(-dd * dd * 26.0));
		}
		add = vec3(0.85, 0.25, 0.45) * k.b * 0.5 + ff;
	} else if (mode == 7) { // Procedural: a band of blocks rebuilds the name
		float x = mod(t * 1.6, em.x + 5.0) - 1.5;
		float w = live * smoothstep(1.2, 0.2, abs(p.x - x));
		float cs = 0.13; vec2 cell = floor(p / cs);
		vec2 qp = (cell + 0.5) * cs; vec2 quv = uv + vec2(qp.x - p.x, -(qp.y - p.y)) / em;
		float on = step(h1(cell + floor(t * 7.0)), 1.15 - w * 0.5);
		float blk = step(0.4, texture(m, quv).r) * on;
		vec2 f = abs(fract(p / cs) - 0.5); float gap = step(max(f.x, f.y), 0.42);
		a = mix(k.r, blk * gap, step(0.12, w));
		c = mix(vec3(0.93, 0.72, 0.24), vec3(1.0, 0.95, 0.7), clamp(p.y, 0.0, 1.0));
		c = mix(c, vec3(1.0, 0.98, 0.85), w * 0.6 * h1(cell));
		add = vec3(0.65, 0.45, 0.08) * k.b * 0.4;
	} else if (mode == 8) { // Settings: plain metal with a slow glint
		float x = mod(t * 1.3, em.x + 8.0) - 1.0;
		c = mix(vec3(0.6, 0.6, 0.68), vec3(0.9, 0.91, 0.97), clamp(p.y * 1.1, 0.0, 1.0));
		c += vec3(0.5) * live * smoothstep(0.35, 0.0, abs(p.x - p.y * 0.4 - x));
		add = vec3(0.35, 0.35, 0.45) * k.b * 0.3;
	}
	vec3 rest = mix(col, vec3(1.0), 0.15);
	vec3 body = mix(mix(rest, c, 0.2) * 0.94, c, live);
	return vec4(body * a + add * live * (1.0 - a * 0.6), a + (1.0 - a) * live * 0.25 * k.b);
}

void fragment() {
	// 0.6 and 0.85 are MenuName's PAD.x and FOOT
	vec2 p = vec2(UV.x * em.x - 0.6, (1.0 - UV.y) * em.y - 0.85);
	COLOR = fx(mask, UV, p) * COLOR.a;
}
