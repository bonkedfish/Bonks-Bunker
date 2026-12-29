// Railway (D-227): one shader and ONE material for trains, rails, ties, signals and crossing gear. Vertex data from tools/rail/rail_model.py: COLOR = soft shadow, worn edge,
// rust nearness, material number / 255. UV by material (planks, ties: metres). UV2 = (piece number, colour zone), on lettering its place in the picture and UV = (how it varies, side).
// What makes each one its own: `look` (per node) + the MultiMesh custom data: x = seed, y = colour A + 32 x colour B, z = wear 0..1, w = 1 burned out + 2 no graffiti + 4 crossing lamps still blink.
// Textures: w_mask, assets/rail/{letters, graffiti}. A sister of car.gdshader, made for big flat steel that rusts in streaks from its seams.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;     // R streaks, G blotches, B rings, A cracks
uniform sampler2D letters : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D graffiti : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 look_own = vec4(0.0);
global uniform float wetness;
varying vec3 at;
varying vec3 nrm;
varying flat int id;
varying flat vec4 look;
varying flat vec3 col_a;
varying flat vec3 col_b;
varying float wup;

const vec3 RUST_A = vec3(0.060, 0.026, 0.016);
const vec3 RUST_B = vec3(0.185, 0.072, 0.030);
const vec3 DUST = vec3(0.255, 0.215, 0.160);
// linear: boxcar red, oxide, freight grey, hopper grey, tan, black, armour yellow, light grey, green, blue, dark blue, white, orange, maroon, galvanised, pale green
const vec3 PAINT[16] = vec3[](vec3(0.150, 0.036, 0.022), vec3(0.205, 0.075, 0.035), vec3(0.205, 0.210, 0.212), vec3(0.330, 0.325, 0.305), vec3(0.330, 0.255, 0.160), vec3(0.022, 0.022, 0.024), vec3(0.560, 0.300, 0.020), vec3(0.260, 0.270, 0.280),
	vec3(0.040, 0.105, 0.055), vec3(0.045, 0.130, 0.250), vec3(0.018, 0.040, 0.105), vec3(0.550, 0.540, 0.500), vec3(0.420, 0.120, 0.022), vec3(0.105, 0.022, 0.022), vec3(0.300, 0.310, 0.310), vec3(0.185, 0.260, 0.200));
const vec3 BOXES[8] = vec3[](vec3(0.045, 0.115, 0.215), vec3(0.030, 0.090, 0.085), vec3(0.420, 0.410, 0.380), vec3(0.230, 0.040, 0.026), vec3(0.055, 0.120, 0.060), vec3(0.020, 0.030, 0.075), vec3(0.360, 0.110, 0.025), vec3(0.200, 0.200, 0.195));

float h1(float n) { return fract(sin(n * 91.345 + 4.13) * 4373.55); }

void vertex() {
	at = VERTEX; nrm = NORMAL; look = look_own + INSTANCE_CUSTOM; id = int(COLOR.a * 255.0 + 0.5);
	int code = int(look.y + 0.5); col_a = PAINT[code % 32 % 16]; col_b = PAINT[(code / 32) % 16];
	wup = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	if (id == 10 && UV.x < 3.5 && (int(look.w + 0.5) / 2 % 2 == 1 || h1(look.x * 61.0 + mod(round(UV.y), 10.0) * 1.9) > 0.62)) { VERTEX = vec3(0.0); }  // nobody painted here
}

const mat2 TURN = mat2(vec2(0.966, 0.259), vec2(-0.259, 0.966));
vec4 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, TURN * p.zy) * w.x + texture(t, TURN * p.xz + 0.31) * w.y + texture(t, TURN * p.xy + 0.57) * w.z; }

vec3 bumped(vec3 n, vec3 v, float h) {
	vec3 px = dFdx(v); vec3 py = dFdy(v); vec3 r1 = cross(py, n); vec3 r2 = cross(n, px); float d = dot(px, r1);
	return normalize(abs(d) * n - sign(d) * (dFdx(h) * r1 + dFdy(h) * r2));
}

// Boards laid along uv.x, `wide` metres each; returns colour, height in a.
vec4 boards(vec2 uv, float wide, vec3 a, vec3 b, float seed) {
	float row = floor(uv.y / wide); float f = uv.y / wide - row; float r = h1(row * 1.7 + seed * 31.0); float w = fwidth(uv.y / wide);
	vec4 g = texture(mask, vec2(uv.y * 0.9 + r * 7.0, uv.x * 0.13 + r * 3.0)); vec4 g2 = texture(mask, vec2(uv.y * 3.1 + r, uv.x * 0.35 + r));
	vec3 c = mix(a, b, clamp(0.25 + 0.6 * g.r + 0.45 * (g2.g - 0.4) + 0.35 * (r - 0.5), 0.0, 1.0));
	float gap = smoothstep(0.0, 0.035 + w, f) * smoothstep(1.0, 0.965 - w, f);
	c *= mix(0.30, 1.0, gap); c *= 1.0 - 0.35 * smoothstep(0.35, 0.8, g2.a);
	return vec4(c, gap * 0.004 + g2.g * 0.0012);
}

void fragment() {
	float seed = look.x; float wear = clamp(look.z, 0.0, 1.0); int fl = int(look.w + 0.5); bool burned = fl % 2 == 1; bool clean = (fl / 2) % 2 == 1; bool live = fl / 4 == 1;
	vec3 n0 = normalize(nrm); vec3 w = pow(abs(n0), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 p = at + vec3(seed * 17.31, 0.0, seed * 25.53);
	vec4 m = tri(mask, p * 0.62, w); vec4 big = tri(mask, p.zxy * 0.17 + 0.4 + seed, w); vec4 fine = tri(mask, p.yzx * 2.9, w);
	float ao = COLOR.r; float edge = COLOR.g; float seam = COLOR.b; float up = clamp(wup, 0.0, 1.0); float side = 1.0 - abs(n0.y); float dist = clamp(-VERTEX.z / 30.0, 0.0, 1.0);
	vec2 flat_uv = abs(n0.x) > abs(n0.z) ? vec2(at.z, at.y) : vec2(at.x + 3.7, at.y);
	float run = texture(mask, vec2(flat_uv.x * 0.42 + seed * 3.1, flat_uv.y * 0.07 + seed)).r; float run2 = texture(mask, vec2(flat_uv.x * 1.3 + seed * 5.3, flat_uv.y * 0.15 + 0.4)).r;
	vec3 c = vec3(0.4); float ro = 0.6; float me = 0.0; float sp = 0.5; float h = 0.0; float can_rust = 0.0; float dusty = 1.0; float glow = 0.0; vec3 gc = vec3(0.0);
	int vary = 0;
	if (id == 0 || id == 18 || id == 9 || id == 10 || id == 25) { // painted steel and what is painted on it
		int base = id == 0 ? (UV2.y > 0.5 ? 4 : 0) : (id == 18 ? 1 + int(UV2.y + 0.5) : int(UV.y + 0.5) / 10); float at_side = mod(round(UV.y), 10.0);
		c = base == 0 ? col_a : (base == 4 ? col_b : (base == 3 ? mix(col_b, vec3(0.34, 0.34, 0.33), 0.55) * 0.72 : BOXES[int(h1(seed * 7.0 + float(base) * 3.3) * 7.999)]));
		if (id == 25) { c = vec3(0.52, 0.51, 0.47); }
		ro = 0.55; can_rust = id == 25 ? 0.7 : 1.0;
		float lum = dot(c, vec3(0.3, 0.55, 0.15));
		float bleach = clamp(0.35 + 0.5 * wear + 0.5 * (big.g - 0.4), 0.0, 1.0); c = mix(c, c * 0.70 + vec3(lum) * 0.42 + 0.020, bleach * (0.45 + 0.55 * up)); // chalked by the sun
		c *= 0.86 + 0.30 * m.g;
		if (id == 9) {
			vary = int(UV.x + 0.5); vec2 q = UV2; float k = floor(h1(seed * 23.0 + 0.37) * 7.999);
			if (vary == 2) { q.y += k * (UV2.y > 0.249 ? 0.0625 : 0.03125); }
			if (vary == 5) { q.y += floor(h1(seed * 23.0 + at_side * 5.1) * 7.999) * (UV2.y > 0.249 ? 0.0625 : 0.03125); }
			vec4 d = texture(letters, q); float dl = dot(d.rgb, vec3(0.33)) - dot(c, vec3(0.33)); if (abs(dl) < 0.10 && vary == 1) { d.rgb = dot(c, vec3(0.33)) < 0.22 ? vec3(0.62, 0.60, 0.55) : vec3(0.02); } float worn = smoothstep(0.92, 0.62, fine.g * 0.35 + m.g * 0.50 + 0.30 * wear);
			c = mix(c, d.rgb * (0.80 + 0.3 * m.g), d.a * worn * 0.94);
		} else if (id == 10) {
			vary = int(UV.x + 0.5);
			if (vary == 4) { vec4 d = texture(letters, UV2 + vec2(floor(h1(seed * 41.0 + at_side) * 7.999) * 0.125, 0.0)); c = mix(c, d.rgb, d.a * step(h1(seed * 47.0 + at_side), 0.6) * 0.8); }
			else { float k = floor(h1(seed * 53.0 + at_side * 2.3) * 7.999); vec4 d = texture(graffiti, UV2 * vec2(1.0, 2.0) + vec2(mod(k, 2.0) * 0.5, floor(k * 0.5) * 0.25));
				c = mix(c, mix(d.rgb, vec3(dot(d.rgb, vec3(0.33))), 0.18) * (0.72 + 0.35 * m.g), d.a * smoothstep(0.95, 0.70, fine.g * 0.4 + m.g * 0.45 + 0.22 * wear) * 0.93); }
		}
	} else if (id == 1) { // ties, timbers: dark creosote, grey where the sun got it, split
		vec4 b = boards(vec2(UV.x, UV.y), 9.0, vec3(0.050, 0.036, 0.026), vec3(0.165, 0.140, 0.112), seed + UV2.x);
		float split = smoothstep(0.35, 0.75, texture(mask, vec2(UV.y * 1.9 + seed * 3.0, UV.x * 0.16 + seed)).a); c = mix(b.rgb, vec3(0.012), split * 0.8); h = b.a - split * 0.006; ro = 0.95; sp = 0.2;
		c *= 0.8 + 0.5 * h1(seed * 3.0); dusty = 0.7;
	} else if (id == 2 || id == 14) { // concrete: ties, crossing panels
		c = vec3(0.140, 0.126, 0.106) * (0.66 + 0.6 * m.g) * (0.86 + 0.28 * fine.g); if (id == 14) { c *= 0.72; c *= 1.0 - 0.5 * smoothstep(0.35, 0.8, big.g) * 0.8; }
		c *= 1.0 - 0.55 * m.a; ro = 0.93; sp = 0.3; h = fine.g * 0.0012 - m.a * 0.002; c = mix(c, vec3(0.140, 0.075, 0.042), smoothstep(0.25, 0.9, seam) * 0.65 + 0.12 * run2);
	} else if (id == 3) { // rail: brown, its head dull from years without a train, still smoother in the middle
		vec3 rc = mix(RUST_A * 1.15, RUST_B * 0.95, clamp(fine.g * 0.9 + m.g * 0.5 - 0.25, 0.0, 1.0)); float head = smoothstep(0.75, 0.97, n0.y) * step(0.5, UV2.x);
		float shine = head * (0.40 + 0.35 * m.r) * (1.0 - 0.75 * smoothstep(0.42, 0.62, m.g * 0.6 + big.g * 0.4)); c = mix(rc, vec3(0.34, 0.30, 0.27), shine); me = shine * 0.9; ro = mix(0.93, 0.42, shine); h = (1.0 - shine) * fine.g * 0.0009; dusty = 0.35;
	} else if (id == 4) { c = mix(RUST_A, RUST_B, clamp(fine.g * 0.9 + m.g * 0.5 - 0.2, 0.0, 1.0)); ro = 0.92; h = fine.g * 0.0012; dusty = 0.7;
	} else if (id == 5) { c = mix(vec3(0.030, 0.027, 0.025), vec3(0.085, 0.052, 0.034), smoothstep(0.35, 0.70, m.g * 0.6 + big.g * 0.4 + 0.2 * seam)); ro = 0.88; h = fine.g * 0.0008; c = mix(c, vec3(0.010), smoothstep(0.55, 0.75, big.r) * 0.6);
	} else if (id == 6) { // wheel: rusty plate, tread and flange once bright
		float rr = length(vec2(at.y, fract(at.z))); c = mix(RUST_A * 1.2, RUST_B * 0.9, clamp(fine.g + m.g * 0.4 - 0.25, 0.0, 1.0)); float tread = smoothstep(0.35, 0.05, abs(n0.x)); c = mix(c, vec3(0.235, 0.200, 0.175), tread * 0.55 * (1.0 - smoothstep(0.5, 0.7, m.g))); me = tread * 0.5; ro = mix(0.92, 0.5, tread); dusty = 0.5;
	} else if (id == 7) { // plank lining: UV2.y > 0.5 = a wall (boards lie along x)
		vec4 b = UV2.y > 0.5 ? boards(UV + vec2(UV2.x * 13.0, 0.0), 0.135, vec3(0.120, 0.080, 0.046), vec3(0.290, 0.210, 0.130), UV2.x) : boards(UV + vec2(UV2.x * 13.0, 0.0), 0.16, vec3(0.085, 0.062, 0.042), vec3(0.215, 0.165, 0.115), UV2.x);
		c = b.rgb * (0.65 + 0.6 * m.g); h = b.a; ro = 0.88; sp = 0.3; float scr = smoothstep(0.45, 0.8, texture(mask, UV * vec2(0.4, 1.2) + 0.2).r); c = mix(c, c * 1.7 + 0.01, scr * 0.35); c = mix(c, vec3(0.020, 0.014, 0.010), smoothstep(0.58, 0.78, big.g) * 0.6); dusty = 0.8;
	} else if (id == 8 || id == 23) { c = vec3(0.205, 0.205, 0.200) * (0.78 + 0.35 * m.g); me = 0.15; ro = 0.72; can_rust = id == 8 ? 0.9 : 0.15; float sp_ = floor(h1(floor(at.x * 9.0) + floor(at.z * 9.0) * 7.0) * 3.0) * 0.008; c += sp_;
	} else if (id == 11) { c = vec3(0.016, 0.019, 0.021); ro = 0.14 + 0.5 * m.g * wear; sp = 0.65; float cr = smoothstep(0.25, 0.6, texture(mask, at.xy * 0.9 + seed).a) * step(0.4, h1(seed * 9.0 + UV2.x)); c = mix(c, vec3(0.30, 0.32, 0.32), cr * 0.7); dusty = 0.6;
	} else if (id == 12) { // lamps: UV2.x 0 = clear, 0.2..0.8 = red crossing lamp (left / right by the half), 1 = signal green, 1.2 amber, 1.4 red
		float k = UV2.x; vec3 t = k < 0.1 ? vec3(0.42, 0.41, 0.37) : (k < 0.9 ? vec3(0.300, 0.012, 0.010) : (k < 1.1 ? vec3(0.010, 0.150, 0.085) : (k < 1.3 ? vec3(0.350, 0.160, 0.010) : vec3(0.300, 0.012, 0.010))));
		vec2 g = at.xy * 34.0; float f = abs(fract(g.x) - 0.5) + abs(fract(g.y) - 0.5); c = t * (0.35 + 0.5 * f); ro = 0.18 + 0.3 * m.g; sp = 0.65; h = f * 0.0005; dusty = 0.7;
		if (live && k > 0.1 && k < 0.9) { float ph = fract(TIME * 0.75 + (k < 0.5 ? 0.0 : 0.5)); float on = smoothstep(0.0, 0.10, ph) * smoothstep(0.58, 0.48, ph) * step(0.16, h1(floor(TIME * 9.0) + 0.3)); glow = on; gc = vec3(1.0, 0.040, 0.020) * (0.55 + 0.45 * f); }
	} else if (id == 13) { c = vec3(0.020, 0.0195, 0.019) * (0.8 + 0.6 * m.g); ro = 0.86; sp = 0.3; float cr = smoothstep(0.3, 0.7, m.a); c *= 1.0 - 0.6 * cr; h = -cr * 0.002; c = mix(c, vec3(0.085, 0.080, 0.072), up * (0.25 + 0.5 * big.g)); dusty = 0.8;
	} else if (id == 15) { // grain, wet and sprouting in places
		vec4 g = texture(mask, at.xz * 5.3); vec4 g2 = texture(mask, at.zx * 11.0 + 0.3); c = mix(vec3(0.270, 0.150, 0.045), vec3(0.460, 0.300, 0.105), clamp(g2.g * 1.2 - 0.1, 0.0, 1.0)); c = mix(c, vec3(0.060, 0.050, 0.030), smoothstep(0.50, 0.68, big.g) * 0.8); h = g2.g * 0.004; ro = 0.95; sp = 0.2; dusty = 0.2;
	} else if (id == 16) { vec4 g = texture(mask, at.xz * 2.7); vec4 g2 = texture(mask, at.zx * 7.0 + 0.2); c = vec3(0.012) + 0.022 * g2.g; h = g2.g * 0.018 + g.g * 0.02; ro = 0.55 + 0.4 * g.g; sp = 0.55; c = mix(c, vec3(0.075, 0.066, 0.052), smoothstep(0.52, 0.70, big.g) * 0.7); dusty = 0.35;
	} else if (id == 17) { // a sign: UV2 = its place in the picture, UV.y = back side when 1
		vec4 d = texture(letters, UV2); c = UV.y > 0.5 ? vec3(0.24, 0.245, 0.24) : d.rgb * (0.82 + 0.25 * m.g); ro = 0.5; can_rust = 0.75; c = mix(c, c * vec3(0.72, 0.62, 0.50), 0.5 * big.g);
	} else if (id == 19) { float k = h1(floor(UV2.x * 97.0) + seed * 11.0); c = k < 0.33 ? vec3(0.150, 0.135, 0.090) : (k < 0.66 ? vec3(0.085, 0.100, 0.125) : vec3(0.200, 0.060, 0.045)); vec2 q = at.xz * 160.0; c *= 0.75 + 0.5 * m.g; h = 0.0004 * sin(q.x) * sin(q.y) * (1.0 - dist); ro = 0.96; sp = 0.2;
	} else if (id == 20) { // steel with holes / slats: UV2.y 1 = punched sheet, 0 = louvres
		bool punched = UV2.y > 0.5; if (punched) { ao = mix(ao, 1.0, 0.75); } vec3 base = punched ? mix(col_b, vec3(0.34, 0.34, 0.33), 0.55) : vec3(0.050, 0.047, 0.044); float wy = fwidth(flat_uv.y); float wx = fwidth(flat_uv.x);
		if (punched) { vec2 q = flat_uv * vec2(16.0, 16.0); q.x += 0.5 * mod(floor(q.y), 2.0); float r = length(fract(q) - 0.5); float hole = smoothstep(0.34, 0.26, r); float k = clamp(max(wx, wy) * 16.0 * 1.4, 0.0, 1.0); c = base * mix(mix(1.0, 0.06, hole), 0.72, k); }
		else { float l = fract((abs(n0.y) > 0.6 ? length(at.xz) : flat_uv.y) * 17.0); float s_ = smoothstep(0.0, 0.5, l); float k = clamp(wy * 17.0 * 1.3, 0.0, 1.0); c = mix(base * mix(0.10, 2.0, s_), base * 1.05, k); }
		ro = 0.7; me = 0.25; can_rust = 0.85;
	} else if (id == 21) { c = vec3(0.045, 0.043, 0.041) * (0.7 + 0.8 * m.g); ro = 0.72; float split = smoothstep(0.62, 0.72, fine.a * 0.4 + big.g * 0.6); c = mix(c, vec3(0.28, 0.21, 0.11), split * 0.8);
	} else if (id == 22) { c = mix(vec3(0.150, 0.160, 0.140), vec3(0.085, 0.088, 0.080), m.g); ro = 0.7; can_rust = 0.35;
	} else if (id == 27) { // ploughed up earth, grass growing over it
		c = mix(vec3(0.075, 0.056, 0.036), vec3(0.150, 0.118, 0.078), m.g) * (0.8 + 0.4 * fine.g); c = mix(c, mix(vec3(0.075, 0.078, 0.030), vec3(0.150, 0.140, 0.062), fine.g), smoothstep(0.44, 0.60, big.g * 0.55 + m.g * 0.45) * smoothstep(0.3, 0.8, up)); ro = 1.0; sp = 0.15; h = fine.g * 0.008; dusty = 0.0;
	} else if (id == 24) { c = mix(vec3(0.090, 0.055, 0.032), vec3(0.150, 0.110, 0.070), m.g); c = mix(c, RUST_A, smoothstep(0.5, 0.7, big.g)); c = mix(c, vec3(0.050, 0.060, 0.022), smoothstep(0.55, 0.75, fine.g * 0.4 + m.g * 0.6) * (1.0 - 0.5 * ao)); ro = 1.0; sp = 0.15; h = fine.g * 0.006; dusty = 0.2;
	}
	if (can_rust > 0.0 && !burned) { // from the seams and edges in, then down in streaks, blisters on the flat
		float r = clamp(0.12 + wear * 0.95, 0.0, 1.0) * can_rust; float n = m.g * 0.42 + big.g * 0.36 + fine.g * 0.22;
		float f = n + 0.30 * edge * (0.4 + 0.6 * r) + 0.28 * seam + 0.10 * (1.0 - ao) + 0.09 * up; float cut = 1.00 - 0.42 * r; float k = smoothstep(cut, cut + 0.05, f); float halo = smoothstep(cut - 0.09, cut + 0.01, f);
		vec3 rc = mix(RUST_A, RUST_B, clamp(fine.g * 0.8 + m.g * 0.5 - 0.15, 0.0, 1.0)); rc = mix(rc, vec3(0.250, 0.112, 0.048), smoothstep(0.62, 0.80, fine.g) * 0.55);
		float st = side * smoothstep(0.35, 0.85, run * 0.65 + run2 * 0.35 + 0.25 * (big.g - 0.4)) * r * (0.35 + 0.65 * smoothstep(0.35, 0.65, big.r + m.g * 0.4));
		c = mix(c, c * vec3(0.60, 0.42, 0.30) + vec3(0.040, 0.014, 0.004), clamp(st * 0.95 + halo * 0.60, 0.0, 0.92)); c = mix(c, rc, k); ro = mix(ro, 0.93, k); me *= 1.0 - k; h += k * (fine.g - 0.5) * 0.0024;
		float chip = smoothstep(0.80, 0.86, fine.g * 0.5 + m.g * 0.4 + 0.25 * edge); c = mix(c, vec3(0.115, 0.072, 0.050), chip * (1.0 - k) * 0.8 * can_rust);
	}
	if (burned && id != 16 && id != 24) {
		float n = m.g * 0.5 + big.g * 0.5; vec3 bc = mix(vec3(0.050, 0.033, 0.026), mix(RUST_A * 1.6, vec3(0.265, 0.110, 0.048), fine.g), smoothstep(0.34, 0.60, n + 0.12 * up)); bc = mix(bc, vec3(0.30, 0.275, 0.250), smoothstep(0.56, 0.74, n * 0.7 + fine.g * 0.3 + 0.12 * up) * 0.7);
		bc = mix(bc, vec3(0.015), smoothstep(0.60, 0.28, n + 0.25 * up) * 0.85); bc = mix(bc, vec3(0.012), side * smoothstep(0.4, 0.8, run) * 0.6); bool wood = id == 1 || id == 7 || id == 19 || id == 21; c = wood ? vec3(0.014) + 0.02 * fine.g : mix(bc, c * 0.5, 0.18); ro = 0.95; me = 0.0; sp = 0.25; dusty = 0.3; glow = 0.0;
	}
	// dirt: what the wheels threw up low on the body, dust on tops and in corners, soot
	float low = smoothstep(2.1, 0.7, at.y + 0.9 * (m.g - 0.5)) * step(0.2, at.y) * (id == 0 || id == 18 || id == 9 || id == 10 ? 1.0 : 0.35);
	float du = dusty * clamp(up * (0.20 + 0.75 * smoothstep(0.35, 0.68, m.g)) + (1.0 - ao) * 0.35 + low * (0.25 + 0.7 * smoothstep(0.3, 0.65, big.g * 0.5 + m.g * 0.5)) + side * 0.22 * smoothstep(0.55, 0.9, run2), 0.0, 1.0); du *= 1.0 - 0.6 * wetness;
	c = mix(c, mix(DUST, vec3(0.105, 0.085, 0.062), low * 0.6) * (0.75 + 0.5 * fine.g), du * 0.50); ro = mix(ro, 0.96, du * 0.8); me *= 1.0 - du * 0.6;
	float lv = up * smoothstep(0.86, 0.55, ao) * smoothstep(0.50, 0.62, fine.g * 0.5 + m.g * 0.5) * (id == 7 || id == 1 || id == 2 || id == 3 ? 0.35 : 0.8); c = mix(c, mix(vec3(0.095, 0.058, 0.028), vec3(0.050, 0.068, 0.024), smoothstep(0.42, 0.6, big.g)), lv * 0.85); ro = mix(ro, 1.0, lv);
	c *= mix(1.0, 0.55, wetness * 0.38 * (1.0 - me)); ro = mix(ro, ro * 0.35, wetness * (0.30 + 0.70 * up));
	NORMAL = bumped(normalize(NORMAL), VERTEX, h * (1.0 - 0.8 * dist));
	ALBEDO = clamp(c * mix(0.40, 1.0, ao), vec3(0.0), vec3(0.90)); ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = clamp(me, 0.0, 1.0); SPECULAR = sp; AO = ao; AO_LIGHT_AFFECT = 0.45; EMISSION = gc * glow * 9.0;
}
