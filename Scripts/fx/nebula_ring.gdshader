// Nebula Run's great ring on a flat quad: banded gas that turns faster near
// the hot inner edge, around a see-through centre.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float inner = 0.22;
uniform float outer = 0.5;
uniform float energy = 2.2;
uniform vec3 hot : source_color = vec3(1.0, 0.92, 0.7);
uniform vec3 mid : source_color = vec3(1.0, 0.45, 0.08);
uniform vec3 cold : source_color = vec3(0.55, 0.08, 0.12);

varying float v_near;

void vertex() {
	// The track runs through the ring: full brightness beyond 300 m falls to
	// 28% within 84 m, so flying through never whites out the view
	v_near = clamp(length(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD) / 300.0, 0.28, 1.0);
}

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	float t = clamp((r - inner) / (outer - inner), 0.0, 1.0);
	float spin = TIME * 0.05 / max(r, 0.05);
	// Level 0: the angle jumps at its seam (see space_sky.gdshader)
	float n = textureLod(noise_tex, vec2(a * 3.0 + spin, r * 3.0), 0.0).r;
	float n2 = textureLod(noise_tex, vec2(a * 7.0 + spin * 1.6, r * 9.0 + 0.3), 0.0).r;
	float bands = 0.55 + 1.3 * n * n2;
	float body = smoothstep(inner - 0.01, inner + 0.03, r) * (1.0 - smoothstep(outer - 0.12, outer, r));
	vec3 col = mix(hot, mid, smoothstep(0.0, 0.35, t));
	col = mix(col, cold, smoothstep(0.35, 1.0, t));
	vec3 c = col * body * bands * mix(1.6, 0.35, t);
	// Thin bright line on the inner edge
	c += hot * exp(-pow((r - inner) / 0.006, 2.0)) * 1.5;
	ALBEDO = c * energy * v_near;
}
