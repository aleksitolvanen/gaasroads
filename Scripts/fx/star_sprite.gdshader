// Round, soft star or dust sprite for a MultiMesh; each instance twinkles on
// its own phase.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform float twinkle = 0.45;
uniform float boost = 2.3;
varying float v_tw;

void vertex() {
	// Billboard that keeps the instance's scale
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	float id = float(INSTANCE_ID);
	v_tw = 1.0 - twinkle * (0.5 + 0.5 * sin(TIME * (1.5 + fract(id * 0.618) * 3.0) + id * 12.9898));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = dot(p, p);
	ALBEDO = tint.rgb * COLOR.rgb * (exp(-r * 18.0) + exp(-r * 4.0) * 0.25) * v_tw * boost;
}
