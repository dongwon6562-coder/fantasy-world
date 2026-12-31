class_name HuntTalk
extends RefCounted
## 사냥과 겨울 채비를 두고 주민과 나누는 말. 리네트는 겨울에 양모 망토를 판다. 이졸데는 옛 활과 화살을 팔고 뿔활을 만들어 주고, 소피는 사슴 가죽으로 신을 짓는다.

const BOW := 3                   ## 옛 활과 화살 여덟 대의 값
const FIRST := 8
const BUNDLE := 5                ## 한 번에 사는 화살과 그 값
const PRICE := 2


static func topics(who: String, usual: Array) -> Array:
	var more := []
	if who == "isolde":
		if not Gear.owned.has("ash"):
			more.append(["bow_ask", "활을 배우고 싶어요."])
		else:
			if Gear.arrows <= Gear.QUIVER - BUNDLE:
				more.append(["bow_arrows", "화살 다섯 대 주세요. (동전 %s 닢)" % Purse.words(PRICE)])
			if not Gear.owned.has("horn") and _has_stuff("horn"):
				more.append(["bow_horn", "사슴뿔로 활을 고칠 수 있어요?"])
	elif who == "sophie" and not Gear.owned.has("soft") and Gear.count("pelt") > 0:
		more.append(["shoes_ask", "이 가죽으로 신을 지을 수 있어요?"])
	if who == "linet" and Season.now() in [Season.AUTUMN, Season.WINTER] and not Gear.owned.has("wool"):
		more.append(["cloak_ask", "따뜻한 겉옷이 있을까요?"])
	elif who == "sophie" and not Gear.owned.has("fur") and _has_stuff("fur"):
		more.append(["fur_ask", "이 가죽으로 외투를 지을 수 있어요?"])
	if who == "sophie" and not Gear.owned.has("wolfcloak") and _has_stuff("wolfcloak"):
		more.append(["wolf_ask", "산늑대 가죽으로 외투를 지을 수 있어요?"])
	return more + usual


static func _has_stuff(what: String) -> bool:
	return Gear.KINDS[what].needs.keys().all(func(item: String) -> bool: return Gear.count(item) >= Gear.KINDS[what].needs[item])


## 사냥 이야기면 대답하고 참을 돌려준다
static func answer(talk: PersonTalk, topic: String) -> bool:
	match topic:
		"bow_ask":
			talk._say("bow_ask", talk._offer.bind([["bow_buy", "살게요. (동전 %s 닢)" % Purse.words(BOW)], ["keep", "다음에 올게요."]]))
		"bow_buy":
			if not Purse.pay(BOW):
				talk._say("bow_poor", talk._offer_topics)
				return true
			Gear.receive("ash", 0)
			Gear.add_arrows(FIRST)
			talk.get_tree().call_group("notebook", "learn", "hunt")
			talk._say("bow_give", talk._offer_topics)
		"bow_arrows":
			if Purse.pay(PRICE):
				Gear.add_arrows(BUNDLE)
				talk._say("bow_arrows", talk._offer_topics)
			else:
				talk._say("bow_poor", talk._offer_topics)
		"bow_horn":
			talk._say("bow_horn", talk._offer.bind([["bow_horn_yes", "부탁해요. (동전 %s 닢)" % Purse.words(Gear.KINDS.horn.price)], ["keep", "조금 더 생각할게요."]]))
		"bow_horn_yes":
			_make(talk, "horn", "뿔을 얇게 켜고, 아교를 바르고, 끈으로 감았다. 이졸데는 내내 콧노래를 불렀다.", "bow_horn_done", "bow_poor")
		"shoes_ask":
			talk._say("shoes_ask", talk._offer.bind([["shoes_yes", "지어 주세요. (동전 %s 닢)" % Purse.words(Gear.KINDS.soft.price)], ["keep", "가죽을 더 모아 올게요."]] if _has_stuff("soft") else [["keep", "가죽을 더 모아 올게요."]]))
		"shoes_yes":
			_make(talk, "soft", "소피가 가죽을 마르고 한 땀씩 꿰맸다. 바늘 소리만 들렸다.", "shoes_done", "shoes_poor")
		"cloak_ask":
			talk._say("se_cloak_ask", talk._offer.bind([["cloak_yes", "살게요. (동전 %s 닢)" % Purse.words(Gear.KINDS.wool.price)], ["keep", "다음에 올게요."]]))
		"cloak_yes":
			if not Purse.pay(Gear.KINDS.wool.price):
				talk._say("se_cloak_poor", talk._offer_topics)
				return true
			Bonds.add(talk._who, "trade")
			Gear.receive("wool", 1)
			talk._say("se_cloak_done", talk._offer_topics)
		"fur_ask":
			talk._say("se_fur_ask", talk._offer.bind([["fur_yes", "지어 주세요. (동전 %s 닢)" % Purse.words(Gear.KINDS.fur.price)], ["keep", "조금 더 생각할게요."]]))
		"fur_yes":
			_make(talk, "fur", "소피가 가죽을 이어 붙이고 안쪽의 털을 빗겼다. 창밖에는 바람이 불었다.", "se_fur_done", "shoes_poor")
		"wolf_ask":
			talk._say("se_wolf_ask", talk._offer.bind([["wolf_yes", "지어 주세요. (동전 %s 닢)" % Purse.words(Gear.KINDS.wolfcloak.price)], ["keep", "조금 더 생각할게요."]]))
		"wolf_yes":
			_make(talk, "wolfcloak", "소피가 늑대 가죽을 잇고 산양 뿔을 깎아 단추를 달았다. 난로의 장작이 두 번 무너졌다.", "se_wolf_done", "shoes_poor")
		_:
			return false
	return true


## 재료와 품삯을 내고 그 자리에서 기다려 받는다
static func _make(talk: PersonTalk, what: String, words: String, done: String, poor: String) -> void:
	if not Gear.spend(what):
		talk._say(poor, talk._offer_topics)
		return
	Bonds.add(talk._who, "trade")
	Village.black_out(words, func() -> void: Gear.receive(what, 1))
	while Village.locking:
		await talk.get_tree().process_frame
	talk._say(done, talk._offer_topics)
