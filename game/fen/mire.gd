class_name Mire
extends Node3D
## 꺼지는 진흙밭. 진흙 웅덩이에 서 있으면 조금씩 빠져들어 걸음이 무거워진다. 허리까지 빠지면 기운이 다친다.
## 뛰지 말고 밖으로 천천히 걸어 나오거나, 몸을 던져 빠져나온다. 장대 다리를 타면 빠지지 않는다.

const SINKS := 0.20              ## 가만히 있을 때 빠지는 빠르기(m/s)
const WAIST := 0.95

var deep := 0.0
var _pools := []
var _told := 0.0
var _gurgle := AudioStreamPlayer.new()
var _player: CharacterBody3D
var _bite := 0.0


func _ready() -> void:
	name = "Mire"
	for one: Array in WildPlaces.LAID.get("sinkmud", [Vector2.ZERO, []])[1]:
		if String(one[0]).begins_with("mudpool"):
			_pools.append([one[1], 6.6 if one[0] == "mudpool" else 4.3])
	_gurgle.stream = load("res://beasts/sounds/toad_gurgle.ogg") if ResourceLoader.exists("res://beasts/sounds/toad_gurgle.ogg") else null
	_gurgle.volume_db = -9.0
	_gurgle.pitch_scale = 0.6
	add_child(_gurgle)


func is_mire(at: Vector3) -> bool:
	var flat := Vector2(at.x, at.z)
	return _pools.any(func(one: Array) -> bool: return flat.distance_to(one[0]) < one[1]) and at.y < Wilds.height(at.x, at.z) + 0.9


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var at := _player.global_position
	if deep <= 0.0 and Vector2(at.x + 2597.0, at.z - 2718.0).length() > 60.0:
		return
	_told -= delta
	var inside: bool = _player.perch == null and not _player.riding.is_on() and not _player.wounds.fallen and not Village.locking and is_mire(at)
	var moving := Vector2(_player.velocity.x, _player.velocity.z).length()
	if inside:
		if _player._rush.length() > 2.0:          # 몸을 던지면 쑥 빠져나온다
			deep = maxf(deep - 1.6 * delta, 0.0)
		else:
			deep = minf(deep + SINKS * (1.0 if moving < 0.5 else 0.45) * delta, WAIST)
		if deep > 0.18:
			_player.slow(lerpf(0.72, 0.30, deep / WAIST), 0.15)
		if deep > 0.3 and _told < 0.0:
			_told = 14.0
			_gurgle.play()
			get_tree().call_group("notice", "tell", "발이 빠져든다. 멈추지 말고 가장자리로 나가자. 몸을 던지면 쑥 빠진다." if deep < 0.7 else "허리까지 빠졌다! 몸을 던져 빠져나가자.")
		_bite -= delta
		if deep >= WAIST and _bite < 0.0:
			_bite = 2.4
			_player.wounds.tumble(0.05)
			_gurgle.play()
	else:
		deep = maxf(deep - 1.3 * delta, 0.0)
	if deep > 0.0:
		_player._dip.y = maxf(_player._dip.y, deep * 0.9)
