class_name WildGather
extends Gather
## 벌판과 깊은 숲, 새 땅에 나는 버섯과 산딸기와 향초. 큰 나무 밑에 버섯, 울타리 곁에 산딸기, 물가에 향초가 난다.
## 자리는 심어 둔 나무에서 늘 같은 차례로 고르므로 저장에는 딴 날만 남는다.

const UNDER := {"elder_a": ["bolete", 7], "elder_b": ["flyagaric", 11], "oak_a": ["chanterelle", 9], "oak_b": ["bolete", 9], "hedge": ["berry", 23]}      ## 무엇 곁에 무엇이, 몇 그루에 하나씩
const BANK := 27                 ## 물가의 향초는 물길의 점 이만큼마다 하나씩(점은 2m)


func _sow() -> void:
	forest = get_node("../../Forest")
	for tree: String in UNDER:
		var numbers: PackedFloat32Array = Wilds.here.plants.get(tree, PackedFloat32Array())
		var kind: String = UNDER[tree][0]
		for i in range(0, numbers.size() / 6, UNDER[tree][1]):
			var turn := fmod(i * 2.399, TAU)
			var out := Vector2(cos(turn), sin(turn)) * (1.7 if kind != "berry" else 1.5)
			_add("%s %s%d" % [kind, tree, i], Vector2(numbers[i * 6], numbers[i * 6 + 2]) + out, turn)
	for water: String in Wilds.here.plan.waters:
		var half: float = Wilds.here.plan.waters[water][0]
		var line: Array = Wilds.here.plan.waters[water][1]
		for i in range(30, line.size() - 6, BANK * 3):       # 물길은 2m마다 x, 물의 높이, z
			var here := Vector2(line[i], line[i + 2])
			var side := (Vector2(line[i + 3], line[i + 5]) - here).normalized().orthogonal() * (1.0 if i % 2 else -1.0)
			for k in 14:          # 물을 벗어난 첫 자리
				var at := here + side * (half + 0.6 * k)
				if Wilds.height(at.x, at.y) > line[i + 1] + 0.12:
					_add("thyme %s%d" % [water, i], at, i * 1.7)
					break


func _add(key: String, at: Vector2, turn: float) -> void:
	var p := Wilds.on(at.x, at.y)
	if not Wilds.AREA.grow(-20.0).has_point(at) or absf(Wilds.height(at.x + 1.0, at.y) - p.y) > 0.6 or absf(Wilds.height(at.x, at.y + 1.0) - p.y) > 0.6:
		return
	_spots[key] = [Transform3D(Basis(Vector3.UP, turn), p), Color(0.6, fmod(turn, 1.0), 0, 0)]


func _key() -> String:
	return "wild_gather"


func _is_far(here: Vector3) -> bool:
	return not Wilds.holds(here)
