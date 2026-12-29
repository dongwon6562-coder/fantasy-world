shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_draw_always, alpha_to_coverage;
// 이끼엄니의 등에 자란 고사리. 정점 색 R은 포기마다의 밝기.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	VERTEX += vec3(sin(TIME * 1.7 + VERTEX.x * 21.0), 0.0, cos(TIME * 1.3 + VERTEX.z * 17.0)) * 0.0025;
}

void fragment() {
	vec4 t = texture(leaf_tex, UV, -0.6);
	float a = smoothstep(0.25, 0.75, t.a);
	if (a < 0.1) {
		discard;
	}
	ALPHA = a;
	vec3 c = t.rgb * COLOR.r * vec3(0.95, 1.0, 0.80);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	NORMAL = n;
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	BACKLIGHT = c * 0.7;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = c * sky_color(normalize(wn + vec3(0.0, 0.6, 0.0))) * 0.75;
}
