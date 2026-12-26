// Casino path (D-216): the polished terrazzo walk of the Golden Loper: black and cream diamonds with brass strips, UV in metres. Dull where walked on.
// D-217 `wear` (0 = none): scratched and duller down the middle, a few hairlines in the tiles, dirt in the joints. mask = assets/casino/wear_mask.png.
shader_type spatial;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wear = 0.0;
void fragment() {
	vec2 p = vec2(UV.x + UV.y, UV.x - UV.y) * 0.7071 / 0.62;
	vec2 c = floor(p); vec2 f = abs(fract(p) - 0.5);
	float k = mod(c.x + c.y, 2.0);
	float n = texture(noise, UV * 0.31).r; float vein = smoothstep(0.035, 0.0, abs(texture(noise, UV * 0.17 + c * 0.13).r - 0.5));
	float chip = step(0.62, texture(noise, UV * 9.0).r) * 0.12;
	vec3 dark = vec3(0.030, 0.022, 0.028) + vein * vec3(0.16, 0.10, 0.04) + chip * 0.5;
	vec3 light = vec3(0.46, 0.36, 0.24) - vein * vec3(0.12, 0.13, 0.12) + chip;
	float e = max(f.x, f.y); float w = fwidth(p.x) + 0.012; float strip = smoothstep(0.5 - w - 0.006, 0.5 - 0.004, e);
	ALBEDO = mix(mix(dark, light, k), vec3(0.75, 0.52, 0.2), strip) * (0.75 + 0.35 * n);
	float sc = 0.0; float walked = 0.0;
	if (wear > 0.0) {
		vec4 m = texture(mask, UV / 1.6); vec4 b = texture(mask, UV.yx / 6.1);
		walked = smoothstep(0.30, 0.65, b.b * 0.5 + b.g * 0.5) * wear; sc = m.r * wear;
		ALBEDO = mix(ALBEDO, ALBEDO * 0.86 + vec3(0.022, 0.018, 0.013), sc * 0.6);
		ALBEDO *= 1.0 - wear * 0.30 * smoothstep(0.43, 0.492, e) * (1.0 - strip) * b.g;
		float tile = fract(sin(dot(c, vec2(12.99, 78.23))) * 43758.5);   // every ninth tile or so has a hairline
		float line = abs(texture(noise, UV * 0.55 + tile).r - 0.5); ALBEDO *= 1.0 - wear * 0.55 * step(tile, 0.11) * smoothstep(0.0035 + fwidth(UV.x) * 0.4, 0.0, line) * (1.0 - strip);
	}
	METALLIC = strip * 0.9;
	ROUGHNESS = 0.16 + 0.35 * smoothstep(0.35, 0.7, n) + 0.07 * walked + 0.10 * sc;
}
