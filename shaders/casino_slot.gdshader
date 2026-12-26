// Slot cabinet (D-216): a whole machine in one draw. UV2.x says what a face is: 0 painted body (its machine's colour, metal flake), 1 lit art glass
// (UV into assets/casino/slot_art.png, moved to the machine's cell by `theme`), 2 LED edge strip (UV.x = metres along it, chasing), 3 brass / chrome
// (COLOR), 4 black plastic, 5 stool leather. `flash` 0..1 = this machine is winning. `seed` keeps neighbours out of step.
// D-217 `wear` (0 = none): kicked paint at shoe height, chips, scratches, a rubbed deck edge, crazed seats, tape on some of them. mask = assets/casino/wear_mask.png.
shader_type spatial;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wear = 0.0;
uniform float glass_energy = 0.5;
instance uniform float theme = 0.0;
instance uniform float seed = 0.0;
instance uniform float flash = 0.0;
instance uniform float power = 1.0;  // 0 = unplugged
varying flat float kind;
varying flat vec3 body;
varying flat vec3 led;
varying vec3 at;
varying vec3 facing;
void vertex() {
	kind = UV2.x; at = VERTEX; facing = NORMAL;
	int t = int(theme + 0.5);
	vec3 b[6] = vec3[](vec3(0.03, 0.06, 0.30), vec3(0.42, 0.07, 0.02), vec3(0.20, 0.05, 0.20), vec3(0.01, 0.20, 0.21), vec3(0.03, 0.17, 0.05), vec3(0.17, 0.02, 0.22));
	vec3 l[6] = vec3[](vec3(1.0, 0.62, 0.12), vec3(1.0, 0.30, 0.05), vec3(1.0, 0.45, 0.32), vec3(0.15, 1.0, 0.75), vec3(0.75, 1.0, 0.12), vec3(0.95, 0.18, 0.85));
	body = b[t]; led = l[t];
	if (kind > 0.5 && kind < 1.5) { UV = (UV + vec2(mod(float(t), 3.0), floor(float(t) / 3.0))) / vec2(3.0, 2.0); }
}
void fragment() {
	ALBEDO = COLOR.rgb; ROUGHNESS = 0.3; METALLIC = 0.0; vec3 em = vec3(0.0);
	float blink = 1.0 + flash * 0.9 * step(0.5, fract(TIME * 2.2));
	float show = smoothstep(0.80, 0.82, fract(TIME * 0.045 + seed * 7.0));  // attract mode, each machine at its own time
	blink *= 1.0 + show * 0.35 * sin(TIME * 5.0 + UV.y * 30.0);
	if (kind < 0.5) { ALBEDO = body * 0.6; METALLIC = 0.35; ROUGHNESS = 0.28; }
	else if (kind < 1.5) { vec3 a = texture(art, UV).rgb; ALBEDO = a * 0.1; ROUGHNESS = 0.08; float w = 0.92 + 0.08 * sin(TIME * 1.7 + seed * 6.3 + UV.x * 20.0); em = a * a * glass_energy * w * blink * 1.25 + a * 0.05; }
	else if (kind < 2.5) { float p = fract(UV.x * 1.4 - TIME * (0.55 + flash) + seed); float s = 0.35 + 0.65 * smoothstep(0.35, 1.0, p); ALBEDO = vec3(0.02); em = led * led * s * 0.5 * blink; }
	else if (kind < 3.5) { METALLIC = 1.0; ROUGHNESS = 0.22; }
	else if (kind < 4.5) { ALBEDO = vec3(0.018); ROUGHNESS = 0.35; }
	else { ALBEDO = mix(body, vec3(0.16, 0.015, 0.02), 0.6); ROUGHNESS = 0.45; }
	if (wear > 0.0 && (kind < 0.5 || kind > 2.5)) {
		vec3 f = abs(facing); vec2 p = (f.x > 0.6 ? at.zy : (f.y > 0.6 ? at.xz : at.xy)) + seed * 7.0; vec4 m = texture(mask, p / 0.8);
		float foot = smoothstep(0.40, 0.04, at.y);
		if (kind < 0.5) {
			float s = foot * smoothstep(0.46, 0.70, m.g); ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.4))) + 0.022, s * 0.5 * wear);
			float chip = smoothstep(0.735, 0.765, m.b + foot * 0.05); ALBEDO = mix(ALBEDO, vec3(0.16, 0.15, 0.145), chip * 0.8 * wear); METALLIC = mix(METALLIC, 0.75, chip * wear);
			ALBEDO += m.r * 0.03 * wear; ROUGHNESS += (s * 0.3 + m.r * 0.2 + (m.g - 0.5) * 0.15) * wear;
		} else if (kind < 3.5) { ALBEDO *= 1.0 - 0.12 * wear * smoothstep(0.45, 0.80, m.b); ROUGHNESS += (0.09 * smoothstep(0.40, 0.75, m.g) + 0.2 * m.r) * wear; }
		else if (kind < 4.5) { ALBEDO += (0.018 * smoothstep(0.5, 0.7, m.g) + 0.03 * m.r) * wear; ROUGHNESS += 0.2 * m.g * wear; }
		else {
			ALBEDO = mix(ALBEDO, ALBEDO * 1.5 + vec3(0.03, 0.02, 0.015), m.a * 0.6 * wear); ROUGHNESS += (m.g - 0.5) * 0.3 * wear;
			float pick = fract(seed * 23.7); vec2 q = at.xz - vec2((pick - 0.15) * 0.25, 0.80); float ta = pick * 40.0; q = mat2(vec2(cos(ta), sin(ta)), vec2(-sin(ta), cos(ta))) * q;
			float tape = step(pick, 0.30) * step(0.6, facing.y) * step(at.y, 0.70) * step(abs(q.x) + m.b * 0.006, 0.075) * step(abs(q.y), 0.024);   // about one seat in three
			ALBEDO = mix(ALBEDO, vec3(0.125, 0.12, 0.11) * (0.75 + 0.5 * m.g), tape * step(0.3, wear));
		}
	}
	EMISSION = em * mix(0.015, 1.0, power);
}
