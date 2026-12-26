// Purpose (D-170): character skin with pores and fine creases (tools/characters/make_skin_detail.py normal map tiled
// over the MakeHuman skin), light through skin (subsurface, skin mode), slightly oily highlights that roughen in the
// pores (D-212: more on the forehead / nose / cheeks, "oil_*" in the face's UVs; no rim). Shared occlusion. Used by: scripts/visual/surface_detail.gd (data/art/appearance.json "skin_look").
shader_type spatial;
render_mode sss_mode_skin;

#include "res://shaders/character_shading.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float pore_tile = 40.0;
uniform float pore_strength = 0.35;
uniform float roughness = 0.58;
uniform float pore_rough = 0.15;
uniform float specular = 0.35;
uniform float sss = 0.35;
uniform float gain = 1.0;          // D-212 linear brightness of this skin texture (data: skin_gain)
uniform vec4 oil_uv = vec4(0.0);   // centre and radii of the oily T-zone in the skin's UVs
uniform float oil = 0.0;           // roughness taken off there
uniform float dirt = 0.3;
uniform float body_h = 1.8;

varying vec4 cs;

void vertex() {
	cs = cs_vertex(VERTEX_ID, VERTEX, body_h);
}

void fragment() {
	vec3 c = (texture(albedo_tex, UV) * albedo_tint).rgb * gain;
	vec2 p = (texture(pores, UV * pore_tile).rg * 2.0 - 1.0) * pore_strength;
	NORMAL_MAP = vec3(p * 0.5 + 0.5, 1.0);
	float shine = 1.0 - smoothstep(0.4, 1.0, length((UV - oil_uv.xy) / max(oil_uv.zw, vec2(0.0001))));
	float rough = clamp(roughness - oil * shine + length(p) * pore_rough, 0.0, 1.0);
	ALBEDO = cs_dirt(c, rough, cs.yzw, dirt);
	ROUGHNESS = rough;
	SPECULAR = specular;
	SSS_STRENGTH = sss;
	AO = cs_ao(cs.x);
	AO_LIGHT_AFFECT = cs_ao_light;
}
