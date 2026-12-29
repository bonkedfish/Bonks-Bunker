// club_laser - D-216 a thin laser line: a flat ribbon that always turns its face to the camera; additive. Instance colour = colour x strength.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
varying vec3 tint;
void vertex() {
	// mesh: x -1..1 across, z 0..-1 along
	vec3 a = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 1.0)).xyz;
	vec3 p = mix(a, b, -VERTEX.z);
	vec3 side = normalize(cross(b - a, p) + vec3(1e-6, 0.0, 0.0));
	VERTEX = p + side * VERTEX.x * max(0.006, -p.z * 0.0012);
	NORMAL = vec3(0.0, 0.0, 1.0);
	tint = COLOR.rgb;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	ALBEDO = tint * (exp(-x * x * 5.0) + 0.6 * exp(-x * x * 60.0)) * mix(1.0, 0.35, UV.y);
}
