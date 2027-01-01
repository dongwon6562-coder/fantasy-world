shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, shadows_disabled, specular_disabled, depth_draw_never;
// 거미줄. 어느 쪽에서 보아도 하늘빛을 받아 희게 비치고, 멀어지면 옅어진다
#include "wilds.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float line = texture(albedo_tex, UV, -0.8).a;
	float wave = 0.75 + 0.35 * value_noise(at.xz * 0.9 + at.y * 1.3 + TIME * 0.35);          // 바람에 흔들릴 때 줄이 반짝인다
	ALPHA = clamp(line * 1.25, 0.0, 1.0) * mix(0.80, 0.35, smoothstep(20.0, 120.0, length(VERTEX)));
	ALBEDO = vec3(0.35);
	BACKLIGHT = vec3(0.30);
	EMISSION = (sky_color(vec3(0.0, 1.0, 0.0)) * 0.55 + vec3(0.010, 0.012, 0.014)) * wave;
}
