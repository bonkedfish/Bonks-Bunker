// club_stage_top - D-216 the stage of Sweet Sensations: black mirror lacquer with fine boards and heel scuffs. World space. D-217: more scuffs and fine scratches in the middle (wear).
shader_type spatial;
render_mode cull_back;
uniform float wear = 0.0;
varying vec3 wp;
float h1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 23758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float b = wp.x / 0.14;
	float gap = 1.0 - smoothstep(0.0, max(fwidth(b), 0.02) * 1.5, abs(fract(b) - 0.5) * -1.0 + 0.5);
	float scuff = smoothstep(0.62, 0.9, vn(wp.xz * vec2(9.0, 3.0)) * 0.6 + vn(wp.zx * 22.0) * 0.4);
	ALBEDO = mix(vec3(0.022, 0.014, 0.024), vec3(0.06, 0.05, 0.06), scuff) * (1.0 - 0.7 * gap) * mix(0.8, 1.2, h1(vec2(floor(b), 1.0)));
	ROUGHNESS = 0.08 + scuff * 0.3 + gap * 0.3;
	SPECULAR = 0.7;
	if (wear > 0.0) {
		float near = clamp(1.0 - fwidth(wp.x) * 60.0, 0.0, 1.0);
		float a = smoothstep(0.7, 0.85, vn(vec2(dot(wp.xz, vec2(0.8, 0.6)) * 170.0, dot(wp.xz, vec2(-0.6, 0.8)) * 4.0)));
		float b2 = smoothstep(0.72, 0.86, vn(vec2(dot(wp.xz, vec2(0.45, -0.89)) * 150.0, dot(wp.xz, vec2(0.89, 0.45)) * 3.0)));
		float dull = smoothstep(0.4, 0.75, vn(wp.xz * 1.6));
		ALBEDO = mix(ALBEDO, vec3(0.13, 0.12, 0.125), clamp(max(a, b2) * near * dull * 0.6 * wear, 0.0, 1.0));
		ROUGHNESS = clamp(ROUGHNESS + dull * 0.16 * wear, 0.0, 1.0);
	}
}
