// Ballast bed (D-227): crushed rock with ties and rails painted in where the real ones (rail_builder.gd) are too far away to be drawn, so one mesh a cell does for every distance.
// Mesh: UV = metres to the side of the track's centre, metres along it; UV2 = (0 concrete / 1 wooden ties / 2 abandoned, 0..1 how far down the slope); COLOR = r overgrown, g no track painted here, b number.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D stones : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;  // RG normal, B height
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float near_m = 55.0;   // the painted ties come in from here on (the real ones end at rail_builder TIES_M)
uniform float rails_m = 170.0; // the painted rails
global uniform float wetness;
varying vec3 world;
varying float dist;

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }

float stripe(float x, float at, float half_w) { float f = fwidth(x) + 1e-4; return clamp((half_w + f * 0.5 - abs(x - at)) / f, 0.0, 1.0) * min(1.0, 2.0 * half_w / f); }

void fragment() {
	vec2 q = world.xz; float old = step(1.5, UV2.x); float wood = step(0.5, UV2.x); float grown = COLOR.r;
	vec4 b1 = texture(mask, q / 11.0); vec4 b2 = texture(mask, q.yx / 37.0 + 0.3); vec4 b3 = texture(mask, q / 2.7 + 0.6);
	float sel = smoothstep(0.42, 0.58, b1.g * 0.6 + b2.g * 0.4); vec2 q2 = vec2(q.y, -q.x) / 1.7 + 0.37; vec2 q1 = q / 1.7;
	vec3 st = mix(texture(stones, q1).rgb, texture(stones, q2).rgb, sel); vec3 n1 = texture(detail, q1).rgb; vec3 n2 = texture(detail, q2).rgb; vec2 s2 = n2.rg * 2.0 - 1.0; vec2 s1 = n1.rg * 2.0 - 1.0; vec2 nm = mix(s1, vec2(s2.y, -s2.x), sel); float ht = mix(n1.b, n2.b, sel);
	float far = smoothstep(18.0, 70.0, dist); st = mix(st, vec3(dot(st, vec3(0.36, 0.40, 0.24))), 0.55) * 0.92;
	vec3 c = mix(st, vec3(0.128, 0.106, 0.090) * (0.75 + 0.5 * b1.g), far * 0.65);
	c *= mix(vec3(1.0), vec3(0.96, 0.85, 0.73), 0.5); // iron dust of a hundred years
	float mid = smoothstep(1.35, 0.55, abs(abs(UV.x) - 0.75)); c = mix(c, c * vec3(0.72, 0.55, 0.43), mid * (0.45 + 0.4 * b1.g)); // rust and oil under the rails
	c = mix(c, c * 0.42, smoothstep(0.62, 0.0, abs(UV.x)) * smoothstep(0.35, 0.75, b1.r + 0.35 * b2.g) * 0.6 * (1.0 - old));
	// earth and dead grass between the stones: more at the foot of the slope and on side tracks
	float soil = grown * 0.75 + smoothstep(0.35, 1.0, UV2.y) * 0.75 + (b1.g - 0.45) * 0.55 + (b3.g - 0.45) * 0.45; float s = smoothstep(0.36, 0.62, soil - ht * 0.42 * (1.0 - far));
	vec3 earth = mix(vec3(0.112, 0.082, 0.052), vec3(0.205, 0.165, 0.102), b3.g); earth = mix(earth, vec3(0.098, 0.100, 0.042), smoothstep(0.42, 0.68, b2.g * 0.5 + b1.g * 0.5) * 0.65); c = mix(c, earth, s); nm *= 1.0 - 0.75 * s;
	float ro = mix(0.93, 1.0, s); float paint = (1.0 - COLOR.g) * (1.0 - old);
	float pitch = mix(0.61, 0.50, wood); float t = fract(UV.y / pitch) - 0.5; float fw = fwidth(UV.y / pitch); float tie = clamp((0.215 + fw * 0.5 - abs(t)) / fw, 0.0, 1.0); tie = mix(tie, 0.43, smoothstep(0.5, 1.2, fw)) * step(abs(UV.x), 1.30);
	c = mix(c, mix(vec3(0.150, 0.136, 0.114), vec3(0.070, 0.053, 0.040), wood) * (0.7 + 0.6 * b1.g), tie * paint * smoothstep(near_m, near_m + 22.0, dist) * (1.0 - 0.6 * s));
	float rail = max(stripe(UV.x, -0.7525, 0.045), stripe(UV.x, 0.7525, 0.045)) * paint * smoothstep(rails_m, rails_m + 40.0, dist); c = mix(c, vec3(0.155, 0.110, 0.085), rail); ro = mix(ro, 0.6, rail);
	c *= mix(1.0, 0.58, wetness * 0.6); ro = mix(ro, 0.45, wetness * 0.6);
	vec3 n = normalize(NORMAL + (mat3(VIEW_MATRIX) * vec3(nm.x, 0.0, -nm.y)) * 1.1 * (1.0 - far));
	NORMAL = n; ALBEDO = c; ROUGHNESS = ro; SPECULAR = 0.3; AO = mix(1.0, 0.45 + 0.55 * ht, 1.0 - far); AO_LIGHT_AFFECT = 0.3;
}
