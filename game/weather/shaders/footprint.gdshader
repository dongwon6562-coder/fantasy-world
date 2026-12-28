shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, shadows_disabled, depth_draw_never, cull_disabled;
// 눈에 눌린 발자국. 해를 등진 벽은 그늘지고 마주 보는 벽은 환하다. INSTANCE_CUSTOM: 종류(-1 왼발, 0 오른발, 1 말발굽), 남은 정도, 제멋대로의 수, 자갈길인가
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"
varying vec4 mine;
varying vec3 world_pos;
varying vec2 sunward;

void vertex() {
	mine = INSTANCE_CUSTOM;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sunward = normalize(vec2(dot(normalize(MODEL_MATRIX[0].xyz), sun_direction), dot(normalize(MODEL_MATRIX[2].xyz), sun_direction)) + 1e-4);
}

// 신 바닥의 모양. 안쪽이면 음수. p는 발바닥 가운데에서 잰 자리, y가 발끝 쪽
float sole(vec2 p, float side) {
	p.x += side * 0.10 * smoothstep(-0.4, 0.8, p.y);
	float ball = length((p - vec2(0.0, 0.30)) * vec2(1.02, 1.0)) - 0.58;
	float heel = length((p - vec2(0.0, -0.52)) * vec2(1.05, 1.0)) - 0.40;
	float waist = max(abs(p.x) - 0.36, abs(p.y + 0.1) - 0.5);
	return min(min(ball, heel), waist);
}

float shape(vec2 p) {
	if (mine.x > 0.5) {
		return max(length(p) - 0.72, 0.16 - length(p + vec2(0.0, 0.55)));
	}
	return sole(p, mine.x < -0.5 ? -1.0 : 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float rough = (value_noise(UV * 7.0 + mine.z * 60.0) - 0.5) * 0.16;
	float d = shape(p) + rough;
	float toward = shape(p + sunward * 0.10) + rough - d;       // 해 쪽 가장자리로 다가갈수록 커진다
	float deep = smoothstep(0.03, -0.05, d);
	float rim = smoothstep(0.16, 0.03, d) * (1.0 - deep);
	float wall = deep * smoothstep(-0.30, -0.02, d);
	float dark = deep * 0.62 + wall * clamp(toward * 7.0, 0.0, 1.0) * 0.40;      // 해 쪽 벽은 제 그늘에 든다
	float bright = rim * 0.35 + wall * clamp(-toward * 6.0, 0.0, 1.0) * 0.45;
	// 돌머리가 드러난 자리에는 찍히지 않는다
	float broad = value_noise(world_pos.xz * 0.8) * 0.6 + value_noise(world_pos.xz * 2.7) * 0.4;
	float bare = mine.w * trodden_at(world_pos.xz, broad);
	float edge = smoothstep(1.0, 0.90, max(abs(p.x), abs(p.y))) * smoothstep(24.0, 14.0, length(VERTEX)) * mine.y * (1.0 - bare);
	vec3 sky = sky_color(vec3(0.0, 1.0, 0.0));
	ALBEDO = vec3(0.0);
	EMISSION = mix(SNOW * sky * vec3(0.30, 0.35, 0.47), SNOW * (sky * 1.1 + dusk(vec3(0.5))), bright / max(bright + dark, 0.001));
	ALPHA = clamp(dark * 1.10 + bright * 0.55, 0.0, 0.9) * edge;
}
