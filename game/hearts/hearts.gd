extends Node
## 주민과 더 깊은 사이. 정이 든 사람은 요즘의 고민을 털어놓고, 플레이어가 도우면 며칠에 걸쳐 지난 이야기가 풀린다.
## 다 자란 어른 다섯과는 저녁에 둘이 걷고, 연인이 되고, 내 손으로 지은 집에서 함께 살 수 있다. 연인은 한 번에 한 사람이다.
## 대사는 people/talk/hearts/<이름>에 있고, 대화에서는 앞에 he_를 붙여 부른다.

const LINES := "res://people/talk/hearts/%s/"
const EVERY := 0.5               ## 사정을 살피는 사이(초)
## 정이 이만큼 쌓이면 다음 이야기로 넘어간다
const TRUST := {"tell": 8.0, "end": 10.0, "walk": 11.0, "home": 15.0}
const HELPED := 3.0              ## 고민을 거들어 주고 얻는 정
## 고민마다: say 플레이어가 고르는 두 마디, 부탁은 to에게 말을 전하는 것이거나 item을 many만큼 구하는 것, slow면 뒷말은 다음 날 듣는다
const ARCS := {
	"sophie": {title = "떠날까, 남을까", say = ["루카에게 말해 보는 건 어때요?", "소피 마음은 어떤데요?"], to = "luka", text = "도시에 가게 자리가 났는데 동생이 마음에 걸린다고 한다. 루카의 생각을 슬쩍 물어보자.", slow = true},
	"luka": {title = "향초 세 줄기", say = ["루카 잘못이 아니에요.", "그날 구하러 간 게 무슨 약이었어요?"], item = "thyme", many = 3, text = "약을 구하러 갔다가 늦은 그 겨울 길을 아직도 걷는다. 부모님 자리에 놓을 향초 세 줄기를 구해다 주자."},
	"isolde": {title = "비어 있는 마지막 줄", say = ["마지막 줄을 새로 지으면 안 돼요?", "제일 오래 산 사람은 알지 않을까요?"], to = "hilda", text = "마을의 옛 노래에서 마지막 줄을 아무도 모른다. 힐다 할머니에게 물어보자."},
	"gerda": {title = "줄을 긋지 못한 이름", say = ["이제 그 이름은 지워도 되지 않아요?", "요르트는 어떤 사람이었어요?"], to = "jan", text = "돌아오지 못한 동료 요르트의 이름을 나무에 새기고 싶어 한다. 목수 얀에게 부탁해 보자."},
	"lothar": {title = "하룻밤의 잠", say = ["하루만 누가 대신 서면 안 돼요?", "그 동료는 이름이 뭐였어요?"], to = "luka", text = "옛 동료를 잃은 뒤로 밤에 잠을 못 잔다. 루카가 하룻밤 대신 설 수 있는지 물어보자."},
	"linet": {title = "언니에게 보내는 별", say = ["그래도 보내 봐요.", "편지에는 뭐라고 쓸 거예요?"], to = "samir", text = "먼 데 사는 언니에게 벽걸이를 보내고 싶어 한다. 행상인 사미르가 맡아 줄 수 있는지 물어보자.", slow = true},
	"samir": {title = "단추 마흔 개", say = ["뭐가 무서운 거예요?", "딸에게 편지를 써 보는 건 어때요?"], item = "thyme", many = 2, text = "고향의 딸에게 편지를 쓰려고 한다. 봉투에 넣을 향초 두 줄기를 구해다 주자.", slow = true},
	"konrad": {title = "토마스의 어머니", say = ["지금이라도 편지를 쓰세요.", "토마스는 어떻게 웃었어요?"], to = "gerda", text = "전쟁에서 잃은 토마스의 이름을 어디 한 군데는 적어 두고 싶어 한다. 길드의 게르다에게 부탁해 보자.", slow = true},
	"gunter": {title = "소식 없는 딸", say = ["먼저 말을 걸어 보세요.", "금이 간 그 그릇은 어떤 거예요?"], to = "mila", text = "초를 만들겠다며 도시로 간 딸에게서 세 해째 소식이 없다. 큰 도시의 초 가게에서 밀라에게 물어보자."},
	"helga": {title = "순무만 아는 노래", say = ["여기서 한 곡 불러 봐요!", "뭐가 제일 걱정이에요?"], to = "isolde", text = "사람들 앞에서 노래해 보고 싶지만 다리가 떨어지지 않는다고 한다. 이졸데가 같이 불러 줄 수 있는지 물어보자.", slow = true},
}
## 연인이 될 수 있는 사람과 나이. 모두 어른이다
const AGES := {"sophie": 28, "luka": 26, "isolde": 31, "gerda": 41, "lothar": 38}
const YEARS := {"sophie": "스물여덟 살", "luka": "스물여섯 살", "isolde": "서른한 살", "gerda": "마흔한 살", "lothar": "서른여덟 살"}
## 둘만의 저녁에 고르는 두 마디. 괄호 안은 말이 아니라 하는 일이다
const EVENING := {
	"sophie": ["밤에도 불이 환해서 별이 잘 안 보였어요.", "(말없이 소피를 바라본다)"],
	"luka": ["먹고사는 거 말고, 뭐 하고 싶어요?", "(어깨에 기댄다)"],
	"isolde": ["(살던 세상의 노래를 흥얼거린다)", "(말없이 함께 듣는다)"],
	"gerda": ["기다리는 사람은 누가 기다려 줘요?", "(손을 잡는다)"],
	"lothar": ["밤에 혼자 서 있으면 무섭지 않아요?", "(조금 더 가까이 앉는다)"],
}
const KEEP := ["he_keep", "아니에요."]
const MOODS := {"a1": ["", -0.15], "ra": ["", 0.0], "rb": ["explain", 0.15], "ask": ["explain", 0.2], "wait": ["nod", 0.3], "a2": ["explain", 0.55], "a3": ["explain", 0.8], "w": ["explain", 0.4], "walk": ["nod", 0.75], "busy": ["nod", 0.1],
	"d1": ["", 0.5], "d1a": ["", 0.6], "d1b": ["", 0.55], "d2": ["", 0.45], "yes": ["nod", 0.8], "slow": ["nod", 0.5], "dear": ["nod", 0.7], "hug": ["", 0.6], "move": ["explain", 0.7], "eve": ["nod", 0.7], "morn": ["greet", 0.7], "end": ["", -0.5]}

var arcs := {}                   ## 이름: {step, day}. step은 1 부탁을 받음, 2 말을 전해 들음, 3 도움을 갚음, 4 그 뒤의 이야기까지 들음, 5 끝
var love := ""                   ## 연인. 없으면 빈 글
var home := false                ## 연인과 함께 산다
var since := -1                  ## 연인이 된 날
var walks := {}                  ## 이름: {times 둘이 걸은 저녁의 수, day 마지막으로 걸은 날, slow 천천히 알아 가자고 했다}
var date := {}                   ## 잡아 둔 저녁 약속: {who, day}
var past := []                   ## 헤어진 사람

var _guest: Guest                # 지금 불러낸 사람: Sweetheart 또는 Housemate
var _indoors := false            # 저장할 때 연인이 집에 와 있었다
var _wait := 0.0
var _said := {}                  # "이름 말": 한 날
var _fed := -1                   # 차려 준 아침을 먹은 날


func _ready() -> void:
	Memory.keep(self, "hearts")


func remember() -> Dictionary:
	return {arcs = arcs.duplicate(true), love = love, home = home, since = since, walks = walks.duplicate(true), date = date.duplicate(), past = past.duplicate(), indoors = _guest is Housemate and _guest.here, said = _said.duplicate(), fed = _fed}


func recall(kept: Dictionary) -> void:
	_guest = null
	_wait = 0.0
	_indoors = kept.get("indoors", false)
	arcs = {}
	for who: String in kept.get("arcs", {}):
		if ARCS.has(who):
			arcs[who] = {step = int(kept.arcs[who].step), day = int(kept.arcs[who].day)}
	love = kept.get("love", "")
	home = kept.get("home", false)
	since = int(kept.get("since", -1))
	walks = {}
	for who: String in kept.get("walks", {}):
		walks[who] = {times = int(kept.walks[who].times), day = int(kept.walks[who].day), slow = bool(kept.walks[who].slow)}
	date = {}
	if kept.get("date", {}).has("who"):
		date = {who = kept.date.who, day = int(kept.date.day)}
	past = kept.get("past", []).duplicate()
	_said = {}
	for key: String in kept.get("said", {}):
		_said[key] = int(kept.said[key])
	_fed = int(kept.get("fed", -1))


# ---------------------------------------------------------------- 다른 곳에서 묻는 것

func step_of(who: String) -> int:
	return arcs[who].step if arcs.has(who) else 0


func is_lover(who: String) -> bool:
	return love == who and who != ""


## 그 사람이 지금 약속 자리에 나와 있거나 내 집에 와 있는가
func is_with_me(talk: PersonTalk) -> bool:
	return _guest != null and _guest.errand != null and is_instance_valid(_guest.errand) and _guest.errand.guest == _guest and _guest.errand._talk == talk


func is_at_home(talk: PersonTalk) -> bool:
	return is_with_me(talk) and _guest is Housemate


## 수첩에 적을 사이. 따로 적을 것이 없으면 빈 글
func bond_words(who: String) -> String:
	if is_lover(who):
		return "함께 사는 연인" if home else "연인"
	if who in past:
		return "한때 사랑했던 사이"
	return "마음이 가는 사이" if walks.has(who) else ""


static func mood(key: String) -> Array:
	return MOODS.get(key.get_slice("_", 1), ["explain", 0.5])


## 수첩에 적을 약속과 부탁
func promises() -> Array:
	var out := []
	if not date.is_empty() and Village.is_alive(date.who):
		var name := PersonHarm.name_of(date.who)
		out.append({key = "date", title = "%s 걷는 저녁" % PersonHarm.with(name, "과", "와"), from = "둘만의 약속", text = "해가 지면 광장의 우물가에서 만나기로 했다. 늦으면 오래 기다릴 것이다.", goal = "place well", ready = Day.part in [1, 2]})
	for who: String in arcs:
		if step_of(who) not in [1, 2] or not Village.is_alive(who):
			continue
		var arc: Dictionary = ARCS[who]
		var ready: bool = _is_ready(who)
		var goal: String = "who " + who if ready else "who " + arc.to if arc.has("to") else "grow " + arc.item
		if arc.has("to") and not ready and not Village.is_alive(arc.to):
			continue
		var name := PersonHarm.name_of(who)
		out.append({key = "heart_" + who, title = arc.title, from = "%s의 고민" % name, text = arc.text if not ready else "%s에게 전해 줄 말이 있다." % name if arc.has("to") else "향초를 다 모았다. %s에게 가져다주자." % name, goal = goal, ready = ready})
	return out


## 고민이 있어 보이는 사람. 수첩의 "해 볼 만한 일"에 적는다
func troubled() -> String:
	for who: String in ARCS:
		if _may_tell(who):
			return who
	return ""


func _is_ready(who: String) -> bool:
	return step_of(who) == 2 or step_of(who) == 1 and ARCS[who].has("item") and Bag.count(ARCS[who].item) >= ARCS[who].many


## 속이야기를 들려준 다음에야 고민을 털어놓는다. 돕는 데 꼭 있어야 할 사람이 죽었으면 꺼내지 않는다
func _may_tell(who: String) -> bool:
	return ARCS.has(who) and step_of(who) == 0 and Bonds.of(who) >= TRUST.tell and Bonds.has_ever(who, "story") and Village.is_alive(who) and (not ARCS[who].has("to") or Village.is_alive(ARCS[who].to))


## 시험용: 고민을 털어놓고 저녁에 함께 걸을 만큼 가까워진다. 출시 전에 지운다
func befriend_all() -> void:
	for who: String in ARCS:
		if Village.is_alive(who):
			Bonds.shift(who, maxf(TRUST.home - Bonds.of(who), 0.0))
			if not Bonds.has_ever(who, "story"):
				Bonds.add(who, "story")


# ---------------------------------------------------------------- 대화

## 대화에서 맨 앞에 놓을 말
func topics(talk: PersonTalk) -> Array:
	var who := talk._who
	var out := []
	if is_at_home(talk) and Day.is_morning() and _fed != Day.count:
		out.append(["he_eat", "잘 먹을게요."])
	for other: String in arcs:
		if step_of(other) == 1 and ARCS[other].get("to", "") == who and Village.is_alive(other) and out.is_empty():
			out.append(["he_word_" + other, "%s 부탁한 이야기가 있어요." % PersonHarm.with(PersonHarm.name_of(other), "이", "가")])
	var arc := _arc_topic(who)
	if not arc.is_empty() and out.is_empty():
		out.append(arc)
	if is_lover(who):
		out.append(["he_us", "우리 이야기 좀 해요."])
	elif _may_walk(who):
		out.append(["he_walk", "저녁에 둘이 걸을래요?"])
	return out


func _arc_topic(who: String) -> Array:
	if not ARCS.has(who):
		return []
	var arc: Dictionary = ARCS[who]
	match step_of(who):
		0:
			return ["he_tell", "요즘 무슨 걱정 있어요?"] if _may_tell(who) else []
		1, 2:
			if _is_ready(who):
				return ["he_done", "%s에게 물어봤어요." % PersonHarm.name_of(arc.to) if arc.has("to") else "부탁한 향초를 가져왔어요."]
			return ["he_wait", "부탁한 일 말인데요."] if not _has_said(who, "wait") else []
		3, 4:
			if Day.count > arcs[who].day and Bonds.of(who) >= TRUST.end:
				return ["he_after", "그 뒤로는 어때요?"]
	return []


func _may_walk(who: String) -> bool:
	if not AGES.has(who) or love != "" or not date.is_empty() or Company.is_with(who) or step_of(who) < 3 or Bonds.of(who) < TRUST.walk:
		return false
	return Day.count > walks.get(who, {day = -9}).day


## 약속 자리에서는 늘 하던 말 대신 둘만의 이야기를 한다. 넘겨받았으면 참
func leads(talk: PersonTalk) -> bool:
	if not is_with_me(talk) or not _guest is Sweetheart:
		return false
	if (_guest as Sweetheart).seated:
		_offer_evening(talk)
	else:
		talk._offer([["he_sit", "저기 나무 아래에 앉아요."], ["he_off", "미안해요, 오늘은 안 되겠어요."]])
	return true


## 만났을 때 먼저 건네는 말. 하루에 한 번씩만 한다
func hail(talk: PersonTalk) -> String:
	var who := talk._who
	if not is_lover(who):
		return ""
	var word := "dear"
	if is_at_home(talk):
		word = "morn" if Day.is_morning() else "eve"
	if _has_said(who, word) or not talk._lines.has("he_" + word):
		return ""
	_said[who + " " + word] = Day.count
	return "he_" + word


func _has_said(who: String, word: String) -> bool:
	return _said.get(who + " " + word, -1) == Day.count


func answer(talk: PersonTalk, topic: String) -> void:
	var who := talk._who
	match topic:
		"he_keep":
			talk._offer_topics()
		"he_tell":
			talk._say("he_a1", talk._offer.bind([["he_ra", ARCS[who].say[0]], ["he_rb", ARCS[who].say[1]]]))
		"he_ra", "he_rb":
			_take_on(talk, topic)
		"he_wait":
			_said[who + " wait"] = Day.count
			talk._say("he_wait", talk._offer_topics)
		"he_done":
			_repay(talk)
		"he_after":
			_tell_after(talk)
		"he_walk":
			_ask_out(talk)
		"he_sit":
			_sit_together(talk)
		"he_off":
			var guest := _guest
			talk._say("goodnight" if Day.is_late() and talk._lines.has("goodnight") else "bye", func() -> void:
				talk._end_talk()
				_send_back(guest))
			date = {}
		"he_d1a", "he_d1b":
			(_guest as Sweetheart).told.append(topic)
			talk._say(topic, _offer_evening.bind(talk))
		"he_yes":
			_begin_love(who)
			(_guest as Sweetheart).told.append("he_d2")
			talk._say("he_yes", _offer_evening.bind(talk))
		"he_slow":
			walks[who].slow = true
			(_guest as Sweetheart).told.append("he_d2")
			talk._say("he_slow", _offer_evening.bind(talk))
		"he_back":
			_walk_back(talk)
		"he_us":
			_offer_us(talk)
		"he_hug":
			_hold(talk)
		"he_move":
			home = true
			Bonds.shift(who, 2.0)
			talk._say("he_move", talk._end_talk)
			_tell("오늘 저녁부터 %s 함께 산다." % PersonHarm.with(PersonHarm.name_of(who), "과", "와"))
		"he_part":
			talk._offer([["he_end", "우리, 여기까지만 해요."], KEEP])
		"he_end":
			_end_love(true)
			talk._say("he_end", talk._end_talk)
		"he_eat":
			_fed = Day.count
			var player: Node3D = talk._player
			player.hunger.eat(0.45)
			_tell("빵과 사과를 나누어 먹었다. %s." % player.hunger.words())
			talk._offer_topics()
		_ when topic.begins_with("he_word_"):
			var other := topic.trim_prefix("he_word_")
			arcs[other] = {step = 2, day = Day.count}
			Bonds.add(who, "talk")
			talk._say("he_w_" + other, func() -> void:
				_tell("%s에게 전해 주자." % PersonHarm.name_of(other))
				talk._offer_topics())
		_:
			talk._offer_topics()


# ---------------------------------------------------------------- 고민과 지난 이야기

## 무슨 말을 고르든 끝에는 거들 일이 하나 생긴다. 고른 말에 부탁이 들어 있지 않으면 따로 말한다
func _take_on(talk: PersonTalk, topic: String) -> void:
	var who := talk._who
	arcs[who] = {step = 1, day = Day.count}
	var asked: bool = not talk._lines.has("he_ask") or topic == "he_rb" and who == "isolde"
	var done := func() -> void:
		_tell("수첩에 적었다: %s" % ARCS[who].title)
		talk._offer_topics()
	if asked and not (who == "luka" and topic == "he_ra"):
		talk._say(topic, done)
	elif who == "luka":              # 제 입으로는 부탁하지 않는다. 무슨 약이었는지는 이어서 들려준다
		talk._say(topic, talk._say.bind("he_rb", done))
	else:
		talk._say(topic, talk._say.bind("he_ask", done))


func _repay(talk: PersonTalk) -> void:
	var who := talk._who
	var arc: Dictionary = ARCS[who]
	if arc.has("item"):
		for i in arc.many:
			Bag.take(arc.item)
	arcs[who] = {step = 3 if arc.get("slow", false) else 4, day = Day.count}
	Bonds.shift(who, HELPED)
	Bonds.add(who, "work")
	talk._say("he_a2", talk._offer_topics, 0 if arc.get("slow", false) else -1)


func _tell_after(talk: PersonTalk) -> void:
	var who := talk._who
	if step_of(who) == 3:
		arcs[who] = {step = 4, day = Day.count}
		talk._say("he_a2", talk._offer_topics, 1)
		return
	arcs[who] = {step = 5, day = Day.count}
	Deeds.add("heart", who)
	Bonds.shift(who, HELPED)
	talk._say("he_a3", talk._offer_topics)


# ---------------------------------------------------------------- 둘만의 저녁

func _ask_out(talk: PersonTalk) -> void:
	var who := talk._who
	if not _is_fine_evening() or not Day.part in [0, 4, 5]:
		talk._say("he_busy", talk._offer_topics)
		return
	date = {who = who, day = Day.count}
	talk._say("he_walk", func() -> void:
		talk._end_talk()
		_tell("해가 지면 우물가에서 만나기로 했다."))


## 비가 오거나 마을에 큰일이 있는 저녁에는 만나지 않는다
func _is_fine_evening() -> bool:
	return not Weather.is_raining() and not Happenings.is_on() and not ["feast", "raid", "flood"].any(func(what: String) -> bool: return Happenings.is_today(what))


func _is_evening() -> bool:
	return Day.part == 1 or Day.part == 2 and Day.through() < 0.55


func _sit_together(talk: PersonTalk) -> void:
	var guest := _guest as Sweetheart
	talk._end_talk()
	Village.black_out("큰 나무를 두른 의자에 나란히 앉았다.", guest.sit_down)
	while Village.locking:
		await get_tree().process_frame
	if _guest != guest or not is_with_me(talk):
		return
	talk._in_talk = true
	talk._player.face(talk.eyes())
	var who := talk._who
	guest.told = []
	if is_lover(who):
		guest.told.append("he_d2")
		talk._say("he_dear", _offer_evening.bind(talk))
	elif walks.get(who, {times = 0}).times == 0:
		guest.told.append("he_d2")
		talk._say("he_d1", _offer_evening.bind(talk))
	else:
		guest.told.append_array(["he_d1a", "he_d1b"])
		talk._say("he_d2", _offer_evening.bind(talk))


func _offer_evening(talk: PersonTalk) -> void:
	if not talk._in_talk or not _guest is Sweetheart:
		return
	var who := talk._who
	var told := (_guest as Sweetheart).told
	var options := []
	if "he_d2" not in told:
		talk._offer([["he_yes", "저도 좋아해요."], ["he_slow", "조금 더 천천히 알아 가고 싶어요."]])
		return
	for i in 2:
		var key: String = ["he_d1a", "he_d1b"][i]
		if key not in told:
			options.append([key, EVENING[who][i]])
	if is_lover(who) and not _has_said(who, "hug"):
		options.append(["he_hug", "(꼭 안는다)"])
	talk._offer(options + [["he_back", "이제 돌아가요."]])


## 등불이 꺼질 무렵 일어나 헤어진다
func _walk_back(talk: PersonTalk) -> void:
	var guest := _guest
	var who := talk._who
	talk._end_talk()
	var before: Dictionary = walks.get(who, {times = 0, day = -9, slow = false})
	walks[who] = {times = before.times + 1, day = Day.count, slow = before.slow}
	date = {}
	Bonds.shift(who, 2.0)
	Village.black_out("창문의 불이 하나둘 꺼질 때까지 앉아 있었다.", func() -> void:
		if _guest == guest:
			(guest as Sweetheart).stand_up()
			_send_back(guest))


## 연인과 나눌 말
func _offer_us(talk: PersonTalk) -> void:
	var who := talk._who
	var options := []
	if not _has_said(who, "hug"):
		options.append(["he_hug", "안아 봐도 돼요?"])
	if date.is_empty() and Day.count > walks.get(who, {day = -9}).day and Day.part in [0, 4, 5] and not Company.is_with(who):
		options.append(["he_walk", "오늘 저녁에 둘이 걸을래요?"])
	if not home and House.standing() and House.mine.is_finished() and Day.count > since and Bonds.of(who) >= TRUST.home:
		options.append(["he_move", "우리 집에서 같이 살래요?"])
	options.append(["he_part", "할 말이 있어요…"])
	talk._offer(options + [KEEP])


func _hold(talk: PersonTalk) -> void:
	var who := talk._who
	_said[who + " hug"] = Day.count
	Bonds.shift(who, 0.5)
	var seated := _guest is Sweetheart and is_with_me(talk)
	talk._say("he_hug", _offer_evening.bind(talk) if seated else talk._offer_topics)


func _begin_love(who: String) -> void:
	love = who
	home = false
	since = Day.count
	past.erase(who)
	if not walks.has(who):
		walks[who] = {times = 0, day = -9, slow = false}
	Bonds.shift(who, 3.0)
	_tell("%s 연인이 되었다." % PersonHarm.with(PersonHarm.name_of(who), "과", "와"))


## 헤어진다. by_word면 말로 끝낸 것이고, 아니면 플레이어가 한 짓 때문이다
func _end_love(by_word: bool) -> void:
	if love == "":
		return
	var who := love
	if who not in past:
		past.append(who)
	love = ""
	home = false
	since = -1
	date = {}
	walks.erase(who)
	Bonds.shift(who, -4.0 if by_word else 0.0)
	_tell("%s 헤어졌다." % PersonHarm.with(PersonHarm.name_of(who), "과", "와"))
	if _guest is Housemate:
		(_guest as Housemate).go_out()


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


# ---------------------------------------------------------------- 불러내고 돌려보내기

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null or get_tree().get_first_node_in_group("sophie") == null or Village.locking:
		return
	if _guest != null and (not is_instance_valid(_guest.errand) or _guest.errand.guest != _guest):       # 놀라 달아났거나 다쳤다
		if _guest is Sweetheart and is_instance_valid((_guest as Sweetheart).player):
			(_guest as Sweetheart).stand_up()
			date = {}
		_guest = null
	if love != "":
		_look_after_love()
	_keep_date(player)
	_keep_house(player)


## 죽었거나, 플레이어가 용서받지 못할 짓을 했으면 연인으로 남지 않는다
func _look_after_love() -> void:
	if not Village.is_alive(love):
		love = ""
		home = false
		date = {}
		return
	var harm := Village.harm_of(love)
	if harm.grudge or Village.is_shunned_by(love) or Village.is_kin_angry(love) or Bonds.of(love) < 0.0:
		_end_love(false)


func _keep_date(player: Node3D) -> void:
	if date.is_empty():
		return
	var who: String = date.who
	var name := PersonHarm.name_of(who)
	if not Village.is_well(who) or Village.is_shunned_by(who) or Village.harm_of(who).grudge:
		date = {}
		if _guest is Sweetheart:
			_send_back(_guest)
		return
	if _guest is Sweetheart:
		var guest := _guest as Sweetheart
		if guest.seated:
			if not guest.errand._talk.is_busy() and player.global_position.distance_to(guest.errand.owner.global_position) > PersonTalk.LEAVE_DISTANCE + 1.5:
				guest.seated = false          # 말없이 일어나 가 버렸다
				date = {}
				Bonds.shift(who, -1.0)
				_send_back(guest)
			return
		if get_tree().get_first_node_in_group("wolf").is_here() or Weather.is_raining():
			date = {}
			_send_back(guest)
			_tell("%s 만나기로 한 약속은 다음으로 미뤄졌다." % PersonHarm.with(name, "과", "와"))
			return
	if Day.count > date.day or Day.part == 2 and not _is_evening() or Day.part == 3:
		if _guest is Sweetheart and _guest.errand._talk.is_busy():
			return
		date = {}
		Bonds.shift(who, -1.5)
		_tell("약속한 저녁이 지났다. %s 우물가에서 오래 기다렸을 것이다." % PersonHarm.with(name, "이", "가"))
		if _guest is Sweetheart:
			_send_back(_guest)
		return
	if _guest != null or not _is_evening() or Day.night < 0.35:
		return
	if not _is_fine_evening() or get_tree().get_first_node_in_group("wolf").is_here():
		date = {}
		_tell("%s 만나기로 한 약속은 다음으로 미뤄졌다." % PersonHarm.with(name, "과", "와"))
		return
	var errand := _errand_of(who)
	if errand.can_come():
		var guest := Sweetheart.new(who, player)
		var goal := Guest.spot(guest.place.at)
		var hidden: bool = not errand.owner.visible or errand._is_unseen(errand.owner.global_position)
		if hidden and errand._is_unseen(goal):
			_guest = guest
			guest.call_in(errand, true)
		elif hidden and errand._is_unseen(Guest.door(errand)) or not Place.is_indoors(errand.owner.global_position) and errand.owner.visible:
			_guest = guest
			guest.call_in(errand, false)


func _errand_of(who: String) -> PersonErrand:
	return get_tree().get_first_node_in_group(who).owner.get_node("Errand")


## 제 일로 돌아간다. 길드 안에서만 지내는 게르다는 접수대로 간다
func _send_back(guest: Guest) -> void:
	if guest == null or not is_instance_valid(guest.errand) or guest.errand.guest != guest:
		_guest = null
		return
	guest.errand.dismiss()
	if guest.errand is ResidentErrand:
		guest.errand.go_back()
	else:
		guest.errand.start_day()
	_guest = null


# ---------------------------------------------------------------- 함께 사는 집

## 저녁부터 아침까지는 내 집에 와 있고, 낮에는 제 일을 하러 나간다
func _keep_house(player: Node3D) -> void:
	if _guest is Housemate:
		var mate := _guest as Housemate
		if not home or not _is_home_time():
			mate.go_out()
		if mate.is_gone():
			mate.errand.dismiss()
			mate.errand.start_day()
			_guest = null
		return
	if not home or _guest != null or not date.is_empty() or not _is_home_time() or not House.standing() or not House.mine.is_finished():
		_indoors = _indoors and home and _is_home_time()
		return
	var house := House.mine
	if player.global_position.distance_to(house.global_position) > 45.0 or not Village.is_well(love):
		_indoors = false
		return
	var errand := _errand_of(love)
	if _indoors:                     # 불러온 뒤 사람들이 자리를 잡을 때까지 기다린다
		if errand.is_set() and errand.guest == null and not errand._talk.harm.is_out():
			_indoors = false
			errand._talk.stop_short()
			_move_in(errand, true)
		return
	if not errand.can_come() or errand.owner.visible and not errand._is_unseen(errand.owner.global_position):
		return
	_move_in(errand, not house.holds(player.global_position))


func _move_in(errand: PersonErrand, at_once: bool) -> void:
	var mate := Housemate.new(love, House.mine)
	if not mate.has_room():
		return
	_guest = mate
	errand._talk._greeted = false
	mate.call_in(errand, at_once)


func _is_home_time() -> bool:
	return Day.part == 1 and Day.night > 0.45 or Day.part in [2, 3] or Day.part == 4 and Day.through() < 0.5


## 내 집에서 자고 일어났다. 눈을 뜨기 전에 벌써 일어나 있다
func wake() -> void:
	if not home or not Village.is_well(love):
		return
	if _guest is Housemate:          # 새 아침이 되어 사람들이 저마다 제 집에서 하루를 시작했다
		if _guest.errand.guest == _guest:
			_guest.errand.dismiss()
		_guest = null
	var errand := _errand_of(love)
	if _guest == null and errand.can_come():
		_move_in(errand, true)
