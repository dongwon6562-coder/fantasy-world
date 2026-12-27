class_name BakerErrand
extends PersonErrand
## 빵집 주인의 일. 문 앞을 지키다가 가끔 가게에 들어가 선반을 살피고, 새 빵을 들고 나와 술통 위에 올린다.

const POST := Vector3(-0.58, 0, -9.05)
const POST_LOOK := Vector3(0.33, 0, -7.27)
const OUTSIDE := Vector3(-1.15, 0, -9.52)       ## 문 앞
const SHELF := Vector3(-4.05, 0, -10.95)
const STAND := Vector3(-0.72, 0, -8.55)         ## 술통 옆
const HAND := Vector3(0.02, -0.11, 0.05)         ## 오른손에서 본, 든 빵의 자리

var doing := "post"
var _door: Door
var _hand: Node3D
var _loaf: Bread


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_hand = _body.add_holder("right_hand", HAND)
	_body.walk.stand_at(POST, atan2(POST_LOOK.x - POST.x, POST_LOOK.z - POST.z))
	_look_at = POST_LOOK
	_stay = randf_range(50.0, 80.0)
	Memory.keep(self, "baker_errand")


## 기억을 되살리면 문 앞에서 시작한다. 들고 나오던 빵은 이미 올려 둔 것으로 한다
func remember() -> Dictionary:
	return {loaf = _loaf != null}


func recall(kept: Dictionary) -> void:
	if kept.get("loaf", false):
		get_tree().call_group.call_deferred("bread_stand", "add_loaf")


func is_at_post() -> bool:
	return doing == "post" and not _going


## 늑대가 돌아갈 때까지 가게 안에 있는다
func take_shelter() -> void:
	_stay = minf(_stay, 1.0)
	if doing == "return" and not _going:
		doing = "post"


func _is_unsafe() -> bool:
	var wolf: Wolf = get_tree().get_first_node_in_group("wolf")
	return wolf.is_here() or _scared > 0.0


## 밤에 가게로 피해 있었어도 아침이면 문 앞에 나와 있다
func start_day() -> void:
	if doing == "post" or _talk.is_busy():
		return
	dismiss()
	if _loaf != null:
		_put_loaf()
	if _door != null:
		_door.held = false
	_going = false
	_paused = false
	doing = "post"
	_scared = 0.0
	_body.walk.stand_at(POST, atan2(POST_LOOK.x - POST.x, POST_LOOK.z - POST.z))
	_look_at = POST_LOOK
	_stay = randf_range(50.0, 80.0)


func can_come() -> bool:
	return super() and is_at_post()


func go_back() -> void:
	doing = "post"
	_go(way_between(owner.global_position, POST), POST_LOOK)


func get_up() -> void:
	super()
	doing = "return"
	_stay = 0.0


func _next() -> void:
	if _door == null:
		_door = get_tree().get_first_node_in_group("bakery_door")
	match doing:
		"post":
			if _talk.is_busy() or _talk.partner != null or (_is_expecting() and not _is_unsafe()):
				_stay = 4.0
				return
			if not _is_unsafe():
				(_talk as BakerTalk).excuse_himself()
			doing = "go_in"
			_go([OUTSIDE], OUTSIDE + Vector3(-3, 0, 0))
		"go_in":
			if _pass_door():
				doing = "shelf"
				_go([Vector3(-2.75, 0, -9.55), Vector3(-3.7, 0, -10.0), SHELF], SHELF + Vector3(-0.25, 0, -2))
		"shelf":
			_door.held = false
			if _is_unsafe():
				_stay = 3.0
				return
			_take_loaf()
			doing = "go_out"
			_go([Vector3(-3.7, 0, -10.0), Vector3(-2.95, 0, -9.55)], Vector3(0, 0, -9.5))
		"go_out":
			if _pass_door():
				doing = "stand"
				_go([OUTSIDE, STAND], Vector3(-1.36, 0, -8.35))
		"stand":
			_door.held = false
			_put_loaf()
			doing = "return"
		"return":
			doing = "post"
			_go([POST], POST_LOOK)


func _reached() -> void:
	match doing:
		"shelf":
			_stay = 12.0
			_door.held = false
			_body.gesture("wipe")
		"stand":
			_stay = 0.9
			_body.gesture("offer")
		"post":
			_stay = randf_range(75.0, 130.0)
		_:
			_stay = 0.0


## 문을 열고, 다 열렸으면 참
func _pass_door() -> bool:
	_door.held = true
	_door.open()
	return _door.openness > 0.8


## 손님이 이쪽으로 오고 있다
func _is_expecting() -> bool:
	return get_tree().get_nodes_in_group("errands").any(func(other: PersonErrand) -> bool: return other is NeighborErrand and other.doing in ["buy", "talk"])


func _take_loaf() -> void:
	_loaf = Bread.new()
	_hand.add_child(_loaf)
	for node: VisualInstance3D in _loaf.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2


func _put_loaf() -> void:
	_loaf.queue_free()
	_loaf = null
	get_tree().call_group("bread_stand", "add_loaf")
