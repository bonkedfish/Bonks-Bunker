// Soft ground paint (D-129): leaf litter / worn dirt laid on the terrain by tools/map_import/ground_paint.gd that
// fades out at its edges. UV2.x = metres inside the shape's edge (GroundPaint, unclamped so it interpolates exactly);
// the fade over edge_m is worked out per pixel and broken up by a soft world
// noise only in the middle of the fade, so the edge wanders like real ground cover instead of a straight gradient,
// and is alpha-blended (smooth - no dither speckle). Layers sort by render_priority (dirt over leaves). Texture is
// tiled in map metres (the mesh UVs are map x / z). Depends on: nothing.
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
uniform float breakup = 0.9;     // how far the noise pushes the edge in / out (in alpha units, mid-fade)

void fragment() {
	vec2 uv = UV / tile_m;
	ALBEDO = texture(albedo_tex, uv).rgb * tint;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
	}
	ROUGHNESS = 0.95;
	float a = clamp(UV2.x / edge_m, 0.0, 1.0);
	float n = texture(noise_tex, UV / noise_m).r * 0.65 + texture(noise_tex, UV / (noise_m * 0.27)).r * 0.35;
	float w = a * (1.0 - a) * 4.0;  // 0 at the edge and fully inside, 1 mid-fade
	ALPHA = smoothstep(0.08, 0.62, a + (n - 0.5) * breakup * w);
}
