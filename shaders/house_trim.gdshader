// HouseTrim (D-218) - everything modelled on the generated houses and shops in one mesh and one draw per cell: painted wood, metal,
// stone, porch shingles, doors, garage doors, windows, awnings. Vertex contract (tools/map_import/trim_mesh.gd):
//   COLOR.rgb = colour, COLOR.a = (kind + 0.5) / 32 (kinds below; anything from 28 up = painted wood, the old meshes)
//   UV = metres on the surface for shingles / awnings / dentils, 0..1 for doors, metres from the middle for windows
//   windows: COLOR.r = width / 4 m, COLOR.g = height / 4 m, COLOR.b = (state + 8 x muntins + 32 x random 0-7) / 255
// Flaking, dirt and rust by world position; one shared photo (flaked paint) gives the wear its shape. Depends on: house_common.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/house_common.gdshaderinc"

const int WOOD = 0;
const int METAL = 1;
const int STONE = 2;
const int SHINGLE = 3;
const int DOOR_PANEL = 4;   // six raised panels
const int DOOR_LITE = 5;    // glass in the upper half
const int DOOR_SLAB = 6;    // flush with three small lights
const int DOOR_SHOP = 7;    // glass in a frame
const int GARAGE = 8;       // UV.x metres, UV.y 0..1
const int GARAGE_LITE = 9;
const int WINDOW = 10;
const int DARK = 11;
const int AWNING = 12;
const int DENTIL = 13;
const int LOUVRE = 14;      // shutters and attic vents, UV metres
const int PRINT = 15;       // small painted things: digits, plates (hardly worn)
const int LETTERS = 16;     // a faded shop name: UV in the atlas, COLOR = the board, letters light or dark against it

uniform sampler2D flake_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shingle_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D letter_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float peel = 0.5;
uniform vec3 wood_color : source_color = vec3(0.42, 0.37, 0.31);
uniform vec3 rust_color : source_color = vec3(0.36, 0.17, 0.08);
global uniform float wetness;

varying vec3 world_n;
varying vec3 world_p;
varying flat vec4 paint;

void vertex() {
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = COLOR;
}

// Raised panel: x = height (0 joint .. 1), yz = its slope. p inside a box of half size h.
vec3 panel(vec2 p, vec2 h, float bevel) {
	vec2 e = h - abs(p);
	float d = min(e.x, e.y);
	if (d < 0.0) {
		return vec3(1.0, 0.0, 0.0);
	}
	float up = smoothstep(0.0, bevel, d);
	vec2 s = (e.x < e.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y))) * (1.0 - up);
	return vec3(mix(0.55, 1.0, up), s);
}

void fragment() {
	int kind = int(paint.a * 32.0);
	kind = kind > 27 ? WOOD : kind;
	vec3 wn = normalize(world_n);
	vec3 right = abs(wn.y) > 0.8 ? vec3(1.0, 0.0, 0.0) : normalize(cross(wn, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, wn);
	vec2 m = vec2(dot(world_p, right), dot(world_p, up));  // metres on any flat face
	vec3 alb = pow(paint.rgb, vec3(2.2));  // vertex colours are written as sRGB
	float rough = 0.7;
	float metal = 0.0;
	float spec = 0.5;
	vec2 tilt = vec2(0.0);
	float wear = 1.0;
	bool glassy = false;
	if (kind == WINDOW) {
		int code = int(paint.b * 255.0 + 0.5);
		vec3 view = normalize(CAMERA_POSITION_WORLD - world_p);
		vec2 look = -vec2(dot(view, right), view.y) / max(dot(view, wn), 0.15);
		float seed = hc_hash(vec2(float(code) * 1.7, paint.g * 91.0));
		float tone = hc_hash(vec2(float(code >> 5), 4.0));
		vec3 sash = tone < 0.6 ? vec3(0.52, 0.50, 0.44) : (tone < 0.8 ? vec3(0.13, 0.12, 0.11) : vec3(0.22, 0.17, 0.12));
		WindowLook w = window_look(UV, paint.rg * 2.0, look, code & 7, (code >> 3) & 3, seed, sash);
		alb = w.albedo;
		rough = w.rough;
		metal = w.metal;
		spec = w.spec;
		glassy = true;
	} else if (kind == DARK) {
		rough = 1.0;
		spec = 0.1;
		glassy = true;
	} else if (kind == LETTERS) {
		float ink = texture(letter_tex, UV).r * (0.45 + 0.55 * smoothstep(0.25, 0.6, hc_noise(m * 2.3)));
		vec3 letter = dot(alb, vec3(0.3, 0.59, 0.11)) > 0.13 ? vec3(0.05, 0.045, 0.04) : (paint.b > paint.r ? vec3(0.50, 0.46, 0.36) : vec3(0.52, 0.37, 0.14));
		alb = mix(alb, letter, ink * 0.8);
	} else if (kind == PRINT) {
		alb *= 0.8 + 0.25 * hc_noise(m * 14.0);
		wear = 0.0;
	} else if (kind == METAL) {
		float r = hc_noise(m * vec2(3.0, 1.2)) * 0.6 + hc_noise(m * 17.0) * 0.4;
		float rust = smoothstep(0.56, 0.72, r + 0.10);
		alb = mix(alb * (0.85 + 0.2 * r), rust_color * (0.5 + r), rust * 0.85);
		rough = mix(0.45, 0.95, rust);
		metal = 0.35 * (1.0 - rust);
		wear = 0.0;
	} else if (kind == STONE || kind == DENTIL) {
		float g = hc_noise(m * 3.0) * 0.5 + hc_noise(m * 21.0) * 0.5;
		alb *= 0.72 + 0.45 * g;
		if (kind == DENTIL) {
			float f = fract(UV.x / 0.22) - 0.5;
			float aa = fwidth(UV.x) / 0.22;
			float gap = smoothstep(0.26 - aa, 0.26 + aa, abs(f));
			alb *= mix(1.0, 0.3, gap * clamp(1.6 - aa * 3.0, 0.35, 1.0));
			tilt.x = sign(f) * smoothstep(0.2, 0.26, abs(f)) * (1.0 - gap);
		}
		alb = mix(alb, vec3(0.10, 0.095, 0.08), smoothstep(0.62, 0.85, hc_noise(vec2(m.x * 4.0, m.y * 0.7))) * 0.5);
		rough = 0.95;
		wear = 0.0;
	} else if (kind == SHINGLE) {
		vec3 t = texture(shingle_tex, vec2(UV.x, UV.y) / 2.0).rgb;
		alb = alb * (0.35 + t * 2.4) * (0.8 + 0.35 * hc_noise(UV * 1.4));
		rough = 0.95;
		wear = 0.0;
	} else if (kind == AWNING) {
		float a = fwidth(UV.x);
		float s = smoothstep(0.25 - a * 2.0, 0.25 + a * 2.0, abs(fract(UV.x / 0.62) - 0.5));
		alb = mix(alb, vec3(0.62, 0.58, 0.48), s * step(0.5, hc_hash(paint.rg * 9.0)));
		float stain = hc_noise(UV * vec2(2.2, 0.8)) * 0.6 + hc_noise(UV * 9.0) * 0.4;
		alb *= mix(1.05, 0.45, smoothstep(0.4, 0.85, stain));
		alb = mix(alb, vec3(0.025), smoothstep(0.80, 0.83, hc_noise(UV * vec2(4.0, 1.7) + 9.0)));  // torn through
		tilt.x = 0.25 * sin(UV.x * 10.13);
		rough = 0.95;
		wear = 0.0;
	} else if (kind == LOUVRE) {
		float a = fwidth(UV.y) / 0.045;
		float f = fract(UV.y / 0.045);
		alb *= mix(0.72, mix(0.35, 1.05, f), clamp(1.5 - a, 0.0, 1.0));
		tilt.y = -0.35 * clamp(1.5 - a, 0.0, 1.0);
	} else if (kind >= DOOR_PANEL && kind <= GARAGE_LITE) {
		vec2 p = UV;
		vec3 k = vec3(1.0, 0.0, 0.0);
		vec4 pane = vec4(0.0);  // middle, half size of the glass this point is in
		if (kind == DOOR_PANEL) {
			vec2 q = vec2((abs(p.x - 0.5) - 0.23) * 0.95, p.y);
			float row = q.y > 0.80 ? 0.875 : (q.y > 0.42 ? 0.61 : 0.23);
			float hy = q.y > 0.80 ? 0.055 : (q.y > 0.42 ? 0.155 : 0.155);
			k = panel(vec2(q.x, (q.y - row) * 2.1), vec2(0.16, hy * 2.1), 0.035);
			k.y *= sign(p.x - 0.5);
		} else if (kind == DOOR_LITE) {
			if (p.y > 0.5) {
				pane = vec4(0.5, 0.71, 0.33, 0.19);
			} else {
				k = panel(vec2((p.x - 0.5) * 0.95, (p.y - 0.25) * 2.1), vec2(0.31, 0.33), 0.04);
			}
		} else if (kind == DOOR_SLAB) {
			pane = vec4(0.5, p.y > 0.82 ? 0.88 : (p.y > 0.70 ? 0.76 : 0.64), 0.17, 0.042);
			pane *= step(0.58, p.y);
		} else if (kind == DOOR_SHOP) {
			float leaf = p.x < 0.5 ? 0.25 : 0.75;
			pane = vec4(leaf, 0.56, 0.19, 0.37);
			k = panel(vec2((p.x - leaf) * 1.8, (p.y - 0.09) * 2.1), vec2(0.34, 0.09), 0.03);
		} else {
			float w = UV.x;  // metres; four rows of panels about 0.6 m wide
			float row = floor(p.y * 4.0);
			vec2 q = vec2((fract(w / 0.62) - 0.5) * 0.62, (fract(p.y * 4.0) - 0.5) * 0.57);
			if (kind == GARAGE_LITE && row > 2.5) {
				pane = vec4(0.0, 0.0, 1.0, 1.0);
				p = q / vec2(0.25, 0.17) * 0.5;
				pane = max(abs(p.x), abs(p.y)) < 0.5 ? vec4(0.0, 0.0, 0.5, 0.5) : vec4(0.0);
			} else {
				k = panel(q, vec2(0.26, 0.2), 0.03);
			}
			k.x *= 1.0 - 0.55 * hc_line(0.285 - abs(q.y), 0.006, fwidth(q.y));  // seams between the sections
		}
		vec2 in_pane = abs(p - pane.xy) - pane.zw;
		if (pane.z > 0.0 && max(in_pane.x, in_pane.y) < 0.0) {
			float dirt = hc_noise(m * 6.0) * 0.6 + 0.2;
			alb = mix(vec3(0.015), vec3(0.24, 0.22, 0.18), dirt * 0.5);
			rough = mix(0.08, 0.5, dirt);
			metal = 0.2;
			glassy = true;
		} else {
			alb *= k.x;
			tilt = k.yz * 0.9;
			alb *= 1.0 - 0.45 * smoothstep(0.16, 0.0, p.y) * (0.5 + 0.5 * hc_noise(m * 9.0));  // kicked and splashed at the foot
			float knob = length((UV - vec2(kind == DOOR_SHOP ? 0.44 : 0.91, 0.46)) * vec2(0.95, 2.1));
			if (kind < GARAGE && knob < 0.035) {
				alb = vec3(0.45, 0.36, 0.2);
				metal = 0.7;
				rough = 0.4;
				glassy = true;
			}
		}
	}
	if (!glassy && wear > 0.0) {  // paint flaking off wood
		bool tall = abs(dot(wn, vec3(0.0, 1.0, 0.0))) < 0.5;
		vec3 t = texture(flake_tex, tall ? m.yx * vec2(0.9, 1.4) : m * vec2(0.9, 1.4)).rgb;
		float bare = smoothstep(-0.01, 0.16, t.r - t.b);
		float where = hc_noise(m * 1.1 + paint.rg * 40.0);
		float off = bare * smoothstep(1.0 - peel, 1.1 - peel * 0.6, where + 0.2);
		float l = dot(t, vec3(0.3, 0.59, 0.11));
		alb = mix(alb * (0.82 + 0.3 * hc_noise(m * vec2(2.0, 5.0))), wood_color * (0.5 + l * 2.0), off);
		alb *= 1.0 - 0.22 * smoothstep(0.5, 0.9, hc_noise(vec2(m.x * 9.0, m.y * 0.8)));
		rough = mix(0.62, 0.95, off);
	}
	alb *= glassy ? 1.0 : mix(1.0, 0.8, wetness);
	rough = mix(rough, rough * 0.7, wetness);
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	if (tilt != vec2(0.0)) {
		vec3 bent = normalize(wn + (right * tilt.x + up * tilt.y) * 0.6);
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	}
}
