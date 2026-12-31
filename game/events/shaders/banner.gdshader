shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 종탑에 거는 긴 깃발. 문장은 그림 없이 셈으로 그린다: 0 왕관과 이삭(어린 왕), 1 세운 창과 꺾인 띠(공작), 2 종과 이삭(마을), 3 고리와 칼(오르덴하임의 기사단). UV.y는 매단 데서 먼 정도다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 field = vec3(0.03, 0.06, 0.17);
uniform vec3 thread = vec3(0.62, 0.40, 0.10);
uniform int crest = 0;
uniform float tall = 3.0;            // 폭에 견준 길이
uniform float worn = 0.3;            // 바래고 기운 정도
uniform float still = 0.0;           // 1이면 바람이 없는 방 안에 걸려 있다
uniform float hoist = 0.0;           // 올라가는 동안 크게 펄럭인다

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.7 + at.x * 1.3 + at.z;
	float loose = UV.y * UV.y;
	float gust = mix(0.55 + 0.45 * sin(TIME * 0.37 + at.x), 0.10, still);
	float wave = t - UV.y * 5.5 + UV.x * 1.6;
	VERTEX.z += (abs(sin(wave)) * 0.10 + 0.05 + hoist * 0.22 * (0.6 + 0.4 * sin(t * 2.3 - UV.y * 4.0))) * loose * gust * tall * 0.33;
	float fold = UV.x * 15.0 + sin(UV.y * 2.2) * 0.9 + sin(t * 0.55) * 0.5;      // 위에서 아래로 잡힌 주름
	VERTEX.z += sin(fold) * 0.022 * (0.25 + 0.75 * UV.y);
	VERTEX.x += sin(t * 0.8 - UV.y * 3.0) * 0.035 * loose * gust;
	NORMAL = normalize(NORMAL + vec3(-cos(fold) * 0.42 * (0.25 + 0.75 * UV.y), cos(wave) * 0.30 * loose * gust, 0.0));
}

float ear(vec2 p) {                  // 이삭 한 줄기
	float d = smoothstep(0.014, 0.005, abs(p.x)) * step(-0.42, p.y) * step(p.y, 0.16);
	for (int i = 0; i < 7; i++) {
		vec2 q = vec2(abs(p.x) - 0.045, p.y + 0.10 - float(i) * 0.058);
		q = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * q;
		d = max(d, smoothstep(1.0, 0.72, length(q / vec2(0.024, 0.046))));
	}
	return d;
}

vec2 lean(vec2 p, float a) {
	return mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
}

float inside(float d) {              // 안쪽이 1인 부드러운 가장자리
	return smoothstep(0.006, -0.006, d);
}

float crown(vec2 p) {
	return step(abs(p.x), 0.20) * step(-0.10, p.y) * step(p.y, 0.11 * abs(sin(p.x * 15.7 + 1.57)));
}

float spear(vec2 p) {
	float d = inside(abs(p.x) - 0.013) * step(-0.62, p.y) * step(p.y, 0.40);
	vec2 q = p - vec2(0.0, 0.50);
	return max(d, inside(abs(q.x) - 0.060 * (1.0 - abs(q.y + 0.03) / 0.13)) * step(abs(q.y + 0.03), 0.13));
}

float bell(vec2 p) {
	float y = clamp((p.y + 0.20) / 0.40, 0.0, 1.0);      // 0 입, 1 어깨
	float wide = mix(0.215, 0.115, pow(y, 0.45)) * sqrt(max(1.0 - pow(max(y - 0.62, 0.0) / 0.38, 2.0), 0.0));
	float d = inside(abs(p.x) - wide) * step(-0.20, p.y) * step(p.y, 0.20);
	d = max(d, inside(abs(p.x) - 0.235) * inside(abs(p.y + 0.205) - 0.022));
	d *= 1.0 - inside(abs(p.y + 0.115) - 0.007);
	d = max(d, inside(length(p - vec2(0.0, -0.275)) - 0.042));
	return max(d, inside(abs(length(p - vec2(0.0, 0.235)) - 0.040) - 0.013));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, (0.40 - UV.y) * tall);
	if (UV.y > 1.0 - 0.32 / tall * (1.0 - abs(p.x) * 2.0)) {        // 제비 꼬리
		discard;
	}
	float mark = 0.0;
	if (crest == 0) {
		vec2 q = (p + vec2(0.0, 0.16)) * 0.68;
		mark = max(ear(q * 0.80), max(ear(lean(q + vec2(0.02, 0.10), 0.45)), ear(lean(q + vec2(-0.02, 0.10), -0.45))));
		mark = max(mark, crown((p - vec2(0.0, 0.62)) * 0.80));
	} else if (crest == 1) {
		mark = max(spear(p), max(spear(lean(p * 1.06, 0.30)), spear(lean(p * 1.06, -0.30))));
		float bend = p.y + 0.62 + abs(p.x) * 0.75;
		mark = max(mark, max(inside(abs(bend) - 0.045), inside(abs(bend + 0.17) - 0.022)) * step(abs(p.x), 0.41));
	} else if (crest == 3) {
		vec2 q = p + vec2(0.0, 0.05);
		mark = inside(abs(length(q) - 0.235) - 0.030) * step(0.045, abs(q.x));
		mark = max(mark, inside(abs(q.x) - 0.021 * smoothstep(-0.56, -0.44, q.y)) * step(-0.56, q.y) * step(q.y, 0.34));
		mark = max(mark, inside(abs(q.x) - 0.095) * inside(abs(q.y - 0.155) - 0.019));
		mark = max(mark, inside(length(q - vec2(0.0, 0.365)) - 0.036));
	} else {
		mark = bell((p - vec2(0.0, 0.18)) * 0.92);
		mark = max(mark, max(ear(lean((p - vec2(0.27, -0.34)) * 0.92, 0.55)), ear(lean((p - vec2(-0.27, -0.34)) * 0.92, -0.55))));
	}
	float edge = abs(abs(p.x) - 0.42);
	mark = max(mark, max(smoothstep(0.014, 0.005, edge), step(0.468, abs(p.x))));
	mark = max(mark, step(UV.y * tall, 0.035));
	float grain = texture(weave, vec2(UV.x, UV.y * tall) * 1.9).g;
	float stain = value_noise(vec2(UV.x * 3.0, UV.y * tall * 2.0) + float(crest) * 9.0);
	vec3 cloth = field * mix(1.0, 1.35, worn * stain) + worn * 0.02 * stain;
	vec3 a = mix(cloth, thread, clamp(mark, 0.0, 1.0)) * (0.45 + 0.9 * grain);
	if (worn > 0.4) {                 // 오래된 깃발은 군데군데 기운 자국이 있다
		vec2 cell = vec2(UV.x * 2.3, UV.y * tall * 1.7);
		vec2 spot = fract(cell) - 0.5;
		float has = step(0.72, hash12(floor(cell) + 3.0));
		vec2 off = abs(spot);
		float patch_in = step(max(off.x, off.y), 0.20) * has;
		a = mix(a, a * vec3(1.25, 1.20, 0.95) + 0.006, patch_in * 0.8);
		a *= 1.0 - 0.5 * has * step(abs(max(off.x, off.y) - 0.20), 0.012) * step(0.4, fract((spot.x + spot.y) * 14.0));
	}
	a *= mix(1.0, 0.72, smoothstep(0.75, 1.0, UV.y) * worn);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	ALBEDO = calm_in_sun(a);
	ROUGHNESS = 0.88;
	SPECULAR = 0.12;
	BACKLIGHT = a * 0.35;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.85;
}
