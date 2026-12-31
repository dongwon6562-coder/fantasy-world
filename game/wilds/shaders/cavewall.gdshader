shader_type spatial;
render_mode unshaded;
// 물에 잠긴 동굴의 벽. 방의 물체와 같은 빛을 받지만 그림은 세 방향에서 비춘다
#define WORLD_UV
#include "res://bakery/shaders/room_surface.gdshaderinc"
