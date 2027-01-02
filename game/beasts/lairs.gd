class_name Lairs
extends Node3D
## 숲에서 고블린과 돌트롤이 자리 잡은 곳. 플레이어가 다가갈 때만 꺼내 놓고, 몇이나 남았는지를 기억한다.
## 물리친 자리에는 며칠 뒤에 다시 모여든다. 의뢰를 맡으면 그 자리는 처음처럼 찬다.

const COME := 62.0               ## 이 안에 들어오면 꺼낸다
const LEAVE := 85.0
const SITES := {
	"meadow": {at = Vector3(-8.0, 0, -84.0), quest = "goblin_few", again = 3, who = [
		["goblin", "club", 0.37, Vector2(0, 0), 0.4], ["goblin", "cleaver", 0.62, Vector2(1.9, -1.1), -0.6], ["goblin", "club", 0.04, Vector2(-1.7, -1.6), 1.2]]},
	"camp": {at = Vector3(-14.0, 0, -125.0), quest = "goblin_camp", again = 5, who = [
		["goblin", "club", 0.21, Vector2(1.6, 1.5), 0.3], ["goblin", "cleaver", 0.86, Vector2(-1.5, 1.8), 0.9], ["goblin", "club", 0.55, Vector2(2.1, -1.0), -1.9],
		["goblin", "cleaver", 0.13, Vector2(-2.0, -0.7), 1.6], ["goblin", "club", 0.71, Vector2(4.6, 3.2), 0.6], ["goblin", "club", 0.95, Vector2(-0.3, -1.9), 0.1]]},
	"road": {at = Vector3(3.5, 0, -119.8), quest = "troll", again = 99, who = [["troll", "log", 0.5, Vector2(0, 0), 0.1]]},
	# 자리는 한가운데에서 잰 것. 셋째 수의 백의 자리 아래가 옷과 모습을 고른다. 여섯째가 참이면 망루 위에 선다
	"den": {at = Vector3(-36.0, 0, -74.0), quest = "bandit_den", again = 14, models = ["bandit1", "bandit2", "bandit3", "bandit4"], who = [
		["chief", "great", 0.50, Vector2(-3.6, 0.1), 1.57], ["bandit", "sword", 0.20, Vector2(6.0, -3.4), 1.9], ["bandit", "sword", 0.63, Vector2(2.6, 2.0), 3.9], ["pike", "spear", 0.35, Vector2(-0.9, 3.0), 2.4],
		["pike", "spear", 0.81, Vector2(-2.6, -4.4), 0.5], ["archer", "bow", 0.40, Vector2(6.311, 1.753), 1.84, true], ["archer", "bow", 0.71, Vector2(0.6, -2.4), 0.2], ["bandit", "sword", 0.92, Vector2(-5.2, 4.0), 2.1]]},
	# 동쪽 벌판과 깊은 숲. hard는 여느 것보다 센 정도. 다친 사람이 길을 잃고 들어서지 않게 큰길에서는 떨어져 있다
	"wild_farm": {at = Vector3(222, 0, 112), quest = "wild_farm", again = 7, hard = 1.6, models = ["goblin", "troll"], who = [
		["troll", "log", 0.72, Vector2(-1.0, -7.0), 2.9], ["goblin", "cleaver", 0.62, Vector2(4.6, -7.4), 2.6], ["goblin", "club", 0.04, Vector2(6.8, -2.8), 1.9], ["goblin", "cleaver", 0.86, Vector2(-7.5, -3.0), -2.0],
		["goblin", "club", 0.33, Vector2(-7.2, 4.4), -1.2], ["goblin", "cleaver", 0.48, Vector2(1.8, 8.0), 0.2]]},
	"wild_watch": {at = Vector3(520, 0, 62), quest = "wild_watch", again = 9, hard = 1.7, models = ["bandit1", "bandit2", "bandit3"], who = [
		["bandit", "sword", 0.24, Vector2(-7.0, -6.8), -2.4], ["bandit", "sword", 0.67, Vector2(-3.0, -10.5), -2.9], ["pike", "spear", 0.38, Vector2(-9.6, -2.0), -1.8], ["pike", "spear", 0.84, Vector2(-1.2, -7.2), -2.5], ["archer", "bow", 0.42, Vector2(4.8, -7.0), -2.8]]},
	"wild_grove": {at = Vector3(298, 0, -124), quest = "wild_grove", again = 12, hard = 2.1, who = [["troll", "log", 0.15, Vector2(5.5, 4.0), 0.6], ["troll", "log", 0.93, Vector2(-6.5, -1.5), -1.4]]},
	"wild_battle": {models = ["troll"], at = Vector3(330, 0, 112), quest = "wild_battle", again = 6, hard = 2.0, night = true, who = [
		["husk", "blade", 0.20, Vector2(-1.5, 3.4), 2.8], ["husk", "blade", 0.45, Vector2(6.8, -1.6), 1.2], ["husk", "blade", 0.70, Vector2(-7.4, -4.4), -2.0], ["husk", "blade", 0.90, Vector2(2.4, 9.5), 0.3]]},
	# 아우렌 강 둘레의 넓은 땅. 과수원의 도둑이 가장 약하고 채석장이 가장 세다
	"wild_orchard": {at = Vector3(948, 0, -505), quest = "wild_orchard", again = 6, hard = 1.4, models = ["goblin"], who = [
		["goblin", "cleaver", 0.31, Vector2(-1.5, 2.2), 0.4], ["goblin", "club", 0.58, Vector2(3.4, 0.6), -1.1], ["goblin", "club", 0.12, Vector2(-5.2, -2.4), 1.7], ["goblin", "cleaver", 0.77, Vector2(1.2, -5.8), 2.8], ["goblin", "club", 0.93, Vector2(6.8, 5.4), -0.6]]},
	"wild_road": {at = Vector3(1345, 0, -175), quest = "wild_road", again = 9, hard = 1.8, models = ["bandit1", "bandit2", "bandit3", "bandit4"], who = [
		["bandit", "sword", 0.29, Vector2(-3.4, 2.6), 2.4], ["bandit", "sword", 0.56, Vector2(3.8, 3.0), -2.6], ["pike", "spear", 0.33, Vector2(0.4, -3.8), 0.3], ["pike", "spear", 0.79, Vector2(-6.4, -3.2), 1.2], ["archer", "bow", 0.45, Vector2(6.6, -3.4), -0.8], ["archer", "bow", 0.73, Vector2(-1.0, 7.0), 3.0]]},
	"wild_abbey": {at = Vector3(1606, 0, 78), quest = "wild_abbey", again = 8, hard = 2.0, night = true, models = ["troll"], who = [
		["husk", "blade", 0.15, Vector2(-1.8, -2.0), 0.2], ["husk", "blade", 0.40, Vector2(2.4, 1.6), -2.7], ["husk", "blade", 0.65, Vector2(-2.6, 5.4), 1.4], ["husk", "blade", 0.85, Vector2(2.0, -6.2), 0.0], ["husk", "blade", 0.97, Vector2(0.4, 8.6), 3.1]]},
	"wild_quarry": {at = Vector3(1500, 0, -560), quest = "wild_quarry", again = 14, hard = 2.8, who = [["troll", "log", 0.36, Vector2(-5.6, 4.6), 1.1], ["troll", "log", 0.64, Vector2(3.8, 1.6), -1.6], ["troll", "log", 0.85, Vector2(-0.6, 9.4), 2.7]]},
	# 남쪽 땅. room이 있으면 그 방(VillageRoom) 안에 있어서, 플레이어가 들어와 있는 동안에만 꺼내 놓는다. at은 방의 한가운데를 땅의 자리로 적은 것
	"wild_lookout": {at = Vector3(1306, 0, 1122), quest = "wild_lookout", again = 10, hard = 2.2, models = ["bandit1", "bandit2", "bandit3", "bandit4"], who = [
		["bandit", "sword", 0.27, Vector2(-3.6, 1.4), -1.2], ["bandit", "sword", 0.61, Vector2(4.8, 2.2), 1.4], ["pike", "spear", 0.36, Vector2(-1.4, -6.0), 3.0], ["pike", "spear", 0.82, Vector2(3.4, -5.2), 2.6], ["archer", "bow", 0.41, Vector2(-7.4, -3.0), -2.2], ["archer", "bow", 0.74, Vector2(8.2, -2.4), 2.2], ["bandit", "sword", 0.95, Vector2(0.6, 7.6), 0.2]]},
	"wild_tomb": {room = "tomb", at = Vector3(1932, 0, 930), quest = "wild_tomb", again = 12, hard = 2.4, models = ["troll"], who = [
		["husk", "blade", 0.18, Vector2(-1.9, 0.6), 0.6], ["husk", "blade", 0.44, Vector2(2.2, -1.4), -0.8], ["husk", "blade", 0.68, Vector2(-5.0, -0.2), 1.5], ["husk", "blade", 0.30, Vector2(0.0, -5.2), 0.0], ["husk", "blade", 0.83, Vector2(-1.7, -8.6), 0.4], ["husk", "blade", 0.96, Vector2(1.7, -8.6), -0.4]]},
	"wild_grotto": {room = "cave", at = Vector3(330, 0, 944), quest = "wild_grotto", again = 9, hard = 2.0, models = ["goblin", "troll"], who = [
		["goblin", "cleaver", 0.34, Vector2(0.6, 3.6), 0.4], ["goblin", "club", 0.57, Vector2(3.6, 2.2), -0.9], ["goblin", "club", 0.11, Vector2(1.8, -0.4), 0.2], ["goblin", "cleaver", 0.79, Vector2(-2.3, -5.6), 0.5], ["goblin", "club", 0.91, Vector2(-5.4, -14.0), 0.3], ["troll", "log", 0.48, Vector2(-7.0, -16.4), 0.5]]},
	# 북쪽 산지. 은광은 room이라 자리가 방의 도면에서 온다. 늑대굴의 무리는 WolfPack이 따로 맡는다
	"wild_silver": {room = "silvermine", at = Vector3(290, 0, -1337), quest = "wild_silver", again = 11, hard = 2.4, models = ["goblin", "troll"], who = [
		["goblin", "cleaver", 0.35, Vector2(-3.0, -14.2), 0.4], ["goblin", "club", 0.59, Vector2(-5.4, -17.8), 1.2], ["goblin", "club", 0.14, Vector2(-1.4, -19.4), -0.6], ["goblin", "cleaver", 0.82, Vector2(2.8, -28.0), 0.2],
		["goblin", "club", 0.47, Vector2(0.6, -38.0), 0.6], ["goblin", "cleaver", 0.94, Vector2(7.2, -38.4), -0.7], ["troll", "log", 0.41, Vector2(3.6, -43.2), 0.1]]},
	"wild_fort": {at = Vector3(845, 0, -1322), quest = "wild_fort", again = 14, hard = 2.7, models = ["bandit1", "bandit2", "bandit3", "bandit4"], who = [
		["chief", "great", 0.62, Vector2(3.4, 0.4), -1.57], ["bandit", "sword", 0.22, Vector2(-9.0, 2.6), -1.6], ["bandit", "sword", 0.57, Vector2(-4.6, 7.4), -2.2], ["pike", "spear", 0.31, Vector2(-10.4, -3.8), -1.4], ["pike", "spear", 0.77, Vector2(0.4, -7.8), -0.6],
		["archer", "bow", 0.44, Vector2(-2.0, -10.4), -1.0], ["archer", "bow", 0.69, Vector2(4.6, 9.6), -2.4], ["bandit", "sword", 0.88, Vector2(-1.2, 1.6), -1.6]]},
	# 하얀 절벽과 나루. 요새의 갑옷은 밤에만 걷는다
	"wild_riverfort": {at = Vector3(911, 0, 2447), quest = "wild_riverfort", again = 13, hard = 2.7, night = true, models = ["troll"], who = [
		["husk", "blade", 0.16, Vector2(-11.0, 1.2), 1.5], ["husk", "blade", 0.42, Vector2(11.4, -1.0), -1.5], ["husk", "blade", 0.66, Vector2(-4.0, -8.0), 0.6], ["husk", "blade", 0.33, Vector2(3.6, 2.4), -2.4],
		["husk", "blade", 0.84, Vector2(-11.4, 14.0), 2.2], ["husk", "blade", 0.95, Vector2(10.8, 12.0), -2.4], ["husk", "blade", 0.27, Vector2(1.6, -14.0), 0.1]]},
	"wild_ogre": {at = Vector3(1880, 0, 3850), quest = "wild_ogre", again = 16, models = ["ogre"], who = [["ogre", "log", 0.36, Vector2(-7.5, -1.2), 1.2], ["ogre", "log", 0.71, Vector2(7.0, 11.0), 2.6]]},
	"wild_lost": {at = Vector3(1520, 0, 3015), quest = "wild_lost", again = 12, night = true, side = "blue", models = ["risen_shield", "risen_spear", "risen_bow"], who = [
		["risen_shield", "", 0.2, Vector2(2.0, 4.0), 0.4], ["risen_spear", "", 0.5, Vector2(-5.0, 6.5), 2.2], ["risen_shield", "", 0.8, Vector2(12.0, 12.0), -1.2], ["risen_bow", "", 0.3, Vector2(18.0, 4.0), -2.0], ["risen_spear", "", 0.9, Vector2(4.0, -8.0), 1.0]]},
	"wild_engine": {at = Vector3(1478, 0, 3500), quest = "wild_engine", again = 12, night = true, side = "black", models = ["risen_shield", "risen_spear", "risen_bow", "risen_horn"], who = [
		["risen_horn", "", 0.3, Vector2(-2.0, 2.0), 1.5], ["risen_shield", "", 0.6, Vector2(6.0, -6.0), 1.2], ["risen_shield", "", 0.1, Vector2(8.0, 5.0), 1.8], ["risen_spear", "", 0.7, Vector2(1.0, 10.0), 0.3], ["risen_bow", "", 0.4, Vector2(-14.0, -6.0), 1.4]]},
	"wild_wreck": {at = Vector3(1096, 0, 2284), quest = "wild_wreck", again = 11, hard = 2.5, models = ["bandit1", "bandit2", "bandit3", "bandit4"], who = [
		["bandit", "sword", 0.23, Vector2(-3.4, 2.2), -1.4], ["bandit", "sword", 0.59, Vector2(4.4, 1.6), 1.2], ["pike", "spear", 0.34, Vector2(-1.0, -5.4), 2.9], ["pike", "spear", 0.79, Vector2(5.6, -4.2), 2.4], ["archer", "bow", 0.43, Vector2(-7.6, -2.2), -2.0], ["archer", "bow", 0.72, Vector2(8.6, 3.0), 1.6], ["bandit", "sword", 0.93, Vector2(0.8, 7.0), 0.3]]},
	"wild_cave": {at = Vector3(481.5, 0, -161), quest = "wild_cave", again = 30, hard = 7.0, who = [["troll", "log", 0.02, Vector2(0, 0), -1.35]]},
}

var _kept := {}                  # 자리: {left 남은 수, out 물리친 것의 차례, day 마지막으로 줄어든 날, since 이 의뢰로 채웠다(맡은 날)}
var _bands := {}                 # 지금 꺼내 놓은 무리
var _look := 0.0
var _ahead := {}                 # 자리마다 뒤에서 읽고 있는 파일
var _coming: Array[Callable] = []     # 멀리서 다가갈 때는 한 장에 한 명씩 세운다
var _minding := false           # 싸우는 중이라 저장을 멈췄다


## 함께 덤비는 무리. 한꺼번에 둘까지만 휘두른다
class Band:
	extends Node3D
	const MOST := 2
	var site := ""
	var total := 1
	var _round: Variant = null       # 등 뒤로 도는 하나
	var coming := 0                  ## 아직 세우지 않은 수
	var swinging: Array = []
	var leaderless := false          ## 두목을 잃었다
	var shot_wait := 0.0             ## 다음 화살까지. 활잡이끼리 번갈아 쏜다

	func _process(delta: float) -> void:
		shot_wait -= delta

	## 두목이 쓰러졌다. 남은 산적은 하나씩 무기를 버린다
	func lose_heart(chief: Brute) -> void:
		if leaderless:
			return
		leaderless = true
		for one: Brute in living():
			if one != chief and one is Bandit:
				get_tree().create_timer(randf_range(0.6, 2.4)).timeout.connect(func() -> void:
					if is_instance_valid(one):
						one.yield_up())

	func living() -> Array:
		return get_children().filter(func(one: Node) -> bool: return one is Brute and not one.is_out() and not one.is_queued_for_deletion())

	## 한 사람에게는 가장 가까운 둘만 덤빈다
	func may_attack(who: Brute) -> bool:
		if swinging.has(who):
			return true
		if swinging.filter(func(one: Brute) -> bool: return is_instance_valid(one) and one._prey == who._prey).size() >= MOST:
			return false
		var mine := who._gap().length()
		var closer := living().filter(func(one: Brute) -> bool: return one != who and one._prey == who._prey and one.state in ["chase", "swing"] and one._gap().length() < mine)
		return closer.size() < MOST

	## 차례를 기다리는 것 가운데 등 뒤로 도는 하나. 한번 맡으면 덤빌 때까지 돈다
	func may_flank(who: Brute) -> bool:
		if not is_instance_valid(_round) or _round.is_out() or _round._prey != null or _round.state not in ["chase", "recover"]:
			_round = null
		if _round == null and living().size() > 1:
			_round = who
		return _round == who

	func join_attack(who: Brute) -> void:
		swinging.append(who)

	func leave_attack(who: Brute) -> void:
		swinging.erase(who)

	## 소굴은 넓어서 곁에 있는 사람만 먼저 달려온다. 두목이 고함치면 모두 온다
	func alarm(who: Brute) -> void:
		var far := 9.0 if who is Bandit and who.kind != "chief" else 16.0
		for one: Brute in living():
			if one != who and one.global_position.distance_to(who.global_position) < far:
				one.notice(false)

	# 묻힌 병사(risen.gd)가 묻는 것. 무리 하나에는 맞은편이 없다
	func foes_of(_who: Node3D) -> Array:
		return []

	func fallen_of(who: Risen) -> Array:
		return get_children().filter(func(one: Node) -> bool: return one is Risen and one.side == who.side and one.state in ["dead", "still"] and not one.last and one.global_position.distance_to(who.global_position) < Risen.CALLS)

	func betrayed(_who: Risen) -> void:
		pass

	func is_broken() -> bool:
		return total > 1 and coming < 1 and living().size() <= ceili(total / 3.0)

	func is_hunting() -> bool:
		return living().any(func(one: Brute) -> bool: return one.is_hunting())


func _ready() -> void:
	name = "Lairs"
	add_to_group("lairs")
	Memory.keep(self, "lairs")
	Requests.changed.connect(_refill)


func remember() -> Dictionary:
	return {sites = _kept.duplicate(true)}


func recall(kept: Dictionary) -> void:
	_kept = {}
	for site: String in kept.get("sites", {}):
		if SITES.has(site):
			var one: Dictionary = kept.sites[site]
			var out: Array = one.get("out", range(int(one.left), SITES[site].who.size())).map(func(i: Variant) -> int: return int(i))
			_kept[site] = {left = int(one.left), out = out, day = int(one.day), since = int(one.get("since", -1))}
	for site: String in _bands.keys():
		_put_away(site)


func _state(site: String) -> Dictionary:
	if not _kept.has(site):
		_kept[site] = {left = SITES[site].who.size(), out = [], day = -99, since = -1}
	var now: Dictionary = _kept[site]
	if now.left < SITES[site].who.size() and Day.count - now.day >= SITES[site].again and not _bands.has(site):
		now.left = SITES[site].who.size()
		now.out = []
	return now


## 의뢰를 새로 맡았으면 자리를 채운다
func _refill() -> void:
	for site: String in SITES:
		var quest: Dictionary = Requests.taken.get(SITES[site].quest, {})
		if quest and _state(site).since != quest.since:
			_kept[site] = {left = SITES[site].who.size(), out = [], day = -99, since = quest.since}
			_put_away(site)


## 지금 그 자리에 있을 때인가. 칼이 없는 사람이 산책길에서 만나지 않게 길드에 이름을 올린 뒤부터 나타난다
func is_there(site: String) -> bool:
	if not Requests.joined or _state(site).left < 1:
		return false
	if SITES[site].get("night", false) and Day.night < 0.6:
		return false
	match site:
		"wild_orchard": return Settlers.orchard < 0
		"meadow": return Requests.taken.has("goblin_few") or Day.night > 0.6     # 밤에는 밭 쪽으로 내려온다
		"road": return Requests.taken.has("troll")
		"den": return Requests.rank() >= 1 or Requests.taken.has("bandit_den")
	return true


func band_at(site: String) -> Band:
	return _bands.get(site)


func _process(delta: float) -> void:
	if _coming:
		_coming.pop_front().call()
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.35
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var danger := false
	for site: String in SITES:
		var away := Vector2(player.global_position.x - SITES[site].at.x, player.global_position.z - SITES[site].at.z).length()
		var room: String = SITES[site].get("room", "")
		if room != Indoors.now():       # 다른 데 들어가 있다. 방 안의 것은 문밖에서 미리 읽어만 둔다
			if room != "":
				if _bands.has(site):
					_put_away(site)
				if away < COME and is_there(site):
					_is_loaded(site)
			elif _bands.has(site) and not _bands[site].is_hunting():
				_put_away(site)
			continue
		if _bands.has(site):
			danger = danger or _bands[site].is_hunting()
			if (away > LEAVE or SITES[site].get("night", false) and Day.night < 0.35) and not _bands[site].is_hunting():       # 밤에만 걷는 것은 동이 트면 사라진다
				_put_away(site)
		elif away > LEAVE and _ahead.has(site) and _ahead[site].is_ready():
			_ahead.erase(site)
		elif away < COME and Forest.is_outside(player.global_position) and not Deep.holds(player.global_position) and is_there(site) and (site != "den" or is_instance_valid(Den.here) and Den.here.is_built()) and _is_loaded(site):
			_bring(site)
	_mind(danger or RoadEvents.is_fighting() or OldWar.is_fighting())


## 싸우는 동안에는 저절로 저장하지 않는다. 쓰러지면 싸우기 바로 전으로 돌아간다
func _mind(danger: bool) -> void:
	if danger == _minding:
		return
	_minding = danger
	if danger and not Memory.risky:
		Memory.save()
	Memory.risky = danger


## 쓸 파일을 뒤에서 미리 읽는다
func _is_loaded(site: String) -> bool:
	if not _ahead.has(site):
		var files := PackedStringArray(Arms.MODELS)
		for one: String in SITES[site].get("models", [SITES[site].who[0][0]]):
			files.append_array(PersonLook.needs(one) if one not in RisenBody.MADE else RisenBody.needs(one))
		_ahead[site] = Ahead.new(files)
	return _ahead[site].is_ready()


func _bring(site: String) -> void:
	var band := Band.new()
	band.site = site
	add_child(band)
	_bands[site] = band
	var all: Array = SITES[site].who
	band.total = all.size()
	band.leaderless = all[0][0] == "chief" and 0 in _state(site).out
	var out: Array = _state(site).out
	for i in all.size():
		if i in out:
			continue
		band.coming += 1
		_coming.append(_place.bind(band, i))
	if _nearest(site) < 30.0:         # 불러오기로 곁에 나타났을 때는 기다리지 않는다
		_bring_all()
	_coming.append(func() -> void: _ahead.erase(site))


func _place(band: Variant, i: int) -> void:
	if not is_instance_valid(band) or band.is_queued_for_deletion():
		return
	var one: Array = SITES[band.site].who[i]
	var at: Vector3 = SITES[band.site].at + Vector3(one[3].x, 0, one[3].y)
	at.y = _ground(at) if not SITES[band.site].has("room") else _floor(SITES[band.site].room, at)
	var brute: Brute = Bandit.new(one[0]) if one[0] in Bandit.PEOPLE else Sentinel.new() if one[0] == "husk" else Ogre.new() if one[0] == "ogre" else Risen.new(one[0].trim_prefix("risen_"), SITES[band.site].side) if one[0].begins_with("risen_") else Brute.new(one[0])
	if SITES[band.site].has("hard"):
		brute.harden(SITES[band.site].hard)
	brute.band = band
	band.add_child(brute)
	band.coming -= 1
	brute.gone.connect(_on_gone.bind(band.site, one[0], i))
	if brute is Risen:
		brute.place(at, one[4], one[2])
	else:
		brute.setup(one[1], one[2], at, one[4])
	if brute is Sentinel:             # 받침이 없는 갑옷은 처음부터 깨어서 거닌다
		brute.state = "idle"
	if one.size() > 5 and brute is Bandit:
		brute.perched = one[5]


func _bring_all() -> void:
	while _coming:
		_coming.pop_front().call()


func _nearest(site: String) -> float:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	return Vector2(player.global_position.x - SITES[site].at.x, player.global_position.z - SITES[site].at.z).length() if player else 0.0


func _put_away(site: String) -> void:
	if _bands.has(site):
		_bands[site].queue_free()
		_bands.erase(site)


func _on_gone(_slain: bool, site: String, kind: String, which: int) -> void:
	_kept[site].out.append(which)
	_kept[site].left -= 1
	_kept[site].day = Day.count
	if site == "wild_orchard" and _kept[site].left < 1:       # 되찾은 과수원에는 주인이 돌아온다
		Settlers.free_orchard()
	Requests.count_deed("hunt", "bandit" if kind in Bandit.PEOPLE and not site.begins_with("wild_") else kind)
	if site.begins_with("wild_"):
		Requests.count_deed("hunt", site)


## 방의 바닥
func _floor(room: String, at: Vector3) -> float:
	var level := Indoors.origin(room).y
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, level + 1.9, at.z), Vector3(at.x, level - 6.0, at.z)))
	return hit.position.y if hit else level


func _ground(at: Vector3) -> float:
	if Wilds.holds(at):
		return Wilds.height(at.x, at.z)
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 6, at.z), Vector3(at.x, -14, at.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else -4.0
