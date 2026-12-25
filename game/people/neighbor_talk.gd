class_name NeighborTalk
extends PersonTalk
## 이웃 마르타의 말. 빵집 주인에게 들은 소문에 따라 플레이어를 대하는 태도가 달라진다.

const TOPICS := [["walk", "어디 가는 길이에요?"], ["baker", "빵집 주인은 어떤 분이에요?"], ["rumor", "마을에 별일은 없어요?"], ["bye", "또 봐요."]]
const ACCUSED := [["admit", "제가 가져갔어요."], ["deny", "저는 모르는 일이에요."]]
const MOODS := {
	"hello_0": ["greet", 0.8], "again_0": ["greet", 0.7], "late_0": ["nod", 0.3], "close_0": ["laugh", 0.5],
	"walk_0": ["explain", 0.5], "walk_1": ["explain", 0.0], "baker_0": ["explain", 0.7], "rumor_0": ["whisper", 0.3],
	"bye_0": ["nod", 0.7], "goodnight_0": ["nod", 0.5], "suspect_0": ["explain", -0.3], "admit_0": ["explain", 0.2], "deny_0": ["nod", -0.4],
	"wary_0": ["nod", -0.3], "settled_0": ["explain", 0.8], "light_0": ["explain", 0.6], "buy_0": ["explain", 0.6], "thanks_0": ["laugh", 0.9],
	"gossip_theft_0": ["whisper", -0.1], "gossip_settled_0": ["nod", 0.5], "gossip_light_0": ["explain", 0.6], "gossip_wolf_0": ["whisper", -0.2],
}

## 도둑질에 관해 아는 것: "" 모름, "theft" 의심함, "accused" 따졌음, "settled" 풀렸다고 들음, "over" 그 얘기도 했음
var heard := ""
var _saw_light := false          # 플레이어의 마법을 보았다
var _told_light := false         # 빵집 주인에게 그 이야기를 했다
var _spell: Node


func remember() -> Dictionary:
	return {met = _met, heard = heard, saw_light = _saw_light, told_light = _told_light}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	heard = kept.get("heard", "")
	_saw_light = kept.get("saw_light", false)
	_told_light = kept.get("told_light", false)


## 빵을 사며 빵집 주인과 나눌 이야기. 새로 생긴 일이 먼저다
func gossip(baker: BakerTalk) -> Array:
	if baker.is_troubled() and heard not in ["theft", "accused"]:
		return [[baker, "gossip_theft_0"], [self, "gossip_theft_0"], [baker, "gossip_theft_1"]]
	if baker.is_settled() and heard not in ["settled", "over"]:
		return [[baker, "gossip_settled_0"], [self, "gossip_settled_0"]]
	if _saw_light and not _told_light:
		return [[self, "gossip_light_0"], [baker, "gossip_light_0"]]
	return [[self, "gossip_wolf_0"], [baker, "gossip_wolf_0"]]


## 이야기를 끝까지 나눈 뒤 알게 된 것을 새긴다
func learn(script: Array) -> void:
	match script[0][1]:
		"gossip_theft_0": heard = "theft"
		"gossip_settled_0": heard = "settled"
		"gossip_light_0": _told_light = true


func _greeting() -> String:
	return "wary" if heard == "accused" else "late" if Day.is_late() else "again"


func _remark() -> bool:
	if _spell == null:
		_spell = _player.find_child("LightSpell", true, false)
	if heard == "theft":
		heard = "accused"
		_in_talk = true
		_say("suspect", _offer.bind(ACCUSED))
		return true
	if heard == "settled":
		heard = "over"
		_say("settled")
		return true
	if not _saw_light and _spell.lit:
		_saw_light = true
		_say("light")
		return true
	return false


func _topics() -> Array:
	return TOPICS


func _answer(topic: String) -> void:
	match topic:
		"admit", "deny":
			_say(topic, _end_talk)
		"bye":
			_say("goodnight" if Day.is_late() else "bye", _end_talk)
		_:
			super(topic)
