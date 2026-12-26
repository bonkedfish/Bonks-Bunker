// BuildingWall - walls of generated buildings (D-041 phase 1; D-218 real siding, brick and block, painted streets).
// Photo texture (albedo / normal / ARM) tiled in metres, and on top of it, by "kind": lap siding, board and batten or shingles with
// laps, shadow lines, joints and flaking paint; brick with raked mortar; stucco, block or panel walls. A foundation band,
// a brick skirt on some houses, another cladding in the gable. Everything in metres from UV, no extra textures.
// Mesh contract (written by tools/map_import/build_cells.gd):
//   UV   = (metres along the building outline, metres above the wall base; the base is 0.3 m under the lowest ground)
//   UV2  = (length of this wall edge in metres, metres along this edge); UV2.x = 0 means "no windows here"
//   COLOR.r = wall height / 64 m (0 = a gable triangle), COLOR.g = the building's look number / 255 (HouseStyle: paint
//   number 0-15 + 16 x style 0-15), COLOR.b = 1 on burned buildings (soot, D-118)
//   COLOR.a < 1 (D-196, LiDAR-measured buildings): this building's storey height = COLOR.a * 8 m (else floor_h)
// Windows: houses and shops carry real frames and glass (house_windows.gd, in the Trim mesh, drawn to detail_visible_m). This
// shader draws a window grid at the same places only on measured buildings, and on the others from far_windows_m on.
// Weathering kept from D-118 / D-136 / D-158: damp foot, streaks, stains under sills, dark under the eaves, moss low down and on
// the shady side, sun-bleached paint on the sunny side (sun_side, set from atmosphere.json), cracks, wetness, fine grain up close.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/detail.gdshaderinc"
#include "res://shaders/house_common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 2.5;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_variation = 0.2;
uniform int kind = 0;                 // 0 photo as it is, 1 painted siding, 2 brick, 3 masonry (stucco / block / panels)
uniform float recolor = 0.0;          // 0 = photo colours, 1 = the building's paint (the photo keeps its shading)
uniform vec3 paints[16] : source_color;
uniform vec3 wood_color : source_color = vec3(0.42, 0.37, 0.31);   // bare weathered wood where paint flaked off
uniform vec3 base_color : source_color = vec3(0.45, 0.43, 0.4);    // foundation
uniform vec3 skirt_color : source_color = vec3(0.4, 0.22, 0.16);   // brick skirt
uniform float foundation_m = 0.58;    // top of the foundation above the wall base
uniform float peel = 0.5;             // how much paint is gone, 0..1
uniform bool windows = true;
uniform float far_windows_m = 190.0;  // beyond this the shader draws the windows of houses too (their real ones end at 220 m)
uniform float win_spacing = 3.2;
uniform float floor_h = 3.0;
uniform float win_w = 1.1;
uniform float win_h = 1.3;
uniform float sill = 1.2;
uniform float broken_fraction = 0.2;
uniform float damp_m = 0.9;
uniform float damp = 0.45;
uniform float streaks = 0.35;
uniform float eave_dark = 0.3;
uniform float moss_chance = 0.35;
uniform float moss_m = 0.6;
uniform vec3 moss_color : source_color = vec3(0.2, 0.26, 0.12);
uniform vec3 soot_color : source_color = vec3(0.03, 0.028, 0.025);
uniform float crack_amount = 0.3;
uniform float stains = 0.45;
uniform float grime = 0.5;
uniform float grime_m = 0.45;
uniform vec3 grime_color : source_color = vec3(0.2, 0.16, 0.12);
uniform vec3 stain_color : source_color = vec3(0.22, 0.17, 0.12);
global uniform float wetness;
uniform vec3 sun_side = vec3(0.0, 0.0, 1.0);
uniform float sun_bleach = 0.6;
uniform float north_moss = 0.85;
uniform float north_moss_m = 2.2;
uniform float north_streaks = 0.55;

varying vec3 world_n;
varying vec3 world_p;

void vertex() {
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Distance to the nearest crack (warped Voronoi cell edges), D-136.
float crack_dist(vec2 p) {
	p += vec2(hc_noise(p * 1.7), hc_noise(p * 1.7 + 9.2)) * 0.6;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + vec2(hc_hash(i + g), hc_hash(i + g + 17.0)) - f);
			f2 = d < f1 ? f1 : min(f2, d);
			f1 = min(f1, d);
		}
	}
	return f2 - f1;
}

// Bricks or blocks of size s: x = brick 0..1 / mortar, yz = normal tilt at the joints, w = number per brick.
vec4 masonry(vec2 p, vec2 s, float joint, float px) {
	float row = floor(p.y / s.y);
	p.x += fract(row * 0.5) * s.x;
	vec2 c = vec2(floor(p.x / s.x), row);
	vec2 f = (p / s - c) * s;
	vec2 e = min(f, s - f);
	float seen = clamp(1.6 - px / (joint * 1.5), 0.0, 1.0);
	float m = mix(1.0 - joint * 2.0 / s.y, smoothstep(joint * 0.6, joint * 1.3 + px, min(e.x, e.y)), seen);
	vec2 tilt = vec2(f.x < s.x * 0.5 ? -1.0 : 1.0, f.y < s.y * 0.5 ? -1.0 : 1.0) * (1.0 - smoothstep(joint * 0.5, joint * 2.0 + px, e)) * seen;
	return vec4(m, tilt, hc_hash(c));
}

void fragment() {
	vec2 uv = vec2(UV.x, -UV.y) / tile_m;
	vec3 photo = texture(albedo_tex, uv).rgb;
	vec3 arm = texture(arm_tex, uv).rgb;
	vec3 nrm = texture(normal_tex, uv).rgb;
	int number = int(COLOR.g * 255.0 + 0.5);
	vec3 paint = paints[number & 15];
	int style = number >> 4;
	float rnd = COLOR.g;
	float rnd2 = hc_hash(vec2(rnd * 91.0, 3.7));
	float rough = arm.g;
	float ao = arm.r;
	float metal = 0.0;
	float spec = 0.5;
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float dist = length(VERTEX);
	float wall_h = COLOR.r * 64.0;
	bool gable = wall_h < 0.01;
	float fh = COLOR.a < 0.999 ? COLOR.a * 8.0 : floor_h;
	float sl = COLOR.a < 0.999 ? min(sill, fh * 0.32) : sill;
	float nz = hc_noise(UV * vec2(1.3, 0.8) + rnd * 19.0) * 0.6 + hc_noise(UV * 4.0) * 0.4;
	float lum = dot(photo, vec3(0.299, 0.587, 0.114));
	vec3 wn = normalize(world_n);
	float south = clamp(dot(wn, sun_side), 0.0, 1.0);
	float north = clamp(-dot(wn, sun_side), 0.0, 1.0);
	vec2 tilt = vec2(0.0);
	float shade = 1.0;  // drawn shadow lines and joints
	vec3 alb = photo;
	if (kind == 1) {
		int clad = style & 3;            // 0 clapboard, 1 wide laps, 2 board and batten, 3 shingles
		if (gable && (style & 8) != 0) {
			clad = clad == 3 ? 2 : 3;    // the gable in another cladding
		}
		float one = 0.0;                 // number per board
		if (clad == 2) {
			float w = 0.41;
			float f = fract(UV.x / w) * w;
			one = hc_hash(vec2(floor(UV.x / w), rnd * 7.0));
			float near = clamp(1.5 - px / 0.03, 0.0, 1.0);
			float batten = 1.0 - smoothstep(0.028, 0.030 + px, abs(f - w * 0.5));
			float beside = smoothstep(0.075, 0.03, abs(f - w * 0.5)) * (1.0 - batten);
			shade *= 1.0 - 0.55 * beside * near;
			tilt.x = sign(f - w * 0.5) * smoothstep(0.018, 0.03, abs(f - w * 0.5)) * batten * near * 0.7;
		} else {
			float lap = clad == 0 ? 0.125 : (clad == 1 ? 0.21 : 0.19);
			float row = floor(UV.y / lap);
			float f = fract(UV.y / lap);
			float near = clamp(1.6 - px / (lap * 0.35), 0.0, 1.0);
			float board = clad == 3 ? 0.17 + 0.06 * hc_hash(vec2(row, rnd * 5.0)) : 3.66;
			float bx = UV.x / board + hc_hash(vec2(row, rnd * 23.0)) * 7.0;
			one = hc_hash(vec2(floor(bx), row + rnd * 51.0));
			float butt = min(fract(bx), 1.0 - fract(bx)) * board;
			float drop = clad == 3 ? (one - 0.5) * 0.12 : 0.0;        // shingles end at different heights
			shade *= mix(1.0, mix(0.34, 1.0, smoothstep(0.0, 0.13 + px / lap, 1.0 - f - max(drop, 0.0))), near);  // the shadow under the next board's lip
			shade *= mix(1.0, 1.0 + 0.16 * smoothstep(0.14, 0.02, f), near);                    // light on the lip
			shade *= 1.0 - (clad == 3 ? 0.6 : 0.4) * hc_line(butt, clad == 3 ? 0.006 : 0.003, px);
			tilt.y = near * (0.10 - 0.55 * smoothstep(0.10, 0.0, f));                           // boards lean out, their edge looks down
			tilt.x = clad == 3 ? (one - 0.5) * 0.12 * near : 0.0;
		}
		float bare = smoothstep(-0.01, 0.16, photo.r - photo.b);          // the photo's own flaked patches
		float where = hc_noise(UV * vec2(0.7, 1.1) + rnd * 43.0) * 0.65 + one * 0.35;
		float worn = peel * (0.35 + rnd2 * 0.9) + south * 0.12 + 0.22 * (1.0 - smoothstep(0.4, 1.5, UV.y));
		float off = bare * smoothstep(1.0 - worn, 1.12 - worn * 0.9, where + 0.12);
		off = max(off, smoothstep(0.985, 0.99, one) * 0.85 * step(0.45, rnd2));   // a board that lost all its paint
		vec3 coat = paint * (0.86 + 0.28 * lum / 0.25 * 0.5) * (0.9 + 0.17 * one);
		coat = mix(coat, coat * vec3(0.80, 0.76, 0.68), nz * 0.5);                // years of dust in the paint
		vec3 wood = wood_color * (0.55 + lum * 2.0) * (0.8 + 0.4 * one);
		alb = mix(coat, wood, off);
		rough = mix(0.62, 0.95, max(off, nz * 0.7));
		nrm.xy = mix(vec2(0.5), nrm.xy, 0.35 + 0.65 * off);
	} else if (kind == 2) {
		float mortar = smoothstep(0.02, 0.14, photo.r - photo.b);                 // 1 brick, 0 mortar
		vec3 tinted = paint * (0.45 + lum * 2.6);
		vec3 joint_c = vec3(0.30, 0.28, 0.25) * (0.55 + lum * 1.8);
		alb = mix(photo * vec3(0.92, 0.9, 0.92), mix(joint_c, tinted, mortar), recolor);
		shade *= mix(0.72, 1.0, mortar);
		nrm.xy = (nrm.xy - 0.5) * 1.5 + 0.5;
		rough = 0.9;
		float salt = smoothstep(0.6, 0.8, hc_noise(UV * vec2(0.6, 0.9) + rnd * 77.0)) * smoothstep(3.0, 0.4, UV.y);
		alb = mix(alb, vec3(0.55, 0.52, 0.47), salt * 0.3);                       // white salts low down
		if ((style & 12) == 4) {                                                   // whitewashed once, worn back to the brick
			float left = smoothstep(0.42, 0.58, hc_noise(UV * vec2(0.9, 1.6) + rnd * 11.0) * 0.6 + hc_noise(UV * 7.0) * 0.25 + lum * 0.5);
			alb = mix(alb, vec3(0.62, 0.59, 0.52) * (0.6 + lum), left * 0.85);
		}
	} else if (kind == 3) {
		int build = style & 3;           // 0 stucco, 1 painted block, 2 scored panels, 3 bare block
		vec3 coat = mix(photo * tint, paint * (0.6 + lum * 1.3), build == 3 ? 0.35 : recolor);
		if (build == 1 || build == 3) {
			vec4 m = masonry(UV, vec2(0.41, 0.205), 0.007, px);
			coat *= mix(0.8, 1.0, m.x) * (0.93 + 0.12 * m.w);
			tilt += m.yz * 0.35;
		} else if (build == 2) {
			vec2 c = abs(fract(UV / vec2(2.4, 1.5) + vec2(0.5)) - 0.5) * vec2(2.4, 1.5);
			shade *= 1.0 - 0.55 * hc_line(min(c.x, c.y), 0.012, px);
		} else {
			tilt += (vec2(hc_noise(UV * 38.0), hc_noise(UV * 38.0 + 7.0)) - 0.5) * 0.3 * clamp(1.0 - px * 25.0, 0.0, 1.0);
		}
		float flake = smoothstep(0.66, 0.7, hc_noise(UV * vec2(0.9, 1.2) + rnd * 29.0) * 0.7 + hc_noise(UV * 6.0) * 0.3 + 0.12 * (1.0 - smoothstep(0.4, 1.4, UV.y)));
		alb = mix(coat, vec3(0.36, 0.33, 0.29) * (0.6 + lum), flake * 0.9);
		tilt.y -= flake * (1.0 - flake) * 1.5;
		rough = 0.92;
		nrm.xy = (nrm.xy - 0.5) * 0.8 + 0.5;
	} else {
		alb *= tint * (1.0 - tint_variation * 0.5 + tint_variation * rnd);
	}
	// foundation and brick skirt
	if (kind == 1 || kind == 2) {
		float skirt = kind == 1 && !gable && wall_h > 0.0 && (style & 4) != 0 && (style & 3) != 2 ? 1.22 : 0.0;
		float top = max(foundation_m, skirt);
		if (!gable && UV2.x + wall_h > 0.7 && UV.y < top) {
			bool brick = skirt > 0.0 && UV.y > foundation_m - 0.1;
			vec4 m = masonry(UV, brick ? vec2(0.215, 0.075) : vec2(0.41, 0.205), brick ? 0.005 : 0.006, px);
			vec3 c = brick ? skirt_color * (0.6 + 0.7 * m.w) : base_color * (0.85 + 0.25 * m.w);
			alb = mix(c * (0.8 + nz * 0.35), mix(vec3(0.34, 0.32, 0.29), c, m.x), brick ? 1.0 : 0.6);
			nrm = vec3(0.5, 0.5, 1.0);
			tilt = m.yz * 0.4;
			shade = mix(0.75, 1.0, m.x) * mix(0.45, 1.0, smoothstep(0.0, 0.09, top - UV.y));
			rough = 0.95;
			ao = 1.0;
		}
	}
	alb *= shade;
	// weathering
	float brk = detail_quality > 0.5 ? nz : 0.55;
	float base_d = 1.0 - smoothstep(0.0, damp_m * (0.6 + nz * 0.8), UV.y - 0.3);
	float streak = hc_noise(vec2(UV.x * 5.0, UV.y * 0.15)) * smoothstep(0.0, 2.0, UV.y);
	float top_d = gable ? 0.0 : smoothstep(wall_h - 0.9, wall_h, UV.y) * (UV2.x > 0.0 ? 1.0 : 0.0);
	alb *= 1.0 - damp * 0.7 * base_d - streaks * 0.6 * streak * streak - eave_dark * top_d;
	if (rnd2 < moss_chance) {
		float moss = (1.0 - smoothstep(0.0, moss_m * (0.4 + nz), UV.y - 0.3)) * smoothstep(0.45, 0.7, nz);
		alb = mix(alb, moss_color * (0.7 + nz * 0.5), moss * 0.85);
		rough = mix(rough, 1.0, moss);
	}
	float lum_b = dot(alb, vec3(0.299, 0.587, 0.114));
	alb = mix(alb, mix(vec3(lum_b), alb, 0.62) * 1.12 + 0.015, sun_bleach * south * (0.45 + brk * 0.5));
	float nmoss = north * (1.0 - smoothstep(0.0, north_moss_m * (0.3 + brk * 0.7), UV.y - 0.3)) * smoothstep(0.35, 0.7, brk);
	alb = mix(alb, moss_color * (0.6 + nz * 0.5), nmoss * north_moss * 0.7);
	float nst = north * smoothstep(0.45, 0.8, hc_noise(vec2(UV.x * 5.0, UV.y * 0.08) + 5.0)) * (1.0 - smoothstep(0.0, 2.6, wall_h - UV.y));
	alb *= 1.0 - north_streaks * 0.6 * nst * (gable ? 0.0 : 1.0);
	float splash = (1.0 - smoothstep(0.0, grime_m * (0.5 + nz), UV.y - 0.25)) * grime;
	alb = mix(alb, grime_color * (0.7 + nz * 0.6), splash);
	if (crack_amount > 0.0 && kind != 1 && dist < 45.0) {
		float region = step(1.0 - crack_amount * (0.6 + rnd2 * 0.8), hc_noise(UV * 0.18 + rnd * 31.0));
		if (region > 0.0) {
			float c = (1.0 - smoothstep(0.004, 0.014, crack_dist(UV * vec2(1.6, 1.2) + rnd * 13.0)))
				* smoothstep(0.35, 0.65, hc_noise(UV * 2.3 + rnd * 5.0));
			alb *= 1.0 - 0.4 * c;
		}
	}
	bool grid = windows && UV2.x > 0.0;
	float n = floor(UV2.x / win_spacing);
	float lu = UV2.y - (UV2.x - n * win_spacing) * 0.5;
	grid = grid && n >= 1.0 && lu > 0.0 && lu < n * win_spacing;
	float col = floor(lu / win_spacing);
	float cu = lu - col * win_spacing - win_spacing * 0.5;
	float fl = floor(UV.y / fh);
	float cv = UV.y - fl * fh - sl;
	if (grid && stains > 0.0 && cv < 0.0 && cv > -1.6) {  // dirty water below the sills
		float below = -cv;
		float width = win_w * 0.55 * (1.0 - below / 2.2);
		float s = (1.0 - smoothstep(width * 0.6, width, abs(cu))) * (1.0 - below / 1.6) * (0.3 + 0.7 * hc_noise(vec2(cu * 9.0, below * 1.5 + rnd * 7.0)));
		alb = mix(alb, stain_color * (0.6 + nz * 0.5), s * stains * 0.8);
	}
	vec3 grain = detail_grain(UV, dist, 0.8);  // D-141
	alb *= grain.x;
	nrm.xy += grain.yz + tilt * 0.5;
	alb *= mix(1.0, 0.78, wetness);
	rough = mix(rough, rough * 0.7, wetness);
	float burned = COLOR.b;
	if (burned > 0.5) {
		float soot = clamp(0.5 + nz * 0.6 - smoothstep(wall_h * 0.4, wall_h * 1.3, UV.y) * 0.2, 0.0, 0.94);
		alb = mix(alb, soot_color, soot);
		rough = 1.0;
	}
	if (grid && (COLOR.a < 0.999 || dist > far_windows_m) && (fl + 1.0) * fh <= wall_h + 0.4) {
		float wh = win_h * max(fh / floor_h, 0.8);
		vec2 hs = vec2(win_w, wh) * 0.5;
		vec2 p = vec2(cu, cv - wh * 0.5);
		vec2 edge = abs(p) - hs;
		float outside = max(edge.x, edge.y);
		if (outside < 0.0) {
			vec3 view = normalize(CAMERA_POSITION_WORLD - world_p);
			vec3 right = cross(wn, vec3(0.0, 1.0, 0.0));
			float seed = hc_hash(vec2(col + rnd * 97.0, fl + UV2.x * 0.37));
			int state = seed < broken_fraction * 0.5 ? 3 : (seed < 0.35 ? 2 : (seed < 0.5 ? 1 : 0));
			WindowLook w = window_look(p, hs, -vec2(dot(view, right), view.y) / max(dot(view, wn), 0.15), state, 3, fract(seed * 17.0),
				burned > 0.5 ? vec3(0.06) : vec3(0.36, 0.34, 0.31));
			alb = w.albedo;
			rough = w.rough;
			metal = w.metal;
			spec = w.spec;
			nrm = vec3(0.5, 0.5, 1.0);
			ao = 1.0;
		} else if (outside < 0.09 && COLOR.a < 0.999) {  // stone surround
			alb = vec3(0.42, 0.40, 0.36) * (0.75 + nz * 0.4);
			shade = 1.0;
		}
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	AO = ao;
	NORMAL_MAP = nrm;
}
