// Worn glass (D-218): old window panes. Clear in the middle, dust and dried rain towards the frame, drips, now and then a crack that catches the light.
// Same vertex data and mask as worn_surface. Made by scripts/visual/worn_materials.gd.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/worn_common.gdshaderinc"
uniform vec3 tint = vec3(0.02, 0.03, 0.035);  // linear
uniform float alpha = 0.45;
uniform float dirt = 0.6;
uniform float broken = 0.4;

void fragment() {
	vec3 n0 = normalize(facing); vec3 t; vec3 b; vec2 p; face_frame(n0, t, b, p);
	vec4 m = texture(mask, p / 1.7); vec4 big = texture(mask, p.yx / 6.3 + 0.2);
	float rim = 0.0;
	if (UV2.x > 0.004) { vec2 q = min(UV, UV2 - UV); rim = smoothstep(0.22, 0.0, min(q.x, q.y)); }
	float film = dirt * wear * clamp(0.16 + 0.55 * smoothstep(0.40, 0.75, m.g) * (0.5 + big.g) + 0.55 * rim * (0.4 + m.g) + 0.45 * m.r, 0.0, 1.0);
	float cr = broken * wear * m.a * smoothstep(0.42, 0.62, big.g);
	ALBEDO = mix(tint, vec3(0.23, 0.20, 0.155), clamp(film * 1.2, 0.0, 1.0)) + vec3(0.55, 0.60, 0.60) * cr;
	ALPHA = clamp(mix(alpha, 0.93, film) + cr * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(0.06, 0.85, clamp(film + cr, 0.0, 1.0)); METALLIC = 0.0; SPECULAR = 0.6;
	vec3 n = normalize(n0 + t * (m.g - 0.5) * 0.05 + b * (big.g - 0.5) * 0.05);  // old panes wobble
	n = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz); NORMAL = FRONT_FACING ? n : -n;
}
