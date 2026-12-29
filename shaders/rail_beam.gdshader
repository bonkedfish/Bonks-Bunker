// The trace of a railgun shot (D-219, RailFx): a white-hot line that cools to blue, two strands of glowing air winding round it. A flat
// strip along -z (UV.y 0..1 from the muzzle, UV.x across) that turns its width to the camera at every point, so it reads from behind the
// gun as well as from the side; never thinner than a few pixels. Drawn once, additive. age 0 .. 1, span = its length in metres.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

instance uniform float age = 0.0;
instance uniform float span = 10.0;
varying float v_z;

void vertex() {
	vec3 axis = normalize(MODEL_MATRIX[2].xyz);
	vec3 to_cam = CAMERA_POSITION_WORLD - VERTEX;
	vec3 side = cross(axis, to_cam);
	side /= max(length(side), 0.0001);
	float wide = max(0.11, length(to_cam) * 0.012) * (0.7 + 0.8 * age);
	VERTEX += side * (UV.x * 2.0 - 1.0) * wide;
	v_z = UV.y * span;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float cool = 1.0 - age;
	float hot = exp(-age * 7.0);
	float core = exp(-x * x * 160.0) * hot * 4.0;
	float glow = exp(-x * x * 9.0) * hot * 0.8;
	float a = v_z * 2.6 + age * 3.0;
	float r = 0.42 + 0.2 * age;
	float d1 = (x - r * sin(a)) * 9.0;  // D-221 d * d: pow() of a negative number is not a number
	float d2 = (x + r * sin(a)) * 9.0;
	float s1 = exp(-d1 * d1) * (0.55 + 0.45 * cos(a));
	float s2 = exp(-d2 * d2) * (0.55 - 0.45 * cos(a));
	float air = (s1 + s2) * cool * cool * 0.9 + exp(-x * x * 5.0) * 0.12 * cool;
	float near = smoothstep(0.0, 0.8, v_z);
	float edge = 1.0 - x * x;
	ALBEDO = (vec3(0.8, 0.93, 1.0) * core + vec3(0.2, 0.55, 1.0) * (glow + air * near)) * edge;
	ALPHA = 1.0;
}
