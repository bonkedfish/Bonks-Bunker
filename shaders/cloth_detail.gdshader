// Purpose (D-170): MakeHuman clothing with real woven detail. Keeps the garment's own colour / normal atlas and lays a
// tiled Poly Haven fabric (normal, roughness, a touch of its colour variation) over it - set A everywhere, set B
// inside one UV rectangle (the jeans part of a tee + jeans atlas). Matte, two-sided. D-212: no RIM (it glowed over the
// whole garment, see the include); shared occlusion, palette limit, dust and fibre fuzz instead.
// Used by: scripts/visual/surface_detail.gd (rules in data/art/character_models.json "cloth_detail").
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/character_shading.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform bool has_normal = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform float normal_scale = 1.0;

uniform sampler2D a_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_rough : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float a_tile = 6.0;
uniform sampler2D b_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_rough : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float b_tile = 6.0;
uniform vec4 b_rect = vec4(2.0, 2.0, 2.0, 2.0); // u0, v0, u1, v1 - off by default

uniform float detail_strength = 1.0;
uniform float albedo_detail = 0.35;
uniform float roughness = 0.95;
uniform float rough_detail = 0.6;
uniform float specular = 0.35;
uniform float backlight = 0.0;
uniform float gain = 1.0;
uniform float dirt = 1.0;
uniform float body_h = 1.8;

// D-216 P (PeopleLook): one garment of a person in another colour, without a material of its own: hue turned by x (radians),
// brightness y, saturation z, inside the atlas rectangle turn_rect (u0, v0, u1, v1). Greys and whites stay what they are.
instance uniform vec4 cloth_turn = vec4(0.0, 1.0, 1.0, 0.0);
instance uniform vec4 turn_rect = vec4(2.0, 2.0, 2.0, 2.0);

varying vec4 cs;

vec3 turned(vec3 c, vec2 uv) {
	if (uv.x < turn_rect.x || uv.x > turn_rect.z || uv.y < turn_rect.y || uv.y > turn_rect.w) {
		return c;
	}
	float l = cs_lum(c);
	vec3 k = vec3(0.57735);
	float co = cos(cloth_turn.x);
	vec3 t = c * co + cross(k, c) * sin(cloth_turn.x) + k * dot(k, c) * (1.0 - co);
	t = mix(vec3(l), max(t, vec3(0.0)), cloth_turn.z);
	return t * (l / max(cs_lum(t), 0.0001)) * cloth_turn.y;
}

void vertex() {
	cs = cs_vertex(VERTEX_ID, VERTEX, body_h);
}

void fragment() {
	vec4 base = texture(albedo_tex, UV) * albedo_tint * gain;
	base.rgb = turned(base.rgb, UV);
	float in_b = step(b_rect.x, UV.x) * step(UV.x, b_rect.z) * step(b_rect.y, UV.y) * step(UV.y, b_rect.w);
	vec2 auv = UV * a_tile;
	vec2 buv = UV * b_tile;
	vec3 dcol = mix(texture(a_diff, auv).rgb, texture(b_diff, buv).rgb, in_b);
	vec2 dn = mix(texture(a_normal, auv).rg, texture(b_normal, buv).rg, in_b) * 2.0 - 1.0;
	float dr = mix(texture(a_rough, auv).r, texture(b_rough, buv).r, in_b);
	float dl = dot(dcol, vec3(0.299, 0.587, 0.114));
	float rough = clamp(mix(roughness, dr, rough_detail), 0.0, 1.0);
	// the fabric's light / dark weave, around 1.0 so the garment keeps its own colour
	vec3 col = cs_limit(base.rgb) * mix(1.0, clamp(dl / 0.45, 0.5, 1.5), albedo_detail);
	ALBEDO = cs_dirt(col, rough, cs.yzw, dirt) * cs_fuzz(dot(NORMAL, VIEW));
	vec2 n1 = has_normal ? (texture(normal_tex, UV).rg * 2.0 - 1.0) * normal_scale : vec2(0.0);
	NORMAL_MAP = vec3((n1 + dn * detail_strength) * 0.5 + 0.5, 1.0);
	ROUGHNESS = rough;
	SPECULAR = specular;
	AO = cs_ao(cs.x);
	AO_LIGHT_AFFECT = cs_ao_light;
	BACKLIGHT = ALBEDO * backlight;  // D-172 thin cloth lets a little light through
}
