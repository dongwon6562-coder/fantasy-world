class_name WindFoes
extends WoodFoes
## 바람 언덕의 적들을 부르고 거둔다: 풀밭의 칼깃새 떼 셋, 둥지의 그리핀, 언덕 거인 둘, 무덤의 거인. 부르고 거두는 법은 고목 숲의 것을 물려받는다.
## 거인은 몸이 커서 먼 언덕에서도 보이게 일찍 꺼내 놓는다.

const FLOCKS := {
	"blade": {at = Vector2(-972, 3140), again = 6, who = [["blade", -972.0, 3140.0, 12, 0.4], ["blade", -967.0, 3146.0, 12, 2.0], ["blade", -978.0, 3144.0, 13, 4.0], ["blade", -970.0, 3133.0, 13, 5.2]]},
	"blade2": {at = Vector2(-116, 2724), again = 6, who = [["blade", -116.0, 2724.0, 13, 1.4], ["blade", -110.0, 2729.0, 13, 3.0], ["blade", -121.0, 2730.0, 14, 5.0], ["blade", -113.0, 2717.0, 14, 0.2]]},
	"blade3": {at = Vector2(-192, 3560), again = 6, who = [["blade", -192.0, 3560.0, 14, 2.4], ["blade", -186.0, 3566.0, 15, 0.8], ["blade", -198.0, 3565.0, 15, 4.4], ["blade", -190.0, 3553.0, 15, 3.1], ["blade", -183.0, 3557.0, 16, 5.9]]},
	"griffin": {at = Griffin.NEST, again = 12, come = 330.0, who = [["griffin", -758.0, 2598.0, 28, 0.0]]},
}
const LIFE := {"blade": 15.0, "griffin": 92.0}
const PARTS := {"blade": ["res://beasts/models/bladebird.glb"], "griffin": ["res://beasts/models/griffin.glb"]}
const SHOUT := {"blade": "쇠 깃이 한꺼번에 일어선다. 무리가 둘러싼다!", "blade2": "쇠 깃이 한꺼번에 일어선다. 무리가 둘러싼다!", "blade3": "쇠 깃이 한꺼번에 일어선다. 무리가 둘러싼다!", "griffin": "그리핀이 울부짖으며 날개를 접는다."}
## 거인: [자리, 보는 쪽, 부를 거리, 돌아오는 날수, 읽을 모형들]
const GIANTS := {
	"hill": [Vector2(-577, 3545), 0.8, 300.0, 12, ["res://people/models/hillgiant.glb", "res://wind/models/hillgear.glb", "res://wind/models/giantarms.glb"]],
	"hill2": [Vector2(-1222, 3262), 2.0, 300.0, 12, ["res://people/models/hillgiant.glb", "res://wind/models/hillgear.glb", "res://wind/models/giantarms.glb"]],
	"barrow": [Vector2(-258, 3350), 0.0, 90.0, 25, ["res://people/models/barrow.glb", "res://wind/models/giantarms.glb"]],
}

static var wind: WindFoes

var ring_taken := false          ## 무덤의 거인이 끼고 있던 고리를 뺐는가
var _big := {}                   # 이름: 거인
var _big_ahead := {}
var _busy: Array = []            # 지금 휘두르는 거인


func _ready() -> void:
	wind = self
	name = "WindFoes"
	add_to_group("wind_foes")
	bands = FLOCKS
	files = PARTS
	cries = SHOUT
	lasting = ["griffin"]
	Memory.keep(self, "wind_foes")


func remember() -> Dictionary:
	return {killed = killed.duplicate(), ring = ring_taken}


func recall(kept: Dictionary) -> void:
	super(kept)
	ring_taken = kept.get("ring", false)
	for which: String in GIANTS:
		_put_off(which)
	_busy.clear()


func _process(delta: float) -> void:
	var due := _wait - delta <= 0.0
	super(delta)
	if due:
		_mind_giants()


func _make(key: String) -> WoodFoe:
	var band := key.get_slice(" ", 0)
	var who: Array = bands[band].who[int(key.get_slice(" ", 1))]
	var one: WoodFoe = Griffin.new() if who[0] == "griffin" else BladeBird.new()
	one.id = key
	one.lv = who[3]
	one.hp = LIFE[who[0]] * (1.0 + 0.05 * (who[3] - 12 if who[0] == "blade" else 0))
	one.home = Wilds.on(who[1], who[2])
	one.way = who[4]
	one.den = self
	_out[key] = one
	add_child(one)
	return one


func is_hunting() -> bool:
	return super() or _big.values().any(func(one: Variant) -> bool: return is_instance_valid(one) and one.is_hunting())


func is_back(band: String) -> bool:
	return _is_up(band) if GIANTS.has(band) else super(band)


# ---------------------------------------------------------------- 거인
func giant(which: String) -> HillGiant:
	return _big[which] if is_instance_valid(_big.get(which)) else null


func _is_up(which: String) -> bool:
	return not killed.has(which) or Day.count - killed[which] >= GIANTS[which][3]


func _mind_giants() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var flat := Vector2(player.global_position.x, player.global_position.z)
	for which: String in GIANTS:
		var about: Array = GIANTS[which]
		var away := flat.distance_to(about[0])
		if away > about[2] + 40.0 or Indoors.now() != "":
			if giant(which) == null or not giant(which).is_hunting():
				_put_off(which)
		elif away < about[2] and not _big.has(which) and _is_up(which):
			if not _big_ahead.has(which):
				_big_ahead[which] = Ahead.new(PackedStringArray(about[4]))
			if _big_ahead[which].is_ready():
				_call(which)
				return


func _put_off(which: String) -> void:
	if is_instance_valid(_big.get(which)):
		_big[which].queue_free()
	_big.erase(which)
	_big_ahead.erase(which)


func _call(which: String) -> void:
	var one: HillGiant = BarrowGiant.new() if which == "barrow" else HillGiant.new()
	one.band = self
	_big[which] = one
	add_child(one)
	var at: Vector2 = GIANTS[which][0]
	one.setup("log", 0.4, BarrowGiant.BED if which == "barrow" else Wilds.on(at.x, at.y), GIANTS[which][1])
	killed.erase(which)
	one.gone.connect(func(_slain: bool) -> void:
		killed[which] = Day.count
		Requests.count_deed("hunt", one.title()))


# 거인(Brute)이 무리에게 묻는 것. 거인은 혼자 다닌다
func may_attack(who: Brute) -> bool:
	return _busy.all(func(one: Variant) -> bool: return not is_instance_valid(one) or one == who)


func join_attack(who: Brute) -> void:
	_busy.append(who)


func leave_attack(who: Brute) -> void:
	_busy = _busy.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one != who)


func is_broken() -> bool:
	return false


func alarm(who: Brute) -> void:
	if _hot.is_empty() and not Memory.risky:
		Memory.save()
	Memory.risky = true
	_hot[who.title()] = true
	get_tree().call_group("notebook", "learn", who.title())


## 무덤의 거인이 팔에 끼고 있던 것
func take_ring() -> void:
	ring_taken = true
	Gear.gain({"giantbone": 4, "blue": 4}, "뼈 사이에서 푸른 쇠 조각을 골라냈다. ")
	Purse.gain(110)
	if Gear.owned.has("armring"):
		return
	var first: bool = Gear.worn.relic == ""
	Gear.owned["armring"] = {fine = 0, wear = 0.0}
	if first:
		Gear.worn.relic = "armring"
	Gear.changed.emit()
	get_tree().call_group("notice", "tell", "유물을 얻었다: %s. %s%s" % [Gear.KINDS.armring.name, Gear.KINDS.armring.boon, "" if first else " 가방의 장비 보기에서 바꿔 지닐 수 있다."])
	get_tree().call_group("notebook", "learn", "relic")
