shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled;
// 잠자리의 날개: 얇고 맑은 막과 그물 같은 검은 맥. 비스듬히 보면 무지갯빛이 돈다. UV.x 뿌리에서 끝, UV.y 앞에서 뒤
#include "res://alley/shaders/common.gdshaderinc"

float web(vec2 p) {          // 보로노이의 이음매
	vec2 c = floor(p), f = fract(p);
	float a = 9.0, b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float h = hash12(c + o);
			float d = length(o + vec2(h, fract(h * 37.0)) * 0.7 + 0.15 - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return b - a;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float near = smoothstep(0.10, 0.02, fwidth(UV.x));
	float vein = smoothstep(0.10, 0.03, web(vec2(UV.x * 26.0, UV.y * 6.0 * (1.2 - 0.5 * UV.x)))) * near * 0.75;
	for (int i = 0; i < 4; i++) {          // 뿌리에서 부채처럼 퍼지는 굵은 맥
		float at = 0.03 + 0.20 * float(i) * (0.55 + 0.55 * UV.x);
		vein = max(vein, smoothstep(0.022, 0.008, abs(UV.y - at)) * (1.0 - 0.5 * UV.x));
	}
	float spot = smoothstep(0.035, 0.02, abs(UV.x - 0.86)) * smoothstep(0.12, 0.07, UV.y);
	vein = max(vein, max(spot, smoothstep(0.03, 0.01, UV.y)));
	float edge = pow(1.0 - abs(dot(n, VIEW)), 2.0);
	vec3 rainbow = 0.5 + 0.5 * cos(6.283 * (edge * 1.3 + UV.x * 0.7 + vec3(0.0, 0.33, 0.67)));
	vec3 sky = sky_color(vec3(0.0, 1.0, 0.0));
	ALBEDO = vec3(0.02);
	EMISSION = mix((sky * 0.42 + rainbow * sky * (0.18 + 0.55 * edge)), vec3(0.008, 0.007, 0.005), vein);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = mix(0.16 + 0.30 * edge, 0.92, vein);
}
