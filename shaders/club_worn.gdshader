// club_worn - D-217 the plain painted / covered surfaces of Sweet Sensations with a little use on them. wear 0 is what LandmarkKit's
// flat ORMMaterial3D draws (its missing texture reads as roughness 1, metallic 1: that is the look the room was lit for).
// kind: 0 black lacquer, 1 velvet, 2 brass, 3 stone tops, 4 speaker boxes, 5 the channelled fronts of bar and stage.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;  // as BaseMaterial3D writes them
#include "res://shaders/club_wear.gdshaderinc"
uniform vec4 albedo : source_color = vec4(1.0);
uniform int kind = 0;
varying vec3 lp;
varying vec3 ln;

void vertex() { lp = VERTEX; ln = NORMAL; }

void fragment() {
	vec3 c = albedo.rgb;
	float rough = 1.0;
	if (wear > 0.0) {
		vec3 n = normalize(ln);
		float h = w_height(lp.y);
		float s = abs(n.x) > abs(n.z) ? lp.z : lp.x;
		float side = 1.0 - smoothstep(0.3, 0.6, abs(n.y));
		float soft = wn(lp.xz * 3.1 + lp.y * 2.3);
		float fine = wn(lp.xz * 31.0 + lp.y * 27.0);
		float edge = smoothstep(0.2, 0.45, n.y) * smoothstep(0.96, 0.8, n.y);  // the rounded upper edges
		if (kind == 0) {
			c = mix(c, vec3(0.13, 0.11, 0.115), w_scuffs(s, h, 0.02, 0.3) * side * 0.55 * wear);
			c = mix(c, vec3(0.2, 0.145, 0.1), edge * smoothstep(0.55, 0.72, soft * 0.6 + fine * 0.45) * 0.6 * wear);
			c += vec3(0.022, 0.02, 0.018) * smoothstep(0.9, 1.0, n.y) * smoothstep(0.3, 0.8, soft) * wear;  // dust on top
		} else if (kind == 1) {
			float g = dot(c, vec3(0.3, 0.5, 0.2));
			float rub = smoothstep(0.45, 0.85, n.y) * smoothstep(0.25, 0.7, soft);       // seats, arms, backs: the pile is flat there
			float nap = (soft - 0.5) * 0.06 + (fine - 0.5) * 0.05;
			c = mix(c, mix(vec3(g), c, 0.62) * 1.25, rub * 0.55 * wear) * (1.0 + nap * wear);
			c *= 1.0 - 0.3 * w_scuffs(s, h, 0.02, 0.16) * side * wear;
		} else if (kind == 2) {
			float tarnish = smoothstep(0.42, 0.8, soft * 0.65 + fine * 0.35);
			float hand = lp.y > 4.2 ? smoothstep(0.07, 0.03, abs(h - 1.04)) : 0.0;     // the balcony's rail
			float foot = smoothstep(0.05, 0.02, abs(h - 0.2)) * step(lp.x, -7.8) * step(lp.z, 2.4) + smoothstep(0.04, 0.02, abs(h - 0.3)) * step(lp.y, 4.0);
			float rub = clamp(hand * smoothstep(0.2, 0.55, wn(vec2(lp.x + lp.z, 3.0) * 1.1)) + foot * smoothstep(0.25, 0.6, wn(vec2(lp.z * 2.2, 1.0))), 0.0, 1.0);
			c *= mix(vec3(1.0), vec3(0.74, 0.7, 0.68), tarnish * 0.65 * (1.0 - rub) * wear);
			c = mix(c, c * 1.22 + 0.02, rub * wear);
			rough = mix(1.0, 0.42, rub * wear);
		} else if (kind == 3) {
			float chip = edge * step(0.8, wn(vec2(atan(n.x, n.z) * 9.0 + lp.z * 8.0, lp.x * 8.0))) * step(0.4, fine);
			c = mix(c, vec3(0.2, 0.185, 0.19), chip * 0.7 * wear);
			float cloth = smoothstep(0.5, 0.85, wn(lp.xz * vec2(4.0, 9.0)) * 0.6 + wn(lp.xz * vec2(70.0, 8.0)) * 0.4) * smoothstep(0.9, 1.0, n.y);
			c += vec3(0.009, 0.0085, 0.0095) * cloth * wear;                                // wiped a thousand times
		} else if (kind == 4) {
			c += vec3(0.05, 0.046, 0.042) * smoothstep(0.85, 1.0, n.y) * (0.45 + 0.55 * soft) * wear;  // dust
			float corner = 1.0 - smoothstep(0.86, 0.97, max(abs(n.x), max(abs(n.y), abs(n.z))));
			c = mix(c, vec3(0.13, 0.12, 0.11), corner * smoothstep(0.45, 0.7, fine) * 0.7 * wear);
		} else {
			c = mix(c, vec3(0.24, 0.17, 0.22), w_scuffs(s, h, 0.12, 0.46) * 0.55 * wear);
			c *= 1.0 - 0.14 * smoothstep(0.4, 0.75, soft) * smoothstep(0.7, 0.2, h) * wear;
		}
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = 1.0;
}
