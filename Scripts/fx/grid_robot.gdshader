// The city's working machines: every robot in a stretch of road is an instance
// of one mesh, so they are one draw. Legs, jets and the way it goes are all
// worked out here; no script moves a robot.
//
// Mesh:  COLOR.rgb paint, UV 0..1 across each face, UV2.y part: 0 body,
//        1/2 thighs, 3/4 shins and feet, 6 cargo, 7 head, 8 jets, 9 lift platform
// INSTANCE_CUSTOM: r phase, g length of its beat m, b speed m/s,
//                  a way of moving (0 walks, 1 rides a lift, 2 flies)
//                    + 4 x cargo (0 chip, 1 graphics card, 2 server rack)
shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 key_col : source_color = vec3(0.92, 0.98, 1.0);
uniform vec3 fill_col : source_color = vec3(0.50, 0.55, 0.66);
uniform vec3 ai_col : source_color = vec3(1.0, 0.12, 0.06);
uniform vec3 rim_col : source_color = vec3(0.35, 0.8, 1.0);
uniform vec3 card_col : source_color = vec3(0.62, 0.36, 1.0);

varying vec3 v_light;
varying vec3 v_pos;
varying vec3 v_nl;
varying float v_part;
varying float v_cargo;
varying float v_near;

vec3 turn_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z);
}

void vertex() {
	float part = UV2.y;
	float size = length(MODEL_MATRIX[0].xyz);
	float move = mod(INSTANCE_CUSTOM.a, 4.0);
	float cargo = floor(INSTANCE_CUSTOM.a * 0.25 + 0.01);
	bool rides = move > 0.5 && move < 1.5;
	bool flies = move > 1.5;
	float ph = INSTANCE_CUSTOM.r * 6.2831853;
	float beat = INSTANCE_CUSTOM.g;
	float speed = INSTANCE_CUSTOM.b;
	v_pos = VERTEX;
	v_nl = NORMAL;
	v_part = part;
	v_cargo = cargo;
	vec3 p = VERTEX;
	vec3 n = NORMAL;

	// To and fro along its beat, with a rest at both ends
	float f = fract(TIME * speed / (2.4 * beat) + INSTANCE_CUSTOM.r) * 2.0;
	float there = f < 1.0 ? f : 2.0 - f;
	float s = clamp((there - 0.05) / 0.9, 0.0, 1.0);
	s = smoothstep(0.0, 1.0, s) * 0.3 + s * 0.7;

	if (part > 0.5 && part < 4.5) {
		// Steps follow the ground covered, so the feet do not slide
		float walked = (f < 1.0 ? s : 2.0 - s) * beat / size;
		float g = walked * 1.5 + ph + (mod(part, 2.0) > 0.5 ? 0.0 : 3.14159265);
		float hip = 0.46 * sin(g);
		float knee = 0.75 * max(cos(g), 0.0);
		if (flies) {
			hip = -0.25 + 0.06 * sin(TIME * 1.7 + part + ph);
			knee = 0.5;
		} else if (rides) {
			hip = 0.0;
			knee = 0.0;
		}
		if (part > 2.5) {
			p = turn_x(p - vec3(0.0, 1.3, 0.0), knee) + vec3(0.0, 1.3, 0.0);
			n = turn_x(n, knee);
		}
		p = turn_x(p - vec3(0.0, 2.3, 0.0), hip) + vec3(0.0, 2.3, 0.0);
		n = turn_x(n, hip);
	} else if (part > 5.5 && part < 6.5) {
		vec3 dims = cargo < 0.5 ? vec3(2.6, 2.6, 0.34) : (cargo < 1.5 ? vec3(3.9, 1.75, 0.62) : vec3(2.0, 2.7, 1.3));
		float tilt = cargo < 1.5 ? 0.55 : 0.0;
		p = turn_x(p * dims, tilt) + vec3(0.0, cargo < 1.5 ? 3.15 : 3.3, cargo < 1.5 ? -1.75 : -1.65);
		n = turn_x(n, tilt);
	} else if (part > 7.5 && part < 8.5) {
		if (flies) {
			p.y = 2.75 + (p.y - 2.75) * (0.8 + 0.2 * sin(TIME * 31.0 + ph + p.x * 3.0));
		} else {
			p = vec3(0.0, 3.6, 0.0);
		}
	} else if (part > 8.5 && !rides) {
		p = vec3(0.0, 2.4, 0.0);
	}
	if (flies) {
		p = turn_x(p - vec3(0.0, 2.4, 0.0), -0.5) + vec3(0.0, 2.4, 0.0);
		n = turn_x(n, -0.5);
	}
	if (rides) {
		p.y += s * beat / size;
	} else {
		float ang = 3.14159265 * (smoothstep(0.95, 1.05, f) + smoothstep(1.95, 2.05, f) + smoothstep(1.95, 2.05, f + 2.0) - 1.0);
		float ca = cos(ang);
		float sa = sin(ang);
		p.xz = vec2(ca * p.x + sa * p.z, -sa * p.x + ca * p.z);
		n.xz = vec2(ca * n.x + sa * n.z, -sa * n.x + ca * n.z);
		p.z -= s * beat / size;
		if (flies) {
			p.y += 0.3 * sin(TIME * 1.3 + ph);
		}
	}
	VERTEX = p;
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * n);
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - wp;
	float dist = length(to_eye);
	v_light = fill_col + key_col * max(dot(wn, vec3(-0.25, 0.86, 0.44)), 0.0) + ai_col * 1.2 * max(dot(wn, vec3(0.0, 0.0, -1.0)), 0.0);
	v_near = clamp(1.4 - dist / 160.0, 0.0, 1.0);
}

void fragment() {
	vec3 c = COLOR.rgb * v_light;
	// Plates: a lit edge round every face and a dark joint inside it
	vec2 e = min(UV, 1.0 - UV);
	float edge = min(e.x, e.y);
	float aa = max(fwidth(UV.x), fwidth(UV.y));
	float rim = 1.0 - smoothstep(0.02, 0.03 + aa, edge);
	if (v_part > 8.5) {
		// Lift platform: hazard stripes on its sides, lit underneath
		float bar = step(0.5, fract((v_pos.x + v_pos.z + v_pos.y) * 0.9));
		c = v_nl.y > 0.5 ? c * 1.4 + rim_col * rim * 0.3 : mix(vec3(0.02), vec3(0.85, 0.55, 0.08), bar) * 0.9;
		c = v_nl.y < -0.5 ? rim_col * 0.5 : c;
	} else if (v_part > 7.5) {
		// Jets: white at the nozzle, blue at the tip
		float t = clamp((v_pos.y - 0.9) / 1.85, 0.0, 1.0);
		c = mix(vec3(0.05, 0.25, 0.9), vec3(0.75, 0.95, 1.0), t * t);
	} else if (v_part > 6.5) {
		c += rim_col * rim * 0.10 * v_near;
		// One red eye slot across the face, wrapping a little round the sides
		float slot = step(abs(v_pos.y - 4.86), 0.1) * step(v_pos.z, -0.25);
		c = mix(c, vec3(0.02), step(abs(v_pos.y - 4.86), 0.17) * step(v_pos.z, -0.2));
		c = mix(c, ai_col * 1.6 + 0.12, slot);
	} else if (v_part > 5.5) {
		vec3 an = abs(v_nl);
		if (v_cargo < 0.5) {
			// A chip: gold pins round a lit die
			vec2 q = v_pos.xy * 2.6;
			vec2 a = abs(q);
			float m = max(a.x, a.y);
			float pins = an.z > 0.5 ? step(1.1, m) * step(0.45, fract(min(a.x, a.y) * 2.6 + 0.2))
				: step(0.45, fract((an.y > 0.5 ? a.x : a.y) * 2.6 + 0.2));
			c = mix(vec3(0.015, 0.05, 0.05), vec3(0.95, 0.68, 0.22), pins);
			if (an.z > 0.5) {
				c += vec3(0.1, 0.95, 0.8) * (step(m, 0.55) * 0.9 + (1.0 - smoothstep(0.0, 0.06, abs(m - 0.85))) * 0.6);
			}
		} else if (v_cargo < 1.5) {
			// A graphics card: three fans in a dark shroud, a violet light along the top
			vec2 q = v_pos.xy * vec2(3.9, 1.75);
			c = vec3(0.055, 0.06, 0.075) * (v_light + 0.4);
			if (an.z > 0.5) {
				float cell = clamp(floor(q.x / 1.24 + 0.5), -1.0, 1.0);
				vec2 d = q - vec2(cell * 1.24, 0.0);
				float r = length(d);
				float ang = atan(d.y, d.x) + TIME * 5.0 * (cell == 0.0 ? -1.0 : 1.0);
				float blade = smoothstep(-0.25, 0.25, sin(ang * 7.0 + r * 4.0)) * step(0.17, r);
				c = mix(c, vec3(0.012) + vec3(0.17, 0.19, 0.23) * mix(0.5, blade, v_near), step(r, 0.54));
				c += card_col * (1.0 - smoothstep(0.0, 0.05 + aa, abs(r - 0.57))) * 0.9;
				c += card_col * step(0.79, abs(q.y)) * 0.9;
			} else if (an.y > 0.5) {
				c = card_col * 1.1;
			} else {
				c += vec3(0.3) * step(0.5, fract(q.y * 4.0));
			}
		} else {
			// A server rack: drawers with a row of status lights each
			vec2 q = vec2((an.x > 0.5 ? v_pos.z * 1.3 : v_pos.x * 2.0), v_pos.y * 2.7);
			c = vec3(0.075, 0.085, 0.11) * (v_light + 0.3);
			if (an.y < 0.5) {
				float u = (q.y + 1.35) / 0.3;
				c *= 0.45 + 0.55 * step(0.16, fract(u));
				float l = (q.x + 1.0) / 0.16;
				float h = fract(sin(dot(vec2(floor(l), floor(u)), vec2(12.99, 78.2))) * 4375.5);
				float on = step(0.4, h) * step(0.3, fract(h * 13.0 + TIME * (0.4 + h)));
				float led = on * step(0.3, fract(l)) * step(0.35, fract(u)) * step(fract(u), 0.8) * step(edge, 2.0) * step(0.08, e.x);
				c += mix(vec3(0.2, 0.95, 1.0), ai_col, step(0.9, h)) * led * mix(0.5, 1.0, v_near);
			}
			c += rim_col * rim * 0.5;
		}
	} else {
		c *= 1.0 - 0.45 * v_near * smoothstep(0.03, 0.04, edge) * (1.0 - smoothstep(0.07, 0.08 + aa, edge));
		c += rim_col * rim * 0.12 * v_near;
		// A red light in the chest, and the pack's vents
		if (v_part < 0.5 && abs(v_pos.x) < 0.5) {
			if (v_nl.z < -0.5 && length(v_pos.xy - vec2(0.0, 3.75)) < 0.2) {
				c = ai_col * 1.3 + 0.1;
			}
			if (v_pos.z > 1.0) {
				c *= 0.35 + 0.65 * step(0.45, fract(v_pos.y * 4.0));
			}
		}
	}
	ALBEDO = c;
}
