shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// 등불이 물낯에 비치는 빛. 보는 쪽으로 길게 늘어진다
global uniform float night;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 to = normalize(CAMERA_POSITION_WORLD.xz - root.xz);
	vec2 p = (UV - 0.5) * vec2(1.3, 3.6) + vec2(0.0, 0.9);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(root + vec3(to.x * p.y - to.y * p.x, 0.10, to.y * p.y + to.x * p.x), 1.0)).xyz;
}

void fragment() {
	vec2 p = UV - vec2(0.5, 0.25);
	p.x += 0.05 * sin(UV.y * 31.0 - TIME * 2.6);
	float glow = exp(-dot(p * vec2(4.6, 2.5), p * vec2(4.6, 2.5)) * 2.0) * (0.75 + 0.25 * sin(UV.y * 44.0 + TIME * 3.1));
	ALBEDO = vec3(1.0, 0.42, 0.09) * glow * 0.55 * night * smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.8, UV.y);
}
