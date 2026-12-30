class_name BakerTalk
extends PersonTalk
## 빵집 주인의 말. 빵을 건네고, 없어진 빵을 따지고, 거짓말을 기억한다.

const TOPICS := [["town", "여긴 어떤 마을이에요?"], ["shop", "가게 안을 봐도 돼요?"], ["life", "빵집은 오래 하셨어요?"], ["bye", "이만 가 볼게요."]]
const CREDIT := 3                ## 외상으로 줄 수 있는 빵
const WORK := 4                  ## 하루에 맡기는 빵. 잘 구운 것마다 한 닢, 모두 잘 구우면 한 닢 더
const MOST := 5                  ## 한 번에 보여 주는 선택지
const CONFESS := ["confess", "아까 그 빵, 제가 가져갔어요."]
const EXCUSES := [["sorry", "미안해요. 제가 가져갔어요."], ["deny", "글쎄요, 모르겠는데요."]]
const MOODS := {
	"hello_0": ["greet", 0.9], "again_0": ["greet", 0.8], "close_0": ["laugh", 1.0],
	"town_0": ["explain", 0.35], "town_1": ["point", 0.05], "life_0": ["explain", 0.3], "life_1": ["laugh", 0.9],
	"bread_0": ["offer", 0.8], "sold_0": ["offer", 0.8], "tab_0": ["offer", 0.5], "tab_full_0": ["explain", -0.1], "tab_paid_0": ["nod", 0.9], "inn_bread_0": ["offer", 0.8], "inn_again_0": ["laugh", 0.6], "enough_0": ["laugh", 0.8], "taste_0": ["nod", 0.9], "bye_0": ["nod", 0.8],
	"shop_0": ["point", 0.6], "shop_1": ["explain", 0.5], "baked_good_0": ["laugh", 1.0], "baked_pale_0": ["explain", 0.2], "baked_burnt_0": ["laugh", 1.0],
	"caught_0": ["point", -0.35], "crumbs_0": ["explain", -0.25], "sorry_0": ["nod", 0.5], "deny_0": ["nod", -0.4], "wary_0": ["nod", -0.2], "refuse_0": ["explain", -0.3],
	"confess_0": ["nod", 0.6], "morning_0": ["greet", 0.8], "late_0": ["explain", 0.4], "goodnight_0": ["nod", 0.5],
	"errand_0": ["point", 0.4], "inside_0": ["greet", 0.7], "redhanded_0": ["point", -0.3],
	"sell_0": ["offer", 0.8], "gossip_theft_0": ["explain", -0.2], "gossip_theft_1": ["nod", -0.15], "gossip_settled_0": ["explain", 0.5],
	"gossip_light_0": ["laugh", 0.9], "gossip_wolf_0": ["nod", 0.0], "gossip_wolfwon_0": ["explain", 0.5], "gossip_wolfleft_0": ["explain", -0.2], "gossip_fire_0": ["laugh", 0.3],
	"howl_0": ["point", -0.2], "shelter_0": ["explain", 0.0], "fire_0": ["startle", 0.1], "fire_close_0": ["startle", -0.2], "hurt_0": ["offer", -0.3],
	"wolf_won_0": ["explain", 0.8], "wolf_left_0": ["explain", -0.1],
	"job_0": ["point", 0.6], "job_1": ["explain", 0.5], "job_wait_0": ["laugh", 0.6], "job_good_0": ["laugh", 1.0], "job_some_0": ["nod", 0.6], "job_bad_0": ["explain", 0.2],
	"load_good_0": ["nod", 0.9], "load_bad_0": ["explain", 0.2],
	"wind_0": ["startle", 0.1], "ruin_0": ["laugh", 0.6], "house_0": ["greet", 0.8], "rain_0": ["explain", 0.2], "friend_0": ["greet", 0.9], "gift_0": ["laugh", 0.9], "story_0": ["explain", 0.35], "story_1": ["explain", 0.35],
}

var _breads := 0                 # 0이면 아직 거저 준 빵이 없다. 처음 하나는 돈을 받지 않는다
var _tab := 0                    # 외상으로 가져간 빵
var _inn_day := -1               # 여관 심부름 빵을 내준 날
var _missing := 0                # 선반에서 사라진 빵. 다음에 마주치면 따진다
var _grudge := false             # 거짓말을 들은 뒤, 사실대로 말할 때까지
var _settled := false            # 훔친 일을 털어놓아 풀렸다
var _judged: Bread               # 이미 한마디 한, 직접 구운 빵
var _told_wolf := -1             # 늑대 이야기를 한 밤
var _job := false                # 빵 굽는 일을 맡겼다
var _worked := -1                # 품삯을 마지막으로 준 날
var _chore_wait := 6.0           # 다음에 혼자 무언가 하기까지


## 수첩에 적을 약속
func promises() -> Array:
	var out := []
	if _job:
		var baked: bool = _oven().baked_loaves() >= WORK
		out.append({key = "bake", title = "빵 %s 개 굽기" % Purse.words(WORK), from = "빵집 주인 오토", goal = "who baker" if baked else "place bakery", ready = baked,
			text = "다 구웠다. 오토에게 보여 주고 품삯을 받자." if baked else "화덕에 반죽을 넣고, 노릇해지면 꺼낸다. 오래 두면 탄다."})
	if _tab > 0:
		out.append({key = "tab", title = "빵 외상값", from = "빵집 주인 오토", goal = "who baker", ready = Purse.has(_tab * Flags.bread()), text = "외상으로 가져온 빵이 %s 개다." % Purse.words(_tab)})
	return out


func remember() -> Dictionary:
	return {met = _met, breads = _breads, tab = _tab, inn_day = _inn_day, missing = _missing, grudge = _grudge or _options == EXCUSES, settled = _settled, fire = _fire, told_wolf = _told_wolf, job = _job, worked = _worked}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	_breads = int(kept.get("breads", 0))
	_tab = int(kept.get("tab", 0))
	_inn_day = int(kept.get("inn_day", -1))
	_missing = int(kept.get("missing", 0))
	_grudge = kept.get("grudge", false)
	_settled = kept.get("settled", false)
	_fire = kept.get("fire", "")
	_told_wolf = int(kept.get("told_wolf", -1))
	_job = kept.get("job", false)
	_worked = int(kept.get("worked", -1))


## 선반의 빵 수가 바뀌었다
func count_missing(change: int) -> void:
	_missing += change


## 빵이 없어진 일을 이웃에게 털어놓을 만한가
func is_troubled() -> bool:
	return _grudge or _missing > 0


## 훔친 사람이 사실대로 말해 주었는가
func is_settled() -> bool:
	return _settled and not is_troubled()


## 가게에 들어가기 전에, 곁에 있는 손님에게 한마디 한다
func excuse_himself() -> void:
	if _distance < HELLO_DISTANCE and _is_together() and _is_floor_free():
		_say("errand")


func _is_urgent() -> bool:
	return _missing > 0


func _greeting() -> String:
	if is_inside():
		return "inside"
	return "wary" if _grudge else "late" if Day.is_late() else "morning" if _is_first_morning() else "again"


## 할 말이 있으면 한다. 밖에서는 가게에서 나온 사람에게, 안에서는 눈앞에서 빵을 집은 사람에게
func _remark() -> bool:
	var held: Bread = _player.held_bread()
	var alert := _alert()
	if alert == "hurt":   # 따지는 것보다 다친 사람이 먼저다
		_say("hurt")
		_feed()
		return true
	if alert:
		_say(alert)
		return true
	if _missing > 0:
		_missing = 0
		_in_talk = true
		var stolen := held != null and held.origin == "stolen"
		_say("redhanded" if stolen and is_inside() else "caught" if stolen else "crumbs", _offer.bind(EXCUSES))
		return true
	if held != null and held.origin == "baked" and held != _judged and not _job:
		_judged = held
		_say("baked_pale" if held.baked < Bread.PALE else "baked_burnt" if held.baked > Bread.BURNT else "baked_good")
		return true
	if _wolf.news() and _told_wolf != _wolf.last_night:
		_told_wolf = _wolf.last_night
		_say("wolf_" + _wolf.news())
		return true
	return false


## 다친 손님에게 빵을 쥐여 준다
func _feed() -> void:
	if _player.is_holding():
		return
	await get_tree().create_timer(2.6).timeout
	if not _player.is_holding():
		_player.hold_bread(Bread.new())


func _walked_away() -> void:
	if _options == EXCUSES:   # 대답하지 않고 가 버리면 모른다고 한 셈이다
		_grudge = true


## 할 일이 없으면 손을 닦거나 몸을 푼다
func _live(delta: float, busy: bool) -> void:
	if busy or partner != null or _body.is_moving() or _body.walk.is_going():
		_chore_wait = randf_range(7.0, 16.0)
		return
	_chore_wait -= delta
	if _chore_wait <= 0.0:
		_body.gesture(["wipe", "wipe", "loosen"].pick_random())


func _topics() -> Array:
	var options := []
	if _grudge:
		options.append(CONFESS)
	if _keeper().is_waiting_for_bread() and not _player.is_holding():
		options.append(["inn_bread", "여관 심부름으로 왔어요."])
	if _tab > 0 and Purse.has(_tab * Flags.bread()):
		options.append(["tab_paid", "외상값 갚을게요. (동전 %s 닢)" % Purse.words(_tab * Flags.bread())])
	options.append(["bread", "빵 냄새가 좋네요." if _breads == 0 else "빵 하나 주세요. (동전 %s 닢)" % Purse.words(Flags.bread())])
	if _job:
		options.push_front(["job_done", "빵 다 구웠어요."] if _oven().baked_loaves() >= WORK else ["job_wait", "몇 개나 구우면 되죠?"])
	elif _worked != Day.count and not _grudge and not Day.is_late():
		options.append(["job", "일손 필요하지 않으세요?"])
	options += TOPICS.slice(0, -1).filter(func(topic: Array) -> bool: return not _grudge or topic[0] != "life")
	return options.slice(0, MOST - 1) + [TOPICS[-1]]


func _oven() -> BakeryWork:
	return get_tree().get_first_node_in_group("bakery_work")


func _keeper() -> InnkeeperTalk:
	return get_tree().get_first_node_in_group("innkeeper")


func _offer_topics() -> void:
	super()
	if _grudge:
		_body.cheer = 0.0


func _answer(topic: String) -> void:
	match topic:
		"sorry", "confess":
			_grudge = false
			_settled = true
			Deeds.add("owned")
			_say(topic, _offer_topics)
		"deny":
			_grudge = true
			_settled = false
			Deeds.add("lied")
			_say("deny", _end_talk)
		"bye":
			_say("goodnight" if Day.is_late() else "bye", _end_talk)
		"bread":
			_sell_bread()
		"inn_bread":   # 값은 여관에서 이미 치렀다
			_hand_over("inn_again" if _inn_day == Day.count else "inn_bread")
			_inn_day = Day.count
		"job":
			_job = true
			_say("job", _offer_topics)
		"job_done":
			_pay_wages()
		"tab_paid":
			if Purse.pay(_tab * Flags.bread()):
				_tab = 0
			_say("tab_paid", _offer_topics)
		_:
			super(topic)


## 작업대에 올려 둔 빵을 보고 품삯을 준다
func _pay_wages() -> void:
	Bonds.add("baker", "work")
	var good := _oven().hand_in(WORK)
	_job = false
	_worked = Day.count
	_say("job_good" if good == WORK else "job_some" if good > 0 else "job_bad", _offer_topics)
	if good > 0:
		Purse.gain(good + int(good == WORK) + (2 if Life.has("bake", 3) else 0))
		get_tree().call_group("notebook", "learn", "bake")


func _sell_bread() -> void:
	if _grudge:
		_say("refuse", _offer_topics)
	elif _player.is_holding():
		_say("enough", _offer_topics)
	elif _breads == 0:
		_breads = 1
		_hand_over("bread")
	elif Purse.pay(Flags.bread()):
		_hand_over("sold")
	elif _tab < CREDIT:
		_tab += 1
		_hand_over("tab")
	else:
		_say("tab_full", _offer_topics)


func _hand_over(topic: String) -> void:
	_say(topic, _offer_topics)
	await get_tree().create_timer(1.3).timeout
	get_tree().call_group("bread_stand", "take_loaf")
	_player.hold_bread(Bread.new(), hear_taste)


## 건넨 빵을 손님이 다 먹었다
func hear_taste() -> void:
	if _body.looking and not _body.is_talking() and partner == null:
		_say("taste", _offer_topics if _in_talk else Callable())
