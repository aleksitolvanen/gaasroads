// Solar flares: four arches of glowing plasma that stand on a star's surface.
// Each MultiMesh instance is one ribbon, a sheet of an arch; the vertex shader
// bends it into a loop with both feet in the sphere, lets it rise, hang and
// sink back, and picks a new place for it while it is under the surface. No
// script moves them. The node stands at the star's centre.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float star_r = 90.0;
uniform float height = 32.0;    // tallest arch, m
// From the star's centre toward the part of the flight that sees it best
uniform vec3 toward = vec3(0.30, -0.18, 0.94);
uniform float energy = 1.0;

varying float v_fade;
varying float v_flow;
varying float v_drain;
varying float v_seed;
varying float v_len;

// Sheets in an arch, one inside the other
const int SHEETS = 3;
// A sun is huge, so its arches take minutes: one round, and the share of it an
// arch stands. No top may move faster than 0.6 m a second. ROUND_S has to
// divide WRAP, where the engine's TIME starts again at 0, or the arches would
// jump there.
const float ROUND_S = 360.0;
const float STAND = 0.8;
const float WRAP = 3600.0;

float hash(float a, float b) {
	vec3 p = fract(vec3(a, b, a + b) * vec3(0.1031, 0.1130, 0.0937) + 0.17);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 arch(float u, vec3 n, vec3 t, vec3 up, float half_w, float h, float lean, float way, float stood) {
	float a = u * PI;
	float s = sin(a);
	// Wider above its feet than between them
	float x = cos(a) * half_w * (1.0 + 0.175 * s * h / max(half_w, 1.0));
	float base = sqrt(max(star_r * star_r - half_w * half_w, 1.0)) - 1.5;
	// Slow waves along the arch, or it would look like a drawn curve
	float wave = h * 0.022 * s;
	float dx = sin(u * 8.0 + way + stood * 0.03) * wave;
	float dy = sin(u * 11.0 + way * 1.7 - stood * 0.02) * wave;
	return n * base + t * (x + lean * s * s + dx) + up * (s * h + dy);
}

void vertex() {
	int slot = INSTANCE_ID / SHEETS;
	float b = float(slot);
	float m = float(INSTANCE_ID % SHEETS);

	// A quarter of a round apart; slots 0 and 1, the two big arches, half a
	// round, so one of them is always up
	float turn_of = slot == 1 ? 0.5 : (slot == 2 ? 0.25 : (slot == 3 ? 0.75 : 0.0));
	float clock = TIME / ROUND_S + turn_of;
	float cycle = mod(floor(clock), WRAP / ROUND_S);
	float stood = fract(clock) * ROUND_S;       // seconds since it came up
	// The inner sheets rise a little after the outer one
	float l = clamp(fract(clock) / STAND * 1.08 - m * 0.04, 0.0, 1.0);
	float rise = smoothstep(0.0, 0.36, l);
	float sink = smoothstep(0.6, 1.0, l);
	float lift = rise * (1.0 - sink);
	v_fade = smoothstep(0.0, 0.07, l) * (1.0 - smoothstep(0.92, 1.0, l));
	v_drain = sink;
	// Gas streams from one foot over the top to the other
	v_flow = stood * 0.012;

	// Slots 0 to 2 stand round the lower limb: the cockpit's frame hides the
	// upper half. Slot 3 stands on the face near the limb, where its top is
	// seen against the dark; on the bright middle it would not show.
	vec3 ax = normalize(toward);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), ax));
	vec3 above = cross(ax, right);
	float r1 = hash(b + 1.0, cycle + 3.0);
	float r2 = hash(b + 17.0, cycle + 11.0);
	float r3 = hash(b + 41.0, cycle + 29.0);
	float r4 = hash(b + 71.0, cycle + 5.0);
	bool limb = slot < 3;
	float round_a = limb ? radians(212.0 + 52.0 * float(slot) + 34.0 * (r1 - 0.5)) : radians(205.0 + 85.0 * r1);
	float polar = limb ? radians(mix(74.0, 88.0, r2)) : radians(mix(48.0, 62.0, r2));
	vec3 out_dir = right * cos(round_a) + above * sin(round_a);
	vec3 n = normalize(ax * cos(polar) + out_dir * sin(polar));
	// Along the limb, so the arch is seen from its side, turned a little
	vec3 along = normalize(cross(ax, n));
	vec3 across = cross(n, along);
	float turn = (r3 - 0.5) * (limb ? 1.2 : 2.4);
	vec3 t = along * cos(turn) + across * sin(turn);
	// The one on the face leans toward the limb, or it would be seen from above
	vec3 up = normalize(n + (limb ? 0.0 : 0.75) * normalize(out_dir - ax * 0.2));

	// Slot 2 is small: it is on the road's side, where the ship flies past close by
	float size = mix(0.6, 1.0, r4) * (slot == 2 ? 0.55 : (limb ? 1.0 : 0.8));
	float h = height * size * (1.0 - 0.16 * m) * lift;
	float half_w = height * size * mix(0.42, 0.74, hash(b + 53.0, cycle + 7.0)) * (1.0 - 0.13 * m);
	// The sheets stand a little apart, turned against each other
	n = normalize(n + (across * (m - 1.0) * 0.02 + along * (hash(m, b + cycle) - 0.5) * 0.03));
	t = normalize(t + cross(n, t) * (m - 1.0) * 0.2);
	t = normalize(t - n * dot(n, t));
	float lean = (hash(b + 5.0, cycle + 19.0) - 0.5) * h * 0.45 + sin(stood * 0.025 + b * 2.0 + m * 0.6) * h * 0.1;

	float u = UV.x;
	float way = r3 * 6.28 + m * 2.1;
	vec3 p = arch(u, n, t, up, half_w, h, lean, way, stood);
	vec3 p2 = arch(u + 0.01, n, t, up, half_w, h, lean, way, stood);
	vec3 p0 = arch(u - 0.01, n, t, up, half_w, h, lean, way, stood);
	vec3 at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 dir = normalize(p2 - p0 + vec3(0.0001));
	vec3 side = cross(dir, normalize(at - CAMERA_POSITION_WORLD));
	// Where an arch runs straight at the eye its ribbon has no side to show
	float seen = length(side);
	v_fade *= smoothstep(0.06, 0.35, seen);
	side /= max(seen, 0.001);
	float s = sin(u * PI);
	// No wider than its bend, or the ribbon would fold over itself
	float ca = cos(u * PI);
	float bend = pow(half_w * half_w * s * s + h * h * ca * ca, 1.5) / max(half_w * h, 0.01);
	float ribbon = min(height * size * mix(0.5, 0.4, m * 0.5) * mix(0.4, 1.0, s) * mix(0.6, 1.0, lift), 1.5 * bend);
	VERTEX = p + side * (UV.y * 2.0 - 1.0) * ribbon * 0.5;
	v_seed = r1 * 7.0 + m * 1.7;
	v_len = (half_w + h) * 2.2;
}

void fragment() {
	float v = UV.y * 2.0 - 1.0;
	float foot = min(UV.x, 1.0 - UV.x) * 2.0;          // 0 at a foot, 1 at the top
	float along = UV.x * v_len / 60.0 - v_flow;
	float warp = textureLod(noise_tex, vec2(along * 0.18 + v_seed * 0.7, v * 0.06 + v_seed), 3.0).r - 0.5;
	float d = v + warp * 0.9 * sin(UV.x * PI);
	// Stretched along the arch, the noise gives many fine threads side by side;
	// coarser clouds of it drift along them
	float threads = texture(noise_tex, vec2(along * 0.05 + v_seed * 0.31, d * 0.50 + v_seed * 1.3)).r;
	float clouds = textureLod(noise_tex, vec2(along * 0.30 + v_seed * 1.9, d * 0.12 + v_seed * 0.5), 2.0).r;
	threads = smoothstep(0.28, 0.82, threads);
	clouds = smoothstep(0.25, 0.75, clouds);
	float edge = 1.0 - smoothstep(0.45, 1.0, abs(v));
	float gas = exp(-d * d * 3.0) * edge * (0.26 + 0.86 * threads) * mix(0.5, 1.25, clouds);
	// As the arch sinks its top thins out first
	float thin = mix(1.0, 1.0 - smoothstep(0.25, 1.25, foot), v_drain * 0.7) * v_fade * smoothstep(0.0, 0.3, foot);
	// Thin gas glows gold, denser gas yellow, the densest threads pale yellow
	vec3 c = mix(vec3(1.15, 0.74, 0.05), vec3(1.25, 1.1, 0.25), smoothstep(0.1, 0.5, gas));
	c = mix(c, vec3(1.35, 1.27, 0.6), smoothstep(0.55, 1.05, gas));
	float a = clamp(gas * 1.3, 0.0, 1.0);
	ALBEDO = c * a * thin * energy;
	// Adds a little light over what it covers, so no dark rim shows
	ALPHA = a * thin * 0.75;
}
