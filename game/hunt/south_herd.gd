class_name SouthHerd
extends Herd
## 남쪽 땅의 사슴 숲에 사는 사슴 두 무리. 하는 일은 마을 숲의 사슴과 같고, 자리와 땅만 다르다.

var wood := Vector2(392, 560)
var wide := 82.0
var near := 150.0
var steep := 1.5                 ## 2m에 이만큼 오르는 비탈부터는 가지 않는다
var places: Array[Vector2] = [Vector2(372, 540), Vector2(408, 574), Vector2(384, 596), Vector2(424, 538), Vector2(350, 572), Vector2(436, 594), Vector2(396, 512)]


func _init() -> void:
	memory = "south_herd"


func _ready() -> void:
	var first := Herd.here
	spots = []
	for at in places:
		spots.append(Wilds.on(at.x, at.y))
	super()
	Herd.here = first


func _is_near() -> bool:
	return Indoors.now() == "" and Vector2(_player.global_position.x, _player.global_position.z).distance_to(wood) < near


func _lay_grid() -> void:
	_grid.region = Rect2i(floori((wood.x - wide) / CELL), floori((wood.y - wide) / CELL), ceili(wide * 2.0 / CELL), ceili(wide * 2.0 / CELL))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for kind: Array in [["elder_a", 1.1], ["elder_b", 1.1], ["oak_a", 0.75], ["oak_b", 0.75], ["fir_a", 0.8], ["fir_b", 0.8], ["boulder", 1.5], ["block", 1.4], ["stump", 0.9], ["log", 1.4]]:
		var numbers: PackedFloat32Array = Wilds.here.plants.get(kind[0], PackedFloat32Array())
		for i in range(0, numbers.size(), 6):
			if absf(numbers[i] - wood.x) < wide and absf(numbers[i + 2] - wood.y) < wide:
				_shut(Vector3(numbers[i], 0, numbers[i + 2]), kind[1] * minf(numbers[i + 4], 1.6))
	for x in range(_grid.region.position.x, _grid.region.end.x, 2):      # 물과 가파른 비탈
		for y in range(_grid.region.position.y, _grid.region.end.y, 2):
			var at := _grid.get_point_position(Vector2i(x, y))
			if Wilds.water_at(Wilds.on(at.x, at.y)) > -100.0 or absf(Wilds.height(at.x + 1.0, at.y) - Wilds.height(at.x - 1.0, at.y)) > steep or absf(Wilds.height(at.x, at.y + 1.0) - Wilds.height(at.x, at.y - 1.0)) > steep:
				_shut(Vector3(at.x, 0, at.y), 1.4)


func _drop(at: Vector3) -> Vector3:
	return Wilds.on(at.x, at.z)


func is_soil(at: Vector3, _ground: Object) -> bool:
	return at.y < Wilds.height(at.x, at.z) + 0.2


func is_wet(at: Vector3) -> bool:
	return Wilds.water_at(at) > at.y
