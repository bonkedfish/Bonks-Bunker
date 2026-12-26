// wind_motion — D-151 things the wind moves, on the generated street / yard / decay props (MultiMesh instances):
// vertex displacement only (no extra passes, no extra draws), driven by the D-137 weather wind globals so the
// strength follows the weather (calm in fog, swinging in a storm). Vertex colour as albedo, double sided.
// mode 0 swing  - hanging sign: everything below the pivot (local y < 0) swings about the local Z axis (the arm)
//      1 flag   - cloth along +X from the hoist at x = 0: turns downwind about the hoist, waves, droops when calm
//      2 rattle - chain-link: a fast small shiver growing with height (tier: foliage_detail, off on low)
//      3 door   - an ajar door panel hinged at x = 0: creaks open and shut a little about local Y
//      4 skitter- a loose paper / bag: flutters; half of them slide downwind a few metres, shrinking in and out at
//                 the ends of the run (tier: foliage_detail - on low they only flutter)
//      5 tarp   - cloth hanging from its top edge at local y = pivot_y: billows out, more at the bottom
// Depends on: shaders/wind.gdshaderinc (wind_dir, wind_strength, wind_gust, foliage_detail).
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/wind.gdshaderinc"

uniform int mode = 0;
uniform float amount = 1.0;
uniform float pivot_y = 1.0;
uniform float roughness_v = 0.85;
uniform float backlight = 0.35;

vec3 rot_y(vec3 v, float a) {
	return vec3(v.x * cos(a) + v.z * sin(a), v.y, -v.x * sin(a) + v.z * cos(a));
}

vec3 rot_z(vec3 v, float a) {
	return vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float ph = root.x * 0.37 + root.z * 0.71;
	vec2 d = normalize(wind_dir + vec2(0.0001));
	float gust = wind_gust * (0.5 + 0.5 * sin(TIME * 0.7 + dot(root.xz, d) * 0.03));
	float s = clamp(wind_strength + gust * 0.6, 0.0, 1.6);
	if (mode == 0) {
		if (VERTEX.y < 0.0) {
			float a = sin(TIME * (1.4 + s) + ph) * (0.05 + 0.3 * s) * amount;
			VERTEX = rot_z(VERTEX, a);
			NORMAL = rot_z(NORMAL, a);
		}
	} else if (mode == 1) {
		vec3 dl = transpose(mat3(MODEL_MATRIX)) * vec3(d.x, 0.0, d.y);
		float turn = atan(-dl.z, dl.x) * min(1.0, s * 3.0);
		float k = max(VERTEX.x, 0.0);
		VERTEX.z += sin(TIME * (3.0 + 6.0 * s) - VERTEX.x * 3.0 + ph) * (0.02 + 0.1 * s) * k * amount;
		VERTEX.y -= (1.0 - min(1.0, s * 1.4)) * 0.45 * k * k;
		VERTEX.x -= (1.0 - min(1.0, s * 1.4)) * 0.25 * k * k;
		VERTEX = rot_y(VERTEX, turn);
		NORMAL = rot_y(NORMAL, turn);
	} else if (mode == 2) {
		if (foliage_detail > 0.5) {
			VERTEX.z += sin(TIME * 23.0 + VERTEX.x * 9.0 + ph) * 0.008 * s * clamp(VERTEX.y / 2.0, 0.0, 1.0) * amount;
		}
	} else if (mode == 3) {
		float a = sin(TIME * (0.5 + 0.6 * s) + ph) * (0.03 + 0.2 * s) * amount;
		VERTEX = rot_y(VERTEX, a);
		NORMAL = rot_y(NORMAL, a);
	} else if (mode == 4) {
		float h = fract(sin(ph * 12.9898) * 43758.5453);
		float lift = abs(sin(TIME * (4.0 + 6.0 * s) + h * 20.0)) * 0.12 * s * amount;
		VERTEX = rot_z(VERTEX, sin(TIME * 5.0 + h * 9.0) * 0.4 * s * amount);
		vec3 o = vec3(0.0, lift, 0.0);
		if (foliage_detail > 0.5 && h < 0.5 && s > 0.15 && amount > 0.0) {
			float t = fract(TIME * (0.04 + 0.12 * s) + h * 7.0);
			o.xz += d * t * 6.0 * amount;
			VERTEX *= smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.85, 1.0, t));
		}
		VERTEX += wind_local(MODEL_MATRIX, o);
	} else if (mode == 5) {
		float k = clamp((pivot_y - VERTEX.y) / max(pivot_y, 0.01), 0.0, 1.0);
		VERTEX.z += (sin(TIME * (2.5 + 5.0 * s) + VERTEX.x * 2.0 + ph) * 0.6 + 0.5) * (0.03 + 0.18 * s) * k * amount;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = roughness_v;
	BACKLIGHT = ALBEDO * backlight;  // D-172 flags / tarps / laundry glow through with the sun behind
}
