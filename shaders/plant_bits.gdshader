// plant_bits - D-219 leaves, husks, chaff, seeds and bark in the air (PlantBits). The instance's matrix holds numbers: column
// 0 = start speed, 1 = (length m, width share, shape), 2 = (seconds it lasts, -, -), 3 = where it started; INSTANCE_CUSTOM =
// (when, three random numbers). The flight: thrown, slowed by the air, sinking with a wobble, shrinking away at the end.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
global uniform float bits_now;
global uniform vec2 wind_dir;
global uniform float wind_strength;

varying flat float v_shape;

void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 what = MODEL_MATRIX[1].xyz;
	float last = max(MODEL_MATRIX[2].x, 0.1);
	vec3 r = INSTANCE_CUSTOM.yzw;
	float t = bits_now - INSTANCE_CUSTOM.x;
	v_shape = what.z;
	float drag = v_shape > 2.5 ? 0.6 : 3.2;
	float fall = v_shape > 2.5 ? 4.5 : (v_shape > 1.5 ? 0.35 : 0.75 + r.x * 0.4);
	vec3 at = MODEL_MATRIX[3].xyz + speed * (1.0 - exp(-drag * t)) / drag;
	at.y -= fall * (t - (1.0 - exp(-drag * t)) / drag) * (v_shape > 2.5 ? 1.0 + t * 1.2 : 1.0);
	at.xz += wind_dir * wind_strength * t * 0.8 + vec2(sin(t * 3.1 + r.x * 20.0), cos(t * 2.7 + r.y * 20.0)) * 0.12 * min(t, 1.0);
	float a = r.y * 6.28 + t * (2.0 + r.z * 5.0);
	float b = r.z * 6.28 + t * (1.5 + r.x * 4.0);
	vec3 u = vec3(cos(a), sin(b) * 0.6, sin(a));
	u = normalize(u);
	vec3 v = normalize(cross(u, vec3(sin(b), cos(b), 0.3)));
	float k = step(0.0, t) * (1.0 - smoothstep(last * 0.75, last, t)) * step(t, last);
	vec3 p = at + (u * VERTEX.x + v * VERTEX.y * what.y) * what.x * k;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(cross(u, v) + vec3(0.0, 0.6, 0.0)), 0.0)).xyz);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float edge = v_shape < 0.5 ? abs(q.y) - (1.0 - q.x * q.x) * (0.75 - q.x * 0.25)
		: (v_shape < 1.5 ? abs(q.y + sin(q.x * 3.0) * 0.25) - 0.6 * (1.0 - q.x * q.x * q.x * q.x) : length(q) - 0.95);
	if (edge > 0.0) { discard; }
	ALBEDO = COLOR.rgb * (v_shape < 0.5 ? 0.85 + 0.3 * smoothstep(0.0, 0.15, abs(q.y)) : 1.0);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = COLOR.rgb * 0.35;
}
