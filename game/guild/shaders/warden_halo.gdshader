shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// 푸른 돌 둘레에 번지는 빛. 늘 보는 쪽을 향하고, 갑옷에 조금 파묻혀도 보이게 앞으로 당겨 그린다
uniform float awake = 0.0;
uniform float hurt = 0.0;
uniform float much = 0.5;
uniform vec3 shine = vec3(0.04, 0.38, 1.0);

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	middle.xyz *= 1.0 - 0.16 / max(length(middle.xyz), 0.5);
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = middle.xyz + vec3(VERTEX.xy, 0.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float g = max(1.0 - r, 0.0);
	ALBEDO = shine * g * g * g * much * awake * (1.0 + 2.5 * hurt) * (0.9 + 0.1 * sin(TIME * 2.6));
}
