class_name Hauler
extends Guest
## 큰비 때 모래주머니를 나르는 이웃. 더미에서 주머니를 안아 들고 벽으로 가서 쌓고 돌아온다.

const REST := 3.6                ## 더미에서 숨을 고르고 집어 드는 시간
const CHEST := Vector3(0.0, 1.06, 0.33)          ## 안은 주머니의 자리. 키 175cm인 사람의 좌표

var flood: Flood
var _with := false
var _busy_for := REST
var _trips := randi() % 5


func arrive(at_once := false) -> void:
	super(at_once)
	_busy_for = REST if not _with else 1.0


func haul(delta: float) -> void:
	if errand.guest != self:
		return
	_hold()
	if not here or not is_free():
		return
	_busy_for -= delta
	if _busy_for > 0.0:
		body.walk.low = 0.10 * sin(clampf(_busy_for, 0.0, 1.0) * PI)
		return
	body.walk.low = 0.0
	here = false
	var to: Vector3
	if _with:
		_drop()
		flood.add_bag(false)
		_trips += 1
		to = spot(place.at)
		errand._go(SquareRoute.along(errand.owner.global_position, to), spot(place.look))
	else:
		tool = Node3D.new()
		var bag := Flood.bag(_trips)
		bag.position = Vector3(0, -0.06, 0)
		tool.add_child(bag)
		body.skeleton.add_child(tool)
		_with = true
		to = flood.wall_spot(_trips)
		errand._go(SquareRoute.along(errand.owner.global_position, to), flood.wall_at())


## 두 손으로 배 앞에 받쳐 안는다
func _hold() -> void:
	if not _with or tool == null:
		return
	var tall := body.height() / 1.75
	var at := CHEST * tall
	tool.position = at
	for side: String in ["left", "right"]:
		var out := 1.0 if side == "left" else -1.0
		body.grasp[side] = {at = at + Vector3(0.20 * out, -0.03, 0.02), much = 1.0, fist = 0.35}


func _drop() -> void:
	_with = false
	tool.queue_free()
	tool = null
	body.grasp.erase("left")
	body.grasp.erase("right")
