shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, shadows_disabled;      // 입술 그림자의 가장자리가 이를 반으로 가르지 않게 한다
// 입안. 정점 색: R 가림, G 이, B 잇몸.
#include "res://people/shaders/face.gdshaderinc"

void vertex() {
	face_move(VERTEX_ID, VERTEX, NORMAL);
}

void fragment() {
	vec3 flesh = vec3(0.30, 0.075, 0.065);
	vec3 c = mix(flesh, vec3(0.36, 0.11, 0.10), COLOR.b);
	c = mix(c, vec3(0.50, 0.425, 0.325), COLOR.g);
	c *= mix(1.0, smoothstep(0.0, 0.5, dot(normalize(NORMAL), VIEW)) * 0.35 + 0.65, COLOR.g);      // 이의 옆면과 사이는 어둡다
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.25, COLOR.g);
	SPECULAR = 0.3;
	// 입안으로 든 빛은 살에 여러 번 튕겨 따뜻해진다. 앞니일수록 밝다
	float front = smoothstep(0.02, 0.22, COLOR.r);
	EMISSION = c * vec3(0.95, 0.62, 0.48) * mix(0.10, 0.62, max(front, COLOR.g * 0.55));
}
