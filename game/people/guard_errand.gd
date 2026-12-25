class_name GuardErrand
extends ResidentErrand
## 경비병의 하루. 낮에는 광장을 돌고 밤에는 종탑 앞을 지킨다. 사람을 해친 이를 알게 되면 쫓아가 붙잡고,
## 광장에 들어온 늑대와 맞선다.

const CHASE := 2.75              ## 쫓는 빠르기. 온 힘으로 달리면 따돌릴 수 있다
const CATCH := 1.55
const SPOT := 15.0               ## 이 안에서 눈에 띄면 다시 쫓는다
const PATIENCE := 35.0           ## 이만큼 못 보면 돌아간다
const REST := 25.0               ## 놓친 뒤 숨을 돌리는 시간
const BLOW := 0.24
const EVERY := 1.7               ## 내리치는 사이
const GATE := Vector3(0, 0, 8.2)

var night := {}                  ## 밤에 서는 자리
var resisting := false           ## 플레이어가 순순히 잡히지 않았다

var _heard := 0                  # 알고 있는, 값을 치르지 않은 일의 수
var _unseen := 0.0
var _calm := 0.0
var _plan := 0.0
var _swing := 0.0
var _player: Node3D


func _is_bedtime() -> bool:
	return false


## 비가 와도 순찰은 한다
func _is_dry(_i: int) -> bool:
	return true


func start_day() -> void:
	_going = false
	resisting = false
	_body.walk.stop()
	_body.walk.stand_at(_spot(day[0].at), 0.0)
	_settle(0)


## 숨지도 달아나지도 않는다
func take_shelter() -> void:
	pass


func flee(_how_long: float) -> void:
	pass


func get_up() -> void:
	super()
	_calm = 0.0


func _next() -> void:
	if doing == "day" and Weather.is_raining():      # 비를 맞으면서도 다음 자리로 간다
		_visit((_index + 1) % day.size())
		return
	if doing == "day" and Day.night > HOME_NIGHT and Day.part != 3:
		_index = 0
		_go(_way(_spot(night.at)), _spot(night.look))
		return
	super()


func _way(to: Vector3) -> Array[Vector3]:
	var here: Vector3 = owner.global_position
	if here.distance_to(to) < 4.0:
		return [to]
	var inside := SquareRoute.has(here)
	if inside and SquareRoute.has(to):
		return SquareRoute.along(here, to)
	if inside:
		return SquareRoute.along(here, GATE) + PersonRoute.along(GATE, to)
	if SquareRoute.has(to):
		return PersonRoute.along(here, GATE) + SquareRoute.along(GATE, to)
	return PersonRoute.along(here, to)


func _process(delta: float) -> void:
	if _body == null:
		return
	_player = get_tree().get_first_node_in_group("player")
	if _player == null or Village.locking:
		return
	_calm -= delta
	var wolf: Wolf = get_tree().get_first_node_in_group("wolf")
	if doing == "chase":
		_pursue(delta)
		return
	if doing == "fight" or (wolf.is_here() and wolf.visible and SquareRoute.has(wolf.global_position) and wolf.state not in ["flee", "leave"]):
		_fight(wolf, delta)
		return
	var known := Village.unpaid()
	if known > _heard or (known > 0 and _calm <= 0.0 and _sees_player()):
		_heard = known
		_start_chase()
		return
	_heard = known
	super(delta)


func _sees_player() -> bool:
	return owner.global_position.distance_to(_player.global_position) < SPOT and Place.is_together(owner.global_position, _player.global_position) and not Village.witnesses(_player.eye_position(), "").filter(func(who: String) -> bool: return who == Village.GUARD).is_empty()


func _start_chase() -> void:
	doing = "chase"
	_going = false
	_unseen = 0.0
	_plan = 0.0
	_talk.stop_short()
	_body.walk.speed = CHASE
	if owner.global_position.distance_to(_player.global_position) < 24.0:
		(_talk as GuardTalk).shout_halt()


## 잡히지 않겠다고 했다
func resist() -> void:
	resisting = true
	_swing = 1.4
	if doing != "chase":
		doing = "chase"
		_unseen = 0.0
		_body.walk.speed = CHASE


## 놓쳤거나 일이 끝났다. 하던 일로 돌아간다
func calm_down() -> void:
	resisting = false
	_calm = REST
	_going = false
	_visit(0)


func _pursue(delta: float) -> void:
	var walk := _body.walk
	walk.obstacles.clear()
	if _talk.is_busy():
		walk.stop()
		walk.face(_player.global_position)
		return
	if Village.wanted() == "":
		calm_down()
		return
	var hidden := Place.is_indoors(_player.global_position)
	var away: float = Vector2(_player.global_position.x - owner.global_position.x, _player.global_position.z - owner.global_position.z).length()
	_unseen = 0.0 if not hidden and away < SPOT else _unseen + delta
	if _unseen > PATIENCE:
		if away < 24.0:
			(_talk as GuardTalk).shout_lost()
		calm_down()
		return
	_swing -= delta
	if away < CATCH and not hidden:
		walk.stop()
		walk.face(_player.global_position)
		if not resisting:
			(_talk as GuardTalk).arrest()
		elif _swing <= 0.0 and not _player.wounds.fallen:
			_strike()
		return
	_plan -= delta
	if _plan <= 0.0 or not walk.is_going():
		_plan = 0.5
		var goal := _player.global_position
		if hidden:   # 문 앞에서 기다린다
			goal = BakerErrand.OUTSIDE if Place.of(goal) == "bakery" else Wolf.INN_DOOR
		if away > 0.6:
			walk.go(_way(goal))


func _strike() -> void:
	_swing = EVERY
	_body.gesture("strike")
	await get_tree().create_timer(0.36).timeout
	if resisting and is_inside_tree() and owner.global_position.distance_to(_player.global_position) < CATCH + 0.35:
		_player.wounds.hurt(BLOW, owner.global_position + Vector3(0, 1.4, 0), "guard")


## 광장에 들어온 늑대를 쫓는다
func _fight(wolf: Wolf, delta: float) -> void:
	var walk := _body.walk
	walk.obstacles.clear()
	if not wolf.visible or not SquareRoute.has(wolf.global_position) or wolf.state in ["flee", "leave", "gone"]:
		calm_down()
		_calm = 0.0
		return
	doing = "fight"
	_going = false
	walk.speed = CHASE
	_swing -= delta
	_plan -= delta
	if owner.global_position.distance_to(wolf.global_position) < 2.1:
		walk.stop()
		walk.face(wolf.global_position)
		if _swing <= 0.0:
			_swing = EVERY * 1.4
			_body.gesture("strike")
			await get_tree().create_timer(0.36).timeout
			if is_inside_tree() and doing == "fight" and owner.global_position.distance_to(wolf.global_position) < 2.6:
				wolf.burn(owner.global_position, false)
	elif _plan <= 0.0:
		_plan = 0.5
		walk.go(_way(wolf.global_position))
