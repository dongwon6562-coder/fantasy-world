shader_type canvas_item;
// 자막 뒤의 어둠. 오른쪽 단추 쪽으로 갈수록, 올라간 자막은 밑의 단추 쪽으로도 옅어진다.

uniform bool raised = false;

void fragment() {
	float dark = smoothstep(0.0, 0.42, UV.y) * smoothstep(1.0, 0.62, UV.x);
	if (raised) {
		dark *= smoothstep(0.92, 0.55, UV.y);
	}
	COLOR = vec4(0.05, 0.03, 0.02, 0.74 * dark);
}
