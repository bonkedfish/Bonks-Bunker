// fight_laser - D-218 the sniper's laser (kind 0, a thin box along its Z) and the dot where it ends (kind 1, a quad facing the camera).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float kind = 0.0;
uniform float power = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.02, 0.01);
void vertex() {
	if (kind > 0.5) { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
}
void fragment() {
	float a = 1.0;
	if (kind > 0.5) { float d = length(UV * 2.0 - 1.0); a = exp(-d * d * 14.0) * 1.6 + pow(clamp(1.0 - d, 0.0, 1.0), 2.0) * 0.5; }
	ALBEDO = tint * a * power;
}
