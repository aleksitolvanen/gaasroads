// Dark disc with a dark rim on a quad just behind the finish gate, so the
// gate's whole outline also reads against a bright backdrop such as Solar
// Burn's sun. ring_r is the gate ring's radius as a fraction of half the
// quad; fade 1..0 as the gate dissolves.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform float ring_r = 0.92;
uniform float disc = 0.7;
uniform float rim = 0.9;
uniform float fade = 1.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = (r < ring_r ? disc : rim * smoothstep(1.0, ring_r, r)) * fade;
}
