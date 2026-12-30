class_name CourtTalk
extends ResidentTalk
## 성에 사는 네 사람의 말. 마을의 깃발과 나라의 주인에 따라 첫인사와 고를 말이 달라진다. 선물이나 고민은 나누지 않는다.

var _told := {}                  # 한 번만 하는 말


func remember() -> Dictionary:
	var kept := super()
	kept["told"] = _told.duplicate()
	return kept


func recall(kept: Dictionary) -> void:
	super(kept)
	_told = kept.get("told", {}).duplicate()


## 성 안에는 다칠 일이 없다
func hear_howl() -> void:
	pass


func see_blade() -> void:
	pass


func _reckon() -> bool:
	return false


func _tell_event() -> bool:
	return false


func _tell_rumor() -> bool:
	return false


func _wants_prompt() -> bool:
	return super() and not Castle.here.is_moving() and (Council.here == null or Council.here.lets_talk(_who))


func _process(delta: float) -> void:
	if owner.visible:
		super(delta)
	elif _ui != null:
		_ui.show_prompt(false)


func _first() -> String:
	var word: String = "hello_" + Flags.side if Flags.stage == "done" else "hello"
	if Throne.stage == "done" or not _lines.has(word):
		return "hello"
	return word


## 처음 만난 사람에게는 저마다의 첫인사를 한다
func _say(topic: String, after := Callable(), only := -1) -> void:
	if topic == "hello":
		topic = _first()
		if _who == "julian":
			Throne.meet()
	super(topic, after, only)


func _hail() -> String:
	if Throne.stage == "done":
		if _who == "julian" and Throne.rule == "duke" and Throne.said == "duke" and _once("hurt"):
			return "rule_hurt"
		return "rule_" + Throne.rule if _lines.has("rule_" + Throne.rule) else "again"
	return "study" if _who == "julian" and Place.of(owner.global_position) == "study" else "again"


func _once(what: String) -> bool:
	if _told.has(what):
		return false
	_told[what] = Day.count
	return true


## 먼저 꺼내는 말
func _remark() -> bool:
	if not _met or Council.here != null:
		return false
	if _who == "ottilie" and Throne.can_invite():
		Throne.invite()
		_say("invite")
		return true
	if Throne.secret == "told" and Throne.stage == "open" and _lines.has("told") and _once("told"):
		_say("told")
		return true
	return false


func _with_heart(all: Array) -> Array:
	return all


func _topics() -> Array:
	var now := []
	if Council.here != null:
		return Council.here.topics(_who)
	match _who:
		"julian":
			if Throne.stage == "open" and Throne.ledger and not Throne.shown:
				now.append(["ledger", "공작의 장부를 봤어요."])
			if Throne.stage == "open" and Throne.has_seals() and not _told.has("seals"):
				now.append(["seals", "마을 도장 셋을 모아 왔어요."])
			if Place.of(owner.global_position) == "study":
				now.append(["knights", "창턱의 나무 기사들은 뭐예요?"])
				return now + topics.filter(func(one: Array) -> bool: return one[0] != "throne")
		"hartmann":
			if Throne.stage == "open" and Throne.secret == "":
				now.append(["deal", "저한테 하실 말씀이 있다고요?"])
		"ottilie":
			if Throne.stage == "open" and not Throne.ledger:
				now.append(["book", "공작의 장부를 볼 수 있을까요?"])
	return now + topics


func _answer(topic: String) -> void:
	if Council.here != null:
		Council.here.answer(_who, topic)
		return
	match topic:
		"ledger":
			Throne.show_ledger()
			Bonds.shift("julian", 2.0)
			_say("ledger", _offer_topics)
		"seals":
			_told["seals"] = Day.count
			Bonds.shift("julian", 2.0)
			_say("seals", _offer_topics)
		"deal":
			_say("deal", _offer.bind([["deal_tell", "성문 위의 망루를 걸으세요."], ["deal_refuse", "저는 몰라요."]]))
		"deal_tell":
			Throne.tell_secret()
			_say("deal_tell", _offer_topics)
		"deal_refuse":
			Throne.keep_secret()
			_say("deal_refuse", _offer_topics)
		"bye":
			_say("bye", _end_talk)
		_:
			_say(topic, _offer_topics)
