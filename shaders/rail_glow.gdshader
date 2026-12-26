// The glowing parts of Dorn's railgun (D-219): UV.x = when a part lights up while charging (0 capacitors .. 1 muzzle), UV.y = its kind
// (under 0.4 neon tube: orange, else blue-white coil ring). charge comes per gun from CharacterAnimator.set_charge. Dark glass at rest.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

instance uniform float charge : hint_range(0.0, 1.2) = 0.0;
uniform vec3 tube_color : source_color = vec3(1.0, 0.2, 0.02);
uniform vec3 coil_color : source_color = vec3(0.16, 0.5, 1.0);
uniform float strength = 1.0;

void fragment() {
	bool tube = UV.y < 0.4;
	float full = smoothstep(0.97, 1.0, charge);
	float at = tube ? clamp((UV.x - 0.05) * 1.75, 0.0, 1.0) * 0.92 : UV.x * 0.94;  // the last of the five tubes = full
	float on = smoothstep(at, at + 0.05, charge) * step(0.001, charge);
	float flick = 0.9 + 0.1 * sin(TIME * (43.0 + UV.x * 31.0)) * (1.0 - full * 0.5);
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 col = tube ? tube_color : coil_color;
	ALBEDO = mix(tube ? vec3(0.06, 0.03, 0.02) : vec3(0.16, 0.18, 0.19), col * 0.1, on);
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	EMISSION = col * on * flick * strength * (0.45 + 0.75 * (tube ? 1.0 - edge : edge)) * (1.0 + full * 0.8);
}
