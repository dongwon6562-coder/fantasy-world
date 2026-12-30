shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// 먼지구름 한 덩이. 늘 눈을 보고 서고, 밤에는 어둡고, 눈앞에서는 옅어진다
#include "res://alley/shaders/common.gdshaderinc"
uniform sampler2D cloud : filter_linear, repeat_disable;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	if (COLOR.r + COLOR.g + COLOR.b < 0.004) {      // 아직 태어나지 않은 알갱이를 엔진이 검게 그린다
		size = 0.0;
	}
	float turn = INSTANCE_CUSTOM.x;
	vec2 at = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	vec4 middle = VIEW_MATRIX * MODEL_MATRIX[3];
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), middle);
	VERTEX = vec3(at, 0.0);
}

void fragment() {
	float near = smoothstep(0.3, 1.3, -VERTEX.z);
	float top = 0.86 + 0.24 * (0.5 - UV.y);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * top * (0.10 + 1.0 * daylight * (1.0 - cave) + 0.22 * cave);
	ALPHA = texture(cloud, UV).a * COLOR.a * near;
}
