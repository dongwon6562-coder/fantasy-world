shader_type spatial;
render_mode ambient_light_disabled;
// 모루 위의 쇠. 두드린 자리가 얇고 넓어지고, 달아오른 만큼 붉은빛에서 흰빛까지 빛난다.
// UV.x는 길이, UV.y는 둘레. 정점은 길이 1, 두께 1, 너비 1인 막대의 것이다.
#include "res://alley/shaders/common.gdshaderinc"

uniform vec4 thick = vec4(1.0);                 // 네 자리의 두께(처음이 1)
uniform float heat = 0.0;                       // 0 식음, 0.35 검붉음, 0.6 주황, 0.8 노랑, 1.0 하양
uniform vec3 size = vec3(0.30, 0.030, 0.034);   // 처음의 길이, 두께, 너비
uniform float flash = 0.0;                      // 방금 맞은 자리의 불티
uniform float hit = 0.5;

varying float along;
varying float lump;
varying vec3 at;

float thick_at(float t) {
	float k = clamp(t * 4.0 - 0.5, 0.0, 3.0);
	int i = int(floor(k));
	int j = min(i + 1, 3);
	return mix(thick[i], thick[j], smoothstep(0.0, 1.0, fract(k)));
}

void vertex() {
	along = UV.x;
	float h = thick_at(UV.x);
	lump = h;
	float mean = dot(thick, vec4(0.25));
	float end = smoothstep(0.0, 0.10, UV.x);              // 집게가 문 끝은 그대로다
	h = mix(1.0, h, end);
	vec3 p = VERTEX;
	p.x *= size.x * (1.0 + 0.55 * (1.0 - mean));
	p.z *= size.z * pow(1.0 / max(h, 0.2), 0.62);
	p.y *= size.y * h;
	p.y += (value_noise(vec2(UV.x * 34.0, p.z * 90.0)) - 0.5) * 0.0022 * (1.0 - h) * step(0.5, VERTEX.y);      // 망치 자국
	at = p;
	VERTEX = p;
}

vec3 glow_of(float t) {
	vec3 c = mix(vec3(0.0), vec3(0.42, 0.020, 0.003), smoothstep(0.16, 0.36, t));
	c = mix(c, vec3(1.45, 0.15, 0.008), smoothstep(0.34, 0.60, t));
	c = mix(c, vec3(3.2, 1.05, 0.10), smoothstep(0.58, 0.80, t));
	return mix(c, vec3(5.0, 3.9, 2.4), smoothstep(0.86, 1.05, t));
}

void fragment() {
	float n = value_noise(at.xz * 190.0) * 0.6 + value_noise(at.xz * 61.0 + at.y * 40.0) * 0.4;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float far = smoothstep(0.0, 0.22, along);              // 집게 쪽은 덜 달아오른다
	float t = heat * mix(0.45, 1.0, far) * mix(0.90, 1.0, smoothstep(0.3, 0.9, lump)) - rim * rim * 0.10 * heat;
	float scale = smoothstep(0.60, 0.74, n) * smoothstep(1.02, 0.50, heat);      // 겉에 앉은 검은 쇠딱지
	t -= scale * 0.16;
	t += flash * exp(-pow((along - hit) * 7.0, 2.0)) * 0.22;
	vec3 base = mix(vec3(0.085, 0.083, 0.088), vec3(0.20, 0.195, 0.19), n * n);
	ALBEDO = base;
	METALLIC = 0.0;
	ROUGHNESS = mix(0.45, 0.75, scale);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = glow_of(t) + base * sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * 0.45;
}
