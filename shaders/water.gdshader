// Water — lakes, ponds and rivers of the generated map (D-047). Murky post-apocalyptic water: colour from shallow to
// deep by the depth stored in COLOR.r (x 8 m), small moving ripples from layered noise (no textures), a bit
// of fresnel brightening and a little transparency so shores blend. Mesh contract (WaterBuilder): UV = world (x, z).
// D-143: muddy - silt colour mixed in by `turbidity` (most in the shallows); soft reflections - the sky radiance at
// `reflect_rough` plus a fresnel lift (no SSR, no screen copy); a second, finer ripple layer up close (fades by
// 30 m); edge foam - a dirty froth band where the water in front of the shore / anything standing in it is thinner
// than foam_depth_m (read from the depth texture the renderer already has - no extra pass), broken up and drifting;
// rain rings (rain_rings.gdshaderinc, D-142) while it rains. Low tier (detail_quality 0): no fine ripples, no foam.
// Numbers in data/map/water.json "shader".
shader_type spatial;
render_mode cull_disabled, depth_draw_always;

#include "res://shaders/rain_rings.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.32, 0.36, 0.28);
uniform vec3 deep : source_color = vec3(0.08, 0.13, 0.12);
uniform float depth_fade_m = 3.0;
uniform float wave_scale = 0.06;
uniform vec3 silt : source_color = vec3(0.36, 0.3, 0.2);  // D-143
uniform float turbidity = 0.0;
uniform float reflect_rough = 0.08;
uniform float specular = 0.6;
uniform float fine_scale = 0.0;      // finer ripples up close (0 = off)
uniform vec3 foam_color : source_color = vec3(0.55, 0.52, 0.44);
uniform float foam_depth_m = 0.0;    // froth where shallower than this (0 = off)
global uniform float wet_quality;
global uniform float detail_quality;  // low tier: no fine ripples, no foam
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

float fh(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float fnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(fh(i), fh(i + vec2(1.0, 0.0)), u.x), mix(fh(i + vec2(0.0, 1.0)), fh(i + vec2(1.0, 1.0)), u.x), u.y);
}

// D-219: drifting noise instead of crossed sines - those read as corduroy stripes from a dock or a bridge.
float wave(vec2 p, float t) {
	p += vec2(fnoise(p * 0.11 + t * 0.03), fnoise(p * 0.13 + 9.0 - t * 0.025)) * 3.0;
	return fnoise(p * vec2(0.8, 1.5) + vec2(t * 0.35, -t * 0.5)) * 1.3 + fnoise(p * vec2(2.1, 1.3) + vec2(-t * 0.6, t * 0.4) + 4.7) * 0.6
		+ fnoise(p * 4.3 + vec2(t * 0.8, t * 0.7)) * 0.25;
}

float fine(vec2 p, float t) {
	return fnoise(p * vec2(6.0, 9.0) + vec2(t * 1.3, -t * 1.1)) * 0.9 + fnoise(p * 15.0 - vec2(t * 1.6, t * 1.2)) * 0.35;
}

void fragment() {
	float depth = COLOR.r * 8.0;
	float dk = clamp(depth / depth_fade_m, 0.0, 1.0);
	vec3 col = mix(shallow, deep, dk);
	col = mix(col, silt * mix(1.0, 0.45, dk), turbidity * (1.0 - dk * 0.6));
	vec2 p = UV;
	float t = TIME;
	float dist = length(VERTEX);
	float e = 0.15;
	float h = wave(p, t);
	float calm = wave_scale * 0.55 * mix(1.0, 0.3, smoothstep(25.0, 160.0, dist));  // far ripples are smaller than a pixel
	vec3 n = vec3((wave(p + vec2(e, 0.0), t) - h) / e * calm, 1.0, (wave(p + vec2(0.0, e), t) - h) / e * calm);
	float near = (1.0 - smoothstep(12.0, 30.0, dist)) * fine_scale * detail_quality;
	if (near > 0.0) {
		float e2 = 0.04;
		float f0 = fine(p, t);
		n.x += (fine(p + vec2(e2, 0.0), t) - f0) / e2 * near;
		n.z += (fine(p + vec2(0.0, e2), t) - f0) / e2 * near;
	}
	vec3 rr = rain_rings(p, t, dist, wet_quality);
	n.x += rr.x * 0.5;
	n.z += rr.y * 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n), 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 alb = col + fresnel * 0.15 + rr.z * 0.03;
	float rough = reflect_rough + 0.12 * smoothstep(25.0, 160.0, dist);
	float alpha = mix(0.75, 0.95, dk);
	if (foam_depth_m > 0.0 && detail_quality > 0.5) {
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
		float thick = VERTEX.z - behind.z / behind.w;  // metres of water in front of whatever is behind it
		float fn = fnoise(p * 1.3 + vec2(t * 0.07, t * 0.05)) * 0.6 + fnoise(p * 4.1 - t * 0.11) * 0.4;
		float foam = (1.0 - smoothstep(foam_depth_m * 0.3, foam_depth_m * (0.6 + fn * 0.8), thick)) * smoothstep(0.3, 0.55, fn)
			* (1.0 - smoothstep(40.0, 80.0, dist));
		alb = mix(alb, foam_color, foam * 0.8);
		rough = mix(rough, 0.85, foam);
		alpha = mix(alpha, 0.97, foam);
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = specular;
	ALPHA = alpha;
}
