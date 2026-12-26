// Casino carpet (D-216): the patterned carpet of the Golden Loper (assets/casino/carpet.png, tile_m per repeat, UV in metres), with
// what sixty years and one apocalypse did to it: traffic lanes worn grey (vertex colour r), big soft stains, dust in the corners (b).
// D-217 `wear` (0 = none): the walked lines a little flatter, old spills, cigarette burns; placed by model space (x, z in metres).
shader_type spatial;
uniform sampler2D pattern : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float tile_m = 3.4;
uniform float wear = 0.0;
varying vec2 at;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() { at = VERTEX.xz; }
void fragment() {
	vec3 c = texture(pattern, UV / tile_m).rgb;
	float n = texture(noise, UV / 7.3).r;
	float n2 = texture(noise, UV.yx / 2.1).r;
	float worn = clamp(COLOR.r * smoothstep(0.15, 0.95, n * 0.65 + n2 * 0.35), 0.0, 1.0);
	c = mix(c, vec3(dot(c, vec3(0.35))) + vec3(0.05, 0.035, 0.03), worn * 0.32);
	c *= 1.0 - 0.22 * smoothstep(0.55, 0.95, texture(noise, UV / 11.0 + 0.37).r);
	c *= 1.25;
	c = mix(c, vec3(0.16, 0.12, 0.09), COLOR.b * n2 * 0.7);
	if (wear > 0.0) {
		float lane = smoothstep(0.45, 1.0, COLOR.r) * wear;   // pile trodden flat: less contrast, the same lightness
		c = mix(c, mix(vec3(dot(c, vec3(0.30, 0.55, 0.15))), c, 0.72) * 0.93 + vec3(0.014, 0.010, 0.008), lane * (0.30 + 0.45 * n2));
		float px = fwidth(at.x) + fwidth(at.y);
		vec2 g = at / 1.9; vec2 id = floor(g); float a = hash(id + 5.0);
		if (a < 0.30) {   // an old spill, a darker rim round it
			vec2 o = (vec2(hash(id + 1.3), hash(id + 9.1)) - 0.5) * 0.55; vec2 q = (fract(g) - 0.5 - o) * 1.9; float R = 0.07 + 0.13 * hash(id + 2.2);
			float d = length(q) - R * (0.72 + 0.75 * (texture(noise, at / 0.9).r - 0.2)); float w = 0.006 + px;
			c *= 1.0 - wear * (0.27 * smoothstep(w, -w, d) + 0.26 * smoothstep(0.012 + w, 0.0, abs(d)));
		}
		g = at / 0.62; id = floor(g); a = hash(id + 11.0);
		if (a < 0.13 && px < 0.02) {   // a cigarette burn
			vec2 o = (vec2(hash(id + 4.3), hash(id + 6.1)) - 0.5) * 0.8; vec2 q = (fract(g) - 0.5 - o) * 0.62; float t = a * 480.0; q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q; q.x *= 0.55;
			float l = length(q); c = mix(c, vec3(0.05, 0.026, 0.014), wear * 0.8 * smoothstep(0.011 + px, 0.004, l)); c = mix(c, vec3(0.008), wear * smoothstep(0.0055 + px * 0.5, 0.003, l));
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
