// Ship body paint: vertex colours carry the livery.
//
// The sun sits ahead of the player in every theme, so the chase camera sees
// the hull's shadow side, lit only by the weak fill light. self_lit keeps the
// livery readable there; the rim picks up each theme's light colour.
shader_type spatial;

uniform float self_lit : hint_range(0.0, 1.0) = 0.4;
uniform float gloss_roughness : hint_range(0.0, 1.0) = 0.3;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	// Vertex colours arrive sRGB-encoded; lighting works in linear
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = paint;
	ROUGHNESS = gloss_roughness;
	METALLIC = 0.05;
	RIM = rim_amount;
	RIM_TINT = 0.3;
	EMISSION = paint * self_lit;
}
