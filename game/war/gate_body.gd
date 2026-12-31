class_name GateBody
extends OgreBody
## 성문의 문지기의 몸. 왼팔에 성문 한 짝을 방패로 들고 오른손에 빗장을 쥔다. 문이 부서지면 빗장을 두 손으로 쥔다.

const BIG := 1.42
## 문의 자리와 향하는 쪽: 걸을 때, 막을 때, 밀칠 때
const DOOR := [[Vector3(0.62, 1.10, 0.62), Vector3(0.62, 0.0, 0.78)], [Vector3(0.30, 1.16, 0.92), Vector3(0.12, 0.02, 0.99)], [Vector3(0.18, 1.14, 1.20), Vector3(0.0, 0.05, 1.0)]]

var awake := 0.0
var hurt := 0.0
var sunk := 0.0
var wall := 0.0                    ## 문을 앞으로 세운 정도
var push := 0.0                    ## 문으로 떠미는 정도
var bare_handed := false           ## 문을 잃었다
var _door: Node3D


func _size() -> float:
	return BIG


func _model_name() -> String:
	return "gatekeeper"


func _matter() -> ShaderMaterial:
	var made := RisenBody.matter("black", BIG)
	made.set_shader_parameter("dye", Vector3(0.115, 0.016, 0.014))
	made.set_shader_parameter("fire", Vector3(1.0, 0.42, 0.10))
	return made


func _make_held() -> Node3D:
	return RisenBody.piece("gatebar", _skin)


func setup(kind: String, holds: String, look: float) -> void:
	super(kind, holds, look)
	_door = RisenBody.piece("door", _skin)
	add_child(_door)
	for mesh: MeshInstance3D in _door.get_children():
		mesh.layers |= 2


func _process(delta: float) -> void:
	super(delta)
	hurt = move_toward(hurt, 0.0, delta * 3.0)
	for name: String in ["awake", "hurt", "sunk"]:
		_skin.set_shader_parameter(name, get(name))
	if body.skeleton == null or body.fallen or body.is_lying():
		body.grasp.erase("left")
		return
	var last: Dictionary = body.grasp.get("left", {})
	if bare_handed:
		var hold := {at = _held.transform * Vector3(0, 0, 0.42 * BIG), along = _held.basis.z, much = (1.0 - 0.6 * shaken) * smoothstep(0.1, 0.6, guard), wide = 1.1}
		hold.held_at = last.get("held_at", hold.at)
		hold.held_along = last.get("held_along", hold.along)
		body.grasp.left = hold
		return
	var spot: Vector3 = (DOOR[0][0] as Vector3).lerp(DOOR[1][0], wall).lerp(DOOR[2][0], push) * BIG
	var face: Vector3 = (DOOR[0][1] as Vector3).lerp(DOOR[1][1], wall).lerp(DOOR[2][1], push).normalized()
	if _swing:                     # 내려칠 때는 문이 옆으로 열린다
		var beat: float = _kind.hits[_swing]
		var open := sin(PI * clampf((_time - beat * 0.55) / (beat * 0.9), 0.0, 1.0)) * (1.0 - push)
		spot += Vector3(0.40, -0.05, -0.30) * open
		face = face.slerp(Vector3(0.9, 0.0, 0.43).normalized(), open * 0.7)
	var hold := {at = spot, along = Vector3(0.05, 0.99, 0.10).normalized(), much = 1.0 - 0.4 * shaken}
	hold.held_at = last.get("held_at", hold.at)
	hold.held_along = last.get("held_along", hold.along)
	body.grasp.left = hold
	_door.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), (hold.held_at as Vector3) + face * 0.10)


## 문이 부서져 떨어진다
func lose_door() -> void:
	if bare_handed:
		return
	bare_handed = true
	var at := _door.global_transform
	remove_child(_door)
	get_parent().get_parent().add_child(_door)
	_door.global_transform = at
	var ground := global_position.y + 0.10
	var tween := _door.create_tween().set_parallel()
	tween.tween_property(_door, "global_position", Vector3(at.origin.x, ground, at.origin.z) + global_basis.z * 1.3, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_door, "quaternion", Quaternion(Basis(global_basis.y.normalized(), global_rotation.y) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.05)), 0.75).set_ease(Tween.EASE_IN)
