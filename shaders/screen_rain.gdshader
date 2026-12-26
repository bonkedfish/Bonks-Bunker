// screen_rain — D-162 rain drops running down the camera's "lens" while you stand outside in rain (ScreenRain).
// A grid of cells, each with one drop on its own cycle: it appears, slides down leaving a thin trail, fades. The
// drops bend the picture behind them (screen texture, a small offset) and catch a little light. amount 0 = nothing
// drawn (the node is hidden then too). Cheap: one full-screen pass of a few texture reads, medium / high tier only.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float cells = 14.0;

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 g = uv * aspect * cells;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float r = h1(id);
	float alive = step(1.0 - amount, r);  // fewer cells carry a drop at low amounts
	float phase = fract(TIME * (0.12 + r * 0.25) + r * 7.0);
	float y = 0.45 - phase * 1.1;  // slides down the cell
	vec2 d = vec2(f.x - (r - 0.5) * 0.5, (f.y - y) * 0.7);
	float drop = smoothstep(0.09, 0.02, length(d)) * alive * (1.0 - phase);
	float trail = smoothstep(0.03, 0.0, abs(d.x)) * step(y, f.y) * smoothstep(0.5, 0.0, f.y - y) * alive * 0.4 * (1.0 - phase);
	vec2 bend = (d * drop * 0.6 + vec2(0.0, trail * 0.004));
	vec3 col = textureLod(screen_tex, uv - bend * 0.08, 1.5 * drop).rgb;
	col += vec3(0.08) * drop;
	COLOR = vec4(col, clamp((drop + trail) * 1.2, 0.0, 1.0));
}
