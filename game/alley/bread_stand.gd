extends Node3D
## 술통 위에 천을 덮고 갓 구운 빵을 쌓아 둔 자리.

const SPACING := 0.100
const MOST := 7

var _loaves: Array[Bread] = []
var _places: Array[Transform3D] = []


func _ready() -> void:
	add_to_group("bread_stand")
	var cloth: Node3D = load("res://people/models/bread.glb").instantiate()
	for node in cloth.find_children("loaf_*", "MeshInstance3D", true, false):
		node.free()
	PersonLook.dress(cloth)
	add_child(cloth)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in MOST:   # 아래 네 개, 그 위에 세 개
		var low := i < 4
		var angle := TAU * (i / 4.0 if low else (i - 4) / 3.0) + (0.5 if low else 0.1)
		var loaf := Bread.new()
		loaf.position = Vector3(cos(angle), 0, sin(angle)) * SPACING * (1.0 if low else 0.62)
		loaf.position.y = -0.004 if low else 0.047
		loaf.rotation = Vector3(random.randf_range(-0.12, 0.12), random.randf() * TAU, random.randf_range(-0.12, 0.12))
		loaf.scale = Vector3.ONE * random.randf_range(0.97, 1.06)
		add_child(loaf)
		_loaves.append(loaf)
		_places.append(loaf.transform)
	Memory.keep(self, "stand")


func remember() -> Dictionary:
	return {left = _loaves.size()}


func recall(kept: Dictionary) -> void:
	while _loaves.size() > int(kept.get("left", MOST)):
		_loaves.pop_back().queue_free()


## 맨 위의 빵 하나를 집어 간다
func take_loaf() -> void:
	if not _loaves.is_empty():
		_loaves.pop_back().queue_free()


## 새로 구운 빵을 올린다
func add_loaf() -> void:
	if _loaves.size() >= MOST:
		return
	var loaf := Bread.new()
	loaf.transform = _places[_loaves.size()]
	add_child(loaf)
	for node: VisualInstance3D in loaf.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2
	_loaves.append(loaf)
