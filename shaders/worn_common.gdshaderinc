// Shared by worn_surface and worn_glass (D-218): place on the landmark, the flat frame of a face, distances to the pane's edges, height above the floor below.
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_enable;  // assets/textures/w_mask: R drips, G blotches, B water rings, A cracks
uniform float wear = 1.0;
uniform vec4 floors = vec4(0.0, 1000.0, 1000.0, 1000.0);  // heights of the storeys' floors, lowest first
varying vec3 at;
varying vec3 nrm;
varying flat vec3 facing;
varying vec4 tan_dir;

void vertex() { at = VERTEX; nrm = NORMAL; facing = NORMAL; tan_dir = vec4(TANGENT, dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0); }

void face_frame(vec3 n, out vec3 t, out vec3 b, out vec2 p) {
	if (abs(n.y) > 0.9) { t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, -1.0); }
	else { t = normalize(vec3(n.z, 0.0, -n.x)); b = cross(n, t); }
	p = vec2(dot(at, t), -dot(at, b));
}

float above_floor(float y) {
	vec4 f = step(floors, vec4(y + 0.03)); float lvl = floors.x;
	lvl = mix(lvl, floors.y, f.y); lvl = mix(lvl, floors.z, f.z); lvl = mix(lvl, floors.w, f.w);
	return max(y - lvl, 0.0);
}

// Width and height of a quad seen upright, and the place on it from its lower left corner (uv, size = UV, UV2; e1, e2 = directions of UV.x, UV.y).
vec2 pane_size(vec2 size, vec3 e1, vec3 b) { return abs(dot(e1, b)) > 0.7 ? size.yx : size; }

vec2 pane_at(vec2 uv, vec2 size, vec3 e1, vec3 e2, vec3 t, vec3 b) {
	bool turned = abs(dot(e1, b)) > 0.7; vec3 eh = turned ? e2 : e1; vec3 ev = turned ? e1 : e2;
	vec2 g = turned ? uv.yx : uv; vec2 s = turned ? size.yx : size;
	return vec2(dot(eh, t) > 0.0 ? g.x : s.x - g.x, dot(ev, b) > 0.0 ? g.y : s.y - g.y);
}
