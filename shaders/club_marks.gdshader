// club_marks - D-217 small marks laid on the surfaces of Sweet Sensations (assets/club/club_marks.png): tape on a seat, rings, hairline
// cracks, chips. All of them are one mesh. Drawn a hair nearer to the eye than they are, so they don't flicker against what they lie on.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float wear = 0.0;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying float far;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	far = smoothstep(20.0, 12.0, length(v.xyz));
	v.xyz *= 0.9985;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec4 t = texture(atlas, UV);
	ALBEDO = t.rgb;
	ALPHA = clamp(t.a * wear, 0.0, 1.0) * far;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
