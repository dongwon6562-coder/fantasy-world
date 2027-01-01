shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 깃털과 짧은 털, 비늘 돋은 다리, 쇠 같은 깃을 한 재질로 그린다. 정점 색: RGB 빛깔, A 가림.
// UV: 깃은 x가 왼쪽 0, 깃대 0.5, 오른쪽 1, y의 소수 부분이 뿌리에서 끝
#include "res://alley/shaders/common.gdshaderinc"

uniform int kind = 0;                    // 0 털, 1 깃, 2 쇠 깃, 3 비늘 다리
instance uniform float scorch = 0.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 a = COLOR.rgb;
	float ao = COLOR.a;
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float rough = 0.62;
	float shine = 0.20;
	float metal = 0.0;
	if (kind == 0) {          // 누운 짧은 털
		float hair = value_noise(vec2(at.y * 330.0 + at.x * 260.0, at.z * 42.0));
		float lock = value_noise(vec2(at.y * 70.0 + at.x * 50.0, at.z * 14.0 + 5.0));
		float thin = smoothstep(0.02, 0.006, fwidth(at.y + at.z));
		a *= mix(1.0, (0.68 + 0.60 * hair) * (0.80 + 0.40 * lock), 0.35 + 0.65 * thin);
		n = normalize(n + TANGENT * (hair - 0.5) * 0.28 * thin + BINORMAL * (lock - 0.5) * 0.22);
		float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
		a *= 1.0 + rim * 0.7;
		rough = 0.66;
	} else if (kind == 3) {   // 겹친 비늘판
		vec2 q = vec2(UV.x * 7.0, UV.y * 15.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 c = fract(q) - vec2(0.5, 0.0);
		float edge = smoothstep(0.50, 0.30, length(c * vec2(1.0, 0.62)));
		float tone = hash12(floor(q));
		a *= (0.45 + 0.60 * edge) * (0.82 + 0.34 * tone);
		n = normalize(n + (TANGENT * c.x * 0.5 - BINORMAL * (c.y - 0.5) * 0.4) * edge);
		rough = 0.46;
		shine = 0.35;
	} else {
		float side = UV.x - 0.5;
		float along = fract(UV.y);
		float id = hash12(vec2(floor(UV.y), 3.0));
		float far = fwidth(UV.x);
		float near_ = smoothstep(0.10, 0.02, far);
		float slant = along * 26.0 - abs(side) * 13.0;            // 깃가지는 깃대에서 비스듬히 뻗는다
		float barb = value_noise(vec2(slant * 5.0, side * 1.5 + id * 40.0));
		float split = smoothstep(0.80, 0.97, value_noise(vec2(slant * 0.9 + id * 60.0, 2.0))) * smoothstep(0.12, 0.40, abs(side));
		float shaft = smoothstep(0.055, 0.02, abs(side)) * smoothstep(1.0, 0.5, along);
		float rimdark = smoothstep(0.34, 0.50, abs(side)) + smoothstep(0.80, 1.0, along) * 0.6;
		a *= mix(1.0, 0.66 + 0.66 * barb, near_);
		a *= 1.0 - 0.45 * split * near_;
		if (kind == 1) {
			a *= 1.0 - 0.34 * rimdark;
			float bars = smoothstep(0.35, 0.65, value_noise(vec2(along * 9.0 + id * 9.0, side * 2.0 + id * 31.0)));
			a *= 0.88 + 0.22 * bars;
			a = mix(a, a * 0.55 + vec3(0.045, 0.034, 0.022), shaft * 0.7);
			rough = 0.56;
			shine = 0.24;
		} else {              // 날이 선 쇠 깃: 가장자리가 희게 갈렸다
			float honed = smoothstep(0.36, 0.44, abs(side)) * smoothstep(0.15, 0.4, along) + smoothstep(0.93, 0.99, along);
			a = mix(a * (0.75 + 0.35 * along), vec3(0.56, 0.60, 0.64), clamp(honed, 0.0, 1.0) * 0.85);
			a = mix(a, vec3(0.02, 0.022, 0.026), shaft * 0.8);
			rough = mix(0.34, 0.22, honed) + 0.12 * barb * near_;
			metal = 0.55;
			shine = 0.5;
		}
		n = normalize(n + TANGENT * (barb - 0.5) * 0.35 * near_);
		ao *= 1.0 - 0.25 * split;
	}
	a = mix(a, vec3(0.012), scorch * 0.5);
	NORMAL = n;
	ALBEDO = a * mix(0.60, 1.0, ao);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.30, 0.22, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = a * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.74 + bounce) * ao + sky_reflection(wv, wn, rough, ao) * (0.10 + metal * 0.55) * ao;
	if (kind == 1) {
		BACKLIGHT = a * 0.35;
	}
}
