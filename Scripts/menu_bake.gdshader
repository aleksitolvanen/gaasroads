// Packs sharp letters and two blurs of them into one texture, once per size.
shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 em = vec2(8.0, 2.0);
void fragment() {
	float g = 0.0; float b = 0.0; float gw = 0.0; float bw = 0.0;
	for (int i = 0; i < 64; i++) {
		float r = sqrt((float(i) + 0.5) / 64.0); float an = float(i) * 2.39996;
		vec2 o = vec2(cos(an), sin(an)) * r; float w = exp(-r * r * 2.0);
		g += texture(src, UV + o * 0.075 / em).a; gw += 1.0;
		b += texture(src, UV + o * 0.5 / em).a * w; bw += w;
	}
	COLOR = vec4(texture(src, UV).a, g / gw, b / bw, 1.0);
}
