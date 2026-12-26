// WeaponWear (D-146) — an overlay pass on the weapon in hand (CharacterAnimator's HeldWeapon.material_overlay):
// fine bright scratches through the finish, dark grime patches, wraps of tape round the weapon at bands along its
// length (object z, metres: realistic models have the grip at the origin and the muzzle at -Z) and one
// mismatched part - a stretch of the weapon recoloured as if swapped from another gun. Everything procedural in
// object space (no textures, no UVs needed); only the covered parts are drawn (alpha). One extra pass per held
// weapon. Numbers per weapon in data/art/weapon_wear.json (WeaponWear builds the materials).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float scratches = 0.5;
uniform float grime = 0.5;
uniform vec2 tape_a = vec2(0.0);   // z from, to (equal = none)
uniform vec2 tape_b = vec2(0.0);
uniform vec3 tape_color : source_color = vec3(0.12, 0.12, 0.12);
uniform vec2 part = vec2(0.0);     // z from, to of the mismatched part (equal = none)
uniform vec3 part_color : source_color = vec3(0.45, 0.38, 0.26);

uniform bool rest_uv2 = false;  // D-213: UV2 = the rest place (y, z) of guns with moving parts, so the wear moves with the part

varying vec3 v_obj;
varying vec3 v_onrm;

float ww_hash(vec2 p) {
	p = fract(p * vec2(311.7, 183.3));
	p += dot(p, p + 31.7);
	return fract(p.x * p.y);
}

float ww_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(ww_hash(i), ww_hash(i + vec2(1.0, 0.0)), u.x), mix(ww_hash(i + vec2(0.0, 1.0)), ww_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float band(float z, vec2 r) {
	return r.y > r.x ? step(r.x, z) * step(z, r.y) : 0.0;
}

void vertex() {
	v_obj = rest_uv2 ? vec3(VERTEX.x, UV2) : VERTEX;
	v_onrm = NORMAL;
}

void fragment() {
	vec3 an = abs(v_onrm);
	vec2 uv = an.x > an.y && an.x > an.z ? v_obj.zy : (an.y > an.z ? v_obj.xz : v_obj.xy);
	// scratches: short thin strokes in two directions, gated per cell
	float sc = 0.0;
	for (int k = 0; k < 2; k++) {
		float a = float(k) * 1.1 + 0.4;
		vec2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * uv * 90.0;
		vec2 cell = floor(r * vec2(0.25, 1.0));
		float on = step(1.0 - scratches * 0.25, ww_hash(cell + float(k) * 13.0));
		float line = 1.0 - smoothstep(0.0, 0.06, abs(fract(r.y) - 0.5));
		sc = max(sc, line * on);
	}
	float gr = smoothstep(0.55, 0.85, ww_noise(uv * 18.0) * 0.7 + ww_noise(uv * 55.0) * 0.3) * grime;
	float z = v_obj.z;
	float tape = max(band(z, tape_a), band(z, tape_b));
	float pt = band(z, part);
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	float metal = 0.0;
	float rough = 0.6;
	if (pt > 0.0) {
		col = part_color * (0.85 + ww_noise(uv * 30.0) * 0.3);
		alpha = 1.0;
		rough = 0.7;
	}
	if (gr > 0.0) {
		col = mix(col, vec3(0.09, 0.075, 0.055), gr);
		alpha = max(alpha, gr * 0.75);
		rough = mix(rough, 0.95, gr);
	}
	if (sc > 0.0 && tape < 0.5) {
		col = mix(col, vec3(0.5, 0.49, 0.46), sc);
		alpha = max(alpha, sc * 0.55);
		metal = sc * 0.9;
		rough = mix(rough, 0.35, sc);
	}
	if (tape > 0.0) {
		float wrap = 0.85 + 0.15 * step(0.5, fract(z * 55.0 + uv.x * 3.0));
		col = tape_color * wrap * (0.9 + ww_noise(uv * 80.0) * 0.2);
		alpha = 1.0;
		metal = 0.0;
		rough = 0.8;
	}
	ALBEDO = col;
	ALPHA = alpha;
	METALLIC = metal;
	ROUGHNESS = rough;
}
