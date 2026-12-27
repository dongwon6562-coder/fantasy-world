shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 밀랍 먹인 천으로 싼 등불. 켜지면 안의 촛불이 비쳐 아래쪽이 환하고 위로 갈수록 붉다. 정점 색 R은 천의 빛깔, G는 등불마다 다른 흔들림.
#include "res://alley/shaders/common.gdshaderinc"

uniform float bright = 1.0;      // 하늘로 띄운 등불은 저마다 밝기를 정한다
uniform float always = 0.0;      // 1이면 축제와 상관없이 켜져 있다
varying vec3 place;
varying float lit;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * (5.0 + COLOR.g * 3.0) + COLOR.g * 40.0;
	lit = max(feast, always) * bright * (0.93 + 0.05 * sin(beat) * sin(beat * 0.37) + 0.04 * sin(beat * 2.3));
}

void fragment() {
	float tone = floor(COLOR.r + 0.5);
	vec3 dye = tone < 0.5 ? vec3(0.90, 0.80, 0.60) : tone < 1.5 ? vec3(0.88, 0.62, 0.30) : vec3(0.86, 0.42, 0.24);
	float up = clamp(UV.y * 3.1, 0.0, 1.0);                    // UV는 미터. 등불의 높이는 32cm쯤이다
	float weave = 0.90 + 0.10 * sin(UV.x * 900.0) * sin(UV.y * 900.0) * smoothstep(0.0016, 0.0004, fwidth(UV.x));
	float crease = 0.86 + 0.22 * value_noise(vec2(UV.x * 26.0, UV.y * 7.0) + COLOR.g * 30.0);
	float rib = 1.0 - 0.30 * smoothstep(0.86, 1.0, abs(cos(UV.x * 25.13)));
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 cloth = dye * weave * crease;
	// 불꽃 둘레가 가장 희고, 옆으로 비껴 볼수록 천이 두꺼워 붉어진다
	float near = exp(-pow((up - 0.34) * 2.1, 2.0));
	float face = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 flame = mix(vec3(1.0, 0.30, 0.055), vec3(1.0, 0.62, 0.24), near * (0.35 + 0.65 * face));
	ALBEDO = calm_in_sun(cloth * 0.8);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = cloth * 0.35;
	EMISSION = cloth * 0.55 * sky_color(normalize(wn + vec3(0.0, 0.3, 0.0))) + flame * dye * crease * rib * (0.55 + 2.4 * near * (0.4 + 0.6 * face)) * lit;
}
