// club_wear - D-217 the shared part of the light wear in Sweet Sensations: strength, the lines people walk, noise. Everything is
// measured in the club's own metres (model space: x across, z from the front to the back, y 0.12 = ground floor, 4.3 = balcony).
// Values come from data/club/<club id>.json "wear" (ClubWear). wear 0 = the material exactly as without wear.
uniform float wear = 0.0;
uniform vec4 walks[16];        // x0, z0, x1, z1
uniform int walks_ground = 0;  // the first ones are on the ground floor ...
uniform int walks_all = 0;     // ... the rest on the balcony

float wh(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float wn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(wh(i), wh(i + vec2(1, 0)), f.x), mix(wh(i + vec2(0, 1)), wh(i + vec2(1, 1)), f.x), f.y); }
// Height above the floor of the storey the point is on.
float w_height(float y) { return y > 4.2 ? y - 4.3 : y - 0.12; }
// 1 on the lines people walk, soft uneven edges.
float w_walked(vec3 lp) {
	bool up = lp.y > 4.2;
	float d = 9.0;
	for (int i = up ? walks_ground : 0; i < (up ? walks_all : walks_ground); i++) {
		vec2 a = walks[i].xy, b = walks[i].zw - walks[i].xy;
		vec2 q = lp.xz - a;
		d = min(d, length(q - b * clamp(dot(q, b) / max(dot(b, b), 0.001), 0.0, 1.0)));
	}
	return smoothstep(1.0, 0.25, d + (wn(lp.xz * 1.7) - 0.5) * 0.7);
}
// Scuffs of shoes: short level streaks between heights h0 and h1; s = metres along the surface.
float w_scuffs(float s, float h, float h0, float h1) {
	float band = smoothstep(h0 - 0.04, h0 + 0.03, h) * smoothstep(h1 + 0.06, h1 - 0.06, h);
	if (band <= 0.0) return 0.0;
	return band * smoothstep(0.62, 0.86, wn(vec2(s * 5.0, h * 46.0)) * 0.7 + wn(vec2(s * 1.3, h * 9.0)) * 0.42);
}
