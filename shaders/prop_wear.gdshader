// prop_wear — session 12-11 job 3: one shared material for every built interior prop (ContainerMesh), so they batch;
// each placement varies through instance uniforms. Per vertex (from ContainerMesh): COLOR.rgb the part's own colour,
// COLOR.a its kind (0 painted metal, ~0.33 wood, ~0.66 plastic / rubber / fabric, 1 bare metal / chrome), UV2.x 1 on
// the border band of each panel (where paint chips first), UV2.y 1 where the part takes the placement's paint colour.
// Wear is procedural, from 3D noise on the model-space position (props don't move, so it stays put): chipped paint on
// edges showing bare metal, rust blooms and streaks running down from them, wood grain and worn wood, scuffs, dirt
// gathering low down, roughness that breaks up with all of it and a small bump from the same noise.
shader_type spatial;
render_mode cull_back;

instance uniform vec4 paint : source_color = vec4(0.42, 0.45, 0.48, 1.0);
instance uniform float wear = 0.4;  // chipped / worn paint
instance uniform float rust = 0.3;
instance uniform float dirt = 0.4;
instance uniform float seed = 0.0;

varying vec3 obj;

float h31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return n3(p) * 0.55 + n3(p * 2.7) * 0.3 + n3(p * 7.1) * 0.15;
}

void vertex() {
	obj = VERTEX;
}

void fragment() {
	vec3 p = obj + vec3(seed * 13.1, seed * 7.7, seed * 3.3);
	float cls = COLOR.a;
	vec3 base = mix(COLOR.rgb, paint.rgb, UV2.y);
	float edge = UV2.x;
	float big = fbm(p * 3.0);
	float fine = n3(p * 41.0);
	vec3 c = base;
	float rough = 0.6;
	float metal = 0.0;
	float bump = fine * 0.3;
	if (cls < 0.17) {  // painted metal
		c *= 0.92 + 0.16 * n3(p * 9.0);  // uneven paint
		float chip = smoothstep(0.8 - wear * 0.22, 0.84 - wear * 0.22, big * 0.5 + fine * 0.25 + edge * 0.5);
		vec3 bare = vec3(0.46, 0.46, 0.47) * (0.8 + 0.3 * fine);
		float rs = smoothstep(0.8 - rust * 0.2, 0.9 - rust * 0.2, fbm(p * 5.0 + 9.0) + chip * 0.2);
		float streak = rust * smoothstep(0.75, 0.95, n3(vec3(p.x * 30.0, p.y * 2.5, p.z * 30.0))) * smoothstep(0.4, 0.8, big);  // runs down
		vec3 rc = mix(vec3(0.36, 0.17, 0.07), vec3(0.22, 0.1, 0.05), fine);
		c = mix(c, bare, chip);
		c = mix(c, rc, clamp(max(rs, streak * 0.7), 0.0, 1.0));
		rough = mix(mix(0.45, 0.32, chip), 0.9, rs);
		metal = mix(0.05, 0.85, chip) * (1.0 - rs);
		float scratch = smoothstep(0.93, 0.97, n3(vec3(p.x * 2.0, p.y * 90.0, p.z * 2.0))) * wear;
		c = mix(c, bare, scratch * 0.6);
		bump += chip * 0.5 + rs * 0.6;
	} else if (cls < 0.5) {  // wood
		float grain = n3(vec3(p.x * 2.0, p.y * 38.0, p.z * 2.0) + big * 3.0);
		c *= 0.72 + 0.4 * grain;
		c = mix(c, c * vec3(0.8, 0.8, 0.78) + 0.06, wear * edge * 0.8);  // worn pale on the edges
		rough = 0.78 + 0.15 * grain;
		bump += grain * 0.6;
	} else if (cls < 0.83) {  // plastic / rubber / fabric
		c *= 0.9 + 0.12 * big;
		c = mix(c, c * 1.25 + 0.04, wear * edge * 0.5);  // scuffed lighter
		rough = 0.55 + 0.3 * big;
	} else {  // bare metal / chrome
		c = mix(c, vec3(0.3, 0.29, 0.27), rust * 0.4 * smoothstep(0.55, 0.8, big));
		rough = 0.2 + 0.35 * big * (0.5 + wear);
		metal = 0.9;
	}
	float low = 1.0 - smoothstep(0.0, 0.35, obj.y);  // grime gathers near the floor and in the noise's hollows
	float grime = dirt * clamp(low * 0.8 + smoothstep(0.55, 0.85, big) * 0.6, 0.0, 1.0);
	c = mix(c, c * vec3(0.66, 0.62, 0.55), grime);
	rough = mix(rough, 0.95, grime * 0.7);
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	// a cheap bump: tilt the normal along the screen-space change of the wear height
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float bx = dFdx(bump);
	float by = dFdy(bump);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (bx * r1 + by * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.02);
}
