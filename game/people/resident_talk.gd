class_name ResidentTalk
extends PersonTalk
## 도구로 만든 주민의 말. 고를 말과 대답은 글에서 읽고, 늑대와 마법에는 저마다의 말로 반응한다.

var topics := []
var _spell: Node
var _saw_light := false
var _thanked := -1               # 늑대를 쫓아 주어 고맙다고 한 밤


func remember() -> Dictionary:
	return {met = _met, saw_light = _saw_light, fire = _fire, thanked = _thanked}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	_saw_light = kept.get("saw_light", false)
	_fire = kept.get("fire", "")
	_thanked = int(kept.get("thanked", -1))


## 물건을 건네며 고개를 끄덕인다
func nod_at_sale() -> void:
	if not _body.is_talking():
		_body.gesture("nod")


func _greeting() -> String:
	return "late" if Day.is_late() else "morning" if _is_first_morning() else "again"


func _remark() -> bool:
	if _spell == null:
		_spell = _player.find_child("LightSpell", true, false)
	var alert := _alert()
	if _lines.has(alert):            # 여관 안에서는 늑대 소리에 딴말을 하지 않는다
		_say(alert)
		return true
	if not _saw_light and _spell.lit:
		_saw_light = true
		_say("light")
		return true
	# 처음 보는 사람에게는 인사가 먼저다
	if _met and _wolf.news() == "won" and _thanked != _wolf.last_night:
		_thanked = _wolf.last_night
		_say("wolf_won")
		return true
	return false


func _topics() -> Array:
	return Ties.topics(_who, topics)


## 베르타가 숲에서 딴 것을 사는 값
const FORAGE := {"bolete": 0.5, "chanterelle": 2.0, "flyagaric": 1.0, "berry": 0.5}


func _answer(topic: String) -> void:
	if topic == "bought":
		_offer_sale(FORAGE, "bought_none")
		return
	if topic.begins_with("sell_"):
		var item := topic.trim_prefix("sell_")
		_sell(item, FORAGE[item], "bought_red" if item == "flyagaric" else "bought")
		return
	Ties.hear(_who, topic)
	match topic:
		"old_coin":
			var first := "coin" not in Finds.shown
			Finds.show_to(_who, "coin")
			if first:
				_say("old_coin", _offer.bind([["old_coin", "팔게요. (동전 %s 닢)" % Purse.words(Finds.count("coin") * Finds.COIN_WORTH)], ["keep", "가지고 있을래요."]]))
			else:
				Finds.sell_coins()
				Bonds.add(_who, "trade")
				_say("old_coin_sold", _offer_topics)
			return
		"tablet", "scale":
			Finds.show_to(_who, topic)
			Bonds.add(_who, "gift")
			_say(topic, _offer_topics)
			return
	if topic == "bye":
		_say("goodnight" if Day.is_late() else "bye", _end_talk)
	else:
		super(topic)
