// plant_sway — D-137 plants with coloured corners instead of pictures (ivy, vines; the ground plants moved to
// plant_cards.gdshader in D-219): the vertex
// colour as albedo (what the old StandardMaterial did), double sided, and a sway that grows with height above the
// plant's base (flat leaf litter barely moves). Set up by VegetationBuilder._make_plants.
// D-161 seasons: straw-brown in autumn, snow on top in winter; season_only 1 = only shown in autumn (the extra leaf
// litter), 2 = only shown with snow. D-219: bodies push stems aside, shots shake them.
// Depends on: shaders/wind.gdshaderinc.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/wind.gdshaderinc"
#include "res://shaders/season.gdshaderinc"

uniform float sway_m = 0.12;
uniform float sway_height_m = 0.9;
uniform float flutter_m = 0.015;
uniform int season_only = 0;
uniform float push_m = 0.8;  // D-174 players push plants / crop rows aside within this many metres

varying float v_h;

void vertex() {
	v_h = VERTEX.y;
	if (season_only == 1) {
		VERTEX *= step(0.5, autumn);
	} else if (season_only == 2) {
		VERTEX *= step(0.5, snow);
	}
	float bend = clamp(VERTEX.y / sway_height_m, 0.0, 1.0);
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 v = plant_live_push(vec3(world.x, root.y, world.z), push_m);
	VERTEX += wind_local(MODEL_MATRIX, wind_offset(root, world, bend * bend, sway_m, flutter_m * bend, TIME)
		+ vec3(v.x, -0.4 * length(v), v.y) * bend * 0.35 + plant_shiver(world, plant_shake(world), bend, 0.05, TIME));
}

void fragment() {
	ALBEDO = season_straw(COLOR.rgb);
	ALBEDO = mix(ALBEDO, snow_color, snow * smoothstep(0.0, 0.5, v_h) * 0.7);
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * 0.3;  // D-172 light through thin leaves / stalks
}
