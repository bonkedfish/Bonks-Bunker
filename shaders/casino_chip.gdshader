// Casino chip (D-216): the instance colour is the denomination; six pale blocks round the rim, a pale ring and a printed
// middle on the faces - drawn from the mesh's own position, no texture. Used by scripts/casino/chip_pile.gd (MultiMesh).
shader_type spatial;

uniform float radius = 0.02;
varying vec3 at;
varying float face;

void vertex() {
	at = VERTEX;
	face = abs(NORMAL.y);
}

void fragment() {
	float a = atan(at.z, at.x) / TAU;
	float r = length(at.xz) / radius;
	float px = fwidth(a * 6.0) + 0.02;
	float block = smoothstep(0.5 + px, 0.5 - px, abs(fract(a * 6.0) - 0.5) * 4.0 - 0.35);
	vec3 pale = mix(vec3(0.86, 0.83, 0.74), vec3(0.2, 0.2, 0.22), step(2.2, COLOR.r + COLOR.g + COLOR.b));
	vec3 col = COLOR.rgb;
	if (face > 0.5) {
		col = mix(col, pale, block * step(0.76, r));
		col = mix(col, pale, smoothstep(0.03, 0.0, abs(r - 0.68)));
		col = mix(col, pale * 0.92, step(r, 0.52));
		col = mix(col, COLOR.rgb * 0.7, step(r, 0.4) * step(0.5, fract(a * 4.0 + r * 2.0)));
	} else {
		col = mix(col, pale, block);
		col *= 0.9;
	}
	ALBEDO = col;
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
}
