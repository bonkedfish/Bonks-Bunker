// tree_far - D-219: far trees as one card each, turned to the camera; one MultiMesh for all trees of a 256 m cell. The picture (colour + the
// crown's own normals, so the sun lights it like the real tree) comes from an atlas of every tree from 4 sides, baked by
// tools/trees/bake_impostors.tscn. INSTANCE_CUSTOM.x = first tile of the tree (its 4 views follow), COLOR = the tree's own shade.
// Cross-fades with the mid mesh (tree_lod). part 3; far_only = the far shell's copy, drawn at any distance. Depends on: season, wind, tree_lod.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/wind.gdshaderinc"
#include "res://shaders/season.gdshaderinc"
#include "res://shaders/tree_lod.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas_n : filter_linear_mipmap, repeat_disable;
uniform bool far_only = false;
uniform float card = 1.28;
uniform float grid = 16.0;
uniform float alpha_cut = 0.4;

varying flat vec3 tree_pos;
varying flat float fade;
varying flat vec2 tile_a;
varying flat vec2 tile_b;
varying flat float mix_ab;
varying flat float evergreen;
varying vec3 side_v;
varying vec3 face_v;

void vertex() {
	tree_pos = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 to = CAMERA_POSITION_WORLD - (tree_pos + vec3(0.0, size * 0.4, 0.0));
	fade = far_only ? 1.0 : lod_fade(3, length(to));
	if (fade <= 0.0) {
		VERTEX = vec3(0.0);
	} else {
		vec3 face = normalize(vec3(to.x, 0.0, to.z) + vec3(0.0001, 0.0, 0.0));
		vec3 side = cross(vec3(0.0, 1.0, 0.0), face);
		// which side of the tree is this? view k was taken from the direction (sin, cos)(k * 90 deg) of the tree's own space
		vec3 own = transpose(mat3(MODEL_MATRIX)) * face;
		float turn = fract(atan(own.x, own.z) / 6.2831853 + 1.0) * 4.0;
		float first = floor(INSTANCE_CUSTOM.x + 0.5);
		evergreen = INSTANCE_CUSTOM.y;
		float a = first + mod(floor(turn), 4.0);
		float b = first + mod(floor(turn) + 1.0, 4.0);
		tile_a = vec2(mod(a, grid), floor(a / grid));
		tile_b = vec2(mod(b, grid), floor(b / grid));
		mix_ab = smoothstep(0.35, 0.65, fract(turn));
		vec3 world = tree_pos + (side * VERTEX.x * card + vec3(0.0, 1.0, 0.0) * (VERTEX.y * card - 0.07)) * size;
		vec3 lean = wind_offset(tree_pos, world, VERTEX.y * VERTEX.y, 0.2 * min(size, 14.0) / 14.0, 0.0, TIME);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world + lean, 1.0)).xyz;
		side_v = mat3(VIEW_MATRIX) * side;
		face_v = mat3(VIEW_MATRIX) * face;
	}
}

void fragment() {
	if (!far_only && !lod_keep(3, fade, FRAGCOORD.xy)) {
		discard;
	}
	float n = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy) + 17.0, vec2(0.06711056, 0.00583715))));
	vec2 uv = (mix(tile_a, tile_b, step(n, mix_ab)) + clamp(UV, 0.01, 0.99)) / grid;
	vec4 t = textureGrad(atlas, uv, dFdx(UV) / grid, dFdy(UV) / grid);
	vec3 nm = textureGrad(atlas_n, uv, dFdx(UV) / grid, dFdy(UV) / grid).rgb * 2.0 - 1.0;
	ALPHA = t.a;
	if (evergreen < 0.5) {
		t.rgb = season_foliage(t.rgb, tree_pos);
		if (leaf_drop > 0.0 && (season_hash(floor(tree_pos) + 7.0) < leaf_drop * 0.6 || season_hash(floor(vec3(UV * 24.0, 3.0))) < leaf_drop)) {
			ALPHA = 0.0;
		}
	}
	ALBEDO = t.rgb * COLOR.rgb;
	NORMAL = normalize(side_v * nm.x + mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0) * nm.y + face_v * nm.z);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = ALBEDO * vec3(1.15, 1.1, 0.55) * 0.45;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
}
