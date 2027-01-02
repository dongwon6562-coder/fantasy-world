class_name Falcon
extends Node3D
## 사냥매. 장갑 위에 앉은 몸과 날개를 편 몸 두 벌을 바꿔 가며 보인다. 네 배로 빚은 모형이라 4분의 1로 줄인다(art/beasts/plumed.py).

const SMALL := 0.26

var flying := false
var fold := 0.0                  ## 날개를 접은 정도(내리꽂을 때 1)
var beat := 1.0                  ## 날갯짓의 세기. 0이면 미끄러진다
var bank := 0.0                  ## 기운 정도
var grow := 1.0                  ## 멀리 있어도 알아보게 키우는 만큼(매사냥)
var glance := 0.0                ## 앉아서 고개를 돌린 정도

var _sit: Node3D
var _fly: Node3D
var _bones: Skeleton3D
var _head: Skeleton3D
var _phase := randf() * TAU
var _time := randf() * 9.0
var _turn := 0.0
var _turn_to := 0.0
var _next := 0.0


func _ready() -> void:
	_sit = _dress("falconsit")
	_fly = _dress("falcon")
	_head = _sit.find_children("*", "Skeleton3D", true, false)[0]
	_bones = _fly.find_children("*", "Skeleton3D", true, false)[0]
	_show()


func _dress(what: String) -> Node3D:
	var model: Node3D = load("res://beasts/models/%s.glb" % what).instantiate()
	model.scale = Vector3.ONE * SMALL
	PlumeLook.dress(model, "falcon", 420.0)
	add_child(model)
	return model


func _show() -> void:
	_sit.visible = not flying
	_fly.visible = flying


func _process(delta: float) -> void:
	_time += delta
	if flying != _fly.visible:
		_show()
	if flying:
		_phase += delta * TAU * lerpf(2.2, 5.2, beat)
		var wave := sin(_phase) * beat * (1.0 - fold)
		var lag := sin(_phase - 0.9) * beat * (1.0 - fold)
		for side: float in [1.0, -1.0]:
			var tail := "l" if side > 0.0 else "r"
			_bend(_bones, "wing_a_" + tail, Vector3(0.0, side * 0.95 * fold, side * (0.10 + 0.50 * wave - 0.12 * fold)))
			_bend(_bones, "wing_b_" + tail, Vector3(0.0, side * -1.15 * fold, side * (0.05 + 0.30 * lag)))
			_bend(_bones, "wing_c_" + tail, Vector3(0.0, side * 1.25 * fold, side * (0.04 + 0.34 * lag)))
		_fly.position.y = -0.03 * wave
		_fly.rotation.z = bank
		_fly.scale = Vector3.ONE * SMALL * grow
	else:
		_next -= delta
		if _next < 0.0:              # 매는 고개를 뚝뚝 끊어 돌린다
			_next = randf_range(0.5, 2.6)
			_turn_to = clampf(glance + randf_range(-0.9, 0.9), -1.2, 1.2)
		_turn = lerpf(_turn, _turn_to, 1.0 - exp(-16.0 * delta))
		_bend(_head, "head", Vector3(0.10 * sin(_time * 0.7), _turn, 0.06 * sin(_time * 1.3)))


func _bend(bones: Skeleton3D, bone: String, turn: Vector3) -> void:
	var i := bones.find_bone(bone)
	var rest := bones.get_bone_global_rest(i).basis
	var up := bones.get_bone_parent(i)
	var above := bones.get_bone_global_rest(up).basis if up >= 0 else Basis()
	bones.set_bone_pose_rotation(i, (above.inverse() * Basis.from_euler(turn) * rest).get_rotation_quaternion())


static func needs() -> PackedStringArray:
	return PackedStringArray(["res://beasts/models/falcon.glb", "res://beasts/models/falconsit.glb"])
