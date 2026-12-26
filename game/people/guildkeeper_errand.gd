class_name GuildkeeperErrand
extends PersonErrand
## 길드를 지키는 게르다의 일. 접수대를 지키다가 장부 선반을 살피고 게시판의 종이를 고쳐 붙인다. 자리는 길드 도면으로 적는다.

const DESK := Vector2(-3.75, 9.32)
const DESK_LOOK := Vector2(-3.75, 6.0)
## 하는 일: [가는 길, 서는 자리, 보는 곳, 머무는 시간, 몸짓]
const CHORES := {
	"shelf": [[], Vector2(-5.45, 9.70), Vector2(-7.0, 9.75), 14.0, "wipe"],
	"board": [[Vector2(-1.75, 9.25), Vector2(-0.95, 8.90), Vector2(-0.95, 7.60), Vector2(-3.0, 6.60)], Vector2(-5.72, 5.95), Vector2(-7.0, 5.75), 11.0, "point"],
}

var doing := "desk"
var _wait_for := 3.0


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_body.walk.speed = 0.88
	start_day()


static func _at(point: Vector2) -> Vector3:
	return GuildHall.at(point.x, point.y)


func start_day() -> void:
	_going = false
	_body.walk.stop()
	_look_at = _at(DESK_LOOK)
	var post := _at(DESK)
	_body.walk.stand_at(post, atan2(_look_at.x - post.x, _look_at.z - post.z))
	doing = "desk"
	_stay = randf_range(40.0, 70.0)


func get_up() -> void:
	super()
	doing = "desk"
	_go([_at(DESK)] as Array[Vector3], _at(DESK_LOOK))


func _next() -> void:
	if doing != "desk":
		var back: Array = CHORES[doing][0].duplicate()
		back.reverse()
		doing = "desk"
		_walk(back + [DESK], DESK_LOOK)
		return
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if GuildHall.holds(player.global_position) or get_tree().get_first_node_in_group("wolf").is_here():
		_stay = 12.0            # 손님이 와 있으면 자리를 지킨다
		return
	doing = "board" if randf() < 0.5 else "shelf"
	_walk(CHORES[doing][0] + [CHORES[doing][1]], CHORES[doing][2])


func _walk(points: Array, look: Vector2) -> void:
	var path: Array[Vector3] = []
	path.assign(points.map(_at))
	_go(path, _at(look))


func _reached() -> void:
	_wait_for = 0.5
	_stay = randf_range(50.0, 90.0) if doing == "desk" else CHORES[doing][3]


func _wait(delta: float) -> void:
	_wait_for -= delta
	if _wait_for > 0.0 or _body.is_moving() or _talk.is_busy():
		return
	_wait_for = randf_range(6.0, 13.0) if doing == "desk" else randf_range(2.0, 3.5)
	_body.gesture(["wipe", "nod", "loosen"].pick_random() if doing == "desk" else CHORES[doing][4])
