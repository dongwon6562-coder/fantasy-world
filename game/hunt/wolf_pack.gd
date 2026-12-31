class_name WolfPack
extends Node3D
## 늑대 골짜기의 무리. 우두머리 하나와 여섯. 플레이어가 다가오면 꺼내 놓고, 잡힌 자리에는 열흘쯤 뒤에 다시 들어온다.
## 누가 어느 쪽을 맡고 누가 먼저 무는지는 여기서 정한다. 한꺼번에 무는 것은 둘까지다.

const DEN := Vector2(985, -929)
const COME := 84.0
const GONE := 112.0
const RETURNS := 10
const HP := {false: 15.0, true: 44.0}
const PLACES: Array[Vector2] = [Vector2(985, -926), Vector2(979, -930), Vector2(991, -932), Vector2(982, -937), Vector2(989, -940), Vector2(975, -938)]

var killed := {}                 ## 자리: 잡힌 날
var _out := {}
var _wait := 0.0
var _ahead: Ahead
var _roused := false
var _turn := 0.0
var _fallen := 0                 # 이번 싸움에 쓰러진 수


func _ready() -> void:
	name = "WolfPack"
	Memory.keep(self, "wolf_pack")
	Requests.changed.connect(_refill)


func remember() -> Dictionary:
	return {killed = killed.duplicate(), since = _since}


func recall(kept: Dictionary) -> void:
	killed = {}
	for key: String in kept.get("killed", {}):
		killed[key] = int(kept.killed[key])
	_since = int(kept.get("since", -1))
	_put_away()


var _since := -1                 # 이 의뢰로 채운 날

## 의뢰를 새로 맡았으면 굴이 다시 찬다
func _refill() -> void:
	var quest: Dictionary = Requests.taken.get("wild_den", {})
	if quest and _since != quest.since:
		_since = quest.since
		killed = {}
		_put_away()


func _put_away() -> void:
	for one: Variant in _out.values():
		if is_instance_valid(one):
			one.queue_free()
	_out.clear()
	_ahead = null
	_roused = false
	_fallen = 0


func living() -> Array:
	return _out.values().filter(func(one: Variant) -> bool: return is_instance_valid(one) and not one.is_out())


func is_hunting() -> bool:
	return living().any(func(one: WildWolf) -> bool: return one.is_hunting())


func _process(delta: float) -> void:
	_turn += delta * 0.16
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if _roused and not is_hunting():
		_roused = false
		Memory.risky = false
	var away := Vector2(player.global_position.x, player.global_position.z).distance_to(DEN)
	if (away > GONE or Indoors.now() != "") and not is_hunting():
		_put_away()
		return
	if away > COME or not Requests.joined:      # 칼이 없는 사람이 산책길에서 만나지 않는다
		return
	if _ahead == null:
		_ahead = Ahead.new(PackedStringArray(["res://beasts/models/wolf.glb", "res://beasts/textures/fur.webp"]))
	if not _ahead.is_ready():
		return
	for i in PLACES.size():
		var key := str(i)
		if _out.has(key) or killed.has(key) and Day.count - killed[key] < RETURNS:
			continue
		var one := WildWolf.new()
		one.id = i
		one.alpha = i == 0
		one.hp = HP[one.alpha]
		one.home = Wilds.on(PLACES[i].x, PLACES[i].y)
		one.pack = self
		_out[key] = one
		add_child(one)
		return


## 하나가 사람을 보았다. 우두머리가 울고 모두 일어난다
func rouse(_who: WildWolf) -> void:
	if not _roused:
		_roused = true
		if not Memory.risky:
			Memory.save()
		Memory.risky = true
		get_tree().call_group("notice", "tell", "늑대가 운다. 바위 사이에서 여러 마리가 일어난다.")
	for one: WildWolf in living():
		one.wake(one.alpha and one.state in ["rest", "walk"])


## 이 늑대가 맡은 쪽. 무리가 고르게 둘러싸고 천천히 돈다
func seat_of(who: WildWolf) -> float:
	var all := living()
	return _turn + TAU * maxi(all.find(who), 0) / maxf(all.size(), 1.0)


func may_bite(who: WildWolf) -> bool:
	return living().filter(func(one: WildWolf) -> bool: return one != who and one.state in ["charge", "bite"]).size() < 2


func lost(who: WildWolf) -> void:
	killed[str(who.id)] = Day.count
	_out.erase(str(who.id))
	if who.state != "dead":
		return
	_fallen += 1
	if who.alpha or _fallen >= 3:    # 우두머리를 잃으면 흩어진다. 셋을 잃으면 겁먹은 놈부터 달아나고, 우두머리는 끝까지 남는다
		for one: WildWolf in living():
			if who.alpha or not one.alpha and randf() < 0.7:
				get_tree().create_timer(randf_range(0.3, 1.4)).timeout.connect(func() -> void:
					if is_instance_valid(one):
						one.run_away())
