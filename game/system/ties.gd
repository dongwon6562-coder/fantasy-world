extends Node
## 사람들 사이. 누가 가족이고 친구인지 적어 두고, 플레이어가 한 일이 그 사이로 번지게 한다.
## 목수 얀과 농부 발터의 다툼도 여기서 기억한다. 편을 들 수도, 이간질할 수도, 까닭을 찾아 풀어 줄 수도 있다.

const FAMILIES := [["hagen", "ida", "niko", "mina"], ["valter", "elsa", "kaspar", "till"], ["fritz", "hilda"], ["jan", "klara", "lotti"], ["greta", "bea"], ["sophie", "luka"], ["lorenz", "anni"], ["izrik", "pelka", "dorg"]]
const FRIENDS := [
	["linet", "sophie"], ["kaspar", "linet"], ["ida", "greta"], ["klara", "greta"], ["neighbor", "greta"], ["baker", "hagen"], ["baker", "neighbor"], ["gunter", "fritz"], ["helga", "elsa"], ["helga", "finn"],
	["berta", "hilda"], ["berta", "fritz"], ["innkeeper", "bea"], ["innkeeper", "finn"], ["lothar", "konrad"], ["lothar", "gerda"], ["gerda", "hagen"], ["lothar", "luka"], ["konrad", "luka"], ["samir", "isolde"], ["samir", "konrad"],
	["niko", "till"], ["mina", "till"], ["mina", "lotti"], ["niko", "finn"], ["isolde", "bea"], ["klara", "linet"], ["valter", "hagen"],
	["adelheid", "gustav"], ["adelheid", "clemens"], ["lorenz", "gustav"], ["lorenz", "luise"], ["anni", "viola"], ["anni", "gustav"], ["luise", "adelheid"], ["joachim", "gustav"], ["viola", "emil"],
	["dorothea", "vinzenz"], ["dorothea", "clemens"], ["marco", "dorothea"], ["vinzenz", "emil"], ["katharina", "emil"],
	["mathilde", "ruben"], ["richard", "frida"], ["mathilde", "richard"], ["ruben", "heinrich"], ["dorothea", "richard"],
	["brunhild", "oswald"], ["tamina", "oswald"], ["brunhild", "tamina"], ["alban", "brunhild"], ["tamina", "ruben"], ["johanna", "wolfram"], ["odilia", "florian"], ["wolfram", "hagen"], ["odilia", "viola"], ["johanna", "odilia"],
	["hartwig", "gudrun"], ["benno", "gudrun"], ["benno", "walburga"], ["benno", "clemens"], ["gudrun", "wolfram"], ["hartwig", "griselda"], ["roswitha", "eckhart"], ["roswitha", "alrune"], ["roswitha", "ignaz"], ["alrune", "ignaz"], ["roswitha", "isolde"], ["velten", "bartolo"], ["bartolo", "hedwig"], ["hedwig", "runhild"], ["velten", "viola"], ["leopold", "nadira"], ["erika", "bruno"], ["nadira", "bruno"], ["agnes", "roderik"], ["agnes", "petra"], ["roderik", "barbara"], ["petra", "barbara"], ["hauke", "jork"], ["hauke", "wiebke"], ["jork", "wiebke"], ["wiebke", "gesa"], ["hauke", "gesa"], ["leopold", "erika"], ["nadira", "marco"],
	["griselda", "anselm"], ["valeska", "anselm"], ["griselda", "dorothea"], ["anselm", "vinzenz"], ["valeska", "katharina"],
]
const GOSSIP := "greta"          ## 이 사람이 알면 소문이 빨리 돈다
## 소식마다 가족과 친구의 마음이 달라지는 만큼
const FEEL := {"hurt": [-6.0, -2.5], "kill": [-14.0, -8.0], "saved": [4.0, 2.0], "kind": [1.0, 0.4]}
const ACCUSE := {"jan": "발터 씨가 당신 흉을 보던데요.", "valter": "얀 씨가 당신 흉을 보던데요."}

## 다툼: cold 서로 말을 안 함, hot 플레이어가 부추겨 더 나빠짐, peace 화해함
var quarrel := "cold"
var heard := []                  ## 플레이어가 들은 이야기: jan, valter, stone
var told := []                   ## 경계 돌의 사연을 전해 준 사람

var _family := {}
var _friends := {}


func _ready() -> void:
	for house: Array in FAMILIES:
		for who: String in house:
			_family[who] = house.filter(func(other: String) -> bool: return other != who)
	for pair: Array in FRIENDS:
		for i in 2:
			_friends[pair[i]] = _friends.get(pair[i], []) + [pair[1 - i]]
	Memory.keep(self, "ties")


func remember() -> Dictionary:
	return {quarrel = quarrel, heard = heard.duplicate(), told = told.duplicate()}


func recall(kept: Dictionary) -> void:
	quarrel = kept.get("quarrel", "cold")
	heard = kept.get("heard", []).duplicate()
	told = kept.get("told", []).duplicate()


func family(who: String) -> Array:
	return _family.get(who, [])


func friends(who: String) -> Array:
	return _friends.get(who, [])


func is_near(who: String, other: String) -> bool:
	return other in family(who) or other in friends(who)


## 소식을 들은 사람의 마음이 움직인다
func feel(kind: String, whom: String, who: String) -> void:
	if not FEEL.has(kind) or who == whom:
		return
	if whom in family(who):
		Bonds.shift(who, FEEL[kind][0])
	elif whom in friends(who):
		Bonds.shift(who, FEEL[kind][1])


## 그 사람에게 지금 물어볼 수 있는 말
func topics(who: String, usual: Array) -> Array:
	var out := usual.filter(func(topic: Array) -> bool:
		match topic[0]:
			"fence", "quarrel": return quarrel != "peace"
			"stone": return not heard.is_empty() and quarrel != "peace"
		return true)
	if ACCUSE.has(who) and quarrel != "peace":
		var other := "valter" if who == "jan" else "jan"
		if "stone" in heard and who not in told:
			out.insert(out.size() - 1, ["truth", "경계 돌이 큰물에 굴러갔대요. 프리츠 할아버지가 그러셨어요."])
		elif quarrel == "cold" and other in heard and who in heard:
			out.insert(out.size() - 1, ["spite", ACCUSE[who]])
	return out


## 플레이어가 그 이야기를 들었거나 꺼냈다
func hear(who: String, topic: String) -> void:
	match topic:
		"fence":
			_note(who)
		"quarrel":
			_note("rumor")
		"stone":
			_note("stone")
		"spite":
			quarrel = "hot"
			Deeds.add("spite")
			Bonds.shift("valter" if who == "jan" else "jan", -1.0)
		"truth":
			if who not in told:
				told.append(who)
			if told.size() > 1 and quarrel != "peace":
				_make_peace()


func _note(what: String) -> void:
	if what not in heard:
		heard.append(what)


func _make_peace() -> void:
	quarrel = "peace"
	Deeds.add("peace")
	for who: String in ["jan", "valter"]:
		Bonds.shift(who, 3.0)
		for one: String in family(who):
			Bonds.shift(one, 2.0)
	get_tree().call_group("notice", "tell", "얀과 발터가 화해하려는 모양이다.")


## 두 사람이 밭에서 만났을 때 주고받을 말
func quarrel_script() -> Array:
	var line: String = {"cold": "chat_fence_0", "hot": "chat_worse_0", "peace": "chat_peace_0"}[quarrel]
	return [["valter", line], ["jan", line]]
