// plant_cards - D-219 every ground plant of the map cells built from the plant atlas (tools/map_import/plant_cards.gd): tall
// grass, flowers, reeds, weeds, soy, corn, fallen leaves, twigs, stones. Mesh contract: UV = atlas, UV2 = the plant's root in
// the mesh (x, z), COLOR.rgb = tint, COLOR.a = flutter (0 stiff .. 1) or, with breaks, the height a stalk snaps at / 2 m.
// Bends in the wind (wind.gdshaderinc) and to bodies, trails, shots (plant_react.gdshaderinc). breaks = corn: crushed ground
// snaps the stalk and lays it down. swap: 1 = shown only nearer than near_m, -1 = only beyond (CropRows, the near corn).
// D-161 seasons: straw in autumn, snow on top; season_only 1 = autumn only, 2 = snow only.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/wind.gdshaderinc"
#include "res://shaders/season.gdshaderinc"
#include "res://shaders/plant_card.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float height_m = 0.9;    // full bend at this height
uniform float sway_m = 0.12;
uniform float flutter_m = 0.02;
uniform float push_m = 0.8;      // how far round a body it parts
uniform float push_most = 1.0;   // the most a body or trail bends it (corn stays half up)
uniform bool breaks = false;
uniform int swap = 0;
uniform float near_m = 0.0;
uniform int season_only = 0;
uniform float ground_mix = 0.35; // how much of the ground's colour the foot takes
uniform float foot_dark = 0.5;   // light left at the foot
uniform float dark_to = 0.5;     // ... and full light from this share of the height on
uniform float dark_low = 0.0;    // corn: how much darker it gets towards the foot (a field shades itself)
uniform float alpha_cut = 0.4;
uniform float glow = 0.32;       // light through leaves
uniform float up_light = 0.65;   // 1 = lit like the ground, 0 = by its own faces

varying float v_h;
varying vec3 v_ground;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 rel = world - root;
	float hash = fract(sin(dot(floor(root.xz * 20.0), vec2(12.9898, 78.233))) * 43758.5453);
	float h01 = clamp(rel.y / height_m, 0.0, 1.0);
	float keep = 1.0;
	if (season_only == 1) { keep = step(0.5, autumn); }
	if (season_only == 2) { keep = step(0.5, snow); }
	if (swap != 0) {
		float d = distance(root.xz, CAMERA_POSITION_WORLD.xz) + (hash - 0.5) * 2.0;
		keep *= swap > 0 ? step(d, near_m) : step(near_m, d);
	}
	PlantPush p = plant_push(root, push_m);
	float loose = breaks ? clamp(length(rel.xz) * 2.0, 0.0, 1.0) : COLOR.a;
	vec3 o = wind_offset(root, world, h01 * h01, sway_m, flutter_m * loose, TIME);
	o += plant_shiver(root, p.shake, h01, 0.05 + loose * 0.05, TIME);
	float limit = 0.3 + hash * 0.6;
	if (breaks && p.broken > limit) {
		vec2 dir = length(p.lie) > 0.05 ? normalize(p.lie) : vec2(cos(hash * 40.0), sin(hash * 40.0));
		dir = normalize(dir + vec2(cos(hash * 91.0), sin(hash * 91.0)) * 0.6);
		rel = plant_snap(rel, COLOR.a * 2.0 * step(p.broken, 0.92), dir, height_m);
		o *= 0.2;
	} else {
		if (swap < 0) { rel.y *= 1.0 - 0.7 * smoothstep(0.3, 0.8, p.broken); }
		rel = plant_bend(rel, p.lie * push_most * (breaks ? 0.7 + p.broken : 1.0), height_m);
	}
	rel.y *= 1.0 - snow * 0.35;
	world = root + (rel + o) * keep;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	v_h = h01;
	v_ground = ground_colour(root.xz);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), up_light));
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float a = card_alpha(atlas, UV, t.a);
	vec3 col = t.rgb * COLOR.rgb;
	col = mix(col, v_ground * (0.5 + dot(t.rgb, vec3(1.6))), ground_mix * (1.0 - smoothstep(0.0, 0.45, v_h)));
	col *= 1.0 - dark_low * (1.0 - smoothstep(0.0, dark_to, v_h));
	col = season_straw(col);
	col = mix(col, snow_color, snow * smoothstep(0.0, 0.5, v_h) * 0.7);
	ALBEDO = col;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	AO = mix(foot_dark, 1.0, smoothstep(0.0, dark_to, v_h));
	AO_LIGHT_AFFECT = 0.85;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = col * glow;
}
