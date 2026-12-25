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
	if alert:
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
	return topics


func _answer(topic: String) -> void:
	if topic == "bye":
		_say("goodnight" if Day.is_late() else "bye", _end_talk)
	else:
		super(topic)
