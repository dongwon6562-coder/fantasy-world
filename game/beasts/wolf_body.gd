class_name WolfBody
extends Node3D
## 늑대의 몸짓. 빠르기에 따라 걷기, 속보, 달리기를 이어 붙이고, 디딘 발은 땅에 붙어 있게 다리를 계산한다.
## 좌표: 모델 축(x 늑대의 왼쪽, y 위, z 머리 쪽). 원점은 네 발 가운데의 땅이다.

signal stepped(at: Vector3)

## 걸음새: 빠르기, 한 바퀴 걸리는 시간, 땅을 디디는 비율, 발이 뜨는 높이, 다리마다 디디는 차례(왼뒤 왼앞 오른뒤 오른앞)
const GAITS := [
	{speed = 0.0, time = 1.25, duty = 0.70, lift = 0.05, order = [0.0, 0.25, 0.5, 0.75], bound = 0.0},
	{speed = 1.1, time = 0.98, duty = 0.63, lift = 0.07, order = [0.0, 0.25, 0.5, 0.75], bound = 0.0},
	{speed = 2.8, time = 0.56, duty = 0.44, lift = 0.10, order = [0.0, 0.5, 0.5, 1.0], bound = 0.15},
	{speed = 7.5, time = 0.42, duty = 0.27, lift = 0.14, order = [0.0, 0.52, 0.12, 0.64], bound = 1.0},
]
const LEGS := ["l", "l", "r", "r"]
const TAIL := 5
const LIDS := 0.02               ## 입을 다물 때 턱을 올리는 각도

var size := 1.14                 ## 어깨 높이 약 90cm의 큰 늑대
var speed := 0.0                 ## 앞으로 나아가는 빠르기(m/s)
var turn := 0.0                  ## 도는 빠르기(라디안/초)
var stalk := 0.0                 ## 몸을 낮추고 노려보는 정도
var growl := 0.0                 ## 이를 드러내고 으르렁거리는 정도
var howl := 0.0                  ## 고개를 들고 우는 정도
var bite := 0.0                  ## 달려들어 무는 정도
var shine := 0.0                 ## 어둠에서 눈이 빛나는 정도
var gaze := Vector2.ZERO         ## 머리를 돌리는 각도(왼쪽 +, 위 +)

var skeleton: Skeleton3D
var _eye: ShaderMaterial
var _frame: Basis                # 모든 뼈가 함께 쓰는 축
var _bones := {}
var _parent := {}
var _rest := {}
var _spin := {}                  # 이번 장면에서 뼈마다의 회전(모델 축)
var _at := {}                    # 이번 장면에서 뼈마다의 자리
var _phase := 0.0
var _going := 0.0                # 걷는 정도. 멈추면 발을 모은다
var _time := 0.0
var _bound := 0.0                 # 두 발씩 모아 뛰는 정도
var _glints: Array[MeshInstance3D] = []   # 멀리서도 보이는 눈빛
var _eyes: Array[Vector3] = []
var _down := [true, true, true, true]


func _ready() -> void:
	var model := _model()
	model.scale = Vector3.ONE * size
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_frame = skeleton.get_bone_global_rest(0).basis.orthonormalized()
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		_bones[bone] = i
		_rest[bone] = skeleton.get_bone_global_rest(i).origin
		var up := skeleton.get_bone_parent(i)
		_parent[bone] = skeleton.get_bone_name(up) if up >= 0 else ""
	_finish_model(model)


func _model() -> Node3D:
	var model: Node3D = load("res://beasts/models/wolf.glb").instantiate()
	WolfLook.dress(model)
	_eye = WolfLook.material("eye")
	return model


func _finish_model(model: Node3D) -> void:
	_add_glints(model)


func _process(delta: float) -> void:
	move(delta)


## 두 눈의 자리에 번지는 빛을 단다
func _add_glints(model: Node3D) -> void:
	var box: AABB = model.find_child("eye", true, false).mesh.get_aabb()
	for side: float in [-1.0, 1.0]:
		var glint := MeshInstance3D.new()
		glint.mesh = Speck.mesh(0.06)
		glint.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glint.mesh.material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glint.mesh.material.billboard_keep_scale = true
		glint.mesh.material.no_depth_test = false
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(glint)
		_glints.append(glint)
		_eyes.append(Vector3(side * box.size.x * 0.44, box.get_center().y, box.end.z + 0.012))


## 이쪽을 볼 때만 번쩍인다
func _glow() -> void:
	_eye.set_shader_parameter("shine", shine)
	var camera := get_viewport().get_camera_3d()
	for i in 2:
		_glints[i].visible = shine > 0.05 and camera != null
		if not _glints[i].visible:
			continue
		var at: Vector3 = _at.head + _spin.head * (_eyes[i] - _rest.head)
		_glints[i].position = at
		var way := (camera.global_position - _glints[i].global_position)
		var facing := maxf((global_basis * (_spin.head * Vector3(0, -0.1, 1))).normalized().dot(way.normalized()), 0.0)
		var far := smoothstep(2.0, 9.0, way.length())
		_glints[i].scale = Vector3.ONE * lerpf(0.6, 1.1, far)
		_glints[i].mesh.material.albedo_color = Color(1.0, 0.88, 0.42) * (shine * pow(facing, 5.0) * lerpf(0.10, 0.75, far))


func move(delta: float) -> void:
	_time += delta
	_going = move_toward(_going, 1.0 if speed > 0.08 else 0.0, delta * 3.5)
	var gait := _gait()
	if _going > 0.0:
		_phase = fposmod(_phase + delta / gait.time, 1.0)
	_pose(gait)


## 그 자세의 한순간을 만든다. 사진을 찍어 살펴볼 때 쓴다
func study(kind: String, time: float) -> void:
	set_process(false)
	speed = {walk = 1.1, trot = 2.8, run = 7.5, stalk = 0.7}.get(kind, 0.0)
	stalk = 1.0 if kind in ["stalk", "growl", "bite"] else 0.0
	growl = 1.0 if kind in ["growl", "bite"] else 0.0
	bite = time if kind == "bite" else 0.0
	howl = 1.0 if kind == "howl" else 0.0
	_time = time
	_phase = fposmod(time, 1.0)
	_going = 1.0 if speed > 0.0 else 0.0
	_pose(_gait())


func _gait() -> Dictionary:
	var i := 0
	while i < GAITS.size() - 2 and speed > GAITS[i + 1].speed:
		i += 1
	var a: Dictionary = GAITS[i]
	var b: Dictionary = GAITS[i + 1]
	var t := clampf((speed - a.speed) / (b.speed - a.speed), 0.0, 1.0)
	var order := []
	for k in 4:
		order.append(lerpf(a.order[k], b.order[k], t))
	return {time = lerpf(a.time, b.time, t), duty = lerpf(a.duty, b.duty, t), lift = lerpf(a.lift, b.lift, t), order = order, bound = lerpf(a.bound, b.bound, t)}


## 발 하나가 지금 어디에 있는지. [앞뒤로 옮긴 양, 높이, 접힌 정도, 디뎠는지]
func _foot(part: float, gait: Dictionary) -> Array:
	var reach: float = minf(speed / size * gait.duty * gait.time * 0.5, 0.34)
	if part < gait.duty:
		var s: float = part / gait.duty
		return [lerpf(reach, -reach, s), 0.0, -smoothstep(0.62, 1.0, s) * 0.55, true]
	var s: float = (part - gait.duty) / (1.0 - gait.duty)
	var ease := s * s * (3.0 - 2.0 * s)
	return [lerpf(-reach, reach, ease), gait.lift * sin(PI * pow(s, 0.8)), lerpf(-0.55, 0.12, smoothstep(0.45, 1.0, s)) - 0.75 * sin(PI * s) * (1.0 - s * 0.5), false]


func _pose(gait: Dictionary) -> void:
	var wave := TAU * _phase
	var bound: float = gait.bound * _going
	_bound = bound
	var walk := _going * (1.0 - bound)
	var breath := sin(_time * TAU * lerpf(0.33, 1.1, clampf(speed / 6.0 + growl * 0.4, 0.0, 1.0)))
	var curl := sin(wave - 3.8) * bound          # 달릴 때 등을 굽혔다 편다
	# 몸통
	var root_at: Vector3 = _rest.root + Vector3(sin(wave) * 0.010 * walk, 0, 0)
	root_at.y += -0.012 * walk + cos(wave * 2.0) * 0.009 * walk + sin(wave + 1.2) * 0.035 * bound - 0.085 * stalk - 0.05 * bound
	root_at.y += 0.003 * breath * (1.0 - _going)
	root_at.z += bite * 0.10
	var pitch := sin(wave - 2.5) * 0.10 * bound + 0.03 * stalk - bite * 0.10 - howl * 0.07
	_at.clear()
	_spin.clear()
	_place("root", root_at, _turned(pitch * 0.8 - curl * 0.12, sin(wave) * 0.045 * walk, cos(wave) * 0.035 * walk))
	_bend("spine_1", curl * 0.15, turn * 0.05, 0.0)
	_bend("spine_2", curl * 0.15 - 0.004 * breath, turn * 0.07 - sin(wave) * 0.03 * walk, 0.0)
	_bend("chest", curl * 0.10 - pitch * 0.5, turn * 0.07 - sin(wave) * 0.03 * walk, -cos(wave) * 0.05 * walk)
	# 목과 머리: 걸을 때는 낮추고, 노려볼 때는 어깨 밑까지 내린다. 울 때는 하늘을 본다
	var nod := cos(wave * 2.0 + 0.7) * 0.03 * walk + 0.012 * breath
	var low := 0.10 * walk + 0.12 * bound + 0.85 * stalk - 0.55 * howl - bite * 0.15
	_bend("neck_1", low * 0.62 + nod - gaze.y * 0.15 - curl * 0.26 - pitch * 0.3, gaze.x * 0.22 + turn * 0.08, 0.0)
	_bend("neck_2", low * 0.38 - gaze.y * 0.25, gaze.x * 0.30 + turn * 0.08, 0.0)
	_bend("head", -low * 0.80 - nod * 1.2 - 0.50 * howl - gaze.y * 0.6, gaze.x * 0.48, 0.0)
	var tremble := sin(_time * 47.0) * 0.012 * growl
	var pant := smoothstep(2.0, 6.0, speed) * (0.16 + 0.05 * breath)
	_bend("jaw", -LIDS + maxf(maxf(0.17 * growl + tremble, 0.24 * howl), pant) + 0.32 * sin(PI * bite), 0.0, 0.0)
	var flat := maxf(growl, maxf(bound * 0.8, howl * 0.7))
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var flick := maxf(0.0, sin(_time * 0.9 + s) - 0.985) * 14.0 * sin(_time * 30.0) * (1.0 - flat)
		_bend("ear_" + side, -flat * 0.75 + flick * 0.3, s * (flat * 0.75 - 0.05), -s * flat * 0.25)
	# 꼬리: 빠를수록 뒤로 뻗고, 으르렁거릴 때는 치켜든다
	var raise := -0.10 + 0.55 * clampf(speed / 6.0, 0.0, 1.0) + 0.50 * growl - 0.10 * stalk
	for i in TAIL:
		var lag := wave - i * 0.55
		_bend("tail_%d" % i, raise * (0.62 if i == 0 else 0.10) - curl * 0.10, sin(lag) * 0.07 * walk + sin(_time * 1.3 - i * 0.5) * 0.03, 0.0)
	# 다리
	for k in 4:
		var part := fposmod(_phase - gait.order[k], 1.0)
		var foot := _foot(part, gait)
		var side: String = LEGS[k]
		if k % 2 == 0:
			_hind(side, foot)
		else:
			_fore(side, foot)
		if foot[3] and not _down[k] and _going > 0.5:
			stepped.emit(global_transform * (size * _at[("htoe_" if k % 2 == 0 else "ftoe_") + side]))
		_down[k] = foot[3]
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	_glow()


## 고개 숙임(+가 아래), 왼쪽으로 돌림, 기울임
func _turned(down: float, left: float, tilt: float) -> Basis:
	return Basis(Vector3.UP, left) * Basis(Vector3.RIGHT, down) * Basis(Vector3.BACK, tilt)


func _place(bone: String, at: Vector3, spin: Basis) -> void:
	_at[bone] = at
	_spin[bone] = spin


func _bend(bone: String, down: float, left: float, tilt: float) -> void:
	_place(bone, _joint(bone), _spin[_parent[bone]] * _turned(down, left, tilt))


func _joint(bone: String) -> Vector3:
	var up: String = _parent[bone]
	return _at[up] + _spin[up] * (_rest[bone] - _rest[up])


func _hind(side: String, foot: Array) -> void:
	var paw := _planted("foot_" + side, foot)
	var fold: float = foot[2] * _going
	var cannon: Vector3 = _rest["hock_" + side] - _rest["foot_" + side]
	var hock := paw + Basis(Vector3.RIGHT, -fold * 0.75 + 0.10 * stalk) * cannon
	_reach("thigh_" + side, "shin_" + side, "hock_" + side, hock, 1.0)
	_aim("hock_" + side, "foot_" + side, paw)
	_place("foot_" + side, _joint("foot_" + side), Basis(Vector3.RIGHT, -minf(fold, 0.0) * 1.1))
	_place("htoe_" + side, _joint("htoe_" + side), Basis(Vector3.RIGHT, 0.0 if foot[3] else -fold * 0.6))


func _fore(side: String, foot: Array) -> void:
	var paw := _planted("paw_" + side, foot)
	_bend("scapula_" + side, clampf((paw.z - _rest["paw_" + side].z) * -0.55, -0.30, 0.30), 0.0, 0.0)
	var fold: float = foot[2] * _going
	var cannon: Vector3 = _rest["wrist_" + side] - _rest["paw_" + side]
	var wrist := paw + Basis(Vector3.RIGHT, fold * (0.35 if foot[3] else -1.25)) * cannon
	_reach("arm_" + side, "forearm_" + side, "wrist_" + side, wrist, -1.0)
	_aim("wrist_" + side, "paw_" + side, paw)
	_place("paw_" + side, _joint("paw_" + side), Basis(Vector3.RIGHT, -minf(fold, 0.0) * (0.9 if foot[3] else 1.4)))
	_place("ftoe_" + side, _joint("ftoe_" + side), Basis(Vector3.RIGHT, 0.0 if foot[3] else -fold * 0.6))


func _planted(bone: String, foot: Array) -> Vector3:
	var at: Vector3 = _rest[bone]
	at.z += foot[0] * _going + (0.03 if bone.begins_with("paw") else -0.02) * stalk
	at.y += foot[1] * _going
	at.z -= 0.09 * _bound if bone.begins_with("foot") else 0.0
	at.x *= 1.0 - 0.30 * _going + 0.12 * stalk      # 걸을 때는 발이 몸 가운데 선에 가깝게 모인다
	if foot[3]:   # 발끝으로 버티면 발목이 들린다
		at.y += maxf(-foot[2], 0.0) * 0.035 * _going
	return at


## 두 마디를 굽혀 끝이 그 자리에 닿게 한다. way가 +면 무릎이 앞으로 굽는다
func _reach(top: String, middle: String, last: String, goal: Vector3, way: float) -> void:
	var from := _joint(top)
	var a: float = _rest[top].distance_to(_rest[middle])
	var b: float = _rest[middle].distance_to(_rest[last])
	var line := goal - from
	var far := clampf(line.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var along := line.normalized()
	var front := (Vector3.BACK - along * along.z).normalized() * way
	var side: float = (_rest[middle].x - _rest[top].x) * 0.5
	var c := (a * a + far * far - b * b) / (2.0 * far)
	var knee := from + along * c + front * sqrt(maxf(a * a - c * c, 0.0)) + Vector3(side, 0, 0)
	_at[top] = from
	_aim(top, middle, knee)
	_at[middle] = _joint(middle)
	_aim(middle, last, from + along * far)


func _aim(bone: String, next: String, goal: Vector3) -> void:
	_at[bone] = _joint(bone)
	_spin[bone] = Basis(Quaternion((_rest[next] - _rest[bone]).normalized(), (goal - _at[bone]).normalized()))


func _apply() -> void:
	for bone: String in _bones:
		var up: String = _parent[bone]
		if up == "":
			skeleton.set_bone_pose_position(_bones[bone], _at[bone])
			skeleton.set_bone_pose_rotation(_bones[bone], (_spin[bone] * _frame).get_rotation_quaternion())
		else:
			var own: Basis = _spin[up].inverse() * _spin[bone]
			skeleton.set_bone_pose_rotation(_bones[bone], (_frame.inverse() * own * _frame).get_rotation_quaternion())
