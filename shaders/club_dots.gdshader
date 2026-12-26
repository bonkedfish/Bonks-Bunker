// club_dots - D-216 the mirror ball's specks of light, drawn additively on the room's floor, walls and ceilings (flat sheets a hair off
// them): each point asks which little mirror of the turning ball it would be lit by.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 ball = vec3(0.0, 5.0, 0.0);   // world
uniform float turn = 0.0;
uniform float power = 0.0;
uniform vec3 col_a : source_color = vec3(1.0, 0.8, 0.9);
uniform vec3 col_b : source_color = vec3(0.5, 0.6, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = wp - ball;
	float dist = length(d);
	d /= dist;
	float lat = asin(clamp(d.y, -1.0, 1.0));
	float row = floor(lat / 0.085);
	float n = max(floor(cos((row + 0.5) * 0.085) * 66.0), 3.0);
	float u = (atan(d.z, d.x) + turn * (1.0 + 0.0 * row)) / 6.2831853 * n + fract(row * 0.37);
	vec2 f = vec2(fract(u) - 0.5, fract(lat / 0.085) - 0.5);
	float k = fract(sin(dot(vec2(mod(floor(u), n), row), vec2(12.9, 78.2))) * 43758.5);
	vec2 q = max(abs(f) - vec2(0.09, 0.11), 0.0);
	float s = smoothstep(0.14, 0.0, length(q)) * step(0.35, k);
	ALBEDO = mix(col_a, col_b, step(0.68, k)) * s * power * (0.5 + 0.5 * k) * 9.0 / (dist * dist + 5.0);
}
