class_name Cabin
extends Home
## 내 손으로 지은 집의 살림. 궤짝은 여관의 내 방과 이어져 있어 어느 쪽에서든 산 물건을 꺼낸다.

const IN := Vector2(HouseModel.LONG - 0.13, HouseModel.WIDE - 0.13)      ## 벽 안쪽까지
const CURTAIN := 2.02

var _house: House
var _glow := OmniLight3D.new()


func _init(house: House) -> void:
	_house = house
	up = 0.0
	low = -IN
	high = IN
	rail = -9.0
	where = "cabin"
	key = "cabin_home"
	_look_around()


func _ready() -> void:
	var main: Home = get_tree().get_first_node_in_group("home")
	if main != null:
		main.guest = self
		_stored = main._stored
	_glow.light_color = Color(1.0, 0.68, 0.40)
	_glow.omni_range = 5.0
	_glow.omni_attenuation = 1.3
	_glow.visible = false
	add_child(_glow)
	super()


## 문과 창과 침대의 자리를 보고 물건을 둘 수 없는 곳을 정한다
func _look_around() -> void:
	var bed := _house.bed_place()
	var side := signf(bed.x)
	taken = [
		[Vector2(bed.x, bed.z), Vector2(0.56, 1.06), "침대와 겹친다", 0.62],
		[Vector2(bed.x - side * 0.98, bed.z + 0.25), Vector2(0.24, 0.24), "침대에서 내려설 자리다", 0.0],
	]
	walls = [
		[Vector2(0, -IN.y), Vector2(0, 1), []], [Vector2(IN.x, 0), Vector2(-1, 0), []],
		[Vector2(0, IN.y), Vector2(0, -1), []], [Vector2(-IN.x, 0), Vector2(1, 0), []],
	]
	for i in HouseModel.SLOTS:
		var kind := _house.model.wall(i)
		var at := HouseModel.slot(i)
		var inward := -at.basis.z
		if kind == "door":
			var middle := at.origin + inward * 0.62
			taken.append([Vector2(middle.x, middle.z), Vector2(0.58, 0.62), "문이 열리는 자리다", 0.0])
		if kind in ["door", "window"]:
			var wall: Array = walls[2 if i < 4 else 0 if i < 8 else 3 if i < 11 else 1]
			var along := at.origin.x if i < 8 else at.origin.z
			wall[2].append([along - 0.55, along + 0.55, 0.0 if kind == "door" else 0.85, 2.4])
	var chest := Vector2.ZERO
	for spot: Vector2 in [Vector2(-side * 2.45, -1.98), Vector2(-side * 0.9, -1.98), Vector2(-side * 2.45, 1.98)]:
		if not taken.any(func(block: Array) -> bool: return _overlap(spot, Vector2(0.44, 0.24), 0.0, block[0], block[1], 0.0)):
			chest = spot
			break
	first = [["chest", chest.x, chest.y, 0.0 if chest.y < 0.0 else PI, -1], ["table", -side * 0.75, 0.15, 0.0, -1], ["stool", -side * 0.75, 0.72, 0.0, -1]]


func _windows() -> Array[int]:
	var found: Array[int] = []
	for i in HouseModel.SLOTS:
		if _house.model.wall(i) == "window":
			found.append(i)
	return found


func _window() -> Transform3D:
	if _windows().is_empty():
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	var at := HouseModel.slot(_windows()[0])
	return Transform3D(Basis(Vector3.UP, PI) * at.basis, at * Vector3(0, CURTAIN, -0.15))


func _sills() -> Array[Dictionary]:
	return []


## 걸상에서는 가장 가까운 창을 본다
func _view(stool: Decor) -> Vector3:
	var best := Vector3(0, 1.2, 0)
	var least := INF
	for i in _windows():
		var at := HouseModel.slot(i) * Vector3(0, 1.35, 0)
		if at.distance_to(stool.position) < least:
			least = at.distance_to(stool.position)
			best = at
	return best


func _dress_bed() -> void:
	HouseModel.dye_blanket(Decor.SURFACES["wool_" + _blanket][1] if _blanket else {})


func _shine(lamp: Decor) -> void:
	_glow.visible = lamp != null
	if lamp == null:
		HouseModel.set_candle(0.0)
		return
	var flicker := 1.0 + 0.05 * sin(_flicker * 9.0) + 0.04 * sin(_flicker * 23.0 + 1.0)
	_glow.position = lamp.position + Vector3(0, 0.55, 0)
	_glow.light_energy = 1.1 * flicker
	HouseModel.set_candle(flicker)
