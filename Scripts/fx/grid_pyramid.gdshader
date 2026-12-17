// The Tyrell Corporation's pyramids on The Grid. Windows come from the place on
// the wall, so the mesh needs none.
//
// Mesh: COLOR.rgb paint, COLOR.a 1 on lit trim, UV2.y 0 a wall of windows, 1 plain
// INSTANCE_CUSTOM: r seed
shader_type spatial;
render_mode unshaded;

uniform vec3 window_col : source_color = vec3(1.0, 0.66, 0.30);
uniform vec3 eye_col : source_color = vec3(1.0, 0.10, 0.05);

varying vec2 v_p;
varying vec3 v_paint;
varying flat float v_windows;
varying flat float v_seed;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	vec3 p = VERTEX * length(MODEL_MATRIX[1].xyz);
	bool side = abs(NORMAL.x) > abs(NORMAL.z);
	v_p = vec2(side ? p.z : p.x, p.y);
	v_seed = floor(INSTANCE_CUSTOM.r * 377.0) + (side ? 57.0 : 0.0);
	v_windows = UV2.y < 0.5 && NORMAL.y < 0.8 ? 1.0 : 0.0;
	v_paint = COLOR.rgb * (0.55 + 0.45 * max(NORMAL.y, 0.0) + (side ? 0.0 : 0.25));
	v_paint = mix(v_paint, COLOR.rgb * 1.3, COLOR.a) + eye_col * 0.03 * smoothstep(0.0, 60.0, p.y);
}

void fragment() {
	vec3 c = v_paint;
	// Warm from its own floods at the foot
	c += vec3(0.20, 0.10, 0.04) * exp(-max(v_p.y, 0.0) * 0.09) * (1.0 - COLOR.a);
	if (v_windows > 0.5) {
		// A ledge every 5 m, a floor every 1.25 m, a window every 1.1 m
		float ledge = fract(v_p.y / 5.0);
		c *= 0.45 + 0.55 * smoothstep(0.0, 0.10, ledge);
		vec2 w = v_p / vec2(1.1, 1.25);
		vec2 id = floor(w);
		vec2 f = fract(w);
		vec2 px = fwidth(v_p);
		float near = clamp(1.5 - max(px.x, px.y) * 1.1, 0.0, 1.0);
		float block = hash12(floor(id / vec2(9.0, 4.0)) + v_seed);
		float share = 0.12 + 0.62 * block * block;
		float on = step(1.0 - share, hash12(id + v_seed * 3.0));
		float pane = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.75);
		c += window_col * mix(share * 0.22, on * pane * 0.95, near) * step(0.1, ledge);
	}
	ALBEDO = c;
}
