// Drifting glow sprites for a MultiMesh (embers, motes, fireflies). Sway, rise
// and blink run per instance in the vertex shader, so no script moves them.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 col : source_color = vec3(1.0, 0.5, 0.15);
uniform float energy = 2.0;
uniform float rise = 0.0;        // m/s upward, looped over rise_span
uniform float rise_span = 40.0;  // m
uniform float sway = 1.5;        // m
uniform float blink = 0.0;       // 0 steady, 1 firefly blink
varying float v_a;

void vertex() {
	float id = float(INSTANCE_ID);
	float ph = fract(id * 0.618034) * 6.2831853;
	vec3 offs = vec3(sin(TIME * 0.4 + ph) * sway, 0.0, cos(TIME * 0.33 + ph * 1.3) * sway);
	v_a = 1.0;
	if (rise > 0.0) {
		float u = fract(TIME * rise / rise_span + fract(id * 0.371));
		offs.y = u * rise_span;
		v_a = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.6, 1.0, u));
	}
	if (blink > 0.0) {
		float b = sin(TIME * (0.8 + fract(id * 0.43) * 1.4) + ph * 3.0);
		v_a *= mix(1.0, smoothstep(0.2, 0.9, b), blink);
	}
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, vec4(MODEL_MATRIX[3].xyz + offs, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = dot(p, p);
	ALBEDO = col * COLOR.rgb * (exp(-r * 6.0) + exp(-r * 30.0) * 0.8) * v_a * energy;
}
