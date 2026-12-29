// Motorcycle windscreen (D-223): old plastic glass, hazed, scratched and dusty from the bike's own seed (BikePaint). Depends on: assets/textures/w_mask.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.25, 0.27, 0.26);
uniform float dark = 0.12;
uniform float dust = 0.5;
uniform float fade = 0.4;
uniform float seed = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = at.xy + vec2(at.z * 0.6, seed * 3.7); vec4 a = texture(mask, q * 2.4); vec4 b = texture(mask, q.yx * 6.1 + 0.3);
	float haze = dust * (0.25 + 0.75 * smoothstep(0.35, 0.68, a.g)) * 0.22 + fade * 0.05 + b.a * 0.14; float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = mix(tint * 0.5, vec3(0.34, 0.29, 0.22), clamp(haze * 1.6, 0.0, 1.0)); ROUGHNESS = 0.05 + haze * 1.1; SPECULAR = 0.6; ALPHA = clamp(dark + haze + pow(rim, 4.0) * 0.35, 0.05, 0.92);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
