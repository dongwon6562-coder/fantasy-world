shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 재갈 고리에서 손까지 늘어진 고삐. 세 점으로 정한 굽은 길을 따라 띠를 펼친다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec3 from = vec3(0.1, 1.36, 1.56);
instance uniform vec3 mid = vec3(0.3, 1.5, 1.0);
instance uniform vec3 to = vec3(0.1, 1.9, 0.5);
const float WIDE = 0.021;

void vertex() {
	float t = UV.x;
	vec3 a = mix(from, mid, t);
	vec3 b = mix(mid, to, t);
	vec3 along = normalize(b - a);
	vec3 out_ = normalize(vec3(clamp(mid.x * 6.0, -1.0, 1.0), 0.9, -0.35));
	vec3 up = normalize(cross(along, out_));
	VERTEX = mix(a, b, t) + up * (UV.y - 0.5) * WIDE;
	NORMAL = normalize(cross(up, along)) * (dot(cross(up, along), out_) < 0.0 ? -1.0 : 1.0);
}

void fragment() {
	float grain = texture(weave_tex, vec2(UV.x * 9.0, UV.y * 0.16)).r;
	float edge = abs(UV.y - 0.5) * 2.0;
	vec3 c = vec3(0.105, 0.055, 0.030) * (0.55 + 0.9 * grain) * mix(1.0, 0.55, smoothstep(0.72, 1.0, edge));
	c = mix(c, vec3(0.24, 0.18, 0.11), smoothstep(0.62, 0.68, edge) * (1.0 - smoothstep(0.72, 0.78, edge)) * step(0.4, fract(UV.x * 130.0)) * 0.7);   // 바느질
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	NORMAL = n;
	ALBEDO = c;
	ROUGHNESS = 0.5;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.7 + dusk(vec3(0.30, 0.19, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0));
}
