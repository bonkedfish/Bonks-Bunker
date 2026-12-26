// Bar worn (D-218): every solid material of the four raider bars. A photo or a plain colour (UV in metres, tinted by COLOR) with five hard years on top:
// scuffs at shoe height, chipped and rubbed edges, scratches, crazed leather, glass rings, dull metal, dirt gathering in the foot of the wall, brown
// runs from the ceiling, walked lanes on floors. Sister of casino_worn.gdshader; one draw per material. COLOR.a = where in the picture this piece was
// cut from (0..1, 1 = the start, so big walls tile on), UV2 = width and height of the quad (0 = no edges known; negative x = the grain runs upright).
// Model space = the bar's frame, metres. mask = assets/casino/wear_mask.png (R scratches, G scuffs, B chips, A craze).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_orm = false;
uniform bool use_normal = false;
uniform float normal_depth = 1.0;
uniform float tex_scale = 1.0;
uniform float gain = 1.0;     // photos are dark: brighten before tinting
uniform float grey = 0.0;     // 1 = only the photo's light and dark, the tint gives the colour
uniform float rough = 0.6;
uniform float rough_mul = 1.0;
uniform float metal = 0.0;
uniform float metal_mul = 1.0;
uniform float floor_y = 0.12;
uniform float ceil_y = 4.0;
uniform float scuff = 0.0;
uniform float edge = 0.0;
uniform float scratch = 0.0;
uniform float craze = 0.0;
uniform float rings = 0.0;
uniform float tarnish = 0.0;
uniform float grime = 0.0;    // blotches, dark foot of the wall, dust on level tops
uniform float leak = 0.0;     // brown runs down from the ceiling
uniform float trod = 0.0;     // floors: dull where feet go
uniform vec3 under : source_color = vec3(0.55, 0.38, 0.24);
varying vec3 at;
varying vec3 facing;
varying flat float cut;
varying flat float turned;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() {
	at = VERTEX; facing = NORMAL; cut = fract(COLOR.a * 0.99999); turned = step(UV2.x, -0.0001);
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}
void fragment() {
	vec2 uv = mix(UV, UV.yx, turned) * tex_scale + vec2(cut * 7.31, cut * 13.77);
	vec3 t = texture(albedo_tex, uv).rgb * gain; t = mix(t, vec3(dot(t, vec3(0.3, 0.5, 0.2))), grey);
	vec3 c = t * base.rgb * COLOR.rgb;
	float ro = rough; float me = metal;
	if (use_orm) { vec3 o = texture(orm_tex, uv).rgb; AO = o.r; ro = o.g * rough_mul; me = o.b * metal_mul; }
	if (use_normal) { NORMAL_MAP = texture(normal_tex, uv).rgb; NORMAL_MAP_DEPTH = normal_depth; }
	float up = smoothstep(0.7, 0.95, facing.y);
	vec2 p = abs(facing.y) > 0.7 ? at.xz : vec2(at.x + at.z, at.y);
	vec4 m = texture(mask, p / 1.6); vec4 big = texture(mask, p.yx / 7.7 + 0.21);
	float h = at.y - floor_y;
	float reach = smoothstep(2.6, 1.6, h);
	float s = scuff * (1.0 - up) * smoothstep(0.45, 0.05, h) * smoothstep(0.40, 0.70, m.g * 0.75 + big.b * 0.25);
	c = mix(c, vec3(dot(c, vec3(0.34))) * 0.7 + vec3(0.040, 0.032, 0.025), s * 0.68); ro = mix(ro, 0.8, s * 0.8);
	vec2 sz = abs(UV2);
	if (sz.x > 0.02) {
		vec2 q = min(UV, sz - UV); float d = min(q.x, q.y); float w = fwidth(d);
		float rubbed = smoothstep(0.014 + w, 0.0, d) * smoothstep(0.34, 0.60, big.g); float chip = smoothstep(0.030, 0.004, d) * smoothstep(0.56, 0.66, m.b);
		float k = clamp(edge * mix(0.5, 1.0, reach) * max(rubbed * 0.45, chip * 0.9), 0.0, 1.0);
		c = mix(c, under * (0.75 + 0.5 * m.g), k); ro = mix(ro, 0.75, k); me *= 1.0 - k * 0.6 * step(me, 0.5);
	}
	float sc = scratch * m.r * mix(0.4, 1.0, reach);
	c = mix(c, c * 1.4 + 0.02, sc * 0.6); ro = clamp(ro + sc * 0.22 + scratch * (big.g - 0.5) * 0.20, 0.05, 1.0);
	c = mix(c, c * 1.6 + vec3(0.034, 0.022, 0.014), craze * m.a * smoothstep(0.35, 0.60, big.b) * 0.7);
	if (rings > 0.0 && up > 0.5) {
		float r = 0.0; float fw = fwidth(p.x) + fwidth(p.y);
		for (int i = 0; i < 2; i++) {
			vec2 g = p / 0.31 + vec2(float(i) * 0.43, float(i) * 0.71); vec2 id = floor(g) + float(i) * 17.0; float a = hash(id);
			if (a < 0.4) { vec2 o = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6; float l = length(fract(g) - 0.5 - o) * 0.31; r += smoothstep(0.0040 + fw, 0.0010, abs(l - 0.036 - a * 0.02)) * smoothstep(0.36, 0.6, m.b + 0.12 * sin(a * 90.0)) * (0.45 + a); }
		}
		r = min(r, 1.0) * rings * smoothstep(0.02, 0.004, fw); c = mix(c, c * 1.3 + vec3(0.080, 0.066, 0.052), r); ro = mix(ro, 0.45, r);
	}
	float tn = tarnish * smoothstep(0.42, 0.64, big.b * 0.6 + m.g * 0.4);
	c *= mix(vec3(1.0), vec3(0.62, 0.54, 0.46), tn); ro = clamp(ro + tn * 0.28, 0.05, 1.0);
	if (grime > 0.0) {
		float b = smoothstep(0.42, 0.72, big.g * 0.55 + big.b * 0.45);
		float foot = (1.0 - up) * smoothstep(0.55, 0.0, h) * (0.55 + 0.45 * m.g);
		c *= 1.0 - grime * clamp(0.30 * b + 0.50 * foot, 0.0, 0.8);
		float dust = grime * up * smoothstep(0.35, 0.7, m.g * 0.5 + big.g * 0.5) * step(0.25, h);
		c = mix(c, vec3(0.20, 0.165, 0.125), dust * 0.32); ro = mix(ro, 0.95, dust * 0.6 + grime * foot * 0.5); me *= 1.0 - dust * 0.5;
	}
	if (leak > 0.0 && up < 0.5) {
		float col = texture(mask, vec2(p.x / 2.3, 0.37 + at.y * 0.012)).g; float len = texture(mask, vec2(p.x / 5.1, 0.71)).b;
		float r = smoothstep(0.52, 0.68, col) * smoothstep(0.0, 0.8, 0.35 + len * 2.4 - (ceil_y - at.y)) * smoothstep(0.40, 0.58, len);
		c = mix(c, c * vec3(0.46, 0.36, 0.25), clamp(r * leak, 0.0, 0.85)); ro = mix(ro, 0.85, r * leak * 0.5);
	}
	float tr = trod * up * smoothstep(0.36, 0.64, big.g * 0.6 + m.g * 0.4);
	c = mix(c, vec3(dot(c, vec3(0.36))) * 0.85 + vec3(0.030, 0.023, 0.017), tr * 0.55); ro = clamp(ro + tr * 0.25, 0.05, 1.0);
	ALBEDO = c; ROUGHNESS = clamp(ro, 0.05, 1.0); METALLIC = me;
}
