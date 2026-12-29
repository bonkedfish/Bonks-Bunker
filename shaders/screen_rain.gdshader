// screen_rain — D-162 rain drops running down the camera's "lens" while you stand outside in rain (ScreenRain).
// A grid of cells, each with one drop on its own cycle: it appears, slides down leaving a thin trail, fades. The
// drops bend the picture behind them (screen texture, a small offset) and catch a little light. amount 0 = nothing
// drawn (the node is hidden then too). D-224: grain = the picture breaking up in a radiation storm (coloured specks, lines that slip
// sideways now and then), drop_tint = the drops' colour (acid rain is green). Cheap: one full-screen pass of a few texture reads, medium / high tier only.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float cells = 14.0;
uniform float grain = 0.0;
uniform float jump = 1.0;  // 0 = no slipping lines ("reduce flashing")
uniform vec3 drop_tint = vec3(1.0);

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
	float a = clamp((drop + trail) * 1.2, 0.0, 1.0);
	vec2 at = uv - bend * 0.08;
	if (grain > 0.001) {
		float tick = floor(TIME * 14.0);
		float band = floor(uv.y * 70.0);
		float slip = step(1.0 - grain * 0.05 * jump, h1(vec2(band * 0.37, tick))) * (h1(vec2(tick, band)) - 0.5);
		at.x += slip * 0.05;
		a = max(a, max(min(grain * 3.0, 0.95), step(0.0001, abs(slip))));
	}
	vec3 col = textureLod(screen_tex, at, 1.5 * drop).rgb;
	col += vec3(0.08) * drop_tint * drop;
	if (grain > 0.001) {
		vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE * 0.5);
		float n = h1(px * 0.0137 + fract(TIME * 7.31));
		float hot = step(1.0 - grain * 0.0012, h1(px * 0.0091 + fract(TIME * 3.77) * 5.0));  // rays hitting the eye
		col = mix(col, col * (0.72 + 0.56 * n), grain * 0.16);
		col += vec3(0.75, 1.0, 0.8) * hot * 0.8 * a;
	}
	COLOR = vec4(col, a);
}
