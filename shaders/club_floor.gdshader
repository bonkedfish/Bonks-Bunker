// club_floor - D-216 the polished floor of Sweet Sensations: dark hexagon tiles with thin brass joints, scuffed where people walk,
// a little glitter in the terrazzo. D-217: ground dull on the walked lines, a cracked tile here and there (wear). World space, no textures. Used by data/landmarks/downtown_bars.json materials.
shader_type spatial;
render_mode cull_back;
#include "res://shaders/club_wear.gdshaderinc"

varying vec3 wp;
varying vec3 lp;

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }

float wear_n(vec2 p) { return smoothstep(0.35, 0.75, vn(p * 9.0)); }

void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wp.xz / 0.55;
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 0.8660254)) / s.xyxy) + 0.5;
	vec4 hd = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec2 q = dot(hd.xy, hd.xy) < dot(hd.zw, hd.zw) ? hd.xy : hd.zw;
	vec2 id = p - q;
	q = abs(q);
	float e = 0.5 - max(q.x, dot(q, vec2(0.5, 0.8660254)));
	float w = fwidth(e);
	float near = clamp(1.0 - w * 12.0, 0.0, 1.0);
	float joint = (1.0 - smoothstep(0.006, 0.006 + w * 1.2, e)) * mix(0.15, 0.75, near);
	float tone = h1(floor(id * 7.0));
	float scuff = vn(wp.xz * 1.3) * 0.6 + vn(wp.xz * 6.0) * 0.4;
	float fleck = step(0.985, h1(floor(wp.xz * 160.0))) * near;
	vec3 c = mix(vec3(0.016, 0.012, 0.02), vec3(0.035, 0.022, 0.04), tone) * mix(0.8, 1.35, scuff);
	c += fleck * vec3(0.2, 0.17, 0.14);
	ALBEDO = mix(c, vec3(0.3, 0.18, 0.07), joint);
	METALLIC = joint * 0.8;
	ROUGHNESS = mix(mix(0.16, 0.42, smoothstep(0.35, 0.8, scuff)), 0.3, joint);
	SPECULAR = 0.55;
	if (wear > 0.0) {
		float w = w_walked(lp) * (1.0 - joint);
		ALBEDO = mix(ALBEDO, ALBEDO * 0.98 + vec3(0.001), w * wear);
		ROUGHNESS = mix(ROUGHNESS, 0.36, w * (0.35 + 0.4 * wear_n(lp.xz)) * wear);
		float dust = smoothstep(9.3, 10.7, max(abs(lp.x), abs(lp.z) - 4.0)) * (0.4 + 0.6 * wn(lp.xz * 2.3));
		ALBEDO += vec3(0.009, 0.0085, 0.008) * dust * wear;
		ROUGHNESS = mix(ROUGHNESS, 0.5, dust * 0.6 * wear);
		float k = h1(floor(id * 7.0) + 5.0);
		if (k < 0.03) {  // a hairline crack across the tile, one corner gone dull
			float a = k * 900.0;
			vec2 u = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (p - id);
			float line = abs(u.y + (vn(vec2(u.x * 5.0, a)) - 0.5) * 0.16);
			float cr = 1.0 - smoothstep(0.004, 0.004 + fwidth(u.y) * 1.3, line);
			ALBEDO = mix(ALBEDO, vec3(0.075, 0.066, 0.068), cr * (1.0 - joint) * mix(0.25, 0.7, near) * min(wear, 1.0));
		}
	}
}
