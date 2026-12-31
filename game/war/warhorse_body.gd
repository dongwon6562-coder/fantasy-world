class_name WarhorseBody
extends FourBody
## 빈 기사가 탄 말. 흙과 뿌리로 빚은 몸에 옛 마갑을 둘렀다. 기사는 안장에 붙어 있고 창만 따로 움직인다.

const HAND := Vector3(-0.355, 2.00, 0.10)       ## 창을 쥔 손(모형 좌표)

var side := "black"
var awake := 1.0
var hurt := 0.0
var sunk := 0.0
var couch := 0.0                   ## 창을 눕혀 겨눈 정도
var aim := 0.0                     ## 겨눈 창끝을 내리는 각도
var _skin: ShaderMaterial
var _lance: Node3D


func _init() -> void:
	who = "horse"
	grown = 1.14


func _model() -> Node3D:
	var model: Node3D = load("res://war/models/warhorse.glb").instantiate()
	_skin = RisenBody.matter(side)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
		mesh.layers |= 2
		mesh.visibility_range_end = 240.0
	return model


func _ready() -> void:
	super()
	_lance = RisenBody.piece("lance", _skin)
	add_child(_lance)


func move(delta: float) -> void:
	super(delta)
	hurt = move_toward(hurt, 0.0, delta * 3.0)
	for name: String in ["awake", "hurt", "sunk"]:
		_skin.set_shader_parameter(name, get(name))
	var turned: Basis = _spin.get("spine_2", Basis())
	var way := Vector3(0.10, 0.93, 0.36).normalized().slerp(Vector3(0.10, -0.03 - aim, 1.0).normalized(), smoothstep(0.0, 1.0, couch))
	_lance.transform = Transform3D((turned * Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.95 else Vector3.BACK)).scaled(Vector3.ONE * size), carried("spine_2", HAND) * size)
	_lance.visible = fallen < 0.5
