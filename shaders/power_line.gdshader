// PowerLine (D-147) — sagging overhead wires between two poles, drawn as one MultiMesh per cell: the unit mesh runs
// along +X from 0 to 1 (UV.x), the instance basis stretches X to the pole-to-pole vector (height difference
// included) and keeps Y / Z in metres, so the wires stay thin. INSTANCE_CUSTOM.r = sag in metres / 10 (catenary
// approximated by 4t(1-t)), .g = 1 for a fallen span: it drops from the pole top and lies flat on the ground at the
// far end. Dark, rough, no textures. D-173: standing spans swing in the weather wind (D-137 globals).
shader_type spatial;
render_mode cull_disabled;

uniform vec3 color : source_color = vec3(0.05, 0.05, 0.05);
global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform float wind_gust;

void vertex() {
	float t = UV.x;
	float sag = INSTANCE_CUSTOM.r * 10.0;
	VERTEX.y -= sag * 4.0 * t * (1.0 - t);
	if (INSTANCE_CUSTOM.g > 0.5) {
		// fallen: the straight line already falls `drop` metres from the pole top to the far end; never go below
		// the far end's level (the ground), so a deep sag hits the road early and then lies along it
		float drop = INSTANCE_CUSTOM.b * 20.0;
		VERTEX.y = max(VERTEX.y, -drop * (1.0 - t));
	} else {
		// D-173 the span swings in the wind: sideways (instance Z is metres across the span) and a little up, most
		// mid-span, slow and heavy with a gusty push; every span its own phase
		vec3 org = MODEL_MATRIX[3].xyz;
		vec3 side = normalize(MODEL_MATRIX[2].xyz);
		float across = dot(vec3(wind_dir.x, 0.0, wind_dir.y), side);
		float swing = sin(TIME * (0.9 + wind_strength * 0.8) + org.x * 0.11 + org.z * 0.07);
		float amp = (0.04 + sag * 0.05) * (0.15 + wind_strength * 0.85 + wind_gust * 0.5) * 4.0 * t * (1.0 - t);
		VERTEX.z += (across * (0.6 + wind_strength * 0.6) + swing * 0.5) * amp;
		VERTEX.y += abs(swing) * amp * 0.15;
	}
}

void fragment() {
	ALBEDO = color;
	ROUGHNESS = 0.7;
	METALLIC = 0.4;
}
