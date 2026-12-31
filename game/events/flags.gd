extends Node
## 종탑의 깃발. 어린 왕과 공작이 저마다 제 깃발을 걸라는 편지를 보내고, 나흘 뒤 저녁에 마을 사람들이 돌을 놓아 정한다.
## 저마다 까닭이 있어 색을 고르고, 나는 한 사람씩 찾아가 듣고 마음을 돌릴 수 있다. 모른 척해도 저녁은 온다.
## 무엇이 걸리느냐에 따라 길과 빵값과 밤이 달라지고, 며칠 뒤 그 색에만 있는 일이 하나 더 찾아온다.

signal changed
signal raised(side: String)

const SIDES := ["blue", "red", "green"]
const NAMES := {"blue": "어린 왕의 푸른 깃발", "red": "공작의 붉은 깃발", "green": "마을의 초록 깃발"}
const SHORT := {"blue": "푸른 깃발", "red": "붉은 깃발", "green": "초록 깃발"}
const FIRST_DAY := 5             ## 이보다 먼저는 편지가 오지 않는다
const KNOWN := 8                 ## 이만큼의 사람과 인사한 다음에 온다
const TALKS := 4                 ## 편지가 온 뒤 정하기까지의 날수
const AFTER := 3                 ## 깃발이 걸린 뒤 다음 일이 찾아오는 날수
const TOLL := 2                  ## 푸른 깃발의 마을에서 온 사람이 성문에서 내는 동전
const BRIBE := 40
const GIFT := 30                 ## 어린 왕이 보낸 동전
const SCRAP := 6
const LOAVES := 3
## 돌을 놓는 사람: [마음에 둔 색, 마음을 돌리기 어려운 정도]
const MINDS := {
	"baker": ["red", 2.0], "innkeeper": ["red", 2.0], "linet": ["red", 1.8], "gunter": ["red", 1.0], "ida": ["red", 3.0], "hilda": ["red", 2.4], "jan": ["red", 2.0], "greta": ["red", 1.4],
	"neighbor": ["blue", 2.0], "helga": ["blue", 1.0], "lothar": ["blue", 4.5], "elsa": ["blue", 2.5], "klara": ["blue", 0.6], "bea": ["blue", 1.5], "sophie": ["blue", 2.4], "konrad": ["blue", 3.4],
	"berta": ["green", 3.0], "hagen": ["green", 3.4], "valter": ["green", 2.4], "kaspar": ["green", 3.4], "fritz": ["green", 3.0], "luka": ["green", 1.8],
}
const WAVERING := ["helga", "klara"]     ## 아무도 찾아와 묻지 않으면 겁이 나서 붉은 돌을 놓는다
## 마음을 돌릴 때 내세울 까닭. 앞의 것은 들은 세상 이야기, "asked 이름"은 깃발을 두고 그 사람에게 들은 말
const PROOFS := {
	"blue": ["egon aurenfeld_king", "elsa aurenfeld_king", "lothar aurenfeld_king", "rosa aurenfeld_nobles", "oskar war_carts", "asked kaspar", "asked valter", "asked konrad"],
	"red": ["valter kardun_wheat", "lothar goblins_outcast", "linet belmare_queen", "ida belmare_sea", "asked hilda", "asked linet", "asked ida", "asked innkeeper"],
	"green": ["gerda guild_free", "fritz emperor_war", "valter aurenfeld_nobles", "luka war_muster", "kaspar war_muster", "asked gerda", "asked fritz", "asked kaspar", "asked valter"],
}
const TELLERS := ["lothar", "greta", "finn", "valter", "baker"]
const POST := {"at": [-6.0, 27.6], "look": [-3.0, 19.0], "stay": [80, 120], "do": ["nod", "loosen"], "post": true, "dry": true}      ## 붉은 깃발 아래 카스파가 서는 자리

var stage := ""                  ## "" 아직, "open" 편지가 왔다, "vote" 저녁에 모였다, "done" 걸렸다
var since := -1                  ## 편지가 온 날
var on := -1                     ## 정하는 날
var side := ""                   ## 걸린 깃발
var hung := -1                   ## 걸린 날
var minds := {}                  ## 지금 저마다의 마음
var asked := []                  ## 생각을 들은 사람
var follow := ""                 ## 다음 일을 어떻게 했는가: "", kept/told, sold/refused, spears/pot
var mine := ""                   ## 내가 놓은 돌
var count := {}                  ## 놓인 돌의 수
var gone := []                   ## 도시에서 통행세를 낸 날
var _tried := {}                 # 마음을 돌리려다 못 돌린 날
var _seen := -1
var _wait := 0.0


func _ready() -> void:
	Memory.keep(self, "flags")


func remember() -> Dictionary:
	return {stage = stage, since = since, on = on, side = side, hung = hung, minds = minds.duplicate(), asked = asked.duplicate(), follow = follow, mine = mine, count = count.duplicate(), gone = gone.duplicate(), tried = _tried.duplicate()}


func recall(kept: Dictionary) -> void:
	stage = kept.get("stage", "")
	if stage == "vote":              # 모여 있던 가운데를 불러왔으면 다시 모인다
		stage = "open"
	since = int(kept.get("since", -1))
	on = int(kept.get("on", -1))
	side = kept.get("side", "")
	hung = int(kept.get("hung", -1))
	minds = kept.get("minds", {}).duplicate()
	asked = kept.get("asked", []).duplicate()
	follow = kept.get("follow", "")
	mine = kept.get("mine", "")
	count = {}
	for one: String in kept.get("count", {}):
		count[one] = int(kept.count[one])
	gone = kept.get("gone", []).map(func(day: Variant) -> int: return int(day))
	_tried = {}
	for who: String in kept.get("tried", {}):
		_tried[who] = int(kept.tried[who])
	_seen = -1
	changed.emit()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	if stage == "" and Day.count >= FIRST_DAY and Day.part in [4, 5] and _met() >= KNOWN and Village.is_alive("lothar") and Village.wanted() == "":
		open()
	elif stage == "open" and Day.count == on and (Happenings.is_taken() or Happenings.is_today("flood")) and Day.part in [4, 5]:
		on += 1                      # 큰 사건이 있는 날에는 모이지 않는다
		changed.emit()
		_tell("오늘은 다들 정신이 없다. 깃발은 내일 저녁에 정하기로 했다.")
	elif stage == "open" and (Day.count > on or Day.count == on and Day.part == 2 and Day.through() > 0.10):
		settle("")                   # 내가 없는 사이에 정해졌다
	if stage == "done" and side == "blue" and follow == "sold" and Day.part >= 3:
		_turn_red()


func _met() -> int:
	var many := 0
	for who: String in PersonHarm.PEOPLE:
		if SettlerErrand.is_settler(who):       # 아벤탈의 일이니 먼 고장에서 만난 사람은 세지 않는다
			continue
		var talk := get_tree().get_first_node_in_group(who) as PersonTalk
		many += int(talk != null and talk.has_met())
	return many


## 편지 두 통이 왔다
func open() -> void:
	stage = "open"
	since = Day.count
	on = Day.count + TALKS
	minds = {}
	for who: String in MINDS:
		minds[who] = MINDS[who][0]
	changed.emit()
	_tell("종탑에 편지 두 통이 왔다고 한다. 광장이 술렁인다.")


## 시험할 때 곧바로 부른다. 편지가 와 있으면 정하는 저녁을 오늘로 당기고, 정해진 뒤면 처음부터 다시 한다
func call_up() -> String:
	if stage == "open":
		on = Day.count if Day.part in [3, 4, 5] or Day.part == 0 else Day.count + 1
		changed.emit()
		return "%s 저녁에 종탑 앞에서 정해요" % ("오늘" if on == Day.count else "내일")
	if stage == "vote":
		return "지금은 안 돼요"
	side = ""
	follow = ""
	mine = ""
	hung = -1
	asked = []
	_tried = {}
	open()
	return "편지 두 통이 왔어요"


func is_vote_evening() -> bool:
	return stage in ["open", "vote"] and Day.count == on and (Day.part == 0 and Day.through() > 0.30 or Day.part == 1 or Day.part == 2 and Day.through() <= 0.10)


# ---------------------------------------------------------------- 저마다의 마음

## 내가 들어 아는 까닭 가운데 그 색에 힘을 싣는 것의 수
func proofs(for_side: String) -> int:
	var many := 0
	for one: String in PROOFS[for_side]:
		var who := one.get_slice(" ", 0)
		var what := one.get_slice(" ", 1)
		many += int(what in asked if who == "asked" else Lore.has_heard(who, what))
	return many


## 그 사람의 마음을 움직일 힘. 정, 내 소문, 까닭이 모두 든다
func sway(who: String, to: String) -> float:
	return clampf(Bonds.of(who) / 4.0, -2.0, 3.0) + clampf(Deeds.view(who).x * 0.35, -2.0, 1.5) + 0.7 * mini(proofs(to), 4)


## 마음을 돌려 본다. 하루에 한 번만 할 수 있다
func persuade(who: String, to: String) -> bool:
	if sway(who, to) >= MINDS[who][1]:
		minds[who] = to
		changed.emit()
		return true
	_tried[who] = Day.count
	var why := "아직 나를 잘 모르는 사람이다. 조금 더 친해지면 다를지도 모른다." if Bonds.of(who) < 3.0 else "내 말에 까닭이 모자랐다. 사람들에게 세상 이야기를 더 들어 보자." if proofs(to) < 3 else "마음이 단단하다. 더 가까운 사이라면 모를까."
	_tell(why)
	return false


## 살아 있는 사람들이 지금 놓을 돌
func tally() -> Dictionary:
	var out := {"blue": [], "red": [], "green": []}
	for who: String in minds:
		if Village.is_alive(who):
			out["red" if who in WAVERING and who not in asked and minds[who] == "blue" else minds[who]].append(who)
	return out


## 돌을 세어 깃발을 정한다. stone은 내가 놓은 돌: 색, "none" 놓지 않음, "" 오지 않음
func settle(stone: String) -> String:
	var stones := tally()
	count = {}
	for one: String in SIDES:
		count[one] = stones[one].size() + int(stone == one)
	var most: int = count.values().max()
	var tied := SIDES.filter(func(one: String) -> bool: return count[one] == most)
	var last: String = minds.get("lothar", "blue")       # 같으면 로타르가 하나를 더 놓는다
	side = tied[0] if tied.size() == 1 else last if last in tied else stone if stone in tied else tied[0]
	mine = stone
	stage = "done"
	hung = Day.count
	asked = []                       # 다음 일을 두고는 처음부터 다시 묻는다
	if stone in SIDES:
		Deeds.add("stone_" + stone)
		for who: String in stones[stone]:        # 같은 돌을 놓은 사람과는 가까워진다
			Bonds.shift(who, 1.0)
	else:
		Deeds.add("stone_none")
	changed.emit()
	raised.emit(side)
	if stone == "":
		_tell("종탑 앞에서 돌을 놓아 정했다고 한다. %s 걸렸다." % PersonHarm.with(NAMES[side], "이", "가"))
	return side


func _turn_red() -> void:
	side = "red"
	hung = Day.count
	follow = "sold_out"
	changed.emit()
	raised.emit("red")
	_tell("아침에 보니 푸른 깃발이 없다. 그 자리에 붉은 깃발이 걸려 있다.")


# ---------------------------------------------------------------- 달라지는 세상

func is_red() -> bool:
	return stage == "done" and side == "red"


## 빵 하나의 값
func bread() -> int:
	if Throne.bread() > 0:           # 나라의 주인이 정해지면 그쪽을 따른다
		return Throne.bread()
	return 2 if is_red() and follow != "kept" else 1


## 고블린의 밤에 오는 수가 달라지는 만큼
func raiders() -> int:
	var others := Throne.raiders() + Envoys.raiders()
	if stage != "done":
		return others
	return others + {"red": -3 if follow == "told" else -2, "blue": 1, "green": -3 if follow == "pot" else 0}[side]


## 고블린의 밤에 더 나서는 사람들: 이름과 내리치는 힘
func fighters() -> Dictionary:
	return {"konrad": 0.7, "kaspar": 0.5, "jan": 0.5} if stage == "done" and side == "green" and follow == "spears" else {"kaspar": 0.45} if is_red() else {}


## 큰 도시의 성문을 지날 때 부른다. 하루에 한 번 통행세를 낸다
func pass_gate() -> void:
	if Throne.toll() == 0:
		return
	if Throne.toll() > 0:
		if gone.has(Day.count):
			return
		gone = [Day.count]
		_tell("공작의 이름으로 통행세 두 닢을 걷는다. 이제 누구나 낸다." if Purse.pay(Throne.toll()) else "통행세가 없다고 하자, 공작의 병사가 혀를 차며 비켜선다.")
		return
	if stage != "done" or side != "blue" or follow == "refused" or gone.has(Day.count):
		return
	gone = [Day.count]
	_tell("푸른 깃발의 마을에서 왔다고 통행세 두 닢을 걷어 간다." if Purse.pay(TOLL) else "통행세가 없다고 하자, 공작의 병사가 혀를 차며 비켜선다.")


## 푸른 깃발이 걸린 뒤로는 어린 왕이 의뢰의 값을 조금 보탠다
func bounty() -> int:
	return Throne.bounty() + (1 if stage == "done" and side == "blue" else 0)


## 붉은 깃발 아래서 카스파는 밭 대신 종탑 밑에 선다
func day_of(who: String, usual: Array) -> Array:
	return [POST] if who == "kaspar" and is_red() else usual


# ---------------------------------------------------------------- 말

## 먼저 꺼낼 말
func words_for(who: String) -> Array:
	if stage == "open" and who in TELLERS and Day.count < on:
		return ["news"]
	if stage != "done" or Day.count <= hung:
		return []
	if side == "blue" and who == "lothar" and Day.count - hung < 2:      # 답장이 오려면 하루가 더 걸린다
		return []
	if CitizenErrand.is_citizen(who) and Day.count - hung < 2:
		return []
	if follow == "kept" and who == "baker":
		return ["red", "bread"]
	if follow == "pot" and who == "hilda" and Day.count > int(_tried.get("pot", 0)):
		return ["green", "pot_done"]
	return [side]


func heard(who: String, word: String) -> void:
	if word == "blue" and who == "lothar":
		Purse.gain(GIFT)
		_tell("어린 왕이 보낸 동전 %s 닢을 받았다." % Purse.words(GIFT))
		Bonds.shift(who, 2.0)


func _is_due() -> bool:
	return stage == "done" and follow == "" and Day.count - hung >= AFTER and {"red": ["valter"], "blue": ["egon"], "green": ["hagen", "hilda"]}[side].any(func(who: String) -> bool: return who == "egon" or Village.is_alive(who))


## 대화에서 고를 말. talk은 말하는 사람
func topics(talk: PersonTalk) -> Array:
	var who := talk._who
	if Throne.topics(talk):
		return Throne.topics(talk)
	if stage in ["open", "vote"] and talk._lines.has("de_flag"):
		if who not in asked:
			return [["de_flag", "종탑에 어느 깃발이 걸리면 좋겠어요?"]]
		if MINDS.has(who) and _tried.get(who, -1) != Day.count:
			return [["de_more", "깃발 이야기를 더 하고 싶어요."]]
		return []
	if _is_due():
		if side == "red" and who == "valter":
			return [["de_hide", "무슨 걱정 있으세요?"]]
		if side == "blue" and who == "egon":
			return [["de_offer", "저를 부르셨어요?"]]
		if side == "green" and who == "hagen":
			if who not in asked or Gear.count("scrap") < SCRAP:
				return [["de_spear", "마을을 지킬 방법이 있을까요?"]]
			return [["de_forge", "고철을 가져왔어요. 창을 만들어요."]]
		if side == "green" and who == "hilda":
			if who not in asked or not Purse.has(LOAVES):
				return [["de_pot", "고블린을 막을 다른 방법이 있을까요?"]]
			return [["de_stew", "빵 세 개 값이에요. 냄비를 놓아요. (동전 세 닢)"]]
	return []


## 깃발을 두고 고른 말에 대답한다
func answer(talk: PersonTalk, topic: String) -> void:
	var who := talk._who
	var again := talk._offer_topics
	match topic:
		"de_ru_seal":
			Throne.answer(talk)
		"de_flag":
			_note(who)
			talk._say("de_flag", _offer_sides.bind(talk) if MINDS.has(who) else again)
		"de_more":
			_offer_sides(talk)
		"de_blue", "de_red", "de_green":
			talk._say("de_yes" if persuade(who, topic.trim_prefix("de_")) else "de_no", again)
		"de_hide":
			talk._say("de_hide", talk._offer.bind([["de_keep", "못 들은 걸로 할게요."], ["de_tell", "병사에게 말해야겠어요."]]))
		"de_keep":
			_end("kept", "wheat_kept")
			Bonds.shift(who, 4.0)
			Bonds.shift("elsa", 2.0)
			talk._say("de_hide_keep", again)
		"de_tell":
			_end("told", "wheat_told")
			Bonds.shift(who, -9.0)
			for one: String in Ties.family(who):
				Bonds.shift(one, -5.0)
			Purse.gain(20)
			_tell("병사가 동전 스무 닢을 쥐여 준다. 마구간 앞에 수레가 섰다.")
			talk._say("de_hide_tell", talk._end_talk)
		"de_offer":
			talk._say("de_offer", talk._offer.bind([["de_take", "그 돈, 받을게요."], ["de_refuse", "돌려보내 주세요."]]))
		"de_take":
			_end("sold", "flag_sold")
			Purse.gain(BRIBE)
			talk._say("de_offer_take", again)
		"de_refuse":
			_end("refused", "flag_kept")
			Bonds.shift(who, 3.0)
			Bonds.shift("lothar", 3.0)
			talk._say("de_offer_refuse", again)
		"de_spear", "de_pot":
			_note(who)
			talk._say(topic, again)
		"de_forge":
			for i in SCRAP:
				Gear.take("scrap")
			_end("spears", "spears")
			Bonds.shift(who, 3.0)
			_tell("쇠스랑 셋이 창이 되었다. 다음 고블린의 밤에는 셋이 더 나선다.")
			talk._say("de_spear_done", again)
		"de_stew":
			Purse.pay(LOAVES)
			_tried["pot"] = Day.count
			_end("pot", "pot")
			Bonds.shift(who, 3.0)
			_tell("힐다와 함께 숲 어귀에 냄비를 놓았다. 뚜껑에 돌을 하나 얹어 두었다.")
			talk._say("friend", again)


func _note(who: String) -> void:
	if who not in asked:
		asked.append(who)
		changed.emit()


func _end(how: String, deed: String) -> void:
	follow = how
	Deeds.add(deed)
	changed.emit()


func _offer_sides(talk: PersonTalk) -> void:
	var now: String = minds[talk._who]
	var out := []
	for one: String in SIDES:
		if one != now:
			var many := proofs(one)
			out.append(["de_" + one, "%s 돌을 놓아 주세요.%s" % [SHORT[one].get_slice(" ", 0), " (까닭 %d)" % many if many > 0 else ""]])
	talk._offer(out + [["keep", "그렇군요. 잘 들었어요."]])


# ---------------------------------------------------------------- 수첩

func promises() -> Array:
	if stage in ["open", "vote"]:
		var left := on - Day.count
		var when := "오늘 해 질 녘" if left <= 0 else "내일 해 질 녘" if left == 1 else "%d일 뒤 해 질 녘" % left
		var stones := tally()
		var guess := "내가 들은 것만으로는 푸른 돌 %d, 붉은 돌 %d, 초록 돌 %d." % SIDES.map(func(one: String) -> int: return minds.keys().filter(func(who: String) -> bool: return who in asked and who in stones[one]).size())
		return [{key = "flags", title = "종탑의 깃발", from = "마을의 일", goal = "place tower", ready = left <= 0,
			text = "%s, 종탑 앞에서 돌을 놓아 정한다. 어린 왕의 푸른 깃발, 공작의 붉은 깃발, 마을의 옛 초록 깃발. 사람마다 생각이 다르다. 찾아가 들어 보자." % when, terms = guess if not asked.is_empty() else ""}]
	if _is_due():
		match side:
			"red": return [{key = "flags_red", title = "발터의 얼굴", from = "붉은 깃발 아래서", text = "발터가 요즘 마구간 쪽을 자꾸 돌아본다. 무슨 걱정이 있는 것 같다.", goal = "who valter", ready = false}]
			"blue": return [{key = "flags_blue", title = "문지기의 손짓", from = "푸른 깃발 아래서", text = "도시의 늙은 문지기 에곤이 나를 찾는다고 한다. 전할 것이 있다고.", goal = "who egon", ready = false}]
			"green": return [{key = "flags_green", title = "우리끼리 지키기", from = "초록 깃발 아래서", text = "이제 아무도 지켜 주지 않는다. 대장장이 하겐과 힐다 할머니가 서로 다른 생각이 있다고 한다. 둘 가운데 하나만 할 수 있다.",
				goal = "who hagen" if "hagen" not in asked and Village.is_alive("hagen") or not Village.is_alive("hilda") else "who hilda", ready = false, terms = "창에는 고철 여섯, 냄비에는 빵 세 개의 값." if "hagen" in asked or "hilda" in asked else ""}]
	return []


## 발자취 쪽에 적는, 지금 걸린 깃발이 바꾼 것
func effects() -> Array:
	if stage != "done":
		return []
	match side:
		"red": return ["밤의 고블린이 줄었다.", "빵은 다시 한 닢이다. 다락의 밀가루 덕이다." if follow == "kept" else "빵이 두 닢이 되었다.", "카스파가 창을 들고 종탑 밑에 선다."]
		"blue": return ["어린 왕이 의뢰마다 한 닢을 보탠다.", "에곤이 나를 보면 눈이 침침해진다. 통행세가 없다." if follow == "refused" else "성문에서 통행세를 두 닢 낸다.", "고블린의 밤이 조금 더 거칠다."]
	return ["누구의 병사도 오지 않는다.", "고블린의 밤에 세 사람이 창을 들고 나선다." if follow == "spears" else "숲 어귀의 냄비가 아침마다 비어 있다. 오는 고블린이 줄었다." if follow == "pot" else "빵값도 길도 그대로다."]


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
