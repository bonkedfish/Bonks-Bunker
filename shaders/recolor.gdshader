// Recolour (D-128): draws a mesh in one colour, keeping its texture's light / dark shading and its cut-out alpha, so a
// Mixamo character's grey hoodie can become orange or dark hair ginger. Set by CharacterAnimator from a model's
// "recolor" entry. Depends on: nothing.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.85;

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	float l = dot(t.rgb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = tint * (0.65 + 0.7 * sqrt(l));
	ROUGHNESS = roughness;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
