// court_fire - D-218 the burning gym floor: one MultiMesh of cards for a whole wave, no work on the CPU per frame. INSTANCE_CUSTOM:
// x = seconds after the wave starts, y = seed, z = 0 a flame (turns to the camera about up) / 1 the glow on the floor, w = size share.
// `age` = seconds into the wave. Same course as HunterFightRules.patch_heat: warn (a glowing, smoking spot), burn, out.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float age = 0.0;
uniform float warn_s = 1.6;
uniform float burn_s = 12.5;
uniform float out_s = 1.2;
varying flat float heat;
varying flat float warn;
varying flat float sd;
varying flat float kind;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 3.7) * 0.3 + vn(p * 4.3 + 9.1) * 0.15; }
void vertex() {
	float a = age - INSTANCE_CUSTOM.x;
	warn = a > 0.0 && a < warn_s ? a / warn_s : 0.0;
	heat = a > warn_s ? clamp(min((a - warn_s) / 0.4, (burn_s - (a - warn_s)) / out_s), 0.0, 1.0) : 0.0;
	sd = INSTANCE_CUSTOM.y; kind = INSTANCE_CUSTOM.z;
	vec3 o = MODEL_MATRIX[3].xyz; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind < 0.5) {
		vec3 to = normalize(vec3(CAMERA_POSITION_WORLD.x - o.x, 0.0, CAMERA_POSITION_WORLD.z - o.z) + vec3(1e-4));
		vec3 side = vec3(to.z, 0.0, -to.x);
		float s = INSTANCE_CUSTOM.w * (0.35 + 0.65 * heat) * (0.88 + 0.12 * sin(TIME * (2.3 + sd * 3.0) + sd * 40.0));
		w = o + side * VERTEX.x * s + vec3(0.0, (VERTEX.y + 0.5) * s * 1.35, 0.0);
	}
	if (heat + warn < 0.004) { w = vec3(0.0, -1e4, 0.0); }
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; vec3 c = vec3(0.0);
	if (kind < 0.5) {
		float y = 1.0 - UV.y; float t = TIME * (1.5 + sd);
		float n = fbm(vec2(UV.x * 3.4 + sd * 31.0, y * 2.6 - t * 1.7));
		float shape = 1.0 - smoothstep(0.05, 0.85, abs(p.x + (n - 0.5) * 0.7 * y) * (1.0 + y * 1.4));
		float f = shape * smoothstep(1.02, 0.12, y + (1.0 - n) * 0.55) * smoothstep(0.0, 0.06, y) * heat;
		c = mix(vec3(0.62, 0.055, 0.003), vec3(0.85, 0.27, 0.015), smoothstep(0.3, 0.9, f)) * f * 0.75;
	} else {
		float d = length(p); float n = fbm(p * 2.6 + sd * 17.0 + vec2(0.0, TIME * 0.12));
		float glow = pow(clamp(1.0 - d, 0.0, 1.0), 1.5);
		float crack = smoothstep(0.52, 0.6, n) * smoothstep(1.0, 0.55, d);
		c = vec3(1.0, 0.24, 0.03) * (glow * 0.45 * heat + crack * (0.55 * heat));
		// the warning: an ember ring that closes in while the varnish starts to smoke
		float off = (d - mix(0.98, 0.35, warn)) * 9.0;
		float ring = exp(-off * off);  // D-221 not pow(): off can be negative
		c += vec3(1.0, 0.33, 0.05) * warn * (ring * 0.8 + crack * 0.5 + glow * 0.15);
	}
	ALBEDO = c;
}
