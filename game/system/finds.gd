extends Node
## 유적에서 찾아 지닌 것. 먹거나 끓일 수 없으므로 가방의 재료와 따로 센다. 주민에게 보여 주면 소문이 난다.

const NAMES := {"coin": "옛 은화", "tablet": "새김돌", "scale": "돌비늘", "heart": "돌지기의 돌"}
const COIN_WORTH := 2            ## 군터가 은화 하나에 쳐 주는 동전

var inside := {}                 ## 이름: 개수
var known := false               ## 유적 이야기가 마을에 퍼졌다
var _told := []                  # 그 이야기를 이미 꺼낸 사람
var shown := []                 # 이미 보여 준 것


func _ready() -> void:
	Memory.keep(self, "finds")


func remember() -> Dictionary:
	return {inside = inside.duplicate(), known = known, told = _told.duplicate(), shown = shown.duplicate()}


func recall(kept: Dictionary) -> void:
	inside = {}
	for item: String in kept.get("inside", {}):
		if NAMES.has(item):
			inside[item] = int(kept.inside[item])
	known = kept.get("known", false)
	_told = kept.get("told", []).duplicate()
	shown = kept.get("shown", []).duplicate()


func count(item: String) -> int:
	return inside.get(item, 0)


func put(item: String, amount := 1) -> void:
	inside[item] = count(item) + amount


## 이 사람에게 보여 줄 것이 있으면 고를 말로 돌려준다
func topic_for(who: String) -> Array:
	match who:
		"gunter":
			if count("coin") > 0:
				return ["old_coin", "이런 은화를 찾았어요."] if "coin" not in shown else ["old_coin", "옛 은화 사실래요? (동전 %s 닢)" % Purse.words(count("coin") * COIN_WORTH)]
		"berta":
			if count("tablet") > 0 and "tablet" not in shown:
				return ["tablet", "이 새김돌, 알아보시겠어요?"]
			if count("heart") > 0 and "heart" not in shown:
				return ["heart", "갑옷 안에서 이 돌이 나왔어요."]
		"lothar":
			if count("scale") > 0 and "scale" not in shown:
				return ["scale", "숲 유적에서 이걸 주웠어요."]
	return []


## 보여 주었다. 이제 마을이 안다
func show_to(who: String, item: String) -> void:
	known = true
	if item not in shown:
		shown.append(item)
	if who not in _told:
		_told.append(who)


## 모두 팔고 받은 동전을 돌려준다
func sell_coins() -> int:
	var worth := count("coin") * COIN_WORTH
	inside.erase("coin")
	Purse.gain(worth)
	return worth


## 이 사람이 유적 이야기를 처음 꺼내는가
func is_news_to(who: String) -> bool:
	if not known or who in _told:
		return false
	_told.append(who)
	return true


func words() -> String:
	return ", ".join(NAMES.keys().filter(func(item: String) -> bool: return count(item) > 0).map(func(item: String) -> String: return "%s %d" % [NAMES[item], count(item)]))
