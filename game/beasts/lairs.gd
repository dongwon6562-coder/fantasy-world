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
	match site:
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
		if _bands.has(site):
			danger = danger or _bands[site].is_hunting()
			if away > LEAVE and not _bands[site].is_hunting():
				_put_away(site)
		elif away > LEAVE and _ahead.has(site) and _ahead[site].is_ready():
			_ahead.erase(site)
		elif away < COME and Forest.is_outside(player.global_position) and not Deep.holds(player.global_position) and is_there(site) and (site != "den" or is_instance_valid(Den.here) and Den.here.is_built()) and _is_loaded(site):
			_bring(site)
	_mind(danger)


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
			files.append_array(PersonLook.needs(one))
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
	at.y = _ground(at)
	var brute: Brute = Bandit.new(one[0]) if one[0] in Bandit.PEOPLE else Brute.new(one[0])
	brute.band = band
	band.add_child(brute)
	band.coming -= 1
	brute.gone.connect(_on_gone.bind(band.site, one[0], i))
	brute.setup(one[1], one[2], at, one[4])
	if one.size() > 5 and brute is Bandit:
		brute.perched = one[5]


func _bring_all() -> void:
	while _coming:
		_coming.pop_front().call()


func _nearest(site: String) -> float:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	return player.global_position.distance_to(SITES[site].at) if player else 0.0


func _put_away(site: String) -> void:
	if _bands.has(site):
		_bands[site].queue_free()
		_bands.erase(site)


func _on_gone(_slain: bool, site: String, kind: String, which: int) -> void:
	_kept[site].out.append(which)
	_kept[site].left -= 1
	_kept[site].day = Day.count
	Requests.count_deed("hunt", "bandit" if kind in Bandit.PEOPLE else kind)


func _ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 6, at.z), Vector3(at.x, -14, at.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else -4.0
