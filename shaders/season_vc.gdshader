// season_vc — D-161 the vertex-coloured materials that used to be plain StandardMaterials (vertex colour as albedo,
// roughness 0.9-0.95, double sided): mid-distance trees / bushes and generated props (VegetationBuilder), flat roofs
// and skyline / farm geometry (build_cells "roof"), the far shell of every cell (build_cells "far"). Adds the
// seasons: green vertex colours (foliage) turn autumn colours and, with leaf_drop, fade to bare grey-brown; snow
// whitens up-facing faces. At summer (all 0) it draws exactly like before.
// D-227 the cells' "roof" material (foliage off, roughness 0.95; it is stored inside most cells, so no uniform of its own): what looks up is an old flat roof: sheets of felt with lapped seams, repairs, dried puddles and grit, by world position; nothing beyond 160 m.
// foliage = false for props / clutter (a green car stays green). Depends on: shaders/season.gdshaderinc, detail.gdshaderinc.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/season.gdshaderinc"
#include "res://shaders/detail.gdshaderinc"

uniform float roughness = 0.9;
uniform bool foliage = true;

varying float v_up;
varying vec3 v_seed;
varying vec2 v_at;

void vertex() {
	v_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_at = world.xz;
	v_seed = MODEL_MATRIX[3].xyz + floor(world / 9.0) * 9.0;  // per instance, and per 9 m in merged meshes
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (foliage && COLOR.a > 0.5) {  // D-218 alpha 0 = a house in the far shells: paint does not turn in autumn
		float g = season_green(c);
		c = season_foliage(c, v_seed);
		c = mix(c, vec3(0.3, 0.27, 0.24) * (0.7 + dot(COLOR.rgb, vec3(0.33))), leaf_drop * g * 0.8);
	}
	float rough = roughness;
	float far = length(VERTEX);
	if (!foliage && roughness > 0.94 && v_up > 0.9 && far < 160.0) {
		vec3 was = c;
		float px = max(length(fwidth(v_at)), 0.001);
		float sheet = floor(v_at.y);  // a roll is a metre wide, ten long, the next one shifted
		vec2 roll = vec2(floor(v_at.x / 10.0 + dg_hash(vec2(sheet, 3.0))), sheet);
		c *= 0.62 + 0.22 * dg_hash(roll) * (1.0 - smoothstep(0.4, 1.2, px));
		vec2 edge = vec2(abs(fract(v_at.x / 10.0 + dg_hash(vec2(sheet, 3.0)) + 0.5) - 0.5) * 10.0, abs(fract(v_at.y + 0.5) - 0.5));
		edge += (dg_noise(v_at * 5.0) - 0.5) * 0.03;
		float lap = (1.0 - smoothstep(0.03, 0.05 + px, min(edge.x, edge.y))) * clamp(0.05 / px, 0.0, 1.0);
		c *= 1.0 - 0.45 * lap;
		float big = dg_noise(v_at * 0.21 + 7.0) * 0.65 + dg_noise(v_at * 0.9) * 0.35;
		c = mix(c, c * vec3(0.66, 0.65, 0.62), smoothstep(0.50, 0.66, big));  // where the water stood
		float rim = smoothstep(0.46, 0.50, big) * (1.0 - smoothstep(0.50, 0.54, big));
		c = mix(c, c * vec3(1.32, 1.27, 1.18), rim * 0.5);  // the dust it left
		vec2 patch_at = floor(v_at / vec2(3.1, 2.3));
		vec2 in_patch = fract(v_at / vec2(3.1, 2.3));
		float mended = step(0.86, dg_hash(patch_at + 11.0)) * step(0.15, in_patch.x) * step(in_patch.x, 0.75) * step(0.2, in_patch.y) * step(in_patch.y, 0.7);
		c = mix(c, vec3(0.055, 0.054, 0.056), mended * 0.8);  // a square of new tar
		rough = mix(rough, 0.6, mended);
		c *= detail_grain(v_at * 1.6, far, 1.8).x * (0.93 + 0.14 * dg_noise(v_at * 2.7));
		c = mix(c, was * 0.66, smoothstep(90.0, 160.0, far));
	}
	if (snow > 0.0) {
		c = mix(c, snow_color, season_snow_cover(v_up, season_hash(floor(v_seed * 0.37))));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}
