class_name GuildkeeperTalk
extends ResidentTalk
## 게르다의 말. 길드에 이름을 올려 주고, 해낸 의뢰의 품삯을 내주고, 등급이 오르면 칼을 갈아 준다.

const DONE := {"hunt": "done_hunt", "bring": "done", "parcel": "done_two", "seek": "done"}


func _topics() -> Array:
	if not Requests.joined:
		return [["join", "길드에 이름을 올리고 싶어요."], ["how", "의뢰는 어떻게 맡아요?"], ["goblin", "고블린은 많이 무서워요?"]] + topics
	var first := []
	if not Requests.ready_ones().is_empty():
		first = [["report", "의뢰를 해냈어요. (%s)" % Requests.ALL[Requests.ready_ones()[0]].title]]
	return first + [["fight", "잘 싸우는 법을 알려 주세요."], ["goblin", "고블린은 어떻게 상대해요?"], ["rank", "등급이 오르면 뭐가 달라요?"], ["how", "의뢰는 어떻게 맡아요?"]] + topics


func _answer(topic: String) -> void:
	match topic:
		"join":
			_say("join", func() -> void:
				Requests.join()
				_offer_topics())
		"report":
			var name: String = Requests.ready_ones()[0]
			var up := Requests.report(name)
			_say(DONE[Requests.ALL[name].kind], func() -> void:
				if up:
					_say("up", func() -> void:
						Requests.tell_rank()
						_offer_topics())
				else:
					_offer_topics())
		_:
			super(topic)
