class_name NeighborTalk
extends PersonTalk
## 이웃 마르타의 말. 빵집 주인에게 들은 소문에 따라 플레이어를 대하는 태도가 달라진다.

const TOPICS := [["walk", "어디 가는 길이에요?"], ["baker", "빵집 주인은 어떤 분이에요?"], ["rumor", "마을에 별일은 없어요?"], ["bye", "또 봐요."]]
const ACCUSED := [["admit", "제가 가져갔어요."], ["deny", "저는 모르는 일이에요."]]
const MOODS := {
	"hello_0": ["greet", 0.8], "again_0": ["greet", 0.7], "morning_0": ["greet", 0.8], "walk_day_0": ["explain", 0.7], "late_0": ["nod", 0.3], "close_0": ["laugh", 0.5],
	"walk_0": ["explain", 0.5], "walk_1": ["explain", 0.0], "baker_0": ["explain", 0.7], "rumor_0": ["whisper", 0.3],
	"bye_0": ["nod", 0.7], "goodnight_0": ["nod", 0.5], "suspect_0": ["explain", -0.3], "admit_0": ["explain", 0.2], "deny_0": ["nod", -0.4],
	"wary_0": ["nod", -0.3], "settled_0": ["explain", 0.8], "light_0": ["explain", 0.6], "buy_0": ["explain", 0.6], "thanks_0": ["laugh", 0.9],
	"gossip_theft_0": ["whisper", -0.1], "gossip_settled_0": ["nod", 0.5], "gossip_light_0": ["explain", 0.6], "gossip_wolf_0": ["whisper", -0.2],
	"gossip_wolfwon_0": ["explain", 0.2], "gossip_wolfleft_0": ["nod", -0.2], "gossip_fire_0": ["explain", 0.2],
	"howl_0": ["startle", -0.3], "fire_0": ["startle", -0.1], "fire_close_0": ["startle", -0.5], "hurt_0": ["startle", -0.4], "wolf_won_0": ["explain", 0.8],
	"wind_0": ["startle", 0.1], "ruin_0": ["whisper", 0.5], "house_0": ["greet", 0.8], "rain_0": ["explain", 0.2], "friend_0": ["greet", 0.9], "gift_0": ["laugh", 0.9], "story_0": ["explain", 0.35], "story_1": ["explain", 0.35], "mist_0": ["explain", 0.0],
}

## 도둑질에 관해 아는 것: "" 모름, "theft" 의심함, "accused" 따졌음, "settled" 풀렸다고 들음, "over" 그 얘기도 했음
var heard := ""
var _saw_light := false          # 플레이어의 마법을 보았다
var _told_light := false         # 빵집 주인에게 그 이야기를 했다
var _told_fire := false          # 빵집 주인에게 불 이야기를 했다
var _wolf_news := -1             # 늑대 이야기를 들은 밤
var _thanked := -1               # 늑대를 쫓아 주어 고맙다고 한 밤
var _spell: Node


func remember() -> Dictionary:
	return {met = _met, heard = heard, saw_light = _saw_light, told_light = _told_light, fire = _fire, told_fire = _told_fire, wolf_news = _wolf_news, thanked = _thanked}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	heard = kept.get("heard", "")
	_saw_light = kept.get("saw_light", false)
	_told_light = kept.get("told_light", false)
	_fire = kept.get("fire", "")
	_told_fire = kept.get("told_fire", false)
	_wolf_news = int(kept.get("wolf_news", -1))
	_thanked = int(kept.get("thanked", -1))


## 빵을 사며 빵집 주인과 나눌 이야기. 새로 생긴 일이 먼저다
func gossip(baker: BakerTalk) -> Array:
	if baker.is_troubled() and heard not in ["theft", "accused"]:
		return [[baker, "gossip_theft_0"], [self, "gossip_theft_0"], [baker, "gossip_theft_1"]]
	if baker.is_settled() and heard not in ["settled", "over"]:
		return [[baker, "gossip_settled_0"], [self, "gossip_settled_0"]]
	if _wolf != null and _wolf.news() and _wolf_news != _wolf.last_night:
		var topic := "gossip_wolf" + _wolf.news()
		return [[baker, topic + "_0"], [self, topic + "_0"]]
	if _fire != "" and not _told_fire:
		return [[self, "gossip_fire_0"], [baker, "gossip_fire_0"]]
	if _saw_light and not _told_light:
		return [[self, "gossip_light_0"], [baker, "gossip_light_0"]]
	return [[self, "gossip_wolf_0"], [baker, "gossip_wolf_0"]]


## 이야기를 끝까지 나눈 뒤 알게 된 것을 새긴다
func learn(script: Array) -> void:
	match script[0][1]:
		"gossip_theft_0": heard = "theft"
		"gossip_settled_0": heard = "settled"
		"gossip_light_0": _told_light = true
		"gossip_fire_0": _told_fire = true
		"gossip_wolfwon_0", "gossip_wolfleft_0": _wolf_news = _wolf.last_night


func _greeting() -> String:
	return "wary" if heard == "accused" else "late" if Day.is_late() else "morning" if _is_first_morning() else "again"


func _remark() -> bool:
	if _spell == null:
		_spell = _player.find_child("LightSpell", true, false)
	var alert := _alert()
	if alert:
		_say(alert)
		return true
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
	if _wolf_news >= 0 and _wolf_news == _wolf.last_night and _wolf.ending == "won" and _thanked != _wolf_news:
		_thanked = _wolf_news
		_say("wolf_won")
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
		"walk":
			super("walk_day" if Day.light > 0.5 else "walk")
		_:
			super(topic)
