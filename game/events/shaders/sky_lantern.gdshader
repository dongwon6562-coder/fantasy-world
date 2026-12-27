shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 하늘로 떠오르는 종이 등. 아래쪽의 불꽃이 종이를 안에서 비춘다. 멀어지면 불빛 하나로 남는다. INSTANCE_CUSTOM: 씨앗, 켜진 정도, 남은 목숨.
varying vec3 mine;
varying float away;

void vertex() {
	mine = INSTANCE_CUSTOM.rgb;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.3, 0.0, 1.0)).xyz;
	away = distance(at, CAMERA_POSITION_WORLD);
	VERTEX *= 1.0 + 0.35 * smoothstep(25.0, 90.0, away);     // 멀어도 점으로 보이게 조금 키운다
}

void fragment() {
	float up = UV.y;
	float seam = 1.0 - 0.20 * smoothstep(0.90, 1.0, abs(cos(UV.x * 12.566)));
	float beat = 0.92 + 0.08 * sin(TIME * (5.0 + mine.x * 3.0) + mine.x * 40.0) * sin(TIME * 2.3 + mine.x * 9.0);
	float glow = mix(1.0, 0.20, smoothstep(0.05, 0.95, up));
	vec3 warm = mix(vec3(0.95, 0.24, 0.04), vec3(1.0, 0.62, 0.24), glow * glow);
	ALBEDO = warm * (0.35 + 2.1 * glow) * seam * beat * mine.y * mine.z;
}
