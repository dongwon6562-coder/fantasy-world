shader_type spatial;
render_mode ambient_light_disabled;
// 벌판의 바위(산의 바위와 같은 식). 정점 색 R은 밑동의 그늘. INSTANCE_CUSTOM: 하늘이 트인 정도, 바위마다 다른 빛깔.
#include "wilds.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;     // 법선 XY, 거칠기, 가림
uniform vec3 tint = vec3(1.0);

varying vec3 at;
varying vec3 up_normal;
varying float open;
varying float kind;
varying flat float time;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	open = INSTANCE_CUSTOM.x;
	kind = INSTANCE_CUSTOM.y;
	time = sun_time();
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb * tint;
	vec4 d = texture(detail_tex, UV);
	float fine = value_noise(vec2(at.x + at.z, at.y) * 1.6);
	float mid = value_noise(vec2(at.x - at.z, at.y * 1.2) * 0.31);
	a *= mix(vec3(0.80, 0.80, 0.82), vec3(1.14, 1.09, 1.0), kind * 0.6 + mid * 0.4);
	float pale = tone_at(area_uv(at.xz), 0.0).x;
	a = mix(a, CHALK * (0.62 + 1.7 * dot(a, vec3(0.33))), pale);
	float lichen = (1.0 - 0.6 * pale) * smoothstep(0.55, 0.78, fine * 0.55 + mid * 0.45) * smoothstep(-0.2, 0.5, up_normal.y);
	a = mix(a, vec3(0.30, 0.29, 0.16) * (0.4 + 1.6 * a.g), lichen * 0.5);
	float turf = smoothstep(0.72, 0.92, up_normal.y + (fine - 0.5) * 0.4) * smoothstep(105.0, 60.0, at.y);
	a = mix(a, vec3(0.115, 0.115, 0.042) * (0.6 + 0.8 * fine), turf * 0.7);
	float high = alpine(at).y;
	float white = smoothstep(112.0 - 130.0 * snow, 132.0 - 130.0 * snow, at.y + mid * 14.0) * smoothstep(0.55, 0.80, up_normal.y + (fine - 0.5) * 0.3);
	a = mix(a, mix(vec3(0.31, 0.33, 0.365), SNOW, max(snow, high)), white);
	a *= mix(1.0, 0.62, wet * (1.0 - white));
	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float rough = mix(mix(0.65, 1.0, d.b), 0.35, wet * 0.6 * (1.0 - white));
	float ao = d.a * COLOR.r;
	float sun = in_sun(area_uv(at.xz), time);
	ALBEDO = a * (1.0 - SNOW_CALM * white * snow) * sun * mix(0.6, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.15 * sun;
	vec3 light = sky_color(normalize(wn + vec3(0.0, 0.6, 0.0)));
	light = mix(sky_color(vec3(0.0, -1.0, 0.0)), light, clamp(wn.y * 0.4 + 0.6, 0.0, 1.0));
	vec3 bounce = vec3(0.30, 0.26, 0.20) * dusk(vec3(0.5)) * (1.0 - open) * 0.8;
	EMISSION = a * (light * open * mix(1.0, 1.25, night) + bounce) * ao;
	if (wet > 0.05) {
		vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		EMISSION += sky_reflection(wv, wn, rough, wet * open * ao);
	}
}
