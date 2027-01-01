class_name RoadLife
extends CityLife
## 길에서 만난 사람과 나누는 말. 처음에는 지나가는 인사, 다시 물으면 숨은 곳의 소문, 그다음은 다시 만난 인사를 한다.
## 말은 roads/talk/<모습>/에 있고 art/roads/voices.py가 만든다.

const WORDS := "res://roads/talk/%s/%s"

var _hinted := {}                # 모습: 숨은 곳을 말해 준 날


func _ready() -> void:
	super()
	remove_from_group("city")


func _lines_of(one: Crowd.Walker) -> Dictionary:
	if one.stall >= 0:                # 장터의 장사꾼은 큰 도시의 가판과 같은 말로 흥정한다
		return super(one)
	var who := Crowd.LOOKS[one.look]
	if not _lines.has(who + "@"):
		_lines[who + "@"] = load(WORDS % [who, who + ".json"]).data
		_mouths[who + "@"] = load(WORDS % [who, who + "_mouth.json"]).data
	return _lines[who + "@"]


func _utter(one: Crowd.Walker, key: String) -> void:
	if one.stall >= 0:
		super(one, key)
		return
	var who := Crowd.LOOKS[one.look]
	var person := one.body.person
	person.feel = {"stuck": "care", "ambush": "fear", "hurt": "pain", "trap": "fear", "purse": "sad"}.get(key.get_slice("_", 0), "joy") if not key.contains("thanks") else "joy"
	person.cheer = -0.5 if person.feel in ["fear", "pain", "sad"] else 0.4
	if not one.fallen and PersonActs.SUITS.has(person.feel):
		person.act(PersonActs.SUITS[person.feel].pick_random())
	person.talk(load(WORDS % [who, key + ".ogg"]), _mouths[who + "@"][key])


func _title(one: Crowd.Walker) -> String:
	if Crowd.LOOKS[one.look] in Crowd.GUARD:
		return "거리를 도는 경비병" if (crowd as RoadFolk).in_town else "길을 도는 경비병"
	if one.stall >= 0:
		return super(one)
	if (crowd as RoadFolk).in_town:
		return "다리 도시 사람"
	return {"led": "마부", "event": "길에서 만난 사람"}.get(one.doing, "나그네")


func _word_for(one: Crowd.Walker) -> String:
	var who := Crowd.LOOKS[one.look]
	if (crowd as RoadFolk).in_town:
		return "again" if one.spoken == 2 else "rain" if Weather.is_raining() and randf() < 0.3 else "town"
	if one.spoken == 1 and int(_hinted.get(who, -9)) != Day.count:
		_hinted[who] = Day.count
		return "hint"
	if one.spoken >= 1:
		return "again"
	if Weather.is_raining() and randf() < 0.6:
		return "rain"
	if Day.night > 0.5 and randf() < 0.7:
		return "night"
	return "road"


func _label() -> String:
	if _near == null or (_near.doing == "event" and not _near.next.begins_with("talk")):
		return ""
	return super()


func _greet() -> void:
	if _near != null and _near.doing == "event":
		(crowd as RoadFolk).events.spoken_to(_near)
		return
	super()


## 스쳐 지나가며 먼저 인사한다
func _call_out(delta: float, eye: Vector3) -> void:
	_chirp -= delta
	if _chirp > 0.0 or _is_someone_talking():
		return
	_chirp = 0.6
	for one in crowd.walkers:
		if one.body != null and one.doing in ["walk", "led"] and not one.fallen and one.spoken == 0 and eye.distance_to(_face_of(one)) < 3.4 and _player.is_facing(_face_of(one)) and randf() < 0.22:
			_say(one, _word_for(one), false)
			_chirp = randf_range(20.0, 45.0)
			return


func say(one: Crowd.Walker, topic: String, held := false) -> void:
	if one.body != null and _lines_of(one).has(topic):          # 그 말이 녹음되지 않은 모습은 잠자코 있는다
		_say(one, topic, held)


## 이 사람이 아직 말하는 중인가
func is_saying(one: Crowd.Walker) -> bool:
	return one.body != null and one.body.person.is_talking()


func cry(one: Crowd.Walker, topic: String) -> void:
	if one.body != null and topic == "pain":
		if _with == one:
			_part()
		one.body.person.gesture("startle")


func let_go(one: Crowd.Walker) -> void:
	if _with == one:
		_part()


func part_now() -> void:
	if is_node_ready():
		_part()
	_near = null


func alarm() -> void:
	_part()


func see_blade() -> void:
	pass


func see_fire(_from: Vector3) -> void:
	pass
