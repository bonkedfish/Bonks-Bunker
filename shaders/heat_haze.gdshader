// heat_haze — D-174 shimmer over barrel / house fires (FxDirector, medium / high tiers): a camera-facing quad that
// redraws what is behind it from the screen copy with a wavy offset rising upward, strongest low and in the middle,
// fading out at the edges. One draw per fire; the screen copy is shared by every haze in the frame.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.006;

void vertex() {
	// cylindrical billboard: keep world up, turn to face the camera
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 to_cam = CAMERA_POSITION_WORLD - centre;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam) + vec3(1e-5, 0.0, 0.0));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 world = centre + right * VERTEX.x * sx + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(to_cam, 0.0)).xyz);
}

void fragment() {
	float up = 1.0 - UV.y;  // 0 at the bottom (the flames) .. 1 at the top
	float m = sin(UV.x * 3.14159) * smoothstep(0.0, 0.15, up) * (1.0 - smoothstep(0.45, 1.0, up));
	vec2 wave = vec2(sin(UV.y * 19.0 + TIME * 7.0 + UV.x * 6.0), cos(UV.y * 27.0 + TIME * 5.5 - UV.x * 4.0));
	ALBEDO = textureLod(screen_tex, SCREEN_UV + wave * strength * m, 0.0).rgb;
	ALPHA = clamp(m * 4.0, 0.0, 1.0);
}
