class_name InnkeeperErrand
extends PersonErrand
## 여관 주인의 일. 계산대 뒤를 지키다가, 상을 닦고 벽난로를 살핀다. 좌표는 여관 건물에서 본 자리다.

const BAR := Vector3(-2.5, 0, -1.52)
const BAR_LOOK := Vector3(-2.3, 0, -5.0)
const WAY_OUT: Array[Vector3] = [Vector3(-0.92, 0, -1.55), Vector3(-0.92, 0, -2.95)]    ## 계산대를 돌아 나오는 길
const TABLE := Vector3(-3.05, 0, -3.20)
const TABLE_LOOK := Vector3(-2.95, 0, -4.2)
const HEARTH := Vector3(-4.55, 0, -6.75)
const HEARTH_LOOK := Vector3(-6.0, 0, -6.85)
const TO_HEARTH: Array[Vector3] = [Vector3(-1.7, 0, -3.1), Vector3(-4.6, 0, -3.25), Vector3(-4.75, 0, -5.3)]
const SLOW := 0.72                ## 무릎이 성치 않아 천천히 걷는다

var doing := "bar"
var _chore_wait := 3.0


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_body.walk.speed = SLOW
	start_day()


## 하루는 늘 계산대 뒤에서 시작한다
func start_day() -> void:
	_going = false
	_body.walk.stop()
	_look_at = _at(BAR_LOOK)
	var post := _at(BAR)
	_body.walk.stand_at(post, atan2(_look_at.x - post.x, _look_at.z - post.z))
	doing = "bar"
	_stay = randf_range(45.0, 80.0)


func get_up() -> void:
	super()
	_look_at = _at(BAR_LOOK)
	doing = "bar"
	_go([_at(BAR)] as Array[Vector3], _look_at)


func _at(point: Vector3) -> Vector3:
	return Place.INN * point


func _walk(points: Array[Vector3], look: Vector3) -> void:
	var path: Array[Vector3] = []
	path.assign(points.map(_at))
	_go(path, _at(look))


func _next() -> void:
	var back: Array[Vector3] = []
	match doing:
		"bar":
			if get_tree().get_first_node_in_group("wolf").is_here():   # 늑대가 문밖에 있으면 자리를 지킨다
				_stay = 5.0
				return
			if randf() < 0.5 or get_tree().get_first_node_in_group("player").is_working():
				doing = "table"
				_walk(WAY_OUT + ([Vector3(-1.7, 0, -3.0), TABLE] as Array[Vector3]), TABLE_LOOK)
			else:
				doing = "hearth"
				_walk(WAY_OUT + TO_HEARTH + ([HEARTH] as Array[Vector3]), HEARTH_LOOK)
			return
		"table":
			back = [Vector3(-1.7, 0, -3.0)]
		"hearth":
			back = TO_HEARTH.duplicate()
			back.reverse()
	doing = "bar"
	var in_way := WAY_OUT.duplicate()
	in_way.reverse()
	_walk(back + in_way + ([BAR] as Array[Vector3]), BAR_LOOK)


func _reached() -> void:
	_chore_wait = 0.4
	match doing:
		"bar": _stay = randf_range(60.0, 110.0)
		"table": _stay = 13.0
		"hearth": _stay = 16.0


## 자리마다 어울리는 일을 한다
func _wait(delta: float) -> void:
	_chore_wait -= delta
	if _chore_wait > 0.0 or _body.is_moving() or _talk.is_busy():
		return
	_chore_wait = randf_range(5.0, 11.0) if doing == "bar" else randf_range(1.0, 2.0)
	_body.gesture({"bar": ["wipe", "wipe", "loosen"].pick_random(), "table": "loosen", "hearth": "warm"}[doing])
