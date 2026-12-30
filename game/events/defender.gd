class_name Defender
extends Guest
## 고블린에 맞서는 주민. 가까운 고블린에게 달려가 내리치고, 크게 다치면 물러난다.

const RUN := 2.6
const TORCH := ["valter", "luka", "hagen"]       ## 횃불을 들고 나오는 사람
const REACH := 1.75
const BLOW := 0.17               ## 고블린에게 한 번 맞았을 때 다치는 만큼
const ENOUGH := 0.6             ## 이만큼 맞으면 다쳐서 물러난다

var raid: Raid
var foe: Raider
var might := 1.0

var _spear: Polearm              # 깃발을 정한 뒤로 창을 들고 나서는 사람
var _ache := 0.0                 # 이 싸움에서 맞은 만큼
var _swing := 1.0
var _plan := 0.0


func call_in(one: PersonErrand, at_once: bool) -> void:
	super(one, at_once)
	if who in TORCH:
		var torch := Torch.new()
		torch.setup(body)
		tool = torch
		body.add_child(torch)
	elif Flags.fighters().has(who):
		for held in body.get_children():
			if held is Polearm and not held.is_queued_for_deletion():
				_spear = held
		if _spear == null:
			_spear = Polearm.new()
			_spear.setup(body)
			tool = _spear
			body.add_child(_spear)


func arrive(at_once := false) -> void:
	super(at_once)
	body.walk.speed = RUN


func fight(delta: float) -> void:
	if errand.guest != self or errand._talk.harm.is_out():
		return
	_swing -= delta
	_plan -= delta
	if foe == null or not is_instance_valid(foe) or foe.is_out():
		foe = null
		return
	var me: Node3D = body.owner
	var them := foe.global_position
	var away := Vector2(them.x - me.global_position.x, them.z - me.global_position.z).length()
	errand._going = false
	here = true
	if away < REACH + _longer():
		body.walk.stop()
		errand._look_at = them
		body.walk.face(them)
		if _swing <= 0.0 and foe.state != "down":
			_swing = randf_range(2.2, 3.2)
			_strike()
	elif _plan <= 0.0:
		_plan = 0.5
		body.walk.speed = RUN
		body.walk.go([them] as Array[Vector3] if away < 6.0 else PersonErrand.way_between(me.global_position, them))
	errand._look_at = them


## 창을 들면 그만큼 멀리 닿는다
func _longer() -> float:
	return 0.45 if is_instance_valid(_spear) else 0.0


func _strike() -> void:
	var aim := foe
	if is_instance_valid(_spear):
		_spear.thrust()
	else:
		body.gesture("strike" if body._moves.has("strike") else "hoe" if body._moves.has("hoe") else "hammer")
	await body.get_tree().create_timer(0.36).timeout
	if is_instance_valid(aim) and errand.guest == self and body.owner.global_position.distance_to(aim.global_position) < REACH + _longer() + 0.5 and not aim.is_out():
		aim.last_by = who
		aim.cut(body.owner.global_position, might, false)


## 고블린에게 맞았다. 가끔은 막아 낸다
func struck_by(one: Raider) -> void:
	if randf() < 0.35:
		body.gesture("startle")
		return
	_ache += BLOW
	if _ache < ENOUGH:
		body.gesture("startle")
		errand._talk.shout("pain")
	else:
		errand._talk.harm.hit(_ache * 0.8, "goblin", one.chest())
