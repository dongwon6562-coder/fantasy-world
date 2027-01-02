extends Node
## 내가 한 일과 그 소문. 큰 짐승을 잡고, 다툼을 풀고, 약속을 저버린 일이 하루하루 마을에 퍼지고, 큰일은 도시까지 간다.
## 사람들은 아는 만큼만 나를 달리 대한다. 수첩의 "발자취" 쪽이 이것을 읽는다.

signal changed

## 일: [수첩에 적는 말, 좋은 마음(+)과 나쁜 마음(-), 용맹, 도시까지 가는가]
const KINDS := {
	"troll": ["돌트롤을 쓰러뜨렸다.", 0.5, 1.0, false], "rockback": ["유적의 바위등을 쓰러뜨렸다.", 0.5, 1.5, false], "warden": ["땅속의 돌지기를 멈춰 세웠다.", 0.5, 2.0, true],
	"wyvern": ["바람 부는 산의 비룡을 잡았다.", 1.0, 3.0, true], "creeper": ["얼음 호수의 서리지네를 잡았다.", 0.5, 2.5, true], "tusker": ["이끼엄니를 쓰러뜨렸다.", 1.0, 3.0, true],
	"spidermother": ["어미 나무 꼭대기의 거미 어미를 잡았다.", 1.0, 2.5, true],
	"hydra": ["안개 갈대밭의 머리 셋 달린 물뱀을 잡았다.", 1.0, 3.5, true], "mudman": ["꺼지는 진흙밭의 진흙 사람을 도로 눕혔다.", 0.5, 1.5, true], "stilts": ["요르크의 깃대길을 떨어지지 않고 돌았다.", 0.2, 1.0, true], "misled": ["안개 갈대밭에서 도깨비불을 따라가다 길을 잃었다.", 0.0, 0.0, false],
	"blackrider": ["옛 성의 검은 기수를 쓰러뜨렸다.", 1.0, 3.5, true], "stoneknight": ["뜰의 돌 기사를 부쉈다.", 0.5, 1.5, true], "cockatrice": ["들장미 골짜기의 돌닭을 잡았다.", 0.5, 1.5, true],
	"riverserpent": ["소용돌이 못의 큰 뱀을 잡았다.", 1.0, 3.5, true], "croc": ["강악어를 잡았다.", 0.5, 1.5, true], "rockcrab": ["바위집게를 잡았다.", 0.5, 1.5, true],
	"griffin": ["날개 벼랑의 그리핀을 잡았다.", 0.5, 2.5, true], "hillgiant": ["바람 언덕의 거인을 쓰러뜨렸다.", 1.0, 3.0, true], "barrowgiant": ["무덤의 거인을 다시 눕혔다.", 1.0, 3.5, true],
	"toad": ["안개 늪의 갈대등을 잡았다.", 1.0, 3.0, true], "den": ["산적 소굴을 무너뜨렸다.", 1.5, 2.0, true],
	"raid": ["고블린의 밤, 종이 울리자 광장으로 달려갔다.", 1.5, 1.0, false], "raid_away": ["고블린의 밤, 종소리를 듣고도 가지 않았다.", -1.0, 0.0, false],
	"flood": ["큰비가 온 날 물가에서 짐을 날랐다.", 1.5, 0.0, false], "flood_away": ["큰비에 농가가 잠기는 동안 다른 데 있었다.", -0.5, 0.0, false],
	"work10": ["길드의 의뢰를 열 번 해냈다.", 1.0, 0.5, false], "work25": ["길드의 의뢰를 스물다섯 번 해냈다.", 1.5, 1.0, true],
	"peace": ["얀과 발터의 오랜 다툼을 풀어 주었다.", 2.0, 0.0, false], "spite": ["얀과 발터 사이를 더 갈라놓았다.", -1.5, 0.0, false],
	"heart": ["%s의 고민을 끝까지 거들었다.", 1.5, 0.0, false], "saved": ["%s의 목숨을 구했다.", 2.0, 0.5, false],
	"lied": ["빵을 훔치고 오토에게 거짓말을 했다.", -1.5, 0.0, false], "owned": ["빵을 훔쳤다고 오토에게 털어놓았다.", 0.5, 0.0, false],
	"hurt": ["%s 다치게 했다.", -2.5, 0.0, false], "kill": ["%s 죽였다.", -8.0, 0.0, false],
	"stone_blue": ["종탑 앞에서 푸른 돌을 놓았다. 어린 왕의 돌이다.", 0.0, 0.5, false], "stone_red": ["종탑 앞에서 붉은 돌을 놓았다. 공작의 돌이다.", 0.0, 0.5, false],
	"stone_green": ["종탑 앞에서 초록 돌을 놓았다. 우리 마을의 돌이다.", 0.0, 0.5, false], "stone_none": ["종탑에 깃발을 정하던 저녁, 나는 돌을 놓지 않았다.", 0.0, 0.0, false],
	"wheat_kept": ["발터가 숨긴 밀을 아무에게도 말하지 않았다.", 2.0, 0.0, false], "wheat_told": ["발터가 숨긴 밀을 공작의 병사에게 일러바쳤다.", -4.0, 0.0, false],
	"flag_sold": ["마흔 닢을 받고 밤에 푸른 깃발을 내렸다.", -5.0, 0.0, false], "flag_kept": ["공작의 마흔 닢을 돌려보냈다.", 2.0, 0.5, false],
	"court": ["아우렌부르크의 성에 들어가 어린 왕을 만났다.", 0.5, 0.5, true], "secret_sold": ["예순 닢을 받고 왕이 밤에 걷는 곳을 공작에게 일러 주었다.", -3.0, 0.0, false],
	"throne_king": ["성의 회의에서 장부를 펼쳤다. 어린 왕이 스스로 다스린다.", 3.0, 1.5, true], "throne_duke": ["성의 회의에서 공작의 편에 섰다. 공작이 다스린다.", 0.0, 1.0, true],
	"throne_towns": ["마을 도장 셋을 들고 성에 갔다. 이제 긴 상에서 함께 정한다.", 3.0, 1.5, true], "throne_weak": ["성의 회의에서 말했지만 보여 줄 것이 없었다. 공작이 다스린다.", 0.5, 0.5, false],
	"throne_none": ["나라의 주인이 정해지던 날, 나는 아무 말도 하지 않았다.", 0.0, 0.0, false],
	"sacks_duke": ["밀밭 마을의 밀 백 자루가 밤에 공작에게 갔다.", -0.3, 0.0, false], "sacks_king": ["밀밭 마을의 밀을 왕의 이름으로 지켰다.", 2.0, 0.5, true], "sacks_village": ["촌장의 비밀을 마을에 알렸다. 밀은 남고 촌장이 바뀌었다.", 1.5, 0.5, true],
	"orchard": ["과수원에서 고블린을 몰아내 루이제에게 돌려주었다.", 2.0, 1.0, false], "letter": ["문지기의 편지를 들판 너머까지 전해 주었다.", 1.0, 0.0, false],
	"env_met": ["강가에서 말하는 고블린의 사신을 만났다.", 0.5, 0.5, false], "env_proof": ["불탄 짚가리의 흔적을 기사에게 보여 주었다.", 1.0, 0.5, false],
	"env_saved": ["밤의 강가에서 말하는 고블린의 천막을 지켰다.", 2.0, 1.5, true], "env_alone": ["강가가 불타던 밤, 나는 가지 않았다.", -0.3, 0.0, false], "env_joined": ["기사와 함께 다리를 건너 말하는 고블린을 내쫓았다.", -1.0, 0.5, false],
	"env_together": ["우물가에서 말하는 고블린과 함께 살자고 했다.", 2.5, 1.5, true], "env_apart": ["우물가에서 돌로 금을 긋자고 했다.", 1.5, 0.5, true], "env_away": ["우물가에서 말하는 고블린을 떠나게 하자고 했다.", 0.0, 0.5, true],
	"env_weak": ["함께 살자고 했지만 내보일 것이 없었다. 돌로 금을 그었다.", 1.0, 0.5, false], "env_silent": ["말하는 고블린의 일이 정해지던 날, 나는 아무 말도 하지 않았다.", 0.0, 0.0, false],
	"env_sheep": ["펠카의 양값을 양치기에게 물어봐 주었다.", 1.0, 0.0, false],
	"hawk_first": ["페트라의 매를 날려 처음으로 자고새를 잡았다.", 0.0, 0.5, false], "joust_first": ["마상 시합장에서 창 하나를 부러뜨리고 첫 시합을 이겼다.", 0.5, 0.5, false], "joust_second": ["마상 시합에서 이웃 땅의 기사를 이겼다.", 0.5, 1.0, true], "joust_won": ["마상 시합에서 로데리크를 이겼다. 관람석이 모두 일어섰다.", 1.0, 2.0, true],
	"duel_won": ["떠돌이 검객 발레스카를 세 번 이겼다.", 0.5, 2.0, true], "tales": ["이야기꾼 안젤름의 이야기 여섯을 모두 들었다.", 1.0, 0.0, false],
	"road_cart": ["길에서 바퀴가 빠진 수레를 함께 들어 올렸다.", 0.5, 0.0, false], "road_saved": ["길에서 고블린에게 털리던 나그네를 구했다.", 1.0, 1.0, false], "road_healed": ["길가에 쓰러진 나그네의 상처를 묶어 주었다.", 0.7, 0.0, false],
	"road_purse": ["길에서 주운 돈주머니를 주인에게 돌려주었다.", 0.7, 0.0, false], "road_kept": ["길에서 주운 돈주머니를 돌려주지 않았다.", -0.7, 0.0, false], "road_toll": ["길을 막고 돈을 뜯던 산적을 쫓아냈다.", 0.7, 1.0, false],
	"road_hurt": ["길에서 만난 나그네를 다치게 했다.", -2.0, 0.0, false], "road_killed": ["길에서 만난 나그네를 죽였다.", -6.0, 0.0, false],
	"war_gate": ["무너진 대성채의 문지기를 쓰러뜨렸다.", 1.0, 3.0, true], "war_stole": ["쇠쟁기 마을 고물상의 창을 훔쳤다.", -1.5, 0.0, false],
	"war_spears": ["옛 전쟁의 들에 뽑힌 창 아홉을 도로 꽂았다. 병사들이 잠들었다.", 3.0, 1.0, true], "war_flag": ["맹세의 깃발을 들고 밤의 싸움 한가운데로 걸어 들어갔다.", 3.0, 3.0, true],
	"war_blue": ["옛 전쟁의 들에서 푸른 깃발 아래 서서 이겼다.", 0.5, 2.5, true], "war_black": ["옛 전쟁의 들에서 검은 깃발 아래 서서 이겼다.", -0.5, 2.5, true],
	"hidden_all": ["아무도 말해 주지 않은 길가의 숨은 곳 열둘을 모두 찾았다.", 1.0, 1.5, true],
	"spears": ["하겐과 함께 마을을 지킬 창을 만들었다.", 1.0, 1.0, false], "pot": ["힐다의 냄비를 숲 어귀에 놓았다. 배고픈 고블린의 몫이다.", 1.5, 0.0, false],
}
## 며칠이 지나야 온 마을이 아는 일. 남몰래 한 짓은 더디게 새어 나온다
const SLOW := {"flag_sold": 3, "wheat_told": 1, "lied": 2, "spite": 2, "wheat_kept": 99, "flag_kept": 1, "secret_sold": 4}
const TO_CITY := 3               ## 큰일이 도시에 닿는 날수
const TO_WOODS := 3              ## 숲의 이르마가 듣는 날수
const GREAT := 1.0               ## 이만한 용맹이면 사람들이 먼저 말을 꺼낸다
const WARM := 3.0
const DARK := -1.5
const HUSH := 45.0               ## 누가 내 이야기를 꺼내면 이만큼의 초 동안 다른 사람은 꺼내지 않는다
const LINES := "res://people/talk/deeds/%s/"
const MOODS := {
	"news": ["explain", 0.2], "flag": ["explain", 0.1], "yes": ["nod", 0.6], "no": ["nod", -0.2], "red": ["explain", -0.1], "blue": ["explain", 0.4], "green": ["explain", 0.7],
	"brave": ["explain", 0.6], "warm": ["greet", 0.9], "dark": ["", -0.5], "bread": ["whisper", 0.6], "hide": ["whisper", -0.3], "hide_keep": ["nod", 0.5], "hide_tell": ["nod", -0.6],
	"spear": ["explain", -0.1], "spear_done": ["nod", 0.1], "pot": ["explain", 0.4], "pot_done": ["explain", 0.9], "offer": ["whisper", -0.1], "offer_take": ["nod", -0.3], "offer_refuse": ["nod", 0.7],
	"vote": ["explain", 0.0], "vote_red": ["nod", -0.2], "vote_blue": ["nod", 0.4], "vote_green": ["nod", 0.3],
	"sacks_duke": ["nod", -0.3], "sacks_king": ["explain", 0.6], "sacks_village": ["explain", 0.5], "orchard": ["greet", 0.7],
	"env_camp": ["whisper", -0.1], "env_together": ["explain", 0.5], "env_apart": ["explain", 0.3], "env_away": ["nod", -0.1], "env_ask": ["explain", 0.0], "env_sheep": ["nod", 0.6],
	"ru_king": ["explain", 0.6], "ru_duke": ["explain", -0.2], "ru_towns": ["explain", 0.7], "ru_seal": ["nod", 0.4], "ru_seal_no": ["nod", -0.6],
}

var list: Array = []             ## 한 일: {what, day, whom}. 오래된 것부터
var _said := {}                  # "누구 말": 마지막으로 한 날
var _hush := 0.0


func _ready() -> void:
	Memory.keep(self, "deeds")
	Happenings.changed.connect(_watch_events)


func remember() -> Dictionary:
	return {list = list.duplicate(true), said = _said.duplicate()}


func recall(kept: Dictionary) -> void:
	list = []
	for one: Dictionary in kept.get("list", []):
		if KINDS.has(one.what):
			list.append({what = one.what, day = int(one.day), whom = one.get("whom", "")})
	_said = {}
	for key: String in kept.get("said", {}):
		_said[key] = int(kept.said[key])
	changed.emit()


func _process(delta: float) -> void:
	_hush = maxf(_hush - delta, 0.0)


# ---------------------------------------------------------------- 적기

## 한 일을 적는다. 같은 일은 처음 한 번만 적고, 사람을 해친 일은 하루에 한 번씩 적는다
func add(what: String, whom := "") -> void:
	if has(what, whom) and what not in ["hurt", "kill", "road_hurt", "road_killed"] or list.any(func(one: Dictionary) -> bool: return one.what == what and one.whom == whom and one.day == Day.count):
		return
	list.append({what = what, day = Day.count, whom = whom})
	if KINDS[what][1] < -1.0:        # 나쁜 짓을 또 하면 사람들도 그 말을 다시 꺼낸다
		for key: String in _said.keys():
			if key.ends_with(" dark"):
				_said.erase(key)
	changed.emit()


func has(what: String, whom := "") -> bool:
	return list.any(func(one: Dictionary) -> bool: return one.what == what and (whom == "" or one.whom == whom))


## 몬스터를 물리쳤다. 큰 놈만 이야깃거리가 된다
func hunted(what: String) -> void:
	if what == "goblin":
		Envoys.cut += 1
	if KINDS.has(what) and KINDS[what][2] >= GREAT:
		add(what)


## 끝난 큰 사건에서 내가 무엇을 했는지 돌아본다
func _watch_events() -> void:
	if Happenings.past.is_empty():
		return
	var last: Dictionary = Happenings.past[-1]
	if last.get("weighed", false) or Day.count - int(last.day) > 1:
		return
	last["weighed"] = true
	if last.kind == "raid":
		if last.get("helped", 0) > 0:
			add("raid")
		elif last.how == "lost":
			add("raid_away")
	elif last.kind == "flood":
		if last.get("mine", 0) > 0:
			add("flood")
		elif last.how == "flooded":
			add("flood_away")


## 수첩에 적는 말
static func words(one: Dictionary) -> String:
	var line: String = KINDS[one.what][0]
	if "%s" not in line:
		return line
	var name := PersonHarm.name_of(one.whom)
	return line % (PersonHarm.with(name, "을", "를") if one.what in ["hurt", "kill"] else name)


# ---------------------------------------------------------------- 소문

## 이 사람이 그 일을 아는가
func knows(who: String, one: Dictionary) -> bool:
	if one.what in ["hurt", "kill"]:
		return who in Village.who_knows(one.what, one.whom)
	if one.whom == who:
		return true
	var past: int = Day.count - one.day
	if SettlerErrand.is_settler(who):        # 넓은 땅의 일은 거기서 먼저 알고, 다른 데의 큰일은 며칠 뒤에 온다
		return past >= (1 if one.what.begins_with("sacks_") or one.what.begins_with("env_") or one.what in ["orchard", "letter"] else TO_CITY) and (KINDS[one.what][3] or one.what in ["sacks_duke", "orchard", "letter"] or one.what.begins_with("env_"))
	if one.what in ["sacks_duke", "orchard", "letter"]:
		return false
	if CitizenErrand.is_citizen(who):
		return KINDS[one.what][3] and past >= TO_CITY
	if who == "irma":
		return past >= maxi(TO_WOODS, SLOW.get(one.what, 0))
	var slow: int = SLOW.get(one.what, 1)
	if who == Ties.GOSSIP or one.whom != "" and Ties.is_near(who, one.whom):
		slow -= 1
	return past >= slow


## 이 사람이 나를 보는 마음과 내 용맹을 아는 정도: x 좋고 나쁨, y 용맹
func view(who: String) -> Vector2:
	var sum := Vector2.ZERO
	for one: Dictionary in list:
		if knows(who, one):
			sum += Vector2(KINDS[one.what][1], KINDS[one.what][2]) * (_fade(one) if KINDS[one.what][1] < 0.0 else 1.0)
	return sum


## 나쁜 소문은 날이 가면 옅어진다. 사람을 죽인 일만은 오래간다
func _fade(one: Dictionary) -> float:
	return clampf(1.0 - (Day.count - one.day) / (60.0 if one.what == "kill" else 14.0), 0.1, 1.0)


## 온 마을이 나를 보는 마음
func standing() -> Vector2:
	var sum := Vector2.ZERO
	for one: Dictionary in list:
		sum += Vector2(KINDS[one.what][1], KINDS[one.what][2]) * (_fade(one) if KINDS[one.what][1] < 0.0 else 1.0)
	return sum


## 사람들이 뒤에서 나를 부르는 말: [이름, 까닭]
func title() -> Array:
	var now := standing()
	if list.any(func(one: Dictionary) -> bool: return one.what == "kill" and _fade(one) > 0.4):
		return ["사람을 해친 손", "내가 지나가면 문이 닫힌다."]
	if now.x <= -3.0:
		return ["믿지 못할 사람", "내가 오면 이야기가 끊긴다."]
	if now.x < -0.9:
		return ["수상한 떠돌이", "다들 한 걸음 떨어져서 인사한다."]
	if now.x >= 6.0 and now.y >= 6.0:
		return ["아벤탈의 방패", "종이 울리면 사람들이 나부터 찾는다."]
	if now.y >= 5.0:
		return ["괴물 사냥꾼", "아이들이 내 흉내를 내며 논다."]
	if now.x >= 6.0:
		return ["모두의 이웃", "집집마다 내 몫의 접시가 있다."]
	if now.x >= 2.5:
		return ["좋은 이웃", "내 이야기를 할 때 사람들이 웃는다."]
	if now.y >= 1.5:
		return ["겁 없는 떠돌이", "무모하다는 말과 든든하다는 말을 반씩 듣는다."]
	return ["낯선 손님", "아직 나를 어떤 사람이라고 말하는 이가 없다."] if list.is_empty() else ["새로 온 이웃", "사람들이 나를 조금씩 알아 가고 있다."]


# ---------------------------------------------------------------- 말

static func mood(key: String) -> Array:
	return MOODS.get(key.trim_prefix("de_").rsplit("_", true, 1)[0], ["explain", 0.2])


## 다가왔을 때 먼저 꺼낼 말. 한 사람이 하루에 하나, 여럿이 한꺼번에 떠들지 않는다. has는 그 말을 할 줄 아는지 답한다
func word_for(who: String, has_line: Callable) -> String:
	if _hush > 0.0 or _said.get(who + " any", -1) == Day.count:
		return ""
	for word: String in Envoys.words_for(who) + Throne.words_for(who) + Settlers.words_for(who) + Flags.words_for(who) + _rumors(who):
		if has_line.call("de_" + word) and not _said.has(who + " " + word):
			_said[who + " " + word] = Day.count
			_said[who + " any"] = Day.count
			_hush = HUSH
			Flags.heard(who, word)
			return "de_" + word
	return ""


func _rumors(who: String) -> Array:
	var now := view(who)
	if now.x <= DARK:
		return ["dark"]
	var out := []
	if list.any(func(one: Dictionary) -> bool: return KINDS[one.what][2] >= GREAT and one.what != "raid" and knows(who, one)):
		out.append("brave")
	if now.x >= WARM:
		out.append("warm")
	return out

