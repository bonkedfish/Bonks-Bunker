// club_ball - D-216 the mirror ball itself: little flat mirrors that catch the show's colours as it turns.
shader_type spatial;
uniform vec3 col_a : source_color = vec3(1.0, 0.2, 0.6);
uniform vec3 col_b : source_color = vec3(0.3, 0.3, 1.0);
uniform float power = 1.0;
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
void fragment() {
	float lat = asin(clamp(op.y, -1.0, 1.0));
	float row = floor(lat / 0.085);
	float n = max(floor(cos((row + 0.5) * 0.085) * 66.0), 3.0);
	float u = atan(op.z, op.x) / 6.2831853 * n;
	vec2 f = abs(vec2(fract(u), fract(lat / 0.085)) - 0.5);
	float gap = smoothstep(0.42, 0.48, max(f.x, f.y));
	float la = (row + 0.5) * 0.085;
	float lo = (floor(u) + 0.5) / n * 6.2831853;
	vec3 fn = (MODEL_MATRIX * vec4(cos(la) * cos(lo), sin(la), cos(la) * sin(lo), 0.0)).xyz;
	vec3 r = reflect(-normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), normalize(fn));
	float g = pow(0.5001 + 0.4999 * sin(r.x * 9.0 + r.y * 5.0) * sin(r.z * 8.0 - r.y * 3.0), 6.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(fn, 0.0)).xyz);
	ALBEDO = mix(vec3(0.75), vec3(0.02), gap);
	METALLIC = 1.0;
	ROUGHNESS = 0.12;
	EMISSION = mix(col_a, col_b, step(0.0, r.x)) * g * 2.6 * power * (1.0 - gap) + vec3(0.03);
}
