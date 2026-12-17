// Data on its way to The Grid's eye: streaks of light along the streets. Each
// streak stands at the start of its run and is moved here, so no script runs.
//
// Mesh: UV across -1..1, along 0 at the head to 1, COLOR.r where on its run it
//       starts, g speed in 100 m/s, a 1 on a red one
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 col_a : source_color = vec3(0.3, 0.85, 1.0);
uniform vec3 col_b : source_color = vec3(1.0, 0.12, 0.06);
uniform float energy = 1.6;
// The run in metres
uniform float run = 420.0;

varying flat vec3 v_col;

void vertex() {
	float at = fract(COLOR.r + TIME * COLOR.g * 100.0 / run);
	v_col = (COLOR.a < 0.5 ? col_a : col_b) * energy * smoothstep(0.0, 0.04, at) * (1.0 - smoothstep(0.96, 1.0, at));
	VERTEX.z -= at * run;
}

void fragment() {
	ALBEDO = v_col * (1.0 - UV.x * UV.x) * (1.0 - UV.y) * (1.0 - UV.y);
}
