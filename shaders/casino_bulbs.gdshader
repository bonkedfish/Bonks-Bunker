// Casino bulbs (D-216): rows of marquee bulbs in one mesh. UV.x = the bulb's number in its run, UV.y = pattern (0 steady, 1 chase of 3, 2 twinkle,
// 3 dead), COLOR = glass colour. `rush` 0..1 = the jackpot: everything blinks as one and brightens (never above 2.5 flashes a second).
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float energy = 0.85;
uniform float rush = 0.0;
varying flat float on;
void vertex() {
	float k = UV.x; float s = 1.0;
	if (UV.y > 2.5) { s = 0.03; }
	else if (UV.y > 1.5) { s = 0.55 + 0.45 * sin(TIME * (1.0 + fract(k * 0.37) * 1.7) + k * 2.4); }
	else if (UV.y > 0.5) { float f = fract((k - floor(TIME * 6.0)) / 3.0) * 3.0; s = f < 0.5 ? 1.0 : (f < 1.5 ? 0.12 : 0.4); }
	on = mix(s, 0.35 + 0.9 * step(0.5, fract(TIME * 2.2)), rush * step(UV.y, 2.5));   // D-217 a dead bulb stays dead
}
void fragment() {
	float edge = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.7);
	vec3 c = COLOR.rgb * COLOR.rgb;
	ALBEDO = mix(c * 0.7, mix(c, vec3(1.0, 0.72, 0.36), 0.3), edge) * (0.05 + energy * on);
}
