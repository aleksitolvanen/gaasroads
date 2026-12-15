// Dark Matter's black hole: one quad far behind the finish, drawn the way a
// camera near one would see it. A black shadow, a thin photon ring, the hot
// accretion disc crossing in front, and the disc's far side bent by gravity
// into an arc over the top and a thinner one underneath. The side of the
// disc that turns toward the eye is beamed brighter and whiter.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 hot : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 warm : source_color = vec3(1.0, 0.55, 0.15);
uniform vec3 ember : source_color = vec3(0.5, 0.09, 0.03);
uniform float energy = 1.7;
// Radius of the shadow, in the quad's half-width
uniform float hole = 0.2;
// How flat the disc looks: 0 edge on, 1 face on
// Kept nearly edge on, so the near side of the disc passes above the far end
// of the road and the road is read against the shadow
uniform float tilt = 0.09;
uniform float lean = 0.14;
// Turns per second
uniform float spin = 0.012;
// 0 = both sides alike, 1 = the receding side goes dark
uniform float beaming = 0.6;

// Brightness (x) and heat (y) of the disc at radius x, in shadow radii
vec2 disc(float x, float c, float turn, float fine) {
	float inner = smoothstep(1.28, 1.6, x);
	float outer = 1.0 - smoothstep(2.4, 4.7, x);
	float heat = clamp(1.0 - (x - 1.3) / 3.1, 0.0, 1.0);
	// Streaks wound around the hole
	float n = texture(noise_tex, vec2(x * fine, turn * 3.0 + TIME * spin)).r;
	float lanes = 0.72 + 0.28 * sin(x * 13.0 + n * 5.0);
	float streak = (0.3 + 1.25 * n) * lanes;
	float d = 1.0 - beaming * c;
	return vec2(inner * outer * streak * d * d * (0.12 + heat * heat * 1.25), heat * (0.55 + 0.45 * d));
}

vec3 fire(vec2 bh) {
	float h = clamp(bh.y, 0.0, 1.0);
	return mix(ember, mix(warm, hot, h * h), smoothstep(0.0, 0.55, h)) * bh.x;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float cl = cos(lean);
	float sl = sin(lean);
	p = vec2(p.x * cl + p.y * sl, p.y * cl - p.x * sl);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float x = r / hole;
	float up = p.y / max(r, 0.0001);
	float side = p.x / max(r, 0.0001);

	// The disc itself, seen almost edge on
	vec2 q = vec2(p.x, p.y / tilt) / hole;
	float xd = length(q);
	float turn = atan(q.y, q.x) / 6.2831853;
	vec2 direct = disc(xd, q.x / max(xd, 0.0001), turn, 0.55);
	float shadow = 1.0 - smoothstep(0.97, 1.03, x);
	// Its far side is hidden behind the shadow
	direct.x *= 1.0 - step(0.0, p.y) * shadow;

	// The far side again, bent over the top: the band from 1.05 to 2 shadow
	// radii shows the whole disc, inner edge innermost
	float leave = smoothstep(1.03, 1.12, x);
	vec2 over = disc(1.3 + (x - 1.05) * 3.4, side, turn + 0.37, 0.8);
	over.x *= leave * smoothstep(-0.35, 0.5, up) * 1.5;
	// And once more underneath, thinner and fainter
	vec2 under = disc(1.3 + (x - 1.03) * 9.5, side, turn + 0.71, 1.1);
	under.x *= leave * smoothstep(-0.15, 0.7, -up) * 0.9;

	float d = 1.0 - beaming * side;
	// The lowest part of the rim lies behind the far end of the road: it is
	// kept dim, so gaps and edges there are read against the dark
	float low = mix(0.22, 1.0, smoothstep(-0.97, -0.45, up));
	under.x *= low;
	float ring = max(1.0 - abs(x - 1.035) / 0.03, 0.0) * (0.55 + 0.45 * d) * low;
	// The glare of the whole thing on the dust around it
	float g = 1.0 - r;
	float glare = g * g * g * (0.1 + 0.12 * d) * (1.0 - shadow) * low;

	vec3 col = fire(direct) + fire(over) + fire(under) + hot * (ring * 1.3) + warm * glare;
	col *= energy;
	// Keep the streaks readable where the disc is brightest
	col = col / (1.0 + 0.32 * col);
	float light = max(col.r, max(col.g, col.b));
	float a = clamp(max(shadow, light), 0.0, 1.0);
	// Mixed in by a, so divide first: light adds, the shadow covers
	ALBEDO = col / max(a, 0.001);
	ALPHA = a;
}
