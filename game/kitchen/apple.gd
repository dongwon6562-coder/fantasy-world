class_name Apple
extends Food
## 날로 먹는 사과. 베어 문 만큼 모형이 바뀐다.

const BITES := 3

var _models: Array[Node3D] = []


func _init() -> void:
	origin = "bought"
	for i in BITES:
		_models.append(Kit.piece("bitten%d" % i, "apple"))
		_models[i].rotation = Vector3(0, -PI * 0.62, 0)      # 베어 문 자리가 보이게
		add_child(_models[i])
	eaten = 0


func _show_eaten() -> void:
	for i in _models.size():
		_models[i].visible = i == eaten


func filling() -> float:
	return 0.05


func remember() -> Dictionary:
	return {kind = "apple", eaten = eaten}


static func revive(kept: Dictionary) -> Food:
	var apple := Apple.new()
	apple.eaten = clampi(int(kept.get("eaten", 0)), 0, BITES - 1)
	return apple
