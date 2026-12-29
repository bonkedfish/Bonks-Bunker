// Sky with drifting clouds (D-099) and a day/night cycle (D-110): a gradient sky (horizon -> zenith) with a sun
// (or, after dark, moon) disc, and two layers of fbm
// clouds projected onto a flat cloud deck, drifting with `wind`. Weather (Atmosphere.set_weather) moves cloud_cover
// (0 clear .. 1 overcast), storm (darkens and greys everything) and flash (lightning lights the clouds). DayNight
// (Atmosphere.set_time_of_day) moves `night` (0 day .. 1 full night: the colours go deep blue and stars come out),
// `dusk` (orange along the horizon at sunrise and sunset) and `disc` (fades the sun/moon disc out at the horizon).
// D-135: two star layers (many faint + a few bright, warm to blue-white), and a proper moon: a bigger pale disc with
// darker maria, a darkened rim and a soft blue halo (all only in the visible pass, not the radiance cubemap).
// D-162: in a storm the clouds roll (drift = extra offset Atmosphere adds while storm > 0) and their bellies darken;
// dust (a dust storm) browns the whole sky and hides the deck; red_dusk turns the sunset blood red (the rare sky
// event after a dust storm).
// D-221: the result is kept finite and in range (a NaN or an endless value in the sky feeds the radiance map and the eye's
// exposure); clouds end above the band where the flat deck used to be cut off (white streaks standing on the horizon).
// D-224: glow = a radiation storm: green light rolling through the clouds (one more fbm, only while it is on); flash_color = the lightning's.
// Cheap:
// sky shaders render to a cached radiance map; only the visible sky pass runs the noise each frame.
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.33, 0.48, 0.68);
uniform vec3 horizon_color : source_color = vec3(0.86, 0.7, 0.5);
uniform vec3 ground_color : source_color = vec3(0.3, 0.25, 0.2);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.95, 0.88);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.52, 0.5);
uniform vec3 storm_color : source_color = vec3(0.24, 0.25, 0.28);
uniform float curve = 0.35;
uniform float cloud_cover = 0.4;
uniform float storm = 0.0;
uniform float flash = 0.0;
uniform vec2 wind = vec2(0.004, 0.002);
uniform float cloud_scale = 1.6;
uniform float sun_size = 0.9994;
uniform vec3 night_top : source_color = vec3(0.015, 0.03, 0.08);
uniform vec3 night_horizon : source_color = vec3(0.06, 0.08, 0.16);
uniform vec3 night_cloud : source_color = vec3(0.16, 0.19, 0.28);
uniform vec3 night_cloud_shade : source_color = vec3(0.05, 0.06, 0.11);
uniform vec3 dusk_color : source_color = vec3(1.0, 0.55, 0.28);
uniform float night = 0.0;
uniform float dusk = 0.0;
uniform float disc = 1.0;
uniform float star_strength = 0.75;
uniform float moon_size = 0.9993;
uniform vec2 drift = vec2(0.0);       // D-162
uniform float dust = 0.0;
uniform vec3 dust_color : source_color = vec3(0.62, 0.45, 0.28);
uniform float glow = 0.0;             // D-224
uniform vec3 glow_color = vec3(0.22, 0.95, 0.36);
uniform vec3 flash_color = vec3(1.0, 1.03, 1.16);
uniform float red_dusk = 0.0;
uniform vec3 red_dusk_color : source_color = vec3(0.95, 0.22, 0.1);  // cos of the moon's angular radius (bigger than the sun's disc)

float hash(vec2 p) {  // Hoskins hash12: no diagonal banding (the old fract(p * k) hash streaked)
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(1.7, 9.2);  // rotate each octave: no grid-aligned edges
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = EYEDIR;
	float h = clamp(dir.y, -1.0, 1.0);
	float up = pow(clamp(h, 0.0001, 1.0), curve);
	vec3 horizon = mix(horizon_color, night_horizon, night);
	vec3 top = mix(top_color, night_top, night);
	horizon = mix(horizon, dusk_color, dusk * 0.55 * (1.0 - night * 0.5));  // sunrise / sunset band
	vec3 col = mix(horizon, top, up);
	if (h < 0.0) {
		col = mix(horizon, mix(ground_color, night_top, night), clamp(-h * 4.0, 0.0, 1.0));
	}
	if (night > 0.02 && h > 0.0 && !AT_CUBEMAP_PASS) {  // stars: one point per cell of two grids (bright + faint)
		float vis = night * star_strength * smoothstep(0.0, 0.25, h) * (1.0 - cloud_cover * 0.7);
		for (int layer = 0; layer < 2; layer++) {
			float density = layer == 0 ? 26.0 : 61.0;
			vec2 sp = dir.xz / max(h + 0.25, 0.1) * density + float(layer) * 17.3;
			vec2 si = floor(sp);
			float twinkle = 0.7 + 0.3 * sin(TIME * (1.3 + hash(si + 2.0) * 1.5) + hash(si) * 40.0);
			float star = layer == 0 ? pow(hash(si + 7.1), 42.0) * step(0.55, hash(si * 1.7 + 3.3))
				: pow(hash(si + 3.9), 9.0) * step(0.45, hash(si * 2.3 + 1.1)) * 0.35;
			float d = length(fract(sp) - 0.5 - (vec2(hash(si + 11.0), hash(si + 23.0)) - 0.5) * 0.6);
			vec3 tint = mix(vec3(1.0, 0.82, 0.62), vec3(0.75, 0.85, 1.0), hash(si + 31.0));  // warm .. blue-white
			col += tint * star * smoothstep(layer == 0 ? 0.16 : 0.09, 0.0, d) * vis * twinkle;
		}
	}
	vec3 sun_dir = LIGHT0_DIRECTION;
	float sd = dot(dir, sun_dir);
	if (LIGHT0_ENABLED) {
		col += LIGHT0_COLOR * pow(max(sd, 0.0), 32.0) * 0.25 * (1.0 - storm) * disc * (1.0 - night);  // glow round the sun
		float clear_sky = (1.0 - cloud_cover * 0.8) * (1.0 - storm) * disc;
		vec3 sun_body = LIGHT0_COLOR * 4.0;
		col = mix(col, sun_body, smoothstep(sun_size, sun_size + 0.0003, sd) * clear_sky * (1.0 - night));
		if (night > 0.0) {  // the moon: pale disc, maria, darker rim, soft halo
			col += vec3(0.5, 0.6, 0.85) * pow(max(sd, 0.0), 900.0) * 0.12 * clear_sky * night;
			float r = sqrt(max(1.0 - sd * sd, 0.0)) / sqrt(1.0 - moon_size * moon_size);  // 0 centre .. 1 rim
			vec3 side = normalize(cross(sun_dir, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0002));
			vec2 mp = vec2(dot(dir - sun_dir, side), dot(dir - sun_dir, cross(side, sun_dir))) * 60.0;
			float maria = smoothstep(0.45, 0.75, fbm(mp * 1.3 + 4.0));
			vec3 moon = vec3(0.88, 0.9, 0.95) * (1.0 - maria * 0.35) * (1.0 - r * r * 0.35);
			col = mix(col, moon, smoothstep(moon_size, moon_size + 0.00012, sd) * clear_sky * night);
		}
	}
	float deck = 0.5;  // D-224 how thick the cloud is here: even a closed sky has shapes in it
	if (h > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 uv = dir.xz / max(h, 0.06) * cloud_scale * 0.35;  // a flat cloud deck seen from below
		vec2 t = wind * TIME + drift;
		vec2 warp = vec2(fbm(uv * 0.6 + t), fbm(uv * 0.6 - t + 5.3)) - 0.5;  // bends the noise grid so no straight edges show
		float n = fbm(uv + warp * 0.9 + t) * 0.65 + fbm(uv * 2.7 + warp - t * 1.6) * 0.35;
		float edge = mix(0.62, 0.25, clamp(cloud_cover + storm * 0.4, 0.0, 1.0));
		float c = smoothstep(edge, edge + 0.22, n) * smoothstep(0.05, 0.16, h);
		vec3 cc = mix(mix(cloud_color, night_cloud, night), mix(cloud_shade, night_cloud_shade, night),
			smoothstep(edge, edge + 0.5, n));
		cc = mix(cc, mix(dusk_color, red_dusk_color, red_dusk) * 0.9, dusk * (0.45 + red_dusk * 0.4) * (1.0 - night * 0.6));
		cc = mix(cc, storm_color * (0.55 + smoothstep(edge, edge + 0.5, n) * 0.45), storm);  // dark bellies
		cc += flash_color * 0.88 * flash * c;
		col = mix(col, cc, c);
		deck = mix(0.5, n, smoothstep(0.03, 0.2, h));
	}
	col = mix(col, storm_color * (0.8 + 0.4 * up) * (1.0 + (0.5 - deck) * 2.6 * smoothstep(0.86, 0.95, storm)), storm * mix(0.75, 1.0, smoothstep(0.86, 0.95, storm)));
	col = mix(col, red_dusk_color * (0.7 + 0.3 * (1.0 - up)), red_dusk * dusk * 0.55 * (1.0 - up) * (1.0 - night));
	col = mix(col, dust_color * (0.75 + 0.35 * (1.0 - up)), dust * 0.85);
	if (glow > 0.001) {
		float g = 0.035 * smoothstep(-0.1, 0.35, h);
		if (h > 0.0 && !AT_CUBEMAP_PASS) {
			vec2 gp = dir.xz / max(h, 0.09) * cloud_scale * 0.4 + drift * 0.7;
			vec2 gw = vec2(noise(gp * 0.7 + TIME * 0.03), noise(gp * 0.7 - TIME * 0.025 + 7.0)) - 0.5;
			float vein = 1.0 - abs(fbm(gp * 1.3 + gw * 1.6) * 2.0 - 1.0);  // ridges: glowing seams between the clouds
			float pulse = 0.55 + 0.45 * noise(gp * 0.5 + vec2(TIME * 0.22, -TIME * 0.13));
			g += (pow(vein, 16.0) * 0.5 + pow(vein, 5.0) * 0.1) * pulse * smoothstep(0.07, 0.24, h);
		}
		col += glow_color * g * glow;
	}
	col += flash_color * 0.6 * flash * 0.35;
	COLOR = min(max(col, vec3(0.0)), vec3(12.0));  // max first: it drops a NaN
}
