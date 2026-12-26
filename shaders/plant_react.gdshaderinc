// plant_react.gdshaderinc - D-219 how plants answer to bodies, shots and blasts (vertex shaders only; REACT.md in the
// diary's D-219 note shows how to use it). All numbers come from PlantReactor (scripts/world/plant_reactor.gd) as shader
// globals; when nobody sets them everything here returns "nothing happened".
//   push_a .. push_h  up to 8 bodies nearest the camera, live: xyz = feet, w = how wide they part plants (0 = none, a
//                     person 1, a rider 1.5). Smooth, every frame.
//   trample_map       a square of ground round the camera (0.25 m a texel, wraps round): RG = which way the plants lie
//                     x how flat, B = how much is broken for good, A = when (seconds, wraps at 256)
//   trample_info      xy = centre of the square (x, z), z = half its side in metres (0 = off), w = the time now
//   trample_fade      x = seconds plants stay as they lie, y = seconds until they stand again, z = texels a metre
//   shake_a .. shake_d + shake_age + shake_power   the last 4 shots / blasts: xyz + radius, seconds ago, strength
// Main calls:  PlantPush p = plant_push(root_world, metres);   VERTEX world offset from the root = plant_bend(rel, p.lie, height)
#ifndef PLANT_REACT
#define PLANT_REACT

global uniform vec4 push_a;
global uniform vec4 push_b;
global uniform vec4 push_c;
global uniform vec4 push_d;
global uniform vec4 push_e;
global uniform vec4 push_f;
global uniform vec4 push_g;
global uniform vec4 push_h;
global uniform sampler2D trample_map : filter_nearest, repeat_enable, hint_default_black;
global uniform vec4 trample_info;
global uniform vec4 trample_fade;
global uniform vec4 shake_a;
global uniform vec4 shake_b;
global uniform vec4 shake_c;
global uniform vec4 shake_d;
global uniform vec4 shake_age;
global uniform vec4 shake_power;

struct PlantPush {
	vec2 lie;      // world x / z direction the plant is pushed to, length 0 (upright) .. 1 (flat)
	float broken;  // 0 .. 1 how much was crushed here for good (corn snaps past its own limit)
	float shake;   // 0 .. 1 shivering from a shot or a blast
};

vec2 _push_from(vec4 p, vec3 root, float r) {
	vec2 d = root.xz - p.xz;
	float dist = length(d);
	float reach = r * p.w;
	float s = (1.0 - smoothstep(reach * 0.3, max(reach, 0.001), dist)) * step(0.01, p.w) * step(abs(root.y - p.y), 2.5);
	return d / max(dist, 0.02) * s;
}

float _shake_from(vec4 s, float age, float power, vec3 root) {
	float near = 1.0 - smoothstep(s.w * 0.4, max(s.w, 0.001), distance(root, s.xyz));
	return near * power * exp(-age * 2.6) * step(age, 3.0);
}

// Only the bodies near (no map): bushes and low branches. r = metres a person parts this plant.
vec2 plant_live_push(vec3 root, float r) {
	return _push_from(push_a, root, r) + _push_from(push_b, root, r) + _push_from(push_c, root, r) + _push_from(push_d, root, r)
		+ _push_from(push_e, root, r) + _push_from(push_f, root, r) + _push_from(push_g, root, r) + _push_from(push_h, root, r);
}

float plant_shake(vec3 root) {
	return clamp(_shake_from(shake_a, shake_age.x, shake_power.x, root) + _shake_from(shake_b, shake_age.y, shake_power.y, root)
		+ _shake_from(shake_c, shake_age.z, shake_power.z, root) + _shake_from(shake_d, shake_age.w, shake_power.w, root), 0.0, 1.0);
}

// Everything that happened at a plant's root (world position). r = metres a person parts this plant.
PlantPush plant_push(vec3 root, float r) {
	PlantPush p;
	p.lie = plant_live_push(root, r);
	p.broken = 0.0;
	p.shake = plant_shake(root);
	vec2 off = abs(root.xz - trample_info.xy);
	if (max(off.x, off.y) < trample_info.z) {
		ivec2 size = textureSize(trample_map, 0);
		ivec2 at = ivec2(floor(root.xz * trample_fade.z));
		at = ((at % size) + size) % size;
		vec4 t = texelFetch(trample_map, at, 0);
		vec2 lie = (t.rg - 128.0 / 255.0) * (255.0 / 127.0);
		float age = mod(trample_info.w - t.a * 255.0 + 256.0, 256.0);
		lie *= 1.0 - smoothstep(trample_fade.x, max(trample_fade.y, trample_fade.x + 0.01), age);
		p.lie += lie * step(0.02, dot(lie, lie) * 50.0);
		p.broken = t.b;
	}
	float l = length(p.lie);
	p.lie *= min(l, 1.0) / max(l, 0.001);
	return p;
}

// A point of a stem, `rel` metres from its root (world axes), after the plant is pushed over: the stem curves over near
// the ground and keeps its length. height = the plant's own height in metres.
vec3 plant_bend(vec3 rel, vec2 lie, float height) {
	float a = length(lie);
	if (a < 0.004) { return rel; }
	vec2 dir = lie / a;
	float turn = a * 1.42 * smoothstep(0.0, 0.3, rel.y / max(height, 0.01) + 0.03);
	return vec3(rel.x + dir.x * sin(turn) * rel.y, rel.y * cos(turn), rel.z + dir.y * sin(turn) * rel.y);
}

// Shiver after a shot: world offset for a point `bend` (0 root .. 1 tip) of a plant; m = metres at full strength.
vec3 plant_shiver(vec3 root, float shake, float bend, float m, float time) {
	float h = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.28;
	return vec3(sin(time * 31.0 + h), 0.0, cos(time * 27.0 + h * 2.0)) * shake * bend * m;
}

// A stalk that is broken at break_y above the root: the part above it hangs over and lies towards dir (unit x / z).
vec3 plant_snap(vec3 rel, float break_y, vec2 dir, float height) {
	vec3 q = rel - vec3(0.0, break_y, 0.0);
	if (q.y <= 0.0) { return rel; }
	float turn = 1.5708 + asin(clamp(break_y / max(height - break_y, 0.05), 0.0, 1.0));
	vec3 axis = vec3(dir.y, 0.0, -dir.x);  // turns up (0, 1, 0) towards dir
	vec3 v = q * cos(turn) + cross(axis, q) * sin(turn) + axis * dot(axis, q) * (1.0 - cos(turn));
	return vec3(0.0, break_y, 0.0) + vec3(v.x, max(v.y, 0.03 - break_y), v.z);
}

// D-174 kept for older shaders: a world offset for a vertex at `world` with `bend`.
vec3 push_offset(vec3 world, float bend, float r) {
	vec2 v = plant_live_push(world, r);
	return vec3(v.x, -0.45 * length(v), v.y) * bend * r * 0.55;
}
#endif
