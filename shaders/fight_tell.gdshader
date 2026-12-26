// fight_tell - D-218 what an attack will hit, drawn on the floor before it lands: kind 0 = an arc in front of him, 1 = the strip of a
// charge (UV.y 0 at him), 2 = a ring that closes on the middle. progress 0..1 fills it; at 1 the blow lands.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float kind = 0.0;
uniform float progress = 0.0;
uniform float fade = 1.0;
uniform float half_arc = 0.87;
uniform vec3 tint : source_color = vec3(1.0, 0.16, 0.04);
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); float a = 0.0;
	if (kind < 0.5) {
		float ang = abs(atan(p.x, -p.y));
		float in_arc = smoothstep(half_arc + 0.03, half_arc - 0.03, ang) * smoothstep(1.0, 0.985, d);
		a = in_arc * (0.10 + 0.22 * step(d, progress) + 0.6 * smoothstep(0.045, 0.0, abs(d - 0.965)) + 0.35 * smoothstep(0.05, 0.0, abs(ang - half_arc) * d));
	} else if (kind < 1.5) {
		float edge = smoothstep(0.10, 0.0, 1.0 - abs(p.x));
		float chev = smoothstep(0.42, 0.5, abs(fract(UV.y * 7.0 + abs(p.x) * 0.35 - TIME * 1.6) - 0.5));
		a = edge * 0.7 + step(UV.y, progress) * 0.24 + chev * 0.16;
		a *= smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.96, UV.y);
	} else {
		float r = mix(1.0, 0.0, progress);
		a = smoothstep(0.05, 0.0, abs(d - 0.95)) * 0.85 + smoothstep(0.06, 0.0, abs(d - r)) * 0.6 * step(d, 0.95) + 0.14 * step(d, 0.95);
	}
	ALBEDO = tint; ALPHA = a * fade;
}
