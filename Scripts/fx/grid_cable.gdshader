// Cables strung from tower to tower on The Grid, with signals running along
// them. The mesh is each cable's line, twice: the strip gets its width here,
// turned to the camera and never thinner than about a pixel.
//
// Mesh: NORMAL along the cable, UV side -1 or 1 and metres along, COLOR.r seed
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cold : source_color = vec3(0.12, 0.5, 0.75);
uniform vec3 hot : source_color = vec3(1.0, 0.14, 0.06);
uniform float width = 0.55;

varying flat float v_head;
varying float v_line;

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - VERTEX;
	float dist = length(to_eye);
	float w = max(width, dist * 0.0032);
	VERTEX += normalize(cross(NORMAL, to_eye)) * UV.x * w * 0.5;
	v_line = (0.45 + 0.55 * width / w) * (1.0 - smoothstep(260.0, 620.0, dist));
	float seed = COLOR.r;
	v_head = fract(TIME * (30.0 + 40.0 * fract(seed * 7.1)) / 190.0 + seed * 5.0) * 190.0 - 20.0;
}

void fragment() {
	float d = UV.y - v_head;
	float fire = exp(-d * d * 0.05) + 0.45 * exp(min(d, 0.0) * 0.12) * step(d, 0.0);
	ALBEDO = (cold * 0.55 + mix(hot * 1.5, vec3(1.1, 0.8, 0.7), exp(-d * d * 0.2)) * fire) * (1.0 - UV.x * UV.x) * v_line;
}
