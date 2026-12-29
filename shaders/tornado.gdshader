// tornado — D-224 W the funnel (scripts/world/tornado.gd builds the mesh): a cone that hangs from a turning, lowered ceiling of cloud and narrows down to the ground,
// everything in one draw, told apart by COLOR.r: 0 the cone, 0.33 a torn sleeve round it, 0.66 the ceiling, 1 puffs - soft cards that always face the camera and go
// round: dust and dirt at the foot, scraps along the cone's edge, cloud where it meets the sky (COLOR.g = seed, COLOR.b = kind: 0 dirt, 0.5 scrap, 1 cloud).
// Skins: UV.x = once round, UV.y = 0 at the ground .. 1 in the cloud, their edges eaten away by spinning noise. Puffs: VERTEX = (radius, height, size), UV = the corner.
// It comes down out of the cloud as `power` grows and goes back up. Unlit (lit = how bright the open air is, sun_dir = the side the light comes from) and without the
// scene's fog, which would hide it 600 m away: it fades into `haze` slower (haze_per_m x its true distance; far away it is drawn nearer and smaller, true_scale tells).
// noise_tex: seamless noise. Depends on: nothing.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled, blend_mix;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float power = 1.0;
uniform float height_m = 340.0;
uniform float foot_m = 12.0;
uniform float lean_m = 60.0;
uniform float lit = 1.0;
uniform float true_scale = 1.0;
uniform float cam_m = 300.0;  // how far the camera stands from its middle: only from inside is the far wall drawn (the skins are not sorted)
uniform float haze_per_m = 0.00014;
uniform vec3 haze : source_color = vec3(0.4, 0.45, 0.4);
uniform vec3 cloud_color : source_color = vec3(0.165, 0.19, 0.18);
uniform vec3 dirt_color : source_color = vec3(0.185, 0.182, 0.155);
uniform vec3 sun_dir = vec3(0.4, 0.5, 0.3);

varying float v_kind;
varying float v_sort;   // puffs: kind; skins: 0
varying float v_seed;
varying float v_face;   // > 0: this side is turned to the camera
varying float v_side;   // -1 in its own shade .. 1 toward the light
varying float v_y;      // metres above its foot

float cone(float h) {  // radius in feet of the funnel at this height
	return 1.0 + 2.6 * h + 4.6 * h * h + 7.5 * h * h * h * h;
}

vec2 rope(float h) {  // how far the middle is off the straight line
	float free = h * (1.3 - h);
	return vec2(sin(h * 3.0 + TIME * 0.21) * 20.0 + sin(h * 8.1 - TIME * 0.5) * 5.0, cos(h * 2.6 - TIME * 0.18) * 16.0 + sin(h * 6.7 + TIME * 0.4) * 5.0) * free
		+ vec2(lean_m * h * h, 0.0);
}

void vertex() {
	v_kind = COLOR.r;
	v_seed = COLOR.g;
	v_sort = 0.0;
	float slim = 0.35 + 0.65 * power;
	vec3 sun = normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + 0.0001);
	if (v_kind > 0.9) {
		v_sort = COLOR.b;
		float h = VERTEX.y;                 // share of the height (scrap, cloud) or metres (dirt)
		float r = VERTEX.x;
		float size = VERTEX.z;
		float a = v_seed * TAU * 7.0;
		float y;
		vec2 c;
		if (v_sort < 0.25) {  // dirt: thrown out and up, falls back
			float life = fract(TIME * (0.07 + 0.05 * fract(v_seed * 5.3)) + v_seed * 13.0);
			a -= TIME * 26.0 / (r + 14.0);
			r = r * (0.75 + 0.6 * life) * slim;
			y = (h * sin(life * PI) * 1.2 + size * 0.28) * slim;
			size *= (0.7 + 0.7 * life) * slim;
			v_face = smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.6, 1.0, life));
			c = rope(0.03);
		} else {
			bool cloud = v_sort > 0.75;
			a -= TIME * (cloud ? 0.11 : 0.9 / (0.35 + h));
			y = height_m * h;
			r = cloud ? r : foot_m * cone(h) * slim * (0.88 + 0.22 * r);
			float out_yet = smoothstep(1.0 - power * 1.12, 1.12 - power * 1.12, h);
			v_face = cloud ? 1.0 : out_yet;
			c = rope(min(h, 1.0));
		}
		vec3 out_dir = vec3(cos(a), 0.0, sin(a));
		vec3 mid = out_dir * r + vec3(c.x, y, c.y);
		vec2 q = UV * 2.0 - 1.0;
		float t = v_seed * 50.0 + TIME * (v_sort > 0.75 ? 0.05 : 0.5) * (fract(v_seed * 3.1) - 0.5);
		if (v_sort < 0.25) { q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q; }
		vec2 q0 = q;
		if (v_sort > 0.75) { q.y *= 0.42; }        // the ceiling lies flat
		else if (v_sort > 0.25) { q = vec2(q0.x * 1.5, q0.y * 0.8 + q0.x * 0.55); }  // scraps are drawn out along the turn
		VERTEX = mid + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size;
		v_y = VERTEX.y;
		v_side = dot(out_dir, sun) * 0.7 + dot(INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y, normalize(sun_dir)) * 0.45;
	} else {
		float h = UV.y;
		float a = UV.x * TAU;
		vec3 out_dir = vec3(cos(a), 0.0, sin(a));
		float r;
		float y;
		float slope;  // metres the skin goes out for a metre up: which way it faces
		if (v_kind > 0.6) {
			y = height_m * mix(0.9, 1.12, smoothstep(0.0, 0.75, h));
			r = mix(foot_m * 9.0, 560.0, h * h * 0.6 + h * 0.4) * (1.0 + 0.09 * sin(a * 2.0 + TIME * 0.12) + 0.05 * sin(a * 5.0 - TIME * 0.2));
			slope = 4.0;
		} else {
			float lump = textureLod(noise_tex, vec2(UV.x * 2.0 + TIME * 0.16 * (1.3 - h), h * 1.6 - TIME * 0.03), 1.0).r - 0.5;
			y = height_m * h;
			float k = foot_m * slim * (v_kind > 0.2 ? 1.42 : 1.0);
			r = cone(h) * k * (1.0 + lump * 0.5 + 0.06 * sin(a * 2.0 + h * 9.0 - TIME * 2.0));
			slope = (cone(h + 0.02) - cone(h - 0.02)) * k / (0.04 * height_m);
		}
		vec2 c = rope(min(h, 1.0) * (v_kind > 0.6 ? 0.0 : 1.0) + (v_kind > 0.6 ? 1.0 : 0.0));
		VERTEX = vec3(out_dir.x * r + c.x, y, out_dir.z * r + c.y);
		NORMAL = normalize(out_dir - vec3(0.0, slope, 0.0));
		vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		v_face = dot(normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), -normalize(vp));
		v_side = dot(out_dir, sun);
		v_y = y;
	}
}

void fragment() {
	float a;
	vec3 col;
	float light = mix(0.5, 1.45, smoothstep(-0.9, 0.95, v_side));
	if (v_kind > 0.9) {
		vec2 q = UV * 2.0 - 1.0;
		float rr = dot(q, q);
		float n = texture(noise_tex, UV * 0.45 + vec2(v_seed * 7.0, v_seed * 3.0) + vec2(0.0, TIME * 0.02)).r * 0.65
			+ texture(noise_tex, UV * 1.3 + vec2(v_seed * 4.0, TIME * 0.03)).r * 0.35;
		float body = smoothstep(1.0, 0.0, rr);
		a = smoothstep(0.42, 0.95, body * 0.72 + n * 0.62) * v_face;
		if (v_sort < 0.25) {
			a *= 0.62 * smoothstep(-0.5, 5.0, v_y);
			col = dirt_color * (0.6 + n * 0.8);
		} else if (v_sort < 0.75) {
			a *= 0.34;
			col = mix(dirt_color, cloud_color, smoothstep(5.0, 130.0, v_y)) * (0.55 + n * 0.8);
		} else {
			a *= 0.5;
			col = cloud_color * (0.55 + n * 0.75);
		}
	} else if (v_kind > 0.6) {
		float h = UV.y;
		float t = TIME * 0.035;
		vec2 q = vec2(cos(UV.x * TAU + t), sin(UV.x * TAU + t)) * (0.16 + h) * 0.7;
		float n = texture(noise_tex, q).r * 0.62 + texture(noise_tex, q * 2.7 + 0.37).r * 0.38;
		a = (1.0 - smoothstep(0.2, 0.95, h + (n - 0.5) * 1.1)) * 0.94;
		col = cloud_color * (0.4 + n * 1.05);
		light = mix(light, 1.0, 0.5);
	} else {
		if (v_face < 0.0 && cam_m > foot_m * 2.2) { discard; }
		float h = UV.y;
		bool sleeve = v_kind > 0.2;
		float turn = TIME * (sleeve ? 0.13 : 0.2) * (1.35 - h);
		vec2 u = vec2(UV.x * 2.0 + turn + h * 1.3, h * 2.0 - TIME * 0.05);
		float n = texture(noise_tex, u).r * 0.55 + texture(noise_tex, u * vec2(2.0, 1.7) + vec2(turn * 0.7, 0.2)).r * 0.3 + texture(noise_tex, u * vec2(5.0, 4.1) + vec2(turn * 1.9, 0.6)).r * 0.15;
		float torn = abs(v_face) + (n - 0.5) * (sleeve ? 1.5 : 0.8);  // the noise eats the outline
		float tip = 1.0 - power * 1.12;
		float down = smoothstep(tip - 0.02, tip + 0.12, h + (n - 0.5) * 0.2);
		a = down * (sleeve ? smoothstep(0.35, 1.0, torn) * smoothstep(0.42, 0.62, n) * 0.62 : smoothstep(0.1, 0.55, torn) * 0.95);
		a *= smoothstep(0.0, 0.05, h + (n - 0.5) * 0.06);
		a *= 1.0 - smoothstep(0.86, 1.0, h) * 0.6;  // melts into the ceiling
		col = mix(dirt_color, cloud_color, smoothstep(0.02, 0.38, h + (n - 0.5) * 0.25)) * (0.42 + n * 1.0);
	}
	float dist = length(VERTEX) * true_scale;
	a *= smoothstep(2.0, 12.0, dist);  // no wall of brown right on the lens
	col *= light * mix(0.2, 1.2, lit);
	ALBEDO = mix(haze, col, exp(-dist * haze_per_m));
	ALPHA = clamp(a, 0.0, 1.0);
}
