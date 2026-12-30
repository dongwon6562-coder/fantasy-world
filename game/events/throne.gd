extends Node
## 왕좌에 누가 앉는가. 큰 갈림길의 첫째다. 어린 왕을 만나고, 밤의 망루에서 섭정 문서 이야기를 듣고, 나흘 뒤 회의에서 정해진다.
## 왕이 스스로 다스리게 하려면 공작의 장부를, 마을들의 상을 부르려면 도장 셋을 가져가야 한다. 모른 척하면 공작이 맡는다.

signal changed

const RULES := {"king": "어린 왕이 스스로 다스린다", "duke": "공작이 왕을 대신해 다스린다", "towns": "마을들이 긴 상에 모여 정한다"}
const WAIT := 4                  ## 문서 이야기를 들은 뒤 회의까지의 날수
const QUIET := 14                ## 깃발이 걸린 뒤 이만큼 성을 모른 척하면 이야기가 저절로 나아간다
const SEALS := ["hagen", "valter", "rosa"]
const SECRET := 60               ## 왕이 밤에 걷는 곳을 일러 준 값
const TOLL := 2
const OPEN := ["dawn", "morning", "day", "dusk"]      ## 성문을 여는 때
const PI_2 := PI / 2

var stage := ""                  ## "" 아직, "met" 왕을 만났다, "asked" 밤에 오라는 말을 들었다, "open" 문서 이야기를 들었다, "done" 정해졌다
var since := -1                  ## 지금 단계가 된 날
var on := -1                     ## 회의하는 날
var rule := ""                   ## 정해진 것: king, duke, towns
var settled := -1
var ledger := false              ## 공작의 장부를 읽었다
var shown := false               ## 왕에게 장부를 보였다
var seals := []                  ## 도장을 찍어 준 사람
var secret := ""                 ## 공작이 왕의 산책로를 물었을 때: "told", "kept"
var said := ""                   ## 회의에서 내가 한 말
var caught := -1                 ## 장부에 손대다 들킨 날
var _wait := 0.0


func _ready() -> void:
	Memory.keep(self, "throne")


func remember() -> Dictionary:
	return {stage = stage, since = since, on = on, rule = rule, settled = settled, ledger = ledger, shown = shown, seals = seals.duplicate(), secret = secret, said = said, caught = caught}


func recall(kept: Dictionary) -> void:
	stage = kept.get("stage", "")
	since = int(kept.get("since", -1))
	on = int(kept.get("on", -1))
	rule = kept.get("rule", "")
	settled = int(kept.get("settled", -1))
	ledger = kept.get("ledger", false)
	shown = kept.get("shown", false)
	seals = kept.get("seals", []).duplicate()
	secret = kept.get("secret", "")
	said = kept.get("said", "")
	caught = int(kept.get("caught", -1))
	changed.emit()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	if stage in ["", "met", "asked"] and Flags.stage == "done" and Day.count - Flags.hung >= QUIET and Day.count - since >= QUIET and not Castle.is_calm():
		_move("open")
		on = Day.count + WAIT
		changed.emit()
		_tell("큰 도시에서 소문이 왔다. 나흘 뒤 성에서 누가 나라를 다스릴지 정한다고 한다.")
	elif stage == "open" and (Day.count > on or Day.count == on and Day.part in [1, 2]) and not Castle.within:
		settle("")


func _move(to: String) -> void:
	stage = to
	since = Day.count


# ---------------------------------------------------------------- 성문

static func hour() -> String:
	return Day.PARTS[Day.part][0]


## 밤의 망루로 불려 온 때인가
func is_called() -> bool:
	return stage == "asked" and hour() in ["nightfall", "night"]


func is_council() -> bool:
	return stage == "open" and Day.count == on and hour() in ["morning", "day", "dusk"]


## 성문을 열어 주지 않는 까닭. 들어갈 수 있으면 빈 글
func barred() -> String:
	if City.here.law.wanted or City.here.law.is_feared() or Deeds.list.any(func(one: Dictionary) -> bool: return one.what == "kill" and Day.count - one.day < 30):
		return "문틈으로 눈 하나가 나를 살피더니 빗장이 걸린다. 사람을 해친 소문이 여기까지 왔다."
	if hour() not in OPEN and not is_called():
		return "성문은 해가 지면 닫는다. 안에서 불빛만 새어 나온다."
	return ""


# ---------------------------------------------------------------- 나아가기

func meet() -> void:
	if stage == "":
		_move("met")
		Deeds.add("court")
		changed.emit()


## 시종장이 밤에 오라고 귀띔할 때가 되었는가
func can_invite() -> bool:
	return stage == "met" and Day.count > since


func invite() -> void:
	_move("asked")
	changed.emit()
	_tell("오늘 밤 성문을 두드리면 왕을 망루에서 만날 수 있다.")


## 망루에서 문서 이야기를 들었다
func hear_paper() -> void:
	if stage != "asked":
		return
	_move("open")
	on = Day.count + WAIT + int(hour() == "dawn") * -1
	changed.emit()
	_tell("나흘 뒤 성에서 회의가 열린다. 누가 나라를 다스릴지 그날 정해진다.")


func read_ledger() -> void:
	ledger = true
	changed.emit()


func show_ledger() -> void:
	shown = true
	changed.emit()


func tell_secret() -> void:
	secret = "told"
	Purse.gain(SECRET)
	Deeds.add("secret_sold")
	Bonds.shift("julian", -4.0)
	Bonds.shift("siegrid", -4.0)
	changed.emit()


func keep_secret() -> void:
	secret = "kept"
	Bonds.shift("julian", 1.0)
	changed.emit()


func has_seals() -> bool:
	return seals.size() >= SEALS.size()


## 회의에서 내 말이 통하는가. 말한 것과 가져온 것이 맞아야 한다
func outcome(word: String) -> String:
	if word == "king" and ledger:
		return "king"
	if word == "towns" and has_seals():
		return "towns"
	return "duke"


## 정한다. word는 내가 한 말: king, duke, towns, "none" 말하지 않음, "" 가지 않음
func settle(word: String) -> String:
	rule = outcome(word)
	said = word
	_move("done")
	settled = Day.count
	Deeds.add("throne_" + (word if word == rule else "weak" if word in ["king", "towns"] else "none"))
	if word in ["king", "towns"]:
		Bonds.shift("julian", 3.0)
		Bonds.shift("hartmann", -3.0)
	elif word == "duke":
		Bonds.shift("hartmann", 3.0)
		Bonds.shift("siegrid", -2.0)
	changed.emit()
	if Castle.here != null:
		Castle.here.hang_cloths()
	if word == "":
		_tell("성에서 종이 울렸다고 한다. 어린 왕이 문서에 도장을 찍었고, 이제 공작이 다스린다.")
	return rule


## 시험할 때 다음 단계로 넘긴다
func call_up() -> String:
	match stage:
		"":
			meet()
			since = Day.count - 1
			return "왕을 만난 다음 날이에요"
		"met":
			invite()
			return "오늘 밤 성문을 두드려요"
		"asked":
			_move("open")
			on = Day.count + 1
			changed.emit()
			return "내일 낮에 성에서 회의해요"
		"open":
			if on != Day.count and hour() in ["morning", "day", "dusk"]:
				on = Day.count
				changed.emit()
				return "오늘 성에서 회의해요"
			return "회의는 %s이에요" % ("오늘" if on == Day.count else "내일")
	for name: String in ["stage", "rule", "secret", "said"]:
		set(name, "")
	seals = []
	ledger = false
	shown = false
	since = -1
	on = -1
	settled = -1
	changed.emit()
	return "처음으로 돌렸어요"


# ---------------------------------------------------------------- 달라지는 세상

func is_ruled_by(who: String) -> bool:
	return stage == "done" and rule == who


## 성문에서 걷는 통행세. 정해지기 전에는 -1(깃발에 따른다)
func toll() -> int:
	return -1 if stage != "done" else TOLL if rule == "duke" else 0


## 빵 하나의 값. 정해지기 전에는 0(깃발에 따른다)
func bread() -> int:
	return 0 if stage != "done" else 2 if rule == "duke" else 1


## 고블린의 밤에 오는 수가 달라지는 만큼. 공작의 병사가 길에서 빠지면 늘어난다
func raiders() -> int:
	return {"king": 1, "duke": -2, "towns": 0}[rule] if stage == "done" else 0


func bounty() -> int:
	return {"king": 1, "duke": 0, "towns": 1}[rule] if stage == "done" else 0


## 성 안에 거는 천: [색, x, y, 막대의 높이, 도는 각, 너비, 길이]
func hall_cloths() -> Array:
	var side: Array = {"king": ["blue", "blue"], "duke": ["red", "red"], "towns": ["green", "blue"]}.get(rule if stage == "done" else "", ["blue", "red"])
	var out := []
	for i in 2:                      # 왕좌 뒤의 큰 창 양쪽
		out.append([side[i], -3.55 + 7.1 * i, 25.93, 6.75, 0.0, 1.35, 4.2])
	for i in 4:                      # 서쪽 창 사이의 기둥 옆
		out.append([side[0], -5.38, 5.2 * (i + 1), 4.75, PI_2, 0.62, 2.7])
	for y: float in [5.2, 10.4]:
		out.append([side[1], 5.38, y, 4.75, -PI_2, 0.62, 2.7])
	for y: float in [20.8]:
		out.append([side[1], 5.38, y, 4.75, -PI_2, 0.62, 2.7])
	return out


## 수첩에 적는 달라진 것
func effects() -> Array:
	match rule:
		"king": return ["세금은 한 번이다. 성문의 통행세도 없다.", "의뢰마다 왕이 한 닢을 보탠다.", "공작의 병사가 떠난 길에 고블린이 늘었다."]
		"duke": return ["성문에서 통행세를 두 닢 낸다. 빵도 두 닢이다.", "길에 병사가 서서 밤의 고블린이 크게 줄었다.", "왕은 서재에서 책을 읽는다."]
		"towns": return ["긴 상에 마을 사람들이 앉는다. 통행세가 없다.", "길드의 의뢰에 한 닢이 더 붙는다.", "공작은 난롯가에서 듣기만 한다."]
	return []


## 수첩의 할 일
func promises() -> Array:
	match stage:
		"":
			if Flags.stage == "done" and Day.count > Flags.hung:
				return [{key = "throne", title = "어린 왕의 성", from = "종탑의 깃발을 본 뒤", text = "이 깃발을 보낸 사람들이 큰 도시의 성에 있다. 해가 지기 전에 성문을 두드리면 들여보내 준다고 한다.", goal = "place castle", ready = false}]
		"met":
			return [{key = "throne", title = "어린 왕의 성", from = "성에서", text = "왕이 무언가 말하려다 말았다. 며칠 안에 다시 가서 시종장 오틸리에를 만나 보자.", goal = "place castle", ready = can_invite()}]
		"asked":
			return [{key = "throne", title = "망루의 왕", from = "시종장 오틸리에의 귀띔", text = "밤에 성문을 두드리면 왕을 만날 수 있다.", goal = "place castle", ready = is_called()}]
		"open":
			var left := on - Day.count
			var when := "오늘 해가 지기 전" if left <= 0 else "내일" if left == 1 else "%d일 뒤" % left
			var have := PackedStringArray(["장부는 읽었다" if ledger else "장부는 해 질 녘에 공작이 상을 비울 때 볼 수 있다", "마을 도장 %d/%d (하겐, 발터, 로자)" % [seals.size(), SEALS.size()]])
			return [{key = "throne", title = "누가 왕좌에 앉는가", from = "어린 왕 율리안", text = "%s, 성의 회의에서 정해진다. 왕이 스스로 다스리려면 공작의 장부가, 마을들이 다스리려면 도장 셋이 있어야 한다. 가지 않으면 공작이 맡는다." % when, terms = ". ".join(have) + ".", goal = "place castle", ready = is_council()}]
	return []


# ---------------------------------------------------------------- 마을 사람들의 말

func words_for(who: String) -> Array:
	return ["ru_" + rule] if stage == "done" and Day.count - settled >= (1 if CitizenErrand.is_citizen(who) else 2) else []


## 도장을 부탁할 수 있는 사람에게 고를 말
func topics(talk: PersonTalk) -> Array:
	if stage == "open" and talk._who in SEALS and talk._who not in seals and Day.count <= on:
		return [["de_ru_seal", "성의 긴 상에 앉을 마을 도장이 필요해요."]]
	return []


func answer(talk: PersonTalk) -> void:
	var who := talk._who
	if who == "valter" and Flags.follow == "told":
		talk._say("de_ru_seal_no", talk._offer_topics)
		return
	seals.append(who)
	Bonds.shift(who, 1.0)
	changed.emit()
	talk._say("de_ru_seal", func() -> void:
		_tell("도장을 받았다. (%d/%d)" % [seals.size(), SEALS.size()])
		talk._offer_topics())


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
