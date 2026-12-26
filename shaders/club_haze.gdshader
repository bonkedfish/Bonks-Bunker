// club_haze - D-216 smoke in the club: a few big soft sheets that face the camera, nearly nothing each, thicker where the lamps are.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec3 tint = vec3(0.4, 0.2, 0.6);
varying vec3 wp;
varying float d;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	wp = VERTEX + MODEL_MATRIX[3].xyz;
	VERTEX = c.xyz + vec3(VERTEX.xy, 0.0);
	d = -VERTEX.z;
}
void fragment() {
	vec2 q = UV - 0.5;
	float soft = smoothstep(0.5, 0.05, length(q));
	float n = vn(wp.xy * 0.6 + vec2(TIME * 0.05, wp.z)) * vn(wp.xy * 1.7 - vec2(TIME * 0.08, wp.z * 2.0));
	ALBEDO = tint * soft * n * 0.055 * smoothstep(1.0, 4.0, d);
}
