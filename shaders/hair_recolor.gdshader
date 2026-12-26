// Hair recolour (D-131): recolor.gdshader for hair cards - the same colour-keeping-the-shading and cut-out alpha, but
// drawn from both sides (MakeHuman hair is single-sided strips). Set by CharacterAnimator for "parts" with a "tint".
// D-164: long hair swings - vertices below hair_from x body_h (model units) lag by sway_push (per instance, set by
// GearWobble from the body's motion), fully at hair_to x body_h; the scalp stays put. 0 push = the old look.
// D-212: strands instead of a slab - each lock (a column of the card) gets its own shade and highlight, roots and the
// inner layers are darker (occlusion from how far the strand faces away from the head), tips lighter, two soft
// highlights shifted along the strand. keep_color: the texture's own colour (Mixamo hair).
// Depends on: shaders/character_shading.gdshaderinc.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/character_shading.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.62;
instance uniform vec3 sway_push = vec3(0.0);
instance uniform float body_h = 1.8;
uniform float hair_from = 0.9;
uniform float hair_to = 0.78;
uniform float alpha_cut = 0.45;  // D-170: lower for the Sketchfab hair cards (finer strands)

uniform bool keep_color = false;
uniform float gain = 1.0;
uniform float specular = 0.45;
uniform float strand_vary = 0.35;   // lock to lock shade difference
uniform float strand_tile = 90.0;   // locks across the texture
uniform float tip_low = -1.0;       // where long hair ends (y / body height; < 0 = no ragged ends)
uniform float tip_len = 0.075;      // locks end up to this much higher, each at its own length
uniform float inner_dark = 0.6;     // how dark the layers under the top one get

varying vec4 cs;

void vertex() {
	cs = cs_vertex(VERTEX_ID, VERTEX, body_h);
	float k = 1.0 - smoothstep(hair_to * body_h, hair_from * body_h, VERTEX.y);
	VERTEX += sway_push * k;
}

float lock_noise(float x) {
	float i = floor(x);
	return mix(fract(sin(i * 12.9898) * 43758.5453), fract(sin((i + 1.0) * 12.9898) * 43758.5453), smoothstep(0.0, 1.0, x - i));
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	float l = cs_lum(t.rgb);
	float lock = lock_noise(UV.x * strand_tile) * 0.6 + lock_noise(UV.x * strand_tile * 3.7) * 0.4;
	// D-169: the strands' light / dark from the texture; anti-aliased cut-out edges (smooth with MSAA)
	vec3 c = keep_color ? t.rgb * gain : tint * (0.35 + 1.1 * sqrt(l)) * gain;
	ALBEDO = c * (1.0 - strand_vary * 0.5 + strand_vary * lock);
	ROUGHNESS = clamp(roughness + (lock - 0.5) * 0.25, 0.2, 1.0);
	SPECULAR = specular * (0.5 + lock);
	ANISOTROPY = 0.5;
	ANISOTROPY_FLOW = vec2(0.0, 1.0);
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	float ao = cs.x * (FRONT_FACING ? 1.0 : 1.0 - inner_dark) * mix(1.0 - inner_dark, 1.0, smoothstep(0.0, 0.06, l));
	AO = cs_ao(ao);
	AO_LIGHT_AFFECT = 0.5;
	float a = alpha_cut > 0.0 ? t.a : 1.0;
	if (tip_low >= 0.0 && cs.z < tip_low + tip_len * (lock_noise(UV.x * strand_tile * 0.45) * 0.6 + lock_noise(UV.x * strand_tile * 2.3) * 0.4)) {
		a = 0.0;
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(albedo_tex, 0));
}
