class_name IrmaTalk
extends ResidentTalk
## 이르마의 말. 얼음 마법을 가르치고, 하룻밤 뒤에 치유 마법을 가르친다. 배운 데까지는 Hollow.lesson이 기억한다.
## lesson: 0 아직 배우지 않음, 1 흰 꽃을 가지러 가는 중, 2 얼음을 익힘, 3 약초밭을 살리는 중, 4 치유를 익힘

const TIPS := [["tip", "얼음은 어디에 쓰면 좋아요?"], ["tip_heal", "치유는 어디까지 할 수 있어요?"]]


func _topics() -> Array:
	var hollow := Hollow.here
	var out := []
	match hollow.lesson:
		0: out.append(["teach_ice", "저도 마법을 더 배울 수 있을까요?"])
		1: out.append(["ice_done", "섬에서 흰 꽃을 가져왔어요."] if hollow.flower else ["ice_wait", "물이 잘 얼지 않아요."])
		2: out.append(["teach_heal", "다른 마법도 가르쳐 주세요."] if Day.count > hollow.lesson_day else ["sleep_first", "다른 마법도 가르쳐 주세요."])
		3: out.append(["heal_done", "꽃이 다시 피었어요."] if hollow.garden.is_blooming("sage") and hollow.garden.is_blooming("glow") else ["heal_wait", "꽃밭을 어떻게 살려요?"])
		4: out += TIPS
	if hollow.tea == 2:
		out.append(["tea", "베르타 할머니가 향초차를 보내셨어요."])
	elif hollow.tea == 0:
		out.append(["berta", "베르타 할머니가 기다리고 계세요."])
	return out + topics


func _answer(topic: String) -> void:
	var hollow := Hollow.here
	match topic:
		"teach_ice":
			_say(topic, func() -> void:
				hollow.lesson = maxi(hollow.lesson, 1)
				_learn("ice", "얼음 마법을 배웠다. 연못을 바라보고 얼음을 눌러 보자.")
				_end_talk())
		"ice_done":
			hollow.flower = false
			hollow.lesson = 2
			hollow.lesson_day = Day.count
			Bonds.add(_who, "work")
			_say(topic, _offer_topics)
		"teach_heal":
			_say(topic, func() -> void:
				hollow.lesson = maxi(hollow.lesson, 3)
				_learn("heal", "치유 마법을 배웠다. 시든 꽃밭을 바라보고 치유를 눌러 보자.")
				_end_talk())
		"heal_done":
			hollow.lesson = 4
			Bonds.add(_who, "work")
			_say(topic, _offer_topics)
		"berta":
			hollow.tea = 1
			_say(topic, _offer_topics)
		"tea":
			hollow.tea = 3
			Bonds.add(_who, "gift")
			_say(topic, _offer_topics)
		"bye":
			super(topic)
		_:
			_say(topic, _offer_topics)


func _learn(kind: String, words: String) -> void:
	_body.gesture("greet")
	if kind == "ice":
		Magic.knows_ice = true
	else:
		Magic.knows_heal = true
	get_tree().call_group("new_magic", "make_room", false)
	get_tree().call_group("notebook", "learn", "hollow")
	get_tree().call_group("notice", "tell", words)


## 가르친 마법에는 놀라지 않는다
func see_magic(_kind: String, _at: Vector3, _reach: float) -> void:
	pass


## 약초밭 하나가 되살아났다
func see_bloom(_name: String) -> void:
	if owner.visible and _distance < 14.0 and not is_busy() and not harm.is_out() and _is_floor_free():
		_say("see_bloom")
