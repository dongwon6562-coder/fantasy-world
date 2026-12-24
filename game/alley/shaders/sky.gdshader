shader_type sky;
// 스캔한 하늘 위쪽 절반. 지평선 아래는 안개 색으로 잇는다.
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform float coverage = 0.53125;   // 그림이 담은 세로 범위(천정에서부터)
uniform float energy = 1.0;

void sky() {
	float u = atan(EYEDIR.x, -EYEDIR.z) / TAU;
	float v = acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI / coverage;
	COLOR = textureLod(panorama, vec2(u, min(v, 0.995)), 0.0).rgb * energy;
}
