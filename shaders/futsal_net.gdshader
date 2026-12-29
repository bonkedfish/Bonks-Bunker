// Futsal cage netting (D-198): a square mesh of thin cords drawn procedurally in world space on whatever plane
// carries it (boards' upper nets, the roof net, the goals' nets), anti-aliased, fading to its average coverage far
// away so it never shimmers. D-226: a goal's net gives where the ball hits it (hit, push, bulge: FutsalPitch), and cords right in front of the
// camera (which may stand outside the cage) fade away. D-227: COLOR tints a panel (alpha 0 = torn out), UV2.x = 1 turns the mesh into chain link.
// Presentation only.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;

uniform vec3 cord_color : source_color = vec3(0.7, 0.71, 0.72);
uniform float spacing = 0.09;  // metres between cords
uniform float thick = 0.0055;  // cord width, metres
uniform float opacity = 0.85;
uniform float tinted = 0.0;     // D-227 1 = COLOR tints the cords, alpha 0 = torn out (other users draw with any COLOR)
uniform float diamond = 0.0;    // D-227 1 = chain-link: the meshes stand on their corners
uniform vec3 hit = vec3(0.0);   // world
uniform vec3 push = vec3(0.0, 0.0, 1.0);
uniform float bulge = 0.0;      // metres

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (abs(bulge) > 0.001) {
		float d = length(wpos - hit);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(push * bulge * exp(-d * d * 1.6), 0.0)).xyz;
	}
	wnorm = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = wnorm.x > wnorm.y && wnorm.x > wnorm.z ? wpos.zy : (wnorm.y > wnorm.z ? wpos.xz : wpos.xy);
	uv = mix(uv, vec2(uv.x + uv.y, uv.x - uv.y) * 0.70711, max(diamond, step(0.5, UV2.x)));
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
	ALBEDO = cord_color * mix(vec3(1.0), COLOR.rgb, tinted);
	ROUGHNESS = 0.85;
	ALPHA = cov * opacity * mix(1.0, COLOR.a, tinted) * smoothstep(0.6, 3.2, -VERTEX.z);
}
