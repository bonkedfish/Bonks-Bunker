// club_led - D-216 the LED screens of the club: the dance floor (floor_mode, big frosted tiles) and the wall behind the DJ (small pixels).
// Pictures are drawn from the beat: 0 breathing glow, 1 checker / bars, 2 rings, 3 waves, 4 chevrons, 5 the wrapped sweet of the sign.
// Tiles swap colour only on the beat and keep about the same brightness, so nothing flickers. calm 1 = no beat at all, slow waves.
// D-217 wear: the floor's frosted glass is scratched, two tiles have a tired lamp; the wall misses a few pixels.
shader_type spatial;
render_mode cull_back;
uniform bool floor_mode = true;
uniform vec2 cells = vec2(14.0, 10.0);
uniform vec2 aspect = vec2(1.4, 1.0);
uniform float beat = 0.0;
uniform float pulse = 0.0;
uniform float power = 1.0;
uniform float energy = 0.7;
uniform float calm = 0.0;
uniform float wear = 0.0;
uniform int mode = 1;
uniform vec3 col_a : source_color = vec3(1.0, 0.1, 0.5);
uniform vec3 col_b : source_color = vec3(0.3, 0.1, 1.0);
uniform vec3 col_c : source_color = vec3(0.1, 0.7, 1.0);

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
vec3 pick(float v) { v = fract(v) * 3.0; return v < 1.0 ? mix(col_a, col_b, v) : v < 2.0 ? mix(col_b, col_c, v - 1.0) : mix(col_c, col_a, v - 2.0); }

vec3 picture(vec2 uv, vec2 id) {
	vec2 p = (uv - 0.5) * aspect * 2.0;
	float step_beat = floor(beat);
	float slow = beat * 0.25;
	if (mode == 0) return pick(length(p) * 0.15 - slow * 0.25) * (0.3 + 0.25 * sin(slow * 1.57 + length(p) * 2.0));
	if (mode == 1) {
		if (floor_mode) {
			float c = mod(id.x + id.y + step_beat, 2.0);
			float r = h1(id + step_beat * 7.0);
			return c > 0.5 ? pick(step_beat * 0.125 + floor(id.x * 0.25) * 0.08) : pick(step_beat * 0.125 + 0.4) * (0.12 + 0.5 * step(0.8, r));
		}
		float col = floor(uv.x * 40.0);
		float m = abs(col - 19.5);
		float eighth = floor(beat * 2.0);
		float hgt = mix(h1(vec2(m, eighth)), h1(vec2(m, eighth + 1.0)), fract(beat * 2.0));
		hgt = (0.18 + 0.75 * hgt * (0.55 + 0.45 * pulse)) * mix(1.0, 0.45, m / 20.0) * energy;
		float d = abs(uv.y - 0.5) * 2.0;
		float gap = step(0.18, fract(uv.x * 40.0));
		return pick(m * 0.03 + slow * 0.06) * step(d, hgt) * gap * (0.7 + 0.8 * d) + col_b * 0.05;
	}
	if (mode == 2) {
		float r = length(p) * 1.6 - beat * 0.5;
		float w = smoothstep(0.35, 0.0, abs(fract(r) - 0.5));
		return pick(floor(r) * 0.21) * w * (0.75 + 0.5 * pulse);
	}
	if (mode == 3) {
		float v = sin(p.x * 2.3 + slow * 1.9) + sin(p.y * 2.9 - slow * 1.3) + sin((p.x + p.y) * 1.7 + slow);
		return pick(v * 0.13 + slow * 0.05) * (0.25 + 0.55 * smoothstep(-0.4, 1.6, v));
	}
	if (mode == 4) {
		float v = fract(p.x * 0.5 + abs(p.y) * 0.8 - beat * 0.25);
		return pick(floor(p.x * 0.5 + abs(p.y) * 0.8 - beat * 0.25) * 0.23) * smoothstep(0.5, 0.42, v) * (0.8 + 0.4 * pulse);
	}
	// the wrapped sweet, rays behind it
	float a = atan(p.y, p.x);
	float ray = step(0.5, fract(a / 6.28318 * 12.0 + slow * 0.12));
	vec3 c = mix(col_b, col_a, ray) * 0.16;
	float s = 1.0 + 0.1 * pulse;
	vec2 q = p / s;
	float t = 0.35 * sin(slow * 0.8);
	q = mat2(vec2(cos(t), -sin(t)), vec2(sin(t), cos(t))) * q;
	float body = length(q / vec2(0.62, 0.5)) - 1.0;
	vec2 w = vec2(abs(q.x) - 0.6, q.y);
	float wrap = max(abs(w.y) - (0.08 + w.x * 0.85), max(-w.x, w.x - 0.5 - 0.05 * sin(w.y * 26.0)));
	float stripe = step(0.5, fract((q.x + q.y * 0.6) * 2.2));
	if (body < 0.0) c = mix(col_a, vec3(1.0, 0.85, 0.9), stripe) * (1.0 - 0.5 * smoothstep(-0.5, 0.0, body)) + smoothstep(0.12, 0.0, length(q - vec2(-0.22, 0.24))) * 0.8;
	else if (wrap < 0.0) c = mix(col_c, vec3(0.9, 0.95, 1.0), step(0.55, fract(w.y / (0.08 + w.x * 0.85) * 2.5))) * 0.9;
	return c;
}

void fragment() {
	vec2 g = UV * cells;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	vec2 fw = fwidth(g);
	vec3 c = picture((id + 0.5) / cells, id);
	float lit = 1.0 + (floor_mode ? 0.35 : 0.15) * pulse * (1.0 - calm);
	if (floor_mode) {
		float edge = max(abs(f.x), abs(f.y));
		float tile = 1.0 - smoothstep(0.45, 0.45 + max(fw.x, 0.02), edge);
		float glow = 0.62 + 0.38 * (1.0 - smoothstep(0.0, 0.62, length(f)));  // the lamp under the frosted glass
		if (wear > 0.0) {
			vec2 m = UV * cells * 0.52;  // metres
			float near = clamp(1.0 - fwidth(m.x) * 70.0, 0.0, 1.0);
			float s = smoothstep(0.7, 0.85, vn2(vec2(dot(m, vec2(0.86, 0.5)) * 140.0, dot(m, vec2(-0.5, 0.86)) * 3.0)));
			s = max(s, smoothstep(0.72, 0.86, vn2(vec2(dot(m, vec2(0.3, -0.95)) * 120.0, dot(m, vec2(0.95, 0.3)) * 2.6))));
			float used = smoothstep(0.25, 0.7, vn2(m * 1.3));
			glow *= 1.0 - (0.17 * s * near + 0.015) * used * wear;
			float corner = smoothstep(0.52, 0.62, length(max(abs(f) - 0.1, 0.0)) + (vn2(m * 40.0) - 0.5) * 0.12);
			glow *= 1.0 - 0.45 * corner * step(0.55, h1(id + 9.0)) * wear;
			if (id == vec2(3.0, 2.0) || id == vec2(10.0, 7.0)) glow *= 1.0 - 0.45 * min(wear, 1.0);
		}
		ALBEDO = mix(vec3(0.02), vec3(0.1), tile);
		EMISSION = c * tile * glow * lit * power;
		ROUGHNESS = mix(0.5, 0.14, tile);
		METALLIC = 0.0;
	} else {
		float px = max(fw.x, fw.y);
		float dotm = 1.0 - smoothstep(0.3, 0.46, length(f));
		float v = mix(dotm * 1.7, 1.0, smoothstep(0.25, 0.8, px));  // pixels melt together from afar
		if (wear > 0.0 && (h1(id + 77.0) < 0.004 || (id.y == 31.0 && id.x > 70.0 && id.x < 75.0))) v *= 1.0 - 0.9 * min(wear, 1.0);
		ALBEDO = vec3(0.01);
		EMISSION = c * v * lit * power;
		ROUGHNESS = 0.35;
	}
}
