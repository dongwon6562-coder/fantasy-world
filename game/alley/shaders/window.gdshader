shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;   // 해의 반사가 촛불 빛을 덮지 않게 한다
// 납선으로 마름모를 엮은 유리창. 안에서 새어 나오는 촛불 빛을 낸다.
#include "common.gdshaderinc"

uniform float glow = 2.2;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * vec2(4.6, 3.4);
	vec2 q = vec2(p.x + p.y, p.x - p.y);
	vec2 cell = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float edge = 0.5 - max(f.x, f.y);
	float w = fwidth(edge) + 0.0001;
	float lead = 1.0 - smoothstep(0.045 - w, 0.045 + w, edge);
	float r1 = hash12(cell + floor(world_pos.zx * 0.7) * 17.0);
	float r2 = hash12(cell * 1.7 + 9.0);

	// 유리 한 장 한 장이 조금씩 다르게 기울어 있다
	vec3 n = normalize(NORMAL + TANGENT * (r1 - 0.5) * 0.10 + BINORMAL * (r2 - 0.5) * 0.10);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;

	// 창 안쪽 방의 밝기: 시선에 따라 천천히 움직이는 얼룩
	vec2 room = world_pos.zy * 1.6 - wv.zy * 0.9 + vec2(r1, r2) * 0.12;
	float inside = 0.35 + 0.9 * smoothstep(0.25, 0.8, value_noise(room)) ;
	vec3 warm = mix(vec3(1.0, 0.25, 0.04), vec3(1.0, 0.42, 0.10), min(inside, 1.0)) * inside * glow * (0.75 + 0.5 * r1) * (1.0 - 0.45 * night) * (1.0 - 0.88 * daylight);
	float fres = pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.02);
	ROUGHNESS = mix(0.12, 0.6, lead);
	vec3 glass = warm * (1.0 - fres * 0.7) + sky_color(reflect(-wv, wn)) * (0.03 + 0.4 * fres);
	EMISSION = mix(glass, vec3(0.015, 0.013, 0.012), lead);
}
