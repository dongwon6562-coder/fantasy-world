class_name CampRaid
extends Node3D
## 습격의 밤. 장군을 따르는 들의 고블린이 강가의 천막을 뒤져 식구들을 끌어내려 한다. 도르그는 망치를 들고 맞서고, 나머지는 천막에 숨는다.
## 셋 넘게 털리면 진 것이다. 내가 자리를 떠나도 진다.

signal finished(won: bool)

const COUNTS := [4, 6, 8]        ## 싸움의 세기마다 오는 수
const HARD := 1.25
const FROM := [Vector2(-34, -30), Vector2(-42, 3), Vector2(6, -44)]      ## 들어오는 쪽. 천막터에서 잰 자리
const GOALS := [[Vector2(-3.7, -2.0), Vector2(-5.2, -2.6)], [Vector2(-1.0, -4.6), Vector2(-1.4, -6.4)], [Vector2(3.0, -4.1), Vector2(3.9, -5.6)], [Vector2(-4.8, 2.5), Vector2(-6.4, 3.0)]]
## 천막터를 두른 목장 울타리. 강 쪽은 트여 있고, 문은 한 칸이 빈 자리다
const FENCE := [Vector2(1195.6, -312.2), Vector2(1199.0, -331.5), Vector2(1199.2, -354.0), Vector2(1224.0, -351.0), Vector2(1240.0, -350.0), Vector2(1240.0, -311.2), Vector2(1212.0, -311.2)]
const GATES := [Vector2(1198.5, -340.2), Vector2(1207.2, -354.6), Vector2(1209.0, -311.0)]
const LONGEST := 180.0
const LEFT := 75.0               ## 이보다 멀어지면 버리고 간 것으로 친다

static func is_inside(at: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), PackedVector2Array(FENCE))


## 울타리를 넘어야 하면 가까운 문으로 돌아간다
static func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	if is_inside(from) == is_inside(to):
		return EnvoyCamp.path(from, to)
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var gate: Vector2 = GATES[0]
	var outer := a if not is_inside(from) else b
	for one: Vector2 in GATES:
		if one == GATES[2] and outer.y < -311.0:      # 북쪽 문은 북쪽에서 온 놈만 쓴다
			continue
		if a.distance_to(one) + one.distance_to(b) < a.distance_to(gate) + gate.distance_to(b):
			gate = one
	# 문 앞에 똑바로 섰다가 지나간다
	var through: Vector2 = [Vector2(2.2, 0), Vector2(0, 2.2), Vector2(0, -2.2)][GATES.find(gate)]
	if is_inside(from):
		through = -through
	var before := gate - through
	var after := gate + through
	var steps := EnvoyCamp.path(from, Wilds.on(before.x, before.y))
	steps.append_array(EnvoyCamp.path(Wilds.on(after.x, after.y), to))
	return steps


## 천막을 터는 고블린
class Marauder:
	extends Raider

	const STUCK := 2.5            ## 이만큼 제자리걸음이면 울타리를 짚고 넘는다
	const HOP := 2.4
	var _seen_at := Vector3.INF
	var _still := 0.0
	var _hopping: Tween

	func _is_hunting_ground(at: Vector3) -> bool:
		return Vector2(at.x, at.z).distance_to(EnvoyCamp.MIDDLE) < 60.0 and CampRaid.is_inside(at) == CampRaid.is_inside(global_position)

	func _go_to(to: Vector3, speed: float) -> bool:
		if _flat(to - global_position).length() < 0.8:
			return true
		if _hopping != null and _hopping.is_running():
			return false
		_still += get_process_delta_time()
		if _flat(global_position - _seen_at).length() > 0.7:
			_seen_at = global_position
			_still = 0.0
		elif _still > STUCK:
			_still = 0.0
			_hop(to)
			return false
		if not _walk().is_going():
			_walk().speed = speed
			_walk().go(CampRaid.way(global_position, to))
		return false

	func _hop(to: Vector3) -> void:
		var from := global_position
		var way := _flat(to - from).normalized() * HOP
		var land := Wilds.on(from.x + way.x, from.z + way.z)
		_walk().stop()
		_walk().face(to)
		_hopping = create_tween()
		_hopping.tween_method(func(t: float) -> void:
			_walk().stand_at(from.lerp(land, t), atan2(way.x, way.z))
			global_position = from.lerp(land, t) + Vector3.UP * 1.15 * sin(PI * t), 0.0, 1.0, 0.62)


var stolen := 0
var slain := 0
var _band: Raid.Gang
var _left := 0
var _next := 1.5
var _time := 0.0
var _over := false
var _foes: Array[Marauder] = []
var _player: Node3D
var _files: Ahead
var _dorg: PersonErrand
var _swing := 0.0


func _ready() -> void:
	name = "CampRaid"
	add_to_group("camp_raid")
	_player = get_tree().get_first_node_in_group("player")
	Memory.save()                    # 쓰러지면 돌아올 때
	Memory.keep_before()
	Memory.risky = true
	_files = Ahead.new(PersonLook.needs("goblin") + PackedStringArray(Arms.MODELS))
	_band = Raid.Gang.new()
	add_child(_band)
	_left = COUNTS[Settings.fight]
	_band.total = _left
	_band.coming = _left
	Input.vibrate_handheld(60)
	get_tree().call_group("notice", "tell", "들의 고블린이 천막을 덮친다. 아기 우는 소리가 난다!")
	var talk := get_tree().get_first_node_in_group("dorg") as PersonTalk
	if talk != null and Village.is_well("dorg"):
		_dorg = talk.owner.get_node("Errand")


func _process(delta: float) -> void:
	if _over:
		return
	_time += delta
	_next -= delta
	if _left > 0 and _next <= 0.0 and (_files.is_ready() or _time > 6.0):
		_next = randf_range(1.0, 3.0)
		_send()
	_guard(delta)
	if stolen >= 3 or _time > LONGEST or _player.global_position.distance_to(EnvoyCamp.middle()) > LEFT:
		_finish(false)
	elif _left == 0 and _foes.is_empty():
		_finish(true)


func _send() -> void:
	_left -= 1
	_band.coming = _left
	var ways := FROM.duplicate()
	ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _seen(a) < _seen(b))
	var from: Vector2 = ways[0] if _left % 3 != 1 else ways[1]
	from += Vector2(randf_range(-2, 2), randf_range(-2, 2))
	var one := Marauder.new("goblin")
	one.harden(HARD)
	one.band = _band
	_band.add_child(one)
	var at := EnvoyCamp.spot(from.x, from.y)
	one.setup(["club", "cleaver"].pick_random(), randf(), at, 0.0)
	var goal: Array = GOALS[_left % GOALS.size()]
	one.goal = EnvoyCamp.spot(goal[0].x, goal[0].y)
	one.look = EnvoyCamp.spot(goal[1].x, goal[1].y)
	one.way_out = at
	one.escaped.connect(func() -> void:
		stolen += 1
		get_tree().call_group("notice", "tell", "고블린이 천막에서 자루를 끌고 달아났다. (%d/3)" % stolen))
	one.gone.connect(func(dead: bool) -> void:
		_foes.erase(one)
		if dead:
			slain += 1)
	_foes.append(one)


## 그쪽을 얼마나 똑바로 보고 있는가
func _seen(from: Vector2) -> float:
	return _player.facing(EnvoyCamp.spot(from.x, from.y))


## 도르그가 가까이 온 놈을 돌망치로 친다
func _guard(delta: float) -> void:
	_swing -= delta
	if _dorg == null or not _dorg.owner.visible or _dorg._talk.harm.is_out():
		return
	var me: Node3D = _dorg.owner
	var best: Marauder = null
	for one in _foes:
		if not one.is_out() and one.global_position.distance_to(me.global_position) < (best.global_position.distance_to(me.global_position) if best else 9.0):
			best = one
	if best == null:
		return
	var away := best.global_position.distance_to(me.global_position)
	_dorg._look_at = best.global_position
	if away > 1.8:
		if not _dorg._going:
			_dorg._body.walk.speed = 2.2
			_dorg._body.walk.go([best.global_position] as Array[Vector3])
	elif _swing <= 0.0:
		_swing = randf_range(2.4, 3.4)
		_dorg._body.walk.stop()
		_dorg._body.walk.face(best.global_position)
		_dorg._body.gesture("hammer")
		get_tree().create_timer(0.36).timeout.connect(func() -> void:
			if is_instance_valid(best) and not best.is_out() and best.global_position.distance_to(me.global_position) < 2.4:
				best.last_by = "dorg"
				best.cut(me.global_position, 1.1, true))


func _finish(won: bool) -> void:
	_over = true
	Memory.risky = false
	for one in _foes:
		one.queue_free()
	if won:
		get_tree().call_group("notice", "tell", "들의 고블린이 물러갔다. 천막마다 눈들이 하나둘 나타난다.")
	finished.emit(won)
	get_tree().create_timer(1.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	if not _over:
		Memory.risky = false
