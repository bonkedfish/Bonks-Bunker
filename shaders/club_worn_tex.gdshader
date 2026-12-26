// club_worn_tex - D-217 the photo-textured surfaces of Sweet Sensations (world triplanar like LandmarkKit's materials, which it equals
// at wear 0) with a little use on them. kind: 0 carpet, 1 inside walls, 2 the front.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;  // as BaseMaterial3D writes them
#include "res://shaders/club_wear.gdshaderinc"
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D texture_orm : hint_roughness_g, filter_linear_mipmap, repeat_enable;
uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 2.0;
uniform int kind = 0;
varying vec3 lp;
varying vec3 ln;
varying vec3 tp;
varying vec3 tw;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	vec3 normal = MODEL_NORMAL_MATRIX * NORMAL;
	TANGENT = inverse(MODEL_NORMAL_MATRIX) * normalize(vec3(0.0, 0.0, -1.0) * abs(normal.x) + vec3(1.0, 0.0, 0.0) * (abs(normal.y) + abs(normal.z)));
	BINORMAL = inverse(MODEL_NORMAL_MATRIX) * normalize(vec3(0.0, 1.0, 0.0) * (abs(normal.x) + abs(normal.z)) + vec3(0.0, 0.0, -1.0) * abs(normal.y));
	tw = abs(normal);
	tw /= dot(tw, vec3(1.0));
	tp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz / tile_m * vec3(1.0, -1.0, 1.0);
}

vec4 tri(sampler2D t) {
	return texture(t, tp.xy) * tw.z + texture(t, tp.xz) * tw.y + texture(t, tp.zy * vec2(-1.0, 1.0)) * tw.x;
}

// One spill or burn at most in each cell of m metres: .x = how far inside (0..1), .y = its random number.
vec2 spot(vec2 p, float m, float chance, float r) {
	vec2 g = floor(p / m);
	float k = wh(g + 3.7);
	if (k > chance) return vec2(0.0);
	vec2 o = (0.25 + 0.5 * vec2(wh(g + 11.0), wh(g + 23.0))) * m;
	float d = length(p - g * m - o) / (r * (0.6 + 0.8 * wh(g + 31.0)));
	return vec2(clamp(1.0 - d, 0.0, 1.0), k / chance);
}

void fragment() {
	vec3 c = albedo.rgb * tri(texture_albedo).rgb;
	vec4 orm = tri(texture_orm);
	float depth = 1.0;
	if (wear > 0.0) {
		float h = w_height(lp.y);
		if (kind == 0) {
			float w = w_walked(lp);
			float grey = dot(c, vec3(0.3, 0.5, 0.2));
			c = mix(c, mix(vec3(grey), c, 0.66) * 1.18, w * 0.95 * wear);              // trodden flat: duller, a touch lighter
			depth = 1.0 - 0.6 * w * wear;
			c *= 1.0 + 0.10 * (1.0 - w) * (wn(lp.xz * 0.9) - 0.5) * wear;
			vec2 q = lp.xz + (vec2(wn(lp.xz * 14.0), wn(lp.zx * 14.0 + 7.0)) - 0.5) * 0.07;
			vec2 st = spot(q, 2.1, 0.42, 0.2);
			c *= 1.0 - (0.27 * smoothstep(0.0, 0.12, st.x) + 0.2 * smoothstep(0.0, 0.08, st.x) * smoothstep(0.3, 0.1, st.x)) * (0.6 + 0.6 * st.y) * wear;
			vec2 bu = spot(lp.xz, 0.9, 0.26, 0.015);
			c = mix(c, vec3(0.012, 0.009, 0.007), smoothstep(0.0, 0.4, bu.x) * 0.9 * wear);
		} else {
			float s = abs(ln.x) > abs(ln.z) ? lp.z : lp.x;
			if (kind == 1) {
				float low = smoothstep(0.45, 0.0, h) * (0.35 + 0.65 * wn(vec2(s * 2.2, h * 5.0)));
				c *= 1.0 - 0.3 * low * wear;                                             // what the mop leaves along the floor
				c = mix(c, vec3(0.05, 0.035, 0.045), w_scuffs(s, h, 0.03, 0.26) * 0.5 * wear);
				float hands = smoothstep(0.42, 0.0, abs(h - 1.12)) * smoothstep(0.5, 0.85, wn(vec2(s * 0.8, 1.0)) * 0.65 + wn(vec2(s * 4.0, h * 5.0)) * 0.42);
				c *= 1.0 - 0.13 * hands * wear;
				c *= 1.0 + 0.09 * (wn(vec2(s * 0.45, h * 0.7) + 5.0) - 0.42) * wear;      // paint that faded unevenly
			} else {
				float top = lp.y > 4.2 ? 8.0 - lp.y : 3.9 - lp.y;                        // rain that ran down below the ledges
				float run = smoothstep(0.52, 0.85, wn(vec2(s * 7.0, lp.y * 0.35)) * 0.62 + wn(vec2(s * 23.0, lp.y * 0.6)) * 0.4);
				c = mix(c, c * vec3(1.55, 1.5, 1.42), run * smoothstep(2.6, 0.0, top) * 0.45 * wear);
				float splash = smoothstep(0.7, 0.05, h + (wn(vec2(s * 1.8, 2.0)) - 0.5) * 0.4);
				c = mix(c, vec3(0.13, 0.115, 0.1), splash * 0.2 * wear);                 // the street's dust
				c = mix(c, c * 0.45, w_scuffs(s, h, 0.05, 0.3) * 0.5 * wear);
			}
		}
	}
	ALBEDO = c;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	NORMAL_MAP = tri(texture_normal).rgb;
	NORMAL_MAP_DEPTH = depth;
}
