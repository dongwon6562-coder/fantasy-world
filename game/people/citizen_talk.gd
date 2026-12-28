class_name CitizenTalk
extends ResidentTalk
## 큰 도시에 사는 이름 있는 사람의 말과 장사. 로자는 맥주와 저녁과 하룻밤 방을, 암브로스는 약과 약초를, 밀라는 초를 판다.
## 에곤은 주사위 놀이를 하고, 밀라는 초 상자를 전하는 심부름을 맡긴다. 제 가게에 있을 때만 장사한다.

const ALE := 2
const MEAL := 3
const ROOM := 4                  ## 위층에서 하룻밤
const CURE := 3
const ROOT := 1                  ## 쓴 뿌리 하나의 값
const BET := 1
const GAMES := 6                 ## 하루에 주사위를 던지는 판
const ERRAND := 3                ## 초 상자를 받은 사람이 주는 심부름값
const STEW := ["onion", "carrot", "turnip", "thyme"]
const WAXES := ["waxes", "lantern", "redcandle"]
## 약방에서 사는 것. 마을의 베르타보다 조금 후하다
const HERBS := {"flyagaric": 2.0, "chanterelle": 2.0, "bolete": 1.0, "berry": 0.5, "root": 0.5}
const NOT_TODAY := ["keep", "다음에 할게요."]

var box := ""                    ## 밀라가 맡긴 초 상자를 받을 사람. 맡지 않았으면 비어 있다
var _carried := -1               # 상자를 전한 날
var _praise := false             # 전해 준 일을 아직 고맙다고 하지 못했다
var _games := 0
var _played := -1
var _slept := -1                 # 위층에서 자고 일어난 날
var _heard_mila := false         # 밀라에게서 오스카 이야기를 들었다


func remember() -> Dictionary:
	var kept := super()
	kept.merge({box = box, carried = _carried, praise = _praise, games = _games, played = _played, slept = _slept, heard_mila = _heard_mila})
	return kept


func recall(kept: Dictionary) -> void:
	super(kept)
	box = kept.get("box", "")
	_carried = int(kept.get("carried", -1))
	_praise = kept.get("praise", false)
	_games = int(kept.get("games", 0))
	_played = int(kept.get("played", -1))
	_slept = int(kept.get("slept", -1))
	_heard_mila = kept.get("heard_mila", false)


static func one(who: String) -> CitizenTalk:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group(who) as CitizenTalk


## 쫓기는 사람과는 장사도 이야기도 하지 않는다
func _wants_prompt() -> bool:
	return super() and not City.here.law.wanted


## 도시 사람은 숲 너머 마을에서 온 늑대를 모른다
func hear_howl() -> void:
	pass


func _is_at_work() -> bool:
	return "shop_" + String(Resident.spec(_who).home.house) == Place.of(owner.global_position)


func _greeting() -> String:
	if _who == "rosa" and _slept == Day.count:
		_slept = -1
		return "room_up"
	if _who == "mila" and _praise:
		_praise = false
		return "work_done"
	return super()


func _topics() -> Array:
	var now := []
	if one("mila") != null and one("mila").box == _who:
		now.append(["candle_got", "밀라가 보낸 초 상자예요."])
	match _who:
		"rosa" when _is_at_work():
			now.append(["ale", "맥주 한 잔 주세요. (동전 %s 닢)" % Purse.words(ALE)])
			now.append(["meal", "따뜻한 저녁 한 그릇 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
			now.append(["room", "하룻밤 묵을 방 있어요? (동전 %s 닢)" % Purse.words(ROOM)])
		"ambros" when _is_at_work():
			if _player.wounds.health < 0.97:
				now.append(["treat", "상처 좀 봐 주세요. (동전 %s 닢)" % Purse.words(CURE)])
			now.append(["bought", "숲에서 딴 것을 팔게요."])
			if Bag.count("root") < Bag.ROOM:
				now.append(["root_sold", "쓴 뿌리 하나 주세요. (동전 %s 닢)" % Purse.words(ROOT)])
		"mila" when _is_at_work():
			now.append(["shop", "초를 보여 주세요."])
			if box or _carried != Day.count:
				now.append(["work", "도울 일 없어요?" if box == "" else "상자를 누구에게 가져가면 돼요?"])
		"egon" when owner.get_node("Errand").is_at_post():
			now.append(["dice", "주사위 한 판 해요. (한 닢 내기)"])
		"oskar" when one("mila")._heard_mila:
			now.append(["mila_said", "밀라가 다 아는 눈치던데요."])
	return now + topics


func _answer(topic: String) -> void:
	match topic:
		"ale":
			if _player.is_holding():
				_tell("손에 든 것부터 내려놓아야겠다.")
				_offer_topics()
			elif Purse.pay(ALE):
				_player.hold_bread(Ale.new())
				_trade("ale_more" if _player.merry > 1.5 else "ale")
			else:
				_say("broke", _offer_topics)
		"meal":
			if _player.is_holding():
				_tell("손에 든 것부터 내려놓아야겠다.")
				_offer_topics()
			elif _player.hunger.full > 0.94:
				_say("full", _offer_topics)
			elif Purse.pay(MEAL):
				_player.hold_bread(Soup.new(STEW))
				_trade("meal")
			else:
				_say("broke", _offer_topics)
		"room":
			if Day.PARTS[Day.part][0] in ["morning", "day"]:
				_say("room_early", _offer_topics)
			elif Purse.pay(ROOM):
				Bonds.add(_who, "trade")
				_say("room", _go_up)
			else:
				_say("broke", _offer_topics)
		"treat":
			if not Purse.has(CURE):
				_say("broke", _offer_topics)
			else:
				Purse.pay(CURE)
				_player.wounds.heal(1.0)
				_trade("treat")
		"bought":
			_offer_sale(HERBS, "bought_none")
		"root_sold":
			if Purse.pay(ROOT):
				Bag.put("root")
				_trade("root_sold")
			else:
				_say("broke", _offer_topics)
		"shop":
			_say("shop", _show_waxes)
		"work":
			_lend_hand()
		"candle_got":
			one("mila").delivered()
			_say("candle_got", _pay_errand)
		"dice":
			_play()
		_ when topic.begins_with("sell_"):
			var item := topic.trim_prefix("sell_")
			_sell(item, HERBS[item], "bought_red" if item == "flyagaric" else "bought")
		_ when topic.begins_with("wax_"):
			_sell_wax(topic.trim_prefix("wax_"))
		_:
			if _who == "mila" and topic == "oskar":
				_heard_mila = true
			super(topic)


func _trade(words: String) -> void:
	Bonds.add(_who, "trade")
	_say(words, _offer_topics)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


# ---------------------------------------------------------------- 위층의 방
## 위층에서 자고 아침에 내려온다
func _go_up() -> void:
	_end_talk()
	var hurt: bool = _player.wounds.health < 0.95
	Village.black_out("위층 끝 방에서 잠들었다. 시장 종소리에 눈을 떴다." + (" 상처가 아물었다." if hurt else ""), func() -> void:
		Happenings.sleep_through()
		Day.skip_to("morning", Room.MORNING)
		Weather.sleep_through()
		get_tree().call_group("errands", "start_day")
		_player.wounds.heal(1.0)
		_player.hunger.sleep()
		_slept = Day.count
		_greeted = false
		_player.release(CityRooms.at("tv", -2.3, 7.3), CityRooms.at("tv", -2.3, 4.0)))


# ---------------------------------------------------------------- 초 가게
func _show_waxes() -> void:
	var home: Home = get_tree().get_first_node_in_group("home")
	var options := []
	for what: String in WAXES:
		if home.count(what) < Decor.KINDS[what].most:
			options.append(["wax_" + what, "%s 사기 (동전 %s 닢)" % [Decor.name_of(what), Purse.words(Decor.KINDS[what].price)]])
	_offer(options + [NOT_TODAY])


func _sell_wax(what: String) -> void:
	if not Purse.pay(Decor.KINDS[what].price):
		_say("broke", _offer_topics)
		return
	(get_tree().get_first_node_in_group("home") as Home).receive(what)
	_tell("%s 짐꾼에게 맡겼다. 여관의 내 방으로 온다." % Decor.with_object(what))
	Bonds.add(_who, "trade")
	_say("sold", _show_waxes)


## 초 상자를 하루에 한 번, 로자와 암브로스에게 번갈아 보낸다
func _lend_hand() -> void:
	if box:
		_tell("초 상자는 %s에게 가져다주면 된다." % PersonHarm.name_of(box))
		_say("work_wait", _offer_topics)
		return
	if _carried == Day.count:
		_say("work_enough", _offer_topics)
		return
	var all := ["rosa", "ambros"].filter(func(who: String) -> bool: return Village.is_well(who))
	if all.is_empty():
		_say("work_enough", _offer_topics)
		return
	box = all[Day.count % all.size()]
	_say("work", _offer_topics)
	_tell("초 상자를 받아 들었다. %s에게 가져다주자." % ("주점의 로자" if box == "rosa" else "약방의 암브로스"))


func delivered() -> void:
	box = ""
	_carried = Day.count
	_praise = true
	Bonds.add(_who, "work")


func _pay_errand() -> void:
	Purse.gain(ERRAND)
	Bonds.add(_who, "trade")
	_offer_topics()


# ---------------------------------------------------------------- 주사위
func _play() -> void:
	if _played != Day.count:
		_played = Day.count
		_games = 0
	if _games >= GAMES:
		_say("dice_enough", _offer_topics)
	elif not Purse.has(BET):
		_say("dice_broke", _offer_topics)
	elif _games == 0:
		_say("dice", _throw)
	else:
		_throw()


## 둘씩 던져 눈의 합을 견준다
func _throw() -> void:
	_games += 1
	var rolled := []
	for i in 4:
		rolled.append(randi_range(1, 6))
	var table := CityRooms.at("tv", -4.05, 1.88, 0.545)
	var dice := DiceThrow.new()
	City.here.rooms.add_child(dice)
	dice.global_position = table
	dice.throw(rolled, _player.global_position, owner.global_position)
	await dice.settled
	if not is_inside_tree() or not _in_talk:
		return
	var mine: int = rolled[0] + rolled[1]
	var his: int = rolled[2] + rolled[3]
	_tell("내 눈은 %d, 에곤의 눈은 %d." % [mine, his])
	if mine > his:
		Purse.gain(BET)
	elif mine < his:
		Purse.pay(BET)
	_say("dice_win" if mine > his else "dice_lose" if mine < his else "dice_even", _offer.bind([["dice", "한 판 더 해요. (한 닢 내기)"], ["keep", "그만할게요."]]))
