class_name WoodFoe
extends Node3D
## 고목 숲의 적이 함께 쓰는 것: 알아채기, 돌아서기, 땅에 붙어 걷기, 맞기, 죽어서 거두기. 몸짓과 싸우는 법은 저마다 따로 적는다.
## 무리를 부르고 다시 채우는 것은 WoodFoes가 맡는다.

## 싸우는 중으로 치는 상태. 나머지는 쉬거나 숨은 것이다
var fights: Array[String] = []
var state := "rest"
var id := ""
var lv := 10                     ## 레벨(foe.gd)
var hp := 10.0
var whole := 10.0
var home := Vector3.ZERO
var way := 0.0                   ## 처음에 보는 쪽
var den: WoodFoes

var _player: Node3D
var _solid := AnimatableBody3D.new()
var _voice := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _time := 0.0
var _until := 0.0
var _yaw := 0.0
var _speed := 0.0
var _look := 0.0
var _side := 1.0
var _struck := false
var _wait := 0.0
var _room := 0.5                 # 몸의 반지름
var _far := 46.0                 # 제자리에서 이보다 멀리는 쫓지 않는다
var _lean := Vector3.UP
var _hinted := {}


func title() -> String:
	return ""


func _ready() -> void:
	for group: String in ["beasts", "windblown", "listeners"]:
		add_to_group(group)
	whole = hp
	_yaw = way
	_side = 1.0 if randf() < 0.5 else -1.0
	_solid.sync_to_physics = false
	add_child(_solid)
	for voice: AudioStreamPlayer3D in [_voice, _feet]:
		voice.unit_size = 6.0
		voice.max_distance = 90.0
		voice.bus = "Outside"
		add_child(voice)
	_voice.position.y = 0.8
	global_position = home
	rotation.y = _yaw


func _capsule(radius: float, high: float, at: Vector3, lying := false) -> void:
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = radius
	tube.height = high
	shape.shape = tube
	shape.position = at
	if lying:
		shape.rotation.x = PI / 2
	_solid.add_child(shape)


# ---------------------------------------------------------------- 싸움이 묻는 것
func is_hunting() -> bool:
	return state in fights


func is_out() -> bool:
	return state in ["dead", "flee"]


func made_of() -> String:
	return "flesh"


func might() -> float:
	return 1.5


func girth() -> float:
	return _room


func chest() -> Vector3:
	return global_position + Vector3(0, 0.6, 0)


func wind_at() -> Vector3:
	return chest() if state != "dead" else Vector3.INF


func threat() -> float:
	return 0.0


func is_open() -> bool:
	return state in ["flinch", "reel"]


func doomed() -> bool:
	return is_open() and hp > 0.0 and hp <= whole * 0.10


func pinned(time: float) -> void:
	_until = maxf(_until, _time + time)


func slain_by(from: Vector3) -> void:
	if state != "dead":
		hp = 0.0
		_die(from)


func smoulder() -> void:
	pass


func hear(at: Vector3, loud: float) -> void:
	if not is_hunting() and not is_out() and at.distance_to(global_position) < loud:
		rouse()


## 사람을 보았다
func rouse() -> void:
	pass


# ---------------------------------------------------------------- 맞기
## 이번에 맞은 것이 얼마나 깊은가
func _deep(_from: Vector3) -> float:
	return 1.5 if is_open() else 1.0 if is_hunting() else 2.0


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	hp -= Foe.bear(self, power * _deep(from), whole)
	if hp <= 0.0:
		_die(from)
		return true
	_hit(from, power, heavy)
	return true


func _hit(_from: Vector3, _power: float, _heavy: bool) -> void:
	pass


func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	cut(from, 2.4 * Foe.burn(self), true)


func blow(from: Vector3, power: float) -> void:
	shoved(from, power)


func shoved(_from: Vector3, _power: float) -> void:
	pass


func dazzled(_from: Vector3, _power: float) -> void:
	pass


func parried() -> void:
	pass


func _die(_from: Vector3) -> void:
	_speed = 0.0
	_begin("dead")
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	Requests.count_deed("hunt", title())
	den.lost(self)


## 죽은 뒤에 거둘 것을 붙인다
func _leave_spot(at: Vector3, near: float, verb: String, words: String, stuff: Dictionary) -> void:
	var spot := Spot.new(at, near, func() -> String: return verb if _time > 1.5 and not den.is_hunting() and not Village.locking else "")
	spot.used.connect(func() -> void:
		spot.queue_free()
		_player.bow.put_away()
		_player.kneel(global_position, 2.4, 0.9)
		Village.black_out(words, func() -> void:
			Gear.gain(stuff)
			queue_free()))
	add_child(spot)


# ---------------------------------------------------------------- 움직임
func _begin(next: String, until := 0.0) -> void:
	state = next
	_time = 0.0
	_until = until
	_struck = false


func _gap() -> Vector3:
	return (_player.global_position - global_position) * Vector3(1, 0, 1)


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _off(goal: Vector3) -> float:
	var to := goal - global_position
	return angle_difference(_yaw, atan2(to.x, to.z))


func _face(goal: Vector3, most: float) -> void:
	_yaw = wrapf(_yaw + clampf(_off(goal), -most, most), -PI, PI)


func _ground(at: Vector3) -> float:
	return Wilds.height(at.x, at.z)


func _feels(far: float) -> bool:
	if Indoors.now() != "" or not _player.visible or _player.wounds.fallen:
		return false
	var noise: float = maxf(_player.noise(), 0.9 if _player.riding.is_on() else 0.0)
	return _gap().length() < far * (0.50 + noise * 0.9) * (0.7 if Skill.has("quiet") else 1.0) and absf(_player.global_position.y - global_position.y) < 7.0


func _is_lost() -> bool:
	return _player.wounds.fallen or Indoors.now() != "" or global_position.distance_to(home) > _far or _gap().length() > 38.0


func _walk(goal: Vector3, fast: float, delta: float, agile := 2.4) -> bool:
	var to := (goal - global_position) * Vector3(1, 0, 1)
	if to.length() < _room + 0.4:
		return true
	if _is_shut(_room + 1.0):
		_yaw += 2.6 * delta * _side
	else:
		_face(goal, agile * delta)
	_speed = move_toward(_speed, fast * clampf(1.3 - absf(_off(goal)) * 0.6, 0.25, 1.0), delta * 9.0)
	_advance(delta)
	return false


func _is_shut(far: float) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + _ahead() * far)
	query.exclude = [_solid.get_rid(), _player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y < 0.6 and not hit.collider is AnimatableBody3D


func _advance(delta: float) -> void:
	_put(global_position + _ahead() * _speed * delta)


## 땅에 붙어 서고, 서로 겹치거나 플레이어를 뚫지 않는다
func _put(to: Vector3) -> void:
	for one: WoodFoe in den.living():
		var apart := (to - one.global_position) * Vector3(1, 0, 1)
		var need := _room + one._room
		if one != self and apart.length() < need:
			to += (apart.normalized() if apart.length() > 0.01 else Vector3.RIGHT) * (need - apart.length()) * 0.2
	var from_player := (to - _player.global_position) * Vector3(1, 0, 1)
	var need := _room + 0.38
	if from_player.length() < need and from_player.length() > 0.01 and absf(_player.global_position.y - to.y) < 2.0:
		to += from_player.normalized() * (need - from_player.length())
	if not _may_stand(to):
		to = global_position
		_yaw += 0.05 * _side
	to.y = lerpf(global_position.y, _ground(to), 0.4)
	global_position = to
	rotation = Vector3(0, _yaw, 0)
	var r := maxf(_room, 0.5)
	_lean = _lean.lerp(Vector3(_ground(to - Vector3(r, 0, 0)) - _ground(to + Vector3(r, 0, 0)), 2.0 * r, _ground(to - Vector3(0, 0, r)) - _ground(to + Vector3(0, 0, r))).normalized(), 0.15)


func _may_stand(to: Vector3) -> bool:
	return Wilds.water_at(Wilds.on(to.x, to.z)) < Wilds.height(to.x, to.z) + 0.4 and _ground(to) - global_position.y < 0.7


## 비탈에 맞춘 기울기(몸 좌표)
func _tilted() -> Basis:
	return Basis(Quaternion(Vector3.UP, (global_basis.inverse() * _lean).normalized()))


# ---------------------------------------------------------------- 소리와 말
func _say(sound: String, louder := 0.0, pitch := 1.0) -> void:
	_play(_voice, sound, louder, pitch)


func _play(where: AudioStreamPlayer3D, sound: String, louder: float, pitch: float) -> void:
	where.stream = load("res://beasts/sounds/%s.ogg" % sound)
	where.pitch_scale = pitch * randf_range(0.94, 1.06)
	where.volume_db = louder
	where.play()


func _tell(key: String, words: String) -> void:
	if not _hinted.has(key) and _gap().length() < 26.0:
		_hinted[key] = true
		get_tree().call_group("notice", "tell", words)


func _shake(much: float) -> void:
	_player.quake(much * clampf(1.2 - _gap().length() / 20.0, 0.0, 1.0))


## 거미줄 한 가닥. 매달린 것과 던진 것에 쓴다
static func thread(thick := 0.012) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = thick
	tube.bottom_radius = thick
	tube.height = 1.0
	tube.radial_segments = 5
	tube.rings = 1
	node.mesh = tube
	node.material_override = silk()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static var _silk: StandardMaterial3D

static func silk() -> StandardMaterial3D:
	if _silk == null:
		_silk = StandardMaterial3D.new()
		_silk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # 푸른 등불에도 제 빛깔로 보인다
		_silk.albedo_color = Color(0.60, 0.61, 0.58)
	return _silk


## 가닥의 두 끝을 세상의 자리에 맞춘다
static func stretch(node: Node3D, from: Vector3, to: Vector3) -> void:
	var gap := to - from
	var y := gap.normalized() if gap.length() > 0.01 else Vector3.UP
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	node.global_transform = Transform3D(Basis(x, y * maxf(gap.length(), 0.01), x.cross(y)), (from + to) * 0.5)
