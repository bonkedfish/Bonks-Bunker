// Rain rings (D-142) — expanding rings where drops land on standing water (lakes, rivers, puddles). Two staggered
// layers of 0.45 m cells; a cell holds a ring with chance = the global `rain` (0..1, WeatherDirector), each on its
// own phase, growing to 0.13 m and fading. Fades out between 10 and 26 m; skipped when quality < 0.5 (the low tier's
// wet_quality) or when it isn't raining. ALU only.
// Use: vec3 r = rain_rings(UV, TIME, length(VERTEX), wet_quality); xy = slope to add to the normal, z = ring amount.
global uniform float rain;

float rr_hash(vec2 p) {
	p = fract(p * vec2(443.897, 441.423));
	p += dot(p, p.yx + 19.19);
	return fract((p.x + p.y) * p.x);
}

vec3 rain_rings(vec2 p, float t, float dist, float quality) {
	if (quality < 0.5 || rain < 0.02) {
		return vec3(0.0);
	}
	float fade = 1.0 - smoothstep(10.0, 26.0, dist);
	if (fade <= 0.0) {
		return vec3(0.0);
	}
	vec3 acc = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * 2.2 + float(layer) * vec2(17.3, 5.9);
		vec2 cell = floor(q);
		float h = rr_hash(cell + float(layer) * 7.0);
		if (h > rain) {
			continue;
		}
		float phase = fract(t * 1.15 + h * 13.7);
		vec2 c = vec2(0.3) + 0.4 * vec2(rr_hash(cell + 1.7), rr_hash(cell + 3.1));
		vec2 d = fract(q) - c;
		float r = length(d);
		float ring = (1.0 - smoothstep(0.0, 0.04, abs(r - phase * 0.3))) * (1.0 - phase);
		acc.xy += d / max(r, 0.001) * ring;
		acc.z += ring;
	}
	return acc * fade;
}
