// Detail grain (D-141) — fine grit up close on the ground, streets and walls, so a texture tiled in metres doesn't
// go soft when you stand on it. Two octaves of small value noise (7 and 19 cycles a metre) shift the albedo by up
// to +-8% x strength and tilt the normal a little; fades out between fade_start and fade_end metres from the
// camera, and off entirely when the global `detail_quality` is 0 (low tier, graphics.json "detail_grain").
// No textures, no vertex data: p is any surface position in metres (UV on these meshes).
// Use: vec3 g = detail_grain(UV, length(VERTEX), 1.0); alb *= g.x; nrm.xy += g.yz;
global uniform float detail_quality;

float dg_hash(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

float dg_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(dg_hash(i), dg_hash(i + vec2(1.0, 0.0)), u.x), mix(dg_hash(i + vec2(0.0, 1.0)), dg_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// x = albedo multiplier, yz = offset for an encoded (0..1) normal map's xy.
vec3 detail_grain(vec2 p, float dist, float strength) {
	if (detail_quality < 0.5) {
		return vec3(1.0, 0.0, 0.0);
	}
	float fade = (1.0 - smoothstep(6.0, 14.0, dist)) * strength;
	if (fade <= 0.0) {
		return vec3(1.0, 0.0, 0.0);
	}
	vec2 q = p * 19.0 + 3.1;
	float a = dg_noise(p * 7.0);
	float b = dg_noise(q);
	float bx = dg_noise(q + vec2(0.35, 0.0)) - b;
	float by = dg_noise(q + vec2(0.0, 0.35)) - b;
	return vec3(1.0 + ((a * 0.55 + b * 0.45) - 0.5) * 0.16 * fade, vec2(bx, by) * 0.25 * fade);
}
