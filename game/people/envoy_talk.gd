class_name EnvoyTalk
extends CourtTalk
## 말하는 고블린 셋과 기사 베른하르트의 말. 이야기가 어디까지 왔는지와 내가 한 일에 따라 첫마디와 고를 말이 달라진다.
## 펠카는 약초를 팔고, 도르그는 무뎌진 것을 갈아 준다.

const MANY := 6                  ## 고블린을 이만큼 벤 손에서는 피 냄새가 난다
const SALVE := 2
const HERBS := {"thyme": ["백리향 두 줌", 2, 1], "chanterelle": ["꾀꼬리버섯 두 송이", 2, 3]}      ## [이름, 개수, 값]

var _mended := -1


func remember() -> Dictionary:
	var kept := super()
	kept["mended"] = _mended
	return kept


func recall(kept: Dictionary) -> void:
	super(kept)
	_mended = int(kept.get("mended", -1))


func _is_goblin() -> bool:
	return _who != "bernhard"


## 칼을 빼면 멀리서도 안다
func see_blade() -> void:
	if owner.visible and _is_goblin() and _distance < EnvoyErrand.SCARE and not harm.is_out():
		(owner.get_node("Errand") as EnvoyErrand).hide_from_blade()


func _reckon() -> bool:
	if harm.grudge or Village.is_shunned_by(_who):
		return _super_reckon()
	return false


func _super_reckon() -> bool:
	if _greeted:
		return false
	if Village.is_shunned_by(_who):
		_say("harm_fear")
	else:
		_in_talk = true
		_say("harm_victim", _offer.bind(RUEFUL))
	return true


func _wants_prompt() -> bool:
	return not is_instance_valid(Moot.here) and not (Envoys.is_siege() and is_instance_valid(get_tree().get_first_node_in_group("camp_raid"))) and _plain_prompt()


func _plain_prompt() -> bool:
	return _player != null and not _player.riding.is_on() and not _in_talk and not _is_fleeing() and _distance < TALK_DISTANCE and _is_together() and _player.is_facing(eyes()) and not get_tree().get_nodes_in_group("bag_menu").any(func(bag: CanvasLayer) -> bool: return bag.is_open())


func _first() -> String:
	return "hello"


func _say(topic: String, after := Callable(), only := -1) -> void:
	if topic == "goodnight":
		topic = "bye"
	if not _lines.has(topic):
		if after.is_valid():
			after.call()
		return
	super(topic, after, only)
	if topic == "hello" and _who == "izrik":
		Envoys.meet()
		var word := "many" if Envoys.blood() >= MANY else "few"
		for i in _lines[word].size():
			_queue.append(["%s_%d" % [word, i], _lines[word][i]])


## 말을 걸어올 때의 첫마디
func _hail() -> String:
	for word: String in _news():
		if _lines.has(word) and _once(word):
			return word
	if Envoys.stage == "done" and _is_goblin():
		var now: String = {"together": "together", "apart": "border"}.get(Envoys.end, "again")
		return now if fmod(Day.count, 2.0) < 1.0 and _lines.has(now) else "again"
	if _who == "bernhard" and Envoys.end == "away" and fmod(Day.count, 2.0) < 1.0:
		return "away"
	return "rain" if Weather.is_raining() and _lines.has("rain") else "again"


## 새로 할 말. 앞의 것부터 한다
func _news() -> Array:
	var out := []
	if Envoys.night == "joined":
		out.append("betrayed" if _is_goblin() else "joined")
	elif Envoys.night in ["saved", "alone"]:
		out.append(Envoys.night if _is_goblin() else "beaten")
	if Envoys.stage == "moot":
		out.append("moot")
	if Envoys.stage == "done":
		out.append({"together": "together", "apart": "border", "away": "away"}[Envoys.end])
	if Envoys.stage == "fire":
		out.append("rick")
		if Envoys.on == Day.count and Day.part in [0, 1]:
			out.append("tonight")
	return out


func _remark() -> bool:
	var alert := _alert()
	if alert and _lines.has(alert):
		_say(alert)
		return true
	if _spell == null:
		_spell = _player.find_child("LightSpell", true, false)
	if not _saw_light and _spell.lit:
		_saw_light = true
		_say("light")
		return true
	return false


func _alert() -> String:
	var word := super()
	return "" if word == "fire" else word


func _topics() -> Array:
	if _who == "bernhard":
		return _knight_topics()
	if Envoys.night == "joined":
		return [topics[-1]]
	var now := []
	match _who:
		"izrik":
			if Envoys.stage == "fire":
				if "knot" in Envoys.clues:
					now.append(["knot", "불탄 자리에서 이 매듭을 주웠어요."])
				now.append(["rick", "밀밭 마을의 짚가리가 탔어요."])
				if Envoys.on == Day.count:
					now.append(["tonight", "오늘 밤은 괜찮을까요?"])
			elif Envoys.stage == "moot":
				now.append(["moot", "마을에서 모임이 열린대요."])
			elif Envoys.stage == "done":
				now.append(["general", "장군이라는 자는 누구예요?"])
		"pelka":
			if _sells():
				now.append(["shop", "약초를 보여 줘."])
			if Envoys.stage == "fire":
				now.append(["rick", "짚가리에 불이 났대."])
			var viola := Landmarks.talk_of("viola", get_tree())
			if Envoys.sheep == "" and viola != null and viola.has_met():
				now.append(["sheep", "언덕에서 양 한 마리가 없어졌다던데."])
			elif Envoys.sheep == "paid":
				now.append(["sheep_ok", "비올라가 그러는데, 안 모자랐대."])
		"dorg":
			if _mends():
				now.append(["mend", "무뎌진 걸 갈아 줄 수 있어?%s" % (" (들고 있는 것을 준다)" if _player and _player.is_holding() else "")])
	return _fit(now)


## 고를 말이 많으면 아직 묻지 않은 것을 먼저 내민다
func _fit(now: Array) -> Array:
	var rest := topics.slice(0, topics.size() - 1)
	var fresh := rest.filter(func(one: Array) -> bool: return not _told.has("ask " + one[0]))
	var heard := rest.filter(func(one: Array) -> bool: return _told.has("ask " + one[0]))
	return (now + fresh + heard).slice(0, CROWD - 1) + [topics[-1]]


func _sells() -> bool:
	return Envoys.is_so("village") or Envoys.is_fair() or Envoys.night == "saved"


func _mends() -> bool:
	return _sells() and _mended != Day.count


func _knight_topics() -> Array:
	var now := []
	match Envoys.stage:
		"fire", "siege":
			if Envoys.pledged and Day.part in [1, 2]:
				return [["cross", "함께 건널게요."], ["bye", "안 되겠어요. 돌아갈게요."]]
			if Envoys.has_proof() and not Envoys.proved:
				now.append(["proof", "이 불은 저 고블린들이 낸 게 아니에요."])
			if not Envoys.proved and not Envoys.pledged and Envoys.stage == "fire":
				now.append(["join", "내쫓는 걸 도울게요."])
		"moot":
			now.append(["moot", "모임에서 뭐라고 하실 거예요?"])
		"done":
			return [["away_road", "마을 사람들은 뭐라고 해요?"], ["oath", "서약은 어떻게 해요?"], topics[-1]]
	return now + topics.filter(func(one: Array) -> bool: return one[0] != "straw" or Envoys.stage == "fire" and not Envoys.proved)


func _answer(topic: String) -> void:
	_told["ask " + topic] = Day.count
	match topic:
		"rick", "straw", "knot":
			Envoys.learn()
			_say(topic, _offer_topics)
		"proof":
			Envoys.prove()
			_say("proof", _offer_topics)
		"join":
			Envoys.pledge()
			_say("join", _end_talk)
		"cross":
			_say("cross", func() -> void:
				_end_talk()
				Village.black_out("횃불을 들고 다리를 건넜다. 아무도 칼을 휘두르지 않았다. 천막이 무너지는 소리와, 아기 우는 소리가 났다.", Envoys.drive_out))
		"sheep":
			Envoys.sheep = "ask"
			Envoys.changed.emit()
			_say("sheep", _offer_topics)
		"sheep_ok":
			Envoys.sheep = "done"
			Envoys.changed.emit()
			Deeds.add("env_sheep")
			Bonds.shift("pelka", 3.0)
			_say("sheep_ok", _offer_topics)
		"shop":
			_say("shop", _show_herbs)
		"buy_salve":
			if not Purse.pay(SALVE):
				_say("broke", _offer_topics)
				return
			_player.wounds.heal(1.0)
			_say("sold", _offer_topics)
		_ when topic.begins_with("buy_"):
			var one: Array = HERBS[topic.trim_prefix("buy_")]
			if not Purse.pay(one[2]):
				_say("broke", _offer_topics)
				return
			Bag.put(topic.trim_prefix("buy_"), one[1])
			_say("sold", _show_herbs)
		"mend":
			if Gear.mending() == 0:
				_say("mend_none", _offer_topics)
			elif not _player.is_holding():
				_say("mend", _offer_topics)
			else:
				_player.release_bread().queue_free()
				_mended = Day.count
				Gear.mend()
				_body.gesture("nod")
				_say("mended", _offer_topics)
		"bye":
			_say("bye", _end_talk)
		_:
			_say(topic, _offer_topics)


func _show_herbs() -> void:
	var options := []
	if _player.wounds.health < 0.97:
		options.append(["buy_salve", "상처에 바르는 쓴 약 (동전 %s 닢)" % Purse.words(SALVE)])
	for item: String in HERBS:
		options.append(["buy_" + item, "%s (동전 %s 닢)" % [HERBS[item][0], Purse.words(HERBS[item][2])]])
	_offer(options + [["keep", "구경만 할게."]])
