shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 줄에 매단 세모 깃발. 줄 쪽은 붙어 있고 끝이 바람에 흔들린다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform sampler2D nightmap : filter_linear, repeat_disable;
uniform sampler2D daymap : filter_linear, repeat_disable;
uniform sampler2D feastmap : filter_linear, repeat_disable;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = UV.y * UV.y;
	float gust = 0.6 + 0.4 * sin(TIME * 0.6 + at.x * 0.2 + at.z * 0.15);
	float wave = TIME * 3.1 + at.x * 2.3 + at.z * 1.7;
	vec3 out_way = normalize(vec3(NORMAL.x, 0.0, NORMAL.z) + vec3(0.001));
	VERTEX += out_way * (sin(wave) * 0.055 + 0.03) * gust * loose;
	VERTEX.y += abs(sin(wave)) * 0.012 * loose;
	NORMAL = normalize(NORMAL + vec3(0.0, cos(wave) * 0.35 * loose, 0.0));
}

void fragment() {
	vec3 a = texture(weave, UV * vec2(0.29, 0.34)).rgb * COLOR.rgb * 1.15;
	float edge = 1.0 - smoothstep(0.0, 0.05, UV.y);
	a *= 1.0 - 0.35 * edge;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	vec3 light = baked_light(lightmap, nightmap, daymap, UV2);
	if (feast > 0.0) {
		light += texture(feastmap, UV2).rgb * feast;
	}
	ALBEDO = calm_in_sun(a);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = a * 0.55;
	EMISSION = a * light;
}
