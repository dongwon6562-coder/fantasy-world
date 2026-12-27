class_name Guest
extends RefCounted
## 큰 사건에 불려 나온 주민 한 사람. 그동안 PersonErrand를 대신해 어디에 가서 무엇을 할지 정한다.
## 하는 일(role): table 상에 앉아 먹고 마신다, dance 불가에서 춤춘다, play 악기를 탄다, watch 서서 구경하며 손뼉을 친다,
## keep 놀이판이나 술통을 지킨다, run 아이들이 뛰논다, work 짐을 나른다

const FOND := ["joy", "", "", "laugh"]

var who := ""
var role := ""
var place := {}                  ## at 서는 곳, look 보는 곳. 앉는 자리면 seat, sit, table, mug까지. PersonErrand._seat와 같은 꼴
var here := false                ## 제자리에 닿았다
var errand: PersonErrand
var body: PersonBody
var tool: Node3D                 ## 손에 든 악기
var trail: Array = []            ## 아이들이 뛰어다니는 자리들
var pace := 1.0
var busy := false                ## 춤추는 중이라 말을 걸 수 없다
var gaze := Vector3.INF          ## 올려다보는 곳. 없으면 저마다 하던 대로 본다
var on_beat := Callable()        ## 제자리에 있는 동안 매 프레임 부른다(guest, delta)

var _wait := randf_range(1.0, 6.0)
var _step := 0


func _init(name: String, what: String, where: Dictionary) -> void:
	who = name
	role = what
	place = where


## 그 자리로 부른다. at_once면 벌써 와 있는 것으로 한다
func call_in(one: PersonErrand, at_once: bool) -> void:
	errand = one
	body = one._body
	here = false
	var from: Vector3 = one.owner.global_position
	var indoors: bool = Place.is_indoors(from) or not one.owner.visible
	one.invite(self)
	one.owner.visible = true
	one.owner.get_node("Solid/Shape").set_deferred("disabled", false)
	body.walk.speed = pace
	var goal := spot(place.at)
	if at_once:
		var way := spot(place.look) - goal
		body.walk.stand_at(goal, atan2(way.x, way.z))
		arrive(true)
		return
	if indoors:
		body.walk.stand_at(door(one), 0.0)
	one._go(PersonErrand.way_between(one.owner.global_position, goal), spot(place.look))


## 집 문 앞
static func door(one: PersonErrand) -> Vector3:
	var home: Variant = one.get("home")
	if home is Dictionary and home.has("at"):
		return spot(home.at)
	return NeighborErrand.HOME if one is NeighborErrand else one.owner.global_position


static func spot(at: Array) -> Vector3:
	return Vector3(at[0], 0.0, at[1])


func arrive(at_once := false) -> void:
	here = true
	errand._look_at = spot(place.look)
	if place.has("seat") and errand is ResidentErrand:
		errand._take_seat(at_once)


## 말을 걸거나 달아나느라 자리를 비웠는가
func is_free() -> bool:
	return here and not errand._talk.is_busy() and errand._talk.partner == null and not errand._talk.harm.is_out()


## 제자리에 머무는 동안 매 프레임. 누가 말을 걸고 있으면 부르지 않는다
func be(delta: float) -> void:
	if not here:
		return
	if on_beat.is_valid():
		on_beat.call(self, delta)
	_wait -= delta
	if _wait > 0.0:
		return
	match role:
		"run":
			_step += 1
			_wait = randf_range(0.0, 2.5)
			here = false
			var to: Array = trail[_step % trail.size()]
			var next: Array = trail[(_step + 1) % trail.size()]
			body.walk.speed = randf_range(1.7, 2.3)
			errand._go(PersonErrand.way_between(errand.owner.global_position, spot(to)), spot(next))
		"watch", "keep":
			_wait = randf_range(3.0, 8.0)
			if not body.is_acting() and not body.is_talking():
				body.gesture(["nod", "loosen"].pick_random())
		_:
			_wait = 5.0


## 불려 나온 일이 끝났다
func leave() -> void:
	if body == null:
		return
	body.walk.led = false
	body.walk.low = 0.0
	body.walk.side_way = Vector3.ZERO
	body.walk.speed = errand.get("pace") if errand.get("pace") != null else 1.0
	body.song_at = -1.0
	body.grasp.erase("left")
	body.grasp.erase("right")
	errand._talk.spirits = ""
	if tool != null:
		tool.queue_free()
		tool = null


## 잡았던 손을 놓고 제 발로 선다
func let_go() -> void:
	busy = false
	body.walk.led = false
	body.walk.low = 0.0
	body.walk.side_way = Vector3.ZERO
	if role == "dance":
		body.grasp.erase("left")
		body.grasp.erase("right")


## 고블린에게 맞았다. 싸우러 나온 사람만 맞는다
func struck_by(_one: Raider) -> void:
	pass
