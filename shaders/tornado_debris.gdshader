// tornado_debris — D-224 W boards, sheet metal, shingles and branches going round the funnel: one MultiMesh, all motion here (nothing per frame on the CPU).
// INSTANCE_CUSTOM = (radius m, height m, where it starts 0..1, turns a second); the instance's scale is the piece's size, its colour the instance colour.
// Unlit like the funnel (lit, haze, true_scale: see tornado.gdshader). Depends on: nothing.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

uniform float power = 1.0;
uniform float lit = 1.0;
uniform float true_scale = 1.0;
uniform float haze_per_m = 0.0002;
uniform vec3 haze : source_color = vec3(0.4, 0.45, 0.4);
uniform vec3 sun_dir = vec3(0.4, 0.5, 0.3);

varying vec3 v_col;

void vertex() {
	float r = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.z;
	float a = (seed + TIME * INSTANCE_CUSTOM.w) * TAU;
	float up = fract(seed * 7.31 + TIME * (0.05 + 0.06 * fract(seed * 3.7)));  // it climbs, falls out, comes round again
	float y = 1.0 + INSTANCE_CUSTOM.y * sin(up * PI) * power;
	r *= (0.75 + 0.5 * up) * (1.0 + 0.2 * sin(TIME * 0.9 + seed * 40.0));
	float ta = TIME * (2.0 + 5.0 * fract(seed * 11.3)) + seed * 20.0;
	float tb = TIME * (1.0 + 4.0 * fract(seed * 5.9)) + seed * 33.0;
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(ta), sin(ta)), vec3(0.0, -sin(ta), cos(ta)));
	mat3 ry = mat3(vec3(cos(tb), 0.0, -sin(tb)), vec3(0.0, 1.0, 0.0), vec3(sin(tb), 0.0, cos(tb)));
	mat3 turn = ry * rx;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 n = turn * NORMAL;
	vec3 p = turn * (VERTEX * size) * step(0.15, power) + vec3(cos(a) * r, y, sin(a) * r);
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(base + p / true_scale, 1.0)).xyz;
	v_col = COLOR.rgb * (0.45 + 0.55 * clamp(dot(n, normalize(sun_dir)) * 0.5 + 0.5, 0.0, 1.0));
}

void fragment() {
	float dist = length(VERTEX) * true_scale;
	ALBEDO = mix(haze, v_col * mix(0.1, 0.75, lit), exp(-dist * haze_per_m * 2.0));
}
