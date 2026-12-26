// tree_lod - D-219: who draws a tree at which distance (metres to the camera), shared by tree.gdshader and tree_far.gdshader.
// part 0 near mesh .. near_end, 1 mid mesh .. far_start, 3 impostor card from there; 2 = a bush's mid mesh .. bush_end.
// The numbers follow the graphics tier (foliage_detail). Needs wind.gdshaderinc before it.
const float LOD_BAND = 9.0;

float lod_near_end() { return mix(24.0, 42.0, foliage_detail); }
float lod_bush_near() { return mix(10.0, 20.0, foliage_detail); }
float lod_far_start() { return mix(70.0, 125.0, foliage_detail); }
float lod_bush_end() { return mix(60.0, 95.0, foliage_detail); }

// How much of the pixels this part owns at this distance: 1 all, 0 none.
float lod_fade(int part, float d) {
	float near_out = smoothstep(lod_near_end() - LOD_BAND, lod_near_end(), d);
	float far_in = smoothstep(lod_far_start() - LOD_BAND, lod_far_start(), d);
	if (part == 0) { return 1.0 - near_out; }
	if (part == 1) { return min(near_out, 1.0 - far_in); }
	if (part == 3) { return far_in; }
	float b = smoothstep(lod_bush_near() - 5.0, lod_bush_near(), d);
	if (part == 4) { return 1.0 - b; }
	return min(b, 1.0 - smoothstep(lod_bush_end() - 14.0, lod_bush_end(), d));
}

// The two parts of a cross-fade take opposite pixels of the same pattern.
bool lod_keep(int part, float fade, vec2 px) {
	float n = fract(52.9829189 * fract(dot(floor(px), vec2(0.06711056, 0.00583715))));
	if (part == 0 || part == 3 || part == 4) { return fade > n; }
	return fade > 1.0 - n;
}
