shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 인파. 뼈가 놓인 자리를 적은 그림(art/city/crowd_maker.gd)을 읽어 점을 옮긴다. 빛은 멀리 있는 주민(people/shaders/far)과 같다.
// CUSTOM0 뼈 번호, CUSTOM1 무게, UV.x 부위, UV.y 겹쳐 입은 차례(보는 사람 쪽으로 당기는 거리). INSTANCE_CUSTOM: 지금 장면, 앞 몸짓의 장면, 지금 몸짓으로 옮겨 온 정도, 사람마다 다른 수
#include "res://alley/shaders/common.gdshaderinc"

global uniform vec4 season;                    // y가 다 차면 겨울이라 모두 어깨를 덮는다
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform vec3 dyes[12];           // 옷에 곱하는 빛깔
uniform vec3 hairs[6];
uniform vec3 skins[8];
uniform int bones_used = 4;

varying float occ;
varying vec3 paint;

struct Bone {            // 3 x 4 행렬의 세 줄
	vec4 x;
	vec4 y;
	vec4 z;
};

// 한 장면과 다음 장면 사이의 자리를 much만큼 더한다
void add_pose(inout Bone at, int bone, float frame, float much) {
	int row = int(frame);
	float part = fract(frame);
	int column = bone * 3;
	at.x += mix(texelFetch(poses, ivec2(column, row), 0), texelFetch(poses, ivec2(column, row + 1), 0), part) * much;
	at.y += mix(texelFetch(poses, ivec2(column + 1, row), 0), texelFetch(poses, ivec2(column + 1, row + 1), 0), part) * much;
	at.z += mix(texelFetch(poses, ivec2(column + 2, row), 0), texelFetch(poses, ivec2(column + 2, row + 1), 0), part) * much;
}

void vertex() {
	ivec4 bone = ivec4(CUSTOM0 * 255.0 + 0.5);
	Bone at;
	at.x = vec4(0.0);
	at.y = vec4(0.0);
	at.z = vec4(0.0);
	float sum = 0.0;
	float now = smoothstep(0.0, 1.0, INSTANCE_CUSTOM.z);
	for (int i = 0; i < bones_used; i++) {
		float much = CUSTOM1[i];
		if (much < 0.02) {
			continue;
		}
		add_pose(at, bone[i], INSTANCE_CUSTOM.x, much * now);
		if (now < 0.999) {
			add_pose(at, bone[i], INSTANCE_CUSTOM.y, much * (1.0 - now));
		}
		sum += much;
	}
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(at.x, p), dot(at.y, p), dot(at.z, p)) / sum;
	vec4 n = vec4(NORMAL, 0.0);
	NORMAL = normalize(vec3(dot(at.x, n), dot(at.y, n), dot(at.z, n)));
	occ = max(COLOR.a, 0.12);
	paint = pow(COLOR.rgb, vec3(2.2));
	float who = INSTANCE_CUSTOM.w;
	int part = int(UV.x + 0.5);
	int skin = int(fract(who * 23.17) * 7.999);
	float high = VERTEX.y;
	if (part == 0) {
		paint *= skins[skin];
	} else if (part == 1) {
		paint *= hairs[skin > 5 ? 1 : int(who * 5.999)];
	} else if (part == 2 || part == 3 || part == 6) {
		paint = mix(paint, vec3(dot(paint, vec3(0.3, 0.59, 0.11))), 0.58) * dyes[int(fract(part == 2 ? who * 7.31 : part == 3 ? who * 13.77 + 0.31 : who * 3.91 + 0.57) * 11.999)];
	} else if (part == 4 || part == 7) {
		paint *= 0.72 + 0.4 * fract(who * 5.13);
	}
	if (part >= 2) {
		paint = mix(paint, vec3(0.105, 0.078, 0.052), 0.75 * fract(who * 11.3) * (1.0 - smoothstep(0.02, 0.40, high)));
	}
	if (part == 6 && season.y < 0.995 && fract(who * 17.3 + 0.2) > 0.62 || part >= 7 && fract(who * 29.1) > 0.5) {     // 두르지 않은 사람
		VERTEX = vec3(0.0, 0.5, 0.0);
	} else if (UV.y > 0.0) {
		vec3 way = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX) - VERTEX;
		VERTEX += normalize(way) * UV.y;
	}
}

void fragment() {
	vec3 n = FRONT_FACING ? normalize(NORMAL) : -normalize(NORMAL);
	NORMAL = n;
	vec3 c = calm_in_sun(paint);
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
