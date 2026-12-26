// HouseCommon (D-218) - shared by the generated houses' shaders (building_wall, house_trim, house_roof): cheap noise and
// window_look(), a window drawn on one flat quad that reads as a real one: the sash sits back in the wall (parallax), with
// meeting rail and muntins, dusty glass that mirrors the sky, curtains, blinds or a dark room behind it, broken and cracked
// panes. No textures, no geometry. Data: tools/map_import/house_windows.gd packs size, state and muntins into the vertex colour.

float hc_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float hc_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hc_hash(i), hc_hash(i + vec2(1.0, 0.0)), f.x), mix(hc_hash(i + vec2(0.0, 1.0)), hc_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 on a line of half width w at distance d, softened over one pixel (aa = fwidth of the coordinate); fades when too thin to see.
float hc_line(float d, float w, float aa) {
	return (1.0 - smoothstep(w - aa * 0.5, w + aa, d)) * clamp(w * 2.5 / max(aa, 0.0001), 0.0, 1.0);
}

// Outline of glass left in a frame: straight-edged teeth 0..1, mostly low, a few long. x = tooth number along the frame.
float hc_shards(float x, float seed) {
	float i = floor(x);
	float f = x - i;
	float a = hc_hash(vec2(i, seed));
	float b = hc_hash(vec2(i + 1.0, seed));
	float m = 0.2 + 0.6 * hc_hash(vec2(i, seed + 2.0));  // a valley or a point between
	float mid = hc_hash(vec2(i, seed + 4.0));
	mid = mid < 0.6 ? mid * 0.15 : mid;
	float v = f < m ? mix(a * a, mid, f / m) : mix(mid, b * b, (f - m) / (1.0 - m));
	return v;
}

struct WindowLook {
	vec3 albedo;
	float rough;
	float metal;
	float spec;
};

// p = metres from the window's middle (x along the wall, y up), h = half size, look = view ray slope into the wall
// (metres sideways per metre of depth), state 0 clear, 1 curtains, 2 blinds, 3 broken, 4 cracked, 5 soaped or papered over, 6 shop, 7 lace;
// bars 0 one over one, 1 two over two, 2 six over six, 3 one pane; rnd 0..1; sash = the frame's paint.
WindowLook window_look(vec2 p, vec2 h, vec2 look, int state, int bars, float rnd, vec3 sash) {
	WindowLook w;
	vec2 aa = fwidth(p);
	float px = max(aa.x, aa.y);
	look = clamp(look, vec2(-4.0), vec2(4.0));
	w.metal = 0.0;
	w.spec = 0.5;
	// the reveal: the wall's thickness round the sash
	vec2 q = p + look * 0.07;
	vec2 over = abs(q) - h;
	if (max(over.x, over.y) > 0.0) {
		float under = q.y > h.y ? 0.35 : (q.y < -h.y ? 0.95 : 0.6);  // dark under the head, light on the sill
		w.albedo = sash * under * 0.8;
		w.rough = 0.8;
		return w;
	}
	// sash and muntins
	float rim = state == 6 ? 0.045 : 0.05;
	float bar = 0.011;
	float d = min(h.x - abs(q.x), h.y - abs(q.y));
	float wood = 1.0 - smoothstep(rim, rim + px, d);
	float edge_dark = smoothstep(rim + 0.03, rim, d) * 0.5;
	if (state == 6) {
		float n = max(1.0, floor(h.x * 2.0 / 1.15 + 0.5));
		float c = (fract((q.x + h.x) / (h.x * 2.0) * n + 0.5) - 0.5) * h.x * 2.0 / n;
		wood = max(wood, hc_line(abs(c), 0.02, px) * step(rim, d));
	} else if (bars != 3) {
		wood = max(wood, hc_line(abs(q.y), 0.024, px));
		float nx = bars == 0 ? 1.0 : (bars == 1 ? 2.0 : 3.0);
		if (h.x > 0.7) {  // twin window: a post in the middle, each half its own sash
			wood = max(wood, hc_line(abs(q.x), 0.05, px));
			q.x = abs(q.x) - h.x * 0.5;
			h.x *= 0.5;
		}
		if (nx > 1.0) {
			float c = (fract((q.x + h.x) / (h.x * 2.0) * nx + 0.5) - 0.5) * h.x * 2.0 / nx;
			wood = max(wood, hc_line(abs(c), bar, px));
			if (bars == 2) {
				wood = max(wood, hc_line(abs(abs(q.y) - h.y * 0.5), bar, px));
			}
		}
	}
	// what is behind the glass
	vec2 r = p + look * 0.22;
	float dusk = clamp(0.5 - r.y / h.y * 0.35, 0.1, 1.0);
	vec3 room = mix(vec3(0.012, 0.011, 0.011), vec3(0.07, 0.055, 0.042), dusk * dusk) * (0.6 + rnd * 0.8);
	vec2 far = p + look * 1.6;  // a doorway or a cupboard at the back of the room
	room *= 1.0 - 0.6 * step(abs(far.x - h.x * (rnd * 1.6 - 0.8)), 0.4) * step(far.y, h.y * 0.5);
	vec3 cloth = rnd < 0.25 ? vec3(0.5, 0.45, 0.36) : (rnd < 0.5 ? vec3(0.4, 0.2, 0.16) : (rnd < 0.75 ? vec3(0.27, 0.33, 0.33) : vec3(0.42, 0.36, 0.2)));
	if (state == 1) {
		float open = 0.25 + rnd * 0.55;  // how far apart they hang
		float sag = 0.06 * sin(r.y * 3.0 + rnd * 6.0);
		float cover = step(h.x * open + sag, abs(r.x + h.x * (rnd - 0.5) * 0.3));
		float fold = 0.6 + 0.4 * sin(r.x * 46.0 + sin(r.y * 2.0) * 1.5);
		room = mix(room, cloth * fold * (0.55 + 0.45 * dusk), cover);
	} else if (state == 7) {
		float half_way = step(r.y, h.y * (rnd - 0.35));
		float fold = 0.75 + 0.25 * sin(r.x * 38.0);
		room = mix(room, vec3(0.5, 0.48, 0.42) * fold, half_way * 0.75);
	} else if (state == 2) {
		float down = h.y * (1.0 - 2.0 * (0.35 + 0.65 * fract(rnd * 7.0)));
		float tilt = r.y + r.x * (fract(rnd * 13.0) - 0.5) * 0.25;
		float slat = fract(tilt / 0.05);
		float gone = step(0.93, hc_hash(vec2(floor(tilt / 0.05), rnd * 91.0)));
		float s = mix(0.72, smoothstep(0.0, 0.25, slat) * (1.0 - 0.45 * slat), clamp(1.5 - px / 0.02, 0.0, 1.0));
		room = mix(room, vec3(0.5, 0.47, 0.4) * s, step(down, tilt) * (1.0 - gone));
	} else if (state == 5) {
		if (rnd < 0.5) {  // soaped over, wiped in circles
			vec2 g = r * 3.2;
			float swirl = sin(length(fract(g + floor(g.yx) * 0.37) - 0.5) * 34.0 + hc_noise(g) * 5.0);
			room = mix(vec3(0.05), vec3(0.40, 0.40, 0.37), 0.62 + 0.13 * swirl * clamp(1.4 - px / 0.02, 0.0, 1.0) + 0.3 * (hc_noise(r * 4.0) - 0.5));
		} else {
			float sheet = hc_hash(floor(vec2(r.x + rnd, r.y) / vec2(0.42, 0.56)));
			float ln = 0.8 + 0.2 * step(0.45, fract(r.y / 0.035)) * clamp(1.5 - px / 0.012, 0.0, 1.0);
			room = vec3(0.36, 0.33, 0.26) * (0.8 + 0.2 * sheet) * ln;
		}
	} else if (state == 6) {
		room = mix(room * 0.5, vec3(0.055, 0.045, 0.036), step(r.y, -h.y * (0.45 + 0.4 * hc_hash(vec2(floor(r.x / 0.55), rnd * 17.0)))));  // things left in the shop window
	}
	// the glass
	float blot = hc_noise(q * vec2(5.0, 4.0) + rnd * 37.0);
	float low = clamp(0.5 - q.y / h.y * 0.5, 0.0, 1.0);
	float runs = smoothstep(0.55, 0.95, hc_noise(vec2(q.x * 22.0, q.y * 1.3 + rnd * 9.0)));
	float dirt = clamp(0.1 + low * 0.28 + blot * 0.32 - runs * 0.15 + edge_dark * 0.6, 0.0, 0.85);
	float glass = 1.0;
	float crack = 0.0;
	if (state == 3 || state == 4) {
		bool big = h.x > 0.6;  // plate glass; else a house sash, whose upper and lower pane break by themselves
		vec2 c = big ? q : vec2(q.x, abs(q.y) - h.y * 0.5);
		vec2 b = big ? h : vec2(h.x, h.y * 0.5);
		float side = big ? 0.0 : step(0.0, q.y);
		float s = rnd * 53.0 + side * 7.0;
		float m = min(b.x, b.y);
		vec2 hit = vec2((hc_hash(vec2(s, 1.0)) - 0.5) * b.x * 1.5, -b.y * (0.5 + 0.4 * hc_hash(vec2(s, 2.0))));
		if (state == 3 && (big || side == step(0.5, rnd))) {
			float t = m * (big ? 0.30 : 0.42);  // width of a tooth
			float at_x = hc_shards(c.x / t, s);
			float at_y = hc_shards(c.y / t, s + 11.0);
			vec2 from = b - abs(c);             // metres from the nearest upright and rail
			float corner = 1.0 + 1.3 * smoothstep(m * 0.9, 0.0, max(from.x, from.y));
			float teeth = max(m * (c.y < 0.0 ? 0.42 : 0.2) * at_x * corner - from.y, m * 0.26 * at_y * corner - from.x);
			// one bigger piece still in a corner, the lower ones more often
			vec2 k = vec2(hc_hash(vec2(s, 3.0)) < 0.5 ? -1.0 : 1.0, hc_hash(vec2(s, 4.0)) < 0.7 ? -1.0 : 1.0);
			vec2 span = b * vec2(0.7 + 0.8 * hc_hash(vec2(s, 5.0)), 0.6 + (big ? 0.6 : 1.1) * hc_hash(vec2(s, 6.0)));
			vec2 in_corner = (b - c * k) / span;
			float slab = (1.0 - in_corner.x - in_corner.y - 0.16 * (hc_shards((c.x - c.y) / t, s + 5.0) - 0.4)) * min(span.x, span.y) * 0.7;
			float left = max(teeth, slab);
			glass = smoothstep(0.0, px + 0.002, left);
			crack = glass * (1.0 - smoothstep(0.003, 0.008 + px, left)) * 0.7;  // the cut edge catches light
			hit = b * k * vec2(0.75, 0.6);
		}
		// cracks: a few long ones that wander, no two the same length
		if (glass > 0.0) {
			vec2 v = c - hit;
			float len = length(v);
			float many = big ? 9.0 : 13.0;
			float ang = (atan(v.y, v.x) / 6.28319 + 0.5) * many + (hc_noise(vec2(len * 5.0 / m, s)) - 0.5) * 0.5;
			float spoke = mod(floor(ang), many);
			float off = fract(ang) - 0.2 - 0.6 * hc_hash(vec2(spoke, s));
			float reach = m * (0.3 + (big ? 2.6 : 1.7) * hc_hash(vec2(spoke, s + 3.0))) * step(0.42, hc_hash(vec2(spoke, s + 9.0)));
			crack = max(crack, glass * hc_line(abs(off) * len * 6.28319 / many, 0.0018, px) * (1.0 - smoothstep(reach * 0.85, reach + 0.001, len)));
		}
	}
	vec3 pane = mix(room, vec3(0.24, 0.23, 0.20), dirt * (state == 6 ? 0.14 : 0.26));
	pane = mix(pane, vec3(0.62, 0.66, 0.64), crack * 0.6);
	w.albedo = mix(room * 0.8, pane, glass);
	w.rough = mix(1.0, mix(0.07, 0.5, dirt), glass);
	w.metal = glass * mix(0.15, 0.03, dirt);
	w.spec = mix(0.1, 0.38, glass);  // kept low: nothing shades the mirrored sky here, and bright glass reads as board
	w.albedo *= 1.0 - edge_dark * 0.6;
	float chip = smoothstep(0.62, 0.75, hc_noise(p * vec2(31.0, 9.0) + rnd * 71.0));
	w.albedo = mix(w.albedo, mix(sash * 0.85, vec3(0.3, 0.25, 0.2), chip * 0.7), wood);
	w.rough = mix(w.rough, 0.75, wood);
	w.metal *= 1.0 - wood;
	w.spec = mix(w.spec, 0.4, wood);
	return w;
}
