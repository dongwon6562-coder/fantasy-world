class_name NorthLand
extends Node3D
## 북쪽 산지에서 손을 대 볼 수 있는 것들: 내려가는 짐수레, 외딴 탑의 문, 선돌, 막힌 고개, 하늘 호수의 물.

const FARE := 5
## 내려가는 수레: [서는 곳, 마을(WildPlaces.LAID)]. 수레의 모형은 마을과 함께 세워진다
const CARTS := [[Vector2(467, -1149), "minetown"], [Vector2(1637, -1146), "alpvillage"]]
const DOWN := [Vector2(1474, -209), Vector2(1482, -221)]
const TOWER := Vector2(641, -1567.4)
const STONE := Vector2(1953, -1445.8)
const PASS := Vector2(872, -1729)
const SHORE := Vector2(1114, -1200)

var _touched := -1               # 선돌에 손을 댄 날


func _ready() -> void:
	name = "NorthLand"
	Memory.keep(self, "north_land")
	for one: Array in CARTS:
		_spot(one[0], 1.2, 3.0, func() -> String: return "내려가는 짐수레에 타기 (길가 여관까지 동전 %s 닢)" % Purse.words(FARE), _ride)
	_spot(TOWER, 1.4, 2.6, func() -> String: return "탑의 문에 귀 대기", _listen)
	_spot(STONE, 1.3, 2.6, func() -> String: return "선돌에 손 대기", _touch)
	_spot(PASS, 1.2, 3.2, func() -> String: return "막힌 고개 살펴보기", func() -> void: _tell("돌을 허리까지 쌓고 그 위에 쇠사슬을 걸었다. 매듭은 저쪽에서 지은 것이다. 사슬에 달린 쇳조각에 날짜가 새겨져 있다. 황제가 죽은 다음 날이다."))
	_spot(SHORE, 0.4, 2.8, func() -> String: return "호수의 물 마시기", func() -> void:
		_player().wounds.health = minf(_player().wounds.health + 0.12, 1.0)
		_tell("이가 시리도록 차다. 산이 하나 비친 물을 두 손으로 떠서 마셨다."))


func remember() -> Dictionary:
	return {touched = _touched}


func recall(kept: Dictionary) -> void:
	_touched = int(kept.get("touched", -1))


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _spot(at: Vector2, high: float, far: float, words: Callable, act: Callable) -> void:
	var spot := Spot.new(Wilds.on(at.x, at.y, high), far, func() -> String:
		return "" if Village.locking or _player() == null or _player().riding.is_on() or get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()) else words.call())
	spot.used.connect(act)
	add_child(spot)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func _ride() -> void:
	if not Purse.pay(FARE):
		_tell("동전이 모자란다. 마부가 고개를 젓는다.")
		return
	Village.black_out("쇳덩이와 치즈 사이에 끼어 앉아 산을 내려왔다. 귀가 두 번 먹먹해졌다.", func() -> void:
		Day.pass_time(90.0)
		var player := _player()
		var health: float = player.wounds.health
		player.release(Wilds.on(DOWN[0].x, DOWN[0].y, 0.3), Wilds.on(DOWN[1].x, DOWN[1].y, 1.5))
		player.wounds.health = health)


func _listen() -> void:
	_tell("문은 안에서 잠겨 있다. 아주 위쪽에서 누가 한 걸음 걷고, 멈추고, 무언가를 적는 소리가 난다." if Day.night > 0.5 else "문은 안에서 잠겨 있다. 귀를 대면 바람 소리뿐이다. 문턱의 눈에는 발자국이 없다.")


## 밤의 선돌은 하루에 한 번 지친 몸을 되살린다
func _touch() -> void:
	if Day.night < 0.5:
		_tell("햇볕을 받았는데도 돌이 차다. 손끝에 얕게 새긴 글자가 만져진다. 읽을 수 있는 사람은 이제 없다.")
	elif _touched == Day.count:
		_tell("글자가 느리게 숨 쉬듯 밝아졌다 어두워진다. 오늘은 더 나누어 줄 것이 없는 모양이다.")
	else:
		_touched = Day.count
		_player().wounds.health = 1.0
		_tell("손바닥 밑에서 글자가 밝아졌다. 아픈 데가 하나씩 조용해진다.")
