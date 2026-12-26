shader_type spatial;
render_mode cull_disabled;
// 성탑 끝에서 펄럭이는 깃발. 깃대 쪽은 붙어 있고 끝으로 갈수록 크게 물결친다.

uniform vec3 tint = vec3(0.6, 0.12, 0.1);
uniform float offset = 0.0;

void vertex() {
	float along = UV.x;
	VERTEX.x = along;
	VERTEX.y *= 1.0 - along * 0.92;
	float wave = TIME * 5.2 + offset * 3.0 - along * 7.0;
	VERTEX.z += sin(wave) * 0.42 * along;
	VERTEX.y += sin(wave * 0.6 + 1.0) * 0.10 * along - along * along * 0.10;
	NORMAL = normalize(vec3(-cos(wave) * 1.4 * along, 0.0, 1.0));
}

void fragment() {
	ALBEDO = tint * (0.85 + 0.15 * step(0.3, abs(UV.y - 0.5) * 2.0 / max(1.0 - UV.x * 0.92, 0.08)));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = tint * 0.35;
}
