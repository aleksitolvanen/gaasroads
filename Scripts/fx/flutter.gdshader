// Butterflies for a MultiMesh: two flat wings that flap about the body's
// long axis while the whole insect wanders around where its instance stands.
// INSTANCE_CUSTOM.rgb is the wing colour, .a a random number.
shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 v_col;
varying vec2 v_uv;

void vertex() {
	float ph = INSTANCE_CUSTOM.a * 6.2831853;
	float flap = 0.15 + 1.05 * abs(sin(TIME * (7.0 + 4.0 * INSTANCE_CUSTOM.a) + ph));
	float side = abs(VERTEX.x);
	VERTEX = vec3(VERTEX.x * cos(flap), side * sin(flap), VERTEX.z);
	// A slow wander: a loop a few metres across, bobbing as it goes
	vec3 off = vec3(sin(TIME * 0.5 + ph) * 2.6, sin(TIME * 0.9 + ph * 1.7) * 1.1 + 0.35 * sin(TIME * 6.0 + ph), cos(TIME * 0.37 + ph * 0.6) * 2.6);
	VERTEX += (vec4(off, 0.0) * MODEL_MATRIX).xyz / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	v_col = INSTANCE_CUSTOM.rgb * COLOR.rgb;
	v_uv = UV;
}

void fragment() {
	// A dark edge and a pale spot, as on a real wing
	float edge = smoothstep(0.7, 1.0, abs(v_uv.x));
	vec3 c = mix(v_col * 1.15, vec3(0.05, 0.04, 0.06), edge * 0.85);
	c = mix(c, vec3(1.0), smoothstep(0.12, 0.05, length(vec2(abs(v_uv.x) - 0.82, v_uv.y - 0.5))) * 0.8);
	ALBEDO = c;
}
