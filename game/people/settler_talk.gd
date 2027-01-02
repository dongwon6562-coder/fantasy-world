class_name SettlerTalk
extends ResidentTalk
## 넓은 땅에 사는 이름 있는 사람의 말과 일. 도로테아는 맥주와 저녁과 방을, 마르코는 벨마레의 물건을 팔고, 하인리히는 송어를 산다.
## 빈첸츠와 구스타프는 짐수레에 태워 주고, 에밀은 편지를 맡긴다. 밀 백 자루의 갈림길(Settlers)도 여기서 고른다.

const ALE := 2
const ROOM := 3
const STEW := ["carrot", "onion", "turnip", "thyme"]
const GOODS := ["redrug", "blanket_red", "silverstand", "bluetea"]      ## 마르코가 파는 것
const CATCH := {"trout": 3.0}
const BUYS := {"charm": 4.0, "fang": 3.0, "scale": 6.0}                  ## 마르코가 사 가는 진기한 것
const APPLE := 1
const LETTER := 6
## 짐수레가 가는 곳: [이름, 자리, 보는 곳, 값]
const RIDES := {
	"kornau": ["밀밭 마을", Vector2(846, -299), Vector2(872, -300), 3], "inn": ["길가 여관", Vector2(1474, -209), Vector2(1482, -221), 3],
	"lake": ["호숫가 마을", Vector2(783, 646), Vector2(810, 640), 4], "vine": ["포도 언덕 마을", Vector2(1527, 711), Vector2(1510, 722), 4],
	"mine": ["광산 마을", Vector2(474, -1140), Vector2(455, -1165), 5], "alp": ["구름 목장", Vector2(1640, -1140), Vector2(1660, -1170), 5],
	"gate": ["동쪽 관문", Vector2(2041, -283), Vector2(2068, -284), 3], "city": ["아우렌부르크 성문 앞", Vector2(96, -152), Vector2(60, -152), 5],
}
const MEAL := 3                  ## 그물 주막의 송어 수프
const CATCH_SOUP := ["trout", "onion", "turnip", "thyme"]
const BEANS := ["venison", "onion", "turnip", "thyme"]       ## 요한나의 콩과 훈제 고기
const INGOT := 6                 ## 볼프람의 쇳덩이. 고철로 쳐서 여덟
const WINE := 3
const PIE := 2                   ## 바르바라의 호박 파이 한 조각
const FERRY := 2
const HONEY := 3
const BREW := 4                  ## 알루네의 쓴 약
const FEATHERS := 3              ## 바르톨로의 날개에 드는 칼깃
const SPEARS := 14               ## 하르트비히가 들에서 뽑아 온 창 두 자루
const SCRAP := 8                 ## 고철 한 묶음. 볼프람보다 싸게 팔고, 더 싸게 사 간다
const SCRAP_PAY := 5
const SCRAP_GET := 3
const OIL := 30                  ## 비프케의 답례
const HERB := 3                  ## 게자의 약 한 사발
const NOT_TODAY := ["keep", "다음에 할게요."]

var _slept := -1                 # 도로테아의 객실에서 자고 일어난 날
var _gave := -1                  # 루이제가 사과를 준 날
var _flew := false               # 바르톨로에게 날아 본 이야기를 했다
var _jousted := true             # 로데리크와 마지막 시합 이야기를 했다
var _scolded := false            # 하르트비히가 없어진 창 이야기를 했다


func remember() -> Dictionary:
	var kept := super()
	kept.merge({slept = _slept, gave = _gave, scolded = _scolded, flew = _flew, jousted = _jousted})
	return kept


func recall(kept: Dictionary) -> void:
	super(kept)
	_slept = int(kept.get("slept", -1))
	_gave = int(kept.get("gave", -1))
	_scolded = kept.get("scolded", false)
	_flew = kept.get("flew", false)
	_jousted = kept.get("jousted", true)


## 이 고장의 사람은 숲 너머 마을에서 우는 늑대를 모른다
func hear_howl() -> void:
	pass


func _wants_prompt() -> bool:
	return super() and not Indoors.is_moving()


func _greeting() -> String:
	if _who == "dorothea" and _slept == Day.count:
		_slept = -1
		return "room_up"
	if _who == "hartwig" and _war() != null and _war().stole and not _scolded:
		_scolded = true
		return "stolen"
	return super()


static func _war() -> OldWar:
	return OldWar.here if is_instance_valid(OldWar.here) else null


## 옛 전쟁의 들에 사는 넷에게만 있는 말. 들에서 무슨 일이 있었는지에 따라 달라진다
func _war_topics() -> Array:
	var war := _war()
	if war == null:
		return []
	if war.end != "":
		return [["after_" + war.end, "이제 밤에 들이 조용하죠?"]]
	match _who:
		"hartwig" when war.told and not war.has_stall():
			return [["spear_give", "구드룬이 망치를 내려놨어요."]] if war.word else [["spear_buy", "들에서 뽑아 온 창 두 자루를 살게요. (동전 %s 닢)" % Purse.words(SPEARS)], ["spear_ask", "그 창은 제자리에 돌려놔야 해요."]]
		"gudrun" when war.told and not war.word and not war.has_stall():
			return [["stop", "들에서 뽑아 온 창은 녹이지 말아 주세요."]]
	return []


## 날개의 마지막 깃을 꿰매 어깨에 메어 준다
func _sew_wing() -> void:
	if not Gear.take("bladefeather", FEATHERS):
		_offer_topics()
		return
	Bonds.add(_who, "work")
	Village.black_out("바르톨로가 깃 세 장을 날개 끝에 꿰매고, 천을 손등으로 쓸어 보았다. 그리고 어깨끈의 길이를 내 몸에 맞췄다.", func() -> void:
		Glide.owned = true
		get_tree().call_group("notebook", "learn", "glide"))
	while Village.locking:
		await get_tree().process_frame
	_tell("천 날개를 얻었다. 높은 데서 발밑이 비면 '날개 펴기' 단추가 뜬다.")
	_say("wing_done", _offer_topics)


static func meal() -> int:
	return {"duke": 4, "village": 2}.get(Settlers.end, 3)


## 방금 마친 시합을 아직 이야기하지 않았는가
func _fresh_joust() -> bool:
	return not _jousted and Joust.here.last not in ["", "drawn"]


## 매사냥을 마치면 페트라가 한마디 한다
func _hawked(caught: int) -> void:
	if caught > 0:
		Bonds.add(_who, "work")
	remark_on("hawk_good" if caught > 0 else "hawk_miss")


## 짐수레를 태워 주는 사람이 갈 수 있는 곳
func _roads() -> Array:
	return ["kornau", "lake", "vine", "mine", "alp", "gate", "city"] if _who == "vinzenz" else ["inn", "lake", "city"]


func _topics() -> Array:
	var now := RoadTalk.topics(_who)
	match _who:
		"dorothea" when RoadInn.within:
			now.append(["ale", "맥주 한 잔 주세요. (동전 %s 닢)" % Purse.words(ALE)])
			now.append(["meal", "따뜻한 저녁 한 그릇 주세요. (동전 %s 닢)" % Purse.words(meal())])
			now.append(["room", "하룻밤 묵을 방 있어요? (동전 %s 닢)" % Purse.words(ROOM)])
		"mathilde" when Indoors.now() == "lakehall":
			now.append(["ale", "맥주 한 잔 주세요. (동전 %s 닢)" % Purse.words(ALE)])
			now.append(["meal", "송어 수프 한 그릇 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
			now.append(["fish", "송어를 팔게요."])
		"johanna" when Indoors.now() == "minehall":
			now.append(["ale", "맥주 한 잔 주세요. (동전 %s 닢)" % Purse.words(ALE)])
			now.append(["meal", "콩과 고기 한 그릇 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
		"odilia" when Indoors.now() == "dairy":
			now.append(["meal", "치즈 녹인 빵을 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
			now.append(["ale", "산양 젖 술도 있어요? (동전 %s 닢)" % Purse.words(ALE)])
		"oswald" when Indoors.now() == "":
			now.append(["ale", "맥주 한 잔 주세요. (동전 %s 닢)" % Purse.words(ALE)])
			now.append(["meal", "강장어 한 그릇 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
			now.append(["room", "하룻밤 묵을 방 있어요? (동전 %s 닢)" % Purse.words(ROOM)])
		"roswitha" when not Gear.owned.has("silk"):
			now.append(["silk_make", "이 나무심과 거미줄로 활을 만들어 주세요. (동전 %s 닢)" % Purse.words(Gear.KINDS.silk.price)] if Gear.lacks("silk").is_empty() else ["silk_tell", "숲의 재료로 활을 만들 수 있어요?"])
		"eckhart":
			now.append(["meal", "콩과 고기 한 그릇 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
		"alrune" when Day.PARTS[Day.part][0] not in ["nightfall", "night"]:
			now.append(["brew", "상처에 좋은 약을 주세요. (동전 %s 닢)" % Purse.words(BREW)])
		"velten" when Flock.can_herd() and Flock.here.paid != Day.count:
			if Flock.here.job == Day.count:
				now.append(["herd_done", "양을 모두 우리에 넣었어요."] if Flock.here.left() == 0 else ["herd_wait", "아직 밖에 남은 양이 있죠?"])
			elif Flock.here.left() > 2:
				now.append(["herd_ask", "양 모는 걸 도와드릴까요?"])
		"bartolo":
			if not Glide.owned:
				now.append(["wing_make", "칼깃 세 장을 가져왔어요."] if Gear.count("bladefeather") >= FEATHERS else ["wing_tell", "저도 날개를 가질 수 있어요?"])
			elif Glide.total > 60.0 and not _flew:
				now.append(["flown", "날아 봤어요!"])
			if not Gear.owned.has("griffincloak") and Gear.lacks("griffincloak").is_empty():
				now.append(["cloak_make", "이 깃으로 망토를 지어 주세요. (동전 %s 닢)" % Purse.words(Gear.KINDS.griffincloak.price)])
		"hedwig":
			now.append(["bath", "몸을 담가도 돼요?"])
		"runhild" when is_instance_valid(WindFoes.wind) and WindFoes.wind.killed.has("barrow"):
			now.append(["beaten", "이제 안이 조용해요."])
		"leopold" when Deeds.has("riverserpent"):
			now.append(["snake_dead", "소용돌이 못의 뱀은 이제 없어요."])
		"erika" when RiverJobs.can_float() and not RiverJobs.here.holding:
			if RiverJobs.here.floated == Day.count:
				now.append(["lamp_gone", "등불을 띄웠어요."])
			else:
				now.append(["lamp_ask", "저도 등불을 하나 띄워도 돼요?"])
		"nadira":
			now.append(["meal", "생선 수프 한 그릇 주세요. (동전 %s 닢)" % Purse.words(MEAL)])
			match RiverJobs.here.cargo:
				"carry": now.append(["cargo_wait", "상자는 어디로 가져가면 돼요?"])
				"done": now.append(["cargo_back", "상자를 잘 전했어요."])
				_ when RiverJobs.here.carried != Day.count: now.append(["cargo_ask", "도울 일이 있어요?"])
		"bruno":
			if RiverJobs.here.is_landed():
				now.append(["cargo_done", "나디라의 상자를 가져왔어요."])
			if Deeds.has("riverserpent"):
				now.append(["pool_free", "소용돌이 못의 뱀을 잡았어요."])
			now.append(["ride", "뗏목을 얻어 탈 수 있어요? (도시까지 동전 %s 닢)" % Purse.words(RiverJobs.RAFT)])
		"agnes" when Deeds.has("blackrider"):
			now.append(["rider_dead", "옛 성의 검은 기수는 이제 없어요."])
		"agnes":
			now.append(["oldcastle", "산꼭대기의 옛 성은 누구 거예요?"])
		"roderik":
			if _fresh_joust():
				now.append(["joust_won" if Joust.here.last in ["won", "felled"] else "joust_lost", "방금 시합 봤어요?"])
			if Hawking.here.is_hour():
				now.append(["joust_ask", "저도 달려 볼 수 있어요?"])
		"petra" when Hawking.here.is_hour():
			now.append(["hawk_done" if Hawking.here.day == Day.count else "hawk_ask", "저도 매를 날려 볼 수 있어요?"])
		"hauke":
			now.append(["ferry", "북쪽 나루까지 태워 주세요. (동전 %s 닢)" % Purse.words(ReedFerry.FARE)])
		"jork":
			if FenLand.here.stilted != "":
				now.append(["course_" + FenLand.here.stilted, "방금 봤어?"])
			elif _player.perch == null and not Stilts.here.asked:
				now.append(["course", "물에 꽂힌 깃대는 뭐야?" if Stilts.here.best <= 0.0 else "깃대길을 한 번 더 돌게."])
		"wiebke" when FenLand.here.full == "lit":
			now.append(["lamps_all", "길의 등불을 끝까지 다 켰어요."])
		"gesa":
			now.append(["herb", "약을 한 사발 주세요. (동전 %s 닢)" % Purse.words(HERB)])
			if Deeds.has("hydra"):
				now.append(["heads_dead", "머리 셋 달린 뱀은 이제 없어요."])
		"barbara":
			now.append(["pie", "호박 파이 한 조각 주세요. (동전 %s 닢)" % Purse.words(PIE)])
		"alban" when Indoors.now() == "":
			now.append(["honey", "꿀을 조금 살게요. (동전 %s 닢)" % Purse.words(HONEY)])
		"tamina" when WhiteLand.is_at_quay(_player.global_position):
			now.append(["ferry", "건너편까지 태워 주세요. (동전 %s 닢)" % Purse.words(WhiteLand.FARE)])
		"wolfram" when Indoors.now() == "":
			now.append(["ingot", "쇳덩이를 살게요. (고철 여덟 몫에 동전 %s 닢)" % Purse.words(INGOT)])
		"richard" when Indoors.now() == "cellar":
			now.append(["wine", "포도주 한 잔 맛볼게요. (동전 %s 닢)" % Purse.words(WINE)])
		"ruben" when Indoors.now() == "":
			now.append(["ferry", "섬까지 태워 주세요. (동전 %s 닢)" % Purse.words(FERRY)])
		"marco":
			now.append(["shop", "벨마레 물건을 보여 주세요."])
			if BUYS.keys().any(func(item: String) -> bool: return Gear.count(item) > 0):
				now.append(["trophies", "몬스터에게서 얻은 것도 사요?"])
		"heinrich":
			now.append(["fish", "송어를 팔게요."])
		"vinzenz":
			now.append(["cart", "짐수레를 얻어 탈 수 있어요?"])
		"gustav":
			now.append(["cart", "짐수레를 얻어 탈 수 있어요?"])
		"luise" when Settlers.orchard >= 0 and not Envoys.is_orchard_shut():
			now.append(["apple", "사과를 살게요. (두 알에 동전 %s 닢)" % Purse.words(APPLE)])
		"emil":
			if Settlers.letter == "" and Bonds.of(_who) >= 1.0:
				now.append(["letter", "편지를 쓰고 있어요?"])
			elif Settlers.letter == "reply":
				now.append(["letter_back", "비올라가 답장을 줬어요."])
		"viola" when Settlers.letter == "carry" or Envoys.sheep == "ask":
			if Settlers.letter == "carry":
				now.append(["letter_got", "관문의 에밀이 보낸 편지예요."])
			if Envoys.sheep == "ask":
				now.append(["sheep_paid", "없어진 양의 값이 모자랐어요?"])
		"anni" when Settlers.found_all() and not Bonds.has_ever("anni", "work"):
			now.append(["scares_all", "허수아비 이름을 다 찾았어!"])
		"adelheid" when Settlers.can_ask():
			now.append(["sacks", "창고의 밀이 밤마다 어디로 가요?"])
		"adelheid" when Settlers.stage == "open" and Settlers.can_call_king():
			now.append(["sacks_king", "왕의 이름으로 밀을 봉해 두면 어때요?"])
		"lorenz" when Settlers.stage == "open":
			now.append(["sacks_tell", "촌장이 밀을 공작에게 넘기려고 해요."])
	if _who in ["hartwig", "benno", "gudrun", "walburga"]:
		now.append_array(_war_topics())
	if _who == "hartwig" and Indoors.now() == "":
		now.append(["scrap", "고철을 살게요. (여덟 몫에 동전 %s 닢)" % Purse.words(SCRAP_PAY)])
		if Gear.count("scrap") >= SCRAP:
			now.append(["scrap_sell", "고철을 팔게요. (여덟 몫에 동전 %s 닢)" % Purse.words(SCRAP_GET)])
	var usual := topics
	if _who == "hartwig" and _war() != null and _war().end != "":
		usual = topics.filter(func(topic: Array) -> bool: return topic[0] != "night")
	if _who == "gesa" and Deeds.has("hydra"):
		usual = topics.filter(func(topic: Array) -> bool: return topic[0] != "heads")
	if _who == "alrune":             # 자리가 모자라니 낮에는 버섯을, 해가 기울면 사슴을 묻는다
		var hidden := "stag" if Day.PARTS[Day.part][0] in ["morning", "day"] else "mushrooms"
		usual = topics.filter(func(topic: Array) -> bool: return topic[0] != hidden)
	if Settlers.stage != "":         # 이미 알아챘으면 다시 묻지 않는다
		usual = topics.filter(func(topic: Array) -> bool: return topic[0] not in ["granary", "nightcart"])
	if _who == "luise" and Settlers.orchard >= 0:
		usual = [["back", "과수원은 이제 괜찮아요?"], topics[-1]]
	elif _who == "lorenz" and Settlers.is_so("not_chief"):
		usual = [["chief", "촌장이 되셨다면서요?"]] + usual
	elif _who == "adelheid" and Settlers.is_so("not_chief"):
		usual = [["key_down", "요즘 어떠세요?"]] + usual
	elif _who == "anni" and Settlers.is_so("not_chief"):
		usual = [["oldchief", "아델하이트 할머니는 잘 지내?"]] + usual
	return now + usual


func _answer(topic: String) -> void:
	if RoadTalk.answer(self, topic):
		return
	match topic:
		"ale":
			if _player.is_holding():
				_full_hands()
			elif Purse.pay(ALE):
				_player.hold_bread(GoatWine.new() if _who == "odilia" else Ale.new())
				_trade("ale")
			else:
				_say("broke", _offer_topics)
		"meal":
			if _player.is_holding():
				_full_hands()
			elif _player.hunger.full > 0.94:
				_say("full", _offer_topics)
			elif Purse.pay(MEAL if _who in ["mathilde", "johanna", "odilia", "oswald", "eckhart", "nadira"] else meal()):
				_player.hold_bread(CheeseBread.new() if _who == "odilia" else Soup.new(CATCH_SOUP if _who in ["mathilde", "oswald", "nadira"] else BEANS if _who in ["johanna", "eckhart"] else STEW))
				_trade("meal")
			else:
				_say("broke", _offer_topics)
		"brew":
			if Purse.pay(BREW):
				_player.wounds.health = minf(_player.wounds.health + 0.55, 1.0)
				_trade("brew")
			else:
				_say("broke", _offer_topics)
		"pie":
			if _player.is_holding():
				_full_hands()
			elif _player.hunger.full > 0.94:
				_say("full", _offer_topics)
			elif Purse.pay(PIE):
				_player.hold_bread(PumpkinPie.new())
				_trade("pie")
			else:
				_say("broke", _offer_topics)
		"joust_ask":
			var foes := [["joust_0", "종자 퀴린과 달릴게요."]]
			if Joust.here.beaten >= 1:
				foes.append(["joust_1", "이웃 땅의 기사와 달릴게요."])
			if Joust.here.beaten >= 2:
				foes.append(["joust_2", "로데리크, 당신과 달릴게요."])
			_say("joust_best" if Joust.here.beaten >= 3 else "joust_ask", _offer.bind(foes + [["keep", "구경만 할게요."]]))
		"joust_0", "joust_1", "joust_2":
			_say("joust_me" if topic == "joust_2" else "joust_go", func() -> void:
				_end_talk()
				_jousted = false
				Joust.here.begin(int(topic.right(1))))
		"joust_won", "joust_lost":
			_jousted = true
			Bonds.add(_who, "story")
			_say(topic, _offer_topics)
		"hawk_ask":
			_say("hawk_ask", _offer.bind([["hawk_go", "해 볼게요."], ["keep", "역시 다음에 할게요."]]))
		"hawk_go":
			_say("hawk_go", func() -> void:
				_end_talk()
				if not Hawking.here.finished.is_connected(_hawked):
					Hawking.here.finished.connect(_hawked)
				Hawking.here.begin())
		"rider_dead", "heads_dead":
			Bonds.add(_who, "story")
			_say(topic, _offer_topics)
		"course":
			_say("course", _offer.bind([["course_go", "돌아 볼게!"], ["keep", "구경만 할게."]]))
		"course_go":
			Stilts.here.asked = true
			_say("course_go", _offer_topics)
		"course_done", "course_best":
			FenLand.here.stilted = ""
			Bonds.add(_who, "work")
			_say(topic, _offer_topics)
		"lamps_all":
			FenLand.here.full = "paid"
			Purse.gain(OIL)
			Bonds.add(_who, "work")
			_say("lamps_all", _offer_topics)
		"herb":
			if Purse.pay(HERB):
				_player.wounds.health = minf(_player.wounds.health + 0.45, 1.0)
				_trade("trade")
			else:
				_say("broke", _offer_topics)
		"lamp_ask":
			var whom := [["lamp_home", "두고 온 세상의 사람들에게요."], ["lamp_river", "이 강에서 돌아오지 않은 이들에게요."]]
			if Deeds.has("kill") or Deeds.has("road_killed"):
				whom.append(["lamp_mine", "내 손에 죽은 사람에게요."])
			_say("lamp_ask", _offer.bind(whom + [["keep", "역시 다음에 할게요."]]))
		"lamp_home", "lamp_river", "lamp_mine":
			RiverJobs.here.take_lamp()
			Bonds.add(_who, "story")
			_say(topic, _offer_topics)
		"cargo_ask":
			RiverJobs.here.load_boat()
			_say("cargo_ask", _offer_topics)
		"cargo_done":
			RiverJobs.here.deliver()
			Bonds.add(_who, "work")
			_say("cargo_done", _offer_topics)
		"cargo_back":
			RiverJobs.here.cargo = ""
			Bonds.add(_who, "work")
			_say("cargo_back", _offer_topics)
		"ride" when _who == "bruno":
			if not Purse.pay(RiverJobs.RAFT):
				_say("broke", _offer_topics)
				return
			Bonds.add(_who, "trade")
			_say("ride", func() -> void:
				_end_talk()
				Village.black_out("통나무 사이로 물이 올라와 신이 다 젖었다. 굽이를 세 번 돌자 집이 늘어선 다리가 보였다.", func() -> void:
					Day.pass_time(45.0)
					var health: float = _player.wounds.health
					_player.release(Wilds.on(-1640.0, -262.0, 0.4), Vector3(-1660.0, 3.0, -240.0))
					_player.wounds.health = health))
		"herd_ask":
			Flock.here.take_job()
			_say("herd_ask", _offer_topics)
		"herd_done":
			Flock.here.finish()
			Purse.gain(Flock.PAY)
			Bonds.add(_who, "work")
			_say("herd_done", _offer_topics)
		"wing_make":
			_say("wing_make", _sew_wing)
		"flown":
			_flew = true
			Bonds.add(_who, "story")
			_say("flown", _offer_topics)
		"cloak_make":
			_say("cloak_make", func() -> void: HuntTalk._make(self, "griffincloak", "바르톨로가 깃을 하나씩 물에 적셔 겹치고, 결을 따라 꿰맸다. 바람이 불 때마다 손을 멈추고 들었다.", "cloak_done", "broke"))
		"silk_make":
			_say("silk_make", func() -> void:
				if Gear.arrows == 0:
					Gear.add_arrows(HuntTalk.FIRST)
				get_tree().call_group("notebook", "learn", "hunt")
				HuntTalk._make(self, "silk", "로스비타가 나무심을 얇게 깎고, 거미줄 다섯 타래를 한 가닥으로 꼬아 걸었다. 그동안 아무 말도 하지 않았다.", "silk_done", "broke"))
		"ingot":
			if Purse.pay(INGOT):
				Gear.gain({"scrap": 8})
				_trade("trade")
			else:
				_say("broke", _offer_topics)
		"scrap":
			if Purse.pay(SCRAP_PAY):
				Gear.gain({"scrap": SCRAP})
				_trade("trade")
			else:
				_say("broke", _offer_topics)
		"scrap_sell":
			if Gear.take("scrap", SCRAP):
				Purse.gain(SCRAP_GET)
				_trade("sell")
			else:
				_offer_topics()
		"spear_buy":
			if Purse.pay(SPEARS):
				_hand_over("spear_buy")
			else:
				_say("broke", _offer_topics)
		"spear_give":
			_hand_over("spear_give")
		"stop":
			if _war().seen:
				_war().word = true
				Bonds.add(_who, "work")
				_war().changed.emit()
			_say("stop_yes" if _war().seen else "stop_ask", _offer_topics)
		"oath":
			_say("oath", func() -> void:
				if _war() != null:
					_war().learn()
				_offer_topics())
		"wine":
			if _player.is_holding():
				_full_hands()
			elif Purse.pay(WINE):
				_player.hold_bread(Wine.new())
				_trade("wine")
			else:
				_say("broke", _offer_topics)
		"honey":
			if Purse.pay(HONEY):
				_player.wounds.health = minf(_player.wounds.health + 0.35, 1.0)
				_trade("trade")
			else:
				_say("broke", _offer_topics)
		"ferry" when _who == "hauke":
			if not Purse.pay(ReedFerry.FARE):
				_say("broke", _offer_topics)
				return
			Bonds.add(_who, "trade")
			_say("ferry", func() -> void:
				_end_talk()
				ReedFerry.here.cross(true))
		"ferry" when _who == "tamina":
			if not Purse.pay(WhiteLand.FARE):
				_say("broke", _offer_topics)
				return
			Bonds.add(_who, "trade")
			_say("ferry", func() -> void:
				_end_talk()
				WhiteLand.here.cross(true))
		"ferry":
			if not Purse.pay(FERRY):
				_say("broke", _offer_topics)
				return
			Bonds.add(_who, "trade")
			_say("ferry_go", func() -> void:
				_end_talk()
				Ferry.here.cross(true))
		"room":
			if Day.PARTS[Day.part][0] in ["morning", "day"]:
				_say("room_early", _offer_topics)
			elif Purse.pay(ROOM):
				Bonds.add(_who, "trade")
				_say("room", _go_to_bed)
			else:
				_say("broke", _offer_topics)
		"shop":
			_say("shop", _show_goods)
		"trophies":
			_say("trophies", _show_trophies)
		"fish":
			_offer_sale(CATCH, "fish_none")
		"cart":
			_say("cart", _show_roads)
		"apple":
			if _gave != Day.count and Bonds.is_friend(_who):      # 정이 들면 하루에 한 번은 거저 준다
				_gave = Day.count
				Bag.put("apple", 2)
				_say("apple_gift", _offer_topics)
			elif Purse.pay(APPLE):
				Bag.put("apple", 2)
				_trade("apple")
			else:
				_say("broke", _offer_topics)
		"letter":
			Settlers.letter = "carry"
			Settlers.changed.emit()
			_say("letter", _offer_topics)
			_tell("에밀의 편지를 받았다. 북쪽 언덕의 양치기 비올라에게 전하자.")
		"sheep_paid":                    # 아기에게 먹이려고 양을 데려간 펠카의 이야기를 전한다
			Envoys.sheep = "paid"
			Envoys.changed.emit()
			_say("de_env_sheep", _offer_topics)
		"letter_got":
			Settlers.letter = "reply"
			Settlers.changed.emit()
			Bonds.add(_who, "work")
			_say("letter_got", _offer_topics)
			_tell("비올라의 답장을 받았다. 동쪽 관문의 에밀에게 가져다주자.")
		"letter_back":
			Settlers.letter = "done"
			Settlers.changed.emit()
			Deeds.add("letter")
			Bonds.add(_who, "work")
			Purse.gain(LETTER)
			_say("letter_back", _offer_topics)
		"scares_all":
			Bonds.add(_who, "work")
			Bag.put("berry", 4)
			_say("scares_all", _offer_topics)
			_tell("아니가 산딸기 한 줌을 쥐여 주었다.")
		"granary", "nightcart":
			_say(topic, func() -> void:
				if _who in ["joachim", "gustav"]:      # 촌장은 시치미를 떼고, 로렌츠는 모른다
					Settlers.notice("sacks" if topic == "granary" else "night")
				_offer_topics())
		"sacks":
			_say("sacks", func() -> void:
				Settlers.confess()
				_offer(_ways()))
		"sacks_quiet":
			_say("sacks_quiet", _offer_topics)
		"sacks_king":
			_say("sacks_king", func() -> void:
				Settlers.settle("king")
				Purse.gain(Settlers.REWARD)
				_tell("아델하이트가 왕에게 편지를 썼다. 며칠 뒤 왕의 전령이 마흔 닢과 봉인을 들고 왔다고 한다.")
				_end_talk())
		"sacks_tell":
			_say("sacks_tell", func() -> void:
				Settlers.settle("village")
				_tell("그날 저녁 우물가에 온 마을이 모였다. 아델하이트는 열쇠를 내려놓았고, 로렌츠가 새 촌장이 되었다.")
				_end_talk())
		_ when topic.begins_with("sell_"):
			_sell(topic.trim_prefix("sell_"), CATCH.trout, "fish")
		_ when topic.begins_with("buy_"):
			_buy(topic.trim_prefix("buy_"))
		_ when topic.begins_with("trophy_"):
			_take_trophy(topic.trim_prefix("trophy_"))
		_ when topic.begins_with("road_"):
			_ride(topic.trim_prefix("road_"))
		_:
			super(topic)


## 촌장에게 할 수 있는 말
func _ways() -> Array:
	var ways := [["sacks_quiet", "아무에게도 말하지 않을게요."]]
	if Settlers.can_call_king():
		ways.append(["sacks_king", "왕의 이름으로 밀을 봉해 두면 어때요?"])
	return ways + [["keep", "생각해 볼게요."]]


func _full_hands() -> void:
	_tell("손에 든 것부터 내려놓아야겠다.")
	_offer_topics()


func _trade(words: String) -> void:
	Bonds.add(_who, "trade")
	_say(words, _offer_topics)


## 좌판의 창 두 자루를 받는다
func _hand_over(words: String) -> void:
	var war := _war()
	war.bought = true
	war.take("stall_a")
	war.take("stall_b")
	Bonds.add(_who, "trade")
	_say(words, func() -> void:
		_tell("창 두 자루를 받아 등에 멨다. 들의 돌 둘레에 도로 꽂자.")
		_offer_topics())


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func _go_to_bed() -> void:
	_end_talk()
	(WhiteLand.here.sleep if _who == "oswald" else RoadInn.here.sleep).call(func() -> void:
		_slept = Day.count
		_greeted = false)


# ---------------------------------------------------------------- 마르코의 장사
func _show_goods() -> void:
	var house: Home = get_tree().get_first_node_in_group("home")
	var options := []
	for what: String in GOODS:
		if house.count(what) < Decor.KINDS[what].most:
			options.append(["buy_" + what, "%s 사기 (동전 %s 닢)" % [Decor.name_of(what), Purse.words(Decor.KINDS[what].price)]])
	_offer(options + [NOT_TODAY])


func _buy(what: String) -> void:
	if not Purse.pay(Decor.KINDS[what].price):
		_say("broke", _offer_topics)
		return
	(get_tree().get_first_node_in_group("home") as Home).receive(what)
	_tell("%s 짐수레에 실어 보냈다. 아벤탈 여관의 내 방으로 온다." % Decor.with_object(what))
	Bonds.add(_who, "trade")
	_say("sold", _show_goods)


func _show_trophies() -> void:
	var options := []
	for item: String in BUYS:
		if Gear.count(item) > 0:
			options.append(["trophy_" + item, "%s %d (동전 %s 닢)" % [Gear.STUFF[item][0], Gear.count(item), Purse.words(floori(Gear.count(item) * BUYS[item]))]])
	_offer(options + [["keep", "아니에요."]])


func _take_trophy(item: String) -> void:
	var many := Gear.count(item)
	if Gear.take(item, many):
		Purse.gain(floori(many * BUYS[item]))
	_trade("sold")


# ---------------------------------------------------------------- 짐수레
func _show_roads() -> void:
	var options := []
	for road: String in _roads():
		options.append(["road_" + road, "%s까지 (동전 %s 닢)" % [RIDES[road][0], Purse.words(RIDES[road][3])]])
	_offer(options + [NOT_TODAY])


## 짐칸에 앉아 흔들리며 간다. 길에서 한참이 지난다
func _ride(road: String) -> void:
	var one: Array = RIDES[road]
	if not Purse.pay(one[3]):
		_say("broke", _offer_topics)
		return
	Bonds.add(_who, "trade")
	_say("cart_go", func() -> void:
		_end_talk()
		Village.black_out("짐칸에서 흔들리며 들판을 지났다. %s에 닿았다." % one[0], func() -> void:
			Day.pass_time(90.0)
			var health: float = _player.wounds.health
			_player.release(Wilds.on(one[1].x, one[1].y, 0.3), Wilds.on(one[2].x, one[2].y, 1.5))
			_player.wounds.health = health))
