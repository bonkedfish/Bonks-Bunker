// plant_card.gdshaderinc - D-219 what grass.gdshader and plant_cards.gdshader share: the alpha of the plant atlas that keeps
// its cover when it gets small, and the ground's own colour at a spot (the same noise and numbers as ground.gdshader and
// data/art/streets.json "ground"), so that grass grows out of the ground's colour and melts into it far away.
#ifndef PLANT_CARD
#define PLANT_CARD

const vec3 GROUND_BASE = vec3(0.131, 0.132, 0.048);  // grass_dry + grass_dirt photo means x their tint, pulled to olive, linear
const vec3 GROUND_GREEN = vec3(0.477, 1.0, 0.264);   // green_tint, linear

float pc_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float pc_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(pc_hash(i), pc_hash(i + vec2(1.0, 0.0)), u.x), mix(pc_hash(i + vec2(0.0, 1.0)), pc_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float pc_fbm(vec2 p) {
	return pc_noise(p) * 0.58 + pc_noise(p * 2.13 + 7.1) * 0.27 + pc_noise(p * 4.71 + 3.3) * 0.15;
}

// The ground's colour round a world spot (x, z): its green and dry patches and its broad light and dark.
vec3 ground_colour(vec2 at) {
	vec3 c = GROUND_BASE;
	c = mix(c, c * GROUND_GREEN, 0.9 * smoothstep(0.45, 0.75, pc_fbm(at / 9.0 + 31.0)));
	c *= 0.65 + pc_noise(at / 70.0 + 11.3) * 0.7;
	return c;
}

// Small pictures of thin blades lose their alpha: raise it by how far the picture is shrunk.
float card_alpha(sampler2D tex, vec2 uv, float a) {
	float lod = textureQueryLod(tex, uv).x;
	return a * (1.0 + max(lod, 0.0) * 0.2);
}
#endif
