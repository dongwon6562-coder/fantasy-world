shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// 창으로 비껴 드는 햇살 기둥. 밀가루 먼지가 천천히 흐른다.
#include "res://alley/shaders/common.gdshaderinc"

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = value_noise(world_pos.xy * 2.2 + vec2(TIME * 0.05, world_pos.z * 2.0)) * 0.6 + value_noise(world_pos.zy * 5.0 - TIME * 0.07) * 0.4;
	float ends = smoothstep(0.0, 0.10, UV.x) * pow(clamp(1.0 - UV.x, 0.0001, 1.0), 1.4);
	float rim = smoothstep(0.0, 0.16, UV.y) * smoothstep(1.0, 0.84, UV.y);
	// 판을 옆에서 스치듯 볼 때 줄이 보이지 않게
	float facing = smoothstep(0.02, 0.35, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + vec3(0.0, 0.0, 0.0000001)), VIEW)));
	float near = smoothstep(0.15, 0.9, -VERTEX.z);
	ALBEDO = mix(mix(vec3(1.0, 0.47, 0.17), vec3(0.05, 0.07, 0.11), night), vec3(0.62, 0.62, 0.60) * day_tint, daylight) * ends * rim * facing * near * (0.35 + n) * 0.028;
}
