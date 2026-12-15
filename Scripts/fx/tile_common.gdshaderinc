// Shared by the six worlds' tile shaders: where a fragment sits on its tile,
// per-tile random numbers and filtered lines. Tiles are 2 m squares with
// borders on odd world coordinates; one height step is 0.5 m. Nothing here
// moves a vertex: the drawn edge of a block is the edge the ship collides with.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
// Top of this height's blocks in metres, and 0..1 from height 1 to 9
uniform float top_y = 0.5;
uniform float level = 0.0;

varying vec3 v_world;
varying vec3 v_wn;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Coverage of a line of half-width w by a pixel of footprint aa at distance d
// from the line's centre. Far away it fades to the line's share of the pixel
// instead of flickering.
float band(float d, float w, float aa) {
	aa = max(aa, 0.0001);
	return clamp((min(d + 0.5 * aa, w) - max(d - 0.5 * aa, -w)) / aa, 0.0, 1.0);
}

// Tile coordinates of the fragment. On a top face: x and z in tiles. On a
// side: the distance along the face in tiles, and the height in steps.
vec2 tile_coords(out bool top) {
	// The underside counts as a top: it shows through the see-through ice
	top = abs(v_wn.y) > 0.5;
	if (top) {
		return v_world.xz * 0.5 + 0.5;
	}
	float along = abs(v_wn.x) > 0.5 ? v_world.z : v_world.x;
	return vec2(along * 0.5 + 0.5, v_world.y * 2.0);
}

// A side face's grooves: one per height step, none on the block's bottom
// edge, where a dark line would blur the block's outline
float side_groove(vec2 q, vec2 aa) {
	return band(abs(fract(q.y + 0.5) - 0.5), 0.06, aa.y) * step(0.5, q.y);
}

// The shadow line under a side face's top edge
float under_top(vec2 q, vec2 aa) {
	return band(top_y * 2.0 - q.y, 0.1, aa.y);
}

// A pattern's coordinates turned a quarter turn 0 to 3 times and mirrored or
// not, picked per tile, so one pattern gives eight tiles
vec2 turn(vec2 f, float rnd) {
	vec2 c = f - 0.5;
	float k = floor(rnd * 8.0);
	if (mod(k, 2.0) > 0.5) c = vec2(-c.y, c.x);
	if (mod(floor(k * 0.5), 2.0) > 0.5) c = -c;
	if (k > 3.5) c.x = -c.x;
	return c + 0.5;
}
