class_name PersonWalk
extends RefCounted
## 걷기. 발은 땅을 디딘 자리에 붙어 있고 몸이 그 위를 지나간다. 다리는 골반과 발 사이를 이어 계산한다.
## 몸이 멈추면 두 발을 모으고, 제자리에서 돌 때도 발을 옮겨 딛는다. 치마는 다리에 밀려 흔들린다.
## 좌표: 모델 축(x 왼손 쪽, y 위, z 얼굴 앞). owner의 원점은 두 발 사이의 땅이다.

signal arrived
signal stepped(at: Vector3)

const SIDES := ["left", "right"]
const PATIENCE := 1.8             ## 이만큼 막히면 비집고 지나간다
const PASS := 0.95                ## 사람 옆을 지날 때 띄우는 거리
const TURN_RATE := 2.6            ## 걸으면서 도는 빠르기(라디안/초)
const SLOWING := 0.75             ## 멈추기 전에 줄이는 빠르기(m/s²)
const LOOK_AHEAD := 0.55          ## 길에서 이만큼 앞을 보고 방향을 튼다
const HEEL := Vector3(0, -0.07, -0.05)
const TOE := Vector3(0.01, -0.03, 0.20)
const SKIRT := 8
const RUN := 1.25                 ## 이보다 빠르면 보폭을 넓혀 달린다
const SIT_TIME := 1.7             ## 앉거나 일어서는 데 걸리는 시간
const BUTTOCK := 0.088            ## 앉은 바닥에서 엉덩관절까지
const BACK_DEPTH := 0.125         ## 등을 대고 누웠을 때 골반의 높이

## 지금 걷는 정도. 0이면 멈춰 섰다
var pace := 0.0
## 골반을 옮긴 양
var hips := Vector3.ZERO
var speed := 1.0
## 비켜 갈 사람들의 자리
var obstacles: Array[Vector3] = []
## 플레이어의 자리. 주민끼리는 비집고 지나가도 플레이어는 밀고 가지 않는다
var player_at := Vector3.INF
## 몸놀림의 재빠름. 사람은 1, 고블린은 더 크다
var quick := 1.0
## 길 끝에서 멈추는 솜씨. 클수록 늦게까지 달리다가 선다
var brake := 1.0
## 발을 디딜 땅을 이만큼 위에서부터 찾는다. 비탈을 빨리 오르는 사람은 높아야 땅속으로 빠지지 않는다
var climb := 0.55
## 보는 쪽은 그대로 두고 옆이나 뒤로 옮기는 빠르기(세상 좌표, m/s). 스스로 잦아든다
var slide := Vector3.ZERO
## 무릎을 굽혀 몸을 낮춘 만큼(m)
var low := 0.0

## 앉은 정도. 0이면 서 있고 1이면 다 앉았다
var sitting := 0.0
## 참이면 스스로 길을 가지 않고 lead가 정하는 대로 옮긴다(큰 도시의 인파)
var led := false
## 이끌려 갈 때 나아가는 쪽. 비어 있으면 얼굴이 향한 쪽이다. 춤출 때는 옆을 보며 돈다
var side_way := Vector3.ZERO

var _seat := {}                    # 앉은 자리: at, yaw, height 바닥에서 앉는 판까지, from과 from_yaw 앉기 전에 서 있던 곳, floor 바닥의 높이
var _down := false                 # 앉으려는 중이거나 앉아 있다
var _root: Node3D
var _body: PersonBody
var _path: Array[Vector3] = []
var _velocity := 0.0
var _yaw := 0.0
var _facing := NAN                 # 멈춰 서서 볼 방향
var _feet: Array[Dictionary] = []
var _last := 0                     # 마지막에 내디딘 발
var _spread := 0.0                 # 왼발이 앞서면 +, 1이면 한 걸음
var _drop := 0.0
var _legs: Array[Dictionary] = []
var _hips_rest := Vector3.ZERO
var _skirt: Array[Vector2] = []    # 치마 조각마다 [벌어진 각도, 속도]
var _skirt_center := Vector3.ZERO
var _hems := false                 # 치마가 무릎에서 한 번 더 접히는가
var _width := 0.08
var _passing := 0.0                # 비켜 가는 쪽
var _waiting := 0.0                # 앞이 막혀 기다린 시간
var _squeezing := 0.0              # 마주 서서 못 갈 때, 이만큼은 어깨를 스치며 지나간다
var _cloth: Array = []             # 치마를 미는 곳. PersonPoses의 cloth
var _basket := false
var _lying := 0.0                  # 쓰러진 정도
var _tilt := Quaternion.IDENTITY   # 쓰러지며 골반이 기운 만큼
var _bodies: Array[RID] = []
var _slope := 0.0                  # 누운 땅의 기울기
var _small := 1.0                  # 어른에 견준 몸집


func _init(root: Node3D, body: PersonBody, person: Dictionary) -> void:
	_width = person.stance
	_cloth = person.cloth
	_basket = person.basket
	_small = person.get("small", 1.0)
	_root = root
	_body = body
	_hips_rest = _at("hips")
	for side: String in SIDES:
		var hip := _at(side + "_leg")
		var knee := _at(side + "_knee")
		var ankle := _at(side + "_foot")
		_legs.append({
			hip = hip, thigh = hip.distance_to(knee), shin = knee.distance_to(ankle), height = ankle.y,
			thigh_rest = _frame(knee - hip, Vector3.BACK), shin_rest = _frame(ankle - knee, Vector3.BACK),
			ball = _at(side + "_toe_base") - ankle, ankle = ankle,
		})
		_feet.append({at = Vector3.ZERO, yaw = 0.0, pitch = 0.0, lift = 0.0, from = Vector3.ZERO, to = Vector3.ZERO, from_yaw = 0.0, time = -1.0, length = 0.4})
	if _body.skeleton.find_bone("skirt_0") >= 0:
		for i in SKIRT:
			_skirt.append(Vector2.ZERO)
			_skirt_center += _at("skirt_%d" % i) / SKIRT
	_hems = _body.skeleton.find_bone("hem_0") >= 0
	stand_at(root.global_position, root.global_rotation.y)


func _at(bone: String) -> Vector3:
	return _body.skeleton.get_bone_global_rest(_body.skeleton.find_bone(bone)).origin


## 그 자리에 바로 세운다
func stand_at(point: Vector3, yaw: float) -> void:
	sitting = 0.0
	_down = false
	_seat = {}
	_root.global_position = point   # 땅은 지금 서 있는 높이에서 찾는다
	_root.global_position.y = _ground(point)
	_yaw = yaw
	_root.global_rotation = Vector3(0, yaw, 0)
	_path.clear()
	_velocity = 0.0
	_facing = NAN
	for i in 2:
		_feet[i].at = _ideal(i, Vector3.ZERO)
		_feet[i].yaw = yaw
		_feet[i].time = -1.0
		_feet[i].lift = 0.0
		_feet[i].pitch = 0.0


## 점들을 차례로 지나 걸어간다
func go(points: Array[Vector3]) -> void:
	_path = points.duplicate()
	_facing = NAN
	_down = false


func stop() -> void:
	_path.clear()


## 바깥에서 정한 자리와 빠르기를 따라간다. 발은 스스로 딛는다
func lead(point: Vector3, yaw: float, fast: float) -> void:
	_root.global_position = point
	_root.global_rotation = Vector3(0, yaw, 0)
	_yaw = yaw
	_velocity = fast


## 걷던 중간에서 이어 걷는다. phase는 왼발을 뗀 때부터 다시 뗄 때까지를 0~1로 잰 것, step은 한 걸음의 길이
func join_stride(phase: float, fast: float, step: float) -> void:
	var swing := 0 if phase < 0.5 else 1
	var part := fmod(phase * 2.0, 1.0)
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw))
	_velocity = fast
	pace = clampf(fast / 0.9, 0.0, 1.0)
	_last = swing
	var planted := _feet[1 - swing]
	planted.at = _ideal(1 - swing, ahead * (0.5 - part) * step)
	planted.time = -1.0
	var foot := _feet[swing]
	foot.from = _ideal(swing, ahead * (-0.5 - part) * step)
	foot.to = _ideal(swing, ahead * (0.5 + 1.0 - part) * step * 0.9)
	foot.from_yaw = _yaw
	foot.from_pitch = 30.0
	foot.length = clampf(step / maxf(fast, 0.1) * 0.80, 0.34, 0.62)
	foot.time = part / 0.8 * foot.length if part < 0.8 else -1.0
	foot.at = foot.to
	foot.yaw = _yaw


## 그 자리에 앉는다. at은 엉덩이가 놓일 곳(세상 좌표), height는 바닥에서 앉는 판까지, step은 발을 얹는 걸상의 높이, lean은 윗몸을 앞으로 숙이는 각도. 다시 걸으면 저절로 일어선다
func sit(at: Vector3, yaw: float, height: float, at_once := false, lean := -2.0, step := 0.0) -> void:
	var here := _root.global_position
	_seat = {at = at, yaw = yaw, height = height, lean = lean, from = here, from_yaw = _yaw, floor = _ground(here), step = step}
	_path.clear()
	_velocity = 0.0
	_facing = NAN
	_down = true
	if at_once:
		sitting = 1.0
		_settle_down(0.0)
		for i in 2:
			_feet[i].at = _ideal(i, Vector3.ZERO)
			_feet[i].yaw = _yaw
			_feet[i].time = -1.0


## 일어선다
func get_up() -> void:
	_down = false


func is_seated() -> bool:
	return not _seat.is_empty()


## 자리 앞까지 비켜서서 돌아선 다음 엉덩이를 내린다
func _settle_down(delta: float) -> void:
	sitting = move_toward(sitting, float(_down and not _body.fallen), delta / SIT_TIME * (4.0 if _body.fallen else 1.0))
	var slide_in := smoothstep(0.0, 0.62, sitting)
	var here: Vector3 = _seat.from.lerp(_seat.at, slide_in)
	here.y = _seat.floor
	_yaw = lerp_angle(_seat.from_yaw, _seat.yaw, smoothstep(0.0, 0.5, sitting))
	_root.global_position = here
	_root.global_rotation = Vector3(0, _yaw, 0)
	if sitting <= 0.0 and not _down:
		_seat = {}


## 엉덩이를 내린 정도. 다 비켜선 다음부터 내려간다
func _lowered() -> float:
	return smoothstep(0.38, 1.0, sitting)


## 아직 걷지 않은 길
func rest_of_path() -> Array[Vector3]:
	return _path.duplicate()


func is_going() -> bool:
	return not _path.is_empty()


## 멈춰 서 있을 때 그쪽으로 몸을 돌린다
func face(point: Vector3) -> void:
	_facing = atan2(point.x - _root.global_position.x, point.z - _root.global_position.z)


func heading() -> float:
	return _yaw


## 몸을 옮기고 발 디딜 자리를 정한다. 골반과 팔의 흔들림도 더한다
func move(delta: float) -> void:
	if is_seated():
		_settle_down(delta)
	elif not led:
		_travel(delta)
	pace = lerpf(pace, clampf(_velocity / 0.9, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	_step(delta)
	_sway(delta)


func _travel(delta: float) -> void:
	var here := _root.global_position
	var wish := 0.0
	var turn := 0.0
	_squeezing = maxf(_squeezing - delta, 0.0)
	if not _path.is_empty():
		var left := _flat(_path[0] - here)
		while _path.size() > 1 and (left.length() < LOOK_AHEAD or _is_taken(_path[0], left.length())):
			_path.pop_front()
			left = _flat(_path[0] - here)
		var rest := left.length()
		for i in _path.size() - 1:
			rest += _flat(_path[i + 1] - _path[i]).length()
		left = _dodge(left)
		var off := angle_difference(_yaw, atan2(left.x, left.z))
		if _path.size() == 1 and (rest < 0.10 or (rest < 0.45 and absf(off) > 1.2) or (rest < 1.7 and _waiting > 1.2)):
			_waiting = 0.0
			_path.clear()
			arrived.emit()
		else:
			turn = clampf(off * 3.2, -TURN_RATE, TURN_RATE) * quick
			# 많이 틀어야 하면 느리게 돌아 나간다
			wish = minf(speed * (1.0 - 0.42 * _body.hurt), sqrt(2.0 * SLOWING * brake * maxf(rest - 0.05, 0.0)) + 0.12) * clampf(1.15 - absf(off) * 0.75, 0.12, 1.0)
			if _is_blocked():
				wish = 0.0
				_waiting += delta
				if _waiting > PATIENCE:
					_waiting = 0.0
					_squeezing = 1.6
			else:
				_waiting = 0.0
	elif not is_nan(_facing):
		turn = clampf(angle_difference(_yaw, _facing) * 2.6, -1.9, 1.9) * quick
	_velocity = move_toward(_velocity, wish, delta * (1.1 if wish > _velocity else 1.6) * quick * quick)
	_yaw += turn * delta
	here += (Vector3(sin(_yaw), 0, cos(_yaw)) * _velocity + slide) * delta
	slide *= exp(-5.0 * delta)
	var floor_y: float = (_feet[0].at.y + _feet[1].at.y) / 2.0
	here.y = lerpf(here.y, floor_y, 1.0 - exp(-7.0 * delta))
	_root.global_position = here
	_root.global_rotation = Vector3(0, _yaw, 0)


## 앞에 사람이 있으면 그 옆을 지나는 쪽으로 튼다. 한번 고른 쪽은 지나갈 때까지 바꾸지 않는다
func _dodge(way: Vector3) -> Vector3:
	var here := _root.global_position
	var ahead := way.normalized()
	var side := Vector3(ahead.z, 0, -ahead.x)
	for point in obstacles:
		var gap := _flat(point - here)
		var front := gap.dot(ahead)
		if front < 0.0 or front > way.length() + 0.4 or absf(gap.dot(side)) > 0.75:
			continue
		if _passing == 0.0:
			var beside := gap.dot(side)
			if SquareRoute.knows(here):    # 넓은 곳에서는 저마다 오른쪽으로 비킨다. 그래야 마주 오는 둘이 같은 쪽으로 가지 않는다
				_passing = 1.0 if beside < -0.12 else -1.0
			else:
				var room := func(sign_: float) -> float:
					var spot := point + side * sign_ * PASS
					return absf(spot.x - PersonRoute.center(spot.z)) + _flat(spot - here).length() * 0.5
				_passing = 1.0 if room.call(1.0) < room.call(-1.0) else -1.0
		return gap + side * _passing * PASS
	_passing = 0.0
	return way


## 지나갈 자리에 누가 서 있으면 그 자리는 건너뛴다
func _is_taken(point: Vector3, away: float) -> bool:
	return away < 1.8 and obstacles.any(func(other: Vector3) -> bool: return _flat(other - point).length() < 0.8)


## 바로 앞에 사람이 서 있으면 기다린다
func _is_blocked() -> bool:
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw))
	return obstacles.any(func(point: Vector3) -> bool:
		return (_squeezing <= 0.0 or point == player_at) and _flat(point - _root.global_position - ahead * 0.38).length() < 0.40)


## 멀리 있어 보이지 않는 동안에는 자리만 옮긴다
func drift_along(delta: float) -> void:
	if is_seated():
		_settle_down(delta)
		return
	_travel(delta)
	var here := _root.global_position
	here.y = _ground(here)
	_root.global_position = here
	pace = 0.0
	for i in 2:
		_feet[i].at = _ideal(i, Vector3.ZERO)
		_feet[i].yaw = _yaw
		_feet[i].time = -1.0


## 빠르기에 맞는 한 걸음의 길이
func _stride() -> float:
	return (lerpf(0.24, 0.60, clampf(_velocity / 1.05, 0.0, 1.15)) + maxf(_velocity - RUN, 0.0) * 0.38) * _small


## 쓰러질 때 골반이 지나는 자리. 무릎이 꺾여 주저앉았다가 뒤로 눕는다
func lay_hips(standing: Vector3, lying: float) -> Vector3:
	_lying = lying
	var sink := smoothstep(0.0, 0.62, lying)
	var back := smoothstep(0.22, 1.0, lying)
	var flat := smoothstep(0.30, 1.0, lying)
	if _skirt:   # 치마를 입은 사람은 발꿈치를 축으로 곧게 넘어간다
		var over := smoothstep(0.08, 1.0, lying) ** 1.5
		var angle := (PI / 2.0 + _slope) * over
		_tilt = Quaternion(Vector3.RIGHT, -angle)
		return Vector3(standing.x * (1.0 - over), maxf(standing.y * cos(angle), 0.0) + BACK_DEPTH * over - 0.10 * sin(PI * over), standing.z * (1.0 - over) - sin(angle) * (standing.y - 0.06))
	_tilt = Quaternion(Vector3.RIGHT, -(PI / 2.0 + _slope) * flat)
	return Vector3(standing.x * (1.0 - flat), lerpf(standing.y, BACK_DEPTH * _small, sink * 0.62 + flat * 0.38), lerpf(standing.z, -0.62 * _small, back)) + Vector3(0, sin(_slope) * -0.62 * _small * flat, 0)


## 누울 쪽을 정한다. 뒤로 몸길이만큼 빈 쪽 가운데 바라는 쪽에 가장 가까운 데로 돌아선다
func clear_way(wish: float) -> float:
	var space := _root.get_world_3d().direct_space_state
	var mine := _own_bodies()
	var best := wish
	var least := INF
	for i in 16:
		var yaw := wish + TAU * i / 16.0
		var way := -Vector3(sin(yaw), 0, cos(yaw))
		var room := 2.1
		for side: float in [-0.28, 0.28]:
			var from := _root.global_position + Vector3(way.z, 0, -way.x) * side + Vector3.UP * 0.35
			var query := PhysicsRayQueryParameters3D.create(from, from + way * 2.1)
			query.exclude = mine
			var hit := space.intersect_ray(query)
			if hit:
				room = minf(room, from.distance_to(hit.position))
		var cost := absf(angle_difference(wish, yaw)) + maxf(1.95 - room, 0.0) * 6.0
		if cost < least:
			least = cost
			best = yaw
	return best


## 그쪽을 등지고 눕는다. 땅이 기울었으면 몸도 그만큼 기운다
func fall_toward(yaw: float) -> void:
	_path.clear()
	_velocity = 0.0
	_facing = yaw
	var way := -Vector3(sin(yaw), 0, cos(yaw))
	var here := _root.global_position
	_slope = clampf(atan2(_ground(here + way * 1.45) - _ground(here + way * 0.35), 1.1), -0.25, 0.25)


func rise() -> void:
	_facing = NAN


func _step(delta: float) -> void:
	var ahead := side_way if side_way != Vector3.ZERO else Vector3(sin(_yaw), 0, cos(_yaw))
	var stride := _stride()
	var moving := _velocity > 0.06
	for i in 2:
		var foot := _feet[i]
		if foot.time >= 0.0:
			foot.time += delta
			var part := clampf(foot.time / foot.length, 0.0, 1.0)
			if part < 0.75:   # 내려놓기 직전까지는 디딜 곳을 고칠 수 있다
				var left: float = foot.length - foot.time
				var goal := _ideal(i, ahead * (_velocity * left + (stride * 0.60 if moving else 0.0)))
				foot.to = goal if part < 0.05 else foot.to.lerp(goal, 1.0 - exp(-14.0 * delta))
			var ease := part * part * (3.0 - 2.0 * part)
			foot.at = foot.from.lerp(foot.to, ease)
			foot.yaw = lerp_angle(foot.from_yaw, _yaw, ease)
			foot.lift = sin(PI * pow(part, 0.85)) * lerpf(0.030, 0.052, pace)
			# 뒤꿈치부터 들고, 뒤꿈치부터 닿는다
			foot.pitch = lerpf(foot.from_pitch, -13.0 * pace, smoothstep(0.1, 0.85, part))
			if part >= 1.0:
				foot.time = -1.0
				foot.lift = 0.0
				foot.at = foot.to
				stepped.emit(foot.at)
		else:
			var behind := _flat(foot.at - _root.global_position).dot(ahead)
			var heel_up := smoothstep(-0.06, -0.62, behind / maxf(stride, 0.1)) * 34.0 * pace if moving else 0.0
			foot.pitch = lerpf(foot.pitch, heel_up, 1.0 - exp(-18.0 * delta))
	# 다음 발. 한 발은 늘 땅에 있다
	if _feet[0].time < 0.0 and _feet[1].time < 0.0:
		var next := -1
		if moving:
			var back: Array[float] = []
			for foot in _feet:
				back.append(_flat(foot.at - _root.global_position).dot(ahead))
			var late := 0 if back[0] < back[1] - 0.02 else 1 if back[1] < back[0] - 0.02 else 1 - _last
			if back[late] < -stride * 0.58:
				next = late
		else:
			var worst := 0.0
			for i in 2:
				var miss := _flat(_ideal(i, Vector3.ZERO) - _feet[i].at).length() + absf(angle_difference(_feet[i].yaw, _yaw)) * 0.18
				if miss > 0.065 and miss > worst:
					worst = miss
					next = i
		if next >= 0:
			var foot := _feet[next]
			foot.from = foot.at
			foot.to = foot.at
			foot.from_yaw = foot.yaw
			foot.from_pitch = foot.pitch
			foot.time = 0.0
			foot.length = clampf(stride / maxf(_velocity, 0.1) * 0.80, (0.34 if _velocity < RUN else 0.24) * _small, 0.62) if moving else 0.42 / quick
			_last = next


## 발이 있어야 할 자리
func _ideal(i: int, offset: Vector3) -> Vector3:
	var sat := _lowered()
	var side := Vector3(cos(_yaw), 0, -sin(_yaw)) * (_width + (0.015 if _skirt else 0.055) * sat) * (1.0 if i == 0 else -1.0)
	var point := _root.global_position + side + offset
	if is_seated():
		var leg := _legs[i]
		point += Vector3(sin(_yaw), 0, cos(_yaw)) * (leg.thigh - 0.03 + (0.05 if i == 0 else -0.04) * _small) * sat
		point.y = _seat.floor + _seat.step * sat
		return point
	point.y = _ground(point)
	return point


## 제 몸의 충돌체. 땅을 찾을 때 뺀다
func _own_bodies() -> Array[RID]:
	if _bodies.is_empty():
		for node: CollisionObject3D in _root.find_children("*", "CollisionObject3D", true, false):
			_bodies.append(node.get_rid())
	return _bodies


func _ground(point: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(point.x, _root.global_position.y + climb, point.z), Vector3(point.x, _root.global_position.y - 4.0, point.z))
	query.exclude = _own_bodies()
	var hit := _root.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit and hit.normal.y > 0.5 else _root.global_position.y


func _sway(delta: float) -> void:
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw))
	var gap := _flat(_feet[0].at - _feet[1].at).dot(ahead)
	_spread = lerpf(_spread, clampf(gap / 0.60, -1.2, 1.2), 1.0 - exp(-22.0 * delta))
	# 두 발이 벌어질수록 골반이 내려가고, 딛고 있는 발 쪽으로 옮겨 간다
	var weight := 0.0
	for i in 2:
		if _feet[i].time >= 0.0:
			weight = (-1.0 if i == 0 else 1.0) * sin(PI * clampf(_feet[i].time / _feet[i].length, 0.0, 1.0))
	_drop = lerpf(_drop, 0.010 * pace + gap * gap * 0.11, 1.0 - exp(-16.0 * delta))
	hips.x = lerpf(hips.x, weight * lerpf(0.030, 0.017, pace), 1.0 - exp(-9.0 * delta))
	hips.y = -_drop - low
	hips.z = 0.012 * pace
	if sitting > 0.0:
		var sat := _lowered()
		hips.y -= (_legs[0].hip.y - _seat.height - BUTTOCK * _small) * sat
		var bow := sin(PI * smoothstep(0.30, 1.0, sitting))      # 앉고 일어설 때는 윗몸을 앞으로 숙인다
		_body.add("spine_1", Vector3(15.0 * bow + _seat.get("lean", 0.0) * sat, 0, 0))
		_body.add("spine_2", Vector3(11.0 * bow + (2.0 + _seat.get("lean", 0.0) * 0.6) * sat, 0, 0))
		_body.add("neck", Vector3(-14.0 * bow - _seat.get("lean", 0.0) * sat, 0, 0))
		hips.z -= 0.05 * bow
	if _body.hurt > 0.01:   # 다친 다리로 디딜 때 몸이 꺼진다
		hips.y -= _body.hurt * (0.035 * pace * maxf(sin(PI * clampf(_feet[0].time / _feet[0].length, 0.0, 1.0)), 0.0) + 0.02)
	var run := clampf((_velocity - RUN) / 1.0, 0.0, 1.0)
	if run > 0.0:   # 달릴 때는 몸을 숙이고 팔꿈치를 굽힌다
		_body.add("spine_1", Vector3(7.0 * run, 0, 0))
		_body.add("neck", Vector3(-6.0 * run, 0, 0))
		_body.add("right_elbow", Vector3(-55.0 * run, 0, 0))
		if not _basket:
			_body.add("left_elbow", Vector3(-55.0 * run, 0, 0))
	_body.add("hips", Vector3(1.5 * pace, -_spread * 5.0, -hips.x * 110.0))
	_body.add("spine_1", Vector3(1.0 * pace, _spread * 3.0, hips.x * 70.0))
	_body.add("spine_3", Vector3(0, _spread * 6.0, hips.x * 40.0))
	_body.add("neck", Vector3(-1.5 * pace, -_spread * 2.5, 0))
	_body.add("head", Vector3(-1.0 * pace, -_spread * 1.5, 0))
	_body.add("right_arm", Vector3(-_spread * 15.0, 0, 0))
	_body.add("right_elbow", Vector3(-7.0 * pace - _spread * 7.0, 0, 0))
	# 왼팔에 건 바구니는 조금만 흔들린다
	_body.add("left_arm", Vector3(_spread * (2.5 if _basket else 15.0), 0, hips.x * 60.0))
	_body.add("left_elbow", Vector3(0 if _basket else -7.0 * pace + _spread * 7.0, 0, 0))


## 골반이 정해진 뒤, 다리를 발에 맞춘다
func place_legs(hips_turn: Vector3, delta: float) -> void:
	var angle := deg_to_rad(hips_turn.length())
	var tilt := Quaternion.IDENTITY if angle < 1e-5 else Quaternion(hips_turn.normalized(), angle)
	if _body.is_lying():
		tilt = _tilt * tilt
		_body.spin("hips", tilt)
	else:
		_lying = 0.0
	var flat := smoothstep(0.25, 0.95, _lying)
	var pelvis := _body.skeleton.get_bone_pose_position(_body.skeleton.find_bone("hips"))
	var inward := _root.global_transform.affine_inverse()
	var places := {thigh = [], knee = [], ankle = [], toe = []}
	for i in 2:
		var leg := _legs[i]
		var foot := _feet[i]
		var twist := Quaternion(Vector3.UP, angle_difference(_yaw, foot.yaw))
		var roll := Quaternion(Vector3.RIGHT, deg_to_rad(foot.pitch))
		var pivot: Vector3 = leg.ball if foot.pitch > 0.0 else HEEL
		var ankle: Vector3 = inward * foot.at + Vector3(0, leg.height + foot.lift, 0) + twist * (pivot - roll * pivot)
		var hip: Vector3 = pelvis + tilt * (leg.hip - _hips_rest)
		var way := ankle - hip
		var reach: float = minf(way.length(), (leg.thigh + leg.shin) * 0.9995)
		var line := way.normalized()
		var bend: float = clampf((leg.thigh * leg.thigh + reach * reach - leg.shin * leg.shin) / (2.0 * leg.thigh * reach), -1.0, 1.0)
		var front := Vector3.BACK.rotated(Vector3.UP, angle_difference(_yaw, foot.yaw) * 0.5)
		var pole := (front - line * front.dot(line)).normalized()
		var knee: Vector3 = hip + (line * bend + pole * sqrt(1.0 - bend * bend)) * leg.thigh
		var thigh: Quaternion = (_frame(knee - hip, front) * leg.thigh_rest.inverse()).get_rotation_quaternion()
		var shin: Quaternion = (_frame(ankle - knee, front) * leg.shin_rest.inverse()).get_rotation_quaternion()
		var turns: Array[Quaternion] = [tilt.inverse() * thigh, thigh.inverse() * shin, shin.inverse() * (twist * roll)]
		if flat > 0.0:   # 누우면 땅을 딛지 않는다. 한쪽 무릎은 굽힌 채 다리가 풀린다
			var out := 1.0 if i == 0 else -1.0
			var knee_up := 0.62 if i == 0 else 0.10
			if _skirt:
				out *= 0.15
				knee_up = 0.16 if i == 0 else 0.04
			var limp: Array[Quaternion] = [Quaternion(Vector3.BACK, 0.10 * out) * Quaternion(Vector3.UP, 0.30 * out) * Quaternion(Vector3.RIGHT, -knee_up * 0.62), Quaternion(Vector3.RIGHT, knee_up * 1.12), Quaternion(Vector3.UP, 0.18 * out) * Quaternion(Vector3.RIGHT, 0.45 - knee_up * 0.3)]
			for part in 3:
				turns[part] = turns[part].slerp(limp[part], flat)
			var thigh_way := tilt * turns[0]
			knee = hip + thigh_way * (leg.thigh_rest * Vector3.DOWN) * leg.thigh
			ankle = knee + thigh_way * turns[1] * (leg.shin_rest * Vector3.DOWN) * leg.shin
		_body.spin(SIDES[i] + "_leg", turns[0])
		_body.spin(SIDES[i] + "_knee", turns[1])
		_body.spin(SIDES[i] + "_foot", turns[2])
		_body.spin(SIDES[i] + "_toe_base", Quaternion(Vector3.RIGHT, deg_to_rad(-maxf(foot.pitch, 0.0) * 0.8)))
		places.thigh.append(hip.lerp(knee, 0.55))
		places.knee.append(knee)
		places.ankle.append(ankle)
		places.toe.append(ankle + twist * (roll * TOE))
	if _skirt:
		if flat > 0.0:   # 치마가 밀리는 정도는 골반을 기준으로 잰다
			for kind: String in places:
				for i in places[kind].size():
					places[kind][i] = places[kind][i].lerp(_hips_rest + tilt.inverse() * (places[kind][i] - pelvis), flat)
			pelvis = pelvis.lerp(_hips_rest, flat)
		_hang_skirt(places, pelvis - _hips_rest, delta)


## 치마는 여덟 조각이 저마다 다리에 밀려 벌어졌다가 제자리로 돌아온다
func _hang_skirt(places: Dictionary, moved: Vector3, delta: float) -> void:
	var center := _skirt_center + moved
	for i in SKIRT:
		var around := TAU * i / SKIRT
		var out := Vector3(sin(around), 0, cos(around))
		var push := -0.6
		for kind: Array in _cloth:
			for place: Vector3 in places[kind[0]]:
				var from_center := place - center
				# 다리가 이 조각 쪽에 있을 때만 민다
				var aim: float = _flat(from_center).dot(out) + kind[1] * clampf(0.5 + _flat(from_center).normalized().dot(out) * 0.7, 0.0, 1.0)
				push = maxf(push, atan2(aim - kind[2], -from_center.y))
		# 앞으로 나아가면 앞자락은 눌리고 뒷자락은 끌린다
		var goal := maxf(push, -0.05 * pace) - out.z * 0.035 * _velocity
		if push <= 0.0:
			goal = clampf(goal, -0.06, 0.06)
		var state := _skirt[i]
		state.y += ((goal - state.x) * 95.0 - state.y * 11.0) * delta
		state.x = clampf(state.x + state.y * delta, -0.10, lerpf(0.75, 1.50, _lowered()))
		if state.x < push:   # 다리가 천을 뚫고 나가지 않게
			state.x = lerpf(state.x, push, 0.6)
		if _lying > 0.0 and out.z < 0.0:   # 등 밑의 자락은 땅에 눌린다
			state.x = lerpf(state.x, minf(state.x, 0.02), _lying)
		if _lying > 0.0:
			state.x = minf(state.x, lerpf(0.75, 0.14, smoothstep(0.0, 0.4, _lying)))
		_skirt[i] = state
		if _hems:       # 앉으면 허벅지를 덮은 치마가 무릎에서 꺾여 내려온다
			_body.spin("hem_%d" % i, Quaternion(Vector3(-out.z, 0, out.x), -maxf(state.x - 0.12, 0.0) * 0.92 * _lowered()))
		_body.spin("skirt_%d" % i, Quaternion(Vector3(-out.z, 0, out.x), state.x))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


## 아래로 뻗은 뼈의 방향과 앞쪽으로 만든 축
static func _frame(down: Vector3, front: Vector3) -> Basis:
	var y := -down.normalized()
	var x := y.cross(front).normalized()
	return Basis(x, y, x.cross(y))
