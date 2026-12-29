// wind.gdshaderinc — D-137 shared foliage wind for grass, plants and textured trees (vertex shaders only).
// Global uniforms (project.godot [shader_globals], set by WeatherDirector from the weather): wind_dir (map x/z,
// unit), wind_strength 0..1 (steady lean + sway), wind_gust 0..1 (gust fronts that roll across the map downwind),
// foliage_detail (Graphics tier: 0 = sway only, 1 = + leaf / blade flutter).
// wind_offset() returns a WORLD-space offset; wind_local() turns it into the instance's model space (MultiMesh
// instances are rotated and uniformly scaled). Displacement only: no extra passes, no extra draw calls.

global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform float wind_gust;
global uniform float foliage_detail;
#include "res://shaders/plant_react.gdshaderinc"  // D-219 bodies, trails, shots

// root = the plant's base (world), world = this vertex (world), bend 0 at the root .. 1 at the tip,
// amount = metres of lean at full wind, flutter = metres of fast leaf flutter (0 = none, e.g. bark).
vec3 wind_offset(vec3 root, vec3 world, float bend, float amount, float flutter, float time) {
	vec2 d = normalize(wind_dir + vec2(0.0001));
	float front = dot(root.xz, d) * 0.035 - time * (0.6 + wind_strength * 0.9);
	float gust = wind_gust * smoothstep(0.45, 1.0, sin(front) * 0.5 + 0.5 + sin(front * 0.37 + 1.3) * 0.25);
	float sway = sin(time * (1.1 + wind_strength) + root.x * 0.13 + root.z * 0.17) * (0.25 + wind_strength * 0.5) * (0.6 + gust);
	float lean = wind_strength * (0.55 + gust);
	vec3 o = vec3(d.x, 0.0, d.y) * (lean + sway * 0.5) * bend * amount;
	o.xz += vec2(-d.y, d.x) * sway * 0.25 * bend * amount;
	if (foliage_detail > 0.5 && flutter > 0.0) {
		float f = sin(time * 7.0 + dot(world, vec3(2.1, 1.7, 2.9))) * (0.3 + wind_strength + gust);
		o += vec3(0.5, 0.35, -0.3) * f * flutter;
	}
	o.y -= length(o.xz) * 0.25 * bend;  // a bent stem is a little shorter
	return o;
}

vec3 wind_local(mat4 model, vec3 world_offset) {
	return transpose(mat3(model)) * world_offset / max(dot(model[0].xyz, model[0].xyz), 1e-8);  // D-221 an unused instance has scale 0
}
