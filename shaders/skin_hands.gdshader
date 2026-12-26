// Purpose (D-213): skin_detail.gdshader for the first-person arms, seen from 25 cm: the same skin plus the baked hand
// detail map (tools/hands/make_hand_detail.py: R G creases / tendons / nail edges, B cavity with dirt in it, A nails) in
// the hands' corner of the MakeHuman UVs; the left hand's UVs are the right hand's mirrored. Used by:
// scripts/visual/fp_arms.gd (numbers: data/weapons/hand_grips.json fp.skin). Other parameters as skin_detail.
shader_type spatial;
render_mode sss_mode_skin;

#include "res://shaders/character_shading.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hand_detail : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hand_rect = vec3(0.356, 0.798, 0.203);  // u, v of the corner, size (make_hand_detail.py RECT)
uniform float mirror_u = 1.1244;                     // left hand u = this - right hand u
uniform float detail = 1.0;        // strength of the creases
uniform float grime = 0.6;         // dirt in the creases and round the nails
uniform float dust = 0.12;         // grey dust all over
uniform float smudge = 0.7;         // dirt rubbed into hands and forearms, in patches
uniform vec3 tone = vec3(1.0, 0.95, 0.82);  // sun-tanned rather than pink
uniform float nail_rough = 0.38;
uniform float pore_tile = 40.0;
uniform float pore_strength = 0.35;
uniform float roughness = 0.58;
uniform float pore_rough = 0.15;
uniform float specular = 0.35;
uniform float sss = 0.35;
uniform float gain = 1.0;
uniform vec4 oil_uv = vec4(0.0);
uniform float oil = 0.0;
uniform float dirt = 0.3;
uniform float body_h = 1.8;

varying vec4 cs;

void vertex() {
	cs = cs_vertex(VERTEX_ID, VERTEX, body_h);
}

void fragment() {
	vec3 c = (texture(albedo_tex, UV) * albedo_tint).rgb * gain * tone;
	vec2 p = (texture(pores, UV * pore_tile).rg * 2.0 - 1.0) * pore_strength;
	float side = UV.x > mirror_u * 0.5 ? -1.0 : 1.0;
	vec2 h = (vec2(side < 0.0 ? mirror_u - UV.x : UV.x, UV.y) - hand_rect.xy) / hand_rect.z;
	vec4 d = textureGrad(hand_detail, h, dFdx(UV) * vec2(side, 1.0) / hand_rect.z, dFdy(UV) * vec2(side, 1.0) / hand_rect.z);
	float on = step(0.0, h.x) * step(0.0, h.y) * step(h.x, 1.0) * step(h.y, 1.0);
	d = mix(vec4(0.5, 0.5, 0.5, 0.0), d, on);
	vec2 n = p * (1.0 - d.a) + (d.rg * 2.0 - 1.0) * vec2(side, 1.0) * detail;
	NORMAL_MAP = vec3(n * 0.5 + 0.5, 1.0);
	float cav = max(0.5 - d.b, 0.0) * 2.0;
	float rough = clamp(mix(roughness + length(p) * pore_rough, nail_rough, d.a) + cav * 0.2, 0.0, 1.0);
	c *= 1.0 + max(d.b - 0.5, 0.0) * 0.6;
	c = mix(c, vec3(cs_lum(c)) * 0.55 + cs_dust_color * 0.2, dust * (1.0 - 0.5 * d.a));
	c *= mix(vec3(1.0), vec3(0.42, 0.33, 0.27), cav * grime);
	float smear = cs_noise(cs.yzw * vec3(110.0, 70.0, 110.0)) * 0.55 + cs_noise(cs.yzw * 310.0) * 0.45;  // rubbed-in dirt
	smear = smoothstep(0.4, 0.95, smear) * (1.0 - 0.7 * d.a);
	c = mix(c, vec3(cs_lum(c)) * vec3(0.74, 0.64, 0.5), smear * smudge);
	rough = clamp(rough + smear * 0.12, 0.0, 1.0);
	ALBEDO = cs_dirt(c, rough, cs.yzw, dirt);
	ROUGHNESS = rough;
	SPECULAR = specular;
	SSS_STRENGTH = sss;
	AO = cs_ao(cs.x) * (1.0 - cav * 0.4);
	AO_LIGHT_AFFECT = cs_ao_light;
}
