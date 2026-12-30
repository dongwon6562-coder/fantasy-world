shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 왕의 흰 털 깃과 공작의 검은 털 깃. 같은 면을 여러 겹 띄워 놓고(정점 색 G가 높이) 올이 닿지 않는 곳을 비워 털로 보이게 한다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D fur_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.80, 0.77, 0.71);
uniform vec3 root = vec3(0.46, 0.42, 0.36);
uniform float spots = 0.0;                     // 1이면 족제비 꼬리의 검은 점을 박는다
uniform float size = 0.017;                    // 털의 길이
uniform float tiling = 4.2;
uniform float over = 0.0;

varying float high;

void vertex() {
	high = COLOR.g;
	VERTEX += NORMAL * high * size;
	VERTEX.y -= high * high * size * 0.55;
	if (over > 0.0) {
		vec3 way = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX) - VERTEX;
		float far = length(way);
		VERTEX += way / far * over * smoothstep(3.5, 6.0, far);
	}
}

void fragment() {
	vec2 uv = UV * tiling;
	float clump = texture(fur_tex, uv * 0.31 + 0.2).g;
	uv += vec2((clump - 0.5) * 0.16, -0.10) * high * high;
	vec4 t = texture(fur_tex, uv, -0.6);
	float span = length(fwidth(uv));
	float seen = 1.0 - smoothstep(0.006, 0.020, span);        // 멀어지면 올이 화소보다 가늘어 점으로 반짝이므로 덩어리로 바꾼다
	float reach = mix(0.60 + 0.25 * t.r, t.r * 1.15, seen) * (0.80 + 0.30 * clump);
	if (high > 0.01 && reach < high) {
		discard;
	}
	vec3 c = mix(root, tint, smoothstep(0.0, 0.85, high + 0.12)) * (0.74 + 0.46 * mix(0.5, t.b, seen));
	if (spots > 0.0) {
		vec2 cell = UV / vec2(0.085, 0.075);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 id = floor(cell);
		vec2 p = (fract(cell) - 0.5) * vec2(0.085, 0.075) + (vec2(fract(sin(dot(id, vec2(12.9, 78.2))) * 437.5), fract(sin(dot(id, vec2(39.3, 11.1))) * 437.5)) - 0.5) * 0.016;
		p += (t.b - 0.5) * 0.003;
		float long_ = clamp((p.y + 0.016) / 0.032, 0.0, 1.0);          // 위는 뾰족하고 아래로 갈수록 통통한 꼬리
		float wide = 0.0052 * sqrt(long_) * (1.15 - 0.55 * long_ * long_);
		float dark = (1.0 - smoothstep(wide - 0.0010, wide + 0.0014, abs(p.x))) * step(abs(p.y), 0.016);
		c = mix(c, vec3(0.018, 0.015, 0.014), dark * spots);
	}
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	n = normalize(n + TANGENT * (t.b - 0.5) * 0.7 * seen + BINORMAL * (clump - 0.5) * 0.5);
	NORMAL = n;
	float o = max(COLOR.r, 0.15) * mix(0.55, 1.0, high);
	ALBEDO = calm_in_sun(c);
	ROUGHNESS = 0.9;
	LIGHT_VERTEX += n * 0.010;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	float graze = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.54, 0.55, 0.52) * (1.0 + graze * 0.7) + bounce) * o;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.30) / 1.30, 0.0, 1.0);      // 털은 빛이 속으로 스며 그늘과의 경계가 무르다
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += d * mix(0.5, 1.0, high) * (1.0 + rim) * ATTENUATION * LIGHT_COLOR / PI;
}
