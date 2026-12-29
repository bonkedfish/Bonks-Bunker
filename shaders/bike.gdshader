// Motorcycle (D-223): one shader for everything solid on a motorcycle, so a whole moving part is one draw. Vertex data from tools/vehicles/bike_model.py:
// COLOR = soft shadow, worn edge, heat of the exhaust, material number + 32 x decal cell. UV by material (tyre, chain, seat, pipe: metres; discs, lamps: -1..1),
// UV2 = place in the decal cell or (a number per piece, 0). The wear (fading, chips, scratches, rust, dust, oil) comes from the bike's own seed: BikePaint
// sets the uniforms, the same on every PC. Textures: w_mask (R streaks, G blotches, B rings, A cracks), w_leather, assets/bikes/{decals,tread}.png.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather : filter_linear_mipmap_anisotropic, repeat_enable;  // arm: R = height
uniform sampler2D tread : filter_linear_mipmap_anisotropic, repeat_enable;    // R street, G touring, B sport: height
uniform sampler2D decals : filter_linear_mipmap_anisotropic, repeat_disable;  // cells 1, 2: R trim, G light, B dark, A cover; other cells: a picture
uniform vec3 paint : source_color = vec3(0.6, 0.1, 0.1);
uniform vec3 trim : source_color = vec3(0.8);
uniform vec3 frame_paint : source_color = vec3(0.1);
uniform vec3 seat_paint : source_color = vec3(0.035, 0.033, 0.032);
uniform float decal_row = 0.0;
uniform float seed = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.4;
uniform float chips : hint_range(0.0, 1.0) = 0.4;
uniform float rust : hint_range(0.0, 1.0) = 0.3;
uniform float dust : hint_range(0.0, 1.0) = 0.5;
uniform float oil : hint_range(0.0, 1.0) = 0.4;
uniform float pleat = 0.0;       // m between the seams across the seat, 0 = plain
uniform float lamp = 0.0;        // head and tail lights on
uniform float brake_lamp = 0.0;
uniform float chain_shift = 0.0; // m the chain has run
global uniform float wetness;
varying vec3 at;
varying vec3 nrm;
varying flat int id;
varying flat int cell;

const vec3 RUST_A = vec3(0.070, 0.026, 0.012);
const vec3 RUST_B = vec3(0.260, 0.095, 0.030);
const vec3 DUST = vec3(0.300, 0.245, 0.175);

void vertex() {
	at = VERTEX; nrm = NORMAL;
	int code = int(COLOR.a * 255.0 + 0.5);
	id = code % 32; cell = code / 32;
}

vec4 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy) * w.x + texture(t, p.xz + 0.31) * w.y + texture(t, p.xy + 0.57) * w.z; }

// Decal cell c of this bike's row: cells 1, 2 are twice as wide as high.
vec4 decal(int c, vec2 q) {
	float cw = c <= 2 ? 0.25 : 0.125; float x0 = c <= 2 ? float(c - 1) * 0.25 : 0.5 + float(c - 3) * 0.125;
	vec2 g = clamp(q, 0.004, 0.996); vec2 uv = vec2(x0 + g.x * cw, (decal_row + g.y) * 0.125);
	vec2 s = vec2(cw, 0.125);
	return textureGrad(decals, uv, dFdx(q) * s, dFdy(q) * s);
}

vec3 bumped(vec3 n, vec3 v, float h) {  // height in metres on the screen's own derivatives (Mikkelsen)
	vec3 px = dFdx(v); vec3 py = dFdy(v); vec3 r1 = cross(py, n); vec3 r2 = cross(n, px); float d = dot(px, r1);
	vec3 g = sign(d) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(d) * n - g);
}

void fragment() {
	vec3 n0 = normalize(nrm); vec3 w = pow(abs(n0), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 p = at + vec3(seed * 7.31, seed * 3.17, seed * 5.53);
	vec4 m = tri(mask, p * 3.1, w); vec4 big = tri(mask, p.zxy * 0.9 + 0.4, w); vec4 fine = tri(mask, p.yzx * 9.0, w);
	float ao = COLOR.r; float edge = COLOR.g; float heat = COLOR.b; float up = clamp(n0.y, 0.0, 1.0);
	float far = clamp(-VERTEX.z / 9.0, 0.0, 1.0);
	vec3 c = vec3(0.5); float ro = 0.5; float me = 0.0; float sp = 0.5; float h = 0.0; float coat = 0.0; vec3 glow = vec3(0.0);
	float can_rust = 0.0; float can_chip = 0.0; float dusty = 1.0; vec3 under = vec3(0.10, 0.10, 0.105);
	float greasy = 0.0;
	if (id == 0 || id == 1) { // paint, trim
		c = id == 0 ? paint : trim; ro = 0.30; coat = 1.0; can_chip = 1.0; can_rust = 0.52;
		if (cell == 1 || cell == 2) {
			vec4 d = decal(cell, UV2); vec2 e = step(abs(UV2 - 0.5), vec2(0.5));
			float worn = smoothstep(0.80 - 0.13 * chips, 0.73 - 0.13 * chips, fine.g * 0.5 + m.g * 0.5);
			c = mix(c, (d.r * trim + d.g * vec3(0.72, 0.68, 0.58) + d.b * vec3(0.012)) / max(d.r + d.g + d.b, 0.01), d.a * e.x * e.y * worn * 0.96);
		}
		float sun = fade * (0.25 + 0.75 * up) * (0.6 + 0.8 * big.g);
		c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.6 + c * 0.55 + 0.02, clamp(sun, 0.0, 1.0) * 0.72);
		ro = mix(ro, 0.62, clamp(sun * 1.1, 0.0, 1.0)); coat *= 1.0 - clamp(sun * 1.2, 0.0, 0.9);
	} else if (id == 2) { c = frame_paint; ro = 0.42; coat = 0.35; can_chip = 0.9; can_rust = 0.7; greasy = 0.5;
	} else if (id == 3) { c = vec3(0.60, 0.61, 0.62); ro = 0.10 + 0.18 * fade * m.g; me = 1.0; can_rust = 0.55; greasy = 0.2;
	} else if (id == 4) { c = vec3(0.56, 0.56, 0.55) * (0.80 + 0.35 * m.g); ro = 0.34 + 0.18 * m.g; me = 0.95; greasy = 1.0; dusty = 0.75;  // cast aluminium, oxidised in blotches
		float ox = smoothstep(0.56, 0.74, m.g * 0.6 + big.g * 0.4 + 0.10 * (fade - 0.4)); c = mix(c, vec3(0.44, 0.43, 0.41), ox * 0.6); ro = mix(ro, 0.70, ox * 0.6); me = mix(me, 0.6, ox * 0.6);
	} else if (id == 5) { c = vec3(0.022, 0.022, 0.024); ro = 0.50; me = 0.1; can_chip = 0.7; can_rust = 0.12; under = vec3(0.30, 0.30, 0.30); greasy = 1.0;
	} else if (id == 6) { c = vec3(0.30, 0.295, 0.285); ro = 0.44; me = 1.0; can_rust = 1.0; greasy = 0.7;
	} else if (id == 7) { // tyre
		c = vec3(0.022, 0.0215, 0.021); ro = 0.88; sp = 0.3; float rho = UV2.x;
		if (UV2.y < 2.5) {
			vec4 t = texture(tread, vec2(UV.x / 0.24, UV.y / 0.24 + 0.5)); float hh = UV2.y < 0.5 ? t.r : (UV2.y < 1.5 ? t.g : t.b);
			float on = smoothstep(0.905, 0.925, rho); h += hh * 0.0035 * on * (1.0 - far); c *= mix(1.0, 0.35 + 0.65 * hh, on);
			c = mix(c, vec3(0.040, 0.039, 0.037), on * hh * 0.6);
		}
		if (rho < 0.90) { h += 0.0006 * smoothstep(0.3, 0.7, abs(fract(rho * 34.0) - 0.5) * 2.0) * (1.0 - far); c = mix(c, vec3(0.050, 0.046, 0.040), 0.4 * m.g); }
		dusty = 1.15;
	} else if (id == 8) { c = vec3(0.020, 0.020, 0.021); ro = 0.62; sp = 0.4; c = mix(c, vec3(0.085, 0.083, 0.080), fade * (0.15 + 0.6 * up) * (0.4 + big.g)); ro = mix(ro, 0.85, fade * 0.6);
	} else if (id == 9) { // seat
		c = seat_paint * (0.8 + 0.5 * m.g); ro = 0.50 + 0.25 * fade; float g = texture(leather, UV * 2.6).r; h += g * 0.0009 * (1.0 - far); c *= 0.75 + 0.45 * g;
		if (pleat > 0.0 && n0.y > 0.35) { float s = abs(fract(UV.x / pleat) - 0.5) * 2.0; h += 0.004 * (1.0 - pow(s, 5.0)); c *= 1.0 - 0.5 * smoothstep(0.90, 1.0, s); }
		float sag = smoothstep(0.30, 0.02, abs(UV.y)) * up; c = mix(c, c * 1.5 + 0.008, sag * 0.4); ro = mix(ro, 0.38, sag * 0.5);
		float split = fine.a * smoothstep(0.55, 0.75, big.g + 0.18 * chips) * chips * up; c = mix(c, vec3(0.28, 0.21, 0.12), clamp(split * 1.3, 0.0, 0.9)); h -= split * 0.001;
	} else if (id == 10) { // head lamp: a mirror behind fluted glass
		float r = length(UV); vec3 v = normalize((inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 q = UV - v.xy * 0.35; float ring = smoothstep(0.06, 0.0, abs(length(q) - 0.62)) * 0.3; float bulb = smoothstep(0.20, 0.10, length(q)); float fl = 0.5 + 0.5 * sin(UV.x * 38.0);
		c = mix(vec3(0.30, 0.30, 0.29), vec3(0.62, 0.61, 0.57), smoothstep(1.0, 0.2, length(q)) * (0.7 + 0.3 * fl)) + ring; c = mix(c, vec3(0.75, 0.72, 0.60), bulb * 0.6); ro = 0.06; me = 0.55; sp = 0.8;
		h += fl * 0.0004; glow = vec3(1.0, 0.90, 0.70) * lamp * (0.25 + 0.35 * fl * smoothstep(1.0, 0.3, r) + 5.0 * smoothstep(0.42, 0.0, length(q))); dusty = 0.8;
	} else if (id == 11 || id == 12 || id == 20) { // red, amber, blue lenses
		vec3 k = id == 11 ? vec3(0.42, 0.010, 0.010) : (id == 12 ? vec3(0.55, 0.17, 0.010) : vec3(0.02, 0.05, 0.42));
		if (UV2.y > 6.5) { c = vec3(0.85, 0.16, 0.03); ro = 0.6; glow = c * (0.08 + lamp * 0.8); dusty = 0.0; }
		else { float g = abs(fract(UV.x * 7.0) - 0.5) + abs(fract(UV.y * 7.0) - 0.5); c = k * (0.55 + 0.6 * g); ro = 0.12; sp = 0.7; h += g * 0.0003; glow = id == 11 ? vec3(1.0, 0.03, 0.02) * (lamp * 0.5 + brake_lamp * 3.0) : vec3(0.0); dusty = 0.8; }
	} else if (id == 13) { // brake disc / mirror glass
		if (UV2.y > 8.5) { c = vec3(0.85); ro = 0.03 + 0.12 * m.g * dust; me = 1.0; dusty = 0.45; }
		else {
			float rho = length(UV); float a = atan(UV.x, UV.y) / 6.28318; c = vec3(0.42, 0.41, 0.40) * (0.85 + 0.3 * texture(mask, vec2(rho * 3.0, 0.3)).g); ro = 0.30; me = 1.0; can_rust = 0.35;
			float hole = 0.0;
			for (int k = 0; k < 3; k++) { float rk = 0.73 + float(k) * 0.095; float num = 26.0; float s = (fract(a * num + float(k) * 0.34) - 0.5) * 6.28318 * rk / num; hole = max(hole, smoothstep(0.034, 0.026, length(vec2(s, rho - rk)))); }
			hole *= step(0.5, w.x); c = mix(c, vec3(0.012), hole); me = mix(me, 0.0, hole); ro = mix(ro, 0.9, hole);
		}
	} else if (id == 14) { // exhaust: blue and straw near the port
		c = vec3(0.50, 0.49, 0.47); ro = 0.20 + 0.2 * m.g; me = 1.0; can_rust = 0.85;
		vec3 tint = mix(vec3(0.42, 0.30, 0.16), mix(vec3(0.34, 0.20, 0.30), vec3(0.16, 0.20, 0.34), smoothstep(0.55, 0.85, heat)), smoothstep(0.2, 0.6, heat)); c = mix(c, tint, smoothstep(0.05, 0.45, heat) * 0.85); ro = mix(ro, 0.42, heat);
	} else if (id == 15) { c = vec3(0.60, 0.36, 0.09); ro = 0.30; me = 0.95; greasy = 0.3;
	} else if (id == 16) { vec4 d = decal(cell, UV2); c = d.rgb * d.rgb; ro = 0.10; glow = c * (0.03 + lamp * 1.2); dusty = 0.25;
	} else if (id == 17) { // chain
		float s = (UV.x + chain_shift) / 0.0159; float pin = abs(fract(s) - 0.5); float outer = step(0.5, fract(s * 0.5)); bool sides = UV.y < 1.0 && false;
		float body = smoothstep(0.50, 0.36, pin + 0.10 * abs(UV2.x) / 0.0085 * 0.0); c = mix(vec3(0.030, 0.026, 0.022), mix(vec3(0.20, 0.17, 0.13), vec3(0.32, 0.27, 0.20), outer), body); c = mix(c, vec3(0.42), smoothstep(0.14, 0.08, pin) * 0.5);
		if (w.x < 0.5 && abs(UV2.x) < 0.0045) { c *= mix(0.12, 1.3, smoothstep(0.30, 0.16, pin)); }
		ro = 0.45; me = 0.8; can_rust = 0.7; greasy = 1.0; h += body * 0.0012 * (1.0 - far);
	} else if (id == 18) { // radiator, vents
		vec2 g = UV / vec2(0.0095, 0.0022); vec2 f = fwidth(g); float tube = smoothstep(0.30, 0.20, abs(fract(g.x) - 0.5)); float fin = 0.5 + 0.5 * sin(g.y * 6.28318); fin = mix(fin, 0.5, clamp(f.y * 1.5, 0.0, 1.0)); tube = mix(tube, 0.4, clamp(f.x * 1.5, 0.0, 1.0));
		c = vec3(0.018) + vec3(0.030) * fin + vec3(0.035) * tube; ro = 0.6; me = 0.3; dusty = 1.5;
	} else if (id == 19) { vec4 d = decal(cell, UV2); c = d.rgb * d.rgb; ro = 0.45; can_chip = 0.5; can_rust = 0.5; under = vec3(0.32); dusty = 1.2;
	} else { c = vec3(0.12, 0.10, 0.07); ro = 0.95; }
	// chips: stones from below and in front, rubbed edges
	float front = smoothstep(0.1, 0.9, -n0.z) * 0.10 + smoothstep(0.55, 0.15, at.y) * 0.06;
	float bare = 0.0;
	if (can_chip > 0.0) {
		float f = fine.g * 0.55 + m.g * 0.45 + edge * (0.10 + 0.22 * m.g) + front; float cut = 0.91 - 0.31 * chips * can_chip; bare = smoothstep(cut, cut + 0.03, f);
		float scr = smoothstep(0.10, 0.45, texture(mask, vec2(p.z * 0.8 + p.x, p.y * 2.7 + p.z * 0.9)).a) * smoothstep(0.45, 0.62, big.g) * chips * 0.7 * can_chip;
		c = mix(c, c * 1.5 + 0.05, scr * 0.5); ro = mix(ro, 0.6, scr); coat *= 1.0 - scr;
		c = mix(c, under, bare); ro = mix(ro, 0.55, bare); coat *= 1.0 - bare; me = mix(me, 0.6, bare); h -= bare * 0.0002;
	}
	if (can_rust > 0.0) {
		float r = rust * can_rust; float f = m.g * 0.55 + big.g * 0.30 + fine.g * 0.15 + 0.14 * edge + 0.10 * (1.0 - ao) + 0.22 * bare * step(0.3, can_rust) + 0.10 * smoothstep(0.6, 0.1, at.y);
		float cut = 0.92 - 0.46 * r; float k = smoothstep(cut, cut + 0.07, f) * step(0.02, r); vec3 rc = mix(RUST_A, RUST_B, fine.g * 0.6 + m.g * 0.4);
		if (id == 3) { k *= 0.35 + 0.65 * smoothstep(0.42, 0.62, fine.g); }  // chrome pits in dots first
		c = mix(c, rc, k); me *= 1.0 - k; ro = mix(ro, 0.90, k); coat *= 1.0 - k; h += k * fine.g * 0.0003;
	}
	if (greasy > 0.0) { float k = clamp(oil * greasy * (smoothstep(0.75, 0.25, ao) * 0.9 + 0.55 * smoothstep(0.50, 0.70, big.g) * smoothstep(0.75, 0.35, at.y)), 0.0, 0.9); c = mix(c, vec3(0.016, 0.012, 0.008), k * 0.85); ro = mix(ro, 0.55, k); me *= 1.0 - k * 0.8; }
	// dust lies on top, in corners, and is thrown up from the wheels
	float low = smoothstep(0.75, 0.10, at.y);
	float du = dust * dusty * clamp(up * (0.35 + 0.9 * smoothstep(0.35, 0.65, m.g)) + (1.0 - ao) * 0.45 + low * (0.15 + 0.75 * smoothstep(0.38, 0.66, big.g * 0.6 + m.g * 0.4)) + 0.10 * big.g, 0.0, 1.0);
	du *= 1.0 - 0.7 * wetness;
	c = mix(c, DUST * (0.75 + 0.5 * fine.g), clamp(du, 0.0, 1.0) * 0.55); ro = mix(ro, 0.93, clamp(du * 1.1, 0.0, 1.0) * 0.8); me *= 1.0 - clamp(du, 0.0, 1.0) * 0.55; coat *= 1.0 - clamp(du * 1.2, 0.0, 1.0);
	c *= mix(1.0, 0.55, wetness * 0.35 * (1.0 - me)); ro = mix(ro, ro * 0.35, wetness * (0.4 + 0.6 * up));
	NORMAL = bumped(normalize(NORMAL), VERTEX, h * 1.0);
	ALBEDO = clamp(c * mix(0.55, 1.0, ao), vec3(0.0), vec3(0.92)); ROUGHNESS = clamp(ro, 0.04, 1.0); METALLIC = clamp(me, 0.0, 1.0); SPECULAR = sp;
	CLEARCOAT = coat * 0.8; CLEARCOAT_ROUGHNESS = 0.08 + 0.3 * fade; AO = ao; AO_LIGHT_AFFECT = 0.45; EMISSION = glow;
}
