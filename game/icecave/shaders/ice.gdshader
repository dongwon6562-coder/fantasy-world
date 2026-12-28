shader_type spatial;
render_mode ambient_light_disabled, fog_disabled;
#include "ice.gdshaderinc"

// 언 호수의 얼음 밑과 위에서 벌어지는 일
uniform vec4 under[10];                // 얼음 밑을 지나는 몸의 마디: x, z, 진하기
uniform vec4 burst = vec4(0.0);        // 갈라지는 자리: x, z, 반지름, 세기
uniform vec4 holes[3];                 // 뚫린 구멍: x, z, 반지름

// 얼음 밑의 긴 그림자
float beneath(vec2 p) {
	float dark = 0.0;
	for (int i = 0; i < 9; i++) {
		vec2 a = under[i].xy;
		vec2 b = under[i + 1].xy - a;
		vec2 q = p - a;
		float d = length(q - b * clamp(dot(q, b) / max(dot(b, b), 0.0001), 0.0, 1.0));
		dark = max(dark, smoothstep(1.15, 0.30, d) * under[i + 1].z);
	}
	return dark;
}

// 한 점에서 뻗어 나가는 금
float rays(vec2 q, float reach) {
	float d = length(q);
	float a = atan(q.y, q.x) + (value_noise(q * 1.3 + 40.0) - 0.5) * 0.9;
	float k = abs(fract(a * 2.2282) - 0.5) * 2.0;      // 열네 갈래
	float line = smoothstep(0.10 + 0.10 / (d + 0.3), 0.0, 1.0 - k);
	float ring = smoothstep(0.10, 0.0, abs(fract(d * 0.9 + value_noise(q * 2.1) * 0.5) - 0.5)) * 0.5;
	return max(line, ring) * smoothstep(reach, reach * 0.55, d);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 한 면에서 들여다본 얼음: 겉의 결, 얕은 금, 깊은 금
void look_in(Side s, vec3 v, float slant, inout vec3 bump, inout vec4 seen, inout float grain) {
	vec4 d = texture(ice_detail, s.uv * 0.30);
	vec4 d2 = texture(ice_detail, s.uv * 0.083 + 0.31);
	vec2 dn = (d.xy * 2.0 - 1.0) * 0.75 + (d2.xy * 2.0 - 1.0) * 0.85;
	bump += (s.u * dn.x + s.v * dn.y) * s.w;
	vec2 go = -vec2(dot(v, s.u), -dot(v, s.v)) / slant;
	float near = texture(ice_tex, (s.uv + go * 0.10 + dn * 0.05) * 0.36).r;
	float far = texture(ice_tex, (s.uv + go * 0.55 + dn * 0.12) * 0.17 + 0.4).g;
	float veil = texture(ice_tex, (s.uv + go * 1.5) * 0.050 + 0.7).r;
	seen += vec4(near, far, veil, d.b) * s.w;
	grain += d.a * s.w;
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	Side a, b;
	sides(wn, a, b);
	vec3 bump = vec3(0.0);
	vec4 seen = vec4(0.0);
	float grain = 0.0;
	float slant = max(dot(wn, wv), 0.0) * 0.8 + 0.35;
	look_in(a, wv, slant, bump, seen, grain);
	if (b.w > 0.04) {
		look_in(b, wv, slant, bump, seen, grain);
	}
	float pond = lake * smoothstep(0.30, 0.12, abs(at.y - LAKE_Y)) * smoothstep(0.80, 0.95, wn.y);
	float ao = COLOR.r;
	float l = COLOR.g * COLOR.g * 3.0;
	float beyond = COLOR.b * 3.5;
	float away = length(VERTEX);

	// 눈과 서리
	float drift = value_noise(at.xz * 0.55) * 0.6 + value_noise(at.xz * 1.9 + 3.0) * 0.4;
	float white = smoothstep(0.30, 0.62, COLOR.a * (1.0 - 0.94 * pond) + (grain - 0.5) * 0.35 + (drift - 0.5) * mix(0.55, 0.95, lake)) * smoothstep(0.02, 0.25, COLOR.a);
	white = mix(white, smoothstep(0.62, 0.80, drift * 0.75 + grain * 0.2) * 0.85, pond);
	float rime = smoothstep(0.52, 0.86, seen.a * 0.75 + max(wn.y, 0.0) * 0.35) * 0.55 * (1.0 - pond);

	vec3 n = normalize(wn + bump * mix(mix(1.0, 0.30, white), 0.10, pond));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;

	// 얼음 속: 금은 빛을 되비쳐 희고, 맑은 데는 뒤가 어둡고 푸르다
	float crack = seen.r * seen.r;
	float body = 0.16 + 0.62 * crack + 0.34 * seen.g + 0.30 * seen.b;
	// 바위에서 묻어 든 흙이 켜켜이 낀 띠
	float layer = value_noise(vec2(at.y * 1.7 + at.x * 0.21 + value_noise(at.xz * 0.35) * 1.8, 4.0));
	float dirt = smoothstep(0.70, 0.88, layer) * (1.0 - white) * (1.0 - pond) * 0.62 * (1.0 - outside * 0.6);

	vec3 light;
	vec3 sky = vec3(0.0);
	float sun = 0.0;
	if (outside > 0.5) {
		light = sky_color(normalize(n + vec3(0.0, 0.6, 0.0))) * 0.42;
		sun = 1.0;
	} else {
		light = through_ice(l) + vec3(0.0010, 0.0030, 0.0072) * (0.7 + 0.3 * wn.y);
	}
	// 빛 마법이 얼음 속으로 스며 번진다
	vec3 near = orb.xyz - at;
	float close = dot(near, near);
	vec3 seep = orb.w * vec3(0.62, 0.92, 1.0) * 0.42 / (1.4 + close * 0.42);
	vec3 bounce = orb.w * vec3(0.80, 0.92, 0.95) * 0.15 / (1.8 + close * 0.10);
	light += bounce;

	vec3 ice = mix(vec3(0.045, 0.235, 0.40), vec3(0.50, 0.82, 0.93), clamp(body, 0.0, 1.0)) * (0.35 + 0.95 * body);
	ice = mix(ice, vec3(0.055, 0.060, 0.058), dirt);
	vec3 snow_look = vec3(0.70, 0.78, 0.86) * (0.72 + 0.36 * grain);
	vec3 c = mix(ice, vec3(0.62, 0.78, 0.88), rime);
	c = mix(c, snow_look, white);
	float torn = 0.0;
	if (pond > 0.0) {                  // 깊은 물이 언 자리: 검푸르고 금만 희다
		vec3 dark = vec3(0.006, 0.040, 0.078) + vec3(0.30, 0.56, 0.66) * (pow(seen.r, 3.5) * 0.55 + seen.g * seen.g * 0.22);
		c = mix(c, mix(dark, snow_look, white), pond);
		vec2 deep = at.xz - wv.xz / max(wv.y, 0.30) * 0.7;
		c *= 1.0 - 0.90 * beneath(deep) * pond;
		for (int i = 0; i < 3; i++) {
			if (holes[i].z > 0.0) {
				vec2 q = at.xz - holes[i].xy;
				float d = length(q) + (value_noise(q * 1.7 + float(i) * 9.0) - 0.5) * 0.7;
				float gone = smoothstep(0.06, -0.06, d - holes[i].z);
				torn = max(torn, gone);
				c = mix(c, vec3(0.55, 0.74, 0.84), smoothstep(0.55, 0.0, abs(d - holes[i].z - 0.1)) * 0.75);
				c = mix(c, vec3(0.45, 0.68, 0.78), rays(q, holes[i].z * 2.6) * 0.6);
				c = mix(c, vec3(0.0015, 0.008, 0.014), gone);
			}
		}
	}

	// 겉에 비치는 빛: 위쪽의 갈라진 틈은 밝고 아래는 어둡다
	float fres = 0.03 + 0.72 * pow(1.0 - clamp(dot(wv, n), 0.0, 1.0), 4.5);
	vec3 r = reflect(-wv, n);
	float rough = mix(mix(0.16, 0.55, rime + dirt * 0.5), 0.95, white);
	vec3 mirror = outside > 0.5 ? sky_color(r) : through_ice(l * (0.5 + 1.9 * smoothstep(-0.1, 0.9, r.y)) + 0.01) + bounce * 0.6;
	if (pond > 0.0) {                  // 호수에는 천장의 틈이 길게 비친다
		vec3 up = vec3(at.x, LAKE_Y, at.z) + r * (15.0 / max(r.y, 0.12));
		vec2 ab = vec2(-18.0, 12.6);
		float k = clamp(dot(up.xz - vec2(-262.0, -58.0), ab) / dot(ab, ab), 0.0, 1.0);
		float o = length(up.xz - vec2(-262.0, -58.0) - ab * k) + (value_noise(up.xz * 0.6) - 0.5) * 2.0;
		mirror = mix(mirror, through_ice(3.0 * smoothstep(2.6, 0.4, o) + 0.20 * exp(-o * 0.16)), pond);
	}
	ALBEDO = c * mix(0.75, 1.0, ao) * mix(1.0, sun * 0.17, outside);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	vec3 inner = (through_ice(beyond) * (0.45 + 0.75 * body) + seep * ice * 0.75) * (1.0 - 0.72 * white) * (1.0 - 0.8 * dirt);
	EMISSION = c * light * mix(0.35, 1.0, ao) + (mirror * fres * (1.0 - rough) * mix(0.5, 1.0, ao) + inner) * (1.0 - 0.9 * torn);
	if (pond > 0.0 && burst.w > 0.0) {
		vec2 q = at.xz - burst.xy;
		EMISSION += (vec3(0.16, 0.62, 0.85) * rays(q, burst.z * (0.4 + 0.8 * burst.w)) + vec3(0.03, 0.16, 0.24) * smoothstep(burst.z, 0.0, length(q))) * burst.w * pond;
	}
	// 눈 알갱이가 빛 마법에 반짝인다
	float spark = step(0.985, hash12(floor(at.xz * 210.0) + floor(at.y * 210.0))) * white * smoothstep(5.0, 1.0, away);
	EMISSION += spark * (seep * 1.6 + light * 0.8);
}

void light() {
	float l = dot(NORMAL, LIGHT);
	// 얼음은 빛을 머금어 등진 쪽까지 부드럽게 번진다
	float soft = max(l * 0.72 + 0.28, 0.0);
	float k = LIGHT_IS_DIRECTIONAL ? outside : 1.0;
	vec3 c = LIGHT_COLOR * ATTENUATION * k;
	DIFFUSE_LIGHT += c * soft * soft / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float sharp = mix(420.0, 8.0, sqrt(ROUGHNESS));
	SPECULAR_LIGHT += c * pow(max(dot(NORMAL, h), 0.0), sharp) * (sharp + 8.0) / 25.0 * max(l, 0.0) * 0.055 * (1.0 - ROUGHNESS * 0.9) * mix(1.0, 0.12, outside);
}
