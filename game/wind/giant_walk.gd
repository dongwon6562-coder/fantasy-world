class_name GiantWalk
extends PersonWalk
## 거인의 걸음. 사람의 걸음을 작은 세상(크기 1/big)에서 느리게 셈한 다음, 그 자리를 큰 세상으로 옮긴다.
## 바깥에서는 여느 걸음과 똑같이 쓴다. 자리와 빠르기는 모두 큰 세상의 것을 준다.

var big := 4.0
var slow := 0.5                  ## 시간이 흐르는 빠르기. 다리가 길수록 걸음이 느리다
var stomp := 0.0                 ## 왼발을 들어 올린 정도
var stomp_ahead := 0.0
var _host: Node3D
var _others: Array[Vector3] = []
var _seen := Vector3.INF         # 지난번에 놓아둔 자리


func _init(host: Node3D, body: PersonBody, person: Dictionary, times: float, time: float) -> void:
	big = times
	slow = time
	_host = host
	var mini := Node3D.new()
	mini.name = "Mini"
	mini.top_level = true
	host.add_child(mini)
	mini.global_position = host.global_position / big
	mini.global_rotation = host.global_rotation
	super(mini, body, person)
	_bring()


func stand_at(point: Vector3, yaw: float) -> void:
	super(_host.global_position / big if _seen == Vector3.INF else point / big, yaw)
	_bring()


func go(points: Array[Vector3]) -> void:
	var small: Array[Vector3] = []
	for point in points:
		small.append(point / big)
	super(small)


func rest_of_path() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for point in _path:
		out.append(point * big)
	return out


func face(point: Vector3) -> void:
	_fetch()
	super(point / big)


func lead(point: Vector3, yaw: float, fast: float) -> void:
	super(point / big, yaw, fast / (big * slow))
	_bring()


func move(delta: float) -> void:
	_shrink()
	super(delta * slow)
	_grow_back()


func drift_along(delta: float) -> void:
	_shrink()
	super(delta * slow)
	_grow_back()


func _shrink() -> void:
	_fetch()
	speed /= big * slow
	slide /= big * slow
	_others = obstacles
	obstacles = []


func _grow_back() -> void:
	speed *= big * slow
	slide *= big * slow
	obstacles = _others
	_bring()


## 누가 밖에서 옮겼으면 그만큼 따라간다
func _fetch() -> void:
	if _seen != Vector3.INF and _host.global_position != _seen:
		_root.global_position += (_host.global_position - _seen) / big
		_seen = _host.global_position


func _bring() -> void:
	_host.global_position = _root.global_position * big
	_host.global_rotation = Vector3(0, _yaw, 0)
	_seen = _host.global_position


func place_legs(hips_turn: Vector3, delta: float) -> void:
	if stomp <= 0.0 and stomp_ahead == 0.0:
		super(hips_turn, delta)
		return
	var foot := _feet[0]
	var at: Vector3 = foot.at
	foot.lift += 0.42 * stomp
	foot.at += Vector3(sin(_yaw), 0, cos(_yaw)) * 0.34 * stomp_ahead
	super(hips_turn, delta)
	foot.lift -= 0.42 * stomp
	foot.at = at


## 몸이 크니 나무 사이를 재지 않고 그대로 넘어간다
func clear_way(wish: float) -> float:
	return wish


func _own_bodies() -> Array[RID]:
	if _bodies.is_empty():
		for node: CollisionObject3D in _host.find_children("*", "CollisionObject3D", true, false):
			_bodies.append(node.get_rid())
	return _bodies


func _ground(point: Vector3) -> float:
	var at := point * big
	var high := _root.global_position.y * big
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, high + climb * big * 0.7, at.z), Vector3(at.x, high - 8.0, at.z))
	query.exclude = _own_bodies()
	var hit := _host.get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.normal.y > 0.4:
		return hit.position.y / big
	return Wilds.height(at.x, at.z) / big if hit.is_empty() and Wilds.holds(at) else _root.global_position.y        # 먼 땅에는 아직 부딪힐 것이 없다
