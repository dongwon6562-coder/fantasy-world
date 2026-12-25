class_name FinnTalk
extends ResidentTalk
## 심부름꾼 핀의 말. 날마다 나를 짐을 나눠 준다.


func _porter() -> Porter:
	return get_tree().get_first_node_in_group("porter")


func _topics() -> Array:
	var first := []
	if _porter().job():
		first = [["job_" + _porter().job(), "짐을 어디로 갖다 달라고 했죠?"]]
	elif not Day.is_late():
		first = [["job", "제가 짐 좀 들어 드릴까요?"]]
	return first + topics


func _answer(topic: String) -> void:
	if topic == "job":
		_say("job_" + _porter().give() if _porter().has_more() else "job_enough", _offer_topics)
	else:
		super(topic)
