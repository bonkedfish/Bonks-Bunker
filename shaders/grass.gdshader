// Grass - the 3D grass near the camera (D-115; D-219: tufts of real blades from the plant atlas instead of drawn triangles).
// One mesh of a few bent cards (GrassField), UV = 0..1 within a picture; which picture = INSTANCE_CUSTOM (x, y, w, h in the
// atlas). The instance colour tints a tuft. Tufts shrink to nothing between fade_start_m and fade_end_m, so chunks never pop,
// (the low carpet's tufts one by one from half way, COLOR.a), and take the ground's own colour at the foot and more and more with distance, so the edge can't be seen.
// Wind (D-137), seasons (D-161), bending / trails / shots (D-219 plant_react.gdshaderinc). Lit as if facing up. No shadows.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/wind.gdshaderinc"
#include "res://shaders/season.gdshaderinc"
#include "res://shaders/plant_card.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float fade_start_m = 30.0;
uniform float fade_end_m = 45.0;
uniform float wind_m = 0.06;
uniform float push_m = 0.6;  // how far round a body blades part

varying float v_h;
varying float v_far;
varying vec3 v_ground;
varying vec3 v_tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float dist = distance(root, CAMERA_POSITION_WORLD);
	float last = mix(0.5, 1.0, COLOR.a);  // the low carpet thins out first: each tuft has its own end
	float k = 1.0 - smoothstep(fade_start_m * last, fade_end_m * last, dist);
	float high = length(MODEL_MATRIX[1].xyz);
	vec3 rel = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
	rel.y *= k * (1.0 - snow * 0.6);
	v_h = VERTEX.y;
	float bend = v_h * v_h;
	PlantPush p = plant_push(root, push_m);
	vec3 o = wind_offset(root, root + rel, bend, wind_m * (0.4 + high), wind_m * 0.12 * bend, TIME) + plant_shiver(root, p.shake, bend, 0.09, TIME);
	rel = plant_bend(rel, p.lie * 0.8, high * 0.8) + o;
	rel.y = max(rel.y, 0.015 * v_h);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(root + rel, 1.0)).xyz;
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	v_ground = ground_colour(root.xz);
	v_tint = COLOR.rgb;
	v_far = smoothstep(12.0, fade_end_m, dist);
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(rel.x * 0.25, 1.0, rel.z * 0.25));
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float a = card_alpha(atlas, UV, t.a);
	vec3 col = t.rgb * v_tint;
	float near_ground = max((1.0 - smoothstep(0.0, 0.55, v_h)) * 0.6, v_far * 0.55);
	col = mix(col, v_ground * (0.45 + dot(t.rgb, vec3(1.7))), near_ground);
	col = season_straw(col);
	ALBEDO = mix(col, snow_color, snow * (0.35 + v_h * 0.55));
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	AO = mix(0.5, 1.0, smoothstep(0.0, 0.6, v_h));
	AO_LIGHT_AFFECT = 0.7;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = col * 0.35 * v_h;  // D-172 thin blades glow with the sun behind them
}
