// Casino glow (D-216): fake light without lights - additive soft shapes in one mesh. UV2.x picks the shape: 0 = scallop a sconce throws on a wall,
// 1 = a dusty cone under a lamp (UV.y 0 at the lamp), 2 = a round pool on the floor, 3 = drifting smoke (UV centred). COLOR = light, a = strength.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying flat float kind;
varying vec3 wp;
varying float near_fade;
void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	kind = UV2.x; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; near_fade = 1.0;
	if (kind > 2.5) {  // smoke: VERTEX = the centre of a camera-facing puff, UV2.y = its size
		vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); near_fade = smoothstep(1.5, 5.0, -v.z);
		v.xy += (UV * 2.0 - 1.0) * vec2(UV2.y, UV2.y * 0.42); wp += vec3(UV.x, 0.0, UV.y) * UV2.y * 2.0; POSITION = PROJECTION_MATRIX * v;
	}
}
void fragment() {
	float a = 0.0; vec2 p = UV * 2.0 - 1.0;
	if (kind < 0.5) {  // the lamp sits at p.y 0.45; a fan up, a small spill down, nothing at the quad's edge
		float h = 0.45 - p.y; float w = 0.13 + 0.55 * max(h, 0.0);
		a = exp(-pow(abs(p.x) / w, 2.0) * 1.8) * exp(-max(h, 0.0) * 1.7) * smoothstep(-0.10, 0.16, h);
		a += exp(-dot(vec2(p.x * 1.2, p.y - 0.45), vec2(p.x * 1.2, p.y - 0.45)) * 11.0) * 0.45;
		a *= pow(clamp(1.0 - p.x * p.x, 0.0, 1.0), 2.0) * pow(clamp(1.0 - p.y * p.y, 0.0, 1.0), 1.0);
	}
	else if (kind < 1.5) { float f = abs(dot(NORMAL, VIEW)); a = pow(f, 2.2) * pow(max(1.0 - UV.y, 0.0), 1.7) * smoothstep(0.0, 0.05, UV.y); a *= 0.7 + 0.6 * texture(noise, wp.xy * 0.3 + vec2(TIME * 0.012, -TIME * 0.02)).r; }
	else if (kind < 2.5) { a = pow(clamp(1.0 - dot(p, p), 0.0, 1.0), 1.8); }
	else { float n = texture(noise, wp.xz * 0.13 + vec2(TIME * 0.010, TIME * 0.006)).r * texture(noise, wp.zx * 0.29 - vec2(TIME * 0.014, 0.0)).r; a = (0.35 + n) * pow(clamp(1.0 - dot(p, p), 0.0, 1.0), 2.2); a *= near_fade; }
	ALBEDO = COLOR.rgb * a * COLOR.a;
}
