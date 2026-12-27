// 표정. 엔진의 표정 모양(blend shape)은 모양마다 점의 자리와 결을 통째로 한 벌씩 갖고 있어 메모리를 많이 쓴다.
// 그래서 움직이는 양만 그림 한 장(face_tex)에 담아 두고 여기서 더한다. 그림은 people/face_book.gd가 모형을 가져올 때 만든다.
uniform sampler2D face_tex : filter_nearest, repeat_disable;
instance uniform vec4 face_page = vec4(0.0);   // 그림에서 이 조각이 시작하는 줄, 한 쪽의 줄 수, 모양의 수, 모양마다 몇 쪽인지(1 자리, 2 자리와 결)
instance uniform vec4 face_turn = vec4(0.0, 0.0, 0.0, 1.0);   // 고개가 돌아간 만큼(쿼터니언)
instance uniform vec4 face_a = vec4(0.0);
instance uniform vec4 face_b = vec4(0.0);
instance uniform vec4 face_c = vec4(0.0);
instance uniform vec4 face_d = vec4(0.0);

// 한 점이 움직이는 양. 알파에는 그 쪽의 눈금이 들어 있다
vec3 face_read(ivec2 at) {
	vec4 t = texelFetch(face_tex, at, 0) * 255.0;
	return (t.rgb - 128.0) / 127.0 * exp2((t.a - 240.0) / 16.0);
}

vec3 face_turned(vec3 v) {
	return v + 2.0 * cross(face_turn.xyz, cross(face_turn.xyz, v) + face_turn.w * v);
}

// 표정만큼 점의 자리와 결을 옮긴다. 뼈대가 이미 움직인 뒤라 고개가 돌아간 만큼 돌려서 더한다
void face_move(int id, inout vec3 place, inout vec3 normal) {
	int count = int(face_page.z);
	if (count == 0) {
		return;
	}
	int rows = int(face_page.y);
	int pages = int(face_page.w);
	ivec2 at = ivec2(id & 1023, int(face_page.x) + (id >> 10));
	mat4 much = mat4(face_a, face_b, face_c, face_d);
	vec3 way = vec3(0.0);
	vec3 lean = vec3(0.0);
	for (int i = 0; i < count; i++) {
		float w = much[i >> 2][i & 3];
		if (w != 0.0) {
			ivec2 here = at + ivec2(0, rows * pages * i);
			way += face_read(here) * w;
			if (pages == 2) {
				lean += face_read(here + ivec2(0, rows)) * w;
			}
		}
	}
	place += face_turned(way);
	if (pages == 2) {
		normal = normalize(normal + face_turned(lean));
	}
}
