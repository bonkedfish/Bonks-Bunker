// tree_bake - D-219: only for tools/trees/bake_impostors.gd: a tree's flat colour, or its normals, without light. Same inputs as tree.gdshader.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int what = 0;  // 0 colour x shade, 1 normal as seen by the camera
uniform sampler2D cards : filter_linear_mipmap, repeat_disable, source_color;
uniform sampler2D cards_n : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray bark : filter_linear_mipmap, repeat_enable, source_color;
uniform sampler2DArray bark_n : filter_linear_mipmap, repeat_enable;
varying flat float kind;

void vertex() {
	kind = UV2.x;
}

void fragment() {
	vec4 t = texture(cards, UV);
	vec3 uvl = vec3(UV, floor(kind + 0.5));
	bool leaf = kind > 7.5;
	vec3 col = leaf ? t.rgb * (0.55 + 0.45 * texture(cards_n, UV).b) : texture(bark, uvl).rgb * (0.4 + 0.6 * texture(bark_n, uvl).b);
	vec3 n = normalize(leaf && !FRONT_FACING ? -NORMAL : NORMAL);
	if (leaf) {
		vec2 tilt = texture(cards_n, UV).rg * 2.0 - 1.0;
		n = normalize(n + (TANGENT * tilt.x + normalize(cross(TANGENT, NORMAL)) * tilt.y) * 0.4);
	}
	ALBEDO = what == 0 ? col * COLOR.rgb : pow(n * 0.5 + 0.5, vec3(2.2));
	ALPHA = leaf ? t.a : 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
