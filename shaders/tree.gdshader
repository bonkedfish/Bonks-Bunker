// tree - D-219: every tree and bush near the camera (assets/nature/trees/, grown by tools/trees/grow_trees.py), bark and leaves in
// one surface so that a tree costs one draw. UV2.x = kind: 0-3 a layer of the bark array, 8 a leaf card, 9 a dead twig card;
// UV2.y = flex (0 trunk .. 1 outer twigs); COLOR = tint x own shade, COLOR.a = phase of the leaf flutter.
// part 0 = near mesh, 1 = mid mesh, 2 = a bush's mid mesh (fades out at the end). Near and mid cross-fade per TREE (not per
// 64 m block) over fade_m metres with a dither, so nothing pops; tree_far.gdshader (impostor cards) takes over at far_m.
// Only the mid mesh casts shadows (cheap). Low tier (foliage_detail 0): shorter distances, no flutter.
// Seasons (D-161): broad leaves turn and fall, needles stay and catch snow. Depends on: wind / season / tree_lod /
// plant_react .gdshaderinc (bodies, shots and blasts: PlantReactor).
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/wind.gdshaderinc"
#include "res://shaders/season.gdshaderinc"
#include "res://shaders/tree_lod.gdshaderinc"

uniform int part = 0;
uniform bool deciduous = true;
uniform sampler2D cards : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cards_n : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float alpha_cut = 0.38;
uniform float sharp = -1.0;        // mip bias of the leaves: single leaves stay readable at 15-60 m
uniform vec2 edge_on = vec2(0.1, 0.42);
uniform float backlight = 0.55;
uniform float sway_m = 0.22;       // lean of a tree top at full wind
uniform float limb_sway_m = 0.3;   // of the outer twigs
uniform float flutter_m = 0.035;
uniform float push_r = 0.0;        // bushes: parts within this many metres of a player

varying flat vec3 tree_pos;
varying flat float kind;
varying vec3 local_p;
varying flat float fade;
varying flat float shadow_pass;
varying float ground_h;

void vertex() {
	tree_pos = MODEL_MATRIX[3].xyz;
	kind = UV2.x;
	local_p = VERTEX;
	float size = length(MODEL_MATRIX[1].xyz);
	ground_h = VERTEX.y * size;
	shadow_pass = step(0.5, PROJECTION_MATRIX[3][3]);  // the sun's shadow map is orthographic
	float dist = distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, tree_pos + vec3(0.0, size * 0.4, 0.0));
	fade = lod_fade(part, dist);
	if (fade <= 0.0 && shadow_pass < 0.5) {
		VERTEX = vec3(0.0);
	} else {
		float up = clamp(VERTEX.y, 0.0, 1.2);
		vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = min(size, 14.0) / 14.0;
		vec3 o = wind_offset(tree_pos, world, up * up, sway_m * h, 0.0, TIME);
		float leaf = step(7.5, UV2.x);
		// each limb swings on its own: the phase drifts with the place in the crown, bark and leaves share it
		vec3 q = floor(VERTEX * 3.0);
		o += wind_offset(tree_pos + VERTEX * vec3(9.0, 4.0, 9.0), world, UV2.y * UV2.y, limb_sway_m * h, 0.0, TIME * 1.35);
		float tip = leaf * step(fract(UV.y * 4.0), 0.9);
		o += (wind_offset(tree_pos, world + COLOR.a * 17.0, 0.0, 0.0, flutter_m * tip, TIME + COLOR.a * 6.0));
		float bend = clamp(VERTEX.y * 0.8 + UV2.y * 0.3, 0.0, 1.0);
		if (push_r > 0.0) {  // a bush opens round whoever walks through it (measured at the leaf itself)
			vec2 v = plant_live_push(vec3(world.x, tree_pos.y, world.z), push_r);
			o += vec3(v.x, -0.25 * length(v), v.y) * 0.5 * bend * min(size, 1.6);
		} else if (leaf > 0.5 && ground_h < 2.6) {  // low branches brush aside
			vec2 v = plant_live_push(vec3(world.x, tree_pos.y, world.z), 0.8);
			o += vec3(v.x, 0.1, v.y) * 0.4;
		}
		float s = plant_shake(world);
		if (s > 0.0) {  // shot, hit or blown at: the crown shivers
			o += plant_shiver(world, s, push_r > 0.0 ? bend : UV2.y, 0.1, TIME);
		}
		VERTEX += wind_local(MODEL_MATRIX, o);
	}
}

void fragment() {
	if (shadow_pass < 0.5 && !lod_keep(part, fade, FRAGCOORD.xy)) {
		discard;
	}
	if (kind > 7.5 && shadow_pass < 0.5) {  // twigs right before your eyes melt away instead of filling the view
		float n = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (smoothstep(0.45, 1.5, length(VERTEX)) < n) {
			discard;
		}
	}
	if (kind > 7.5) {
		vec4 t = texture(cards, UV, sharp);
		bool twig = kind > 8.5;
		vec3 tint = deciduous && !twig ? season_foliage(COLOR.rgb, tree_pos) : COLOR.rgb;
		// a card seen edge-on smears its leaves into streaks: it melts away before that, its neighbours fill the place
		vec3 flat_n = cross(dFdx(VERTEX), dFdy(VERTEX));  // D-221 may be zero on a sliver: no normalize()
		float facing = abs(dot(flat_n, VERTEX)) / max(length(flat_n) * length(VERTEX), 1e-12);
		ALPHA = t.a * (shadow_pass > 0.5 ? 1.0 : smoothstep(edge_on.x, edge_on.y, facing));
		if (deciduous && !twig && leaf_drop > 0.0) {  // whole trees bare first, then holes in the crowns
			float tree_h = season_hash(floor(tree_pos) + 7.0);
			float clump = season_hash(floor(local_p * 24.0) + floor(tree_pos));
			if (tree_h < leaf_drop * 0.6 || clump < leaf_drop) {
				ALPHA = 0.0;
			}
		}
		ALBEDO = t.rgb * tint;
		vec4 n = texture(cards_n, UV);
		vec2 tilt = n.rg * 2.0 - 1.0;
		// the crown's own normal on both faces (a flipped back face would be black), tipped by the single leaf
		vec3 face = cross(TANGENT, NORMAL);
		face /= max(length(face), 1e-4);
		vec3 crown = FRONT_FACING ? NORMAL : -NORMAL;
		NORMAL = normalize(crown + (TANGENT * tilt.x + face * tilt.y) * 0.55);
		AO = 0.2 + 0.8 * n.b * n.b;
		AO_LIGHT_AFFECT = 0.45;
		ROUGHNESS = 0.85;
		SPECULAR = 0.06;  // more turned the shaded side of the crown milky blue (it mirrored the sky)
		BACKLIGHT = twig ? vec3(0.0) : ALBEDO * vec3(1.15, 1.1, 0.55) * backlight;
		if (!deciduous) {
			ALBEDO = mix(ALBEDO, snow_color, season_snow_cover(0.9, season_hash(floor(local_p * 40.0))) * 0.7);
		}
	} else {
		vec3 uvl = vec3(UV, floor(kind + 0.5));
		vec3 b = texture(bark_n, uvl).rgb;
		vec3 col = texture(bark, uvl).rgb * COLOR.rgb;
		float damp = smoothstep(0.7, 0.0, ground_h + (season_hash(floor(vec3(UV * 6.0, 1.0))) - 0.5) * 0.12);
		col = mix(col, col * vec3(0.62, 0.55, 0.44), damp * 0.8);  // splashed earth and old damp at the foot
		ALBEDO = col;
		ALPHA = 1.0;
		NORMAL_MAP = vec3(b.rg, 1.0);
		NORMAL_MAP_DEPTH = 1.15;
		ROUGHNESS = 0.93;
		SPECULAR = 0.3;
		AO = b.b;
		AO_LIGHT_AFFECT = 0.5;
	}
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ALPHA_ANTIALIASING_EDGE = alpha_cut;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(cards, 0));
}
