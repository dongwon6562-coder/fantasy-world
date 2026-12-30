shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 글이 빽빽이 적힌 문서. 맨 아래에 도장을 찍을 빈 동그라미가 있다. 장부는 두 단으로 적혀 있다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float columns = 1.0;
uniform float seal = 1.0;

void fragment() {
	vec2 p = UV;
	float line = p.y * 26.0;
	float row = floor(line);
	float col = floor(p.x * columns);
	float x = fract(p.x * columns);
	float ink = step(0.10, x) * step(x, mix(0.90, 0.55 + 0.35 * hash12(vec2(row, col)), step(0.6, hash12(vec2(col, row + 3.0)))));
	ink *= step(3.0, row) * step(row, 22.0 - 4.0 * seal) * smoothstep(0.62, 0.50, abs(fract(line) - 0.5) * 2.0);
	ink *= step(0.22, value_noise(vec2(p.x * 70.0 * columns, row * 7.3)));
	ink = max(ink, step(1.0, row) * step(row, 1.5) * step(0.28, p.x) * step(p.x, 0.72) * step(0.3, value_noise(vec2(p.x * 40.0, 3.0))));
	float ring = abs(length((p - vec2(0.72, 0.86)) * vec2(0.84, 1.0)) - 0.055);
	ink = max(ink, seal * smoothstep(0.006, 0.002, ring));
	vec3 a = vec3(0.60, 0.52, 0.38) * (0.86 + 0.2 * value_noise(p * 9.0));
	a = mix(a, vec3(0.05, 0.035, 0.03), ink * 0.85);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	ALBEDO = a;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.85;
}
