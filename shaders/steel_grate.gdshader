// Open steel grating for walkways (D-219): bearing bars and cross rods cut out by position, half the pixels far away. Alpha scissor, no blending.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 steel : source_color = vec3(0.34, 0.33, 0.31);
uniform vec3 rust : source_color = vec3(0.30, 0.17, 0.10);
uniform sampler2D mask : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = VERTEX; }
float bars(float x, float step_m, float thick) {
	float f = abs(fract(x / step_m) - 0.5) * step_m; float w = fwidth(x);
	return mix(smoothstep(thick * 0.5 + w, thick * 0.5, f), thick / step_m, clamp(w / step_m * 1.6, 0.0, 1.0));
}
void fragment() {
	float b = max(bars(at.x, 0.035, 0.009), bars(at.z, 0.10, 0.012));
	float far = smoothstep(0.25, 0.6, max(fwidth(at.x), fwidth(at.z)) / 0.035);
	float noise = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (mix(b, step(noise, 0.5), far) < 0.5) discard;   // too fine to draw: half the pixels, still see-through
	float g = texture(mask, at.xz / 1.7).g;
	ALBEDO = mix(steel, rust, smoothstep(0.4, 0.7, g)) * mix(1.0, 0.7, far); METALLIC = 0.1; ROUGHNESS = 0.75;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
