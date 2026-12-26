shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 멀리 있는 사람. 살갗과 옷과 털의 빛깔을 점마다 미리 적어 두어 한 번에 그린다. 정점 색: RGB 빛깔(sRGB), A 가림.
#include "res://alley/shaders/common.gdshaderinc"

varying float occ;

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	occ = max(COLOR.a, 0.12);
	vec3 c = calm_in_sun(pow(COLOR.rgb, vec3(2.2)));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	LIGHT_VERTEX += n * 0.015;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 o = pow(vec3(occ), vec3(1.0, 1.2, 1.3));
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.56, 0.57, 0.52) + bounce) * o;
}

void light() {
	DIFFUSE_LIGHT += clamp((dot(NORMAL, LIGHT) + 0.08) / 1.08, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
