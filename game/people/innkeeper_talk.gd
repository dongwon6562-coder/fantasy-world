class_name InnkeeperTalk
extends PersonTalk
## 여관 주인의 말. 방값을 받고, 늑대를 쫓아 달라고 부탁하고, 돈이 없으면 일을 시킨다.

const NIGHT := 3                 ## 하룻밤 방값
const LIMIT := 3                 ## 이만큼의 밤이 밀리면 방문을 잠근다
const REWARD := 10               ## 부탁을 듣고 처음 늑대를 쫓았을 때
const THANKS := 5                ## 그 뒤에 쫓을 때마다, 또는 부탁 없이 쫓았을 때
const MOST := 5                  ## 한 번에 보여 주는 선택지
const BYE := ["bye", "가 볼게요."]
const MOODS := {
	"hello_0": ["greet", 0.3], "again_0": ["greet", 0.35], "morning_0": ["greet", 0.4], "late_0": ["explain", 0.0], "close_0": ["laugh", 0.5],
	"bye_0": ["nod", 0.3], "goodnight_0": ["nod", 0.3], "room_0": ["point", 0.2], "room_1": ["explain", 0.4], "coin_0": ["explain", 0.1], "far_0": ["nod", 0.3],
	"life_0": ["explain", 0.1], "life_1": ["explain", -0.1], "one_more_0": ["point", 0.0], "quest_0": ["explain", -0.25], "quest_1": ["explain", 0.0], "accept_0": ["nod", 0.4], "refuse_0": ["nod", 0.1],
	"wolf_won_0": ["offer", 1.0], "wolf_unasked_0": ["offer", 0.6], "wolf_again_0": ["offer", 0.7], "wolf_left_0": ["explain", -0.1],
	"due_0": ["explain", 0.0], "paid_0": ["nod", 0.8], "credit_0": ["explain", -0.2], "locked_0": ["explain", -0.4], "unlocked_0": ["nod", 0.4],
	"work_0": ["point", 0.3], "work_wait_0": ["explain", 0.0], "work_done_0": ["nod", 0.8], "work_bitten_0": ["laugh", 0.6], "work_burnt_0": ["explain", -0.3], "work_enough_0": ["nod", 0.1],
	"hearth_0": ["point", 0.1], "taste_good_0": ["nod", 0.9], "taste_plain_0": ["nod", 0.2], "taste_bad_0": ["explain", -0.4], "load_good_0": ["nod", 0.7], "load_bad_0": ["explain", -0.1],
	"cozy_0": ["nod", 0.6], "cozy_1": ["laugh", 0.7],
	"shelter_0": ["point", -0.3], "fire_0": ["startle", 0.0], "fire_close_0": ["startle", -0.4], "hurt_0": ["point", -0.3],
	"wind_0": ["startle", -0.1], "ruin_0": ["explain", 0.3], "house_0": ["greet", 0.8], "rain_0": ["explain", 0.2], "friend_0": ["greet", 0.9], "gift_0": ["laugh", 0.9], "story_0": ["explain", 0.35], "story_1": ["explain", 0.35], "fish_0": ["laugh", 0.8], "fish_none_0": ["explain", 0.4], "meat_0": ["laugh", 0.8], "eve_wood_0": ["nod", 0.6], "eve_order_0": ["nod", 0.5],
	"tav_ale_0": ["offer", 0.5], "tav_more_0": ["offer", 0.3], "tav_round_0": ["laugh", 0.9], "tav_broke_0": ["nod", 0.1], "tav_cheer_0": ["nod", 0.6], "tav_laugh_0": ["laugh", 0.9],
}

const TROUT := 3.0               ## 송어 한 마리의 값
const VENISON := 3.0             ## 사슴고기 한 덩이의 값

var owed := 0                    ## 밀린 밤의 수. 음수면 미리 치른 밤이다
var quest := ""                  ## 늑대를 쫓아 달라는 부탁: "" 아직, "accepted", "refused", "done" 한 번 해냈다
var _errand := ""                # 빵 심부름: "" 없음, "out" 다녀오는 중
var _worked := -1                # 심부름을 마지막으로 끝낸 날
var _asked := -1                 # 방값 이야기를 한 날
var _paid := -1                  # 늑대 값을 치른 밤
var _told := {}                  # 이미 들려준 이야기
var _inn: Inn


func remember() -> Dictionary:
	return {met = _met, owed = owed, quest = quest, errand = _errand, worked = _worked, asked = _asked, paid = _paid, told = _told, fire = _fire}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	owed = int(kept.get("owed", 0))
	quest = kept.get("quest", "")
	_errand = kept.get("errand", "")
	_worked = int(kept.get("worked", -1))
	_asked = int(kept.get("asked", -1))
	_paid = int(kept.get("paid", -1))
	_told = kept.get("told", {})
	_fire = kept.get("fire", "")
	_lock.call_deferred()


## 플레이어가 방에서 하룻밤을 잤다
func count_night() -> void:
	owed += 1
	_lock()


## 빵집에 심부름을 보내고 기다리는 중인가
func is_waiting_for_bread() -> bool:
	return _errand == "out"


## 수첩에 적을 약속
func promises() -> Array:
	var out := []
	if quest == "accepted":
		var wolf: Wolf = get_tree().get_first_node_in_group("wolf")
		var won := wolf != null and wolf.news() != ""
		out.append({key = "wolf_quest", title = "늑대를 쫓아 달라는 부탁", from = "여관 주인 브루노", goal = "who innkeeper" if won else "place gate", ready = won,
			text = "늑대를 쫓아냈다. 브루노에게 알려 주자." if won else "밤이면 늑대가 마을 문 쪽에서 내려온다. 불이나 칼로 겁을 주면 달아난다. 죽일 필요는 없다."})
	if _errand == "out":
		out.append({key = "inn_bread", title = "여관에 빵 가져다주기", from = "여관 주인 브루노", goal = "place bakery" if not _has_bread() else "who innkeeper", ready = _has_bread(),
			text = "빵을 들고 있다. 브루노에게 가져다주자." if _has_bread() else "오토의 빵집에서 빵을 하나 가져다주면 방값에서 빼 준다고 했다."})
	if owed > 0:
		out.append({key = "inn_debt", title = "밀린 방값 %s 밤" % Purse.words(owed), from = "여관 주인 브루노", goal = "who innkeeper", ready = Purse.has(NIGHT * owed),
			text = "하룻밤에 동전 %s 닢이다. 더 밀리면 방문을 잠근다고 했다." % Purse.words(NIGHT)})
	return out


## 플레이어가 화덕 앞에 섰다. 처음 한 번은 한마디 한다
func see_cooking() -> void:
	if not _told.has("hearth") and remark_on("hearth"):
		_told["hearth"] = true


func _lock() -> void:
	if _inn == null:
		_inn = get_tree().get_first_node_in_group("inn")
	_inn.room_door.locked = "방문이 잠겨 있다. 밀린 방값부터 갚아야 한다." if owed >= LIMIT else ""


func _greeting() -> String:
	return "late" if Day.is_late() else "morning" if _is_first_morning() else "again"


func _remark() -> bool:
	var alert := _alert()
	if alert:
		_say(alert)
		return true
	if _wolf.is_here():
		return false
	if _wolf.last_night > _paid:
		var won := _wolf.ending == "won"
		_paid = _wolf.last_night
		if won:
			_reward()
			return true
		if quest == "accepted" and _wolf.news():
			_say("wolf_left")
			return true
	if owed > 0 and _asked != Day.count and _met:
		_asked = Day.count
		_in_talk = true
		_say("locked" if owed >= LIMIT else "due", _offer_debt)
		return true
	return false


func _reward() -> void:
	Bonds.add("innkeeper", "work")
	match quest:
		"accepted":
			quest = "done"
			_say("wolf_won")
			_give(REWARD, 3.4)
		"done":
			_say("wolf_again")
			_give(THANKS, 1.6)
		_:
			_say("wolf_unasked")
			_give(THANKS, 3.6)


## 말하다가 돈을 건넨다. 말을 건너뛰거나 저장해도 잃어버리지 않게 셈은 바로 한다
func _give(amount: int, wait: float) -> void:
	Purse.coins += amount
	await get_tree().create_timer(wait).timeout
	Purse.coins -= amount
	Purse.gain(amount)


func _offer_debt() -> void:
	var options := []
	if Purse.has(NIGHT):
		options.append(_payment())
	if owed < LIMIT:
		options.append(["credit", "지금은 돈이 없어요." if options.is_empty() else "나중에 낼게요."])
	if _errand == "" and _worked != Day.count:
		options.append(["work", "일로 갚으면 안 될까요?"])
	options.append(BYE)
	_offer(options)


## 가진 돈으로 치를 수 있는 만큼의 밤
func _nights() -> int:
	@warning_ignore("integer_division")
	return mini(owed, Purse.coins / NIGHT)


func _payment() -> Array:
	return ["pay", "방값 낼게요. (동전 %s 닢)" % Purse.words(_nights() * NIGHT)]


func _topics() -> Array:
	var options := []
	if _player.held_food() is Soup:
		options.append(["taste", "수프 한 입 드셔 보실래요?"])
	if _errand == "out":
		options.append(["bring", "빵 받아 왔어요."] if _has_bread() else ["work_wait", "무슨 심부름이었죠?"])
	if owed > 0 and Purse.has(NIGHT):
		options.append(_payment())
	if not _told.has("room"):
		options.append(["room", "방이 있나요?"])
	elif not _told.has("coin"):
		options.append(["coin", "이 돈도 받으세요? (오백 원짜리)"])
	if quest == "refused":
		options.append(["accept", "늑대, 제가 쫓아 볼게요."])
	elif quest == "":
		options.append(["quest", "요즘 손님이 없네요."])
	if not _told.has("cozy") and _told.has("room") and get_tree().get_first_node_in_group("home").charm() >= 4:
		options.append(["cozy", "방을 좀 꾸며 봤어요."])
	if _errand == "":
		options.append(["work", "시키실 일 없어요?"])
	if Bag.count("trout") > 0:
		options.push_front(["fish", "송어 사실래요? (한 마리에 동전 세 닢)"])
	elif not _told.has("fish") and Bag.count("venison") == 0:
		options.append(["fish_none", "손님상에 뭐가 필요하세요?"])
	if Bag.count("venison") > 0:
		options.push_front(["meat", "사슴고기 사실래요? (한 덩이에 동전 세 닢)"])
	var tavern := _inn_tavern()
	if tavern.is_open():
		if tavern.treated != Day.count and Purse.has(tavern.round_price()):
			options.push_front(["tav_round", "모두에게 한 잔씩 돌릴게요. (동전 %s 닢)" % Purse.words(tavern.round_price())])
		if not _player.is_holding():
			options.push_front(["tav_ale", "맥주 한 잔 주세요. (동전 %s 닢)" % Purse.words(Tavern.PRICE)])
	options.append(["life", "여관은 오래 하셨어요?"])
	return options.slice(0, MOST - 1) + [BYE]


func _inn_tavern() -> Tavern:
	return get_tree().get_first_node_in_group("tavern")


func _has_bread() -> bool:
	var held: Bread = _player.held_bread()
	return held != null and held.is_food()


func _answer(topic: String) -> void:
	match topic:
		"bye":
			if quest == "" and not _wolf.is_here():   # 보내기 전에 부탁을 꺼낸다
				_say("one_more", _ask_quest)
			else:
				_say("goodnight" if Day.is_late() else "bye", _end_talk)
		"quest":
			_ask_quest()
		"accept", "refuse":
			quest = "accepted" if topic == "accept" else "refused"
			_say(topic, _offer_topics)
		"coin":
			_told["coin"] = true
			_say("coin", _offer.bind([["far", "아주 먼 곳에서요."], ["far", "말해도 못 믿으실 거예요."]]))
		"room":
			_told["room"] = true
			_say("room", _offer_topics)
		"cozy":
			_told["cozy"] = true
			_say("cozy", _offer_topics)
		"fish":
			_told["fish"] = true
			_sell("trout", TROUT, "fish")
		"meat":
			_sell("venison", VENISON, "meat")
		"fish_none":
			_told["fish"] = true
			_say("fish_none", _offer_topics)
		"pay":
			var was_locked := owed >= LIMIT
			var nights := _nights()
			if Purse.pay(nights * NIGHT):
				owed -= nights
				_lock()
			_say("unlocked" if was_locked else "paid", _offer_topics)
		"tav_ale":
			if Purse.pay(Tavern.PRICE):
				_player.hold_bread(Ale.new())
				_say("tav_more" if _player.merry > 1.5 else "tav_ale", _offer_topics)
			else:
				_say("tav_broke", _offer_topics)
		"tav_round":
			if Purse.pay(_inn_tavern().round_price()):
				_inn_tavern().treat()
				_say("tav_round", _end_talk)
			else:
				_say("tav_broke", _offer_topics)
		"credit":
			_say("credit", _offer_topics)
		"work":
			if _worked == Day.count:
				_say("work_enough", _offer_topics)
			else:
				_errand = "out"
				_say("work", _offer_topics)
		"bring":
			_take_bread()
		"taste":
			_taste_soup()
		_:
			super(topic)


## 한 모금 맛보고 솔직하게 말한다
func _taste_soup() -> void:
	var soup := _player.held_food() as Soup
	if soup == null:
		_offer_topics()
		return
	var good: float = soup.dish.good
	soup.eaten += 1
	if soup.eaten >= soup.bites():
		_player.release_bread().queue_free()
	_say("taste_good" if good >= Recipe.TASTY else "taste_plain" if good > 0.32 else "taste_bad", _offer_topics)


func _ask_quest() -> void:
	_say("quest", _offer.bind([["accept", "해 볼게요."], ["refuse", "저는 못 하겠어요."]]))


## 누구에게서 어떻게 났든 먹을 만한 빵이면 받는다
func _take_bread() -> void:
	if not _has_bread():
		_say("work_wait", _offer_topics)
		return
	var held: Bread = _player.held_bread()
	if held.baked > Bread.BURNT:
		_say("work_burnt", _offer_topics)
		return
	var bitten := held.eaten > 0
	_player.release_bread().queue_free()
	_errand = ""
	_worked = Day.count
	owed -= 1
	_lock()
	_say("work_bitten" if bitten else "work_done", _offer_topics)
