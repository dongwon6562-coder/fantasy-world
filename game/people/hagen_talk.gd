class_name HagenTalk
extends ResidentTalk
## 대장장이 하겐의 말. 장비를 벼리게 해 주고, 무뎌진 것을 손봐 주고, 주운 쇠붙이를 산다.

const GEAR := ["gear", "장비를 만들고 싶어요."]
const LOOT := ["loot", "주운 것 좀 사 주실래요?"]

var _agreed := false             # 칼을 다시 만들기로 했다


func remember() -> Dictionary:
	var kept := super()
	kept.agreed = _agreed
	return kept


func recall(kept: Dictionary) -> void:
	super(kept)
	_agreed = kept.get("agreed", false)


## 쇠를 두드리는 동안에는 말을 걸 수 없다
func _wants_prompt() -> bool:
	return not _forge().is_busy() and super()


func _forge() -> Forge:
	return get_tree().get_first_node_in_group("forge")


func _topics() -> Array:
	var first := []
	if owner.get_node("Errand").doing == "day":
		first.append(GEAR)
		if Gear.mending() > 0:
			first.append(["fix", "이것 좀 손봐 주세요. (동전 %s 닢)" % Purse.words(Gear.mending())])
	if Gear.count("blue") > 0 and "blue" not in Finds.shown:
		first.append(["blue", "이런 쇠를 보신 적 있어요?"])
	if Gear.has_stuff():
		first.append(LOOT)
	return first + super()


func _answer(topic: String) -> void:
	match topic:
		"gear":
			if not Requests.armed:       # 길드에 들기 전에는 칼을 쥘 일이 없다
				get_tree().call_group("notice", "tell", "길드에서 칼과 방패를 받은 다음에 부탁하자.")
				_offer_topics()
				return
			var open := func() -> void:
				_end_talk()
				_forge().open_page(self)
			if _agreed:
				_say("gear_again", open)
			else:
				_agreed = true
				_say("gear", open)
		"fix":
			var price := Gear.mending()
			if not Purse.has(price):
				_say("fix_poor", _offer_topics)
				return
			_say("fix", func() -> void:
				if Purse.pay(price):
					Gear.mend()
					Bonds.add(_who, "trade")
					_say("fix_done", _offer_topics))
		"blue":
			Finds.show_to(_who, "blue")
			_say("blue", _offer_topics)
		"loot":
			_say("loot", _offer_loot)
		_ when topic.begins_with("loot_"):
			var item := topic.trim_prefix("loot_")
			Gear.sell(item)
			Bonds.add(_who, "trade")
			_say("loot_done", _offer_topics)
		_:
			super(topic)


## 재료마다 모두 팔 때의 값
func _offer_loot() -> void:
	var options := []
	for item: String in Gear.STUFF:
		if item != "scale" and Gear.price_of(item) > 0:
			options.append(["loot_" + item, "%s %d (동전 %s 닢)" % [Gear.STUFF[item][0], Gear.count(item), Purse.words(Gear.price_of(item))]])
	if options.is_empty():
		_say("loot_none", _offer_topics)
	else:
		_offer(options.slice(0, 5) + [["keep", "아니에요."]])
