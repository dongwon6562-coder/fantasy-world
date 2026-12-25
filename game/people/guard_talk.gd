class_name GuardTalk
extends ResidentTalk
## 경비병의 말. 사람을 다치게 하거나 죽인 플레이어를 붙잡아 벌금을 받거나 종탑에 가둔다.

const RESIST := ["resist", "잡히지 않겠다."]

var _charging := false           # 죄를 묻는 중이다


func shout_halt() -> void:
	_cry("halt_0")


func shout_lost() -> void:
	_cry("lost_0")


func _cry(key: String) -> void:
	stop_short()
	_shouting = true
	_utter(key, _text_of(key), _can_be_heard() and _is_floor_free())


func arrest() -> void:
	stop_short()
	_met = true
	_greeted = true
	_charging = true
	_in_talk = true
	_player.face(eyes())
	_say("charge_" + Village.wanted(), _offer_terms)


func _offer_terms() -> void:
	var options := []
	if Village.wanted() == "hurt" and Purse.has(Village.FINE):
		options.append(["pay", "벌금을 낼게요. (동전 %s 닢)" % Purse.words(Village.FINE)])
	options.append(["jail", "종탑으로 갈게요."])
	options.append(RESIST)
	_offer(options)


func _answer(topic: String) -> void:
	match topic:
		"pay":
			_charging = false
			if Purse.pay(Village.FINE):
				Village.settle()
			_say("fined", _end_talk)
		"jail":
			_charging = false
			_say("arrest", func() -> void:
				_end_talk()
				Village.lock_up())
		"resist":
			_defy()
		_:
			super(topic)


func _defy() -> void:
	_charging = false
	owner.get_node("Errand").resist()
	_say("resist", _end_talk)


## 묻는 말에 답하지 않고 달아났다
func _walked_away() -> void:
	if _charging:
		_charging = false
		owner.get_node("Errand").resist()


func _start_talk() -> void:
	if Village.wanted() and not _in_talk:
		arrest()
	else:
		super()


## 잡을 사람에게는 인사하지 않는다
func _reckon() -> bool:
	return true if Village.wanted() else super()


## 종탑에서 풀려나는 플레이어에게
func see_off() -> void:
	if not harm.is_out() and _player.global_position.distance_to(owner.global_position) < 6.0:
		_greeted = true
		_say("release")
