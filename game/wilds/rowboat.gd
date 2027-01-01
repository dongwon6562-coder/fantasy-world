class_name Rowboat
extends AnimatableBody3D
## 직접 젓는 작은 배. 앞은 -z. 노를 잡으면 player.perch가 이 배를 가리키고, 일어서면 배 위를 걸으며 칼과 활을 쓸 수 있다.
## 막대를 밀면 나아가고 좌우로 기울이면 돈다. 강에서는 물살이 실어 나른다. 사람이 내리면 닻을 내려 그 자리에 머문다.

const SEAT := Vector3(0, 0.42, 0.62)
const HEAD := 0.74               ## 앉은 눈의 높이(의자에서)
const TOP := 4.3                 ## 힘껏 저을 때 물에 대한 빠르기(m/s)
const DRIFT := 1.0               ## 가장 센 물살(m/s)
const LOCK := Vector3(0.84, 0.70, -0.38)      ## 놋좆
const REACH := 4.2               ## 이 안에서 오를 수 있다
const SHOAL := 0.34              ## 배가 뜨는 가장 얕은 물(m)

static var rowed := 0.0          ## 지금까지 노를 저은 거리(m)
static var near: Rowboat         ## 지금 오를 수 있거나 타고 있는 배

var key := ""                    ## 매어 둔 나루의 이름. 자리를 저장할 때 쓴다
var heading := 0.0
var speed := Vector2.ZERO        ## 물에 대한 빠르기
var spin := 0.0
var aboard := false              ## 노를 잡고 있다
var standing := false            ## 배 위에 서 있다
var tilt := Vector2.ZERO         ## 기운 정도(x 옆, y 앞뒤, 라디안)
var _sway := Vector2.ZERO
var _beat := [0.0, 0.0]          # 왼쪽, 오른쪽 노의 박자 0~1
var _work := [0.0, 0.0]          # 노에 실은 힘
var _time := 0.0
var _hull := Node3D.new()
var _oars: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _dip := AudioStreamPlayer3D.new()
var _creak := AudioStreamPlayer3D.new()
var _player: CharacterBody3D
var _swell := 0.0
var _ring_in := 0.0


func _ready() -> void:
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 1
	add_to_group("rowboats")
	add_child(_hull)
	_fill(_hull, "skiff", 90.0)
	for i in 2:
		var oar := Node3D.new()
		_fill(oar, "oar", 60.0)
		_hull.add_child(oar)
		_oars.append(oar)
	# 바닥과 뱃전. 사람이 서서 걷는다
	for one: Array in [[Vector3(0, -0.02, 0.1), Vector3(1.25, 0.14, 4.4)], [Vector3(0.78, 0.30, 0.35), Vector3(0.10, 0.62, 3.9)], [Vector3(-0.78, 0.30, 0.35), Vector3(0.10, 0.62, 3.9)], [Vector3(0, 0.30, 2.45), Vector3(1.4, 0.62, 0.12)], [Vector3(0, 0.34, -1.95), Vector3(0.9, 0.70, 0.9)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = one[1]
		shape.shape = box
		shape.position = one[0]
		add_child(shape)
	_dip.stream = load("res://forest/sounds/splash_2.ogg")
	_dip.unit_size = 4.0
	_dip.volume_db = -11.0
	_dip.position = Vector3(0, 0, -0.6)
	add_child(_dip)
	_creak.stream = load("res://wilds/sounds/mill_creak.ogg")
	_creak.unit_size = 3.0
	_creak.volume_db = -24.0
	_creak.pitch_scale = 1.5
	_creak.position = Vector3(0, 0.6, -0.4)
	add_child(_creak)


static func _fill(root: Node3D, piece: String, far: float) -> void:
	WildPlaces.gather()
	for stuff: String in WildPlaces.pieces[piece]:
		var node := MeshInstance3D.new()
		node.mesh = WildPlaces.pieces[piece][stuff]
		node.material_override = WildPlaces.look(stuff)
		node.visibility_range_end = far
		root.add_child(node)


func set_at(at: Vector2, yaw: float) -> void:
	heading = yaw
	global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, Wilds.water_at(Vector3(at.x, 0, at.y)), at.y))


func eye() -> Vector3:
	return _hull.get_global_transform_interpolated() * (SEAT + Vector3.UP * HEAD)


## 사람이 타지 않은 배는 물결에만 흔들린다
func can_board() -> bool:
	return not aboard and not _player.riding.is_on() and not _player.wounds.fallen and not _player.is_working() and _player.held_load() == null and (_player.perch == null or _player.perch == _player.swim and _player.swim._rise < 0.0) and _player.global_position.distance_to(global_position) < REACH


func board() -> void:
	if _player == null or not can_board():
		return
	if _player.perch == _player.swim:
		_player.swim._stop()
	_player.blade.sheathe()
	_player.velocity = Vector3.ZERO
	_player.perch = self
	_player._yaw = heading
	_player.add_collision_exception_with(self)
	add_collision_exception_with(_player)
	aboard = true
	standing = false
	jolt(Vector2(0.06 * signf(to_local(_player.global_position).x), 0.02))
	_player._steps.play()
	get_tree().call_group("notebook", "learn", "row")
	if _hands.is_empty():
		_take_oars()


## 노를 놓고 일어선다
func stand() -> void:
	if not aboard:
		return
	aboard = false
	standing = true
	_player.perch = null
	_player._height = SEAT.y + HEAD - 0.05
	_player.global_position = to_global(Vector3(0, 0.07, 0.10))
	_player.velocity = Vector3.ZERO
	_player.remove_collision_exception_with(self)
	remove_collision_exception_with(_player)
	jolt(Vector2(0.03, 0.02))


## 뭍이 가까우면 뭍으로, 아니면 물로 내린다
func leave() -> void:
	if aboard:
		stand()
	standing = false
	var best := Vector3.INF
	var least := 1e9
	var ahead := Basis(Vector3.UP, _player._yaw) * Vector3.FORWARD
	for i in 24:
		var way := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		for far: float in [1.5, 2.2, 3.0, 3.9]:
			var at := global_position + way * far
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.7, at + Vector3.DOWN * 1.2, 1, [_player.get_rid(), get_rid()]))
			if not hit or hit.normal.y < 0.6 or hit.position.y < global_position.y - 0.75:
				continue
			if _player.test_move(Transform3D(_player.global_basis, hit.position + Vector3.UP * 0.08), Vector3.UP * 0.04):
				continue
			var cost := far - 1.6 * way.dot(ahead) + maxf(global_position.y - hit.position.y, 0.0) * 1.5
			if cost < least:
				least = cost
				best = hit.position
	if best.is_finite():
		_player.global_position = best + Vector3.UP * 0.05
	else:
		_player.global_position = global_position + Basis(Vector3.UP, _player._yaw) * Vector3.FORWARD * 2.4 + Vector3.DOWN * 0.5
		_player.velocity = Vector3.DOWN * 3.0
	jolt(Vector2(0.06, 0.03))


## 무엇이 배를 친다. 옆으로, 앞뒤로 흔드는 빠르기
func jolt(push: Vector2) -> void:
	_sway += push * 4.0


## 배를 밀어낸다(뱀의 몸통, 물결)
func shove(push: Vector3) -> void:
	speed += Vector2(push.x, push.z)


func _take_oars() -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var hand := Node3D.new()
		var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
		PersonLook.dress(arm)
		Gear.keep_dressed(arm, "grip")
		arm.position = -Kitchen.GRIP
		hand.add_child(arm)
		_hull.add_child(hand)
		_hands.append(hand)
		hand.set_meta("side", s)
		for mesh: GeometryInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var far := _player.global_position.distance_to(global_position)
	if far > 130.0:
		return
	_time += delta
	if standing and (_player.perch != null or far > 3.4):
		standing = false
	elif not standing and not aboard and _player.perch == null and _player.is_on_floor() and far < 2.6:
		var inside := to_local(_player.global_position)
		standing = absf(inside.x) < 0.8 and absf(inside.z) < 2.5 and inside.y > -0.05 and inside.y < 1.2
	if aboard and _player.wounds.fallen:
		stand()
	var stick: Vector2 = (_player._stick_value + _player._keyboard()).limit_length(1.0) if aboard else Vector2.ZERO
	if stick.length() < 0.12:
		stick = Vector2.ZERO
	# 왼쪽 노를 세게 저으면 오른쪽으로 돈다. 제자리에서 돌 때는 한쪽은 밀고 한쪽은 당긴다
	var ahead := -stick.y
	var thrust := 0.0
	var twist := 0.0
	var hard := clampf(stick.length(), 0.0, 1.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_work[i] = clampf(ahead - s * stick.x * 0.9, -1.0, 1.0)
		var was: float = _beat[i]
		if hard > 0.0:
			_beat[i] = fposmod(_beat[i] + delta / lerpf(2.3, 1.45, hard), 1.0)
		elif _beat[i] > 0.0:
			_beat[i] = minf(_beat[i] + delta * 0.8, 1.0) if _beat[i] > 0.5 else _beat[i]
			if _beat[i] >= 1.0:
				_beat[i] = 0.0
		var pull := _pull(_beat[i])
		thrust += 0.5 * _work[i] * pull
		twist -= s * 0.5 * _work[i] * pull
		if was < 0.06 and _beat[i] >= 0.06 and absf(_work[i]) > 0.1 and (i == 0 or absf(_work[0]) < 0.1):
			_dip.pitch_scale = randf_range(0.62, 0.82)
			_dip.play()
			_ripple(Vector3(1.9 * s, 0, 0.0), 0.5)
			_ripple(Vector3(-1.9 * s, 0, 0.0), 0.5)
			if randf() < 0.4:
				_creak.pitch_scale = randf_range(1.3, 1.8)
				_creak.play(randf() * 2.0)
				get_tree().create_timer(0.5).timeout.connect(_creak.stop)
	if aboard:
		_sway.y -= thrust * delta * 0.35
	var fore := Basis(Vector3.UP, heading) * Vector3.FORWARD
	var nose := Vector2(fore.x, fore.z)
	speed += nose * thrust * delta * (4.6 if thrust > 0.0 else 2.6)
	# 물은 뱃머리 쪽으로는 잘 가르고 옆으로는 버틴다
	var along := speed.dot(nose)
	var across := speed - nose * along
	along -= along * delta * (0.16 + 0.155 * absf(along))
	across *= exp(-1.9 * delta)
	speed = (nose * along + across).limit_length(TOP * 1.3)
	spin += twist * delta * 2.6 + (0.10 * -stick.x * clampf(along, 0.0, 2.0) * delta * 2.0)
	spin *= exp(-1.15 * delta)
	var flow := Vector2.ZERO
	if aboard:
		flow = Country.flow_at(global_position) * DRIFT
	elif standing:
		flow = Country.flow_at(global_position) * DRIFT * 0.12      # 닻을 내렸다
		speed *= exp(-0.8 * delta)
	else:
		speed *= exp(-1.6 * delta)
	_move((speed + flow) * delta, spin * delta)
	# 물결과 기욺
	_sway += (-tilt * Vector2(26.0, 30.0) - _sway * Vector2(2.3, 3.0)) * delta
	if standing:
		var inside := to_local(_player.global_position)
		_sway.x += inside.x * 0.9 * delta
		_sway.y += inside.z * 0.10 * delta
	tilt = (tilt + _sway * delta).limit_length(0.5)
	_ring_in -= delta
	if _ring_in < 0.0 and speed.length() > 0.8:
		_ring_in = 0.45
		_ripple(Vector3(randf_range(-0.3, 0.3), 0, 2.4), 0.35 + 0.1 * speed.length())


## 노가 물을 미는 힘. 박자의 앞 절반
static func _pull(t: float) -> float:
	return pow(maxf(sin((t - 0.06) / 0.46 * PI), 0.0), 0.7) if t > 0.06 and t < 0.52 else 0.0


func _move(step: Vector2, turn: float) -> void:
	var before := global_transform
	var at := before.origin
	# 얕은 데는 밀려난다
	var push := Vector2.ZERO
	var side := Basis(Vector3.UP, heading)
	for p: Vector3 in [Vector3(0, 0, -2.3), Vector3(0, 0, 2.3), Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0)]:
		var w := side * p
		var q := at + w
		if _shoal(q):
			push -= Vector2(w.x, w.z).normalized()
	if push:
		push = push.normalized()
		var into := minf(step.dot(push), 0.0)
		step += push * (-into)
		speed += push * (-minf(speed.dot(push), 0.0))
		if at.distance_to(_player.global_position) < 4.0 and into < -0.02:
			jolt(Vector2(0.0, 0.03))
	var goal := Vector3(step.x, 0, step.y)
	var hit := KinematicCollision3D.new()
	if test_move(before, Vector3.ZERO, hit) and hit.get_collider() != _player:          # 이미 닿아 낀 배는 조금씩 밀어 빼낸다
		at += _off(hit)
		before.origin = at
	if goal:
		if test_move(before, goal, hit) and hit.get_collider() != _player:
			var n := hit.get_normal()
			n.y = 0.0
			if n.length() > 0.2:
				n = n.normalized()
				var bump := speed.dot(Vector2(n.x, n.z))
				if bump < -0.7:
					jolt(Vector2(0.02, 0.05) * minf(-bump, 3.0) * 0.5)
					_player.quake(0.03) if aboard or standing else null
					_creak.play(randf() * 2.0)
				speed -= Vector2(n.x, n.z) * minf(bump, 0.0) * 1.25
				goal = hit.get_travel() + (goal - n * minf(goal.dot(n), 0.0)) * 0.6
				goal.y = 0.0
				if test_move(before, goal):
					goal = Vector3.ZERO
	if goal and _shoal_all(at + goal):
		goal = Vector3.ZERO
		speed *= 0.5
	var yaw := heading + turn
	if turn and test_move(Transform3D(Basis(Vector3.UP, yaw), at + goal + Vector3.UP * 0.05), Vector3.ZERO, hit):
		var off := _off(hit)          # 돌다가 이물이나 고물이 닿으면 배가 밀려나며 마저 돈다
		if test_move(Transform3D(Basis(Vector3.UP, yaw), at + goal + off + Vector3.UP * 0.05), Vector3.ZERO):
			yaw = heading
			spin *= -0.3
		else:
			goal += off
	heading = wrapf(yaw, -PI, PI)
	var to := at + goal
	var level := Wilds.water_at(to)
	to.y = lerpf(at.y, level, 0.2) if level > -INF else at.y
	global_transform = Transform3D(Basis(Vector3.UP, heading), to)
	rowed += goal.length() if aboard else 0.0
	# 탄 사람을 함께 옮긴다
	if standing:
		_player.global_position = global_transform * (before.affine_inverse() * _player.global_position)
		_player._yaw += wrapf(heading - before.basis.get_euler().y, -PI, PI)
	elif aboard:
		_player.global_position = to_global(SEAT + Vector3.DOWN * 0.3)
		_player._yaw += wrapf(heading - before.basis.get_euler().y, -PI, PI)
		_player.velocity = Vector3.ZERO


func _off(hit: KinematicCollision3D) -> Vector3:
	var n := hit.get_normal()
	n.y = 0.0
	return n.normalized() * clampf(hit.get_depth() + 0.01, 0.015, 0.05)


func _shoal(at: Vector3) -> bool:
	var level := Wilds.water_at(at)
	return level == -INF or level - Wilds.height(at.x, at.z) < SHOAL


func _shoal_all(at: Vector3) -> bool:
	return Wilds.water_at(at) == -INF


func _ripple(at: Vector3, strength: float) -> void:
	get_tree().get_first_node_in_group("forest").ring(to_global(at), strength, get_tree().current_scene, global_position.y)


func _process(_delta: float) -> void:
	if _player == null or _player.global_position.distance_squared_to(global_position) > 8100.0:
		return
	_swell = 0.012 * sin(_time * 1.25) + 0.008 * sin(_time * 2.1 + 1.0)
	_hull.transform = Transform3D(Basis.from_euler(Vector3(tilt.y + 0.008 * sin(_time * 1.1), 0, -tilt.x + 0.014 * sin(_time * 0.83))), Vector3(0, _swell, 0))
	if aboard:
		_player._swing = -tilt.x * 0.55 + 0.007 * sin(_time * 0.83)
	elif standing:
		_player._swing = -tilt.x * 0.4
	for i in 2:
		_show_oar(i)


## 노의 자세. 물을 젓는 동안 손잡이는 앞으로 나가고, 돌아올 때는 물갈퀴를 들어 올린다
func _show_oar(i: int) -> void:
	var s := -1.0 if i == 0 else 1.0
	var t: float = _beat[i]
	var oar := _oars[i]
	if not aboard:                       # 노를 거두어 뱃전 안쪽에 길게 눕힌다
		oar.transform = Transform3D(Basis(Vector3(0, 0.02, -1).normalized(), Vector3.UP, Vector3(1, 0, 0)) , Vector3(s * 0.52, 0.50, 0.45))
		return
	var back := signf(_work[i]) if absf(_work[i]) > 0.05 else 1.0
	var swing := cos(clampf((t - 0.06) / 0.46, 0.0, 1.0) * PI) if t < 0.52 else -cos(clampf((t - 0.52) / 0.48, 0.0, 1.0) * PI)
	var lift := 0.0 if t > 0.06 and t < 0.52 else sin(clampf((t - 0.52) / 0.54, 0.0, 1.0) * PI) if t >= 0.52 else 0.0
	var sweep := 0.42 * swing * back * minf(absf(_work[i]) * 1.5, 1.0) + 0.05      # 양수면 물갈퀴가 앞에 있다
	var dip := -0.335 + 0.24 * lift
	if t == 0.0 and _work[i] == 0.0:
		dip = -0.22
	var out := Vector3(s * cos(sweep) * cos(dip), sin(dip), -sin(sweep) * cos(dip)).normalized()
	var turned := lift * 1.1
	var up := (Vector3.UP * cos(turned) + Vector3.FORWARD * sin(turned))
	var z := out.cross(up).normalized()
	oar.transform = Transform3D(Basis(out, z.cross(out), z), Vector3(s * LOCK.x, LOCK.y, LOCK.z))
	if i < _hands.size():
		var grip: Vector3 = oar.transform * Vector3(-0.58, 0, 0)
		var back_ := (Vector3(s * 0.34, SEAT.y + 0.16, SEAT.z + 0.10) - grip).normalized()      # 팔은 몸 쪽에서 온다
		var along := (-out * s - back_ * (-out * s).dot(back_)).normalized()
		_hands[i].transform = Transform3D(Basis(along, back_.cross(along), back_) * Basis.from_scale(Vector3(s, 1, 1)), grip)
	for hand: Node3D in _hands:
		hand.visible = aboard
