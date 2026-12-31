class_name IbexHerd
extends SouthHerd
## 산양 바위의 산양 두 무리. 벼랑을 타는 짐승이라 사슴이 못 가는 비탈로도 달아난다. 소리와 냄새에 놀라는 것은 사슴과 같다.


func _init() -> void:
	memory = "ibex_herd"
	named = "산양"
	kinds = [["ibex", "nanny", "nanny"], ["nanny", "nanny", "ibex"]]
	wood = Vector2(1560, -1530)
	wide = 78.0
	near = 160.0
	steep = 3.4
	places = [Vector2(1548, -1520), Vector2(1580, -1538), Vector2(1556, -1556), Vector2(1600, -1510), Vector2(1524, -1540), Vector2(1610, -1562), Vector2(1534, -1498)]
