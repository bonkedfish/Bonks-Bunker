// season_vc — D-161 the vertex-coloured materials that used to be plain StandardMaterials (vertex colour as albedo,
// roughness 0.9-0.95, double sided): mid-distance trees / bushes and generated props (VegetationBuilder), flat roofs
// and skyline / farm geometry (build_cells "roof"), the far shell of every cell (build_cells "far"). Adds the
// seasons: green vertex colours (foliage) turn autumn colours and, with leaf_drop, fade to bare grey-brown; snow
// whitens up-facing faces. At summer (all 0) it draws exactly like before.
// foliage = false for props / clutter (a green car stays green). Depends on: shaders/season.gdshaderinc.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/season.gdshaderinc"

uniform float roughness = 0.9;
uniform bool foliage = true;

varying float v_up;
varying vec3 v_seed;

void vertex() {
	v_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_seed = MODEL_MATRIX[3].xyz + floor(world / 9.0) * 9.0;  // per instance, and per 9 m in merged meshes
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (foliage && COLOR.a > 0.5) {  // D-218 alpha 0 = a house in the far shells: paint does not turn in autumn
		float g = season_green(c);
		c = season_foliage(c, v_seed);
		c = mix(c, vec3(0.3, 0.27, 0.24) * (0.7 + dot(COLOR.rgb, vec3(0.33))), leaf_drop * g * 0.8);
	}
	if (snow > 0.0) {
		c = mix(c, snow_color, season_snow_cover(v_up, season_hash(floor(v_seed * 0.37))));
	}
	ALBEDO = c;
	ROUGHNESS = roughness;
}
