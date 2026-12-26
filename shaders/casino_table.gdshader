// Casino table (D-218): the card and roulette tables after five years of nights. kind 0 cloth: pile, paths where cards and chips slide, spills, glass
// rings, cigarette burns; 1 leather: grain, cracks, shine where elbows rest, silver tape along a rail (UV.x = metres along it * 3); 2 wood: scratches,
// chipped edges, kicked foot; 3 brass: dull but for where hands go. tri = picture by table space (triplanar), else by UV. Every table wears differently
// (from its place in the world). mask = assets/casino/wear_mask.png (R scratches, G scuffs, B chips, A craze); wear = data/landmarks/casino.json "wear".
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int kind = 0;
uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool tri = false;
uniform bool use_normal = false;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float spec = 0.5;
uniform float wear : hint_range(0.0, 2.0) = 1.5;
uniform float lift = 1.0;     // cloth printed too dark to show anything
uniform float felt_y = 0.86;
varying vec3 at;
varying vec3 nrm;
varying flat float seed;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }

void vertex() {
	at = VERTEX;
	nrm = NORMAL;
	seed = fract(dot(floor(MODEL_MATRIX[3].xz * 4.0), vec2(0.137, 0.291))) * 17.0;
}

vec3 pick(sampler2D t, vec2 uv, vec3 w) {
	if (!tri) { return texture(t, uv * uv_scale + uv_offset).rgb; }
	vec3 p = at * uv_scale.x;
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}

void fragment() {
	vec3 w = pow(abs(nrm), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 c = pick(albedo_tex, UV, w) * base.rgb;
	float ro = rough; float me = metal; float sp = spec;
	vec2 p = (nrm.y > 0.6 || nrm.y < -0.6 ? at.xz : vec2(at.x + at.z, at.y)) + seed;
	vec4 m = texture(mask, p / 0.9);
	vec4 big = texture(mask, p.yx / 3.7 + 0.31);
	float up = smoothstep(0.6, 0.95, nrm.y);
	float px = fwidth(p.x) + fwidth(p.y);
	if (kind == 0) {
		c *= lift;
		float pile = hash(floor(p * 700.0));
		c *= 0.95 + 0.10 * mix(pile, 0.5, smoothstep(0.002, 0.012, px));
		vec2 from = at.xz - vec2(0.0, -0.25);                          // cards leave the dealer: streaks away from him
		vec2 polar = vec2(atan(from.x, from.y) * 1.1, length(from) * 0.22) + seed;
		float slide = texture(mask, polar).g * 0.6 + big.g * 0.4;
		float busy = smoothstep(0.15, 0.5, length(from)) * smoothstep(1.35, 0.8, length(from));
		float bare = wear * up * busy * smoothstep(0.42, 0.72, slide);
		vec3 grey = vec3(dot(c, vec3(0.35, 0.5, 0.15)));
		c = mix(c, mix(c, grey, 0.4) * 1.7 + 0.02, clamp(bare * 0.7, 0.0, 0.85));
		float spill = smoothstep(0.60, 0.70, texture(mask, p / 1.9 + 0.5).b) * wear;
		c *= 1.0 - 0.30 * clamp(spill, 0.0, 1.0);
		float ring = 0.0; float burn = 0.0;
		for (int i = 0; i < 2; i++) {
			vec2 g = p / 0.34 + vec2(float(i) * 0.43, float(i) * 0.71); vec2 id = floor(g) + float(i) * 13.0; float a = hash(id);
			vec2 o = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6; float l = length(fract(g) - 0.5 - o) * 0.34;
			if (a < 0.17) { ring += smoothstep(0.005 + px, 0.001, abs(l - 0.036)) * (0.4 + 2.0 * a); }
			else if (a > 0.90) { burn = max(burn, smoothstep(0.0075 + px, 0.003, l)); c *= 1.0 - 0.45 * wear * 0.6 * smoothstep(0.017, 0.006, l); }
		}
		c *= 1.0 - 0.35 * min(ring, 1.0) * min(wear, 1.3) * up;
		c = mix(c, vec3(0.012, 0.009, 0.007), burn * min(wear, 1.0) * up);
	} else if (kind == 1) {
		c *= 0.86 + 0.28 * m.g;
		float crack = m.a * smoothstep(0.46, 0.68, big.b) * wear;
		c = mix(c, c * 1.55 + vec3(0.018, 0.011, 0.007), clamp(crack * 0.55, 0.0, 0.8));
		float rub = smoothstep(0.45, 0.75, big.g) * up * wear;
		c = mix(c, c * 1.5 + 0.012, rub * 0.4); ro = clamp(ro - rub * 0.12 + crack * 0.35, 0.12, 0.95);
		float k = UV.x + seed * 2.0; float id = floor(k / 1.7); float in_id = fract(k / 1.7) * 1.7;
		float len = 0.22 + 0.25 * hash(vec2(id, 4.0));
		if (felt_y > 0.0 && hash(vec2(id, 9.0)) < 0.13 * wear && abs(at.y - felt_y) < 0.13) {  // tape round the rail
			float t = smoothstep(0.0, 0.012, in_id) * smoothstep(len, len - 0.012, in_id);
			float crease = m.r * 0.6 + m.a * 0.4;
			c = mix(c, vec3(0.135, 0.138, 0.142) * (0.78 + 0.25 * m.g) * (1.0 - 0.4 * crease), t); ro = mix(ro, 0.42, t); me = mix(me, 0.35, t);
		}
	} else if (kind == 2) {
		float scr = m.r * wear;
		c = mix(c, c * 1.7 + 0.03, clamp(scr * 0.5, 0.0, 0.8)); ro = clamp(ro + scr * 0.2 + (big.g - 0.5) * 0.25 * wear, 0.12, 1.0);
		float foot = (1.0 - up) * smoothstep(0.34, 0.03, at.y) * smoothstep(0.40, 0.66, m.g * 0.7 + big.b * 0.3) * wear;
		c = mix(c, c * 0.45 + vec3(0.05, 0.043, 0.036), clamp(foot * 0.8, 0.0, 0.9)); ro = mix(ro, 0.85, clamp(foot, 0.0, 1.0));
		float chip = smoothstep(0.67, 0.72, m.b) * smoothstep(0.50, 0.72, big.r + big.g * 0.7) * wear;
		c = mix(c, vec3(0.27, 0.165, 0.09) * (0.7 + 0.5 * m.g), clamp(chip * 0.6, 0.0, 0.9)); ro = mix(ro, 0.75, clamp(chip, 0.0, 1.0));
	} else {
		float dull = smoothstep(0.35, 0.7, big.g * 0.6 + m.g * 0.4) * wear * mix(1.0, 0.45, smoothstep(0.5, 0.8, at.y));
		c = mix(c, vec3(0.30, 0.205, 0.095), clamp(dull * 0.55, 0.0, 0.85)); ro = clamp(ro + dull * 0.28 + m.r * 0.15 * wear, 0.1, 0.85); me = mix(me, 0.6, clamp(dull * 0.5, 0.0, 1.0));
	}
	if (use_normal) {
		NORMAL_MAP = tri ? texture(normal_tex, (abs(nrm.y) > 0.6 ? at.xz : vec2(at.x + at.z, at.y)) * uv_scale.x).rgb : texture(normal_tex, UV * uv_scale).rgb;
		NORMAL_MAP_DEPTH = 0.7;
	}
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me; SPECULAR = sp;
}
