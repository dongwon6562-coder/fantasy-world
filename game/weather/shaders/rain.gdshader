shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
// 떨어지는 빗줄기. 빗방울마다 번호로 자리를 정하고, 보는 사람을 둘러싼 상자 안을 돌고 돈다. 지붕 밑으로는 떨어지지 않는다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/wet.gdshaderinc"

uniform vec2 slant = vec2(0.10, 0.05);

varying float thick;

void vertex() {
	float i = float(INSTANCE_ID);
	vec4 h = fract(sin(vec4(i * 12.9898, i * 78.233, i * 39.425, i * 93.989) + 0.7) * 43758.5453);
	bool far = fract(i * 0.5) > 0.25;              // 절반은 먼 데서 굵게 뭉쳐 보이는 비
	float box = far ? 34.0 : 13.0;
	float tall = far ? 16.0 : 9.0;
	float speed = (far ? 9.0 : 8.0) * (0.85 + 0.3 * h.w);
	vec3 eye = CAMERA_POSITION_WORLD;
	float y = tall - mod(TIME * speed + h.y * tall, tall) + floor(eye.y) - tall * 0.42;
	vec2 at = vec2(h.x, h.z) * box + slant * y;
	at = eye.xz + mod(at - eye.xz, box) - box * 0.5;
	vec3 p = vec3(at.x, y, at.y);
	vec3 fall = normalize(vec3(slant.x, -1.0, slant.y));
	vec3 to_eye = eye - p;
	float away = length(to_eye);
	vec3 side = normalize(cross(fall, to_eye));
	thick = smoothstep(0.5, 1.6, away) * (1.0 - smoothstep(box * 0.36, box * 0.5, away)) * (0.6 + 0.4 * h.w);
	thick *= step(h.w, rain * 1.2) * step(roof_height(at), p.y);
	float width = max(far ? 0.011 : 0.0042, away * 0.0011);
	float len = (far ? 0.75 : 0.42) * (0.7 + 0.5 * h.x);
	p += side * VERTEX.x * width * step(0.001, thick) - fall * (VERTEX.y + 0.5) * len;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float across = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
	float along = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.6, UV.y);
	ALBEDO = sky_color(vec3(0.0, 0.7, 0.0)) * 1.25 + vec3(0.012);
	ALPHA = thick * across * along * 0.62;
}
