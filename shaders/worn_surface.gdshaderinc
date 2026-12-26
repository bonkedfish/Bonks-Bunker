// Worn surface (D-218): the one shader of the worn-material library. A tiling texture set (albedo / normal / arm = height, roughness, metal) laid flat on every
// face by its place in the landmark (so no UVs are needed and neighbours line up), tinted by the landmark's own colour, with wear on top: rounded and rubbed
// edges, scuffs at shoe height, peeling paint, rust, drips, water rings, cracks, dirt in the joints and at the foot of walls, dust on tops.
// Each amount 0 = none, 1 = plenty; `wear` scales them all. Vertex data from LandmarkKit: UV = metres in the quad, UV2 = the quad's size (0 = unknown: no edges),
// COLOR.r = a number per piece, COLOR.a = 1 for boxes, TANGENT = direction of UV.x. Made by scripts/visual/worn_materials.gd from data/art/worn_materials.json.
#include "res://shaders/worn_common.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 base = vec3(1.0);          // linear: colour / the set's mean (or a plain tint)
uniform vec3 base_b = vec3(1.0);        // second colour of a checkerboard
uniform float checker_m = 0.0;          // side of its squares, 0 = none
uniform float checker_turn = 0.0;       // 1 = squares on their points
uniform float dado = 0.0;               // height up to which a wall is painted in base_b, with a stripe on top
uniform vec2 tile_m = vec2(1.0);
uniform float relief = 1.0;
uniform float rough_mul = 1.0;
uniform float metal = 0.0;
uniform float use_metal_tex = 0.0;
uniform float grain = 0.0;              // 1 = on pieces under 3.2 m the texture runs along the longer side, shifted per piece
uniform float fit = 0.0;                // > 0 = width of one module (a locker door): whole modules across, the texture's height = the face's height
uniform float mono = 0.0;               // 1 = only the light and dark of the picture (painted brick)
uniform float tone = 0.0;               // brightness differs from piece to piece
uniform float edge = 0.0;               // rounded, rubbed edges of boxes
uniform float scuff = 0.0;
uniform float scratch = 0.0;
uniform float peel = 0.0;
uniform vec3 under = vec3(0.30, 0.25, 0.19);  // linear: what shows under peeled paint and on rubbed edges
uniform float rust = 0.0;
uniform float drips = 0.0;
uniform float rings = 0.0;
uniform float cracks = 0.0;
uniform float grime = 0.0;
uniform float dust = 0.0;
uniform float trod = 0.0;               // floors: big worn, dull patches
uniform vec2 shift = vec2(0.0);          // breaks the tiling: patches of the surface show the picture moved by multiples of this (metres; a block, a board, 0 = not that way)
uniform float broad = 0.25;             // soft light and dark over many metres

// The picture moved by one of eight amounts, chosen by a soft noise, with a narrow blend where they meet (after Inigo Quilez).
void untile(vec2 meters, float noise, out vec2 a, out vec2 b, out float k) {
	float l = noise * 9.0; float i = floor(l); k = smoothstep(0.30, 0.70, l - i);
	vec2 ha = floor(fract(sin(vec2(i * 3.17 + 1.0, i * 7.31 + 2.0)) * 43.758) * 23.0); vec2 hb = floor(fract(sin(vec2(i * 3.17 + 4.17, i * 7.31 + 9.31)) * 43.758) * 23.0);
	a = meters + ha * shift / tile_m; b = meters + hb * shift / tile_m;
}

void fragment() {
	vec3 n0 = normalize(facing); vec3 ns = normalize(nrm);
	vec3 t; vec3 b; vec2 p; face_frame(n0, t, b, p);         // metres on the face, y down
	vec2 q = p / tile_m; vec3 qt = t; vec3 qb = b;
	bool known = UV2.x > 0.004; float seed = COLOR.r;
#ifdef WORN_TINT  // D-218 S: vertex colour = tint, alpha 0.5..1 = a piece's number (0 = no edges)
	seed = clamp(COLOR.a * 2.0 - 1.0, 0.0, 1.0); vec3 piece_tint = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
#endif
	vec3 e1 = normalize(tan_dir.xyz + vec3(1e-6)); vec3 e2 = cross(n0, e1) * (tan_dir.w < 0.0 ? -1.0 : 1.0);
	if (grain > 0.5 && known && COLOR.a > 0.5 && max(UV2.x, UV2.y) < 3.2) {
		bool along = UV2.x >= UV2.y; vec2 g = along ? UV : UV.yx;
		q = (g + vec2(seed * 7.31, floor(seed * 13.0) * 0.37 + seed)) / tile_m; qt = along ? e1 : e2; qb = -(along ? e2 : e1);
	} else if (fit > 0.0 && known) {
		vec2 s = pane_at(UV, UV2, e1, e2, t, b); vec2 full = pane_size(UV2, e1, b);
		q = vec2(s.x / full.x * max(1.0, round(full.x / fit)) * fit / tile_m.x, 1.0 - s.y / full.y);
	}
	vec4 m = texture(mask, p / 2.3); vec4 big = texture(mask, p.yx / 9.1 + 0.37); float huge = texture(mask, p / 23.0 + 0.11).g;
	vec3 tex; vec3 arm; vec2 nm;
	if (shift.x + shift.y > 0.0 && !(grain > 0.5 && known && COLOR.a > 0.5 && max(UV2.x, UV2.y) < 3.2)) {
		vec2 qa; vec2 qb2; float k; vec2 dx = dFdx(q); vec2 dy = dFdy(q); untile(q, big.g * 0.45 + huge * 0.55, qa, qb2, k);
		tex = mix(textureGrad(albedo_tex, qa, dx, dy).rgb, textureGrad(albedo_tex, qb2, dx, dy).rgb, k);
		arm = mix(textureGrad(arm_tex, qa, dx, dy).rgb, textureGrad(arm_tex, qb2, dx, dy).rgb, k);
		nm = mix(textureGrad(normal_tex, qa, dx, dy).xy, textureGrad(normal_tex, qb2, dx, dy).xy, k);
	} else { tex = texture(albedo_tex, q).rgb; arm = texture(arm_tex, q).rgb; nm = texture(normal_tex, q).xy; }
	nm = (nm * 2.0 - 1.0) * relief;
	tex = mix(tex, vec3(dot(tex, vec3(0.2126, 0.7152, 0.0722))), mono);
	float up = smoothstep(0.7, 0.95, n0.y); float down = smoothstep(0.7, 0.95, -n0.y); float side = 1.0 - max(up, down);
	float h = above_floor(at.y);
	vec3 c = tex * base;
	if (checker_m > 0.0) {
		vec2 k = p / checker_m; if (checker_turn > 0.5) { k = vec2(k.x + k.y, k.x - k.y) * 0.70711; }
		vec2 w = fwidth(k) + 1e-4; vec2 i = 2.0 * (abs(fract((k - 0.5 * w) * 0.5) - 0.5) - abs(fract((k + 0.5 * w) * 0.5) - 0.5)) / w;
		c = mix(tex * base_b, c, 0.5 - 0.5 * i.x * i.y);
	}
	if (dado > 0.0) { float w = fwidth(h) + 0.002; c = mix(c, tex * base_b, side * smoothstep(dado + w, dado - w, h)); c = mix(c, tex * base_b * 0.45, side * smoothstep(0.022 + w, 0.022 - w, abs(h - dado - 0.035))); }
#ifdef WORN_TINT
	c *= piece_tint;
#endif
	c *= (1.0 + tone * (seed - 0.5) * 0.7) * (1.0 + broad * ((huge - 0.5) * 2.2 + (big.g - 0.5) * 1.1));
	float ro = arm.g * rough_mul; float me = mix(metal, arm.b, use_metal_tex); float ao = mix(1.0, 0.45 + 0.55 * arm.r, min(relief, 1.0));
	vec3 bend = vec3(0.0);
	float near_edge = 0.0;
	// peeling paint: a second layer with a rim
	if (peel > 0.0) {
		float low = smoothstep(0.9, 0.0, h) * 0.10 * side;
		float f = m.g * 0.55 + big.g * 0.45 + 0.10 * (m.a - 0.2) + low + (arm.r - 0.6) * 0.10;
		float cut = 0.755 - 0.18 * peel * wear; float k = smoothstep(cut, cut + 0.012, f); float rim = smoothstep(cut - 0.03, cut, f) * (1.0 - k);
		c = mix(c, under * (0.75 + 0.5 * m.g), k); c *= 1.0 - 0.18 * rim * k + 0.10 * rim; ro = mix(ro, 0.92, k); me *= 1.0 - k; nm = mix(nm, nm * 1.5 + (m.ga - 0.5) * 0.12, k);
		ao *= 1.0 - 0.25 * k * smoothstep(cut + 0.03, cut, f);
	}
	if (edge > 0.0 && known && COLOR.a > 0.5) {
		vec2 lo = UV; vec2 hi = UV2 - UV; vec2 d2 = min(lo, hi); float d = min(d2.x, d2.y); float fw = fwidth(d);
		float r = min(0.009, 0.22 * min(UV2.x, UV2.y));
		vec2 lean = smoothstep(r, 0.0, d2) * vec2(lo.x < hi.x ? -1.0 : 1.0, lo.y < hi.y ? -1.0 : 1.0) * smoothstep(0.012, 0.003, fw);
		bend = (e1 * lean.x + e2 * lean.y) * 0.75 * min(edge * 2.0, 1.0);
		near_edge = smoothstep(r * 2.0 + fw, 0.0, d) * smoothstep(0.40, 0.66, m.g) + smoothstep(0.045, 0.0, d) * smoothstep(0.60, 0.68, m.g + 0.05 * m.a);
		float k = clamp(near_edge * edge * wear, 0.0, 1.0) * (1.0 - down);
		if (metal > 0.5 && rust <= 0.0) { c = mix(c, c * 1.35 + 0.03, k * 0.5); ro = mix(ro, ro * 0.7, k); }
		else { c = mix(c, mix(c * 1.5 + 0.012, under * (0.8 + 0.4 * m.g), 0.40), k * 0.62); ro = mix(ro, 0.75, k * 0.6); }
	}
	if (rust > 0.0) {
		float f = m.g * 0.6 + big.g * 0.4 + 0.16 * near_edge + 0.10 * smoothstep(0.5, 0.0, h) + 0.12 * m.r * side;
		float cut = 0.76 - 0.24 * rust * wear; float k = smoothstep(cut, cut + 0.07, f);
		c = mix(c, mix(vec3(0.075, 0.030, 0.014), vec3(0.22, 0.085, 0.028), m.g) * (0.7 + 0.6 * tex.g), k); me *= 1.0 - k; ro = mix(ro, 0.88, k);
	}
	if (scratch > 0.0) { vec4 s = texture(mask, p.yx * vec2(0.9, 1.3) + 0.13); float k = max(s.r * 0.6, texture(mask, p * vec2(1.7, 0.8) + seed).r) * scratch * wear * smoothstep(2.4, 1.6, h); c = mix(c, c * 1.4 + 0.015, k * 0.5); ro = clamp(ro + k * 0.25 + scratch * wear * (big.g - 0.5) * 0.25, 0.04, 1.0); }
	float sc = 0.0;
	if (scuff > 0.0) { // heel marks: short streaks lying down, low on the wall
		vec4 s = texture(mask, p.yx * vec2(2.6, 0.95) + 0.41); sc = scuff * wear * side * smoothstep(0.50, 0.06, h) * clamp(s.r * 1.3 + smoothstep(0.52, 0.72, m.g) * 0.6, 0.0, 1.0);
		c = mix(c, vec3(dot(c, vec3(0.33))) * 0.45 + vec3(0.012, 0.010, 0.008), sc * 0.65); ro = mix(ro, 0.78, sc * 0.6);
	}
	float wet = drips * wear * side * m.r * smoothstep(0.40, 0.62, big.g) + rings * wear * (down + up * 0.5) * texture(mask, p / 3.7 + 0.19).b;
	c *= mix(vec3(1.0), vec3(0.56, 0.44, 0.30), clamp(wet, 0.0, 1.0) * 0.80);
	float cr = cracks * wear * m.a; c *= 1.0 - 0.62 * cr; ao *= 1.0 - 0.4 * cr;
	float foot = side * smoothstep(0.42, 0.0, h) * (0.35 + 0.9 * m.g) + side * smoothstep(0.05, 0.0, h) * 0.5;
	float joint = smoothstep(0.72, 0.30, arm.r) * 0.8; float smear = smoothstep(0.48, 0.80, big.g * 0.6 + m.g * 0.4);
	c *= mix(vec3(1.0), vec3(0.42, 0.36, 0.28), clamp(grime * wear * (foot * 0.75 + joint * 0.6 + smear * 0.55), 0.0, 0.9)); ro = mix(ro, 0.9, clamp(grime * wear * (foot + smear) * 0.4, 0.0, 0.8));
	if (trod > 0.0) { float k = trod * wear * up * smoothstep(0.38, 0.62, big.g * 0.65 + m.g * 0.35); c = mix(c, vec3(dot(c, vec3(0.4))) * 1.05 + vec3(0.020, 0.016, 0.012), k * 0.55); ro = clamp(ro + k * 0.28, 0.0, 1.0); }
	float du = dust * wear * up * (0.30 + 0.9 * smoothstep(0.35, 0.70, m.g)); c = mix(c, vec3(0.235, 0.195, 0.145), clamp(du, 0.0, 1.0) * 0.45); ro = mix(ro, 0.95, clamp(du, 0.0, 1.0) * 0.75);
	nm *= 1.0 - 0.35 * clamp(du, 0.0, 1.0);
	vec3 n = normalize(ns + (qt * nm.x + qb * nm.y) * 1.0 + bend);
	n = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = FRONT_FACING ? n : -n;
	ALBEDO = clamp(c, vec3(0.0), vec3(0.90)); ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = me; AO = ao; AO_LIGHT_AFFECT = 0.35; SPECULAR = 0.5;
}
