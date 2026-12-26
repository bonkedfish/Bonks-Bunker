// flower_bed.gdshader - D-219: bedding plants of the Yanney gardens. Upright crossed cards from assets/yanney/flower_atlas.png (4 x 4 plants), cut out with a
// kept coverage in the distance, lit from above so both sides match, light shining through; they sway, bend away from bodies, stay trodden down and shiver
// when shot (plant_react). UV = atlas, UV2 = (metres above the root, height of the plant), COLOR = tint, a = random. Creeper cards (UV2.y <= 0) hang still.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_disabled;

#include "res://shaders/wind.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.42;

varying float low;
varying float flat_card;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = UV2.y;
	flat_card = step(h, 0.0);
	low = h > 0.0 ? clamp(UV2.x / max(h * 0.55, 0.01), 0.0, 1.0) : 1.0;
	if (h > 0.0) {
		vec3 root = world - vec3(0.0, UV2.x, 0.0);
		float bend = UV2.x / h;
		vec3 off = wind_offset(root, world, bend * bend, 0.16 * h, 0.006 * bend, TIME);
		PlantPush p = plant_push(root, 0.8);
		vec3 rel = plant_bend(vec3(0.0, UV2.x, 0.0), p.lie, h);
		rel.y = max(rel.y, 0.02 * UV2.x);
		off = off * (1.0 - length(p.lie)) + rel - vec3(0.0, UV2.x, 0.0) + plant_shiver(root, p.shake, bend, 0.06, TIME);
		VERTEX += wind_local(MODEL_MATRIX, off);
	}
}

void fragment() {
	vec4 t = texture(atlas, UV);
	vec2 px = UV * vec2(textureSize(atlas, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = clamp(t.a * (1.0 + lod * mix(0.3, 0.05, flat_card)), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALBEDO = t.rgb * COLOR.rgb * mix(0.45, 1.0, low);
	AO = mix(0.5, 1.0, low);
	ROUGHNESS = 0.85;
	BACKLIGHT = t.rgb * 0.35;
	NORMAL = normalize(mix(NORMAL * (FRONT_FACING ? 1.0 : -1.0), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
}
