// Character plain (D-212) - bodies that come with their own colour + normal atlas and nothing else (Mixamo friends,
// dancers, eyes). The FBX import leaves them with normal strength 0 and roughness 1, i.e. flat and chalky; here the
// normal map is on, roughness comes from the atlas' own gloss map where there is one, skin-coloured texels keep
// their colour and get skin roughness, and the shared occlusion / palette / dust apply. skin_only: the whole surface is skin.
// Set by scripts/visual/character_shading.gd (kinds in data/art/character_shading.json).
// Depends on: shaders/character_shading.gdshaderinc.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/character_shading.gdshaderinc"

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float gain = 1.0;                 // linear brightness of the atlas
uniform bool recolor = false;             // D-128: drawn in albedo_tint, keeping the texture's light / dark
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform float normal_scale = 0.0;
uniform sampler2D gloss_tex : hint_default_black, filter_linear_mipmap_anisotropic;
uniform float roughness = 0.88;           // where the gloss map is black (or missing)
uniform float gloss_rough = 0.45;         // where it is white
uniform float specular = 0.4;
uniform float skin_rough = 0.5;           // skin-coloured texels without a gloss map
uniform float skin_auto = 0.0;            // 1 = find skin by its colour
uniform float skin_only = 0.0;
uniform float skin_gain = 1.0;
uniform float dirt = 1.0;
uniform float body_h = 1.8;
uniform float alpha_cut = 0.0;

varying vec4 cs;

void vertex() {
	cs = cs_vertex(VERTEX_ID, VERTEX, body_h);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	vec3 c = recolor ? albedo_tint.rgb * (0.65 + 0.7 * sqrt(cs_lum(t.rgb))) : t.rgb * albedo_tint.rgb * gain;
	float warm = smoothstep(1.35, 1.9, c.r / max(c.b, 0.001)) * smoothstep(1.02, 1.12, c.r / max(c.g, 0.001)) * smoothstep(0.03, 0.07, c.r);
	float skin = max(skin_only, warm * skin_auto);
	float gloss = texture(gloss_tex, UV).r;
	float rough = mix(roughness, gloss_rough, gloss);
	rough = mix(rough, min(rough, skin_rough + 0.12) , skin);
	vec3 cloth = cs_dirt(cs_limit(c), rough, cs.yzw, dirt * (1.0 - skin));
	ALBEDO = mix(cloth, c * skin_gain, skin) * mix(cs_fuzz(dot(NORMAL, VIEW)), 1.0, skin);
	ROUGHNESS = rough;
	SPECULAR = specular;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
	AO = cs_ao(cs.x);
	AO_LIGHT_AFFECT = cs_ao_light;
	if (alpha_cut > 0.0) {
		ALPHA = t.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	}
}
