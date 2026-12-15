// Spark for CPUParticles3D: a thin quad stretched along its velocity, tinted
// and faded by the particle's colour ramp.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float g = exp(-x * x * 10.0) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.6, UV.y);
	ALBEDO = COLOR.rgb * g * 3.0 * COLOR.a;
}
