// Expanding shock ring on a flat quad. The node's scale sets its radius; age
// 0..1 fades it out.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec3 col : source_color = vec3(1.0, 0.6, 0.3);
uniform float age = 0.0;
uniform float energy = 2.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ring = exp(-pow((r - 0.85) / 0.06, 2.0)) + exp(-pow((r - 0.8) / 0.2, 2.0)) * 0.3;
	ALBEDO = col * ring * energy * (1.0 - age) * (1.0 - age);
}
