// The Grid's floor: anti-aliased lines on 22 m cells, a faint sub-grid,
// pulses running along the lanes, all fading with distance.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform vec3 line_col : source_color = vec3(0.1, 0.8, 1.0);
uniform vec3 pulse_col : source_color = vec3(1.0, 0.3, 0.9);
uniform vec3 base_col : source_color = vec3(0.005, 0.01, 0.025);
uniform float cell = 22.0;
uniform float energy = 1.35;
varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Line coverage from screen-space derivatives: one pixel wide at any distance
float grid_line(vec2 p, float w) {
	vec2 g = abs(fract(p - 0.5) - 0.5) / fwidth(p);
	return 1.0 - clamp(min(g.x, g.y) - w, 0.0, 1.0);
}

void fragment() {
	vec2 p = v_world.xz / cell;
	float l = grid_line(p, 0.1);
	float l2 = grid_line(p * 4.0, 0.2) * 0.18;
	// A bright dash travels along every second lane line, each at its own speed
	float lane = floor(p.x + 0.5);
	float run = fract(p.y * 0.08 + TIME * (0.12 + fract(lane * 0.37) * 0.1) + fract(lane * 0.73));
	float on_lane = 1.0 - clamp(abs(fract(p.x - 0.5) - 0.5) / fwidth(p.x) - 0.8, 0.0, 1.0);
	float pulse = on_lane * smoothstep(0.92, 1.0, run) * step(0.5, fract(lane * 0.61));
	float fade = exp(-length(v_world.xz - CAMERA_POSITION_WORLD.xz) * 0.0022);
	ALBEDO = base_col + line_col * (l + l2) * energy * fade + pulse_col * pulse * 3.0 * fade;
}
