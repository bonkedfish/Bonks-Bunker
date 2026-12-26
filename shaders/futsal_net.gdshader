// Futsal cage netting (D-198): a square mesh of thin cords drawn procedurally in world space on whatever plane
// carries it (boards' upper nets, the roof net, the goals' nets), anti-aliased, fading to its average coverage far
// away so it never shimmers. Presentation only.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;

uniform vec3 cord_color : source_color = vec3(0.7, 0.71, 0.72);
uniform float spacing = 0.09;  // metres between cords
uniform float thick = 0.0055;  // cord width, metres
uniform float opacity = 0.85;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = wnorm.x > wnorm.y && wnorm.x > wnorm.z ? wpos.zy : (wnorm.y > wnorm.z ? wpos.xz : wpos.xy);
	uv /= spacing;
	vec2 g = abs(fract(uv - 0.5) - 0.5);
	vec2 fw = max(fwidth(uv), vec2(0.0001));
	float lw = thick / spacing * 0.5;
	vec2 w = max(vec2(lw), fw * 0.5);  // never thinner than a pixel; a sub-pixel cord fades instead of fattening
	vec2 c = (1.0 - smoothstep(w - fw * 0.5, w + fw * 0.5, g)) * (vec2(lw) / w);
	float cov = max(c.x, c.y);
	float avg = 4.0 * lw - 4.0 * lw * lw;
	float far = clamp(max(fw.x, fw.y) * 1.5 - 0.3, 0.0, 1.0);
	cov = mix(cov, avg, far);
	ALBEDO = cord_color;
	ROUGHNESS = 0.85;
	ALPHA = cov * opacity;
}
