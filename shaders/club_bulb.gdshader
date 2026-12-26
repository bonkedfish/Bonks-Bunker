// club_bulb - D-216 marquee bulbs: warm glass that swells and dims slowly along the row (one wave every 1.6 s, never a hard blink). D-217: the bulbs at `dead` (model space) are burnt out (wear).
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float wear = 0.0;
uniform vec3 dead[8];
varying vec3 wp;
varying float out_;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_ = 0.0;
	for (int i = 0; i < 8; i++) if (wear > 0.0 && distance(VERTEX, dead[i]) < 0.065) out_ = 1.0;
}
void fragment() {
	float w = 0.5 + 0.5 * sin((wp.x + wp.z) * 4.2 - TIME * 3.9);
	ALBEDO = mix(vec3(0.5, 0.16, 0.05), vec3(3.4, 2.0, 0.95), w * w);
	if (out_ > 0.5) ALBEDO = vec3(0.055, 0.045, 0.04);
}
