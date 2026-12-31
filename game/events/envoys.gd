extends Node
## 말하는 고블린의 사신. 큰 갈림길의 둘째다. 왕좌가 정해진 뒤 강가에 말하는 고블린의 천막이 서고, 오르덴하임의 기사가 이들을 내쫓으러 온다.
## 불에 탄 짚가리의 흔적을 살피고, 밤의 습격을 막거나 모른 척하고, 사흘 뒤 밀밭 마을의 우물가에서 함께 살지, 금을 그을지, 떠나게 할지 정한다.
## 가만히 있는 것도 고르는 것이다. 아무것도 하지 않으면 기사의 말대로 된다.

signal changed

const ENDS := {"together": "말하는 고블린과 함께 살기로 했다", "apart": "돌로 금을 긋고, 이레마다 장을 열기로 했다", "away": "말하는 고블린이 떠났다"}
const AFTER := 2                 ## 왕좌가 정해지고 소문이 올 때까지의 날수
const FIRE := 3                  ## 소문을 듣고도 가 보지 않으면 이만큼 뒤에 불이 난다
const LATE := 3                  ## 불이 난 뒤 이만큼 모른 척하면 그 밤에 습격이 온다
const WAIT := 3                  ## 습격이 지나고 모임까지의 날수
const FAIR := 7                  ## 다리의 장이 서는 사이
const GRUDGE := 7                ## 루이제가 과수원을 잠가 두는 날수
const RICK := Vector2(805, -302.6) ## 불탄 짚가리
const WELL := Vector2(856.0, -303.4)      ## 모임이 열리는 우물가의 가운데
const CLUES := {"knot": "끊어진 끈이 떨어져 있다. 매듭이 왼쪽으로 감겨 있다.", "claw": "진흙에 맨발 자국이 있다. 앞에 발톱 자국이 넷, 나란히 깊다. 강가의 천막 앞에는 이런 자국이 없었다.", "tooth": "타다 만 자루 곁에 이빨 자국이 난 뼈가 굴러다닌다. 날로 뜯어 먹은 뼈다."}

var stage := ""                  ## "" 아직, "heard" 소문을 들었다, "met" 만났다, "fire" 짚가리가 탔다, "siege" 습격의 밤, "moot" 모임을 기다린다, "done" 정해졌다
var since := -1
var on := -1                     ## 습격이 오는 날, 그다음에는 모임이 열리는 날
var end := ""                    ## 정해진 것: together, apart, away
var ended := -1
var night := ""                  ## 습격의 밤에 내가 한 일: "saved" 지켰다, "alone" 가지 않았다, "joined" 기사와 함께 내쫓았다
var clues := []
var proved := false              ## 기사에게 흔적을 보였다
var pledged := false             ## 기사와 다리에서 만나기로 했다
var said := ""                   ## 모임에서 내가 한 말
var sheep := ""                  ## 비올라의 양값: "" 모름, "ask" 펠카에게 들었다, "paid" 비올라에게 말했다, "done"
var cut := 0                     ## 내가 벤 고블린
var _wait := 0.0
var _raid: CampRaid


func _ready() -> void:
	Memory.keep(self, "envoys")


func remember() -> Dictionary:
	return {stage = stage, since = since, on = on, end = end, ended = ended, night = night, clues = clues.duplicate(), proved = proved, pledged = pledged, said = said, sheep = sheep, cut = cut}


func recall(kept: Dictionary) -> void:
	stage = kept.get("stage", "")
	since = int(kept.get("since", -1))
	on = int(kept.get("on", -1))
	end = kept.get("end", "")
	ended = int(kept.get("ended", -1))
	night = kept.get("night", "")
	clues = kept.get("clues", []).duplicate()
	proved = kept.get("proved", false)
	pledged = kept.get("pledged", false)
	said = kept.get("said", "")
	sheep = kept.get("sheep", "")
	cut = int(kept.get("cut", 0))
	if is_instance_valid(_raid):
		_raid.queue_free()
	_raid = null
	changed.emit()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null or stage == "done":
		return
	if stage in ["heard", "met", "fire", "moot"] and not Village.is_alive("izrik") and not is_instance_valid(Moot.here):      # 사신이 죽으면 이야기도 거기서 끝난다
		settle("")
		return
	match stage:
		"":
			if Throne.stage == "done" and Day.count - Throne.settled >= AFTER and _is_morning():
				_move("heard")
				_tell("동쪽에서 온 짐꾼이 말한다. 아우렌 다리 곁 강가에 고블린이 천막을 쳤는데, 사람 말을 하더라고.")
		"heard":
			if Day.count - since >= FIRE and _is_morning():
				_burn()
		"met":
			if Day.count > since and _is_morning():
				_burn()
		"fire":
			if on < 0 and Day.count - since >= LATE and _is_morning():
				on = Day.count
			if on >= 0 and (Day.count == on and Day.part in [1, 2] or Day.count > on):
				_move("siege")
				if Day.count > on:   # 그 밤을 통째로 지나쳤다
					_dawn("alone")
				else:
					_tell("동쪽 강가의 하늘이 붉다. 말하는 고블린의 천막 쪽이다." if not pledged else "해가 졌다. 기사가 아우렌 다리에서 기다린다. 강가에서는 고함 소리가 들려온다.")
		"siege":
			if is_instance_valid(_raid):
				return
			if Day.count > on or Day.part not in [1, 2]:
				_dawn("alone")
			elif Wilds.here != null and Vector2(player.global_position.x, player.global_position.z).distance_to(EnvoyCamp.MIDDLE) < 46.0 and EnvoyCamp.here != null and EnvoyCamp.here.is_up() and not Village.locking:
				_raid = CampRaid.new()
				_raid.finished.connect(func(won: bool) -> void: _dawn("saved" if won else "alone"))
				EnvoyCamp.here.add_child(_raid)
		"moot":
			if not is_instance_valid(Moot.here) and (Day.count > on or Day.count == on and Day.part in [0, 1, 2]):      # 모임이 나 없이 끝났다
				settle("")


func _is_morning() -> bool:
	return Day.PARTS[Day.part][0] in ["morning", "day"]


func _move(to: String) -> void:
	stage = to
	since = Day.count
	changed.emit()


# ---------------------------------------------------------------- 나아가기

## 이즈릭과 처음 말을 나눴다
func meet() -> void:
	if stage in ["", "heard"]:
		_move("met")
		Deeds.add("env_met")


func _burn() -> void:
	_move("fire")
	on = -1
	_tell("밀밭 마을 서쪽 끝에서 짚가리가 탔다고 한다. 사람들은 강가의 고블린이 한 짓이라고 수군거린다.")


## 불 이야기를 이즈릭이나 기사와 나눴거나 흔적을 보았다. 그날 밤에 습격이 온다
func learn() -> void:
	if stage != "fire" or on >= 0:
		return
	on = Day.count if Day.part in [4, 5] or Day.part == 0 and Day.through() < 0.8 else Day.count + 1
	changed.emit()


func find_clue(what: String) -> void:
	_tell(CLUES[what])
	if what in clues:
		return
	clues.append(what)
	learn()
	changed.emit()
	if clues.size() == CLUES.size():
		_tell("이 불은 강가의 고블린이 지른 것이 아니다. 기사 베른하르트에게 보여 주자.")


func has_proof() -> bool:
	return "knot" in clues and "claw" in clues


func prove() -> void:
	proved = true
	pledged = false
	Deeds.add("env_proof")
	changed.emit()


func pledge() -> void:
	pledged = true
	learn()
	changed.emit()
	_tell("해가 지면 아우렌 다리에서 기사를 만나기로 했다. 가지 않아도 된다.")


## 습격의 밤이 지났다
func _dawn(how: String) -> void:
	if stage != "siege":
		return
	_raid = null
	night = how
	Deeds.add("env_" + how)
	if how == "saved":
		for who: String in ["izrik", "pelka", "dorg"]:
			Bonds.shift(who, 4.0)
		Requests.count_deed("rescue", "envoys")
	_move("moot")
	on = Day.count + WAIT + (0 if _is_morning() else 1)
	changed.emit()
	if how == "alone":
		_tell("강가에서 다섯이 죽었다고 한다. 사람은 아무도 가지 않았다." )
	_tell("%s 낮에 밀밭 마을 우물가에서 말하는 고블린을 어떻게 할지 정한다." % _when())


## 기사와 함께 다리를 건너 고블린을 내쫓았다. 모임은 열리지 않는다
func drive_out() -> void:
	night = "joined"
	Deeds.add("env_joined")
	for who: String in ["izrik", "pelka", "dorg"]:
		Bonds.shift(who, -8.0)
	Bonds.shift("bernhard", 2.0)
	_close("away")


## 모임에서 내 말이 통하는가. 함께 살자는 말은 믿을 거리가 있어야 통한다
func outcome(word: String) -> String:
	var trust := proved or night == "saved" or has_proof()
	match word:
		"together": return "together" if trust else "apart"
		"apart": return "apart"
		"away": return "away"
	return "apart" if (proved or has_proof()) and night == "saved" else "away"      # 말하지 않았거나 가지 않았다


func settle(word: String) -> String:
	said = word
	var how := outcome(word) if Village.is_alive("izrik") else "away"
	Deeds.add("env_" + how if word == how else "env_weak" if word == "together" else "env_silent")
	if word in ["together", "apart"]:
		for who: String in ["izrik", "pelka", "dorg"]:
			Bonds.shift(who, 2.0)
	_close(how)
	if word == "":
		_tell({"together": "", "apart": "우물가에서 정해졌다고 한다. 들판에 돌로 금을 긋고, 이레마다 다리에서 장을 연다.", "away": "우물가에서 정해졌다고 한다. 말하는 고블린은 해가 지기 전에 천막을 걷었다."}[how])
	return how


func _close(how: String) -> void:
	end = how
	stage = "done"
	since = Day.count
	ended = Day.count
	changed.emit()


# ---------------------------------------------------------------- 지금 어떤가

func has_camp() -> bool:
	return stage in ["heard", "met", "fire", "siege", "moot"] or stage == "done" and end != "away"


func is_siege() -> bool:
	return stage == "siege"


## 모임이 열리는 낮인가
func is_moot() -> bool:
	return stage == "moot" and Day.count == on and Day.PARTS[Day.part][0] == "day"


## 다리에 장이 서는 날인가
func is_fair() -> bool:
	return stage == "done" and end == "apart" and Day.count > ended and (Day.count - ended) % FAIR == 1


## 함께 산 지 며칠이 지나 강가에 돌집이 섰다
func has_house() -> bool:
	return end == "together" and Day.count - ended >= 4


## 루이제가 과수원을 잠갔다
func is_orchard_shut() -> bool:
	return end == "together" and Day.count - ended < GRUDGE


## 네 사람의 하루가 이것으로 갈린다
func is_so(what: String) -> bool:
	match what:
		"relief": return night == "saved" and stage == "moot" and Day.count == since
		"camp": return has_camp() and not is_moot()
		"moot": return is_moot() or is_instance_valid(Moot.here)
		"village": return end == "together" and Day.count > ended
		"not_village": return has_camp() and not is_moot() and not (end == "together" and Day.count > ended) and not is_fair()
		"fair": return is_fair()
		"betrayed": return night == "joined" and Day.count - ended <= 1
		"straw": return stage == "fire"
		"bridge": return pledged and stage in ["fire", "siege"]
		"stay": return stage == "moot" and not is_moot()
		"guard": return stage == "done" and end == "away"
	return false


func raiders() -> int:
	return {"together": -2, "apart": -1, "away": 2}.get(end, 0)


## 내 손이 얼마나 물들었는가
func blood() -> int:
	return maxi(cut, 3 * int(Requests.done.get("goblin_few", 0)) + 6 * int(Requests.done.get("goblin_camp", 0)))


# ---------------------------------------------------------------- 수첩

func _when() -> String:
	var left := on - Day.count
	return "오늘" if left <= 0 else "내일" if left == 1 else "%d일 뒤" % left


func promises() -> Array:
	match stage:
		"heard":
			return [{key = "envoys", title = "말하는 고블린", from = "동쪽에서 온 소문", text = "아우렌 다리 곁 강가에 고블린이 천막을 쳤다. 사람 말을 한다고 한다. 칼은 넣고 가 보자.", goal = "place envoycamp", ready = false}]
		"met":
			return [{key = "envoys", title = "말하는 고블린", from = "사신 이즈릭", text = "장군에게 쫓겨 온 서른한 식구가 강가의 땅을 빌리고 싶어 한다. 마을이 어떻게 나올지 며칠 지켜보자.", goal = "place envoycamp", ready = false}]
		"fire":
			if has_proof() and not proved:
				return [{key = "envoys", title = "짚가리의 불", from = "불탄 자리에서", text = "매듭과 발톱 자국은 강가의 고블린 것이 아니다. 낮에 불탄 짚가리 곁의 기사 베른하르트에게 보여 주자.", goal = "who bernhard", ready = true}]
			return [{key = "envoys", title = "짚가리의 불", from = "밀밭 마을", text = "마을 서쪽 끝의 짚가리가 탔다. 정말 고블린이 한 짓인지 흔적을 살펴보자. (%d/%d)%s" % [clues.size(), CLUES.size(), " 오늘 밤 다리에서 기사를 만나기로 했다." if pledged else ""], goal = "place burntrick", ready = false}]
		"siege":
			return [{key = "envoys", title = "강가의 밤", from = "붉은 하늘", text = "들의 고블린이 강가의 천막을 덮쳤다. 가서 막거나, 다리의 기사에게 가거나, 문을 닫고 잘 수 있다." if pledged else "들의 고블린이 강가의 천막을 덮쳤다. 가서 막을 수 있다. 가지 않는 것도 내가 고르는 것이다.", goal = "place envoycamp", ready = true}]
		"moot":
			return [{key = "envoys", title = "우물가의 모임", from = "밀밭 마을", text = "%s 낮에 우물가에서 말하는 고블린을 어떻게 할지 정한다. 함께 살자고 하려면 믿을 만한 까닭이 있어야 한다. 가지 않으면 나 없이 정해진다." % _when(), terms = "흔적을 %s. 습격의 밤에 천막을 %s." % ["보여 주었다" if proved else "보여 주지 못했다", "지켰다" if night == "saved" else "지키지 못했다"], goal = "place kornau", ready = is_moot()}]
	if sheep == "ask":
		return [{key = "sheep", title = "양값", from = "펠카", text = "언덕의 양치기 비올라에게 양값이 모자랐는지 물어봐 주자.", goal = "who viola", ready = false}]
	if sheep == "paid" and has_camp():
		return [{key = "sheep", title = "양값", from = "비올라의 말", text = "모자라지 않았다고 펠카에게 전하자.", goal = "who pelka", ready = true}]
	return []


func effects() -> Array:
	match end:
		"together": return ["낮이면 펠카가 우물가에 약초 자리를 편다. 도르그는 무뎌진 것을 갈아 준다.", "길을 아는 이웃이 생겨 밤의 고블린이 크게 줄었다.", "루이제는 과수원 문을 이레 동안 잠갔다. 모두가 기뻐한 것은 아니다."]
		"apart": return ["들판에 낮은 돌로 금을 그었다. 고블린은 넘지 않는다.", "이레마다 아우렌 다리에서 장이 선다.", "밤의 고블린이 조금 줄었다."]
		"away": return ["강가에는 식은 재만 남았다.", "흰 옷의 기사들이 다리를 지킨다. 돈은 받지 않는다.", "말하는 고블린이 막고 있던 길로 들의 무리가 내려온다. 밤이 더 시끄럽다."]
	return []


# ---------------------------------------------------------------- 마을 사람들의 말

func words_for(who: String) -> Array:
	if stage == "done":
		return ["env_" + end] if Day.count - ended >= (1 if SettlerErrand.is_settler(who) else 3) else []
	if stage in ["fire", "moot"] and SettlerErrand.is_settler(who) or stage in ["met", "fire", "moot"] and Day.count - since >= 1:
		return ["env_camp"]
	return []


func _tell(words: String) -> void:
	if words:
		get_tree().call_group("notice", "tell", words)


## 시험할 때 다음 단계로 넘긴다
func call_up() -> String:
	match stage:
		"":
			_move("heard")
			return "강가에 천막이 섰어요"
		"heard", "met":
			_burn()
			return "짚가리가 탔어요. 마을 서쪽 끝이에요"
		"fire":
			if on != Day.count:
				on = Day.count
				changed.emit()
				return "오늘 밤 강가에 습격이 와요"
			return "밤이 되면 강가로 가 보세요"
		"siege":
			return "지금 강가로 가 보세요"
		"moot":
			if on != Day.count:
				on = Day.count
				changed.emit()
				return "오늘 낮에 우물가에서 모여요"
			settle("together")
			return ENDS[end]
	var next: String = {"together": "apart", "apart": "away", "away": ""}[end]
	if next:
		night = "saved"
		_close(next)
		return ENDS[next]
	recall({})
	return "처음으로 돌렸어요"
