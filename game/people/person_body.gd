class_name PersonBody
extends Node
## 사람을 살아 있게 만드는 움직임. 숨쉬기, 무게 옮기기, 눈길, 눈 깜빡임, 몸짓, 말하는 입.
## 뼈의 축은 모두 모델 축(x 왼손 쪽, y 위, z 얼굴 앞)으로 다룬다. 각도는 도 단위의 회전 벡터다.

signal finished_talking

const LEG := 0.86
const MOUTH_RATE := 30.0
const TURN_LIMIT := 72.0
## 왼손의 생김새. 오른손은 x를 뒤집는다
const GRIP := Vector3(0.301, 0.361, 0.883)       ## 쉬고 있는 손에서 새끼손가락에서 집게손가락 쪽
const FINGERS := Vector3(0.10, -0.78, 0.62)
const PALM := Vector3(-0.024, -0.058, 0.046)     ## 손목에서 손바닥까지
const NEARBY := 2.2              ## 이 안에 있는 사람은 보지 않아도 매 장 움직인다
const COARSE := 5.0              ## 이보다 멀면 손가락은 쥔 정도가 바뀔 때만 움직인다
const HALF: Array[float] = [8.0, 6.0, 4.5]       ## 계산이 버거울수록(Quality.frugal) 가까이에서부터 아낀다. 이보다 멀리 가만히 선 사람은 두 장에 한 번 움직인다
const HANDS := {
	"left": {index = 0, out = 1.0, thumb = ["left_hand_thumb_1", "left_hand_thumb_2", "left_hand_thumb_3"], fingers = [
		["left_hand_index_1", "left_hand_index_2", "left_hand_index_3"], ["left_hand_middle_1", "left_hand_middle_2", "left_hand_middle_3"],
		["left_hand_ring_1", "left_hand_ring_2", "left_hand_ring_3"], ["left_hand_pinky_1", "left_hand_pinky_2", "left_hand_pinky_3"]]},
	"right": {index = 1, out = -1.0, thumb = ["right_hand_thumb_1", "right_hand_thumb_2", "right_hand_thumb_3"], fingers = [
		["right_hand_index_1", "right_hand_index_2", "right_hand_index_3"], ["right_hand_middle_1", "right_hand_middle_2", "right_hand_middle_3"],
		["right_hand_ring_1", "right_hand_ring_2", "right_hand_ring_3"], ["right_hand_pinky_1", "right_hand_pinky_2", "right_hand_pinky_3"]]},
}
const FALL_TIME := 1.15          ## 쓰러지는 데 걸리는 시간
const RISE_TIME := 3.2

var skeleton: Skeleton3D
## 바라볼 곳(세상 좌표). looking이 거짓이면 혼자 두리번거린다.
var target := Vector3.ZERO
var looking := false
## 웃는 정도 0~1
var cheer := 0.0
## 앉아서 쉴 때 두 손을 두는 자리(모델 좌표). 비어 있으면 서 있는 버릇을 따른다
var rest_hands := {}
## 노래를 부르기 시작한 지 몇 초인가. 부르지 않으면 음수
var song_at := -1.0
## 지금의 마음(PersonFeel.FACES). 얼굴이 서서히 그렇게 바뀐다
var feel := ""
## 멀리 있거나 가려져 보이지 않는다. 걷던 길만 마저 간다
var asleep := false
## 움직임을 건너뛰는 장 수. 멀리 있으면 늘어난다
var lag := 0
## 화면 밖에 있어도 한 장도 건너뛰지 않는다. 싸우는 사람이 그렇다
var always_seen := false
## 걸어 다니는 사람이면 다리와 치마를 맡는다
var walk: PersonWalk

## 다친 정도 0~1. 몸을 웅크리고 다리를 전다
var hurt := 0.0
## 땅에 쓰러져 있다
var fallen := false
var sip := 0.0                      ## 잔에 입을 대고 고개를 젖힌 정도
## 손에 든 일감을 내려다보는 정도
var bowed := 0.0
## 그릇이나 잔을 닦는 일. 그런 일을 하지 않는 사람은 비어 있다
var polish: Polish
## 손에 쥔 것. "left"와 "right"마다 {at 손바닥이 닿는 자리, along 자루가 뻗는 쪽(없으면 손목을 펴 둔다), much 쥔 정도}. 모두 모델의 좌표다.
## 팔은 그 자리에 닿도록 굽힌다. 실제로 닿은 자리는 held_at과 held_along에 적어 준다
var grasp := {}
## 가만히 서 있을 때의 버릇: [자세 이름, ...]. 손을 모으거나 허리에 얹는다
var habits: Array = []
var waist: Array = []            ## 허리의 [앞, 뒤, 옆, 엉덩이의 높이]
## 이를 드러낸 정도 0~1
var bare := 0.0
## 타고난 얼굴의 차이. 표정과 달리 늘 그대로다(be_로 시작하는 모양)
var build := {}
## 숨이 끊어졌다
var lifeless := false
## 다쳤을 때 쥔 것을 놓치는 정도. 싸움에 익은 사람은 다쳐도 놓지 않는다
var slack := 1.0
## 넘어지고 일어나는 몸놀림의 재빠름
var nimble := 1.0

var _habit := ""
var _habit_much := 0.0
var _habit_wait := randf_range(0.0, 4.0)
var _hands := {}                    # 버릇으로 손이 가 있는 자리. grasp와 같은 꼴
var _act := ""
var _act_time := 0.0
var _echo := ""                     # 듣는 말에 따라 바뀔 마음
var _echo_wait := -1.0
var _nod_wait := 0.0
var _heeding := 0.0                 # 누가 말하는 것을 듣고 있는 남은 시간
var _accent := 0.0                  # 말에 힘을 줄 때 눈썹이 움직이는 정도
var _loud := 0.0
var _feels := {"grin": 0.0, "glad": 0.0, "lift": 0.0, "knit": 0.0, "sour": 0.0, "worry": 0.0, "open": 0.0, "wide": 0.0}
var _lying := 0.0                   # 쓰러진 정도. 0 서 있음, 1 누움
var _still := 0.0                   # 숨이 끊어진 뒤 굳어 가는 정도
var _face_yaw := 0.0
var _face_pitch := 0.0
var _eyes := Vector3.ZERO
var _rest_pose := {}
var _moves := {}                    # 할 줄 아는 몸짓
var _bones := {}
var _rests := {}
var _turns := {}                    # 이번 프레임에 뼈마다 더해진 회전
var _faces: Array[MeshInstance3D] = []  # 표정이 있는 조각들
var _time := randf() * 50.0
var _look := Vector2.ZERO
var _look_speed := Vector2.ZERO
var _eye := Vector2.ZERO
var _dart := Vector2.ZERO
var _dart_wait := 0.0
var _idle_look := Vector2.ZERO
var _idle_wait := 0.0
var ease := 0.0                  ## 눈꺼풀이 늘 이만큼 내려와 있다
var _blink := -1.0
var _blink_wait := 2.0
var _thumbs := {}                   # 주먹을 쥘 때 엄지를 돌리는 쪽과 각도
var _gesture := ""
var _gesture_time := 0.0
var _voice: AudioStreamPlayer3D
var _loudness := 0.0                # 사람마다 정한 목소리 크기
var _shape := ""
var _open := ""
var _mouth := {"open": 0.0, "wide": 0.0, "round": 0.0}
var _talking := false
var _smile := 0.0
var _values := {}
var _owed := 0.0                    # 건너뛰는 동안 밀린 시간
var _skipped := randi() % 4       # 저마다 다른 장에 움직여 한 장에 몰리지 않는다
var _coarse := false
var _gripped := Vector2.INF      # 마지막으로 손가락을 굽혔을 때 두 손이 쥔 정도
var _rest_fingers: Array[String] = []


## walks가 참이면 owner를 옮기며 걸어 다닐 수 있다
func setup(model: Node3D, voice: AudioStreamPlayer3D, who := "baker", walks := false) -> void:
	var person: Dictionary = PersonPoses.of(who)
	_face_yaw = person.face.x
	_face_pitch = person.face.y
	_eyes = person.eyes
	_rest_pose = person.rest
	for bone: String in _rest_pose:
		if "_hand_" in bone:
			_rest_fingers.append(bone)
	_moves = person.gestures
	habits = person.get("habits", [])
	waist = person.get("waist", [])
	_look = person.face
	_idle_look = person.face
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_voice = voice
	_loudness = voice.volume_db
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		_bones[bone] = i
		_rests[bone] = skeleton.get_bone_rest(i)
	_measure_thumbs()
	if walks:
		walk = PersonWalk.new(owner, self, person)
	if Polish.WHO.has(who):
		polish = Polish.new()
		add_child(polish)
		polish.setup(self, who)
	see_faces(model.find_children("*", "MeshInstance3D", true, false))


## 쉬고 있는 엄지를 주먹 위로 접으려면 어느 쪽으로 얼마나 돌려야 하는가
func _measure_thumbs() -> void:
	for side: String in ["left", "right"]:
		if not _bones.has(side + "_hand_thumb_3"):
			continue
		var out := 1.0 if side == "left" else -1.0
		var grip := Vector3(0.30 * out, 0.36, 0.88).normalized()
		var fingers := Vector3(0.10 * out, -0.78, 0.62).normalized()
		var palm := -grip.cross(fingers) * out
		var now := (skeleton.get_bone_global_rest(_bones[side + "_hand_thumb_3"]).origin - skeleton.get_bone_global_rest(_bones[side + "_hand_thumb_1"]).origin).normalized()
		var goal := (fingers * 0.75 + palm * 0.60 - grip * 0.15).normalized()
		_thumbs[side] = now.cross(goal).normalized() * rad_to_deg(now.angle_to(goal))


## 표정이 있는 조각들. 자세한 모형을 입고 벗을 때마다 다시 알려 준다
func see_faces(parts: Array) -> void:
	_faces.clear()
	for node: MeshInstance3D in parts:
		if node.has_meta("face"):
			node.set_instance_shader_parameter(&"face_page", node.get_meta("face").page)
			_faces.append(node)
		elif node.mesh is ArrayMesh and node.mesh.get_blend_shape_count() > 0:     # 턱 끈처럼 엔진의 표정 모양을 그대로 쓰는 것
			_faces.append(node)


func is_talking() -> bool:
	return _talking


## 소리를 내며 말한다. mouth는 {shape, open}: 때마다의 입 모양과 벌린 정도.
func talk(stream: AudioStream, mouth: Dictionary) -> void:
	_voice.stream = stream
	_voice.volume_db = _loudness + Settings.voice_db()
	_voice.play()
	song_at = -1.0
	_shape = mouth.shape
	_open = mouth.open
	_voice.bus = bus()
	_talking = true


## 플레이어가 가게 안에 있으면 골목의 소리는 문밖에서 들린다
func bus() -> StringName:
	return &"Outside" if not Place.is_indoors(owner.global_position) and AudioServer.get_bus_index("Outside") >= 0 else &"Master"


func _finish_voice() -> void:
	if _talking and not _voice.playing:
		_talking = false
		finished_talking.emit()


func hush() -> void:
	_voice.stop()
	_talking = false


## 그 몸짓을 시작한 지 몇 초인가. 하고 있지 않으면 0
func time_in(kind: String) -> float:
	return _gesture_time if _gesture == kind else 0.0


func height() -> float:
	return _eyes.y / 0.935


func is_moving() -> bool:
	return not _gesture.is_empty()


func gesture(kind: String) -> void:
	if kind == "wipe" and polish != null:
		if not polish.at_counter() or randf() < 0.6:
			polish.start()
			return
		polish.wipe_counter(_moves[kind][-1][0])
	if not _moves.has(kind):               # 이 사람이 할 줄 모르는 몸짓
		if not _moves.has("nod"):
			return
		kind = "nod"
	_gesture = kind
	_gesture_time = 0.0


## 손짓을 시작한다(PersonActs). 손에 무엇을 쥐었거나 허리를 재지 않은 사람은 하지 않는다
func act(kind: String) -> void:
	if kind and not waist.is_empty() and grasp.is_empty() and hurt < 0.1 and _lying <= 0.0:
		_act = kind
		_act_time = 0.0


## 곁에서 그런 마음으로 말하는 것을 듣는다. 잠시 뒤 얼굴이 따라 바뀌고 고개를 끄덕인다
func listen(to: String, time := 6.0) -> void:
	_echo = {"laugh": "laugh", "joy": "joy", "proud": "joy", "surprise": "surprise", "fear": "fear", "sad": "care", "pain": "care", "care": "care", "anger": "care", "stern": "", "doubt": "doubt"}.get(to, "")
	_echo_wait = randf_range(0.35, 0.9)
	_nod_wait = randf_range(1.2, 2.6)
	_heeding = time


## 손짓을 하는 중인가
func is_acting() -> bool:
	return _act != ""


func is_listening() -> bool:
	return _heeding > 0.0


func _heed(delta: float) -> void:
	if _echo_wait > 0.0:
		_echo_wait -= delta
		if _echo_wait <= 0.0:
			feel = _echo
	if _heeding <= 0.0:
		return
	_heeding -= delta
	_nod_wait -= delta
	if _nod_wait <= 0.0 and not _talking:
		_nod_wait = randf_range(2.4, 5.5)
		if _gesture.is_empty() and _moves.has("nod"):
			gesture("nod")


## 뼈에 물건을 매달 자리를 만든다. 자리의 축은 모델 축과 같다
func add_holder(bone: String, at: Vector3) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.basis = Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	holder.position = holder.basis * at
	attachment.add_child(holder)
	return holder


func eye_position() -> Vector3:
	if _lying > 0.05:   # 누운 사람의 눈은 머리뼈를 따라간다
		var head: int = _bones["head"]
		return skeleton.global_transform * skeleton.get_bone_global_pose(head) * skeleton.get_bone_global_rest(head).affine_inverse() * _eyes
	return skeleton.global_transform * _eyes_now()


## 모델 좌표로 본 눈의 자리. 고개를 숙이거나 젖힌 만큼도 셈한다
func seen_from() -> Vector3:
	var head: int = _bones["head"]
	return skeleton.get_bone_global_pose(head) * skeleton.get_bone_global_rest(head).affine_inverse() * _eyes


## 고개가 모형의 처음 자세에서 얼마나 돌아갔는지
func head_turn() -> Basis:
	var head: int = _bones["head"]
	return (skeleton.get_bone_global_pose(head).basis * skeleton.get_bone_global_rest(head).basis.inverse()).orthonormalized()


## 앉으면 눈도 내려온다
func _eyes_now() -> Vector3:
	return _eyes + (walk.hips if walk and walk.sitting > 0.0 else Vector3.ZERO)


## 몸통의 가운데
func chest() -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(_bones["spine_3"]).origin


## 쓰러진다. at_once면 이미 누워 있는 모습에서 시작한다
func fall(at_once := false) -> void:
	fallen = true
	_gesture = ""
	if at_once:
		_lying = 1.0
		_still = float(lifeless)


func rise() -> void:
	fallen = false
	lifeless = false
	_still = 0.0


func is_lying() -> bool:
	return _lying > 0.0


func _process(delta: float) -> void:
	if skeleton == null:
		return
	_owed += delta
	_skipped += 1
	var rest := 5 if asleep else maxi(lag, _unwatched())
	if _skipped <= rest:   # 멀리 있는 사람은 몇 장에 한 번만 움직인다
		_finish_voice()
		return
	delta = minf(_owed, 0.05 * (1 + rest))
	_owed = 0.0
	_skipped = 0
	if asleep or not skeleton.is_visible_in_tree():
		_finish_voice()
		if walk:
			walk.drift_along(delta)
		return
	if _still >= 1.0 and _lying >= 1.0:   # 더는 움직이지 않는다
		return
	_time += delta * (1.0 - _still)
	_lying = move_toward(_lying, float(fallen), delta * nimble / (FALL_TIME if fallen else RISE_TIME))
	if lifeless:
		_still = move_toward(_still, 1.0, delta / 2.5)
	_turns.clear()
	for bone: String in _rest_pose:
		_turns[bone] = _rest_pose[bone]
	_stand_easy(delta)
	_breathe()
	_shift_weight()
	if walk:
		walk.move(delta)
	_play_gesture(delta)
	_gaze(delta)
	_heed(delta)
	_speak(delta)
	if bowed > 0.0:
		add("neck", Vector3(6.0 * bowed, 0, 0))
		add("head", Vector3(7.0 * bowed, 0, 0))
		if bowed > 0.5:
			_idle_look = Vector2(_face_yaw - 4.0, _face_pitch + 24.0)
			_idle_wait = 0.6
	if sip > 0.0:
		add("neck", Vector3(-7.0 * sip, 0, 0))
		add("head", Vector3(-11.0 * sip, 0, 0))
	_face(delta)
	if hurt > 0.01 and _lying <= 0.0:
		_stoop()
	if _lying > 0.0:
		_lie_down()
	for bone: String in _turns:
		_apply(bone, _turns[bone])
	if walk:
		walk.place_legs(_turns.get("hips", Vector3.ZERO), delta)
	for side: String in _hands:
		_reach(side, _hands[side], 1.0)
	for side: String in grasp:
		_reach(side, grasp[side], (1.0 - _lying) * (1.0 - hurt * slack))
	_show_face()


## 뼈대를 다 움직인 다음에 부른다. 표정은 고개가 돌아간 만큼 돌려서 더해야 한다
func _show_face() -> void:
	if _faces.is_empty():
		return
	var head: int = _bones["head"]
	var turn := (skeleton.get_bone_global_pose(head).basis * skeleton.get_bone_global_rest(head).basis.inverse()).get_rotation_quaternion()
	for node in _faces:
		if node.has_meta("face"):
			FaceBook.show(node, _values, build, turn)
			continue
		for i in node.mesh.get_blend_shape_count():
			node.set_blend_shape_value(i, _values.get(String(node.mesh.get_blend_shape_name(i)), 0.0))


## 손이 정한 자리를 쥐도록 어깨와 팔꿈치, 손목을 돌린다. 팔꿈치는 아래쪽 바깥으로 굽는다
func _reach(side: String, hold: Dictionary, free: float) -> void:
	var out := 1.0 if side == "left" else -1.0
	var mirror := Vector3(out, 1, 1)
	var grip := GRIP * mirror
	var fingers := FINGERS * mirror
	var middle := PALM * mirror
	var arm: int = _bones[side + "_arm"]
	var elbow: int = _bones[side + "_elbow"]
	var hand: int = _bones[side + "_hand"]
	var much: float = hold.get("much", 1.0) * free
	var rest := skeleton.get_bone_global_rest(hand).basis
	var now := skeleton.get_bone_global_pose(hand)
	var turn := (now.basis * rest.inverse()).orthonormalized()
	var at: Vector3 = (now.origin + turn * middle).lerp(hold.at, much)
	var along: Vector3 = turn * grip
	if hold.has("along"):
		along = along.slerp(hold.along.normalized(), much)
	hold.held_at = at
	hold.held_along = along
	var upper := skeleton.get_bone_global_rest(arm).origin.distance_to(skeleton.get_bone_global_rest(elbow).origin)
	var lower := skeleton.get_bone_global_rest(elbow).origin.distance_to(skeleton.get_bone_global_rest(hand).origin)
	for i in 2:
		var shoulder := skeleton.get_bone_global_pose(arm).origin
		var forearm := skeleton.get_bone_global_pose(hand).origin - skeleton.get_bone_global_pose(elbow).origin
		if hold.has("along"):
			turn = _frame(along, forearm) * _frame(grip, fingers).inverse()
		else:
			turn = Basis(Quaternion(fingers.normalized(), forearm.normalized())).slerp(turn, 0.5)
		var way := at - turn * middle - shoulder
		var far := clampf(way.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.998)
		hold.held_at = at - way.normalized() * maxf(way.length() - far, 0.0) * much      # 팔이 모자라면 쥔 것도 닿는 데까지만 간다
		way = way.normalized()
		var near := (upper * upper + far * far - lower * lower) / (2.0 * far)
		var pole := Vector3(hold.get("wide", 0.45) * out, -1.0, -0.35)       # 팔꿈치가 벌어지는 쪽
		pole = (pole - way * pole.dot(way)).normalized()
		_aim(arm, elbow, shoulder + way * near + pole * sqrt(maxf(upper * upper - near * near, 0.0)))
		_aim(elbow, hand, shoulder + way * far)
	_turn_to(hand, turn * rest)
	hold.held = palm(side)


## 지금 손바닥의 자리. 모델의 좌표이고, x는 새끼손가락에서 집게손가락 쪽, y는 손바닥이 보는 쪽이다
func palm(side: String) -> Transform3D:
	var out := 1.0 if side == "left" else -1.0
	var hand: int = _bones[side + "_hand"]
	var now := skeleton.get_bone_global_pose(hand)
	var turn := (now.basis * skeleton.get_bone_global_rest(hand).basis.inverse()).orthonormalized()
	var thumb := turn * (GRIP * Vector3(out, 1, 1))
	var face := ((turn * (FINGERS * Vector3(out, 1, 1))).cross(thumb) * out).normalized()
	return Transform3D(Basis(thumb, face, thumb.cross(face)), now.origin + turn * (PALM * Vector3(out, 1, 1)))


## 지금 어깨의 자리. 모델의 좌표
func shoulder(side: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[side + "_arm"]).origin


## 어깨에서 그 자리까지 팔이 넉넉히 닿는가. 모델의 좌표
func can_reach(side: String, at: Vector3) -> bool:
	var length := 0.0
	var last := skeleton.get_bone_global_rest(_bones[side + "_arm"]).origin
	for joint: String in ["_elbow", "_hand"]:
		var next := skeleton.get_bone_global_rest(_bones[side + joint]).origin
		length += last.distance_to(next)
		last = next
	return skeleton.get_bone_global_pose(_bones[side + "_arm"]).origin.distance_to(at) < length * 1.06


static func _frame(first: Vector3, second: Vector3) -> Basis:
	var x := first.normalized()
	var y := (second - x * second.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## 다음 관절이 그 자리에 오도록 뼈를 돌린다
func _aim(bone: int, tip: int, goal: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	var swing := Quaternion((skeleton.get_bone_global_pose(tip).origin - pose.origin).normalized(), (goal - pose.origin).normalized())
	_turn_to(bone, Basis(swing) * pose.basis)


func _turn_to(bone: int, basis: Basis) -> void:
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis
	skeleton.set_bone_pose_rotation(bone, (parent.inverse() * basis).get_rotation_quaternion())


## 다친 옆구리를 감싸고 구부정하게 선다
func _stoop() -> void:
	add("spine_1", Vector3(7.0, 0, 3.0) * hurt)
	add("spine_2", Vector3(6.0, 0, 3.0) * hurt)
	add("neck", Vector3(-6.0, 0, 0) * hurt)
	if _gesture.is_empty():
		add("right_arm", Vector3(-12.0, 26.0, 4.0) * hurt)
		add("right_elbow", Vector3(-62.0, 36.0, 0) * hurt)


## 무릎이 꺾이고 뒤로 눕는다. 서 있는 자세에서 누운 자세로 옮겨 간다
func _lie_down() -> void:
	var flat := smoothstep(0.30, 1.0, _lying)
	for bone: String in _turns:
		if bone in ["left_eye", "right_eye"]:
			_turns[bone] *= 1.0 - _still
		elif bone in ["neck", "head"]:
			_turns[bone] *= lerpf(1.0, 0.55, flat) * (1.0 - _still)
		else:
			_turns[bone] *= 1.0 - 0.8 * flat
	var buckle := sin(PI * clampf(_lying / 0.8, 0.0, 1.0))   # 꺾이는 동안 몸이 앞으로 접힌다
	add("spine_1", Vector3(16.0 * buckle, 0, 0))
	add("spine_3", Vector3(12.0 * buckle - 3.0 * flat, 0, 0))
	add("neck", Vector3(14.0 * buckle - 4.0 * flat, 0, 0))
	add("head", Vector3(-7.0 * flat, 22.0 * _still, 5.0 * _still))
	var pain := (1.0 - _still) * flat
	add("spine_2", Vector3(_drift(0.9, 21.0) * 2.0, _drift(0.7, 22.0) * 3.0, 0) * pain)
	add("neck", Vector3(0, _drift(0.6, 23.0) * 9.0, 0) * pain)
	# 왼팔은 옆으로 떨어지고, 오른손은 숨이 붙어 있는 동안 배를 누른다
	add("left_arm", Vector3(6.0, 0, 38.0) * flat)
	add("left_elbow", Vector3(-24.0, 0, 0) * flat)
	add("right_arm", Vector3(-6.0, 0, -30.0) * flat * _still + Vector3(-10.0, 22.0, -8.0) * pain)
	add("right_elbow", Vector3(-16.0, 0, 0) * flat * _still + Vector3(-70.0, 48.0, 0) * pain)


## 이번 프레임에 뼈를 더 돌린다
func add(bone: String, turn: Vector3) -> void:
	_turns[bone] = _turns.get(bone, Vector3.ZERO) + turn


func _apply(bone: String, turn: Vector3) -> void:
	var angle := deg_to_rad(turn.length())
	spin(bone, Quaternion.IDENTITY if angle < 1e-5 else Quaternion(turn.normalized(), angle))


## 모델 축의 회전을 뼈의 축으로 바꿔 넣는다. 뼈의 y, z축은 모델의 -z, y축이다.
func spin(bone: String, turn: Quaternion) -> void:
	skeleton.set_bone_pose_rotation(_bones[bone], _rests[bone].basis.get_rotation_quaternion() * Quaternion(turn.x, -turn.z, turn.y, turn.w))


## 주기가 서로 어긋나는 느린 흔들림. 같은 움직임이 되풀이되어 보이지 않는다. -1~1
func _drift(speed: float, offset: float) -> float:
	var t := _time * speed + offset * 17.0
	return sin(t) * 0.55 + sin(t * 0.61 + offset * 5.0) * 0.3 + sin(t * 1.73 + offset * 3.0) * 0.15


func _breathe() -> void:
	# 들숨은 짧고 날숨은 길다
	var phase := fmod(_time / 4.1, 1.0)
	var air := smoothstep(0.0, 0.40, phase) * (1.0 - smoothstep(0.46, 0.98, phase))
	air *= 1.0 + 1.6 * maxf(hurt, _lying)
	add("spine_2", Vector3(-0.7 * air, 0, 0))
	add("spine_3", Vector3(-1.1 * air, 0, 0))
	add("neck", Vector3(1.0 * air, 0, 0))
	add("left_shoulder", Vector3(0, 0, 1.5 * air))
	add("right_shoulder", Vector3(0, 0, -1.5 * air))
	add("left_arm", Vector3(0.8 * air, 0, -0.7 * air))
	add("right_arm", Vector3(0.8 * air, 0, 0.7 * air))


## 오래 서 있으면 손을 모으거나 허리에 얹었다가 편하게 내린다. 걷거나 몸짓을 하거나 무엇을 쥐면 바로 푼다
func _stand_easy(delta: float) -> void:
	if waist.is_empty():
		return
	if _act:
		_act_time += delta
		_hands = PersonActs.at(_act, _act_time, waist)
		if rest_hands and _hands:
			_lift_from_rest()
		if _hands.is_empty() or _gripping():
			_act = ""
			_hands = {}
		_habit_much = 0.0
		_habit_wait = maxf(_habit_wait, 1.0)
		return
	if rest_hands:
		_habit_much = 0.0
		_hands = rest_hands.duplicate(true)
		for side: String in _hands:
			_hands[side].much = smoothstep(0.55, 1.0, walk.sitting)
		return
	var free := _gesture.is_empty() and grasp.is_empty() and _lying <= 0.0 and hurt < 0.1 and (walk == null or walk.pace < 0.05)
	_habit_wait -= delta
	if _habit_wait <= 0.0 and _habit_much <= 0.0 and free and habits:
		_habit = habits.pick_random()
		_habit_wait = randf_range(9.0, 24.0)
	var wanted := free and _habit != "" and _habit_wait > 0.0
	_habit_much = move_toward(_habit_much, float(wanted), delta / (1.1 if free else 0.35))
	_hands.clear()
	if _habit_much <= 0.0:
		if _habit_wait <= 0.0:
			_habit = ""
		return
	var size: float = waist[3] / 0.909
	var much := smoothstep(0.0, 1.0, _habit_much)
	match _habit:
		"clasp":                 # 배 앞에 두 손을 모은다
			_hands.left = {at = Vector3(0.035 * size, waist[3] + 0.080 * size, waist[0] + 0.008), much = much, fist = 0.25}
			_hands.right = {at = Vector3(-0.030 * size, waist[3] + 0.070 * size, waist[0] + 0.030), much = much, fist = 0.25}
		"hip":                   # 한 손을 허리에 얹는다
			_hands.right = {at = Vector3(-waist[2] + 0.004, waist[3] + 0.120 * size, 0.020), much = much, fist = 0.3}
		"cross":                 # 팔짱을 낀다
			_hands.left = {at = Vector3(-0.090 * size, waist[3] + 0.260 * size, waist[0] + 0.060), along = Vector3(0.1, 1.0, -0.5), much = much, fist = 0.5}
			_hands.right = {at = Vector3(0.090 * size, waist[3] + 0.225 * size, waist[0] + 0.105), along = Vector3(-0.1, 1.0, -0.5), much = much, fist = 0.5}
		"belt":                  # 두 손을 허리춤에 건다
			_hands.left = {at = Vector3(0.138 * size, waist[3] + 0.050 * size, waist[0] - 0.052), much = much, fist = 0.55}
			_hands.right = {at = Vector3(-0.138 * size, waist[3] + 0.050 * size, waist[0] - 0.052), much = much, fist = 0.55}
		"behind":                # 뒷짐을 진다
			_hands.left = {at = Vector3(0.030 * size, waist[3] + 0.040 * size, waist[1] - 0.058), much = much, fist = 0.3}
			_hands.right = {at = Vector3(-0.030 * size, waist[3] + 0.020 * size, waist[1] - 0.078), much = much, fist = 0.3}


## 놓을 수 없는 것을 쥐고 있는가. 잔에 손만 얹고 있을 때는 손짓을 해도 된다
func _gripping() -> bool:
	return grasp.values().any(func(hold: Dictionary) -> bool: return not hold.get("light", false))


## 멀리서 보던 자세 그대로 이어받는다
func take_stance(habit: String) -> void:
	_habit = habit
	_habit_much = 1.0 if habit else 0.0
	_habit_wait = randf_range(5.0, 14.0)


## 앉아서 하는 손짓은 무릎이나 탁자에 놓인 손에서 시작한다
func _lift_from_rest() -> void:
	for side: String in rest_hands:
		var from: Dictionary = rest_hands[side]
		if not _hands.has(side):
			_hands[side] = from.duplicate()
			_hands[side].much = 1.0
			continue
		var hold: Dictionary = _hands[side]
		var goal: Vector3 = hold.at + Vector3(0, walk.hips.y + 0.05, 0.02)
		goal.y = maxf(goal.y, from.at.y + 0.02)
		hold.at = from.at.lerp(goal, hold.much)
		hold.along = from.along.slerp(hold.get("along", from.along).normalized(), hold.much)
		hold.fist = lerpf(from.get("fist", 1.0), hold.fist, hold.much)
		hold.much = 1.0


func _shift_weight() -> void:
	# 엉덩이를 옮긴 만큼 다리를 기울여 발은 제자리에 둔다
	var side := _drift(0.42, 0.3) * 0.016
	var fore := _drift(0.55, 1.7) * 0.007
	var rest: Transform3D = _rests["hips"]
	var shift := Vector3(side, 0, fore)
	if walk:
		shift = shift * (1.0 - walk.pace) + walk.hips
	skeleton.set_bone_pose_position(_bones["hips"], rest.origin + shift if _lying <= 0.0 else walk.lay_hips(rest.origin + shift, _lying))
	var lean := Vector3(rad_to_deg(fore / LEG), 0, -rad_to_deg(side / LEG))
	for leg in ["left", "right"] if walk == null else []:
		add(leg + "_leg", lean)
		add(leg + "_foot", -lean)
	add("spine_1", Vector3(_drift(0.37, 2.2) * 0.8, _drift(0.31, 3.1) * 1.4, side * 60.0))
	add("spine_3", Vector3(0, _drift(0.23, 4.4) * 1.2, -side * 45.0))
	add("left_arm", Vector3(_drift(0.6, 5.0) * 1.3, 0, _drift(0.4, 6.0) * 0.8))
	add("right_arm", Vector3(_drift(0.55, 7.0) * 1.3, 0, _drift(0.45, 8.0) * 0.8))
	add("left_elbow", Vector3(_drift(0.5, 9.0) * 2.0, 0, 0))
	add("right_elbow", Vector3(_drift(0.47, 10.0) * 2.0, 0, 0))
	_curl_fingers()


## 손가락을 굽힌다. 몇 걸음 떨어진 사람은 쥔 정도가 바뀔 때만 다시 굽힌다
func _curl_fingers() -> void:
	var held := {}
	var grip := Vector2.ZERO
	for hand: String in HANDS:
		held[hand] = grasp.get(hand, _hands.get(hand, {}))
		grip[HANDS[hand].index] = 0.0 if held[hand].is_empty() else held[hand].get("fist", 1.0) * held[hand].get("much", 1.0) + 0.001
	if _coarse and _gesture.is_empty() and _lying <= 0.0 and absf(grip.x - _gripped.x) + absf(grip.y - _gripped.y) < 0.02:
		for bone in _rest_fingers:
			_turns.erase(bone)
		return
	_gripped = grip
	for hand: String in HANDS:
		var kept: Dictionary = held[hand]
		var tight: float = kept.get("fist", 1.0) * kept.get("much", 1.0)
		if tight > 0.4 and not kept.is_empty() and _thumbs.has(hand):
			for i in 3:         # 엄지는 자루를 넘어 손가락 위에 얹힌다
				add(HANDS[hand].thumb[i], _thumbs[hand] * [0.45, 0.33, 0.22][i] * tight)
		var q: float = HANDS[hand].out
		var finger_offset := 0.0
		for bones: Array in HANDS[hand].fingers:
			finger_offset += 0.35
			var curl := 13.0 + finger_offset * 5.0 + _drift(0.5, finger_offset + q) * 4.0
			var first := Vector3(0, 0, -q * curl * 0.6)
			var second := Vector3(0, 0, -q * curl)
			if not kept.is_empty():     # 손가락이 자루를 감싼다
				var across := Vector3(0.30 * q, 0.36, 0.88) * -q * tight
				first += across * 52.0
				second += across * 72.0
				add(bones[2], across * 48.0)
			add(bones[0], first)
			add(bones[1], second)


## 보고 있지 않은 사람은 드문드문 움직인다. 화면에 들어오면 그 장부터 바로 움직인다. 돌려주는 것은 건너뛸 장 수
func _unwatched() -> int:
	_coarse = false
	if always_seen:
		return 0
	if skeleton.get_viewport() != skeleton.get_tree().root:
		return 0
	var at := skeleton.global_position + Vector3(0, 0.9, 0)
	var seen := Seen.is_seen(at, 1.6, skeleton)
	var away := at.distance_to(Seen.eye)
	if away < NEARBY:
		return 0
	_coarse = away > COARSE
	var walks := walk != null and walk.pace > 0.05
	if not seen:
		return 1 if walks or _talking else 3
	var thrift: int = Quality.frugal
	if thrift > 0 and away > (22.0 if thrift == 1 else 13.0):      # 걸음은 두 장에 한 번이어도 멀리서는 티가 나지 않는다
		return thrift
	return int(away > HALF[thrift] and not walks and not _talking and grasp.is_empty() and _gesture.is_empty() and song_at < 0.0)


func _play_gesture(delta: float) -> void:
	if _gesture.is_empty():
		return
	_gesture_time += delta
	var keys: Array = _moves[_gesture]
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
		var rest: Vector3 = _rest_pose.get(bone, Vector3.ZERO)
		var from: Vector3 = keys[k][1].get(bone, rest)
		var to: Vector3 = keys[k + 1][1].get(bone, rest)
		add(bone, from.lerp(to, part) - rest)


func _gaze(delta: float) -> void:
	var goal := _idle_look
	if looking:
		var way := skeleton.global_transform.affine_inverse() * target - _eyes_now()
		goal = Vector2(rad_to_deg(atan2(way.x, way.z)), rad_to_deg(-atan2(way.y, Vector2(way.x, way.z).length())))
		if absf(goal.x - _face_yaw) > 100.0:   # 등 뒤까지 돌아보지는 않는다
			goal = Vector2(_face_yaw, _face_pitch)
	else:
		_idle_wait -= delta
		if _idle_wait <= 0.0:
			_idle_wait = randf_range(2.2, 6.0)
			_idle_look = Vector2(_face_yaw + randf_range(-34, 30), _face_pitch + randf_range(-6, 9))
	goal.x = clampf(goal.x, _face_yaw - TURN_LIMIT, _face_yaw + TURN_LIMIT)
	goal.y = clampf(goal.y, -28.0, 34.0)
	# 고개는 무게가 있어 천천히 붙고, 눈은 먼저 가 있다
	# 멀리 있는 사람은 드문드문 움직이므로, 시간이 길어도 튀지 않게 용수철을 정확히 푼다
	var pull := sqrt(34.0 if looking else 14.0)
	var off := _look - goal
	var drift := _look_speed + off * pull
	var fade := exp(-pull * delta)
	_look = goal + (off + drift * delta) * fade
	_look_speed = (_look_speed - drift * pull * delta) * fade
	var turn := _look - Vector2(_face_yaw, _face_pitch)
	var wobble := Vector2(_drift(0.7, 12.0) * 1.1, _drift(0.8, 13.0) * 0.8)
	turn += wobble
	add("spine_2", Vector3(0, turn.x * 0.08, 0))
	add("spine_3", Vector3(turn.y * 0.05, turn.x * 0.14, 0))
	add("neck", Vector3(turn.y * 0.35, turn.x * 0.30, -turn.x * 0.03))
	add("head", Vector3(turn.y * 0.60, turn.x * 0.48, turn.x * 0.05 + _drift(0.33, 14.0) * 1.2))
	# 눈은 한 점에 멈춰 있지 않고 조금씩 튄다
	_dart_wait -= delta
	if _dart_wait <= 0.0:
		_dart_wait = randf_range(0.35, 1.6)
		_dart = Vector2(randfn(0, 1.1), randfn(0, 0.8)) * (1.0 if looking else 2.2)
	var left := (goal - _look - wobble + _dart).clamp(Vector2(-27, -15), Vector2(27, 17))
	_eye = _eye.lerp(left, 1.0 - exp(-28.0 * delta))
	for bone in ["left_eye", "right_eye"]:
		add(bone, Vector3(_eye.y, _eye.x, 0))


func _speak(delta: float) -> void:
	var goal := {"open": 0.0, "wide": 0.0, "round": 0.0}
	if song_at >= 0.0 and not _talking:
		song_at += delta
		var beat := int(song_at * MOUTH_RATE)
		if beat < _open.length():
			goal = _mouth_at(beat, _open[beat].to_int() / 9.0)
			add("head", Vector3(-3.0 + sin(song_at * TAU / 1.525) * 2.0, 0, sin(song_at * TAU / 3.05) * 4.5))
		else:
			song_at = -1.0
	if _talking:
		if not _voice.playing:
			_talking = false
			finished_talking.emit()
		else:
			var at := int((_voice.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) * MOUTH_RATE + 1.0)
			if at >= 0 and at < _open.length():
				var much := _open[at].to_int() / 9.0
				if much > 0.75 and _loud < 0.45 and _accent < 0.05 and randf() < 0.55:      # 힘주는 말마디에서 눈썹이 들린다
					_accent = randf_range(0.25, 0.6)
				_loud = much
				goal = _mouth_at(at, much)
				add("head", Vector3(-much * 1.6 + _drift(3.1, 15.0) * 1.2, _drift(2.3, 16.0) * 1.4, _drift(1.9, 17.0) * 1.0))
	for shape: String in _mouth:
		_mouth[shape] = lerpf(_mouth[shape], goal[shape], 1.0 - exp(-22.0 * delta))


func _mouth_at(at: int, much: float) -> Dictionary:
	match _shape[at]:
		"a": return {"open": 0.95 * much, "wide": 0.1 * much, "round": 0.0}
		"e": return {"open": 0.45 * much, "wide": 0.55 * much, "round": 0.0}
		"i": return {"open": 0.12 * much, "wide": 0.85 * much, "round": 0.0}
	return {"open": 0.22 * much, "wide": 0.0, "round": 0.85 * much}


## 입만 움직여 노래한다. 소리는 부르는 쪽이 낸다. from은 노래의 몇 초째부터인가
func sing(mouth: Dictionary, from := 0.0) -> void:
	hush()
	_shape = mouth.shape
	_open = mouth.open
	song_at = from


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
	_accent = move_toward(_accent, 0.0, delta * 1.3)
	var face_: Dictionary = PersonFeel.FACES[feel]
	var quick := 1.0 - exp(-delta * float(PersonFeel.SPEED.get(feel, 5.0)))
	for shape: String in _feels:
		_feels[shape] = lerpf(_feels[shape], face_.get(shape, 0.0), quick)
	var quiet := 1.0 - 0.45 * float(_talking)      # 말하는 동안에는 입 모양이 먼저다
	var grin: float = maxf(_smile * (1.0 - 0.5 * float(_talking)), _feels.grin * quiet) if _smile >= 0.0 else minf(_smile * 0.4, 0.0) + _feels.grin * quiet
	# 아무 일이 없어도 얼굴은 굳어 있지 않다. 눈썹과 입꼬리가 조금씩 움직인다
	_values["glad"] = _feels.glad * quiet
	_values["lift"] = clampf(_feels.lift + _accent * (1.0 - _feels.knit) + maxf(_drift(0.31, 31.0) - 0.45, 0.0) * 0.45, 0.0, 2.5)
	_values["knit"] = clampf(_feels.knit + _accent * _feels.knit * 0.4 + maxf(_drift(0.27, 33.0) - 0.55, 0.0) * 0.45, 0.0, 2.5)
	_values["sour"] = clampf(_feels.sour * quiet + maxf(_drift(0.23, 35.0) - 0.6, 0.0) * 0.4, 0.0, 1.0)
	_values["worry"] = _feels.worry
	shut = maxf(shut, maxf(0.30 * _lying, _still))
	_values["blink_l"] = clampf(maxf(shut, lid + ease), -0.1, 1.0)
	_values["blink_r"] = _values["blink_l"]
	_values["grin"] = grin
	for shape: String in _mouth:
		_values[shape] = _mouth[shape]
	_values["open"] = maxf(maxf(maxf(_values["open"], _feels.open), 0.10 * _lying + 0.08 * hurt), 0.45 * bare)
	_values["wide"] = maxf(maxf(_values["wide"], _feels.wide), 0.9 * bare)
	if sip > 0.0:         # 잔에 입을 대고 마신다
		_values["open"] = lerpf(_values["open"], 0.09, sip)
		_values["round"] = lerpf(_values["round"], 0.60, sip)
		for shape: String in ["wide", "grin", "glad"]:
			_values[shape] *= 1.0 - sip
		for eye: String in ["blink_l", "blink_r"]:
			_values[eye] = maxf(_values[eye], 0.42 * sip)
