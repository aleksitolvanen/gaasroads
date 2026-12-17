// The machine over The Grid: a black ball with a red iris that looks down at
// the ship, its name glowing on a rim round the iris. One flat disc, drawn
// solid, so the sky behind it costs nothing; grid_sky.gdshader draws its halo.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, skip_vertex_transform;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
// 1024 x 192: the name with room round it for its glow
uniform sampler2D name_tex : filter_linear_mipmap;
uniform vec3 name_col : source_color = vec3(1.0, 0.30, 0.07);
uniform vec3 hot : source_color = vec3(1.0, 0.10, 0.05);
uniform vec3 cold : source_color = vec3(0.2, 0.75, 1.0);
// Where it looks: how far the ball is turned right and up, as sines
uniform vec2 look = vec2(0.0);

// On the ball, as shares of its radius: the thin rings inside and outside the
// name, the circle the name's middle runs on, and half its length and height
const vec2 RINGS = vec2(0.342, 0.64);
const float NAME_AT = 0.50;
const vec2 NAME_HALF = vec2(0.88, 0.161);
// Turns a distance on the ball into the iris's own measure
const float LENS = 1.84;
// The disc is drawn this much nearer and smaller, which looks the same but puts
// it before everything more than 420 m ahead. Without it the tips of distant
// pyramids stand in front of the iris.
const float NEARER = 0.47;

varying vec2 v_p;
varying flat vec3 v_to;
varying flat vec3 v_side;
varying flat vec3 v_up;
varying flat float v_breathe;

void vertex() {
	v_p = vec2(VERTEX.x, -VERTEX.z);
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * NEARER;
	v_to = vec3(look, sqrt(1.0 - dot(look, look)));
	v_side = normalize(cross(vec3(0.0, 1.0, 0.0), v_to));
	v_up = cross(v_to, v_side);
	v_breathe = 0.5 + 0.5 * sin(TIME * 0.7);
}

void fragment() {
	float r = length(v_p);
	float px = fwidth(v_p.x);
	vec3 n = vec3(v_p, sqrt(max(1.0 - r * r, 0.0)));
	// The place on the ball as seen from where it looks
	float facing = dot(n, v_to);
	vec2 e = vec2(dot(n, v_side), dot(n, v_up));
	float at = length(e);
	vec3 c = vec3(0.006, 0.008, 0.014);
	c += cold * 0.22 * pow(min(r, 1.0), 14.0) * (0.35 + 0.65 * smoothstep(-0.4, 1.0, v_p.y));
	if (facing > 0.0 && at < RINGS.y + 0.03) {
		float er = at * LENS;
		// From the top, clockwise
		float a = atan(e.x, e.y);
		float aa = 1.2 * px / max(facing, 0.35);
		vec2 ring = 1.0 - smoothstep(vec2(0.0), vec2(aa + 0.006), abs(at - RINGS));
		c += hot * (0.9 * ring.x + 0.4 * ring.y);
		if (at < RINGS.x) {
			float fibre = texture(noise_tex, vec2(a * 1.2732, er * 0.35 - TIME * 0.02)).r;
			float iris = smoothstep(0.16, 0.2, er) * (1.0 - smoothstep(0.4, 0.56 + 0.03 * v_breathe, er));
			vec3 glow = mix(vec3(1.0, 0.34, 0.12), hot, smoothstep(0.17, 0.34, er));
			c += glow * iris * (0.22 + 1.15 * fibre) * (0.8 + 0.3 * v_breathe);
			c += vec3(1.6, 1.2, 0.88) * exp(-er * er * 900.0);
			c *= 1.0 - 0.22 * step(0.5, fract(e.y * 24.0));
		}
		vec2 q = vec2(a * NAME_AT, at - NAME_AT) / NAME_HALF;
		vec2 room = 1.0 - abs(q);
		if (min(room.x, room.y) > 0.0) {
			vec2 uv = vec2(q.x, -q.y) * 0.5 + 0.5;
			float lod = max(log2(px * 512.0 / NAME_HALF.x), 0.0);
			c += hot * textureLod(name_tex, uv, max(lod, 4.0)).r * 0.8 * smoothstep(0.0, 0.3, min(room.x * 4.0, room.y));
			c = mix(c, name_col * (1.05 + 0.10 * v_breathe), textureLod(name_tex, uv, max(lod - 0.5, 0.0)).r);
		} else if (room.x < -0.02) {
			// Ticks run round the part of the rim the name leaves free
			c += hot * 0.7 * step(0.9, fract((a - TIME * 0.06) * 9.549)) * smoothstep(0.09, 0.08, abs(at - NAME_AT));
		}
	} else {
		c += vec3(0.02, 0.028, 0.045) * step(0.5, fract(at * LENS * 6.0));
	}
	// The ball's edge fades into its halo, which smooths it
	ALBEDO = mix(c, hot * 0.4, smoothstep(1.0 - 2.0 * px, 1.0, r));
}
