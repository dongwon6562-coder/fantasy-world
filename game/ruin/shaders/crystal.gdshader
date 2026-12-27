shader_type spatial;
render_mode ambient_light_disabled, fog_disabled, cull_disabled;
// 지하에 돋은 푸른 돌. 속에서 빛이 배어 나오고, 돌지기가 깨어나면 밝아진다. 정점 색: R 뿌리에서 끝으로, G 기둥마다 다른 밝기
global uniform vec4 orb;
uniform float awake = 0.0;             // 0 잠잠함, 1 환함

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = dot(NORMAL, VIEW) < 0.0 ? -NORMAL : NORMAL;
	NORMAL = n;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
	float breath = 0.86 + 0.14 * sin(TIME * 0.9 + at.x * 0.7 + at.z * 0.4);
	vec3 deep_blue = vec3(0.012, 0.115, 0.42);
	vec3 c = mix(deep_blue, vec3(0.10, 0.52, 1.0), COLOR.r * COLOR.r * 0.65 + edge * 0.35) * COLOR.g;
	vec3 to = orb.xyz - at;
	ALBEDO = vec3(0.03, 0.10, 0.16);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	EMISSION = c * breath * mix(0.50, 1.9, awake) + vec3(0.25, 0.42, 0.55) * orb.w * edge * 0.12 / (1.0 + dot(to, to) * 0.2);
}
