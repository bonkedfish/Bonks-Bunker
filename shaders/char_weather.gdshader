// char_weather — D-162 / D-164 a see-through overlay pass (material_overlay, set by CharacterWeather only while a
// person is wet, dusty, grimy, bloody or torn) over a character's own materials. Per-instance values, so one material
// serves everyone:
//   wet   darker and glossy, more on the head / shoulders the rain hits first (D-162)
//   dust  a dry tan film, more low down (D-162)
//   grime road dirt in splotches, more low down and on the knees (D-164)
//   blood dark red stains, splashed on the front of the body (D-164)
//   tear  dark slits / holes in the cloth (D-164)
//   glow  a sick green light in the skin of the dead in a radiation storm (D-224, WeatherDead)
// Splotch shapes come from noise on the model-space position, so they stay put on the body as it moves.
// Depends on: nothing.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

instance uniform float wet = 0.0;
instance uniform float dust = 0.0;
instance uniform float grime = 0.0;
instance uniform float blood = 0.0;
instance uniform float tear = 0.0;
instance uniform float body_h = 1.8;
instance uniform float glow = 0.0;
uniform vec3 dust_color : source_color = vec3(0.62, 0.52, 0.38);
uniform vec3 grime_color : source_color = vec3(0.2, 0.17, 0.13);
uniform vec3 blood_color : source_color = vec3(0.28, 0.03, 0.02);

varying vec3 v_p;

float h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1103, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_p = VERTEX / max(body_h, 0.01);  // 0 at the feet .. 1 at the top of the head
}

void fragment() {
	float y = v_p.y;
	vec3 col = vec3(0.0);
	float a = 0.0;
	float d = dust * (0.35 + (1.0 - smoothstep(0.05, 0.6, y)) * 0.65) * (1.0 - wet);
	if (d > 0.0) { col = dust_color; a = d * 0.55; }
	float g = grime * smoothstep(0.45, 0.7, n3(v_p * 9.0) + (1.0 - smoothstep(0.0, 0.55, y)) * 0.35);
	if (g > 0.0) { col = mix(col, grime_color, g); a = max(a, g * 0.75); }
	float b = blood * smoothstep(0.62, 0.78, n3(v_p * 7.0 + 3.1)) * smoothstep(0.3, 0.55, y) * (1.0 - smoothstep(0.85, 0.95, y));
	if (b > 0.0) { col = mix(col, blood_color, b); a = max(a, b * 0.9); }
	float t = tear * step(0.8, n3(v_p * vec3(30.0, 6.0, 30.0))) * step(0.2, y) * (1.0 - step(0.88, y));
	if (t > 0.0) { col = mix(col, vec3(0.03), t); a = max(a, t); }
	float w = wet * (0.55 + smoothstep(0.35, 0.9, y) * 0.45);
	if (w > a) {
		ALBEDO = col * 0.4;
		ROUGHNESS = 0.18;
		SPECULAR = 0.7;
		ALPHA = max(a, w * 0.42);
	} else {
		ALBEDO = col;
		ROUGHNESS = 1.0;
		SPECULAR = 0.1;
		ALPHA = a;
	}
	if (glow > 0.0) {  // brightest at the rim and in veins
		float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		float vein = smoothstep(0.1, 0.0, abs(n3(v_p * 11.0 + 5.0) - 0.5));
		float g = glow * (0.03 + rim * 0.16 + vein * 0.12);
		EMISSION = vec3(0.16, 1.0, 0.3) * g;
		ALPHA = max(ALPHA, clamp(g * 1.5, 0.0, 0.4));
	}
}
