shader_type spatial;
render_mode unshaded, cull_disabled;
// 내 방에서 옮길 수 있는 물건. 구운 그림 대신 방 안 곳곳에서 재 둔 빛을 받는다.
#define LOOSE
#include "res://inn/shaders/room.gdshaderinc"
