// animal — D-152 decorative animals (AnimalMesh parts, one MultiMesh per kind): vertex colour x the instance tint as
// albedo, and the motion from INSTANCE_CUSTOM: r = phase (radians, advanced by AnimalDirector), g = mode (0 still /
// pecking, 1 flying, 2 walking / running), b = tint. UV.x = part (0 body, 1 wing, 3 leg, 5 head, 6 tail), UV.y =
// wing side or leg gait offset. Wings fold along the body unless flying; legs swing (a shear below the hips) when
// walking; heads peck when still; tails wag. Vertex displacement only. D-174: flight alternates flap bursts and
// glides (wings held out).
shader_type spatial;

uniform float hip_y = 0.3;
uniform float wing_hinge_x = 0.05;
uniform float wing_y = 0.14;

vec3 rot_z_about(vec3 v, vec2 pivot, float a) {
	vec2 p = v.xy - pivot;
	return vec3(p.x * cos(a) - p.y * sin(a) + pivot.x, p.x * sin(a) + p.y * cos(a) + pivot.y, v.z);
}

varying float tint;

void vertex() {
	float phase = INSTANCE_CUSTOM.r;
	float mode = INSTANCE_CUSTOM.g;
	tint = INSTANCE_CUSTOM.b;
	int part = int(UV.x + 0.5);
	if (part == 1) {
		float side = UV.y;
		// D-174 flying: bursts of flaps between glides (wings held out with a slight lift, then a flap burst)
		float glide = smoothstep(0.2, 0.6, sin(phase * 0.09 + tint * 9.0));
		float flap = mix(sin(phase) * 1.0, 0.18 + sin(phase * 0.5) * 0.04, glide);
		float a = mode > 0.5 && mode < 1.5 ? side * flap : -side * 1.35;
		VERTEX = rot_z_about(VERTEX, vec2(side * wing_hinge_x, wing_y), a);
		NORMAL = rot_z_about(NORMAL, vec2(0.0), a);
		if (mode < 0.5 || mode > 1.5) {
			VERTEX.x = mix(VERTEX.x, side * wing_hinge_x, 0.6);  // tucked in
		}
	} else if (part == 3) {
		if (mode > 1.5) {
			float k = max(hip_y - VERTEX.y, 0.0);
			VERTEX.z += sin(phase + UV.y * 3.14159) * 0.7 * k;
		} else if (mode > 0.5) {
			VERTEX.y = max(VERTEX.y, hip_y * 0.6);  // flying: feet tucked up
		}
	} else if (part == 5) {
		if (mode < 0.5) {
			float peck = max(sin(phase * 0.35), 0.0);
			VERTEX.y -= peck * peck * 0.06;
			VERTEX.z += peck * 0.02;
		}
	} else if (part == 6) {
		VERTEX.x += sin(phase * 0.5 + TIME * 3.0) * 0.04 * (mode > 1.5 ? 0.3 : 1.0) * clamp(-VERTEX.z * 4.0, 0.0, 1.0);
	}
	if (mode > 1.5) {
		VERTEX.y += abs(sin(phase)) * 0.025;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * tint;
	ROUGHNESS = 0.9;
}
