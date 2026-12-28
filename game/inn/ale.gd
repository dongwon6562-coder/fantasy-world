class_name Ale
extends Food
## 주점에서 산 맥주 한 잔. 들고 다니며 마시고, 두 잔째부터는 발밑이 조금 흔들린다.

const SIPS := 4
const HANDLE := -0.70            ## 손잡이가 오른쪽 뒤, 손 쪽을 본다
const AT := Vector3(-0.045, -0.005, 0.0)
const FIST := Vector3(0.0, -0.034, -0.008)       ## 주먹 쥔 손 모형에서 손잡이가 지나는 자리

var _mug: Node3D
var _arm: Node3D


func _init() -> void:
	origin = "bought"
	_mug = load("res://people/models/mug.glb").instantiate()
	PersonLook.dress(_mug, "lute")
	_mug.rotation.y = HANDLE
	_mug.position = AT
	add_child(_mug)
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "grip")
	for mesh: MeshInstance3D in arm.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 4   # light_spell.gd의 ARM_LAYER
	var fore := Vector3(0.50, 0.0, 0.866)            # 팔은 오른쪽 뒤로 뻗고 엄지가 위로 온다
	arm.basis = Basis(Vector3.DOWN, fore.cross(Vector3.DOWN), fore)
	arm.position = AT + Vector3(cos(HANDLE), 0, -sin(HANDLE)) * 0.080 + Vector3(0, 0.066, 0) - arm.basis * FIST
	add_child(arm)
	_arm = arm
	eaten = 0


func _show_eaten() -> void:
	if _mug == null:
		return
	var foam: Node3D = _mug.find_child("foam", true, false)
	foam.position.y = -0.085 * float(eaten) / SIPS
	foam.scale = Vector3(1.0, 1.0, 1.0) * lerpf(1.0, 0.96, float(eaten) / SIPS)


func show_hand(on: bool) -> void:
	_arm.visible = on


func is_gripped() -> bool:
	return true


func bites() -> int:
	return SIPS


func verb() -> String:
	return "마시기"


func taste() -> String:
	return "보리 맥주. 쌉쌀하고, 거품에서 빵 냄새가 난다."


func filling() -> float:
	return 0.03


func healing() -> float:
	return 0.0


func sounds() -> Array:
	return ["res://kitchen/sounds/sip.ogg", ""]


func has_crumbs() -> bool:
	return false


func brings_hand() -> bool:
	return true


func leave_in(eater: Node3D) -> void:
	eater.merry += 1.0
	if eater.merry > 1.4 and eater.merry <= 2.4:
		get_tree().call_group("notice", "tell", "볼이 따뜻하다. 등불이 조금 흔들려 보인다.")


func remember() -> Dictionary:
	return {kind = "ale", eaten = eaten}


static func revive(kept: Dictionary) -> Food:
	var ale := Ale.new()
	ale.eaten = clampi(int(kept.get("eaten", 0)), 0, SIPS - 1)
	return ale
