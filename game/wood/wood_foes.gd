class_name WoodFoes
extends Node3D
## 고목 숲의 적들을 부르고 거둔다: 거미 골짜기와 어미 나무 밑의 숲거미, 곰의 굴의 검은 멧곰, 썩은 숲의 걷는 그루터기, 어미 나무 꼭대기의 거미 어미.
## 플레이어가 다가오면 꺼내 놓고, 잡힌 자리에는 여러 날 뒤에 다시 들어온다. 싸움에서 누가 어느 쪽을 맡고 누가 먼저 덤비는지도 여기서 정한다.

const COME := 76.0
const GONE := 104.0
const TREE := Vector2(-150, 1290)
## 무리: 한가운데, 돌아오는 날수, 부를 거리, 하나하나 [종류, x, z, 레벨, 매달린 높이나 보는 쪽]
const BANDS := {
	"web": {at = Vector2(-634, 470), again = 6, who = [["spider", -637.0, 455.5, 10, 4.2], ["spider", -640.5, 458.0, 11, 4.8], ["spider", -632.0, 474.0, 12, 0.0], ["spider", -637.5, 482.0, 12, 4.6], ["spider", -641.0, 496.0, 13, 4.4], ["spider", -636.0, 503.5, 14, 0.0]]},
	"tree": {at = TREE, again = 8, who = [["spider", -152.0, 1291.5, 13, 6.5], ["spider", -147.5, 1286.0, 13, 6.0], ["spider", -153.5, 1286.5, 14, 7.0]]},
	"bear": {at = Vector2(-960, 303), again = 9, who = [["bear", -962.0, 309.5, 18, 0.4]]},
	"rot": {at = Vector2(-342, 1812), again = 9, who = [["stump", -345.5, 1801.0, 22, 0.6], ["stump", -329.5, 1811.0, 23, -1.2], ["stump", -352.0, 1824.5, 24, 2.2], ["stump", -334.0, 1832.5, 25, 3.0], ["stump", -318.0, 1818.5, 26, -1.9]]},
	"mother": {at = TREE, again = 20, who = [["mother", -150.0, 1290.0, 34, 0.0]]},
}
const HP := {"spider": 12.0, "bear": 66.0, "stump": 54.0, "mother": SpiderMother.TOUGH}
const FILES := {"spider": ["res://beasts/models/spider.glb", "res://beasts/textures/fur.webp"], "bear": ["res://beasts/models/bear.glb", "res://beasts/textures/fur.webp"], "stump": ["res://beasts/models/stump.glb"], "mother": ["res://beasts/models/spider.glb", "res://beasts/textures/fur.webp"]}
const CRY := {"web": "머리 위에서 줄이 흔들린다. 하나가 아니다.", "tree": "나무 속의 줄이 떨린다. 위에서 무언가 내려온다."}

static var here: WoodFoes

var bands: Dictionary = BANDS         ## 이 땅의 무리. 다른 땅(WindFoes)은 제 것을 넣는다
var files: Dictionary = FILES
var cries: Dictionary = CRY
var lasting := ["mother"]        ## 길드에 들지 않았어도 있는 것

var killed := {}                 ## "무리 번호": 잡힌 날
var mother_taken := false        ## 어미가 품은 것을 거두었는가
var _out := {}                   # "무리 번호": 적
var _brood: Array = []           # 어미가 부른 새끼들
var _ahead := {}
var _wait := 0.0
var _turn := 0.0
var _hot := {}                   # 싸우는 중인 무리
var _fell := {}                  # 이번 싸움에서 쓰러진 수


func _ready() -> void:
	here = self
	name = "WoodFoes"
	Memory.keep(self, "wood_foes")


func remember() -> Dictionary:
	var kept := {killed = killed.duplicate(), taken = mother_taken}
	var mother: Variant = _out.get("mother 0")
	if is_instance_valid(mother) and mother.state == "dead":
		kept["at"] = [mother.global_position.x, mother.global_position.y, mother.global_position.z, mother._yaw]
	return kept


var _lies := []                  # 쓰러진 어미가 누운 자리

func recall(kept: Dictionary) -> void:
	killed = {}
	for key: String in kept.get("killed", {}):
		killed[key] = int(kept.killed[key])
	mother_taken = kept.get("taken", false)
	_lies = kept.get("at", [])
	for band: String in bands:
		_put_away(band)


## 의뢰가 붙을 만한가
func is_back(band: String) -> bool:
	return range(bands[band].who.size()).all(func(i: int) -> bool: return _is_ripe("%s %d" % [band, i]))


func _is_ripe(key: String) -> bool:
	return not killed.has(key) or Day.count - killed[key] >= bands[key.get_slice(" ", 0)].again


func all_of(band: String) -> Array:
	return _out.keys().filter(func(key: String) -> bool: return key.begins_with(band + " ")).map(func(key: String) -> Variant: return _out[key]).filter(func(one: Variant) -> bool: return is_instance_valid(one))


func living() -> Array:
	return (_out.values() + _brood).filter(func(one: Variant) -> bool: return is_instance_valid(one) and not one.is_out())


func is_hunting() -> bool:
	return living().any(func(one: WoodFoe) -> bool: return one.is_hunting())


func band_of(who: WoodFoe) -> Array:
	var band := who.id.get_slice(" ", 0)
	return living().filter(func(one: WoodFoe) -> bool: return one.id.get_slice(" ", 0) == band)


func _put_away(band: String) -> void:
	for one: Node in all_of(band):
		one.queue_free()
	for i in bands[band].who.size():
		_out.erase("%s %d" % [band, i])
	if band == "mother":
		call_off()
	_ahead.erase(band)
	_hot.erase(band)
	_fell.erase(band)


func _process(delta: float) -> void:
	_turn += delta * 0.22
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if _hot and not is_hunting():
		_hot.clear()
		_fell.clear()
		Memory.risky = false
	var flat := Vector2(player.global_position.x, player.global_position.z)
	for band: String in bands:
		var away: float = flat.distance_to(bands[band].at)
		var come: float = bands[band].get("come", COME)
		if away > come + GONE - COME or Indoors.now() != "":
			if _ahead.has(band) and not all_of(band).any(func(one: WoodFoe) -> bool: return one.is_hunting()):
				_put_away(band)
		elif away < come and (Requests.joined or band in lasting):
			if not _ahead.has(band):
				_ahead[band] = Ahead.new(PackedStringArray(files[bands[band].who[0][0]]))
			if _ahead[band].is_ready() and _bring(band):
				return


## 한 번에 하나씩 꺼낸다
func _bring(band: String) -> bool:
	for i in bands[band].who.size():
		var key := "%s %d" % [band, i]
		if _out.has(key):
			continue
		if not _is_ripe(key):
			if band == "mother" and _lies.size() == 4 and not mother_taken:
				_make(key).lie(Vector3(_lies[0], _lies[1], _lies[2]), _lies[3])
				return true
			continue
		if band == "mother" and killed.has(key):      # 다른 어미가 자리를 잡았다
			killed.erase(key)
			mother_taken = false
		_make(key)
		return true
	return false


func _make(key: String) -> WoodFoe:
	var who: Array = bands[key.get_slice(" ", 0)].who[int(key.get_slice(" ", 1))]
	var one: WoodFoe
	match who[0]:
		"spider":
			one = WoodSpider.new()
			one.high = who[4]
			if key.begins_with("tree"):
				one.setup(func(_at: Vector3) -> float: return WoodLand.MOTHER.y + 0.06)
		"bear": one = WoodBear.new()
		"stump": one = WoodStump.new()
		"mother": one = SpiderMother.new()
	one.id = key
	one.lv = who[3]
	one.hp = HP[who[0]] * (1.0 + 0.06 * (who[3] - bands[key.get_slice(" ", 0)].who[0][3]))
	one.home = Wilds.on(who[1], who[2])
	one.way = who[4] if who[0] != "spider" else randf() * TAU
	one.den = self
	_out[key] = one
	add_child(one)
	return one


## 하나가 사람을 보았다. 거미는 모두 내려오고, 그루터기는 곁의 것만 깬다
func stir(who: WoodFoe) -> void:
	var band := who.id.get_slice(" ", 0)
	if not _hot.has(band):
		if _hot.is_empty() and not Memory.risky:
			Memory.save()
		Memory.risky = true
		_hot[band] = true
		if cries.has(band):
			get_tree().call_group("notice", "tell", cries[band])
			get_tree().call_group("notebook", "learn", who.title())
	for one: WoodFoe in band_of(who):
		if one == who:
			one.rouse()
		elif not one.is_hunting() and (who is WoodSpider or who is BladeBird or who is Drowned or one.global_position.distance_to(who.global_position) < 9.0) and one.global_position.distance_to(who.global_position) < 26.0:
			get_tree().create_timer(randf_range(0.3, 1.6)).timeout.connect(func() -> void:
				if is_instance_valid(one) and not one.is_out() and not one.is_hunting():
					one.rouse())


## 맡은 쪽. 싸우는 것들이 고르게 둘러싸고 천천히 돈다
func seat_of(who: WoodFoe) -> float:
	var all := band_of(who).filter(func(one: WoodFoe) -> bool: return one.is_hunting())
	return _turn + TAU * maxi(all.find(who), 0) / maxf(all.size(), 1.0)


## 한꺼번에 덤비는 것은 most까지다
func may_strike(who: WoodFoe, most: int) -> bool:
	return living().filter(func(one: WoodFoe) -> bool: return one != who and one.state in ["crouch", "leap", "bite", "root", "smash", "sweep", "swing", "dash", "peck", "kick", "claw", "grab", "hold", "coil", "burst", "roll", "whip", "pinch", "slam", "rush"]).size() < most


## 어미가 부른 새끼들. 알 무더기에서 기어 나온다
func brood(many: int) -> void:
	for i in many:
		var one := WoodSpider.new()
		one.brood = true
		one.id = "mother brood%d" % randi()
		one.lv = 10
		one.hp = 5.0
		one.den = self
		one.setup(func(_at: Vector3) -> float: return SpiderMother.CENTER.y)
		var a := TAU * i / many + randf() * 0.6
		one.home = SpiderMother.CENTER + Vector3(sin(a), 0, cos(a)) * 5.9
		_brood.append(one)
		add_child(one)


## 어미가 천장으로 돌아가면 새끼들도 알 무더기로 숨는다
func call_off() -> void:
	for one: Variant in _brood:
		if is_instance_valid(one):
			one.queue_free()
	_brood.clear()


func lost(who: WoodFoe) -> void:
	if who in _brood:
		_brood.erase(who)
		return
	killed[who.id] = Day.count
	var band := who.id.get_slice(" ", 0)
	Requests.count_deed("hunt", "wild_" + band)
	Gear.feast()
	_fell[band] = _fell.get(band, 0) + 1
	if band == "mother":
		for one: Variant in _brood.duplicate():      # 새끼들도 함께 오그라든다
			if is_instance_valid(one) and one.state != "dead":
				one.slain_by(one.global_position)
	elif (who is WoodSpider or who is BladeBird) and who.state == "dead" and _fell[band] >= bands[band].who.size() - 2:
		for one: WoodFoe in band_of(who):
			if one != who and randf() < 0.7:
				one.run_away()


## 어미의 배 속에서 나온 것
func take_heart() -> void:
	mother_taken = true
	Gear.gain({"silk": 8, "blue": 2}, "질긴 줄과 삼킨 쇠붙이가 나왔다. ")
	Purse.gain(70)
	if Gear.owned.has("tear"):
		return
	var first: bool = Gear.worn.relic == ""
	Gear.owned["tear"] = {fine = 0, wear = 0.0}
	if first:
		Gear.worn.relic = "tear"
	Gear.changed.emit()
	get_tree().call_group("notice", "tell", "유물을 얻었다: %s. %s%s" % [Gear.KINDS.tear.name, Gear.KINDS.tear.boon, "" if first else " 가방의 장비 보기에서 바꿔 지닐 수 있다."])
	get_tree().call_group("notebook", "learn", "relic")
