// zombie_skin (include) - D-212 the look of every zombie-team body, shared by zombie_skin.gdshader (solid) and
// zombie_skin_cut.gdshader (hair cards, torn hems: alpha scissor). ZombieLook sets it up from each model's own
// material. Everything patterned is baked offline (tools/characters/bake_zombie_look.py) into the albedo and one mask:
//   mask R: 1 skin / 0.5 neither / 0 cloth   G: ambient occlusion   B: "has fed" blood height   A: wound blood height
// (albedo alpha: 0 cut out, 0.4 .. 1 how much dust settles there) so a pixel costs 3 texture reads and no noise, and one material serves every zombie of a model: skin and
// cloth tone, how much blood and how dusty come from instance uniforms rolled from the zombie's style seed.
// Numbers: data/art/zombie_look.json "surface". Depends on: ZombieLook.
// D-214 dead people: same mask, plus parts that a body can have or lack, folded away in vertex() at no extra draw.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D mask_tex : hint_default_white, filter_linear_mipmap;
uniform float gaunt = 0.0;        // model units drawn in along the normal (the rotten look's thin limbs)
uniform bool dusty = false;       // albedo alpha holds dust (baked looks); off for a plain source texture
uniform float skin_rough = 0.62;
uniform float cloth_rough = 0.9;
uniform float skin_spec = 0.35;
uniform float cloth_spec = 0.15;
uniform float normal_depth = 1.0;
uniform float ao_direct = 0.35;   // how much the baked occlusion also dims direct light
uniform vec3 glow_color : source_color = vec3(0.42, 1.0, 0.16);
uniform vec3 dust_color : source_color = vec3(0.60, 0.53, 0.43);

instance uniform vec3 skin_tint = vec3(1.0);
instance uniform vec3 cloth_tint = vec3(1.0);
instance uniform vec3 blood = vec3(0.4, 0.5, 0.5);  // fed threshold, wound threshold, wetness
instance uniform float dust = 0.5;
instance uniform float glow = 0.0;  // D-224 C irradiated: thin veins under the skin and a soft rim glow and slowly beat, the rest stays dark (enemies.json "glow")
instance uniform int parts = 15;  // D-214 bit per slot: 0 hair, 1 hat, 2 right hand, 3 left hand

float glow_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	VERTEX -= NORMAL * gaunt;
	// D-214 the dead people (build_dead.py) carry hair, hats, hands and stumps as separate triangles: vertex colour
	// red = slot (255 = always there, as on every other model), green = drawn when that slot is on (1) or off (0)
	int slot = int(COLOR.r * 255.0 + 0.5);
	if (slot < 8 && (((parts >> slot) & 1) == 1) != (COLOR.g > 0.5)) {
		VERTEX = vec3(0.0);  // all three corners: no triangle
	}
}

void fragment() {
	vec4 t = texture(albedo_tex, UV) * albedo_color;
	vec4 m = texture(mask_tex, UV);
	float skin = clamp(m.r * 2.0 - 1.0, 0.0, 1.0);
	float cloth = clamp(1.0 - m.r * 2.0, 0.0, 1.0);
	vec3 c = t.rgb * mix(mix(vec3(1.0), skin_tint, skin), cloth_tint, cloth);
	float rough = mix(0.72, skin_rough, skin);
	rough = mix(rough, cloth_rough, cloth);
	float spec = mix(skin_spec, cloth_spec, cloth);
	// dust first (old), blood over it
	float d = dusty ? clamp(dust * (t.a - 0.4) / 0.6, 0.0, 0.85) : 0.0;
	c = mix(c, dust_color * (0.55 + 0.45 * m.g), d);
	rough = mix(rough, 0.97, d);
	// blood: soaks and thins out at the rim, crusts where it is thick, wet only at the very heart
	float b = max(m.b - blood.x, m.a - blood.y);
	float soak = smoothstep(-0.16, 0.14, b);
	float crust = smoothstep(0.05, 0.40, b);
	c *= mix(vec3(1.0), vec3(0.42, 0.25, 0.20), soak * 0.9);
	c = mix(c, vec3(0.026, 0.0098, 0.0072) * (0.7 + 0.9 * t.g / 0.25), crust * 0.88);
	float wet = smoothstep(0.30, 0.48, b) * blood.z;
	c = mix(c, vec3(0.060, 0.006, 0.004), wet * 0.6);
	rough = mix(mix(rough, 0.78, crust), 0.26, wet);
	spec = mix(spec, 0.5, wet);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec * m.g;
	AO = m.g;
	AO_LIGHT_AFFECT = ao_direct;
#ifdef ZOMBIE_CUT
	if (!FRONT_FACING && m.r > 0.3 && m.r < 0.7) {
		NORMAL = -NORMAL;  // D-214 a strand card is lit like the head under it from both sides (no black slivers)
	}
#endif
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - 0.4 * d);
	if (glow > 0.0) {  // D-224 C
		vec2 vp = UV * 17.0 + vec2(glow_noise(UV * 9.0), glow_noise(UV * 9.0 + 31.0)) * 1.6;
		float vn = glow_noise(vp) * 0.68 + glow_noise(vp * 2.3 + 11.0) * 0.32;
		float off = abs(vn - 0.5);
		float w = 0.018 + fwidth(vn) * 0.8;
		float there = smoothstep(0.42, 0.62, glow_noise(UV * 7.0 + 5.0));             // they surface here and there
		float vein = smoothstep(w, 0.0, off) * min(0.022 / w, 1.0) * there;
		float deep = smoothstep(0.15, 0.0, off) * there;                              // light under the skin round them
		float sore = smoothstep(0.35, 0.80, m.a);
		float beat = 0.75 + 0.25 * sin(TIME * 2.4 + UV.y * 9.0);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.7);
		EMISSION = glow_color * glow * beat * ((vein * 0.75 + deep * 0.045 + sore * 0.12) * mix(0.10, 1.0, skin) + rim * 0.032);
	}
#ifdef ZOMBIE_CUT
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.25;
#endif
}
