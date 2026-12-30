extends Node
## 마을이 아는 일. 누가 다치고 죽었는지, 누가 보았는지, 소문이 어디까지 퍼졌는지를 기억한다.
## 본 사람만 바로 알고, 나머지는 서로 이야기하며 알게 된다. 경비병이 알게 되면 플레이어를 잡으러 온다.
## 소식: {kind, whom, day, known 아는 사람들, told 플레이어에게 그 말을 한 사람들}
## kind: hurt 플레이어가 다치게 함, kill 플레이어가 죽임, death 죽음, saved 플레이어가 살림, kind 다정하게 대함(가족과 친구에게만 퍼진다)

const GUARD := "lothar"
const REPORT := 12.0             ## 본 사람이 경비병에게 알리기까지(초)
const SPREAD := 28.0             ## 소문이 한 사람에게 더 퍼지는 데 걸리는 시간
const FORGET := 3                ## 벌을 받고 이만큼 지나야 사람들이 다시 말을 섞는다
const FINE := 5
const TERMS := {"hurt": 1, "kill": 3}     ## 갇히는 밤의 수
const SIGHT := 20.0
const CELL_DOOR := Vector3(-4.3, 0, 27.6)  ## 종탑에서 풀려나 서는 자리

signal buried

var news: Array = []
var graves := {}                 ## 죽어서 마을을 떠난 사람: 이름 -> 죽은 날

var _spread := SPREAD
var _day := 0
var _screen := CanvasLayer.new()
var _dark := ColorRect.new()
var _words: Label
var locking := false             ## 갇히는 장면이 나오는 중이다


func _ready() -> void:
	_screen.layer = 11
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.color = Color(0, 0, 0, 0)
	_dark.visible = false
	_screen.add_child(_dark)
	_words = UiStyle.label(UiStyle.REGULAR, 20, UiStyle.INK)
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.modulate.a = 0.0
	_screen.add_child(_words)
	add_child(_screen)
	_day = Day.count
	Memory.keep(self, "village")


func remember() -> Dictionary:
	return {news = news.duplicate(true), graves = graves.duplicate(), day = _day}


func recall(kept: Dictionary) -> void:
	news = kept.get("news", []).duplicate(true)
	graves = kept.get("graves", {}).duplicate()
	_day = int(kept.get("day", Day.count))


func _process(delta: float) -> void:
	if _day != Day.count:   # 하룻밤이 지나면 모두가 안다
		_day = Day.count
		news = news.filter(func(item: Dictionary) -> bool: return item.kind != "kind" or Day.count - int(item.day) < 3)
		for item: Dictionary in news:
			if not item.known.is_empty():
				tell_all(item)
				if item.kind in TERMS and SettlerErrand.is_settler(item.whom) and is_well(GUARD):     # 넓은 땅에서 해친 일은 하루 뒤에 전갈로 온다
					_learn(item, GUARD)
	for item: Dictionary in news:
		if item.get("report", 0.0) > 0.0:
			item.report -= delta
			if item.report <= 0.0 and circle(item.whom) == "" and item.known.any(func(who: String) -> bool: return is_well(who)) and is_well(GUARD):
				_learn(item, GUARD)
	_spread -= delta * Day.hurry
	if _spread <= 0.0:
		_spread = SPREAD
		if news.any(func(item: Dictionary) -> bool: return Ties.GOSSIP in item.known) and is_well(Ties.GOSSIP):
			_spread *= 0.6
		for item: Dictionary in news:
			var ears := _living().filter(func(who: String) -> bool: return who not in item.known and _concerns(item, who))
			if item.known.any(func(who: String) -> bool: return is_well(who)) and not ears.is_empty():
				var close := ears.filter(func(who: String) -> bool: return item.known.any(func(other: String) -> bool: return Ties.is_near(who, other)))
				_learn(item, close.pick_random() if not close.is_empty() and randf() < 0.75 else ears.pick_random())


## 새로운 일이 생겼다. known은 그 자리에서 본 사람들
func add_news(kind: String, whom: String, known: Array) -> void:
	for item: Dictionary in news:
		if item.kind == kind and item.whom == whom and item.day == Day.count and not item.has("paid"):
			for who: String in known:
				_learn(item, who)
			return
	if kind in ["hurt", "kill", "saved"]:
		Deeds.add(kind, whom)
	var item := {kind = kind, whom = whom, day = Day.count, known = [], told = [], report = REPORT if kind in TERMS else 0.0}
	news.append(item)
	for who: String in known:
		_learn(item, who)


func tell_all(item: Dictionary) -> void:
	for who: String in _living():
		if _concerns(item, who):
			_learn(item, who)


## 소식이 도는 울타리: 마을, 큰 도시, 넓은 땅의 고장마다
static func circle(who: String) -> String:
	return "city" if CitizenErrand.is_citizen(who) else SettlerErrand.land_of(who)


## 다정한 일은 가까운 사람들 사이에서만 이야깃거리가 된다
## 큰 도시의 일은 도시 사람들만, 마을의 일은 마을 사람들만 안다
func _concerns(item: Dictionary, who: String) -> bool:
	if circle(item.whom) != circle(who):
		return false
	return item.kind != "kind" or Ties.is_near(who, item.whom)


func _learn(item: Dictionary, who: String) -> void:
	if who not in item.known:
		item.known.append(who)
		Ties.feel(item.kind, item.whom, who)


## 그 사람이 알지만 아직 플레이어에게 꺼내지 않은 소식
func untold(who: String, kind: String) -> Array:
	return news.filter(func(item: Dictionary) -> bool: return item.kind == kind and who in item.known and who not in item.told and item.whom != who)


## 그 사람을 아는 이들 가운데, 이 일을 본 사람
func who_knows(kind: String, whom: String) -> Array:
	var all := []
	for item: Dictionary in news:
		if item.kind == kind and item.whom == whom:
			all.append_array(item.known)
	return all


## 플레이어를 사람 죽인 이로 알고 피하는가
func is_shunned_by(who: String) -> bool:
	return news.any(func(item: Dictionary) -> bool: return item.kind == "kill" and who in item.known and (not item.has("paid") or Day.count - int(item.paid) < FORGET))


## 가족을 해친 일을 알고 아직 용서하지 않았는가
func is_kin_angry(who: String) -> bool:
	return news.any(func(item: Dictionary) -> bool: return item.kind in TERMS and who in item.known and item.whom in Ties.family(who) and Day.count - int(item.get("paid", item.day)) < FORGET)


## 경비병이 잡으려는 까닭: "" 없음, hurt, kill
func wanted() -> String:
	var worst := ""
	for item: Dictionary in news:
		if item.kind in TERMS and not item.has("paid") and GUARD in item.known:
			worst = "kill" if item.kind == "kill" or worst == "kill" else "hurt"
	return worst


## 경비병이 알고 있는, 아직 값을 치르지 않은 일의 수
func unpaid() -> int:
	return news.filter(func(item: Dictionary) -> bool: return item.kind in TERMS and not item.has("paid") and GUARD in item.known).size()


## 경비병이 아는 일의 값을 치렀다
func settle() -> void:
	for item: Dictionary in news:
		if item.kind in TERMS and GUARD in item.known:
			item["paid"] = Day.count


## 누군가 다치거나 죽은 일이 있는가
func has_harm() -> bool:
	return PersonHarm.PEOPLE.keys().any(func(who: String) -> bool: return harm_of(who) != null and harm_of(who).state != "well")


func harm_of(who: String) -> PersonHarm:
	var talk := get_tree().get_first_node_in_group(who)
	return talk.harm if talk != null else null


func is_alive(who: String) -> bool:
	var harm := harm_of(who)
	return not graves.has(who) and harm != null and harm.state != "dead"


func is_well(who: String) -> bool:
	return is_alive(who) and harm_of(who).state != "down"


func _living() -> Array:
	return PersonHarm.PEOPLE.keys().filter(func(who: String) -> bool: return is_well(who))


## 그 자리에서 벌어진 일을 볼 수 있는 사람들
func witnesses(at: Vector3, but: String) -> Array:
	var seen := []
	for who: String in _living():
		var talk: PersonTalk = get_tree().get_first_node_in_group(who)
		if who == but or not talk.owner.visible or talk.eyes().distance_to(at) > SIGHT or not Place.is_together(talk.owner.global_position, at):
			continue
		if Place.of(at).get_slice("_", 0) in ["home", "shop"]:       # 방 하나짜리 집 안에서는 상 너머로도 다 보인다
			seen.append(who)
			continue
		var query := PhysicsRayQueryParameters3D.create(talk.eyes(), at + Vector3(0, 0.3, 0))
		var hit: Dictionary = talk.owner.get_world_3d().direct_space_state.intersect_ray(query)
		# 사람에 가린 것은 가린 것으로 치지 않는다
		if not hit or hit.collider is AnimatableBody3D or hit.collider is CharacterBody3D or hit.position.distance_to(at) < 0.9:
			seen.append(who)
	return seen


## 도시의 경비병에게 붙잡혀 값을 치렀다
func settle_city() -> void:
	for item: Dictionary in news:
		if item.kind in TERMS and CitizenErrand.is_citizen(item.whom):
			item["paid"] = Day.count


func bury(who: String) -> void:
	graves[who] = Day.count
	buried.emit()


## 화면이 어두워진 동안 then을 하고, 글을 보여 준 뒤 다시 밝아진다
func black_out(words: String, then: Callable) -> void:
	if locking:
		return
	locking = true
	Memory.risky = true
	_dark.visible = true
	var fall := create_tween()
	fall.tween_property(_dark, "color:a", 1.0, 0.9)
	await fall.finished
	then.call()
	_words.text = words
	var show_words := create_tween()
	show_words.tween_property(_words, "modulate:a", 1.0, 0.6)
	show_words.tween_interval(2.4)
	show_words.tween_property(_words, "modulate:a", 0.0, 0.6)
	await show_words.finished
	Memory.risky = false
	Memory.save()
	var wake := create_tween()
	wake.tween_property(_dark, "color:a", 0.0, 1.4)
	await wake.finished
	_dark.visible = false
	locking = false


## 종탑에 갇혔다가 풀려난다
func lock_up() -> void:
	if locking:
		return
	locking = true
	var nights: int = TERMS.get(wanted(), 1)
	var player := get_tree().get_first_node_in_group("player")
	Memory.risky = true
	_dark.visible = true
	var fall := create_tween()
	fall.tween_property(_dark, "color:a", 1.0, 1.5)
	await fall.finished
	for i in nights:
		Day.skip_to("night")
		Happenings.sleep_through()
		Day.skip_to("morning", 50.0)
	settle()
	await get_tree().process_frame
	get_tree().call_group("errands", "start_day")
	player.release(CELL_DOOR, Vector3(0.5, 1.4, 20.0))
	_words.text = "종탑의 찬 돌바닥에서 %s 밤을 보냈다." % Purse.words(nights)
	var show_words := create_tween()
	show_words.tween_property(_words, "modulate:a", 1.0, 0.7)
	show_words.tween_interval(2.0)
	show_words.tween_property(_words, "modulate:a", 0.0, 0.7)
	await show_words.finished
	Memory.risky = false
	Memory.save()
	var wake := create_tween()
	wake.tween_property(_dark, "color:a", 0.0, 2.0)
	await wake.finished
	_dark.visible = false
	locking = false
	get_tree().call_group(GUARD, "see_off")
