// Character shading (D-212) - shared by every shader a person or zombie is drawn with, so bodies sit in the light the
// way walls and street do. No textures but one small per-vertex table, no screen passes. What it gives:
//   cs_vertex(VERTEX_ID, VERTEX, h) -> vec4(ambient occlusion 0..1, position in the standing body / its height:
//       x and z round 0.5, y 0 at the soles .. 1 at the crown). From the baked table (tests/bake_char_ao ->
//       CharacterShading.apply); without a table occlusion is 1 and the position is the skinned vertex / h. Put it in
//       a varying. Patterns made from .yzw stick to the body: VERTEX is already skinned here, so noise on it swims.
//   cs_limit(colour) -> colour with its saturation and brightness eased under the world's (soft knees, hue kept)
//   cs_dirt(colour, rough, pos, amount) -> ground dust on shoes and trouser legs, faded / soiled blotches
//   cs_ao(ao) -> ao shaped by cs_ao_power; write it to AO, and cs_ao_light to AO_LIGHT_AFFECT
//   cs_fuzz(N.V) -> how much a cloth's own colour lifts at grazing angles (fibre fuzz); multiply ALBEDO by it.
//       NEVER use RIM for this: Godot's rim exponent is (1 - roughness) * 16, so on matte cloth it is a glow over the
//       whole body, not scaled by N.L (the "halo" of D-212).
// Numbers: data/art/character_shading.json. Depends on: nothing.

uniform sampler2D cs_table : filter_nearest, repeat_disable;  // per vertex: ao, x, y, z (256 wide)
uniform bool cs_baked = false;
uniform float cs_ao_power = 1.0;
uniform float cs_ao_min = 0.15;
uniform float cs_ao_light = 0.15;       // how much of it also darkens direct light (creases, collars)
uniform float cs_sat_knee = 0.5;        // HSV saturation left alone below this ...
uniform float cs_sat_slope = 0.5;      // ... and this much of what is above it kept
uniform float cs_lum_knee = 0.22;       // same for linear luminance (the world's photo textures average 0.13-0.23)
uniform float cs_lum_slope = 0.45;
uniform float cs_fade = 0.0;            // towards the dust colour's grey everywhere (sun-bleached, washed out)
uniform vec3 cs_dust_color : source_color = vec3(0.47, 0.4, 0.31);
uniform float cs_dust = 0.0;            // at the soles
uniform float cs_dust_top = 0.3;        // body heights: gone above this
uniform float cs_soil = 0.0;            // darker blotches
uniform float cs_fuzz_amount = 0.0;

float cs_h31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float cs_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(cs_h31(i), cs_h31(i + vec3(1, 0, 0)), f.x), mix(cs_h31(i + vec3(0, 1, 0)), cs_h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(cs_h31(i + vec3(0, 0, 1)), cs_h31(i + vec3(1, 0, 1)), f.x), mix(cs_h31(i + vec3(0, 1, 1)), cs_h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec4 cs_vertex(int id, vec3 vertex, float h) {
	if (cs_baked) {
		return texelFetch(cs_table, ivec2(id % 256, id / 256), 0);
	}
	return vec4(1.0, vertex / max(h, 0.01) + vec3(0.5, 0.0, 0.5));
}

float cs_lum(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float cs_knee(float v, float knee, float slope) {
	return v <= knee ? v : knee + (v - knee) * slope;
}

vec3 cs_limit(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.0001);
	float l = cs_lum(c);
	// what is washed out goes towards a dusty grey, not a neutral one, so orange fades to rust and not to pink
	c = mix(vec3(1.07, 1.0, 0.83) * l, c, cs_knee(sat, cs_sat_knee, cs_sat_slope) / max(sat, 0.0001));
	return c * (cs_knee(l, cs_lum_knee, cs_lum_slope) / max(l, 0.0001));
}

vec3 cs_dirt(vec3 c, inout float rough, vec3 pos, float amount) {
	float n = cs_noise(pos * 14.0) * 0.65 + cs_noise(pos * 47.0) * 0.35;
	c = mix(c, vec3(cs_lum(c)) * 0.6 + cs_dust_color * 0.12, cs_fade * amount);
	c *= 1.0 - cs_soil * amount * smoothstep(0.45, 0.75, n);
	float low = 1.0 - smoothstep(0.0, cs_dust_top, pos.y + (n - 0.5) * 0.12);
	float d = cs_dust * amount * low * low * (0.55 + 0.9 * n);
	rough = mix(rough, 0.95, d);
	return mix(c, cs_dust_color, clamp(d, 0.0, 0.85));
}

float cs_ao(float ao) {
	return mix(cs_ao_min, 1.0, pow(ao, cs_ao_power));
}

float cs_fuzz(float ndv) {
	float f = 1.0 - clamp(ndv, 0.0, 1.0);
	return 1.0 + cs_fuzz_amount * f * f * f;
}
