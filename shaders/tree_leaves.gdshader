// tree_leaves — D-130 leaf / needle cards for TreeMesh's textured trees. Double sided alpha-scissor cards that keep
// the crown-shaped normals TreeMesh gave them on BOTH faces (the standard material flips a back face's normal,
// which turned half the cards dark), with a little light through the leaves (backlight). Colour = the grey card
// texture times the vertex colour (the species tint). Used by VegetationBuilder.prepare_cards.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alpha_cut = 0.4;
uniform float backlight = 0.35;

varying vec3 crown_n;

void vertex() {
	crown_n = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	NORMAL = normalize(crown_n);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * backlight;
}
