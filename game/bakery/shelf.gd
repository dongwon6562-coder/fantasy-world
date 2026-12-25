class_name BakeryShelf
extends Node3D
## 빵 선반. 주인 몰래 빵을 집어 갈 수 있다. 아무도 막지 않지만, 주인은 빵이 몇 개였는지 안다.

const PLACE := Vector3(-4.30, 1.50, -11.78)

var _loaves: Array[MeshInstance3D] = []
var _today := 0


func _init(room: Node3D) -> void:
	for i in 3:
		_loaves.append(room.find_child("crust__take%d" % i, true, false))


func _ready() -> void:
	var spot := Spot.new(PLACE, 1.8, _label)
	spot.used.connect(_use)
	add_child(spot)
	_today = Day.count
	Memory.keep(self, "shelf")
	Day.changed.connect(_restock)


## 날이 밝으면 주인이 새로 구운 빵으로 선반을 채운다. 플레이어가 보고 있을 때는 미룬다
func _restock() -> void:
	if is_inside_tree() and _today != Day.count and Place.of(_player().global_position) != "bakery":
		_today = Day.count
		for loaf in _loaves:
			loaf.visible = true


func remember() -> Dictionary:
	return {left = _loaves.filter(func(loaf: MeshInstance3D) -> bool: return loaf.visible).size(), today = _today}


func recall(kept: Dictionary) -> void:
	_today = int(kept.get("today", 0))
	for i in _loaves.size():
		_loaves[i].visible = i >= _loaves.size() - int(kept.get("left", _loaves.size()))


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _label() -> String:
	var held: Bread = _player().held_bread()
	if held == null and _player().is_holding():
		return ""
	if held == null:
		return "빵 슬쩍하기" if _loaves.any(func(loaf: MeshInstance3D) -> bool: return loaf.visible) else ""
	return "제자리에 돌려놓기" if held.origin == "stolen" and held.eaten == 0 else ""


func _use() -> void:
	var taking: bool = _player().held_bread() == null
	for loaf in _loaves:
		if loaf.visible == taking:
			loaf.visible = not taking
			break
	if taking:
		var bread := Bread.new()
		bread.origin = "stolen"
		_player().hold_bread(bread)
	else:
		_player().release_bread().queue_free()
	get_tree().call_group("baker", "count_missing", 1 if taking else -1)
