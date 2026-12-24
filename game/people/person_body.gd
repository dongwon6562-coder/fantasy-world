class_name PersonBody
extends Node
## 사람을 살아 있게 만드는 움직임. 숨쉬기, 무게 옮기기, 눈길, 눈 깜빡임, 몸짓, 말하는 입.
## 뼈의 축은 모두 모델 축(x 왼손 쪽, y 위, z 얼굴 앞)으로 다룬다. 각도는 도 단위의 회전 벡터다.

signal finished_talking

## 모형을 만들 때 고개가 이미 향하고 있던 방향(도)
const FACE_YAW := 15.0
const FACE_PITCH := 5.8
const EYES := Vector3(0.037, 1.654, 0.153)
const LEG := 0.86
const MOUTH_RATE := 30.0
const TURN_LIMIT := 72.0

## 모형의 자세에서 이만큼 돌리면 팔을 편하게 내린 자세가 된다
const REST := {
	"right_elbow": Vector3(27, -8, -4),
	"right_arm": Vector3(3, 0, 5),
	"right_hand": Vector3(4, 0, -6),
}
## 몸짓: [시각, {뼈: 회전}]. 적지 않은 뼈는 평소 자세를 지킨다.
const GESTURES := {
	"greet": [
		[0.0, {}],
		[0.45, {"right_arm": Vector3(-16, 4, -10), "right_elbow": Vector3(-50, 6, 14), "right_hand": Vector3(-14, 0, 4)}],
		[0.75, {"right_arm": Vector3(-17, 4, -11), "right_elbow": Vector3(-52, 6, 2), "right_hand": Vector3(-16, 0, -10)}],
		[1.05, {"right_arm": Vector3(-17, 4, -11), "right_elbow": Vector3(-52, 6, 16), "right_hand": Vector3(-16, 0, 8)}],
		[1.35, {"right_arm": Vector3(-15, 4, -10), "right_elbow": Vector3(-48, 6, 6), "right_hand": Vector3(-14, 0, -6)}],
		[2.1, {}],
	],
	"offer": [
		[0.0, {}],
		[0.7, {"right_arm": Vector3(-20, 4, -2), "right_elbow": Vector3(6, 10, 0), "right_hand": Vector3(2, 0, 4), "spine_2": Vector3(3, 0, 0)}],
		[2.6, {"right_arm": Vector3(-19, 5, -2), "right_elbow": Vector3(5, 10, 0), "right_hand": Vector3(0, 0, 5), "spine_2": Vector3(3, 0, 0)}],
		[3.4, {}],
	],
	"explain": [
		[0.0, {}],
		[0.6, {"right_arm": Vector3(-5, 0, -3), "right_elbow": Vector3(-6, -4, 2), "right_hand": Vector3(-4, 0, 6)}],
		[1.3, {"right_arm": Vector3(-6, -4, -4), "right_elbow": Vector3(-9, -14, 4), "right_hand": Vector3(2, 0, 2)}],
		[2.2, {"right_arm": Vector3(-4, 0, -3), "right_elbow": Vector3(-3, -2, 2), "right_hand": Vector3(-4, 0, 6)}],
		[3.2, {}],
	],
	"point": [
		[0.0, {}],
		[0.6, {"left_arm": Vector3(-20, 8, 13), "left_elbow": Vector3(-26, 0, 14), "left_hand": Vector3(0, 0, 4), "spine_3": Vector3(0, 5, 0)}],
		[1.9, {"left_arm": Vector3(-22, 9, 14), "left_elbow": Vector3(-24, 0, 15), "left_hand": Vector3(0, 0, 6), "spine_3": Vector3(0, 6, 0)}],
		[2.8, {}],
	],
	"laugh": [
		[0.0, {}],
		[0.25, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-3, 0, 0), "head": Vector3(-4, 0, 0)}],
		[0.5, {"spine_2": Vector3(-1, 0, 0), "neck": Vector3(-1, 0, 0), "head": Vector3(-1, 0, 0)}],
		[0.75, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-2, 0, 0), "head": Vector3(-3, 0, 0)}],
		[1.5, {}],
	],
	"nod": [
		[0.0, {}],
		[0.35, {"neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0), "spine_3": Vector3(3, 0, 0)}],
		[0.9, {}],
	],
	# 앞치마에 손을 닦는다. 두 손이 번갈아 오르내린다
	"wipe": [
		[0.0, {}],
		[0.8, {"left_arm": Vector3(-16, -35, 8), "left_elbow": Vector3(-27, -29, 1), "left_hand": Vector3(-1, -11, -9), "right_arm": Vector3(-14, 42, 11), "right_elbow": Vector3(47, 33, -24), "right_hand": Vector3(8, 11, -10), "neck": Vector3(4, 0, 0), "head": Vector3(7, 0, 0)}],
		[1.25, {"left_arm": Vector3(-28, -49, 2), "left_elbow": Vector3(18, -28, -2), "left_hand": Vector3(2, -11, 1), "right_arm": Vector3(-12, 27, -6), "right_elbow": Vector3(6, 40, 5), "right_hand": Vector3(6, 16, -8), "neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0)}],
		[1.7, {"left_arm": Vector3(-16, -35, 8), "left_elbow": Vector3(-27, -29, 1), "left_hand": Vector3(-1, -11, -9), "right_arm": Vector3(-14, 42, 11), "right_elbow": Vector3(47, 33, -24), "right_hand": Vector3(8, 11, -10), "neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0)}],
		[2.15, {"left_arm": Vector3(-28, -49, 2), "left_elbow": Vector3(18, -28, -2), "left_hand": Vector3(2, -11, 1), "right_arm": Vector3(-12, 27, -6), "right_elbow": Vector3(6, 40, 5), "right_hand": Vector3(6, 16, -8), "neck": Vector3(4, 0, 0), "head": Vector3(6, 0, 0)}],
		[2.6, {"left_arm": Vector3(-16, -35, 8), "left_elbow": Vector3(-27, -29, 1), "left_hand": Vector3(-1, -11, -9), "right_arm": Vector3(-14, 42, 11), "right_elbow": Vector3(47, 33, -24), "right_hand": Vector3(8, 11, -10), "neck": Vector3(2, 0, 0), "head": Vector3(3, 0, 0)}],
		[3.5, {}],
	],
	# 오래 서 있어 뻐근한 목을 양옆으로 푼다
	"loosen": [
		[0.0, {}],
		[0.9, {"spine_2": Vector3(-4, 0, 0), "neck": Vector3(-2, 0, 7), "head": Vector3(-3, 0, 9), "left_shoulder": Vector3(0, 0, 3), "right_shoulder": Vector3(0, 0, -3)}],
		[1.5, {"spine_2": Vector3(-5, 0, 0), "neck": Vector3(-1, 0, 8), "head": Vector3(-2, 0, 10), "left_shoulder": Vector3(0, 0, 4), "right_shoulder": Vector3(0, 0, -4)}],
		[2.5, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-1, 0, -7), "head": Vector3(-2, 0, -9)}],
		[3.1, {"spine_2": Vector3(-2, 0, 0), "neck": Vector3(0, 0, -7), "head": Vector3(-1, 0, -8)}],
		[4.1, {}],
	],
}

var skeleton: Skeleton3D
## 바라볼 곳(세상 좌표). looking이 거짓이면 혼자 두리번거린다.
var target := Vector3.ZERO
var looking := false
## 웃는 정도 0~1
var cheer := 0.0

var _bones := {}
var _rests := {}
var _turns := {}                    # 이번 프레임에 뼈마다 더해진 회전
var _faces: Array[Dictionary] = []  # {mesh, 표정 이름: 번호}
var _time := randf() * 50.0
var _look := Vector2(FACE_YAW, FACE_PITCH)
var _look_speed := Vector2.ZERO
var _eye := Vector2.ZERO
var _dart := Vector2.ZERO
var _dart_wait := 0.0
var _idle_look := Vector2(FACE_YAW, FACE_PITCH)
var _idle_wait := 0.0
var _blink := -1.0
var _blink_wait := 2.0
var _gesture := ""
var _gesture_time := 0.0
var _voice: AudioStreamPlayer3D
var _shape := ""
var _open := ""
var _mouth := {"open": 0.0, "wide": 0.0, "round": 0.0}
var _talking := false
var _smile := 0.0
var _values := {}


func setup(model: Node3D, voice: AudioStreamPlayer3D) -> void:
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_voice = voice
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		_bones[bone] = i
		_rests[bone] = skeleton.get_bone_rest(i)
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if node.mesh.get_blend_shape_count() == 0:
			continue
		var shapes := {}
		for i in node.mesh.get_blend_shape_count():
			shapes[String(node.mesh.get_blend_shape_name(i))] = i
		_faces.append({mesh = node, shapes = shapes})


func is_talking() -> bool:
	return _talking


## 소리를 내며 말한다. mouth는 {shape, open}: 때마다의 입 모양과 벌린 정도.
func talk(stream: AudioStream, mouth: Dictionary) -> void:
	_voice.stream = stream
	_voice.play()
	_shape = mouth.shape
	_open = mouth.open
	_talking = true


func hush() -> void:
	_voice.stop()
	_talking = false


func is_moving() -> bool:
	return not _gesture.is_empty()


func gesture(kind: String) -> void:
	_gesture = kind
	_gesture_time = 0.0


func eye_position() -> Vector3:
	return skeleton.global_transform * EYES


func _process(delta: float) -> void:
	if skeleton == null:
		return
	delta = minf(delta, 0.05)
	_time += delta
	_turns.clear()
	for bone: String in REST:
		_turns[bone] = REST[bone]
	_breathe()
	_shift_weight()
	_play_gesture(delta)
	_gaze(delta)
	_speak(delta)
	_face(delta)
	for bone: String in _turns:
		_apply(bone, _turns[bone])


func _add(bone: String, turn: Vector3) -> void:
	_turns[bone] = _turns.get(bone, Vector3.ZERO) + turn


## 모델 축의 회전 벡터를 뼈의 축으로 바꿔 넣는다. 뼈의 y, z축은 모델의 -z, y축이다.
func _apply(bone: String, turn: Vector3) -> void:
	var local := Vector3(turn.x, -turn.z, turn.y)
	var angle := deg_to_rad(local.length())
	var spin := Quaternion.IDENTITY if angle < 1e-5 else Quaternion(local.normalized(), angle)
	skeleton.set_bone_pose_rotation(_bones[bone], _rests[bone].basis.get_rotation_quaternion() * spin)


## 주기가 서로 어긋나는 느린 흔들림. 같은 움직임이 되풀이되어 보이지 않는다. -1~1
func _drift(speed: float, offset: float) -> float:
	var t := _time * speed + offset * 17.0
	return sin(t) * 0.55 + sin(t * 0.61 + offset * 5.0) * 0.3 + sin(t * 1.73 + offset * 3.0) * 0.15


func _breathe() -> void:
	# 들숨은 짧고 날숨은 길다
	var phase := fmod(_time / 4.1, 1.0)
	var air := smoothstep(0.0, 0.40, phase) * (1.0 - smoothstep(0.46, 0.98, phase))
	_add("spine_2", Vector3(-0.7 * air, 0, 0))
	_add("spine_3", Vector3(-1.1 * air, 0, 0))
	_add("neck", Vector3(1.0 * air, 0, 0))
	_add("left_shoulder", Vector3(0, 0, 1.5 * air))
	_add("right_shoulder", Vector3(0, 0, -1.5 * air))
	_add("left_arm", Vector3(0.8 * air, 0, -0.7 * air))
	_add("right_arm", Vector3(0.8 * air, 0, 0.7 * air))


func _shift_weight() -> void:
	# 엉덩이를 옮긴 만큼 다리를 기울여 발은 제자리에 둔다
	var side := _drift(0.42, 0.3) * 0.016
	var fore := _drift(0.55, 1.7) * 0.007
	var rest: Transform3D = _rests["hips"]
	skeleton.set_bone_pose_position(_bones["hips"], rest.origin + Vector3(side, 0, fore))
	var lean := Vector3(rad_to_deg(fore / LEG), 0, -rad_to_deg(side / LEG))
	for leg in ["left", "right"]:
		_add(leg + "_leg", lean)
		_add(leg + "_foot", -lean)
	_add("spine_1", Vector3(_drift(0.37, 2.2) * 0.8, _drift(0.31, 3.1) * 1.4, side * 60.0))
	_add("spine_3", Vector3(0, _drift(0.23, 4.4) * 1.2, -side * 45.0))
	_add("left_arm", Vector3(_drift(0.6, 5.0) * 1.3, 0, _drift(0.4, 6.0) * 0.8))
	_add("right_arm", Vector3(_drift(0.55, 7.0) * 1.3, 0, _drift(0.45, 8.0) * 0.8))
	_add("left_elbow", Vector3(_drift(0.5, 9.0) * 2.0, 0, 0))
	_add("right_elbow", Vector3(_drift(0.47, 10.0) * 2.0, 0, 0))
	for hand in ["left", "right"]:
		var q := 1.0 if hand == "left" else -1.0
		var finger_offset := 0.0
		for finger in ["index", "middle", "ring", "pinky"]:
			finger_offset += 0.35
			var curl := 5.0 + _drift(0.5, finger_offset + q) * 5.0
			_add("%s_hand_%s_1" % [hand, finger], Vector3(0, 0, -q * curl * 0.6))
			_add("%s_hand_%s_2" % [hand, finger], Vector3(0, 0, -q * curl))


func _play_gesture(delta: float) -> void:
	if _gesture.is_empty():
		return
	_gesture_time += delta
	var keys: Array = GESTURES[_gesture]
	if _gesture_time >= keys[-1][0]:
		_gesture = ""
		return
	var k := 0
	while keys[k + 1][0] < _gesture_time:
		k += 1
	var part := smoothstep(0.0, 1.0, inverse_lerp(keys[k][0], keys[k + 1][0], _gesture_time))
	var bones := {}
	bones.merge(keys[k][1])
	bones.merge(keys[k + 1][1])
	for bone: String in bones:
		var rest: Vector3 = REST.get(bone, Vector3.ZERO)
		var from: Vector3 = keys[k][1].get(bone, rest)
		var to: Vector3 = keys[k + 1][1].get(bone, rest)
		_add(bone, from.lerp(to, part) - rest)


func _gaze(delta: float) -> void:
	var goal := _idle_look
	if looking:
		var way := skeleton.global_transform.affine_inverse() * target - EYES
		goal = Vector2(rad_to_deg(atan2(way.x, way.z)), rad_to_deg(-atan2(way.y, Vector2(way.x, way.z).length())))
		if absf(goal.x - FACE_YAW) > 100.0:   # 등 뒤까지 돌아보지는 않는다
			goal = Vector2(FACE_YAW, FACE_PITCH)
	else:
		_idle_wait -= delta
		if _idle_wait <= 0.0:
			_idle_wait = randf_range(2.2, 6.0)
			_idle_look = Vector2(FACE_YAW + randf_range(-34, 30), FACE_PITCH + randf_range(-6, 9))
	goal.x = clampf(goal.x, FACE_YAW - TURN_LIMIT, FACE_YAW + TURN_LIMIT)
	goal.y = clampf(goal.y, -28.0, 34.0)
	# 고개는 무게가 있어 천천히 붙고, 눈은 먼저 가 있다
	var stiffness := 34.0 if looking else 14.0
	_look_speed += ((goal - _look) * stiffness - _look_speed * 2.0 * sqrt(stiffness)) * delta
	_look += _look_speed * delta
	var turn := _look - Vector2(FACE_YAW, FACE_PITCH)
	var wobble := Vector2(_drift(0.7, 12.0) * 1.1, _drift(0.8, 13.0) * 0.8)
	turn += wobble
	_add("spine_2", Vector3(0, turn.x * 0.08, 0))
	_add("spine_3", Vector3(turn.y * 0.05, turn.x * 0.14, 0))
	_add("neck", Vector3(turn.y * 0.35, turn.x * 0.30, -turn.x * 0.03))
	_add("head", Vector3(turn.y * 0.60, turn.x * 0.48, turn.x * 0.05 + _drift(0.33, 14.0) * 1.2))
	# 눈은 한 점에 멈춰 있지 않고 조금씩 튄다
	_dart_wait -= delta
	if _dart_wait <= 0.0:
		_dart_wait = randf_range(0.35, 1.6)
		_dart = Vector2(randfn(0, 1.1), randfn(0, 0.8)) * (1.0 if looking else 2.2)
	var left := (goal - _look - wobble + _dart).clamp(Vector2(-27, -15), Vector2(27, 17))
	_eye = _eye.lerp(left, 1.0 - exp(-28.0 * delta))
	for bone in ["left_eye", "right_eye"]:
		_add(bone, Vector3(_eye.y, _eye.x, 0))


func _speak(delta: float) -> void:
	var goal := {"open": 0.0, "wide": 0.0, "round": 0.0}
	if _talking:
		if not _voice.playing:
			_talking = false
			finished_talking.emit()
		else:
			var at := int((_voice.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) * MOUTH_RATE + 1.0)
			if at >= 0 and at < _open.length():
				var much := _open[at].to_int() / 9.0
				match _shape[at]:
					"a": goal = {"open": 0.95 * much, "wide": 0.1 * much, "round": 0.0}
					"e": goal = {"open": 0.45 * much, "wide": 0.55 * much, "round": 0.0}
					"i": goal = {"open": 0.12 * much, "wide": 0.85 * much, "round": 0.0}
					"o": goal = {"open": 0.22 * much, "wide": 0.0, "round": 0.85 * much}
				_add("head", Vector3(-much * 1.6 + _drift(3.1, 15.0) * 1.2, _drift(2.3, 16.0) * 1.4, _drift(1.9, 17.0) * 1.0))
	for shape: String in _mouth:
		_mouth[shape] = lerpf(_mouth[shape], goal[shape], 1.0 - exp(-22.0 * delta))


func _face(delta: float) -> void:
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_blink = 0.0
		# 가끔 두 번 잇달아 깜빡인다
		_blink_wait = 0.32 if randf() < 0.14 else randf_range(2.0, 5.5)
	var shut := 0.0
	if _blink >= 0.0:
		_blink += delta
		shut = smoothstep(0.0, 0.07, _blink) * (1.0 - smoothstep(0.10, 0.26, _blink))
		if _blink > 0.27:
			_blink = -1.0
	# 아래를 보면 윗눈꺼풀도 따라 내려온다
	var lid := clampf(_eye.y * 0.022, -0.12, 0.35)
	_smile = lerpf(_smile, cheer, 1.0 - exp(-5.0 * delta))
	var grin := _smile * (1.0 - 0.5 * float(_talking))
	_values["blink_l"] = clampf(maxf(shut, lid), -0.1, 1.0)
	_values["blink_r"] = _values["blink_l"]
	_values["grin"] = grin
	for shape: String in _mouth:
		_values[shape] = _mouth[shape]
	for face in _faces:
		for shape: String in face.shapes:
			face.mesh.set_blend_shape_value(face.shapes[shape], _values.get(shape, 0.0))
