// Casino playing card (D-200): one cell of assets/casino/cards.png (13 x 5 cells) per instance - instance uniform
// `card` 0..51 = rank + 13 * suit, 52 = the back. A plain quad; alpha-scissored rounded corners.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
instance uniform int card = 52;

void fragment() {
	int c = clamp(card, 0, 52);
	vec2 cell = c >= 52 ? vec2(0.0, 4.0) : vec2(float(c % 13), float(c / 13));
	vec4 t = texture(atlas, (cell + UV) / vec2(13.0, 5.0));
	ALBEDO = t.rgb;
	ROUGHNESS = 0.55;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
