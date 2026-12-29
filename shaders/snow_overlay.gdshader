// snow_overlay — D-161 a see-through second pass (SeasonDirector sets it as next_pass on the
// cars' materials - D-224, before on the pitched roofs' - only while there is snow, so summer costs nothing): snow lying on the up-facing parts, patchy at low
// amounts. Depends on: shaders/season.gdshaderinc.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/season.gdshaderinc"

varying float v_up;
varying vec3 v_world;

void vertex() {
	v_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = season_noise(v_world * 0.8) * 0.4 + season_noise(v_world * 3.1) * 0.35 + season_noise(v_world * 9.7) * 0.25;  // D-224 smooth: it was squares
	ALBEDO = snow_color;
	ALPHA = season_snow_cover(v_up, mix(n, 0.75, 0.25));
	ROUGHNESS = 0.75;
}
