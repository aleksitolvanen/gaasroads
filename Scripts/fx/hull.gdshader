// Dark Matter's warships. Ignores the level's lights: a fixed key light and a
// view rim are worked out per vertex, and the fragment adds plating seams,
// rows of lit windows and the glow of engines, lances and cores.
//
// Mesh:  COLOR.rgb paint, COLOR.a glow mask (0 plating .. 1 light),
//        UV2.y: 0 plating  1 plating with windows  2 steady light
//        3 pulsing light (cores, lances)
shader_type spatial;
render_mode unshaded;

uniform vec3 key_dir = vec3(-0.25, 0.75, 0.6);
uniform vec3 key_col : source_color = vec3(0.7, 1.0, 0.86);
uniform vec3 fill_col : source_color = vec3(0.26, 0.2, 0.4);
uniform vec3 belly_col : source_color = vec3(0.06, 0.34, 0.18);
// The black hole's fire, on whatever faces it
uniform vec3 fire_dir = vec3(0.0, 0.2, -1.0);
uniform vec3 fire_col : source_color = vec3(1.0, 0.6, 0.22);
uniform vec3 rim_col : source_color = vec3(0.3, 1.0, 0.6);
uniform vec3 window_col : source_color = vec3(0.75, 1.0, 0.7);
uniform float glow_energy = 2.4;
// Plates per metre and windows per metre, in the ship's own measure
uniform float plates = 0.22;
uniform float windows = 0.85;
// Seams and windows fade out by this distance, where they would shimmer
uniform float detail_far = 420.0;

varying vec3 v_light;
varying vec3 v_pos;
varying vec3 v_n;
varying float v_rim;
varying float v_face;
varying float v_detail;
varying float v_pat;
varying float v_ph;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - wp;
	float dist = length(to_eye);
	float lit = max(dot(wn, normalize(key_dir)), 0.0);
	v_light = fill_col + key_col * lit + belly_col * max(-wn.y, 0.0) + fire_col * max(dot(wn, normalize(fire_dir)), 0.0);
	float facing = max(dot(wn, to_eye / dist), 0.0);
	v_rim = pow(1.0 - facing, 3.0);
	v_face = facing;
	v_detail = clamp(1.0 - dist / detail_far, 0.0, 1.0);
	v_pos = VERTEX;
	v_n = NORMAL;
	v_pat = UV2.y;
	v_ph = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.013, 0.031, 0.007))) * 6.2831853;
}

void fragment() {
	vec3 an = abs(v_n);
	// Pattern in the plane the face lies in
	vec2 p = v_pos.xy;
	float wall = 1.0;
	if (an.y > an.x && an.y > an.z) {
		p = v_pos.zx;
		wall = 0.0;
	} else if (an.x > an.z) {
		p = v_pos.zy;
	}
	vec3 paint = COLOR.rgb;
	float mask = COLOR.a;

	// Plating: long plates laid like brickwork, each a shade of its own,
	// with dark seams
	vec2 g = p * vec2(plates, plates * 2.3);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float shade = hash(cell);
	float seam = max(step(f.x, 0.028), step(f.y, 0.07));
	// A rivet line across some plates
	float sub = step(abs(f.x - 0.5), 0.012) * step(0.6, shade);
	vec3 col = paint * (0.86 + 0.26 * shade);
	col *= 1.0 - v_detail * (0.45 * seam + 0.25 * sub);
	col *= v_light;
	col += rim_col * (v_rim * 0.3);

	// Windows: short lit slots in rows, on walls only
	if (v_pat > 0.5 && v_pat < 1.5) {
		vec2 w = p * vec2(windows, windows * 0.62);
		vec2 wc = floor(w);
		vec2 wf = fract(w);
		float lit = step(0.52, hash(wc + 17.0)) * step(0.22, wf.x) * step(wf.x, 0.78) * step(0.34, wf.y) * step(wf.y, 0.62);
		float row = step(0.35, hash(vec2(wc.y, 3.0)));
		col += window_col * (lit * row * wall * (0.35 + 0.65 * v_detail) * 1.25);
	}

	float pulse = 1.0;
	if (v_pat > 2.5) {
		// Round lights are hottest where they face the eye
		pulse = (0.7 + 0.3 * sin(TIME * 1.7 + v_ph)) * (0.45 + 0.75 * v_face * v_face);
	}
	ALBEDO = mix(col, paint * (glow_energy * pulse), mask);
}
