// Crater pool (D-224 C): the water at the bottom of the bomb crater: dark and deep in the middle, a dim light far down that slowly turns over, rafts of scum with
// bright seams, bubbles that rise and burst, a burning rim. Opaque, so nothing under it is drawn twice. Mesh: a flat disc, UV = metres from its middle, COLOR.r = 1 at the shore.
// `boil` 0..1 is set by CraterPlace while the boss works it up. Depends on: nothing.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color = vec3(0.10, 0.42, 0.10);
uniform vec3 hot : source_color = vec3(0.62, 1.0, 0.26);
uniform vec3 scum : source_color = vec3(0.13, 0.17, 0.08);
uniform float glow = 1.5;
uniform float boil = 0.0;
uniform float night = 0.0;   // set by CraterPlace: by day it is dark water, by night the lamp of the whole hole
uniform float pool_r = 20.0;

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// Bubbles: rings that grow and vanish, one per square of `s` m at a time of its own.
float bubbles(vec2 p, float s, float rate, float share) {
	vec2 c = floor(p / s);
	vec2 h = hash2(c);
	float t = TIME * rate * (0.6 + h.x) + h.y * 7.0;
	vec2 k = hash2(c + floor(t) * 1.7);
	float f = fract(t);
	if (k.x > share) { return 0.0; }
	float d = length(p / s - c - 0.25 - k * 0.5);
	float r = 0.06 + 0.17 * f;
	return smoothstep(0.045, 0.0, abs(d - r)) * (1.0 - f) + smoothstep(r, 0.0, d) * (1.0 - f) * 0.35;
}

void vertex() {
	VERTEX.y += (sin(UV.x * 0.9 + TIME * 1.1) + sin(UV.y * 1.1 - TIME * 0.9)) * (0.015 + 0.09 * boil) * (1.0 - COLOR.r);
}

void fragment() {
	float t = TIME * (0.012 + 0.08 * boil);
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 into = -v.xz / max(v.y, 0.30);                                              // where the look goes on under the surface
	float shore = smoothstep(0.35, 1.0, COLOR.r);
	float mid = 1.0 - clamp(length(UV) / pool_r, 0.0, 1.0);
	// light far down, slowly turning over
	vec2 turn = vec2(UV.y, -UV.x) * 0.012;
	float d1 = texture(mask, (UV + into * 1.6) / 17.0 + turn + vec2(t, -t * 0.7)).g;
	float d2 = texture(mask, (UV + into * 0.6) / 7.3 - turn - vec2(t * 0.8, t * 1.3) + d1 * 0.05).g;
	float well = smoothstep(0.50, 0.78, d1 * 0.65 + d2 * 0.35 + 0.10 * boil);
	// scum on top, in rafts that hang together towards the shore
	float s1 = texture(mask, UV / 12.0 + turn * 2.0 + vec2(t * 0.5, t * 0.3)).g;
	float s2 = texture(mask, UV / 3.7 + vec2(-t * 0.4, t * 0.6)).g;
	float skin = s1 * 0.68 + s2 * 0.32 + shore * 0.10 - mid * 0.12 - 0.16 * boil;
	float raft = smoothstep(0.53, 0.60, skin);
	float seam = smoothstep(0.045, 0.0, abs(skin - 0.53));
	float pop = clamp(bubbles(UV, 1.7, 0.35 + 0.9 * boil, 0.22 + 0.7 * boil) + bubbles(UV + 9.3, 0.6, 0.6, 0.25 + 0.5 * boil) * 0.7, 0.0, 1.0);
	float edge = smoothstep(0.70, 1.0, COLOR.r + (s2 - 0.5) * 0.30);
	vec3 lit = mix(deep, hot, clamp(well * 0.45 + seam * 0.5 + edge * 0.9 + pop, 0.0, 1.0));
	float power = 0.035 + well * 0.16 * (1.0 - mid * 0.5) + seam * 0.22 + pop * 0.7 + shore * 0.14 + edge * 0.75;
	raft *= 1.0 - max(edge, pop);
	EMISSION = lit * glow * power * mix(1.0, 0.06, raft) * mix(0.8, 1.7, night) * (1.0 + 2.2 * boil);
	ALBEDO = mix(vec3(0.010, 0.030, 0.012), scum * (0.6 + 0.8 * s2), raft);
	ROUGHNESS = mix(0.16, 0.85, raft);
	SPECULAR = 0.16;   // less sky in it than in clean water: it shall look deep
	vec2 g = vec2(dFdx(skin), dFdy(skin));
	NORMAL = normalize(NORMAL + vec3(-g * mix(0.25, 1.2, raft), 0.0));
}
