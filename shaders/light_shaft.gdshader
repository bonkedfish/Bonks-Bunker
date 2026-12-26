// LightShaft (D-144) — fake dusty sunbeam through a window: an unshaded additive box stretched along the sun
// direction (InteriorLook sets the transform and `strength`), brightest at the window and fading along its length
// and at its sides, with slow drifting dust motes. No volumetric fog, no shadows, one draw per shaft.
// Mesh: a 1 x 1 x 1 BoxMesh turned with Basis.looking_at(sun): local z +0.5 = the window, -0.5 = the far end.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.9, 0.72);
uniform float strength = 0.0;

varying vec3 v_local;

float sh_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float along = 0.5 - v_local.z;
	float side = max(abs(v_local.x), abs(v_local.y)) * 2.0;
	float a = (1.0 - along) * (1.0 - smoothstep(0.55, 1.0, side));
	float fresnel = abs(dot(NORMAL, VIEW));
	a *= fresnel * fresnel;
	vec3 cell = floor(v_local * 24.0 + vec3(0.0, TIME * 0.6, TIME * 0.25));
	float mote = step(0.985, sh_hash(cell)) * 2.5;
	ALBEDO = color * strength * a * (0.35 + mote);
}
