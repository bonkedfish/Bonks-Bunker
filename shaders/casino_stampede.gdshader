// The stampede (D-216): a neon frieze of pronghorns round the whole hall, each figure one frame of the gallop (assets/casino/neon_gallop.png:
// r = tube glow, g = the painted body, b = horn tubes). They light one after another, so a herd of `herd` golden lopers runs round the room.
// UV2.x = the figure's number, UV2.y = figures in the lap. `rush` 0..1 (a big win) = the whole herd at once, faster.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D frames : filter_linear_mipmap, repeat_disable;
uniform float speed = 8.0;
uniform float herd = 3.0;
uniform float rush = 0.0;
uniform float always = 0.0;   // outside sign: every figure glows at least this much ...
uniform float cutout = 0.0;   // ... and has no board behind it (1)
varying flat vec2 idx;
void vertex() { idx = UV2; }
void fragment() {
	vec4 t = texture(frames, UV);
	float lap = idx.y; float gap = lap / herd; float on = 0.0;
	float d = mod(floor(TIME * speed) - idx.x, gap);
	float sub = fract(TIME * speed);
	on = d < 0.5 ? 1.0 : exp(-(d - 1.0 + sub) * 0.55) * 0.6;
	float r = mod(idx.x - floor(TIME * speed * 1.6), 4.0); on = mix(on, r < 0.5 ? 1.0 : 0.35, rush);
	on = max(on, always);
	if (cutout > 0.5 && max(t.r, max(t.g, t.b)) < 0.55) { discard; }
	float tube = smoothstep(0.80, 0.93, t.r); float halo = t.r * t.r * t.r;
	float horn = smoothstep(0.80, 0.93, t.b);
	vec3 gas = vec3(1.0, 0.32, 0.02); vec3 hgas = vec3(1.0, 0.04, 0.10);
	vec3 body = vec3(0.022, 0.010, 0.003) * t.g;
	vec3 off = body + vec3(0.040, 0.022, 0.012) * max(tube, horn);
	vec3 lit = body * 2.2 + gas * (tube * 0.75 + halo * 0.12) + hgas * (horn * 0.8 + t.b * t.b * t.b * 0.12);
	ALBEDO = mix(off, lit, on) + vec3(0.0025, 0.0012, 0.0018);
}
