// Casino worn (D-217): a plain material of the Golden Loper (colour or picture, as StandardMaterial3D would draw it) with light wear on top: scuffs at shoe
// height, chipped and rubbed edges, fine scratches, crazed leather, rings under glasses, brass dull where no hand goes. `wear` = strength of the place
// (data/landmarks/casino.json "wear"), the rest = how much of each this material shows ("worn" of the material). UV in metres; UV2 = width and height
// of the quad (0 = no edges known); mask = assets/casino/wear_mask.png (R scratches, G scuffs, B chips, A craze). Model space = the landmark's frame.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_orm = false;
uniform bool use_normal = false;
uniform float tex_scale = 1.0;
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float wear = 1.0;
uniform float floor_y = 0.12;
uniform float scuff = 0.0;    // dull marks at shoe height
uniform float edge = 0.0;     // chips and rubbing along the edges of a quad
uniform float scratch = 0.0;
uniform float craze = 0.0;    // hairlines in leather
uniform float rings = 0.0;    // glass rings on level tops
uniform float tarnish = 0.0;  // metal: duller away from hands
uniform float fade = 0.0;     // paper: sun and smoke, seams, a grubby band at hand height
uniform float trod = 0.0;     // cloth on the floor
uniform vec3 under : source_color = vec3(0.55, 0.38, 0.24);  // what shows where it is chipped
varying vec3 at;
varying vec3 facing;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() { at = VERTEX; facing = NORMAL; COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045))); }
void fragment() {
	vec3 c = texture(albedo_tex, UV * tex_scale).rgb * base.rgb * COLOR.rgb;
	float ro = rough; float me = metal;
	if (use_orm) { vec3 o = texture(orm_tex, UV * tex_scale).rgb; AO = o.r; ro = o.g; me = o.b; }
	if (use_normal) { NORMAL_MAP = texture(normal_tex, UV * tex_scale).rgb; }
	float up = smoothstep(0.7, 0.95, facing.y);
	vec2 p = mix(UV, at.xz, step(0.7, facing.y));
	vec4 m = texture(mask, p / 1.6); vec4 big = texture(mask, p.yx / 7.7 + 0.21);
	float h = at.y - floor_y;
	float near_hand = smoothstep(2.3, 1.5, h);
	float s = scuff * wear * (1.0 - up) * smoothstep(0.42, 0.05, h) * smoothstep(0.44, 0.72, m.g * 0.75 + big.b * 0.25);
	c = mix(c, vec3(dot(c, vec3(0.34))) * 0.8 + vec3(0.045, 0.036, 0.028), s * 0.62); ro = mix(ro, 0.72, s * 0.8);
	if (UV2.x > 0.02) {
		vec2 q = min(UV, UV2 - UV); float d = min(q.x, q.y);
		float e = edge * wear * near_hand; float w = fwidth(d);
		float rubbed = smoothstep(0.012 + w, 0.0, d) * smoothstep(0.38, 0.62, big.g); float chip = smoothstep(0.024, 0.004, d) * smoothstep(0.60, 0.67, m.b);
		float k = clamp(e * max(rubbed * 0.35, chip * 0.85), 0.0, 1.0);
		c = mix(c, under * (0.8 + 0.4 * m.g), k); ro = mix(ro, 0.7, k); me *= 1.0 - k * 0.6 * step(me, 0.5);
	}
	float sc = scratch * wear * m.r * near_hand;
	c = mix(c, c * 1.35 + 0.02, sc * 0.55); ro = clamp(ro + sc * 0.22 + scratch * wear * (big.g - 0.5) * 0.18, 0.05, 1.0);
	c = mix(c, c * 1.5 + vec3(0.030, 0.018, 0.012), craze * wear * m.a * smoothstep(0.40, 0.62, big.b) * 0.65);
	if (rings > 0.0 && up > 0.5) {
		float r = 0.0; float fw = fwidth(p.x) + fwidth(p.y);
		for (int i = 0; i < 2; i++) {
			vec2 g = p / 0.31 + vec2(float(i) * 0.43, float(i) * 0.71); vec2 id = floor(g) + float(i) * 17.0; float a = hash(id);
			if (a < 0.34) { vec2 o = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6; float l = length(fract(g) - 0.5 - o) * 0.31; r += smoothstep(0.0040 + fw, 0.0010, abs(l - 0.036 - a * 0.02)) * smoothstep(0.38, 0.6, m.b + 0.12 * sin(a * 90.0)) * (0.45 + a); }
		}
		r = min(r, 1.0) * rings * wear * smoothstep(0.02, 0.004, fw);
		c = mix(c, c * 1.25 + vec3(0.075, 0.062, 0.050), r); ro = mix(ro, 0.42, r);
	}
	float hand = smoothstep(0.22, 0.05, abs(h - 1.08));
	float t = tarnish * wear * smoothstep(0.46, 0.66, big.b * 0.6 + m.g * 0.4) * (1.0 - 0.8 * hand);
	c *= mix(vec3(1.0), vec3(0.80, 0.74, 0.66), t); ro = clamp(ro + t * 0.20 - tarnish * wear * hand * 0.06, 0.05, 1.0);
	if (fade > 0.0) {
		float f = fade * wear; float seam = abs(fract(UV.x / 0.70) - 0.5) * 0.70;
		c *= 1.0 + f * (0.16 * (big.g - 0.5) + 0.10 * (big.b - 0.5));
		c *= 1.0 - f * 0.30 * smoothstep(0.0022 + fwidth(UV.x), 0.0, seam) * smoothstep(0.40, 0.60, big.g) * smoothstep(0.01, 0.002, fwidth(UV.x));
		c *= 1.0 - f * 0.12 * smoothstep(0.35, 0.0, abs(h - 1.32)) * smoothstep(0.42, 0.62, m.b);
		c = mix(c, vec3(dot(c, vec3(0.33))), f * 0.10 * smoothstep(0.35, 0.75, big.b));
	}
	float tr = trod * wear * up * smoothstep(0.9, 0.3, abs(at.x)) * smoothstep(0.3, 0.7, m.g);
	c = mix(c, vec3(dot(c, vec3(0.4))) + vec3(0.05, 0.037, 0.028), tr * 0.5);
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me;
}
