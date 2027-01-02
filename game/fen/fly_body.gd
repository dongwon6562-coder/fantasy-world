class_name FlyBody
extends Node3D
## 큰잠자리의 몸. 가슴이 원점이고, 날개 넷은 앞뒤가 엇갈려 떤다. 모형은 art/beasts/fen_beasts.py

static var _wing_look: ShaderMaterial

var thrust := 0.0                ## 앞으로 내닫는 정도. 몸을 눕히고 꼬리를 곧게 편다
var bank := 0.0                  ## 옆으로 기우는 정도
var beat := 1.0                  ## 날갯짓. 0이면 앉아 쉰다
var curl := 0.0                  ## 꼬리를 말아 쏘는 정도
var hurt := 0.0

var _skin: ShaderMaterial
var _eye: ShaderMaterial
var _trunk := Node3D.new()
var _tail := Node3D.new()
var _wings: Array[Node3D] = []
var _time := randf() * 9.0


func _ready() -> void:
	_skin = RiverLook.look(34.0, 0.25, Color(0.10, 0.46, 0.40))
	_eye = RiverLook.look(90.0, 0.35, Color(0.04, 0.09, 0.06))
	_eye.set_shader_parameter("glow", 0.03)
	if _wing_look == null:
		_wing_look = ShaderMaterial.new()
		_wing_look.shader = load("res://fen/wing.gdshader")
	add_child(_trunk)
	for key: String in ["fly_body", "fly_legs", "fly_eyes"]:
		_trunk.add_child(RiverLook.node("fly", key, _eye if key == "fly_eyes" else _skin, 160.0, key == "fly_body"))
	_tail.position = Vector3(0, -0.02, -0.17)
	_tail.add_child(RiverLook.node("fly", "fly_tail", _skin, 160.0))
	_trunk.add_child(_tail)
	for i in 4:
		var wing := Node3D.new()
		wing.position = Vector3(0.05 * (1 if i % 2 else -1), 0.075, 0.04 if i < 2 else -0.085)
		var sheet := RiverLook.node("fly", "fly_wing" if i < 2 else "fly_wing_low", _wing_look, 120.0, false)
		sheet.scale.x = 1.0 if i % 2 else -1.0
		sheet.rotation.y = (0.16 if i < 2 else -0.13) * (1 if i % 2 else -1)
		wing.add_child(sheet)
		_trunk.add_child(wing)
		_wings.append(wing)


func pose(delta: float) -> void:
	_time += delta
	_trunk.rotation = Vector3(0.10 + 0.34 * thrust + 0.03 * sin(_time * 2.3), 0, -bank * 0.7)
	_trunk.position.y = 0.03 * sin(_time * 3.1) * beat
	_tail.rotation = Vector3(-0.16 - 0.06 * thrust + 0.05 * sin(_time * 1.7) - 1.15 * curl, 0.06 * sin(_time * 2.1) + bank * 0.25, 0)
	for i in 4:
		var side := 1.0 if i % 2 else -1.0
		var flap := sin(_time * 61.0 + (0.0 if i < 2 else 2.2)) * 0.42 * beat
		_wings[i].rotation = Vector3(0.10 * cos(_time * 61.0) * beat, 0, side * (0.10 + flap - 0.12 * (1.0 - beat)))
	_wing_look.set_shader_parameter("light", clampf(Day.light + 0.12, 0.0, 1.0))
	_skin.set_shader_parameter("hurt", hurt)
	hurt = move_toward(hurt, 0.0, delta * 3.0)
