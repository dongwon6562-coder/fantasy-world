shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
// 내리는 눈송이. 빗줄기(rain.gdshader)처럼 번호로 자리를 정하고, 보는 사람을 둘러싼 상자 안을 돌며 하늘하늘 떨어진다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/wet.gdshaderinc"
global uniform float snowfall;           // 지금 내리는 눈
global uniform float gale;           // 산바람의 세기

varying float thick;
varying float soft;

void vertex() {
	float i = float(INSTANCE_ID);
	vec4 h = fract(sin(vec4(i * 12.9898, i * 78.233, i * 39.425, i * 93.989) + 0.7) * 43758.5453);
	bool far = fract(i * 0.25) > 0.30;             // 넷에 셋은 먼 데를 자욱하게 채운다
	float box = far ? 30.0 : 9.0;
	float tall = far ? 15.0 : 7.0;
	float speed = (far ? 1.25 : 1.05) * (0.7 + 0.6 * h.w) * (0.8 + 0.4 * snowfall);
	vec3 eye = CAMERA_POSITION_WORLD;
	float y = tall - mod(TIME * speed + h.y * tall, tall) + floor(eye.y) - tall * 0.42;
	vec2 drift = vec2(0.30, 0.14) * (1.0 + 5.0 * gale);
	vec2 at = vec2(h.x, h.z) * box + drift * TIME * (0.7 + 0.5 * h.w);
	at += vec2(sin(TIME * (0.9 + h.x) + i), cos(TIME * (0.7 + h.z) + i * 1.3)) * 0.16;
	at = eye.xz + mod(at - eye.xz, box) - box * 0.5;
	vec3 p = vec3(at.x, y, at.y);
	float away = distance(eye, p);
	thick = smoothstep(0.35, 1.1, away) * (1.0 - smoothstep(box * 0.38, box * 0.5, away));
	thick *= step(h.w * 0.98, snowfall * 1.1) * step(top_height(at), p.y);
	float size = max((far ? 0.034 : 0.013) * (0.6 + 0.8 * h.x), away * 0.0030) * step(0.001, thick);
	soft = smoothstep(2.2, 0.6, away);
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	v.xy += VERTEX.xy * size;
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) * (1.0 + 0.12 * sin(atan(p.y, p.x) * 6.0));
	ALBEDO = sky_color(vec3(0.0, 0.8, 0.0)) * 1.75 + vec3(0.02);
	ALPHA = thick * smoothstep(1.0, mix(0.45, 0.0, soft), r) * mix(0.92, 0.55, soft);
}
