class_name Porter
extends Node3D
## 짐 나르기. 핀이 하루에 세 번까지 짐을 맡긴다. 뛰면 쏟아지거나 깨지고, 성하게 갖다 놓을수록 품삯이 많다.

const JOBS := {
	"water": {from = Vector3(-1.35, 0, 28.75), to = Vector3(-4.52, 0, -8.42), inn = true, take = "물통 들기", who = "innkeeper"},
	"crate": {from = Vector3(3.55, 0, 25.6), to = Vector3(-2.55, 0, -7.35), inn = false, take = "그릇 상자 들기", who = "baker"},
	"apples": {from = Vector3(5.35, 0, 14.55), to = Vector3(-2.45, 0, -7.98), inn = false, take = "사과 바구니 들기", who = "baker"},
}
const ORDER := ["water", "crate", "apples"]
const MOST := 3                  ## 하루에 맡기는 짐
const PAY := [[0.85, 3], [0.50, 2], [0.12, 1]]      ## 남은 만큼의 품삯

var _day := -1
var _count := 0                  # 오늘 나른 짐
var _job := ""                   # 맡은 짐
var _load: Load                  # 나르는 중이거나 내려놓은 짐
var _carried := false
var _start: Spot
var _goal: Spot
var _left: Load                  # 다 나른 짐. 플레이어가 자리를 뜨면 치운다


func _ready() -> void:
	add_to_group("porter")
	add_to_group("carriers")
	_start = Spot.new(Vector3.ZERO, 2.1, func() -> String: return JOBS[_job].take if _job and not _carried and not _player().is_holding() else "")
	_start.used.connect(_lift)
	add_child(_start)
	_goal = Spot.new(Vector3.ZERO, 2.4, func() -> String: return "여기에 놓기" if _carried else "")
	_goal.always = _is_near_goal     # 어디에 둘지 헤매지 않게, 가까이 오면 어디를 보든 단추가 뜬다
	_goal.used.connect(_deliver)
	add_child(_goal)
	Memory.keep(self, "porter")


func remember() -> Dictionary:
	var kept := {day = _day, count = _count, job = _job}
	if _load != null:
		var at := _load.global_position if not _carried else _player().global_position
		kept.merge({x = at.x, y = at.y, z = at.z, health = _load.health, carried = _carried})
	return kept


func recall(kept: Dictionary) -> void:
	_day = int(kept.get("day", -1))
	_count = int(kept.get("count", 0))
	if not JOBS.has(kept.get("job", "")):
		return
	_job = kept.job
	_load = Load.new(_job)
	_load.health = kept.get("health", 1.0)
	add_child(_load)
	_load.global_position = Vector3(kept.get("x", 0.0), kept.get("y", 0.0), kept.get("z", 0.0))
	_mark()
	if kept.get("carried", false):
		_lift.call_deferred()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)


## 지금 맡은 짐. 없으면 빈 글
func job() -> String:
	return _job


## 수첩에 적을 약속
func promises() -> Array:
	if _job == "":
		return []
	var name: String = {"water": "물통", "crate": "그릇 상자", "apples": "사과 바구니"}[_job]
	return [{key = "porter", title = "%s 나르기" % name, from = "심부름꾼 핀", ready = _carried, goal = ("place inn" if JOBS[_job].who == "innkeeper" else "place bakery") if _carried else "place " + {"water": "guild", "crate": "pots", "apples": "fruit"}[_job],
		text = "%s에 가져다 놓자. 뛰면 쏟아지거나 깨진다." % ("여관" if JOBS[_job].who == "innkeeper" else "빵집") if _carried else "핀이 맡긴 짐이다. 성하게 옮길수록 품삯이 많다."}]


func has_more() -> bool:
	return _day != Day.count or _count < MOST


## 핀이 다음 짐을 맡긴다. 무엇인지 돌려준다
func give() -> String:
	if _day != Day.count:
		_day = Day.count
		_count = 0
	_job = ORDER[(_count + Day.count) % ORDER.size()]
	_load = Load.new(_job)
	add_child(_load)
	_load.global_position = _floor_at(JOBS[_job].from)
	_load.rotation.y = randf_range(-0.4, 0.4)
	_mark()
	return _job


func _mark() -> void:
	_start.global_position = _load.global_position + Vector3(0, 0.3, 0)
	var place: Dictionary = JOBS[_job]
	var to: Vector3 = Place.INN * place.to if place.inn else place.to
	_goal.position = to + Vector3(0, 0.35, 0)


## 그 자리의 바닥
func _floor_at(at: Vector3, above := 1.4) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, above, 0), at - Vector3(0, 3, 0))
	var player := _player()
	if player != null:
		query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else at


func _is_near_goal() -> bool:
	if not _carried:
		return false
	var at: Vector3 = _player().global_position
	return at.distance_to(_goal.position) < 2.6 and Place.is_together(at, _goal.position)


func _lift() -> void:
	if _carried or _load == null:
		return
	_carried = true
	_load.lift(_player())


func _process(_delta: float) -> void:
	if _carried and _player().wounds.fallen:
		put_down()
	if _left != null and Place.of(_player().global_position) == "street":
		_left.queue_free()
		_left = null


## 가던 길에 앞쪽 바닥에 내려놓는다
func put_down() -> void:
	if not _carried:
		return
	_carried = false
	var player := _player()
	var ahead: Vector3 = player.global_position - player.global_basis.z * 0.62
	# 벽 너머에 놓이지 않게, 막혔으면 발밑에 둔다
	var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.6, 0), ahead + Vector3(0, 0.6, 0) - player.global_basis.z * 0.25)
	query.exclude = [player.get_rid()]
	if get_world_3d().direct_space_state.intersect_ray(query):
		ahead = player.global_position
	_load.put_down(self, _floor_at(ahead, 0.7))
	_mark()


func _deliver() -> void:
	if not _carried:
		return
	var place: Dictionary = JOBS[_job]
	var health := _load.health
	_carried = false
	_load.put_down(self, _floor_at(_goal.position, 0.5))
	if _left != null:
		_left.queue_free()
	_left = _load
	_load = null
	_job = ""
	_count += 1
	var pay := 0
	for step: Array in PAY:
		if health > step[0]:
			pay = step[1]
			break
	await get_tree().create_timer(0.9).timeout
	if pay > 0:
		Purse.gain(pay)
	else:
		_tell("남은 것이 거의 없다. 품삯은 받지 못했다.")
	Bonds.add("finn", "work")
	get_tree().call_group("notebook", "learn", "carry")
	get_tree().call_group(place.who, "remark_on", "load_good" if health > PAY[1][0] else "load_bad")
