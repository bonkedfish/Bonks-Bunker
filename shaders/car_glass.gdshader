// Car windows (D-225): dusty old glass; by the car's seed and wear a pane is whole, cracked (a star with rings) or gone but for the splinters in its frame. One material for all cars.
// UV = place in the pane -1..1, UV2 = (number of the pane, width / height); custom data as in car.gdshader. Depends on: assets/textures/w_mask.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
varying vec3 at;
varying vec3 nrm;
varying flat vec4 look;
varying flat vec2 pane;

float h1(float n) { return fract(sin(n * 91.345 + 4.13) * 4373.55); }

void vertex() { at = VERTEX; nrm = NORMAL; look = INSTANCE_CUSTOM; pane = vec2(floor(UV2.x + 0.5), UV2.y); }

void fragment() {
	float seed = look.x; float wear = look.z; float roll = h1(seed * 71.0 + pane.x * 3.3);
	float gone = 0.05 + 0.42 * wear; float cracked = gone + 0.06 + 0.14 * wear; float s2 = h1(seed * 9.0 + pane.x);
	vec2 q = at.zy + vec2(at.x * 0.8 + seed * 11.0, seed * 7.0); vec4 a = texture(mask, q * 0.9); vec4 b = texture(mask, q.yx * 2.9 + 0.3);
	vec2 u = UV * vec2(pane.y, 1.0); vec2 c0 = (vec2(h1(s2 * 7.0), h1(s2 * 13.0)) * 1.2 - 0.6) * vec2(pane.y, 1.0); vec2 d = u - c0; float r = length(d); float ang = atan(d.y, d.x);
	float line = 0.0;
	if (roll < cracked) { // a star: thin straight rays of different length, two or three broken rings near the hit
		float n = 13.0 + floor(s2 * 8.0); float a1 = ang / 6.28318 * n + 0.18 * sin(r * 5.0 + s2 * 20.0); float cell = floor(a1); float k = abs(fract(a1) - 0.3 - 0.4 * h1(cell + s2)) * 6.28318 * r / n;
		float px = 0.7 * (fwidth(u.x) + fwidth(u.y)); float reach = 0.25 + 1.1 * pow(h1(cell * 3.7 + s2 * 31.0), 2.0); line = smoothstep(0.0025 + px, 0.0, k) * smoothstep(reach, reach * 0.6, r) * min(1.0, 0.0050 / px + 0.25);
		float rr = r * (1.0 + 0.07 * sin(ang * n * 0.5 + s2 * 9.0)); float ring = abs(fract(rr * 7.0) - 0.5) / 7.0; line = max(line, smoothstep(0.0025 + px, 0.0, ring) * smoothstep(0.42, 0.10, r) * step(0.45, h1(floor(rr * 7.0) + cell * 3.1)) * min(1.0, 0.0050 / px + 0.25)); line = max(line, 0.7 * smoothstep(0.05, 0.02, r));
	}
	float haze = 0.20 + 0.42 * smoothstep(0.30, 0.70, a.g) + 0.25 * smoothstep(-0.2, -1.0, UV.y) + 0.10 * b.g; haze *= 0.45 + 0.55 * h1(seed * 77.0); haze *= 1.0 - 0.5 * wetness;
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW)); float alpha = clamp(0.20 + haze * 0.62 + pow(rim, 4.0) * 0.4 + line * 0.35, 0.0, 0.96);
	vec3 col = mix(vec3(0.030, 0.038, 0.036), vec3(0.250, 0.215, 0.165), clamp(haze * 1.25, 0.0, 1.0)); col = mix(col, vec3(0.40, 0.43, 0.42), line * 0.75); float ro = 0.06 + haze * 0.75;
	if (roll < gone) { // jagged rest along the frame
		vec2 e = (1.0 - abs(UV)) * vec2(pane.y, 1.0); float side = min(e.x, e.y + (UV.y > 0.0 ? 0.12 : 0.0)); float t = UV.x * pane.y * 3.1 + UV.y * 4.3 + s2 * 40.0; float spike = 0.03 + 0.26 * pow(abs(fract(t) - 0.5) * 2.0, 1.6) * h1(floor(t) + s2) ;
		float keep = step(side, spike); alpha = keep * max(alpha, 0.35); col = mix(col, vec3(0.45, 0.50, 0.47), smoothstep(spike - 0.02, spike, side)); if (keep < 0.5) { discard; }
	}
	ALBEDO = col; ROUGHNESS = ro; SPECULAR = 0.6; ALPHA = alpha; if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
