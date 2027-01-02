class_name HellTrail
extends Node3D
## 검은 기수가 남기는 불. 말이 달린 자리에 남아 타거나, 내리찍은 칼끝에서 한 줄로 뻗어 나간다. 밟고 서 있으면 덴다.

const LASTS := 4.2
const BURN := 0.055              ## 반 초마다
const NEAR := 1.0
const MOST := 14

static var _all: Array = []

var _flame: WarFire
var _age := 0.0
var _wait := 0.0
var _bite := 0.0                 # 솟구치는 순간에 주는 아픔
var _player: Node3D
var _foe: Node


## bite가 0보다 크면 솟구치며 친다
static func light(at: Vector3, foe: Node, player: Node3D, wait := 0.0, bite := 0.0) -> void:
	_all = _all.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	if _all.size() >= MOST:
		_all.pop_front()._end()
	var one := HellTrail.new()
	one._foe = foe
	one._player = player
	one._wait = wait
	one._bite = bite
	one.position = at
	one._flame = WarFire.new(false, wait)
	one._flame.glow = 0.35
	one._flame._light.visible = _all.size() % 3 == 0
	one._flame.scale = Vector3.ONE * (1.15 if bite > 0.0 else 0.8)
	one.add_child(one._flame)
	foe.get_parent().add_child(one)
	_all.append(one)


func _process(delta: float) -> void:
	if not is_instance_valid(_flame):
		queue_free()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_age += delta
	if _age > LASTS:
		_end()
		return
	var gap := _player.global_position - global_position
	var near := Vector2(gap.x, gap.z).length() < NEAR and absf(gap.y) < 1.4 and is_instance_valid(_foe)
	if _bite > 0.0:
		if near:
			_player.wounds.hurt(_bite, global_position, "blackrider", _foe)
		_bite = 0.0
		_age += delta
		_wait = 0.5 if near else 0.0
	elif near:
		_wait = 0.5
		_player.wounds.hurt(BURN, global_position, "blackrider", _foe)


func _end() -> void:
	if is_instance_valid(_flame):
		_flame.die()
	_age = -1e6
