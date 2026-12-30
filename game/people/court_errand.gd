class_name CourtErrand
extends PersonErrand
## 성에 사는 네 사람의 자리. 성 안을 불러온 동안에만 있고, 때와 나라의 주인에 따라 앉고 서는 곳이 달라진다.
## 자리는 성의 그림(art/castle)으로 적는다: at 서는 곳, look 보는 곳, seat 앉는 자리, sit 앉는 판의 높이, step 발을 얹는 걸상의 높이, arm 손을 얹는 팔걸이[옆, 높이, 앞], z 바닥의 높이.

const PEOPLE := ["julian", "hartmann", "ottilie", "siegrid"]
const DAIS := 0.54
const PLACES := {
	"throne": {at = [0.0, 23.55], look = [0.0, 10.0], seat = [0.0, 24.36], sit = 0.55, step = 0.135, arm = [0.465, 0.862, 0.10], z = DAIS, do = ["loosen", "nod"]},
	"red": {at = [2.55, 21.95], look = [0.2, 14.0], seat = [2.95, 22.60], sit = 0.455, arm = [0.435, 0.772, 0.10], z = DAIS, do = ["loosen", "nod", "explain"]},
	"desk": {at = [9.05, 20.35], look = [9.0, 22.4], do = ["nod", "loosen"]},
	"window": {at = [7.45, 21.05], look = [8.9, 22.4], do = ["loosen", "nod"]},
	"fire": {at = [4.05, 14.3], look = [5.6, 13.0], do = ["loosen", "nod"]},
	"head": {at = [-3.35, 14.75], look = [-3.35, 8.0], do = ["nod", "explain"]},
	"side": {at = [-1.55, 12.6], look = [-3.4, 11.0], do = ["explain", "nod"]},
	"door": {at = [1.75, 2.6], look = [0.0, 1.0], do = ["nod", "loosen"]},
	"table": {at = [-1.55, 8.4], look = [-3.3, 8.6], do = ["wipe", "nod"]},
	"step": {at = [-1.75, 19.55], look = [0.4, 6.0], do = ["loosen", "nod"]},
	"beat": {at = [3.6, 19.0], look = [0.0, 8.0], do = ["loosen"]},
	"beat2": {at = [-3.7, 17.9], look = [-3.2, 6.0], do = ["loosen"]},
	"beat3": {at = [3.1, 19.5], look = [4.5, 22.0], do = ["loosen"]},
	"study_door": {at = [5.0, 17.55], look = [1.0, 14.0], do = ["loosen", "nod"]},
}

var place := ""                  ## 지금 있는 자리
var _hall: Node3D                # 자리를 잡은 성
var _frames := 0
var _fidget := 5.0
var _model: Node3D
var _beat := 0
var _worn: Array[Node3D] = []    # 몸에 지닌 것


static func is_court(who: String) -> bool:
	return who in PEOPLE


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_model = owner.get_node("Model")
	_usual = 1.0
	_worn = Regalia.dress(body, owner.who)
	CourtDress.hang(body, owner.who)
	_show(false)


func is_set() -> bool:
	return super() and _hall != null


func can_come() -> bool:
	return false


func can_join() -> bool:
	return false


func start_day() -> void:
	_hall = null


func take_shelter() -> void:
	pass


func flee(_how_long: float) -> void:
	pass


func _show(on: bool) -> void:
	owner.visible = on
	if owner.who == "julian":        # 밤의 망루에는 왕관을 두고 온다. 공작이 다스리면 왕관은 서랍에 있다
		for thing in _worn:
			thing.visible = not Castle.aloft and not Throne.is_ruled_by("duke")
	owner.get_node("Solid/Shape").set_deferred("disabled", not on)


func _process(delta: float) -> void:
	if _body == null or Castle.here == null:
		return
	if Council.here != null and Council.here.has(owner.who):      # 회의와 망루에서는 그쪽이 자리를 정한다
		_body_turn(delta)
		return
	if not Castle.within or Castle.here.hall == null:
		if owner.visible:
			_talk.stop_short()
			_leave_seat()
			_show(false)
		_hall = null
		_frames = 0
		return
	if _hall != Castle.here.hall:
		_frames += 1
		if _frames < 2:
			return
		_hall = Castle.here.hall
		_settle(where())
		return
	if place == "":
		return
	super(delta)


## 회의를 하는 동안에도 말하는 사람 쪽으로 몸을 돌린다
func _body_turn(_delta: float) -> void:
	if not _body.walk.is_seated() and not _going:
		_body.walk.face(_look_at)


## 이 사람이 지금 있을 자리. 성에 없으면 빈 글
func where() -> String:
	var time := Throne.hour()
	var early := time in ["dawn", "morning"]
	match owner.who:
		"julian":
			if Throne.is_ruled_by("duke"):
				return "window" if early else "desk"
			if Throne.is_ruled_by("towns"):
				return "desk" if early else "head"
			return "desk" if early or time == "dusk" else "throne"
		"hartmann":
			if Throne.is_ruled_by("king"):
				return ""
			if Throne.is_ruled_by("duke"):
				return "throne"
			if Throne.is_ruled_by("towns"):
				return "fire"
			return "" if time == "dusk" else "red"
		"ottilie":
			return "table" if time == "dusk" or Throne.is_ruled_by("towns") else "door"
		"siegrid":
			if Throne.is_ruled_by("duke"):
				return "study_door"
			return "beat" if time == "dusk" else "step"
	return ""


## 그 자리에 벌써 와 있는 것으로 한다
func _settle(name: String) -> void:
	place = name
	_going = false
	_leave_seat()
	_show(name != "")
	if name == "":
		return
	_model.visible = true
	put(PLACES[name])
	_stay = _long()


func put(at: Dictionary) -> void:
	var spot := _spot.bind(at.get("z", 0.0))
	var stand: Vector3 = spot.call(at.at)
	_look_at = spot.call(at.look)
	_leave_seat()
	_body.walk.stop()
	_body.walk.stand_at(stand + Vector3.UP * 0.1, atan2(_look_at.x - stand.x, _look_at.z - stand.z))
	_sit_down(at, spot, true)


static func _spot(at: Array, z: float) -> Vector3:
	return Castle.spot(at[0], at[1], z)


func _long() -> float:
	return randf_range(5.0, 7.0) if place.begins_with("beat") else 40.0


func _wait(delta: float) -> void:
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(9.0, 18.0)
		if not _body.is_moving() and not _talk.is_busy():
			_body.gesture(PLACES[place].do.pick_random())


## 해 질 녘에 지크리트는 계단 앞을 오간다. 공작의 상을 등질 때가 있다
func _next() -> void:
	if place.begins_with("beat"):
		place = {"beat": "beat2", "beat2": "beat3", "beat3": "beat"}[place]
		var path: Array[Vector3] = [Castle.spot(PLACES[place].at[0], PLACES[place].at[1])]
		_go(path, Castle.spot(PLACES[place].look[0], PLACES[place].look[1]))
	else:
		_stay = 40.0


func _reached() -> void:
	_stay = _long()


## 그 자리를 보고 있는가
func sees(point: Vector3) -> bool:
	var way: Vector3 = point - owner.global_position
	way.y = 0.0
	return owner.visible and way.length() < 9.0 and Vector3(sin(_body.walk.heading()), 0, cos(_body.walk.heading())).dot(way.normalized()) > 0.1
