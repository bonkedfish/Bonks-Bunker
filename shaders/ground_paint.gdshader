// Soft ground paint (D-129): leaf litter / worn dirt laid on the terrain by tools/map_import/ground_paint.gd that
// fades out at its edges. UV2.x = metres inside the shape's edge (GroundPaint, unclamped so it interpolates exactly);
// the fade over edge_m is worked out per pixel and broken up by a soft world
// noise only in the middle of the fade, so the edge wanders like real ground cover instead of a straight gradient,
// and is alpha-blended (smooth - no dither speckle). Layers sort by render_priority (dirt over leaves). Texture is
// tiled in map metres (the mesh UVs are map x / z). D-227 mown turf (all off by default): mowing stripes across
// stripe_dir, a fringe ring along the shape's edge, dry patches and small bare spots (divots, dead grass).
// Depends on: nothing.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_normal = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile_m = 2.0;
uniform float edge_m = 1.0;     // fade width, metres
uniform float noise_m = 7.0;     // size of the edge wobble, metres
uniform float vary = 0.0;        // D-227 0..1: a second, turned and larger copy of the picture in patches, and broad light and dark, so that a big field shows no repeat
uniform float breakup = 0.9;     // how far the noise pushes the edge in / out (in alpha units, mid-fade)
uniform float stripe_m = 0.0;     // width of one mower lane, metres (0 = none)
uniform vec2 stripe_dir = vec2(1.0, 0.0);  // the way the lanes follow each other
uniform float stripe_gain = 0.12; // light lane / dark lane, +- share
uniform float fringe_m = 0.0;     // width of the longer collar along the edge
uniform vec3 fringe_tint : source_color = vec3(1.0);  // times the turf's own colour
uniform float dry = 0.0;          // 0..1 how much of it has gone dry
uniform vec3 dry_tint : source_color = vec3(1.0);     // times the turf's own colour
uniform float dry_m = 23.0;       // size of the dry patches
uniform float bare = 0.0;         // 0..1 how many bare spots
uniform vec3 bare_col : source_color = vec3(0.3, 0.22, 0.14);

void fragment() {
	vec2 uv = UV / tile_m;
	ALBEDO = texture(albedo_tex, uv).rgb * tint;
	if (vary > 0.0) {
		vec2 far_uv = mat2(vec2(0.825, 0.565), vec2(-0.565, 0.825)) * uv * 0.37 + 0.31;
		float patch_n = texture(noise_tex, UV / 19.0).r * 0.6 + texture(noise_tex, UV.yx / 6.3).r * 0.4;
		ALBEDO = mix(ALBEDO, texture(albedo_tex, far_uv).rgb * tint, smoothstep(0.38, 0.62, patch_n) * vary);
		ALBEDO *= mix(1.0, 0.62 + 0.76 * (texture(noise_tex, UV / 47.0).r * 0.6 + texture(noise_tex, UV.yx / 13.0).r * 0.4), vary);
	}
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
	}
	if (stripe_m > 0.0) {
		float lane = dot(UV, stripe_dir) / stripe_m + (texture(noise_tex, UV / 41.0).r - 0.5) * 0.35;
		float soft = clamp(fwidth(lane) * 1.5, 0.06, 0.5);
		float s = abs(fract(lane * 0.5) * 2.0 - 1.0);  // a triangle wave over two lanes
		ALBEDO *= 1.0 + stripe_gain * (smoothstep(0.5 - soft, 0.5 + soft, s) * 2.0 - 1.0);
	}
	if (dry > 0.0 || bare > 0.0) {
		float big = texture(noise_tex, UV / dry_m).r * 0.6 + texture(noise_tex, UV / (dry_m * 0.31) + 0.37).r * 0.4;
		float level = 0.78 - dry * 0.5;
		ALBEDO *= mix(vec3(1.0), dry_tint, smoothstep(level - 0.12, level + 0.10, big) * 0.85);
		float small = texture(noise_tex, UV / 3.1 + 0.61).r * 0.55 + texture(noise_tex, UV / 1.3).r * 0.45;
		float cut = 0.86 - bare * 0.22 - smoothstep(level, level + 0.2, big) * 0.05;
		ALBEDO = mix(ALBEDO, bare_col * (0.6 + 0.8 * texture(albedo_tex, uv * 1.7).g), smoothstep(cut, cut + 0.05, small) * 0.8);
	}
	if (fringe_m > 0.0) {
		ALBEDO *= mix(fringe_tint, vec3(1.0), smoothstep(fringe_m * 0.8, fringe_m * 1.15, UV2.x));
	}
	ROUGHNESS = 0.95;
	float a = clamp(UV2.x / edge_m, 0.0, 1.0);
	float n = texture(noise_tex, UV / noise_m).r * 0.65 + texture(noise_tex, UV / (noise_m * 0.27)).r * 0.35;
	float w = a * (1.0 - a) * 4.0;  // 0 at the edge and fully inside, 1 mid-fade
	ALPHA = smoothstep(0.08, 0.62, a + (n - 0.5) * breakup * w);
}
