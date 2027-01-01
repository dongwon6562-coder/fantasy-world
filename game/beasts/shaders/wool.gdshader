shader_type spatial;
render_mode ambient_light_disabled;
// 양털. UV와 UV2에 쉬는 자세의 자리(x, y)와 (z, 가림)가 들어 있어, 몸이 움직여도 무늬가 미끄러지지 않는다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D wool_tex : filter_linear_mipmap_anisotropic, repeat_enable;      // R,G 기울기, B 밝기
uniform vec3 tint = vec3(0.56, 0.50, 0.40);
uniform float tiles = 4.2;

varying vec3 rest;
varying vec3 side;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

void vertex() {
	rest = vec3(UV, UV2.x);
	side = NORMAL;
	ax = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	ay = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	az = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
}

void fragment() {
	vec3 w = pow(abs(side), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = rest * tiles;
	vec3 tx = texture(wool_tex, p.zy).xyz;
	vec3 ty = texture(wool_tex, p.xz).xyz;
	vec3 tz = texture(wool_tex, p.xy).xyz;
	vec2 sx = tx.xy - 0.5;
	vec2 sy = ty.xy - 0.5;
	vec2 sz = tz.xy - 0.5;
	vec3 bend = (az * sx.x + ay * sx.y) * w.x + (ax * sy.x + az * sy.y) * w.y + (ax * sz.x + ay * sz.y) * w.z;
	NORMAL = normalize(NORMAL + bend * 1.5 / max(length(ax), 0.001));
	float curl = dot(vec3(tx.z, ty.z, tz.z), w);
	float ao = COLOR.r;
	float dirt = value_noise(rest.zy * 7.0 + rest.x * 5.0);
	vec3 c = tint * mix(0.55, 1.28, curl);
	c *= mix(vec3(0.72, 0.60, 0.46), vec3(1.0), clamp(ao * 1.05 + dirt * 0.35, 0.0, 1.0));      // 뭉치 사이의 골은 누렇게 때가 탔다
	ALBEDO = c * mix(0.50, 1.0, ao);
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.30, 0.19, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = (c * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.64 + bounce) + sky_color(wn) * c * rim * 0.55) * mix(0.45, 1.0, ao);
}
