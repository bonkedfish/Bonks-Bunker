// Abandoned car (D-225): one shader and ONE material for every car, near, middle and far. Vertex data from tools/vehicles/cars/car_model.py: COLOR = soft shadow, worn edge,
// rust (closeness to an arch, sill or seam), material number / 255. UV by material (tyre: metres; lamps, panes: -1..1), UV2 = (panel number, colour zone) on paint,
// place in the lettering picture on decals (+2 on v = the car's own company row). What makes each car its own is the MultiMesh custom data (CarFleet.custom):
// x = seed, y = colour A + 32 x colour B, z = wear 0..1, w = 1 roof in B, 2 lower side in B, 4 burned out (sum). Textures: w_mask, w_leather, bikes/tread, cars/letters.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;     // R streaks, G blotches, B rings, A cracks
uniform sampler2D leather : filter_linear_mipmap_anisotropic, repeat_enable;  // arm: R = height
uniform sampler2D tread : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D letters : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform float wetness;
varying vec3 at;
varying vec3 nrm;
varying flat int id;
varying flat vec4 look;
varying flat vec3 col_a;
varying flat vec3 col_b;
varying flat float panel;

const vec3 RUST_A = vec3(0.065, 0.024, 0.012);
const vec3 RUST_B = vec3(0.190, 0.070, 0.026);
const vec3 DUST = vec3(0.270, 0.225, 0.165);
// linear colours: whites, creams, greys, blacks, reds, maroons, blues, teals, greens, yellows, browns, school-bus yellow, police
const vec3 PAINT[28] = vec3[](
	vec3(0.62, 0.61, 0.57), vec3(0.58, 0.50, 0.36), vec3(0.30, 0.31, 0.32), vec3(0.115, 0.12, 0.125), vec3(0.018, 0.018, 0.020), vec3(0.34, 0.030, 0.022),
	vec3(0.125, 0.014, 0.018), vec3(0.030, 0.062, 0.170), vec3(0.075, 0.185, 0.330), vec3(0.220, 0.380, 0.440), vec3(0.055, 0.215, 0.205), vec3(0.030, 0.085, 0.045),
	vec3(0.150, 0.210, 0.110), vec3(0.260, 0.400, 0.290), vec3(0.560, 0.330, 0.050), vec3(0.420, 0.130, 0.025), vec3(0.095, 0.050, 0.026), vec3(0.330, 0.235, 0.135),
	vec3(0.440, 0.380, 0.270), vec3(0.480, 0.200, 0.190), vec3(0.620, 0.270, 0.012), vec3(0.012, 0.018, 0.040), vec3(0.160, 0.155, 0.150), vec3(0.135, 0.045, 0.030),
	vec3(0.050, 0.100, 0.060), vec3(0.240, 0.250, 0.200), vec3(0.200, 0.110, 0.190), vec3(0.520, 0.440, 0.120));

float h1(float n) { return fract(sin(n * 91.345 + 4.13) * 4373.55); }

void vertex() {
	at = VERTEX; nrm = NORMAL; look = INSTANCE_CUSTOM; id = int(COLOR.a * 255.0 + 0.5);
	int code = int(look.y + 0.5); col_a = PAINT[code % 32]; col_b = PAINT[(code / 32) % 28]; panel = floor(UV2.x + 0.5);
}

const mat2 TURN = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)); // turned 35 deg, so that no blotch runs along the car's own lines
vec4 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, TURN * p.zy) * w.x + texture(t, TURN * p.xz + 0.31) * w.y + texture(t, TURN * p.xy + 0.57) * w.z; }

vec3 bumped(vec3 n, vec3 v, float h) {
	vec3 px = dFdx(v); vec3 py = dFdy(v); vec3 r1 = cross(py, n); vec3 r2 = cross(n, px); float d = dot(px, r1);
	return normalize(abs(d) * n - sign(d) * (dFdx(h) * r1 + dFdy(h) * r2));
}

void fragment() {
	float seed = look.x; float wear = look.z; int fl = int(look.w + 0.5); bool burned = fl >= 4; int two = fl % 4;
	vec3 n0 = normalize(nrm); vec3 w = pow(abs(n0), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 p = at + vec3(seed * 17.31, seed * 13.17, seed * 25.53);
	vec4 m = tri(mask, p * 1.15, w); vec4 big = tri(mask, p.zxy * 0.31 + 0.4, w); vec4 fine = tri(mask, p.yzx * 4.3, w);
	float ao = COLOR.r; float edge = COLOR.g; float seam = COLOR.b; float up = clamp(n0.y, 0.0, 1.0); float dist = clamp(-VERTEX.z / 22.0, 0.0, 1.0);
	float fade = clamp(0.25 + 0.75 * wear + 0.3 * (h1(seed * 31.0) - 0.5), 0.0, 1.0); float rust = clamp(0.10 + wear * 1.05 + 0.35 * (h1(seed * 57.0) - 0.5), 0.02, 1.0);
	float dust = clamp(0.45 + 0.5 * h1(seed * 77.0), 0.0, 1.0);
	vec3 c = vec3(0.5); float ro = 0.5; float me = 0.0; float sp = 0.5; float h = 0.0; float coat = 0.0;
	float can_rust = 0.0; float can_chip = 0.0; float dusty = 1.0; vec3 under = vec3(0.105, 0.10, 0.098); float a_ao = ao;
	if (id == 0 || id == 25 || id == 15 || id == 16 || id == 27) { // paint and what lies on it
		float zone = id == 0 ? UV2.y : 0.0;
		c = (zone > 0.5 && zone < 1.5 && (two == 1 || two == 3)) || (zone > 1.5 && two >= 2) || (id == 25 && seam > 0.75 && (two == 1 || two == 3)) ? col_b : col_a;
		ro = 0.28; coat = 1.0; can_chip = 1.0; can_rust = 1.0;
		if (id == 0 && panel > 0.5) { // a door or fender from another car, a panel only primed
			float r = h1(seed * 13.0 + panel * 1.7);
			if (r < 0.020 + 0.055 * wear) { c = h1(r * 991.0) < 0.5 ? (h1(r * 77.0) < 0.6 ? vec3(0.150, 0.150, 0.148) : vec3(0.150, 0.046, 0.030)) : PAINT[int(h1(r * 377.0) * 19.0)]; if (h1(r * 991.0) < 0.5) { ro = 0.75; coat = 0.0; } }
		}
		if (id == 25) { if (seam > 0.25 && seam < 0.75) { c = vec3(0.56, 0.55, 0.52) * (0.82 + 0.25 * m.r); } seam = 0.0; // lettering, painted on, wears off with the paint
			vec2 q = UV2; if (q.y > 1.5) { q.y = (q.y - 2.0) * 0.125 + floor(h1(seed * 23.0) * 3.999) * 0.125; }
			vec4 d = texture(letters, q); float worn = smoothstep(0.86, 0.70, fine.g * 0.45 + m.g * 0.55 + 0.22 * wear);
			c = mix(c, d.rgb, d.a * worn * 0.92);
		} else if (id == 15) { // number plate: one of sixteen
			float k = floor(h1(seed * 41.0) * 15.999); vec2 q = vec2((mod(k, 8.0) + UV2.x) * 0.125, 0.875 + (floor(k / 8.0) + UV2.y) * 0.0625);
			c = texture(letters, clamp(q, 0.0, 1.0)).rgb; ro = 0.5; coat = 0.1; can_rust = 0.7; can_chip = 0.4;
		} else if (id == 16) { // printed wood on a wagon's sides
			float g = fract(at.y * 7.0 + 0.10 * m.r); float ring = texture(mask, vec2(at.z * 0.35, at.y * 5.0 + seed)).r; c = mix(vec3(0.135, 0.062, 0.026), vec3(0.235, 0.125, 0.055), ring); c *= 0.55 + 0.45 * smoothstep(0.0, 0.06, g); ro = 0.5; coat = 0.2;
			c = mix(c, vec3(0.34, 0.30, 0.24), fade * smoothstep(0.50, 0.85, m.g) * 0.55);
		} else if (id == 27) { c = col_b; }
		float sun = fade * (0.18 + 0.82 * up) * (0.55 + 0.9 * big.g); float lum = dot(c, vec3(0.3, 0.55, 0.15));
		c = mix(c, vec3(lum) * 0.55 + c * 0.60 + 0.030, clamp(sun, 0.0, 1.0) * 0.75);
		float peel = smoothstep(0.60, 0.645, big.g * 0.55 + m.g * 0.45 + 0.10 * up + 0.10 * (fade - 0.8)) * step(0.35, up + 0.0) * step(0.45, fade); // clear coat gone in patches
		c = mix(c, vec3(lum) * 0.5 + c * 0.7 + 0.055, peel * 0.55);
		ro = mix(ro, 0.66, clamp(sun * 1.25 + peel, 0.0, 1.0)); coat *= 1.0 - clamp(sun * 1.35 + peel, 0.0, 1.0);
	} else if (id == 1) { c = vec3(0.56, 0.565, 0.57); ro = 0.14 + 0.25 * fade * m.g; me = 1.0; can_rust = 0.62;
	} else if (id == 2) { c = vec3(0.022); ro = 0.55; sp = 0.4; c = mix(c, vec3(0.105, 0.103, 0.100), fade * (0.15 + 0.7 * up) * (0.4 + big.g)); ro = mix(ro, 0.85, fade * 0.7);
	} else if (id == 3) { c = vec3(0.016); ro = 0.85; sp = 0.3; c = mix(c, vec3(0.060, 0.058, 0.055), fade * m.g * 0.8);
	} else if (id == 4) { c = vec3(0.045, 0.040, 0.036); ro = 0.9; can_rust = 1.0; seam = max(seam, 0.55);
	} else if (id == 5) { // tyre: UV metres round / across, UV2.x share of the radius, UV2.y pattern
		c = vec3(0.021, 0.0205, 0.020); ro = 0.9; sp = 0.3; float rho = UV2.x;
		vec4 t = texture(tread, vec2(UV.x / 0.24, UV.y / 0.24 + 0.5)); float hh = UV2.y < 0.5 ? t.g : (UV2.y < 1.5 ? t.b : t.r); float on = smoothstep(0.955, 0.975, rho);
		h += hh * 0.006 * on * (1.0 - dist); c *= mix(1.0, 0.4 + 0.6 * hh, on);
		if (rho < 0.95) { h += 0.0012 * smoothstep(0.3, 0.7, abs(fract(rho * 30.0) - 0.5) * 2.0) * (1.0 - dist); c = mix(c, vec3(0.062, 0.057, 0.050), 0.55 * m.g + 0.25 * fine.a); }
		dusty = 0.75;
	} else if (id == 6) { c = h1(seed * 19.0) < 0.6 ? vec3(0.23, 0.23, 0.225) : (h1(seed * 21.0) < 0.5 ? vec3(0.030) : vec3(0.46, 0.44, 0.38)); ro = 0.5; can_rust = 1.0; can_chip = 0.8; seam = max(seam, 0.6);
	} else if (id == 7) { c = vec3(0.50, 0.50, 0.49) * (0.8 + 0.35 * m.g); ro = 0.36 + 0.2 * m.g; me = 0.9; float ox = smoothstep(0.55, 0.72, m.g + 0.1 * wear); c = mix(c, vec3(0.36, 0.35, 0.32), ox * 0.7); me = mix(me, 0.4, ox); ro = mix(ro, 0.75, ox); dusty = 1.3;
	} else if (id == 8) { // seats, headliner
		float k = h1(seed * 63.0); vec3 s = k < 0.25 ? vec3(0.045, 0.043, 0.042) : (k < 0.5 ? vec3(0.190, 0.150, 0.105) : (k < 0.68 ? vec3(0.110, 0.028, 0.026) : (k < 0.84 ? vec3(0.060, 0.085, 0.120) : vec3(0.170, 0.168, 0.160))));
		c = s * (0.75 + 0.5 * m.g); ro = 0.8; float g = texture(leather, UV * 2.2).r; h += g * 0.0012; c *= 0.8 + 0.35 * g;
		float s1 = abs(fract(UV.x * 7.0) - 0.5) * 2.0; c *= 1.0 - 0.45 * smoothstep(0.86, 1.0, s1); float split = smoothstep(0.62, 0.70, fine.a * 0.4 + big.g * 0.6 + 0.16 * wear); c = mix(c, vec3(0.30, 0.23, 0.12), split * 0.8);
		c = mix(c, vec3(0.025, 0.030, 0.016), smoothstep(0.5, 0.72, big.g) * 0.5 * wear); dusty = 0.8;
	} else if (id == 9) { float k = h1(seed * 63.0); c = mix(vec3(0.050), k < 0.5 ? vec3(0.150, 0.125, 0.095) : vec3(0.095, 0.097, 0.100), 0.7 * step(0.25, k)); ro = 0.72; c = mix(c, c * 1.8 + 0.02, up * fade * 0.6); float cr = smoothstep(0.55, 0.8, fine.a) * up * wear; c = mix(c, vec3(0.012), cr); dusty = 0.9;
	} else if (id == 10 || id == 19) { // head lamp, white lens: a mirror behind fluted glass; some are smashed
		bool out_ = h1(seed * 37.0 + UV2.x * 7.0) < 0.10 + 0.55 * wear; vec3 v = normalize((inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 q = UV - v.xy * 0.30; float asp = clamp(UV2.y, 0.5, 3.0); float ln = length(q); float bulb = smoothstep(0.24, 0.12, length(q * vec2(asp, 1.0))); float f = 0.5 + 0.5 * sin(UV.x * asp * 26.0);
		c = mix(vec3(0.15), vec3(0.58, 0.57, 0.53), smoothstep(1.1, 0.2, ln) * (0.65 + 0.35 * f)) + smoothstep(0.08, 0.0, abs(ln - 0.62)) * 0.2; c = mix(c, vec3(0.70, 0.66, 0.52), bulb * 0.5);
		if (asp > 1.75) { vec2 g = vec2((abs(UV.x) - 0.45) * asp, UV.y) - v.xy * 0.3; float lg = length(g); c = mix(vec3(0.030, 0.031, 0.033), mix(vec3(0.50), vec3(0.16), smoothstep(0.1, 0.75, lg)), smoothstep(0.80, 0.74, lg)); c += 0.35 * smoothstep(0.05, 0.0, abs(lg - 0.76)) + vec3(0.45, 0.42, 0.34) * smoothstep(0.26, 0.16, lg); f = 0.5; me = 0.2; }
		c = mix(c, vec3(0.42, 0.36, 0.22), 0.45 * fade * (0.4 + m.g)); ro = 0.10 + 0.4 * fade; me = 0.35; sp = 0.8; h += f * 0.0005;
		if (out_) { float jag = smoothstep(0.82, 0.88, max(abs(UV.x), abs(UV.y)) + 0.35 * (fine.g - 0.5)); c = mix(vec3(0.030, 0.028, 0.026) + 0.10 * smoothstep(0.7, 0.2, ln) * m.g, c, jag); ro = mix(0.8, ro, jag); me *= jag; }
		dusty = 0.9;
	} else if (id == 11 || id == 12 || id == 20) {
		vec3 k = id == 11 ? vec3(0.36, 0.010, 0.010) : (id == 12 ? vec3(0.52, 0.15, 0.010) : vec3(0.02, 0.05, 0.40)); bool out_ = h1(seed * 47.0 + UV2.x * 9.0) < 0.5 * wear;
		vec2 g2 = UV * vec2(clamp(UV2.y, 0.3, 5.0), 1.0); float g = abs(fract(g2.x * 5.0) - 0.5) + abs(fract(g2.y * 5.0) - 0.5); c = k * (0.5 + 0.6 * g); c = mix(c, vec3(dot(c, vec3(0.6)) + 0.10) * (k + 0.35), fade * 0.35); ro = 0.16 + 0.4 * fade; sp = 0.6; h += g * 0.0005;
		if (out_ && fine.g * 0.5 + m.g * 0.5 < 0.56) { c = vec3(0.06, 0.055, 0.05); ro = 0.85; }
	} else if (id == 13) { c = vec3(0.020, 0.024, 0.026); ro = 0.16 + 0.35 * dust; sp = 0.65; dusty = 0.55; ao = 1.0;
	} else if (id == 14) { vec2 g = UV2.x > 0.5 ? vec2(0.0, at.y * 34.0) : at.xy * 60.0; float l = 0.5 + 0.5 * sin(g.y * 6.283); c = mix(vec3(0.010), vec3(0.20), UV2.x > 0.5 ? smoothstep(0.55, 0.9, l) : 0.05 * l); ro = 0.7; me = UV2.x > 0.5 ? 0.4 : 0.0;
	} else if (id == 17) { bool out_ = h1(seed * 87.0 + UV2.x) < 0.5 * wear; c = out_ ? vec3(0.035) : vec3(0.72); ro = out_ ? 0.8 : 0.05 + 0.2 * m.g * dust; me = out_ ? 0.0 : 1.0; dusty = 0.4;
	} else if (id == 18) { c = vec3(0.032, 0.029, 0.026) * (0.7 + 0.6 * fine.g); ro = 1.0; sp = 0.2; float lit = smoothstep(0.60, 0.64, fine.b * 0.5 + m.g * 0.5); c = mix(c, mix(vec3(0.15, 0.085, 0.035), vec3(0.27, 0.24, 0.19), fine.r), lit * 0.8); dusty = 1.4;
	} else if (id == 21) { float g = texture(mask, vec2(at.x * 0.9 + floor(at.z * 0.0), at.z * 0.12 + seed)).r; float b = abs(fract(at.x * 5.4) - 0.5) * 2.0; c = mix(vec3(0.105, 0.078, 0.052), vec3(0.24, 0.21, 0.175), g) * (1.0 - 0.75 * smoothstep(0.93, 0.98, b)); ro = 0.95; sp = 0.2;
	} else if (id == 22) { // cargo box, blocks: UV2.x > 0.8 = concrete
		if (UV2.x > 0.8) { c = vec3(0.30, 0.29, 0.27) * (0.7 + 0.5 * fine.g); ro = 0.97; sp = 0.2; h += fine.g * 0.001; }
		else { c = vec3(0.56, 0.55, 0.52); ro = 0.45; can_rust = 0.45; can_chip = 0.6; c *= 0.82 + 0.25 * m.r; }
	} else if (id == 23) { c = UV2.x > 0.7 ? vec3(0.030, 0.030, 0.032) : vec3(0.130, 0.120, 0.105); ro = 0.7; me = 0.2; can_rust = 0.75; c = mix(c, vec3(0.018, 0.014, 0.010), smoothstep(0.5, 0.7, m.g) * 0.7); seam = max(seam, 0.4);
	} else if (id == 24) { c = vec3(0.15, 0.075, 0.040); ro = 0.95; can_rust = 1.0; seam = 1.0;
	} else if (id == 26) { c = vec3(0.24, 0.235, 0.225); ro = 0.5; me = 0.85; can_rust = 1.0; seam = max(seam, 0.5);
	} else if (id == 29) { c = mix(vec3(0.13, 0.075, 0.032), vec3(0.055, 0.050, 0.030), fine.g); ro = 1.0; sp = 0.1; if (UV2.x > 0.8) { c = mix(vec3(0.16), vec3(0.035), m.g); } dusty = 0.0; h += fine.g * 0.004; }
	bool metal = can_rust > 0.0;
	if (can_chip > 0.0 && !burned) {
		float front = smoothstep(0.2, 0.9, n0.z) * 0.07 + smoothstep(0.5, 0.2, at.y) * 0.06; float f = fine.g * 0.5 + m.g * 0.5 + edge * 0.16 + front; float cut = 0.93 - 0.24 * wear * can_chip; float bare = smoothstep(cut, cut + 0.03, f);
		float scr = smoothstep(0.12, 0.45, texture(mask, vec2(p.z * 0.33 + p.x, p.y * 1.3 + p.z * 0.4)).a) * smoothstep(0.50, 0.66, big.g) * (0.3 + wear) * can_chip * (1.0 - dist);
		c = mix(c, c * 1.4 + 0.05, scr * 0.45); ro = mix(ro, 0.6, scr); coat *= 1.0 - scr; c = mix(c, under, bare); ro = mix(ro, 0.6, bare); coat *= 1.0 - bare;
	}
	if (metal && !burned) { // rust creeps in from arches, sills and seams, then blisters open on the flat tops
		float r = rust * can_rust; float n = m.g * 0.40 + big.g * 0.34 + fine.g * 0.26;
		float f = n + 0.36 * seam * (0.35 + 0.65 * r) + 0.10 * (1.0 - ao) + 0.05 * up; float cut = 1.02 - 0.50 * r; float k = smoothstep(cut, cut + 0.045, f) * step(0.03, r);
		float halo = smoothstep(cut - 0.075, cut + 0.01, f) * step(0.03, r); vec3 rc = mix(RUST_A, RUST_B, clamp(fine.g * 0.8 + m.g * 0.5 - 0.15, 0.0, 1.0)); rc = mix(rc, vec3(0.255, 0.115, 0.048), smoothstep(0.62, 0.78, fine.g) * 0.5);
		if (id == 1) { k *= 0.25 + 0.75 * smoothstep(0.42, 0.62, fine.g); halo *= 0.4; }
		c = mix(c, c * vec3(0.66, 0.46, 0.32) + vec3(0.035, 0.012, 0.002), halo * 0.65); // brown stain round it
		float run = smoothstep(0.42, 0.75, texture(mask, vec2(p.z * 1.7 + p.x * 1.7, p.y * 0.22)).r) * smoothstep(0.35, 0.75, big.g) * (1.0 - up) * r * 0.40 * (1.0 - k) * (id == 4 ? 0.0 : 1.0); c = mix(c, c * vec3(0.70, 0.46, 0.30) + vec3(0.020, 0.006, 0.0), run);
		c = mix(c, rc, k); me *= 1.0 - k; ro = mix(ro, 0.93, k); coat *= 1.0 - max(k, halo); h += k * (fine.g - 0.5) * 0.0022;
	}
	if (burned && id != 29 && id != 22) { // burned out: bare steel rusted orange, white ash on top, soot low and inside
		float n = m.g * 0.5 + big.g * 0.5; vec3 bc = mix(vec3(0.052, 0.034, 0.026), mix(RUST_A * 1.6, vec3(0.270, 0.112, 0.048), fine.g), smoothstep(0.34, 0.60, n + 0.12 * up)); bc = mix(bc, vec3(0.30, 0.275, 0.250), smoothstep(0.56, 0.72, n * 0.7 + fine.g * 0.3 + 0.10 * up) * 0.75);
		bc = mix(bc, vec3(0.018), smoothstep(0.62, 0.30, n + 0.25 * up) * 0.75); c = metal || id == 14 ? bc : bc * 0.35 + 0.004; ro = 0.95; me = 0.0; coat = 0.0; sp = 0.25; h += (fine.g - 0.5) * 0.0018; dusty = 0.35;
	}
	// dirt: settled on top and in corners, thrown up from the road, washed down in streaks
	float low = smoothstep(0.85, 0.15, at.y + 0.22 * (m.g - 0.5)); low = max(low, 0.75 * smoothstep(0.56, 0.50, at.y + 0.30 * (big.g - 0.5))); float streak = texture(mask, vec2(p.z * 0.9 + p.x * 0.9, p.y * 0.16 + 0.3)).r;
	float du = dust * dusty * clamp(up * (0.30 + 0.75 * smoothstep(0.35, 0.65, m.g)) + (1.0 - ao) * 0.50 + low * (0.25 + 0.75 * smoothstep(0.36, 0.64, big.g * 0.6 + m.g * 0.4)) + (1.0 - up) * 0.20 * smoothstep(0.5, 0.8, streak) + 0.10, 0.0, 1.0);
	du *= 1.0 - 0.6 * wetness; vec3 dc = mix(DUST, vec3(0.115, 0.090, 0.062), low * 0.5) * (0.75 + 0.5 * fine.g); c = mix(c, dc, clamp(du, 0.0, 1.0) * 0.62); ro = mix(ro, 0.95, clamp(du * 1.2, 0.0, 1.0) * 0.85); me *= 1.0 - clamp(du, 0.0, 1.0) * 0.6; coat *= 1.0 - clamp(du * 1.3, 0.0, 1.0);
	// rotting leaves and moss where water stands: the cowl, gutters, trunk edges
	float wet_place = up * smoothstep(0.88, 0.55, ao) * step(0.5, at.y) * step(0.3, h1(seed * 5.0) + 0.3 * wear); float lv = smoothstep(0.50, 0.58, fine.g * 0.55 + m.g * 0.45 + 0.22 * wet_place - 0.05) * wet_place * (id == 8 || id == 9 || id == 18 ? 0.0 : 1.0);
	c = mix(c, mix(vec3(0.105, 0.060, 0.026), vec3(0.050, 0.070, 0.022), smoothstep(0.45, 0.60, big.g)), lv * 0.9); ro = mix(ro, 1.0, lv); me *= 1.0 - lv; coat *= 1.0 - lv; h += lv * fine.g * 0.004;
	c *= mix(1.0, 0.55, wetness * 0.35 * (1.0 - me)); ro = mix(ro, ro * 0.35, wetness * (0.35 + 0.65 * up));
	NORMAL = bumped(normalize(NORMAL), VERTEX, h);
	ALBEDO = clamp(c * mix(0.42, 1.0, ao), vec3(0.0), vec3(0.90)); ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = clamp(me, 0.0, 1.0); SPECULAR = sp;
	CLEARCOAT = coat * 0.7; CLEARCOAT_ROUGHNESS = 0.10 + 0.3 * fade; AO = a_ao; AO_LIGHT_AFFECT = 0.45;
}
