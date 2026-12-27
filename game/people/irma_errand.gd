class_name IrmaErrand
extends PersonErrand
## 숲의 마법사 이르마의 하루. 낮에는 약초밭과 연못가를 오가고, 어두워지거나 비가 오면 고목 집에 들어가 화덕을 본다. 빈터를 떠나지 않는다.

const HOME_NIGHT := 0.45
const STOOL := Vector3(0.55, 0.10, 0.95)         ## 집에서 본 자리
const DOORWAY: Array[Vector3] = [Vector3(0, 0, 3.7), Vector3(0, 0, 2.3), Vector3(0, 0, 1.25)]
const LOOKING := ["loosen", "nod", ""]

var doing := "garden"            ## garden 약초밭, bed 다른 꽃밭, pond 연못가 걸상, hearth 집 안의 걸상, stir 화덕 앞

var _fidget := 5.0
var _hold := 0.0                 # 문을 잡고 있을 시간


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_body.walk.speed = 0.72
	start_day()
	Memory.keep(self, "irma_errand")


func remember() -> Dictionary:
	return {doing = doing}


func recall(kept: Dictionary) -> void:
	_stand(kept.get("doing", "garden"))


func start_day() -> void:
	_stand("hearth" if _wants_in() else "garden")


func take_shelter() -> void:
	if not _is_in(doing):
		_visit("hearth")


func get_up() -> void:
	super()
	_visit("hearth")


func can_come() -> bool:
	return false


func _wants_in() -> bool:
	return Day.night > HOME_NIGHT or Weather.is_raining()


func _is_in(where: String) -> bool:
	return where in ["hearth", "stir"]


## 자리마다: 서는 곳, 보는 곳
func _place(where: String) -> Array:
	var hollow := Hollow.here
	match where:
		"garden": return [Vector3(24.45, 0, -116.75), Vector3(25.6, 0, -115.4)]
		"bed": return [Vector3(25.75, 0, -118.45), Vector3(27.4, 0, -117.6)]
		"pond": return [Vector3(20.25, 0, -122.95), Vector3(18.0, 0, -121.0)]
		"stir": return [hollow.home * Vector3(-0.42, 0, -0.42), hollow.home * HollowHearth.AT]
	return [hollow.home * Vector3(0.25, 0, 0.62), hollow.home * HollowHearth.AT]


func _stand(where: String) -> void:
	doing = where
	_going = false
	var place := _place(where)
	var at: Vector3 = place[0]
	at.y = Hollow.here.home.origin.y + 0.35 if _is_in(where) else Hollow.here.middle.y + 0.4
	_body.walk.stand_at(at, atan2(place[1].x - at.x, place[1].z - at.z))
	_look_at = place[1]
	_reached()
	_settle(true)


## 그곳까지 걸어간다. 집을 드나들 때는 문을 지난다
func _visit(where: String) -> void:
	var path: Array[Vector3] = []
	var home := Hollow.here.home
	if _is_in(where) != _is_in(doing):
		for i in DOORWAY.size():
			path.append(home * DOORWAY[i if _is_in(where) else DOORWAY.size() - 1 - i])
	elif not _is_in(where) and "pond" in [where, doing]:
		path.append(Vector3(22.4, 0, -119.0))
	var place := _place(where)
	path.append(place[0])
	doing = where
	_go(path, place[1])


func _reached() -> void:
	_stay = randf_range(45.0, 90.0)
	_fidget = 3.0
	_settle(false)


## 걸상이 있는 곳에서는 앉는다
func _settle(at_once: bool) -> void:
	var hollow := Hollow.here
	if doing == "pond":
		_body.walk.sit(Vector3(20.55, 0, -123.52), -0.52, 0.45, at_once)
	elif doing == "hearth":
		var way := hollow.home.basis * (HollowHearth.AT - STOOL)
		_body.walk.sit(hollow.home * STOOL, atan2(way.x, way.z), 0.43, at_once)


func _process(delta: float) -> void:
	super(delta)
	if not is_set() or not Hollow.is_built():
		return
	# 문 앞을 지나는 동안에는 문을 열어 둔다
	var own: Vector3 = Hollow.here.home.affine_inverse() * owner.global_position
	var at_door := _going and absf(own.x) < 0.8 and own.z > 0.9 and own.z < 3.9
	_hold = 0.6 if at_door else _hold - delta
	var door := Hollow.here.door
	if at_door and door.openness == 0.0 and not door.held:
		door.held = true
		door.open()
	elif door.held and _hold < 0.0:
		door.held = false


func _wait(delta: float) -> void:
	_fidget -= delta
	if _fidget < 0.0:
		_fidget = randf_range(7.0, 15.0)
		var move: String = LOOKING.pick_random()
		if move and not _talk.is_busy():
			_body.gesture(move)
	if _wants_in() != _is_in(doing):
		_stay = 0.0


func _next() -> void:
	if _wants_in():
		_visit("stir" if doing == "hearth" else "hearth")
	else:
		_visit({"garden": "bed", "bed": "pond"}.get(doing, "garden"))
