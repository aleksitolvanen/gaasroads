// Bright streak on a flat strip (laser bolts, warp-out streaks): the strip
// turns about its own long axis to face the camera, with a white core, a
// coloured soft edge and a brighter head.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 col : source_color = vec3(0.2, 1.0, 0.4);
uniform float energy = 3.0;
uniform float width = 0.7;

void vertex() {
	// Local Z is the streak's length; X is turned toward the camera and
	// rescaled to width, whatever the strip's own width
	vec3 axis = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz;
	vec3 side = normalize(cross(axis, normalize(CAMERA_POSITION_WORLD - centre)));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(centre + side * VERTEX.x * width, 1.0)).xyz;
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.25, UV.y) * mix(1.0, 0.35, UV.y);
	ALBEDO = (vec3(exp(-x * x * 40.0)) + col * exp(-x * x * 5.0) * 0.6) * along * energy;
}
