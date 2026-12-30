class_name ResidentTalk
extends PersonTalk
## 도구로 만든 주민의 말. 고를 말과 대답은 글에서 읽고, 늑대와 마법에는 저마다의 말로 반응한다.

var topics := []
var _spell: Node
var _saw_light := false
var _beast_day := -1             # 동물 이야기를 먼저 꺼낸 날
var _saw_ride := false
var _thanked := -1               # 늑대를 쫓아 주어 고맙다고 한 밤


func remember() -> Dictionary:
	return {met = _met, saw_light = _saw_light, fire = _fire, thanked = _thanked, beast_day = _beast_day, saw_ride = _saw_ride}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	_saw_light = kept.get("saw_light", false)
	_fire = kept.get("fire", "")
	_thanked = int(kept.get("thanked", -1))
	_saw_ride = kept.get("saw_ride", false)
	_beast_day = int(kept.get("beast_day", -1))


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
	if _met and _lines.has("wolf_won") and _wolf.news() == "won" and _thanked != _wolf.last_night:
		_thanked = _wolf.last_night
		_say("wolf_won")
		return true
	if _met and not _saw_ride and _player.riding.is_on() and _lines.has("ride_seen"):
		_saw_ride = true
		_say("ride_seen")
		return true
	var beast := _beast_word()
	if _met and beast:
		_say(beast)
		return true
	return false


## 동물을 돌봐 주었거나 버찌를 데리고 왔을 때 먼저 하는 말. 하루에 한 번만 한다
func _beast_word() -> String:
	if _beast_day == Day.count or not (_lines.has("dog_seen") or _lines.has("hens_fed")):
		return ""
	var animals: Animals = get_tree().get_first_node_in_group("animals")
	if animals == null:
		return ""
	var word := "dog_seen" if animals.is_dog_with(owner.global_position) else "hens_fed" if animals.sprinkled == Day.count or animals.sprinkled == Day.count - 1 else ""
	if not _lines.has(word):
		return ""
	_beast_day = Day.count
	return word


func _topics() -> Array:
	var usual := topics
	if _lines.has("ride_fee") and Steed.here.is_allowed():      # 이미 빌렸으면 다시 묻지 않는다
		usual = topics.filter(func(topic: Array) -> bool: return topic[0] != "ride")
	if _who == "berta" and Hollow.is_built():
		usual = Hollow.here.topics_for_berta() + topics
	usual = Ties.topics(_who, HuntTalk.topics(_who, usual))
	return Company.here.topics_for(self, usual) if Company.here != null else usual


## 베르타가 숲에서 딴 것을 사는 값
const FORAGE := {"bolete": 0.5, "chanterelle": 2.0, "flyagaric": 1.0, "berry": 0.5}


func _answer(topic: String) -> void:
	if Company.here != null and Company.here.answer(self, topic):
		return
	if HuntTalk.answer(self, topic):
		return
	if topic == "bought":
		_offer_sale(FORAGE, "bought_none")
		return
	if topic.begins_with("sell_"):
		var item := topic.trim_prefix("sell_")
		_sell(item, FORAGE[item], "bought_red" if item == "flyagaric" else "bought")
		return
	if topic.begins_with("irma_"):       # 숲에 숨어 사는 옛 동무
		Hollow.here.hear(topic)
	if topic == "hens":                  # 엘자가 알을 가져가도 좋다고 한다
		get_tree().call_group("animals", "allow_eggs")
	Ties.hear(_who, topic)
	match topic:
		"ride":                          # 발터가 하누스를 빌려준다. 말과 친해졌으면 거저, 아니면 하루 값을 받는다
			var animals: Animals = get_tree().get_first_node_in_group("animals")
			if animals.is_friend("horse") or Bonds.is_friend(_who):
				Steed.here.lend(true)
				_say("ride_yes", _offer_topics)
			else:
				_say("ride_fee", _offer.bind([["ride_pay", "하루 빌릴게요. (동전 %s 닢)" % Purse.words(Steed.FEE)], ["keep", "친해진 다음에 올게요."]]))
			return
		"ride_pay":
			if Purse.pay(Steed.FEE):
				Steed.here.lend(false)
				_say("ride_lent", _offer_topics)
			else:
				_say("ride_short", _offer_topics)
			return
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
		"tablet", "scale", "heart":
			Finds.show_to(_who, topic)
			Bonds.add(_who, "gift")
			_say(topic, _offer_topics)
			return
	if topic == "bye":
		_say("goodnight" if Day.is_late() else "bye", _end_talk)
	else:
		super(topic)
