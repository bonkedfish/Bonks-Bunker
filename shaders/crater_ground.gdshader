// Crater ground (D-224 C): everything that is earth in the bomb crater north of the Archway, and its boulders, in one draw. Layers of soil by height (black
// topsoil, yellow loess, pale river sand and gravel, blue-grey clay), burnt and dusted with ash on flat places, at the bottom fused to dark green glass
// with cracks that glow. Mesh contract (tools/landmarks/crater): VERTEX.y = metres over the field, UV = place on the map in metres,
// COLOR = how much it is burnt, fused, worn track, loose rubble (CraterShape.stuff). Textures: the map's own dirt and gravel. Emission only, no light.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/detail.gdshaderinc"
#include "res://shaders/season.gdshaderinc"

uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;   // w_mask: R streaks, G blotches, B rings, A cracks
uniform float dirt_lum = 0.31;     // mean brightness of the two pictures (linear): the colours below are then what you see
uniform float gravel_lum = 0.121;
uniform vec3 topsoil : source_color = vec3(0.185, 0.155, 0.125);
uniform vec3 loess : source_color = vec3(0.465, 0.415, 0.34);
uniform vec3 sand : source_color = vec3(0.565, 0.53, 0.46);
uniform vec3 clay : source_color = vec3(0.36, 0.36, 0.34);
uniform vec3 ash : source_color = vec3(0.245, 0.232, 0.215);
uniform vec3 char_col : source_color = vec3(0.105, 0.097, 0.088);
uniform vec3 glass_col : source_color = vec3(0.10, 0.185, 0.125);
uniform vec3 glow_col : source_color = vec3(0.42, 1.0, 0.20);
uniform float glow = 2.6;
uniform vec2 middle = vec2(5696.0, 832.0);
uniform float pool_r = 20.0;
uniform float edge_r = 118.0;
uniform vec3 field_tint : source_color = vec3(0.30, 0.31, 0.33);
global uniform float wetness;

varying vec3 at;
varying vec3 up_n;

void vertex() {
	at = VERTEX;
	up_n = NORMAL;
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1.0, 0.0)).x, f.x), mix(hash2(i + vec2(0.0, 1.0)).x, hash2(i + 1.0).x, f.x), f.y);
}

// Distance to the nearest crack between plates one unit big (x) and the plate's own number (y).
vec2 plates(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float best = 8.0;
	vec2 mr = vec2(0.0);
	vec2 mg = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < best) { best = d; mr = r; mg = g; }
		}
	}
	float e = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			if (dot(mr - r, mr - r) > 0.00001) { e = min(e, dot(0.5 * (mr + r), normalize(r - mr))); }
		}
	}
	return vec2(e, hash2(n + mg).x);
}

void fragment() {
	vec3 n = normalize(up_n);
	float dist = length(VERTEX);
	// laid flat on level ground, against the wall on steep ground
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec2 pt = UV; vec2 px = vec2(UV.y, -at.y); vec2 pz = vec2(UV.x, -at.y);
	vec3 d1 = texture(dirt_tex, pt / 3.0).rgb * w.y + texture(dirt_tex, px / 3.0).rgb * w.x + texture(dirt_tex, pz / 3.0).rgb * w.z;
	vec3 g1 = texture(gravel_tex, pt / 2.6).rgb * w.y + texture(gravel_tex, px / 2.6).rgb * w.x + texture(gravel_tex, pz / 2.6).rgb * w.z;
	vec2 dn = (texture(dirt_nrm, w.y > 0.5 ? pt / 3.0 : (w.x > w.z ? px / 3.0 : pz / 3.0)).xy * 2.0 - 1.0);
	vec2 gn = (texture(gravel_nrm, w.y > 0.5 ? pt / 2.6 : (w.x > w.z ? px / 2.6 : pz / 2.6)).xy * 2.0 - 1.0);
	float dl = dot(d1, vec3(0.3, 0.59, 0.11)) / dirt_lum;
	float gl = dot(g1, vec3(0.3, 0.59, 0.11)) / gravel_lum;
	dl = mix(1.0, dl, 0.85); gl = mix(1.0, gl, 0.9);
	float side = 1.0 - smoothstep(0.62, 0.9, n.y);
	float along = (w.x > w.z ? UV.y : UV.x);
	vec2 wall = vec2(along, -at.y);
	vec4 m = mix(texture(mask, UV / 13.0), texture(mask, wall / 13.0), side);     // on a wall the blotches lie on the wall
	vec4 big = mix(texture(mask, UV.yx / 53.0 + 0.31), textureLod(mask, vec2(along / 53.0, 0.37), 5.0), side);
	// layers of the earth, wavy and streaked
	float y = at.y + (big.g - 0.5) * 2.6 + (textureLod(mask, vec2(along / 17.0, 0.71), 5.0).g - 0.5) * 1.6 + (m.g - 0.5) * 0.35;
	float band = texture(mask, vec2(along / 41.0, y / 7.0)).g;
	vec3 c = mix(clay, sand, smoothstep(-15.2, -14.4, y));
	c = mix(c, loess, smoothstep(-8.6, -7.6, y));
	c = mix(c, topsoil, smoothstep(-1.5, -0.7, y));
	c = mix(c, sand * vec3(0.92, 0.86, 0.78), smoothstep(0.25, 0.0, abs(y + 19.3) - 0.35));   // a vein of gravel in the clay
	c = mix(c, topsoil * 1.15, smoothstep(0.18, 0.0, abs(y + 5.2) - 0.14) * 0.8);                // an old, buried topsoil
	float fine = texture(mask, vec2(along / 23.0, y * 0.61)).g;
	c *= 0.70 + 0.42 * band + 0.36 * fine;
	float stony = clamp(smoothstep(-15.4, -14.0, y) * smoothstep(-8.0, -9.4, y) + smoothstep(0.4, 0.1, abs(y + 19.3) - 0.35) + COLOR.a, 0.0, 1.0);
	c *= mix(dl, gl, stony * 0.85);
	float runs = texture(mask, vec2(along / 5.0, at.y / 11.0)).r;                                 // rain has washed soil down the wall
	c = mix(c, c * vec3(0.62, 0.56, 0.5), runs * side * 0.75);
	float rough = 0.95;
	vec2 nm = mix(dn, gn, stony * 0.85);
	// thrown-out earth, ash and char on everything level
	float flat_ = smoothstep(0.70, 0.93, n.y + (m.g - 0.5) * 0.22);
	vec3 top = mix(char_col, ash, smoothstep(0.30, 0.66, m.g * 0.55 + big.g * 0.45 + (gl - 1.0) * 0.12));
	top = mix(top, loess * 0.62, smoothstep(0.56, 0.72, big.g) * 0.55);
	top *= mix(dl, gl, 0.35 + 0.5 * COLOR.a);
	c = mix(c, top, flat_ * (0.55 + 0.4 * COLOR.r));
	// the way down: pressed, paler, two wheel tracks' worth of dust
	vec3 worn = mix(ash, loess, 0.45) * 0.92 * mix(dl, 1.0, 0.35);
	c = mix(c, worn, COLOR.b * flat_ * 0.85);
	nm *= 1.0 - 0.45 * COLOR.b;
	c *= detail_grain(w.y > 0.5 ? pt : (w.x > w.z ? px : pz), dist, 1.0).x;
	vec3 glowing = vec3(0.0);
	// sand melted to glass, half of it under dirt and ash again, more of it farther from the pool
	float pool = length(UV - middle) - pool_r;
	float melt = COLOR.g * smoothstep(0.25, 0.55, n.y);
	melt = smoothstep(0.30, 0.52, melt + (m.g - 0.5) * 0.35 - COLOR.a * 0.2);
	if (melt > 0.004) {
		float drift = vnoise(UV * 0.16) * 0.55 + vnoise(UV * 0.55 + 9.0) * 0.27 + m.g * 0.30;
		float dirt = smoothstep(0.56, 0.66, drift + (dl - 1.0) * 0.06 + clamp((pool - 4.0) / 95.0, 0.0, 0.16) - 0.14 * smoothstep(5.0, 0.0, pool));
		vec2 q = UV + (vec2(vnoise(UV * 0.41), vnoise(UV * 0.41 + 40.0)) - 0.5) * 3.4 + (vec2(vnoise(UV * 1.3), vnoise(UV * 1.3 + 17.0)) - 0.5) * 0.7;
		float shattered = smoothstep(0.50, 0.62, vnoise(UV * 0.21 + 3.0));                                  // here it lies in small pieces
		vec2 a = plates(q * vec2(0.27, 0.21));                                                              // sheets of 3 to 5 m
		vec2 b = plates(q.yx * vec2(0.83, 1.10) + 7.0);                                                     // pieces of about a metre
		float px = length(fwidth(UV)) * 0.5;
		float wa = mix(0.012, 0.050, vnoise(UV * 0.9 + 5.0));
		float wb = 0.011;
		float ends = smoothstep(0.34, 0.50, vnoise(UV * 0.62 + 21.0));                                      // a crack runs out
		float crack = smoothstep(wa + px, wa * 0.3, a.x * 4.1) * min(wa * 1.6 / (wa * 0.8 + px), 1.0) * ends;
		float hair = smoothstep(wb + px, wb * 0.3, b.x * 1.05) * min(wb * 1.6 / (wb * 0.8 + px), 1.0) * shattered * step(0.35, b.y);
		float tone = mix(a.y, b.y, shattered);
		vec3 g = glass_col * (0.45 + 0.75 * tone) * (0.7 + 0.6 * m.g);
		g = mix(g, vec3(0.30, 0.33, 0.27), smoothstep(0.62, 0.8, texture(mask, UV / 3.1).g) * 0.30);        // frothy, sandy skin
		g *= 1.0 - 0.8 * max(crack, hair * 0.7);
		float heat = exp(-max(pool, 0.0) / 6.5) + 0.05 * smoothstep(0.60, 0.75, big.g) * exp(-max(pool, 0.0) / 30.0);
		glowing = glow_col * glow * (crack * (0.4 + 0.6 * vnoise(UV * 1.7)) + hair * 0.35) * heat;
		glowing += glow_col * glow * 0.028 * exp(-max(pool, 0.0) / 2.5);                                      // lit from the pool's edge
		melt *= 1.0 - dirt * 0.94;
		glowing *= melt;
		c = mix(mix(c, top * 0.92, dirt * 0.8 * COLOR.g), g, melt);
		float smoothish = mix(0.28, 0.50, tone) + 0.3 * smoothstep(0.5, 0.8, m.g);
		rough = mix(rough, clamp(smoothish + crack * 0.4, 0.1, 1.0), melt);
		vec2 dome = (hash2(vec2(tone, tone * 7.0)) - 0.5) * 0.18;                                          // every plate lies a little askew
		nm = mix(nm, dome + dn * 0.12, melt);
	}
	// towards its outer edge it becomes the scorched field round it (ground_paint.gdshader, CraterField.paint)
	float out_ = smoothstep(edge_r - 26.0, edge_r - 7.0, length(UV - middle) + (m.g - 0.5) * 14.0);
	if (out_ > 0.0) {
		c = mix(c, texture(dirt_tex, UV / 3.0).rgb * field_tint, out_);
		nm = mix(nm, dn, out_);
		rough = mix(rough, 0.95, out_);
	}
	if (wetness > 0.001) {
		c *= mix(1.0, 0.7, wetness * (1.0 - melt));
		rough = mix(rough, max(rough * 0.6, 0.3), wetness);
	}
	if (snow > 0.0) {
		float sc = season_snow_cover(n.y, m.g) * (1.0 - smoothstep(-14.0, -22.0, at.y));          // the bottom is too warm
		c = mix(c, snow_color * (0.92 + m.r * 0.1), sc);
		rough = mix(rough, 0.75, sc);
		glowing *= 1.0 - sc;
	}
	vec3 t = w.y > 0.5 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 bt = w.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
	vec3 nn = normalize(n + (t * nm.x + bt * nm.y) * mix(1.0, 0.8, melt));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = clamp(c, vec3(0.0), vec3(0.9));
	ROUGHNESS = rough;
	SPECULAR = mix(mix(0.25, 0.38, melt), 0.5, out_);
	EMISSION = glowing;
}
