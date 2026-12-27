class_name Raider
extends Brute
## 밤에 마을로 쳐들어온 고블린. 가판의 물건을 훔쳐 등에 지고 달아나려 하고, 막아서는 사람에게는 덤빈다.
## 플레이어를 가까이에서 보거나 맞으면 Brute의 싸움으로 넘어갔다가, 놓치면 다시 훔치러 간다.

signal escaped                    ## 훔친 것을 지고 마을을 빠져나갔다

const TAKE := 3.2                 ## 가판을 뒤지는 시간
const SEE := 6.5                  ## 이보다 가까운 플레이어에게만 덤빈다
const HUNTERS := 2              ## 한꺼번에 플레이어에게 덤비는 수. 때리면 더 늘어난다
const REACH := 1.55
const RUSH := 2.7

var job := "come"                 ## come 가판으로 가는 중, take 뒤지는 중, haul 지고 달아나는 중, brawl 막아선 사람과 싸우는 중
var goal := Vector3.ZERO          ## 노리는 가판의 앞
var look := Vector3.ZERO
var way_out := Vector3.ZERO
var loot: Node3D
var foe: Guest                    ## 맞붙은 주민
var last_by := ""                ## 마지막으로 때린 사람: player, 또는 주민의 이름
var _took := 0.0
var _pause := 1.0
var _hit_foe := false
var _calm := 0.0                  # 싸움에서 막 물러나 플레이어를 잊은 동안


func _is_hunting_ground(at: Vector3) -> bool:
	return Place.of(at) == "street" and at.z > -45.0


func _leash() -> float:
	return 200.0


func _reach_of_sight() -> float:
	return SEE


func _idle(delta: float) -> void:
	_calm -= delta
	if _calm <= 0.0 and band.living().filter(func(one: Brute) -> bool: return one.state != "idle").size() < HUNTERS:
		_watch(delta)
		if state != "idle":
			return
	_chatter(delta)
	if foe != null and (not foe.is_free() or foe.body.owner.global_position.distance_to(global_position) > 6.0):
		foe = null
	if foe != null and loot == null:
		job = "brawl"
		_brawl(delta)
		return
	if job == "brawl":
		job = "come"
	match job:
		"come":
			if _go_to(goal, RUSH):
				job = "take"
				_took = 0.0
				_walk().stop()
		"take":
			_walk().face(look)
			_took += delta
			_walk().low = 0.10 * absf(sin(_took * 5.0))
			if _took > TAKE:
				_walk().low = 0.0
				_pick_up()
		"haul":
			if _go_to(way_out, RUSH * 0.92):
				escaped.emit()
				gone.emit(false)
				queue_free()


## 골목과 광장의 길을 따라 간다. 닿으면 참
func _go_to(to: Vector3, speed: float) -> bool:
	if _flat(to - global_position).length() < 0.7:
		return true
	if not _walk().is_going():
		_walk().speed = speed
		_walk().go(PersonErrand.way_between(global_position, to))
	return false


func _pick_up() -> void:
	job = "haul"
	loot = Node3D.new()
	loot.add_child(Kit.piece("basket", "loads"))
	loot.add_child(Kit.piece("apples", "loads"))
	var hold := body.body.add_holder("spine_3", Vector3(0.0, 0.02, -0.17))
	hold.add_child(loot)
	loot.rotation = Vector3(-0.35, 0, 0)
	loot.scale = Vector3.ONE * 0.85
	_walk().stop()
	body.speak("goblin_laugh", 4.0)


## 지고 있던 것을 떨어뜨린다. 물건은 주인에게 돌아간다
func drop_loot() -> void:
	if loot == null:
		return
	loot.reparent(get_parent())
	var at := global_position - _ahead() * 0.5
	loot.scale = Vector3.ONE
	var fall := loot.create_tween()
	fall.tween_property(loot, "global_position", at + Vector3.UP * 0.02, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(loot, "rotation", Vector3(0.0, randf() * TAU, 0.12), 0.35)
	loot = null
	job = "come"


# ---------------------------------------------------------------- 주민과의 싸움
func _brawl(delta: float) -> void:
	var them: Vector3 = foe.body.owner.global_position
	var way := _flat(them - global_position)
	_pause -= delta
	if way.length() > REACH:
		if not _walk().is_going() or fmod(_time, 0.5) < delta:
			_walk().speed = RUSH
			_walk().go([them - way.normalized() * 0.9] as Array[Vector3])
		return
	_walk().stop()
	_walk().face(them)
	if _pause <= 0.0 and absf(_off(way)) < 0.6 and not body.is_swinging():
		_pause = randf_range(2.0, 3.4)
		_hit_foe = true
		body.swing("chop" if randf() < 0.6 else "sweep")
		_say("bark", 1.0)


func _on_struck() -> void:
	if not _hit_foe:
		super()
		return
	_hit_foe = false
	if state == "idle" and foe != null and foe.body.owner.global_position.distance_to(global_position) < REACH + 0.5:
		foe.struck_by(self)


func _give_up() -> void:
	super()
	_calm = 4.0


func _go_back(_delta: float) -> void:
	_begin("idle")


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if from.distance_to(_player.global_position) < 0.6:
		last_by = "player"
	elif state in ["idle", "back"]:
		power *= 0.5             # 주민과 맞붙은 것은 모르고 맞은 것이 아니다
	return super(from, power, heavy)


func burn(from: Vector3, fire := true) -> void:
	last_by = "player"
	super(from, fire)


func _take(amount: float, from: Vector3, shock: float) -> void:
	drop_loot()
	super(amount, from, shock)


## 밤길에서는 가장 가까운 빠져나갈 길로 달아난다
func _flee() -> void:
	drop_loot()
	if _go_to(way_out, _k.run) or _time > 6.0 and _player_gap().length() > FLED:
		gone.emit(false)
		queue_free()


func _exit_tree() -> void:
	foe = null
