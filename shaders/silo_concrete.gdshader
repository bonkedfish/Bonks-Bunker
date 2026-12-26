// Slip-formed grain-elevator concrete (D-219): photo concrete, the horizontal joints of every pour, tone that changes from pour to pour, long water and
// rust streaks from the roof edge and from old bolts, mortar patches, cracks, a splash zone at the ground, and faded painted letters. All by the place on
// the landmark (local position), so 95 m of silos are one draw. Seen from inside the light only comes from textures: no transparency.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;     // R drips, G blotches, B water rings, A cracks
uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable; // R = paint
uniform vec4 letters_box = vec4(0.0, 1.0, 0.0, 1.0);                           // z from, z to, y from, y to
uniform vec3 tint : source_color = vec3(0.53, 0.505, 0.46);
uniform vec3 paint : source_color = vec3(0.86, 0.85, 0.81);
uniform vec3 tex_mean = vec3(0.108, 0.083, 0.062);
uniform float tile_m = 3.4;
uniform float pour_m = 1.22;
uniform float top_y = 36.7;
uniform float wear = 1.4;

varying vec3 at;
varying vec3 nrm;

void vertex() { at = VERTEX; nrm = NORMAL; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// everything that depends on one upright plane: u = metres along the wall, y = height. rgb = tint, a = roughness change
void wall(float u, float y, out vec3 c, out float rough, out float dent) {
	vec2 uv = vec2(u, -y);
	c = pow(texture(albedo_tex, uv / tile_m).rgb / tex_mean, vec3(0.62));   // 1 = the photo's mean
	vec3 big = pow(texture(albedo_tex, uv / (tile_m * 5.3) + 0.37).rgb / tex_mean, vec3(0.5));
	float mean = dot(c, vec3(0.333)); float bigm = dot(big, vec3(0.333));
	c = mix(vec3(mean), c, 0.7) * mix(1.0, bigm, 0.5) * 1.02;
	rough = 0.9;
	// pours
	float wob = (texture(mask, vec2(u / 23.0, 0.31)).g - 0.5) * 0.04;
	float py = (y + wob) / pour_m; float id = floor(py); float f = fract(py) * pour_m;
	float w = max(fwidth(y) * 0.7, 0.012);
	float line = (1.0 - smoothstep(0.0, w + 0.012, min(f, pour_m - f))) * clamp(0.03 / w, 0.0, 1.0);
	float broken = smoothstep(0.35, 0.6, texture(mask, vec2(u / 9.0, id * 0.173)).g + 0.15);
	c *= 1.0 + (hash(vec2(id, 3.0)) - 0.5) * 0.24;
	c *= 1.0 - line * 0.34 * broken;
	dent = line * broken;
	// streaks: from the roof edge, and rust from random bolts
	float fall = clamp((top_y - y) / top_y, 0.0, 1.0);
	float s1 = texture(mask, vec2(u / 7.3, y / 52.0 + 0.2)).r; float s2 = texture(mask, vec2(u / 2.9 + 0.4, y / 31.0)).r;
	float streak = smoothstep(0.22, 0.75, s1 * 0.75 + s2 * 0.5) * mix(1.0, 0.35, smoothstep(0.05, 0.75, fall));
	c = mix(c, c * vec3(0.47, 0.45, 0.42), clamp(streak * 0.75 * wear, 0.0, 0.8));
	float lime = smoothstep(0.62, 1.0, texture(mask, vec2(u / 5.1 + 0.77, y / 40.0 + 0.5)).r);
	c = mix(c, vec3(1.45, 1.42, 1.34), lime * 0.4 * wear);
	float rs = smoothstep(0.42, 0.85, texture(mask, vec2(u / 11.0 + 0.13, y / 27.0 + 0.71)).r) * smoothstep(0.44, 0.58, texture(mask, vec2(u / 31.0, y / 60.0 + 0.4)).g);
	c = mix(c, c * vec3(1.02, 0.60, 0.34), clamp(rs * 0.95 * wear, 0.0, 0.85));
	// patches of newer mortar with straight edges
	vec2 cell = vec2(floor(u / 3.1), floor(y / 2.44)); float h = hash(cell);
	vec2 q = vec2(fract(u / 3.1) * 3.1, fract(y / 2.44) * 2.44);
	vec2 sz = vec2(0.7 + 1.5 * hash(cell + 7.0), 0.4 + 1.3 * hash(cell + 13.0));
	float in_patch = step(h, 0.075) * smoothstep(0.0, 0.05, q.x - 0.3) * smoothstep(0.0, 0.05, 0.3 + sz.x - q.x) * smoothstep(0.0, 0.05, q.y - 0.3) * smoothstep(0.0, 0.05, 0.3 + sz.y - q.y);
	c = mix(c, vec3(mean) * 1.15 * vec3(1.12, 1.10, 1.05), in_patch * 0.6);
	// cracks, soot under the roof, splash and dust at the ground
	float cr = texture(mask, uv / 6.5 + 0.21).a * smoothstep(0.45, 0.62, texture(mask, uv / 38.0).g);
	c *= 1.0 - cr * 0.55 * wear;
	dent = max(dent, cr);
	c *= mix(vec3(1.0), vec3(0.62, 0.60, 0.58), smoothstep(1.8, 0.0, top_y - y) * 0.6 * wear);
	float bl = texture(mask, uv / 4.3).g;
	float ground = smoothstep(2.6 + bl * 2.0, 0.1, y);
	c = mix(c, c * vec3(0.60, 0.52, 0.40), ground * 0.75 * wear);
	c = mix(c, vec3(0.42, 0.46, 0.26), smoothstep(0.55, 0.8, bl) * smoothstep(1.3, 0.0, y) * 0.5 * wear);
	rough = mix(rough, 0.72, clamp(streak, 0.0, 1.0) * 0.5);
}

void fragment() {
	vec3 n = normalize(nrm); vec3 a = abs(n);
	vec3 w = pow(a, vec3(6.0)); w /= w.x + w.y + w.z;
	vec3 col = vec3(0.0); float rough = 0.0; float dent = 0.0; vec3 c; float r; float d;
	vec3 nx = vec3(0.0);
	if (w.x > 0.01) {
		wall(at.z, at.y, c, r, d);
		if (letters_box.y > letters_box.x && at.y > letters_box.z && at.y < letters_box.w && at.z > letters_box.x && at.z < letters_box.y) {
			float u = (at.z - letters_box.x) / (letters_box.y - letters_box.x); if (n.x > 0.0) u = 1.0 - u;
			float p = texture(letters, vec2(u, 1.0 - (at.y - letters_box.z) / (letters_box.w - letters_box.z))).r;
			float gone = texture(mask, vec2(at.z, at.y) / 5.0).g * 0.75 + texture(mask, vec2(at.z / 3.0, at.y / 16.0)).r * 0.55;
			p *= smoothstep(0.86, 0.36, gone) * 0.86;
			c = mix(c, paint * (0.7 + 0.3 * dot(c, vec3(0.333))) / max(tint, vec3(0.1)), p); r = mix(r, 0.7, p);
		}
		col += c * w.x; rough += r * w.x; dent += d * w.x;
		vec3 t = texture(normal_tex, vec2(at.z, -at.y) / tile_m).xyz * 2.0 - 1.0; nx += vec3(0.0, t.y, t.x) * w.x;
	}
	if (w.z > 0.01) {
		wall(at.x + 57.0, at.y, c, r, d); col += c * w.z; rough += r * w.z; dent += d * w.z;
		vec3 t = texture(normal_tex, vec2(at.x, -at.y) / tile_m).xyz * 2.0 - 1.0; nx += vec3(t.x, t.y, 0.0) * w.z;
	}
	if (w.y > 0.01) {
		c = mix(vec3(1.0), pow(texture(albedo_tex, at.xz / tile_m).rgb / tex_mean, vec3(0.6)), 0.8); float g = texture(mask, at.xz / 6.0).g; float ring = texture(mask, at.xz / 5.0).b;
		c = mix(c, c * vec3(0.55, 0.50, 0.42), smoothstep(0.35, 0.75, g) * 0.8 * wear); c *= 1.0 - ring * 0.3 * wear;
		c *= 1.0 - texture(mask, at.xz / 7.0 + 0.4).a * 0.5;
		col += c * w.y; rough += mix(0.92, 0.7, g) * w.y;
		vec3 t = texture(normal_tex, at.xz / tile_m).xyz * 2.0 - 1.0; nx += vec3(t.x, 0.0, t.y) * w.y;
	}
	ALBEDO = clamp(col * tint, 0.0, 1.0);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	AO = 1.0 - dent * 0.35;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(n + nx * 0.55), 0.0)).xyz);
}
