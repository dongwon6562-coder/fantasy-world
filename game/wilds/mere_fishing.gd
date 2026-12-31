class_name MereFishing
extends Fishing
## 호숫가 마을의 남쪽 나루 끝에서 하는 낚시. 하는 법은 숲의 개울과 같고, 낚은 송어는 그물 주막의 마틸데가 산다.

const PIER := Vector3(826.6, -1.75, 675.2)


func _find_forest() -> Forest:
	return get_tree().get_first_node_in_group("forest")


func _place() -> void:
	position = PIER
	rotation.y = -PI / 2.0


func _memory() -> String:
	return "mere_fishing"


func _water(at: Vector3) -> Vector3:
	return Vector3(at.x, Wilds.here.plan.mere[3], at.z)


func _ring(at: Vector3, strength: float) -> void:
	forest.ring(at, strength, self, Wilds.here.plan.mere[3])


func _whose() -> String:
	return "마을 사람들이 함께 쓰는 낚싯대다. 찌가 쑥 가라앉으면 당기자."


func _first_words() -> String:
	return "송어를 낚았다! 그물 주막의 마틸데가 사 줄 것 같다."
