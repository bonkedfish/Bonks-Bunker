// season — D-161 autumn and winter, shared by the foliage, grass, plant, ground, street and far-shell shaders.
// Globals (SeasonDirector sets them from data/art/seasons.json; project.godot defaults = summer = the old look):
//   autumn 0..1 (leaves turn, grass and ground go straw-brown), snow 0..1 (white on up-facing surfaces, grass
//   pressed down), leaf_drop 0..1 (share of broadleaf foliage gone: crowns thin out, bare at 1), freeze 0..1
//   (puddles turn to ice), autumn_a / autumn_b / autumn_c (leaf colours), autumn_straw (grass), snow_color.
// All terms are mixes by these amounts, so at 0 nothing changes.
global uniform float autumn;
global uniform float snow;
global uniform float leaf_drop;
global uniform float freeze;
global uniform vec3 autumn_a;
global uniform vec3 autumn_b;
global uniform vec3 autumn_c;
global uniform vec3 autumn_straw;
global uniform vec3 snow_color;

float season_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1103, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Smooth noise 0..1 in the world, for surfaces that have none of their own.
float season_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(season_hash(i), season_hash(i + vec3(1, 0, 0)), f.x), mix(season_hash(i + vec3(0, 1, 0)), season_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(season_hash(i + vec3(0, 0, 1)), season_hash(i + vec3(1, 0, 1)), f.x), mix(season_hash(i + vec3(0, 1, 1)), season_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// How "leafy green" a vertex colour is (0 for bark, buildings, grey stone).
float season_green(vec3 c) {
	return clamp((c.g - max(c.r, c.b)) * 8.0 + 0.2 * step(0.02, c.g - c.b), 0.0, 1.0);
}

// Autumn colour for foliage: one of three leaf colours per tree (seed = the tree's position), mixed in by autumn
// and how green the colour was. Brightness follows the original so shading survives.
vec3 season_foliage(vec3 col, vec3 seed) {
	if (autumn <= 0.0) {
		return col;
	}
	float h = season_hash(floor(seed));
	vec3 pick = h < 0.34 ? autumn_a : (h < 0.67 ? autumn_b : autumn_c);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	return mix(col, pick * (0.6 + lum * 1.6), autumn * season_green(col));
}

// Straw-brown for grass and ground plants in autumn.
vec3 season_straw(vec3 col) {
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	return mix(col, autumn_straw * (0.55 + lum * 1.3), autumn * 0.75);
}

// Snow lying on a surface whose world normal points up by `up` (0..1); `n` = a 0..1 noise to break the edge.
vec3 season_snow(vec3 col, float up, float n) {
	float cover = snow * smoothstep(0.45, 0.8, up) * smoothstep(0.0, 0.35, snow + n * 0.5 - 0.25);
	return mix(col, snow_color, clamp(cover, 0.0, 1.0));
}

// D-224: under about 0.6 (snow or ash out of the weather, not a whole winter) it lies in patches that grow together, instead of an even veil.
float season_snow_cover(float up, float n) {
	float flat_up = smoothstep(0.45, 0.8, up);
	float full = snow * smoothstep(0.0, 0.35, snow + n * 0.5 - 0.25);
	float thin = smoothstep(0.66 - snow * 0.8, 0.92 - snow * 0.8, n) * min(snow * 6.0, 0.9);
	return clamp(mix(thin, full, smoothstep(0.55, 0.8, snow)) * flat_up, 0.0, 1.0);
}
