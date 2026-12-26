// Slot machine reel (D-200): a quad showing a window onto a reel strip texture (symbols stacked top to bottom, one
// per `count` of the height); instance uniform `pos` = strip position in symbols (fractional while spinning), the
// window shows `rows` symbols centred on it, darkened toward the top and bottom like a drum.
shader_type spatial;
render_mode cull_back, unshaded;

uniform sampler2D strip : source_color, filter_linear_mipmap, repeat_enable;
uniform float count = 20.0;
uniform float rows = 3.0;
instance uniform float pos = 0.0;
instance uniform float blur = 0.0;

void fragment() {
	float y = (UV.y - 0.5) * rows + pos + 0.5;
	vec3 c = texture(strip, vec2(UV.x, y / count)).rgb;
	if (blur > 0.0) {
		c = (c + texture(strip, vec2(UV.x, (y - blur) / count)).rgb + texture(strip, vec2(UV.x, (y + blur) / count)).rgb) / 3.0;
	}
	float drum = 1.0 - pow(abs(UV.y - 0.5) * 2.0, 2.0) * 0.55;
	c = mix(c, c * c, 0.7);  // D-216 C: a backlit paper strip, not a lamp - the symbols keep their colour by day too
	ALBEDO = c * drum * 0.42;
}
