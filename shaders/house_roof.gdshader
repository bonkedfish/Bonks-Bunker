// HouseRoof (D-218) - pitched roofs of the generated houses (were one ORM material, D-043). Mesh contract (build_cells._slope /
// _hip_roof): UV = (metres along the ridge, metres down from it), COLOR.rgb = the roof's colour, COLOR.a = roof kind:
// (kind + 0.5) / 8 with 0 three-tab, 1 thick laminated, 2 wood shakes, 3 standing-seam metal; 1.0 = three-tab.
// Photo shingles and on them: courses with shadow, single tabs lighter and darker, a ridge cap, tabs blown off down to the felt,
// black run-off streaks, moss on the shady side, a worn lower edge. SeasonDirector lays snow over it (next_pass). Depends on: house_common.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/season.gdshaderinc"
#include "res://shaders/house_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 2.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 moss_color : source_color = vec3(0.21, 0.25, 0.13);
uniform vec3 rust_color : source_color = vec3(0.36, 0.17, 0.08);
uniform vec3 sun_side = vec3(0.0, 0.0, 1.0);
uniform float lost = 0.5;     // how many tabs blew off, 0..1
uniform float moss = 0.6;
global uniform float wetness;

varying vec3 world_n;
varying vec3 world_p;

void vertex() {
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int kind = COLOR.a > 0.99 ? 0 : int(COLOR.a * 8.0);
	vec2 p = UV + floor(COLOR.rg * 64.0);  // another piece of the photo on every roof
	vec3 t = texture(albedo_tex, p / tile_m).rgb;
	vec3 nrm = texture(normal_tex, p / tile_m).rgb;
	float rough = 0.95;
	float metal = 0.0;
	float lum = dot(t, vec3(0.3, 0.59, 0.11));
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float big = hc_noise(world_p.xz * 0.35) * 0.6 + hc_noise(world_p.xz * 1.7) * 0.4;
	vec3 tone = pow(COLOR.rgb, vec3(2.2));  // written as sRGB
	tone *= tint;
	vec3 alb = tone;
	if (kind == 3) {
		float f = abs(fract(UV.x / 0.42) - 0.5) * 0.42;
		float seam = hc_line(0.21 - f, 0.014, px);
		alb *= 0.9 + 0.25 * big;
		alb *= 1.0 - 0.4 * hc_line(abs(0.21 - f - 0.02), 0.012, px);
		alb *= 1.0 + 0.3 * seam;
		float r = hc_noise(vec2(UV.x * 1.5, UV.y * 0.6)) * 0.5 + hc_noise(UV * 9.0) * 0.25 + big * 0.35;
		float rust = smoothstep(0.56, 0.72, r);
		alb = mix(alb, rust_color * (0.6 + 0.8 * hc_noise(UV * 21.0)), rust);
		rough = mix(0.42, 0.95, rust);
		metal = 0.4 * (1.0 - rust);
		nrm = vec3(0.5, 0.5, 1.0);
	} else {
		float course = kind == 2 ? 0.24 : 0.145;
		float wide = kind == 2 ? 0.16 : (kind == 1 ? 0.2 : 0.3);
		float row = floor(UV.y / course);
		float bx = UV.x / wide + hc_hash(vec2(row, 3.0)) * 3.0;
		float one = hc_hash(vec2(floor(bx), row) + COLOR.rg * 77.0);
		float near = clamp(1.7 - px / (course * 0.4), 0.0, 1.0);
		float f = fract(UV.y / course);
		alb *= (0.62 + lum * 1.6) * mix(1.0, 0.76 + 0.5 * one, mix(0.35, 1.0, near));
		alb *= mix(1.0, mix(0.5, 1.0, smoothstep(0.0, 0.2, f)), near);  // the shadow of the course above
		float slot = min(fract(bx), 1.0 - fract(bx)) * wide;
		alb *= 1.0 - 0.55 * hc_line(slot, kind == 1 ? 0.004 : 0.007, px);
		nrm.xy = (nrm.xy - 0.5) * 1.3 + 0.5;
		// blown off: down to black felt, in the worst places to the boards
		float blow = hc_noise(UV * vec2(0.55, 0.8) + COLOR.rb * 63.0) + (one - 0.5) * 0.22;
		float gone = smoothstep(0.0, 0.01, blow - (1.02 - lost * 0.3));
		vec3 under = mix(vec3(0.035, 0.034, 0.033), vec3(0.23, 0.18, 0.12) * (0.7 + lum), step(1.13 - lost * 0.3, blow));
		alb = mix(alb, under, gone);
		if (UV.y < 0.17) {  // ridge cap
			float c = fract(UV.x / 0.2);
			alb = tone * (0.7 + lum * 1.4) * (0.8 + 0.3 * hc_hash(vec2(floor(UV.x / 0.2), 1.0))) * mix(1.0, smoothstep(0.0, 0.18, c) * 0.5 + 0.5, near);
		}
		alb *= mix(0.45, 1.0, smoothstep(0.0, 0.03 + px, abs(UV.y - 0.17)));
	}
	float run = smoothstep(0.5, 0.85, hc_noise(vec2(UV.x * 2.6, UV.y * 0.22)) * 0.75 + big * 0.3);
	alb = mix(alb, alb * vec3(0.42, 0.42, 0.40), run * 0.7);
	float shady = clamp(0.35 - dot(normalize(world_n), sun_side) * 1.6, 0.0, 1.0);
	float green = smoothstep(0.52, 0.72, big * 0.7 + hc_noise(UV * 6.0) * 0.4) * shady * moss * (kind == 3 ? 0.3 : 1.0);
	alb = mix(alb, moss_color * (0.6 + lum), green * 0.85);
	alb *= mix(1.0, 0.72, wetness);
	rough = mix(rough, rough * 0.65, wetness);
	if (snow > 0.0) {  // D-224 snow and ash lie on it here (was a second pass over the whole roof); it slides off steep and warm parts first
		float sc = season_snow_cover(clamp(normalize(world_n).y + 0.12, 0.0, 1.0), big * 0.6 + hc_noise(world_p.xz * 5.3) * 0.25 + smoothstep(0.0, 3.0, UV.y) * 0.18);
		alb = mix(alb, snow_color, sc);
		rough = mix(rough, 0.75, sc);
		metal *= 1.0 - sc;
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), sc * 0.6);
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	NORMAL_MAP = nrm;
}
