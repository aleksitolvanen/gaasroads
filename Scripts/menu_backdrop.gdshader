// The menu's far background: the picture, drifting gas, the dark behind the
// list, and a grain finer than one step of brightness so dark skies do not band.
shader_type canvas_item;

uniform vec2 window = vec2(1280.0, 720.0);
uniform vec2 shade_x = vec2(0.40, 0.56); // the list's side is dark up to x, clear from y
uniform float shade = 0.82;
uniform float shade_far = 0.0;
uniform float foot = 0.55;
uniform vec2 foot_y = vec2(0.86, 0.97);
uniform sampler2D flow : filter_linear, hint_default_black;
uniform float flow_by = 0.0; // how far the gas travels in one turn, as a share of the picture
uniform float clock = 0.0;
uniform int live = 0; // 0 nothing, 1 storms flash, 2 the far light breathes

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float wave(float t) {
	float i = floor(t);
	return mix(hash(vec2(i, 7.0)), hash(vec2(i + 1.0, 7.0)), smoothstep(0.0, 1.0, fract(t)));
}

float storm_at(vec2 cell) {
	float id = hash(cell);
	return 0.25 + 1.1 * pow(wave(clock * (3.0 + 4.0 * id) + id * 50.0), 3.0) + 0.35 * wave(clock * 1.1 + id * 9.0);
}

void fragment() {
	vec3 c;
	vec2 v = flow_by > 0.0 ? (texture(flow, UV).rg - 0.50196) * 2.0 : vec2(0.0);
	if (dot(v, v) > 0.0004) {
		// Two copies of the picture slide along the flow and swap while the other is unseen
		vec2 step_by = v * vec2(0.5625, 1.0) * flow_by;
		float a = fract(clock);
		float b = fract(clock + 0.5);
		c = mix(texture(TEXTURE, UV - step_by * (a - 0.5)).rgb, texture(TEXTURE, UV - step_by * (b - 0.5)).rgb, abs(a * 2.0 - 1.0));
	} else {
		c = texture(TEXTURE, UV).rgb;
	}
	if (live == 1) {
		// Storm light is the only violet in the picture; each cloud keeps its own time
		float storm = clamp((c.b - c.r) * 8.0, 0.0, 1.0);
		if (storm > 0.0) {
			// Four neighbouring timings blended, so no cloud is cut where two areas meet
			vec2 g = UV * vec2(9.0, 5.0) - 0.5;
			vec2 i = floor(g);
			vec2 f = smoothstep(0.0, 1.0, fract(g));
			float lit = mix(mix(storm_at(i), storm_at(i + vec2(1.0, 0.0)), f.x), mix(storm_at(i + vec2(0.0, 1.0)), storm_at(i + vec2(1.0, 1.0)), f.x), f.y);
			c *= mix(1.0, lit, storm);
		}
	} else if (live == 2) {
		c *= 1.0 - 0.22 * wave(clock * 0.9) * smoothstep(0.42, 0.05, distance(UV * vec2(1.0, 0.5625), vec2(0.73, 0.31)));
	}
	vec2 at = FRAGCOORD.xy / window;
	float dark = mix(shade, shade_far, smoothstep(shade_x.x, shade_x.y, at.x));
	dark = max(dark, foot * smoothstep(foot_y.x, foot_y.y, at.y));
	c *= 1.0 - dark;
	COLOR = vec4(c + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0, 1.0);
}
