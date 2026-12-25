shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
// 땅과 지붕에 튀는 빗방울. 짧게 솟았다 사라지는 작은 왕관.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/wet.gdshaderinc"

varying float life;
varying float seed;

void vertex() {
	float i = float(INSTANCE_ID);
	float speed = 2.6 + fract(i * 0.754877) * 1.6;
	float beat = TIME * speed + fract(i * 0.618034) * 7.0;
	life = fract(beat);
	vec3 h = fract(sin(vec3(i * 12.9898, i * 78.233, i * 39.425) + floor(beat) * vec3(1.731, 2.913, 4.177)) * 43758.5453);
	seed = h.z;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 at = eye.xz + mod(h.xy * 18.0 - eye.xz, 18.0) - 9.0;
	float top = roof_height(at);
	vec3 p = vec3(at.x, top, at.y);
	float size = (0.028 + 0.030 * h.z) * (0.5 + life) * step(h.z, rain * 1.1) * step(top, eye.y + 6.0) * step(-15.0, top);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), eye - p));
	p += side * VERTEX.x * size * 1.6 + vec3(0.0, 1.0, 0.0) * (VERTEX.y + 0.5) * size * 1.5 * (1.0 - life * 0.6);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	// 바깥으로 벌어지는 물방울 몇 가닥과 밑동의 물결
	float fan = abs(p.x) / (0.25 + p.y * 0.75);
	float spokes = smoothstep(0.55, 1.0, cos(fan * 7.5 + seed * 6.0)) * smoothstep(1.0, 0.8, fan) * smoothstep(1.0, 0.5, p.y + life * 0.4);
	float base = smoothstep(0.16, 0.0, abs(p.y - 0.06)) * smoothstep(1.0, 0.5, abs(p.x));
	ALBEDO = sky_color(vec3(0.0, 0.8, 0.0)) * 1.4 + vec3(0.01);
	ALPHA = (spokes * 0.7 + base * 0.6) * (1.0 - life) * 0.8;
}
