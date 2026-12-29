// club_beam - D-216 a light beam in haze: an open cone drawn additively, brightest where you look through most of it, fading along
// its length, with slow smoke drifting through. No depth texture, no volumetrics. Instance colour = light colour x strength.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying vec3 wp;
varying vec3 tint;
float h1(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1,0,0)), f.x), mix(h1(i + vec3(0,1,0)), h1(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h1(i + vec3(0,0,1)), h1(i + vec3(1,0,1)), f.x), mix(h1(i + vec3(0,1,1)), h1(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tint = COLOR.rgb; }
void fragment() {
	float along = UV.y;                       // 0 at the lamp, 1 at the end
	float face = abs(dot(normalize(NORMAL), VIEW));
	float body = pow(face, 1.6);
	float fall = pow(max(1.0 - along, 0.0), 1.35) * 0.85 + exp(-along * 26.0) * 1.6;
	float smoke = 0.55 + 0.9 * vn(wp * 1.1 + vec3(TIME * 0.13, -TIME * 0.06, TIME * 0.09)) * vn(wp * 0.35 - vec3(TIME * 0.05));
	float near = smoothstep(0.3, 2.2, length(VERTEX));  // walking through one doesn't white out the screen
	ALBEDO = tint * body * fall * smoke * near;
}
