class_name RoadTalk
extends Object
## 길 위에서 만나는 세 사람과 하는 일: 그리젤다의 물건, 발레스카와 겨루기, 안젤름의 이야기 여섯. SettlerTalk가 부른다.
## 지난 일(어디까지 겨루었는지, 무엇을 들었는지)은 RoadCamps가 기억한다.

const TALES := 6
## 그날그날 바뀌는 그리젤다의 물건: [종류, 무엇, 개수, 값, 글]
const STOCK := [
	["arrows", "", 10, 5, "화살 열 대"], ["stuff", "leather", 3, 4, "가죽 조각 셋"], ["stuff", "scrap", 6, 4, "고철 여섯"], ["bag", "thyme", 3, 2, "향초 세 줄기"], ["stuff", "blue", 1, 16, "푸른 쇠 하나"],
	["bag", "root", 2, 2, "쓴 뿌리 둘"], ["home", "nighttapestry", 1, 0, ""], ["bag", "berry", 4, 1, "산딸기 한 줌"], ["home", "vase", 1, 0, ""], ["stuff", "scale", 2, 9, "돌비늘 둘"], ["home", "silverstand", 1, 0, ""],
]
const SHOWN := 4
## 장수가 사는 것. 도시까지 지고 가는 값을 빼고도 하겐보다 후하다
const MORE := 1.25
const BUYS := ["fang", "charm", "scale", "hide", "boarhide", "wolfpelt", "ibexhorn", "pelt", "antler", "claw", "bristle", "toadskin", "glasswing", "silk", "bearskin", "livewood", "bladefeather", "griffinfeather", "giantbone", "crocskin", "crabshell", "serpentscale", "drake", "talon"]


static func topics(who: String) -> Array:
	match who:
		"griselda":
			var out := [["shop", "물건 좀 볼게요."]]
			if BUYS.any(func(item: String) -> bool: return Gear.count(item) > 0):
				out.append(["trophies", "주운 것도 사요?"])
			return out
		"valeska":
			return [["duel", "한번 겨뤄 볼래요?"]]
		"anselm":
			return [["tale", "이야기 하나 해 주세요."]]
	return []


static func answer(talk: SettlerTalk, topic: String) -> bool:
	match topic:
		"shop":
			if talk._who != "griselda":
				return false
			talk._say("shop", _show_stock.bind(talk))
		"trophies":
			if talk._who != "griselda":
				return false
			talk._say("trophies", _show_loot.bind(talk))
		"duel":
			_ask_duel(talk)
		"duel_yes":
			_duel(talk)
		"tale":
			_tell_tale(talk)
		_ when topic.begins_with("stock_"):
			_buy(talk, int(topic.trim_prefix("stock_")))
		_ when topic.begins_with("loot_"):
			_sell(talk, topic.trim_prefix("loot_"))
		_:
			return false
	return true


# ---------------------------------------------------------------- 그리젤다
static func today() -> Array:
	var out := []
	for i in SHOWN:
		out.append((Day.count * 3 + i * 2) % STOCK.size())
	return out


static func price_of(i: int) -> int:
	return Decor.KINDS[STOCK[i][1]].price if STOCK[i][0] == "home" else STOCK[i][3]


static func _show_stock(talk: SettlerTalk) -> void:
	var home: Home = talk.get_tree().get_first_node_in_group("home")
	var options := []
	for i: int in today():
		var one: Array = STOCK[i]
		if RoadCamps.here.has_bought(i) or one[0] == "home" and home.count(one[1]) >= Decor.KINDS[one[1]].most:
			continue
		options.append(["stock_%d" % i, "%s (동전 %s 닢)" % [Decor.name_of(one[1]) if one[0] == "home" else one[4], Purse.words(price_of(i))]])
	talk._offer(options + [["keep", "다음에 볼게요."]])


static func _buy(talk: SettlerTalk, i: int) -> void:
	var one: Array = STOCK[i]
	if not Purse.pay(price_of(i)):
		talk._say("broke", talk._offer_topics)
		return
	RoadCamps.here.note_bought(i)
	match one[0]:
		"arrows": Gear.add_arrows(one[2])
		"stuff": Gear.gain({one[1]: one[2]})
		"bag": Bag.put(one[1], one[2])
		"home":
			(talk.get_tree().get_first_node_in_group("home") as Home).receive(one[1])
			talk._tell("%s 지나가는 수레에 부쳤다. 아벤탈 여관의 내 방으로 온다." % Decor.with_object(one[1]))
	Bonds.add(talk._who, "trade")
	talk._say("sold", _show_stock.bind(talk))


static func worth(item: String) -> int:
	return maxi(floori(Gear.count(item) * Gear.STUFF[item][1] * MORE), 1)


static func _show_loot(talk: SettlerTalk) -> void:
	var options := []
	for item: String in BUYS:
		if Gear.count(item) > 0 and options.size() < 4:
			options.append(["loot_" + item, "%s %d (동전 %s 닢)" % [Gear.STUFF[item][0], Gear.count(item), Purse.words(worth(item))]])
	talk._offer(options + [["keep", "아니에요."]])


static func _sell(talk: SettlerTalk, item: String) -> void:
	var much := worth(item)
	if Gear.take(item, Gear.count(item)):
		Purse.gain(much)
	Bonds.add(talk._who, "trade")
	talk._say("trophies_done", talk._offer_topics)


# ---------------------------------------------------------------- 발레스카
static func _ask_duel(talk: SettlerTalk) -> void:
	var player: Node3D = talk._player
	if Day.night > 0.55:
		talk._say("late", talk._offer_topics)
	elif RoadCamps.here.dueled == Day.count:
		talk._say("duel_done", talk._offer_topics)
	elif Gear.worn.get("sword", "") == "":
		talk._say("duel_no_blade", talk._offer_topics)
	elif player.wounds.health < 0.6:
		talk._say("duel_hurt", talk._offer_topics)
	else:
		talk._say("duel_ask", talk._offer.bind([["duel_yes", "해 봐요."], ["keep", "오늘은 말고요."]]))


static func _duel(talk: SettlerTalk) -> void:
	RoadCamps.here.dueled = Day.count
	talk._say("duel_start", func() -> void:
		talk._end_talk()
		var errand: SettlerErrand = talk.owner.get_node("Errand")
		if errand.fighter == null or Duel.now != null:
			return
		var duel := Duel.start(talk, errand.fighter, RoadCamps.here.wins)
		duel.over.connect(_after_duel.bind(talk)))


static func _after_duel(won: bool, talk: SettlerTalk) -> void:
	await talk.get_tree().create_timer(0.8).timeout
	if not is_instance_valid(talk) or talk._player == null:
		return
	var camps := RoadCamps.here
	if not won:
		Skill.practise(Handling.of(Gear.worn.sword).art, 3.0, null)
		talk._say("duel_lose")
		return
	var step := mini(camps.wins, 2)
	camps.wins += 1
	Bonds.add(talk._who, "work")
	talk._say("duel_win%d" % step)
	match step:
		0:
			Purse.gain(10)
		1:
			Gear.owned[Gear.worn.sword].wear = 0.0
			Gear.changed.emit()
			talk._tell("발레스카가 내 칼날을 새것처럼 세워 주었다.")
		2:
			if camps.wins == 3:
				Deeds.add("duel_won")
				Gear.gain({"blue": 4})
			else:
				Purse.gain(12)


# ---------------------------------------------------------------- 안젤름
static func _tell_tale(talk: SettlerTalk) -> void:
	var camps := RoadCamps.here
	if Day.night < 0.3:
		talk._say("tale_day", talk._offer_topics)
	elif camps.told == Day.count:
		talk._say("tale_tired", talk._offer_topics)
	elif camps.tales >= TALES:
		talk._say("tale_all", talk._offer_topics)
	else:
		var which := camps.tales
		camps.told = Day.count
		talk._say("tale%d" % which, func() -> void:
			camps.tales = which + 1
			camps.changed.emit()
			Bonds.add(talk._who, "work")
			talk._tell("안젤름의 이야기를 들었다. (%d/%d) 수첩에 적어 두었다." % [camps.tales, TALES])
			if camps.tales == TALES:
				Deeds.add("tales")
			talk._offer_topics())
