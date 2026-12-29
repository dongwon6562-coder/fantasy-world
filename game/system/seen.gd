class_name Seen
## 카메라가 그 자리를 보고 있는가. 보고 있지 않은 사람과 짐승은 드문드문 움직여 힘을 아낀다.

static var eye := Vector3.ZERO
static var _planes: Array[Plane] = []
static var _frame := -1          # 카메라가 보는 곳은 한 장에 한 번만 묻는다


## at을 가운데로 size만 한 공이 화면에 조금이라도 들어오는가. 카메라가 없으면 보이는 것으로 친다
static func is_seen(at: Vector3, size: float, node: Node) -> bool:
	var now := Engine.get_process_frames()
	if _frame != now:
		_frame = now
		var camera := node.get_tree().root.get_camera_3d()
		_planes.assign(camera.get_frustum() if camera != null else [])
		eye = camera.global_position if camera != null else at
	for plane in _planes:
		if plane.distance_to(at) > size:
			return false
	return true
