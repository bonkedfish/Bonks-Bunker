// Casino neon (D-216): glass tubes and lit letters in one mesh, COLOR = the gas, UV2.x = character: 0 steady, 1 buzzes and dips now and then, 2 half dead.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float energy = 0.62;
varying flat float on;
void vertex() {
	float t = TIME; on = 1.0;
	if (UV2.x > 1.5) { on = 0.10 + 0.5 * step(0.55, sin(t * 1.3) * 0.5 + 0.5 * sin(t * 2.71 + 1.0)); }
	else if (UV2.x > 0.5) { on = 1.0 - 0.6 * step(0.93, sin(t * 0.83 + UV2.y) * sin(t * 2.17)); }
	on *= 0.97 + 0.03 * sin(t * 50.0);
}
void fragment() {
	float core = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 c = COLOR.rgb * COLOR.rgb;
	ALBEDO = mix(c * 0.45, c * 0.85 + vec3(0.02, 0.012, 0.008), core) * (0.05 + energy * on);
}
