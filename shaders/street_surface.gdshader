// StreetSurface — roads, alleys, driveways, sidewalks and curbs of the generated map (D-043). Photo texture
// (albedo/normal/ARM) tiled in world metres so overlapping strips at intersections match, optional slab joints
// (concrete) and painted lane lines that wear away and stop at intersections.
// Mesh contract (written by tools/map_import/build_cells.gd):
//   UV   = world (x, z) in metres
//   UV2  = (metres across from the strip's centre line, metres along the strip)
//   COLOR.r = centre line: 0 none, 0.5 dashed yellow, 1 double solid yellow
//   COLOR.g = lanes per direction / 4 (white dashed lines between them)
//   COLOR.b = strip half width / 16 m,  COLOR.a = 1 paint lines here, 0 not (intersection)
//   Car parks (D-227): COLOR.r 0.15 = a row of places, 0.2 = the blue ones; UV2 = (metres from the row's middle, metres along it), a line every `stall_m`
// Abandonment (D-115), all off at 0 so each surface opts in through its material: a second texture blended in
// patches (alt_*, breaks up repeats), dirt/gravel drifted along the strip edges and in scattered patches
// (edge_*), a crack network with weeds growing in it, potholes and darker repaired patches. All procedural in
// world/strip space, so existing cells pick it up without a re-bake.
// Wet (D-136): global uniforms from WeatherDirector - `wetness` darkens and smooths the surface (sky reflections
// come from the radiance map, no SSR), `puddles` fills low spots, potholes and the strip edges (the crown sheds
// water) with flat mirror water. `wet_quality` 0 (low tier) skips the puddles.
// D-148: lane paint breaks along the cracks and is chipped (paint_chips).
// D-141: fine grain up close (detail.gdshaderinc), under the wet layer so puddles stay flat. D-142: rain rings on
// the puddles while it rains (rain_rings.gdshaderinc).
// D-222 (user: more realistic roads, "neglected"): the road's own history in strip space, each off at 0: stretches of different age with a seam
// (age_tone), wheel tracks polished dark and an oil strip in each lane (track_amount), wandering cracks across and along the lanes
// (line_cracks), part of them sealed with black tar (seal_share), fine alligator cracking in the tracks (gator_amount), patches with
// uneven sizes and a tar rim, trenches cut across (trench_amount), a crumbled edge (edge_break_m), white edge lines on main roads. Worn paint
// leaves a pale ghost. Everything finer than a pixel fades out, so far roads neither shimmer nor cost.
// D-227 brick (uniform brick = 1; tools/map_import/main_street.gd): the photo lies in strip space (UV2), so its courses run across the street; arm.b = joints. COLOR.g = 0.25 plain,
// 0.5 angled parking, 0.75 parallel parking, 1.0 a band in a sidewalk. Worn tracks, sagging spots that hold water, bricks laid anew in another red, holes filled with asphalt
// (alt photo), weeds and sand in the joints, worn parking lines. cross_joint_m = slab joints across a wide sidewalk.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/detail.gdshaderinc"
#include "res://shaders/rain_rings.gdshaderinc"
#include "res://shaders/season.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 4.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float joint_spacing_m = 0.0;  // 0 = no slab joints
uniform bool centre_joint = false;    // concrete roads: a joint along the centre line too
uniform float line_wear = 0.35;       // 0 = fresh paint, 1 = gone
uniform vec3 yellow : source_color = vec3(0.78, 0.62, 0.18);
uniform vec3 white : source_color = vec3(0.82, 0.82, 0.78);
uniform float stall_m = 2.75;        // D-227 how wide a parking place is
uniform float paint_chips = 0.0;     // D-148 share of the lane paint flaked off in chips

uniform sampler2D alt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alt_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D edge_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D edge_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D edge_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float alt_tile_m = 5.0;
uniform float alt_mix = 0.0;         // share of the surface in the second texture
uniform float edge_tile_m = 2.5;
uniform float edge_dirt_m = 0.0;     // width of the dirt drifted in from each edge
uniform float drift_amount = 0.0;    // share covered by scattered dirt patches
uniform float crack_amount = 0.0;    // share of the surface with cracks
uniform float weed_amount = 0.0;     // share of cracks / joints with weeds in them
uniform float pothole_amount = 0.0;  // chance per 7 m cell of a pothole
uniform float patch_amount = 0.0;    // chance per 3 x 6 m block of a repaired patch
uniform float age_tone = 0.0;        // D-222 how different the stretches of ~90 m look
uniform float track_amount = 0.0;    // wheel tracks and oil strip
uniform float line_cracks = 0.0;     // share of possible cracks across / along the lanes that are there
uniform float seal_share = 0.0;      // share of those filled with tar
uniform float gator_amount = 0.0;    // share of the wheel tracks broken into small pieces
uniform float trench_amount = 0.0;   // chance per 45 m of a filled trench across the road
uniform float grey = 0.0;            // takes the brown out of the first / second photo (road_cracked is nearly red: it read as dirt)
uniform float alt_grey = 0.0;
uniform float edge_break_m = 0.0;    // how far the asphalt has crumbled away from its edge
uniform float brick = 0.0;           // D-227 1 = paving brick (see above)
uniform float park_m = 0.0;          // D-227 depth of the parking lane (angled; the parallel one is 2.4 m)
uniform float cross_joint_m = 0.0;   // D-227 distance of the joints that run along
uniform vec3 weed_color : source_color = vec3(0.30, 0.34, 0.13);
global uniform float wetness;
global uniform float puddles;
global uniform float acid;  // D-224: 0..1, puddles of acid rain: green, faintly glowing; they burn (HazardRules.puddle_at has the same noise)
global uniform float wet_quality;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.58 + vnoise(p * 2.13 + 7.1) * 0.27 + vnoise(p * 4.71 + 3.3) * 0.15;
}

// Distance to the nearest crack: the edges between Voronoi cells (f2 - f1), warped so they wander.
float crack_dist(vec2 p) {
	p += vec2(vnoise(p * 1.7), vnoise(p * 1.7 + 9.2)) * 0.6;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 17.0));
			float d = length(g + o - f);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return f2 - f1;
}

float band(float x, float centre, float half_w) {
	return 1.0 - smoothstep(half_w * 0.7, half_w, abs(x - centre));
}

// A line `half_w` metres wide at distance d: soft edges, and thinner than a pixel it gets fainter instead of flickering.
float thin(float d, float half_w, float px) {
	return (1.0 - smoothstep(half_w, half_w + max(px, 0.004), d)) * clamp(half_w * 2.0 / max(px, 0.0001), 0.0, 1.0);
}

void fragment() {
	float px = max(length(dFdx(UV)), length(dFdy(UV)));  // metres of road per pixel
	bool strip = COLOR.a > 0.5;
	bool stalls = strip && COLOR.r > 0.06 && COLOR.r < 0.25;  // D-227
	float half_road = COLOR.b * 16.0;
	vec2 uv = (brick > 0.5 ? UV2 : UV) / tile_m;
	vec3 alb = texture(albedo_tex, uv).rgb * tint;
	alb = mix(alb, vec3(1.0, 0.985, 0.95) * dot(alb, vec3(0.3, 0.59, 0.11)), grey);
	vec3 arm = texture(arm_tex, uv).rgb;
	vec3 nrm = texture(normal_tex, uv).rgb;
	if (alt_mix > 0.0) {  // D-222 the same photo turned and shifted in half the places: its own cracks no longer line up every few metres
		float turn = smoothstep(0.44, 0.56, fbm(UV / 4.0 + 50.0));
		vec2 t_uv = vec2(-uv.y, uv.x) * 0.93 + 0.37;
		alb = mix(alb, texture(albedo_tex, t_uv).rgb * tint, turn);
		arm = mix(arm, texture(arm_tex, t_uv).rgb, turn);
	}
	float rough = arm.g;
	float sink = 0.0;  // D-136 where water collects (potholes)
	float across = UV2.x;
	float along = UV2.y;

	if (joint_spacing_m > 0.0) {
		float j = band(fract(along / joint_spacing_m) * joint_spacing_m, 0.0, 0.012)
			+ band(fract(along / joint_spacing_m) * joint_spacing_m, joint_spacing_m, 0.012);
		if (centre_joint) {
			j = max(j, band(across, 0.0, 0.012));
		}
		if (cross_joint_m > 0.0) {
			j = max(j, band(abs(fract(across / cross_joint_m) - 0.5) * cross_joint_m, 0.5 * cross_joint_m, 0.012));
			alb *= 0.9 + 0.2 * hash(floor(vec2(across, along) / vec2(cross_joint_m, joint_spacing_m)) + 0.5);  // every slab poured by itself
		}
		alb *= 1.0 - 0.55 * clamp(j, 0.0, 1.0);
		if (weed_amount > 0.0) {  // weeds in the slab joints
			float wj = clamp(j, 0.0, 1.0) * step(1.0 - weed_amount, vnoise(UV * 0.9));
			alb = mix(alb, weed_color * (0.7 + 0.6 * vnoise(UV * 9.0)), wj);
		}
	}

	float bricked = 0.0;  // D-227 how much of this pixel still is brick (not a repair)
	float brick_paint = 0.0;
	float track = 0.0;  // D-222 where the wheels run
	if (brick > 0.5) {
		bool side_band = COLOR.g > 0.9;
		float joint = arm.b;
		bricked = 1.0;
		// the photo's own directions turned into those of the map
		mat2 du = mat2(dFdx(UV), dFdy(UV));
		mat2 ds = mat2(dFdx(UV2), dFdy(UV2));
		if (abs(determinant(du)) > 1e-14) {
			vec2 g = transpose(ds * inverse(du)) * vec2(nrm.x - 0.5, 0.5 - nrm.y);
			nrm.xy = vec2(0.5 + g.x, 0.5 - g.y);
		}
		float tone = fbm(UV / 5.5 + 2.0);
		alb *= mix(0.72, 1.18, tone) * (side_band ? 1.12 : 1.0);
		float lane = half_road - (COLOR.g > 0.6 ? 2.4 : (COLOR.g > 0.4 ? park_m : 0.4));
		if (strip && lane > 1.5) {
			float u = abs(across) - lane * 0.5 + (vnoise(vec2(along * 0.05, 2.0)) - 0.5) * 0.35;
			float q = (abs(u) - 0.78) / 0.36;
			track = exp(-q * q);
			float oil = exp(-pow(u / 0.4, 2.0)) * (0.25 + 0.75 * vnoise(vec2(along * 0.7, across * 1.7)));
			alb *= 1.0 - 0.20 * track - 0.30 * oil;
			rough -= 0.13 * track;
			nrm.xy = mix(nrm.xy, vec2(0.5), 0.35 * track);
			if (COLOR.g > 0.4) {  // oil under the parked cars
				float stall = COLOR.g > 0.6 ? 6.4 : 3.2;
				vec2 at = vec2((fract((along + (COLOR.g > 0.6 ? 0.0 : across * 0.577)) / stall) - 0.5) * stall, abs(across) - (half_road - (COLOR.g > 0.6 ? 1.2 : park_m * 0.5)));
				alb *= 1.0 - 0.42 * exp(-dot(at, at) / 0.35) * vnoise(UV * 2.3 + 9.0);
			}
		}
		if (!side_band) {
			// the bed has sunk here and there: shallow bowls that keep the water
			vec2 e = vec2(0.12, 0.0);
			vec2 sp = UV / 2.6;
			vec2 bend = vec2(vnoise(sp + e) - vnoise(sp - e), vnoise(sp + e.yx) - vnoise(sp - e.yx));
			nrm.xy += vec2(-bend.x, bend.y) * 0.30;
			sink = smoothstep(0.30, 0.12, vnoise(sp)) * 0.7;
			alb *= 1.0 - 0.22 * sink;
			// squares taken up for a pipe: laid again with other bricks, or filled with asphalt
			vec2 size = vec2(3.4, 8.5);
			vec2 cell = floor(vec2(across, along) / size);
			vec2 at = fract(vec2(across, along) / size) * size;
			float h = hash(cell + vec2(floor(half_road * 5.0 + 0.5), 5.3));  // (a whole number: the half width wobbles from pixel to pixel)
			vec2 lo = vec2(0.2) + vec2(hash(cell + 1.9), hash(cell + 7.3)) * size * 0.35;
			vec2 hi = size - vec2(0.2) - vec2(hash(cell + 3.1), hash(cell + 9.7)) * size * 0.40;
			vec2 in_d = min(at - lo, hi - at);
			float d = min(in_d.x, in_d.y);
			if (strip && h < 0.16) {
				float p = step(0.0, d);
				alb = mix(alb, alb * mix(vec3(1.22, 1.02, 0.92), vec3(0.70, 0.72, 0.78), step(0.08, h)), p);
			} else if (strip && h < 0.16 + patch_amount) {
				d += (vnoise(UV * 5.0) - 0.5) * 0.10;
				float p = smoothstep(0.0, max(px, 0.02), d);
				vec3 b_alb = texture(alt_albedo, UV / alt_tile_m).rgb;
				alb = mix(alb, b_alb * mix(0.42, 0.72, hash(cell + 2.2)) * (0.85 + 0.3 * vnoise(UV * 1.3)), p);
				nrm = mix(nrm, texture(alt_normal, UV / alt_tile_m).rgb, p);
				rough = mix(rough, 0.88, p);
				alb *= 1.0 - 0.6 * thin(abs(d), 0.03, px);
				bricked = 1.0 - p;
			}
		}
		// sand in the joints, weeds where nobody drives
		float green = smoothstep(1.0 - weed_amount - 0.10, 1.0 - weed_amount + 0.10, fbm(UV / 3.7 + 40.0) + 0.12 * vnoise(UV * 2.1)) * (1.0 - 0.85 * track);
		alb = mix(alb, weed_color * (0.55 + 0.9 * vnoise(UV * 13.0)), clamp(joint * 1.5, 0.0, 1.0) * green * bricked);
		float tuft = green * smoothstep(0.80, 0.90, vnoise(UV * 5.3 + 3.0)) * bricked * (1.0 - smoothstep(0.03, 0.10, px));
		alb = mix(alb, weed_color * (0.5 + 1.1 * vnoise(UV * 31.0)), tuft * 0.8);
		if (strip && COLOR.g > 0.4 && !side_band) {
			float edge = half_road - abs(across);
			float w = 0.0;
			if (COLOR.g < 0.6) {
				float s = (fract((along + across * 0.577) / 3.2) - 0.5) * 3.2;
				w = band(s, 0.0, 0.062) * step(0.25, edge) * step(edge, park_m);
			} else {
				float s = (fract(along / 6.4) - 0.5) * 6.4;
				w = max(band(s, 0.0, 0.05) * step(edge, 2.4), band(edge, 2.4, 0.05) * step(abs(s), 0.45));
			}
			float keep = smoothstep(0.38, 0.62, fbm(UV * 1.1 + 6.0) * 0.6 + vnoise(UV * 9.0) * 0.4) * (1.0 - smoothstep(0.2, 0.7, joint));
			brick_paint = w * mix(keep, 0.45, smoothstep(0.02, 0.08, px)) * bricked * 0.85;
			alb = mix(alb, white * (0.75 + 0.4 * alb.r), brick_paint);
		}
	}

	if (alt_mix > 0.0) {  // second texture in patches, so the tiling doesn't repeat
		vec2 a_uv = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * UV / alt_tile_m;
		float w = smoothstep(1.0 - alt_mix - 0.08, 1.0 - alt_mix + 0.08, fbm(UV / 19.0 + 3.1));
		vec3 b_alb = texture(alt_albedo, a_uv).rgb * tint;
		alb = mix(alb, mix(b_alb, vec3(1.0, 0.985, 0.95) * dot(b_alb, vec3(0.3, 0.59, 0.11)) * 1.5, alt_grey), w);
		arm = mix(arm, texture(alt_arm, a_uv).rgb, w);
		nrm = mix(nrm, texture(alt_normal, a_uv).rgb, w);
		rough = arm.g;
	}

	float tar = 0.0;    // D-222 crack sealer and patch rims: black, smooth
	if (strip) {
		if (age_tone > 0.0) {  // stretches paved in different years, with a straight seam between them
			float k = floor(along / 90.0 + hash(vec2(floor(half_road * 7.0), 1.0)));
			float tone = hash(vec2(k, 6.1)) - 0.5;
			alb *= 1.0 + tone * age_tone;
			rough = clamp(rough + tone * 0.12, 0.0, 1.0);
		}
		if (stalls) {  // what dripped out of the engines, year after year in the same spot
			float slot = floor(along / stall_m);
			vec2 at = vec2(across + (hash(vec2(slot, 2.7)) - 0.5) * 2.6, (fract(along / stall_m) - 0.5) * stall_m + (hash(vec2(slot, 5.2)) - 0.5) * 0.5);
			float r = length(at * vec2(0.8, 1.0)) + (vnoise(UV * 3.5) - 0.5) * 0.5;
			float oil = (1.0 - smoothstep(0.15, 0.75, r)) * step(0.35, hash(vec2(slot, 11.3))) * (0.55 + 0.45 * vnoise(UV * 9.0));
			alb *= 1.0 - 0.6 * oil;
			rough = mix(rough, 0.55, oil * 0.6);
		} else if (track_amount > 0.0) {
			float lane = half_road / max(floor(COLOR.g * 4.0 + 0.5), 1.0);
			if (lane > 2.4) {
				float u = mod(abs(across), lane) - min(lane, 3.7) * 0.5;
				float wander = (vnoise(vec2(along * 0.06, 2.0)) - 0.5) * 0.3;
				float q = (abs(u + wander) - 0.8) / 0.3;
				track = exp(-q * q) * track_amount;
				float oil = exp(-pow((u + wander) / 0.35, 2.0)) * (0.3 + 0.7 * vnoise(vec2(along * 0.8, across * 2.0)));
				alb *= 1.0 - 0.3 * track - 0.34 * oil * track_amount;
				rough -= 0.1 * track;
				nrm.xy = mix(nrm.xy, vec2(0.5), 0.35 * track);
			}
		}
		if (patch_amount > 0.0 && brick < 0.5) {  // repaired patches: every one its own size, darker, with a tar rim
			vec2 size = vec2(3.0, 7.0);
			vec2 cell = floor(vec2(across, along) / size);
			vec2 at = fract(vec2(across, along) / size) * size;
			vec2 lo = vec2(0.15) + vec2(hash(cell + 1.9), hash(cell + 7.3)) * size * 0.3;
			vec2 hi = size - vec2(0.15) - vec2(hash(cell + 3.1), hash(cell + 9.7)) * size * 0.3;
			vec2 in_d = min(at - lo, hi - at);
			float d = min(in_d.x, in_d.y) + (vnoise(UV * 6.0) - 0.5) * 0.03;
			float on = step(hash(cell + 5.3), patch_amount);
			float p = smoothstep(0.0, max(px, 0.02), d) * on;
			alb = mix(alb, texture(albedo_tex, UV / 3.1).rgb * tint * mix(0.38, 0.75, hash(cell + 2.2)), p);
			rough = mix(rough, 0.86, p);
			tar = max(tar, thin(abs(d), 0.035, px) * on * step(0.35, hash(cell + 8.8)));
			track *= 1.0 - p;
		}
		if (trench_amount > 0.0) {  // a pipe was laid across the road
			float k = floor(along / 45.0);
			float x0 = (k + 0.3 + 0.4 * hash(vec2(k, 4.2))) * 45.0;
			float d = 0.45 + 0.25 * hash(vec2(k, 9.1)) - abs(along - x0) + (vnoise(UV * 5.0) - 0.5) * 0.04;
			float on = step(hash(vec2(k, 12.7)), trench_amount);
			float p = smoothstep(0.0, max(px, 0.02), d) * on;
			alb = mix(alb, alb * 0.62, p);
			tar = max(tar, thin(abs(d), 0.03, px) * on);
		}
	}

	float crk = 0.0;  // D-148 the crack mask, so the lane paint breaks where the road has cracked
	if (crack_amount > 0.0 && px < 0.12) {  // cracks, some with weeds
		float region = smoothstep(1.0 - crack_amount, 1.0 - crack_amount + 0.05, fbm(UV / 11.0 + 1.7));
		float c = region > 0.0 ? (1.0 - smoothstep(0.005, 0.016 + px * 0.5, crack_dist(UV / 2.2))) * region * (0.4 + 0.6 * vnoise(UV * 1.3)) : 0.0;
		crk = c * (1.0 - smoothstep(0.05, 0.12, px));
	}
	if (line_cracks > 0.0 && strip && px < 0.25) {
		float k = floor(along / 9.0);  // across: frost cracks, every few metres
		float at = (k + 0.25 + 0.5 * hash(vec2(k, 3.7))) * 9.0 + (vnoise(vec2(across * 0.8, k * 7.1)) - 0.5) * 1.3 + (vnoise(vec2(across * 6.0, k * 3.3)) - 0.5) * 0.14;
		float d = abs(along - at);
		float on = step(hash(vec2(k, 8.1)), line_cracks);
		float sealed = step(hash(vec2(k, 15.4)), seal_share);
		float wide = 0.5 + vnoise(vec2(across * 2.3, k)) ;
		tar = max(tar, thin(d, 0.03 * wide, px) * on * sealed);
		crk = max(crk, thin(d, 0.008 * wide, px) * on * (1.0 - sealed));
		for (int i = -1; i <= 1; i++) {  // along: the joints between the lanes the paver laid
			float x0 = float(i) * half_road * 0.5;
			float w = (vnoise(vec2(along * 0.3, x0 + 5.0)) - 0.5) * 0.45 + (vnoise(vec2(along * 2.6, x0 + 8.0)) - 0.5) * 0.08;
			float here = smoothstep(1.0 - line_cracks, 1.05 - line_cracks, vnoise(vec2(along / 17.0, x0 * 3.1 + 2.0)));
			float s2 = step(vnoise(vec2(along / 31.0, x0 + 40.0)), seal_share);
			float dx = abs(across - x0 - w);
			float wd = 0.5 + vnoise(vec2(along * 1.7, x0));
			tar = max(tar, thin(dx, 0.03 * wd, px) * here * s2);
			crk = max(crk, thin(dx, 0.009 * wd, px) * here * (1.0 - s2));
		}
	}
	if (gator_amount > 0.0 && track > 0.15 && px < 0.05) {  // the tracks break up into small pieces
		float region = smoothstep(1.0 - gator_amount, 1.06 - gator_amount, fbm(UV / 7.0 + 31.0)) * smoothstep(0.15, 0.5, track);
		if (region > 0.0) {
			float g = (1.0 - smoothstep(0.03, 0.08 + px * 3.0, crack_dist(UV / 0.24))) * region * (1.0 - smoothstep(0.02, 0.05, px));
			crk = max(crk, g * 0.8);
			alb *= 1.0 - 0.12 * region;
		}
	}
	if (crk > 0.0) {
		alb = mix(alb, alb * 0.22, crk);
		nrm = mix(nrm, vec3(0.5, 0.5, 0.85), crk * 0.6);
		float weeds = crk * step(1.0 - weed_amount, vnoise(UV * 0.6 + 4.4));
		alb = mix(alb, weed_color * (0.65 + 0.7 * vnoise(UV * 11.0)), weeds);
		rough = mix(rough, 0.95, crk);
	}
	if (tar > 0.0) {
		alb = mix(alb, vec3(0.018, 0.018, 0.02) * (0.7 + 0.8 * vnoise(UV * 8.0)), tar * 0.93);
		rough = mix(rough, 0.6, tar);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), tar * 0.8);
	}

	if (pothole_amount > 0.0) {  // potholes: gravel showing through, a dark broken rim
		vec2 pc = floor(UV / 7.0);
		vec2 centre = (pc + 0.2 + 0.6 * vec2(hash(pc + 2.1), hash(pc + 8.7))) * 7.0;
		float r = 0.35 + 0.5 * hash(pc + 4.4);
		float d = length(UV - centre) / r + (vnoise(UV * 3.0) - 0.5) * 0.5;
		float on = step(hash(pc + 11.9), pothole_amount);
		float hole = (1.0 - smoothstep(0.85, 1.0, d)) * on;
		sink = hole;
		float rim = (smoothstep(0.75, 1.0, d) - smoothstep(1.0, 1.25, d)) * on;
		vec2 e_uv = UV / edge_tile_m;
		alb = mix(alb, texture(edge_albedo, e_uv).rgb * 0.55, hole);
		nrm = mix(nrm, texture(edge_normal, e_uv).rgb, hole);
		rough = mix(rough, 0.95, hole);
		alb *= 1.0 - 0.45 * rim;
	}

	if (edge_break_m > 0.0 && strip) {  // the asphalt has crumbled away at its edge: gravel, and a dark broken rim
		float bite = edge_break_m * pow(fbm(vec2(along * 0.45, across > 0.0 ? 13.0 : 29.0)) * 1.5, 3.0) + (vnoise(UV * 7.0) - 0.5) * 0.07;
		float d = half_road - abs(across) - bite;
		float gone = 1.0 - smoothstep(0.0, max(px, 0.02), d);
		vec2 e_uv = UV / edge_tile_m;
		alb = mix(alb, texture(edge_albedo, e_uv).rgb * 0.8, gone);
		nrm = mix(nrm, texture(edge_normal, e_uv).rgb, gone);
		rough = mix(rough, 0.95, gone);
		alb *= 1.0 - 0.5 * thin(abs(d), 0.02, px);
	}

	float dirt = 0.0;  // dirt drifted in from the edges and in scattered patches
	if (edge_dirt_m > 0.0 && COLOR.a > 0.5) {
		float half_w = COLOR.b * 16.0;
		float reach = edge_dirt_m * (0.4 + 1.2 * fbm(vec2(along * 0.25, across > 0.0 ? 3.0 : 9.0)));
		dirt = smoothstep(half_w - reach, half_w - reach * 0.2, abs(across));
	}
	if (drift_amount > 0.0) {
		dirt = max(dirt, smoothstep(1.0 - drift_amount - 0.05, 1.0 - drift_amount + 0.05, fbm(UV / 6.0 + 21.0)));
	}

	float paint = 0.0;
	vec3 paint_col = white;
	if (COLOR.a > 0.5) {
		if (COLOR.r > 0.75) {
			paint = max(band(across, -0.12, 0.05), band(across, 0.12, 0.05));
			paint_col = yellow;
		} else if (COLOR.r > 0.25) {
			paint = band(across, 0.0, 0.06) * step(fract(along / 12.0), 0.25);
			paint_col = yellow;
		}
		float lanes = brick > 0.5 ? 0.0 : floor(COLOR.g * 4.0 + 0.5);
		if (lanes > 1.0) {
			float lane_w = COLOR.b * 16.0 / lanes;
			float side = abs(across) / lane_w;
			float k = floor(side + 0.5);
			if (k >= 1.0 && k < lanes) {
				float w = band(abs(across), k * lane_w, 0.06) * step(fract(along / 12.0), 0.25);
				if (w > paint) {
					paint = w;
					paint_col = white;
				}
			}
		}
		if (stalls) {  // D-227
			float to_line = abs(fract(along / stall_m + 0.5) - 0.5) * stall_m;
			paint = thin(to_line, 0.05, px) * step(abs(across), 2.38);
			paint = max(paint, thin(abs(across - 2.36), 0.045, px) * step(0.5, hash(vec2(floor(along / 60.0), 4.4))));
			if (COLOR.r > 0.175) {  // kept for wheelchairs: blue
				paint_col = vec3(0.10, 0.22, 0.46);
				paint = max(paint, thin(abs(fract((across + along) / 0.9) - 0.5) * 0.9, 0.05, px) * step(0.5, fract(along / (stall_m * 2.0))) * step(abs(across), 2.36) * 0.9);
			}
		}
		if (line_cracks > 0.0 && COLOR.r > 0.75 && half_road > 4.0) {  // D-222 white line along the edge of main roads
			float e = band(abs(across), half_road - 0.45, 0.06);
			if (e > paint) {
				paint = e;
				paint_col = white;
			}
		}
		float whole = paint;
		float wear = texture(albedo_tex, uv * 0.37 + 0.21).r;
		paint *= (1.0 - crk) * mix(1.0, step(0.32, vnoise(UV * 7.0)), paint_chips);  // D-148 cracked, chipped
		paint *= smoothstep(line_wear - 0.08, line_wear + 0.08, wear) * (1.0 - 0.5 * track) * (1.0 - tar);
		paint = max(paint, whole * 0.16 * step(0.001, track_amount) * (1.0 - tar));  // D-222 the ghost it leaves
	}
	alb = mix(alb, paint_col * (0.7 + 0.3 * alb.r), paint);
	rough = mix(rough, 0.6, paint);
	nrm = mix(nrm, vec3(0.5, 0.5, 1.0), paint);

	if (dirt > 0.0) {  // over the paint: drifted dirt covers lines too
		vec2 e_uv = UV / edge_tile_m;
		vec3 e_alb = texture(edge_albedo, e_uv).rgb;
		float w = clamp(dirt + (dot(e_alb, vec3(0.33)) - 0.5) * 0.3, 0.0, 1.0);
		alb = mix(alb, e_alb * 0.72, w * 0.9);
		nrm = mix(nrm, texture(edge_normal, e_uv).rgb, w);
		rough = mix(rough, texture(edge_arm, e_uv).g, w);
	}

	vec3 grain = detail_grain(UV, length(VERTEX), 1.0);  // D-141
	alb *= grain.x;
	nrm.xy += grain.yz;
	if (wetness > 0.001) {  // D-136
		alb *= mix(1.0, 0.58, wetness);
		rough = mix(rough, 0.1 + rough * 0.2, wetness);
		if (wet_quality > 0.5 && puddles > 0.001) {
			float half_w = max(COLOR.b * 16.0, 0.5);
			float pn = fbm(UV / 4.5 + 13.0) + smoothstep(0.5, 1.0, abs(across) / half_w) * 0.18 + sink * 0.6;
			float t = 1.0 - puddles * 0.48;
			float pud = smoothstep(t, t + 0.04, pn);
			alb = mix(alb, alb * 0.28, pud);
			rough = mix(rough, 0.02, pud);
			nrm = mix(nrm, vec3(0.5, 0.5, 1.0), pud);
			nrm.xy += rain_rings(UV, TIME, length(VERTEX), wet_quality).xy * 0.3 * pud;  // D-142
			if (acid > 0.0) {  // D-224
				float froth = smoothstep(0.55, 0.8, vnoise(UV * 9.0 + TIME * 0.12) * 0.6 + vnoise(UV * 27.0 - TIME * 0.1) * 0.4) * (1.0 - smoothstep(t + 0.05, t + 0.13, pn));
				vec3 sick = mix(vec3(0.085, 0.098, 0.018), vec3(0.26, 0.27, 0.13), froth);
				float film = pud * acid;  // a scum on the water: it hides the mirror, so the puddle is green from afar and by day too
				alb = mix(alb, sick, film * 0.65);
				rough = mix(rough, 0.34 + froth * 0.3, film);
				SPECULAR = mix(0.5, 0.22, film);
				EMISSION = vec3(0.012, 0.018, 0.002) * film;
			}
		}
	}

	if (snow > 0.0) {  // D-161 snow: drifts thicker toward the edges, thinner (worn) in the middle of the lanes
		float edge = COLOR.b > 0.0 ? smoothstep(0.3, 1.0, abs(across) / max(COLOR.b * 16.0, 0.5)) : 0.5;
		float sc = season_snow_cover(1.0, fbm(UV / 5.0 + 23.0) * 0.4 + fbm(UV * 1.3) * 0.2 + fbm(UV * 6.1) * 0.14 + edge * 0.45) * (0.55 + edge * 0.45);
		alb = mix(alb, snow_color * 0.95, sc);
		rough = mix(rough, 0.7, sc);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), sc * 0.7);
	}
	if (freeze > 0.0 && wet_quality > 0.5) {  // frozen puddles in the low spots
		float half_w2 = max(COLOR.b * 16.0, 0.5);
		float pn2 = fbm(UV / 4.5 + 13.0) + smoothstep(0.5, 1.0, abs(across) / half_w2) * 0.18 + sink * 0.6;
		float ice = smoothstep(0.78, 0.82, pn2) * freeze;
		alb = mix(alb, vec3(0.55, 0.6, 0.64), ice * 0.7);
		rough = mix(rough, 0.06, ice);
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	AO = arm.r;
	NORMAL_MAP = nrm;
}
