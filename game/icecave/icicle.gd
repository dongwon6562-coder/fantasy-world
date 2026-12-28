class_name LooseIcicle
extends Node3D
## 금이 간 커다란 고드름. 큰 소리가 나거나, 화살이나 불이나 바람을 맞으면 흔들리다 떨어진다. 밑에 있는 것은 누구든 찔린다.
## 깨지는 소리에 귀 밝은 서리귀가 비틀거린다. 며칠 지나면 다시 자란다.

const HURT := 0.26
const PIERCE := 7.0              ## 밑에 있던 몬스터가 다치는 만큼
const SHAKE := 0.75
const WIDE := 0.85
const LOUD := 13.0
const REGROW := 3

var long := 2.2
var fallen := -1                 ## 떨어진 날. 매달려 있으면 -1

var _mesh := MeshInstance3D.new()
var _drops := CPUParticles3D.new()
var _shards := CPUParticles3D.new()
var _sound := AudioStreamPlayer3D.new()
var _time := 0.0
var _state := "hang"             # hang 매달림, shake 흔들림, fall 떨어짐, gone 깨짐
var _speed := 0.0
var _floor := 0.0
var _seed := 0
var _once := false               # 우두머리가 떨어뜨린 것은 다시 자라지 않는다


func _init(at: Vector3, how_long: float, number: int, once := false) -> void:
	position = at
	long = how_long
	_seed = number
	_once = once


func _ready() -> void:
	for group: String in ["listeners", "kindling", "windblown", "quarry"]:
		add_to_group(group)
	_mesh.mesh = _shape(long, 0.055 + long * 0.075, _seed)
	_mesh.material_override = IceCave.here.look("icicle", "")
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	IceSpell.shape_shards(_shards, 46, 4.2)
	_shards.scale_amount_max = 3.0
	_shards.top_level = true
	add_child(_shards)
	_sound.unit_size = 7.0
	_sound.max_distance = 60.0
	_sound.top_level = true
	add_child(_sound)
	_drops.amount = 12
	_drops.lifetime = 0.9
	_drops.emitting = false
	_drops.local_coords = false
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_drops.emission_sphere_radius = 0.3
	_drops.gravity = Vector3(0, -7.0, 0)
	_drops.initial_velocity_max = 0.3
	_drops.color = Color(0.8, 0.92, 1.0, 0.8)
	_drops.mesh = Speck.mesh(0.05)
	add_child(_drops)
	set_process(false)


## 놓인 다음 한 번 부른다. 천장에 붙이고 바닥을 잰다
func hang() -> void:
	var space := get_world_3d().direct_space_state
	var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, 18, 0)))
	if up:
		global_position.y = up.position.y + 0.10
	var from := global_position - Vector3(0, 0.6, 0)
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 30, 0)))
	_floor = down.position.y if down else global_position.y - 6.0


func restore(day: int) -> void:
	fallen = day
	_state = "gone" if day >= 0 else "hang"
	_mesh.visible = day < 0


func is_hanging() -> bool:
	return _state == "hang"


func tip() -> Vector3:
	return global_position - Vector3(0, long, 0)


func loosen() -> void:
	if _state == "hang":
		_state = "shake"
		_time = 0.0
		_drops.emitting = true
		_say("icicle_loose", 2.0)
		set_process(true)


func _process(delta: float) -> void:
	_time += delta
	match _state:
		"shake":
			_mesh.rotation = Vector3(sin(_time * 61.0), 0, sin(_time * 47.0)) * 0.018 * _time
			if _time > SHAKE:
				_state = "fall"
				_time = 0.0
				_drops.emitting = false
		"fall":
			_speed += 9.8 * delta
			_mesh.position.y -= _speed * delta
			_stab()
			if _state == "fall" and global_position.y + _mesh.position.y - long < _floor:
				_break()


## 떨어지며 닿는 것을 찌른다
func _stab() -> void:
	var low := tip() + Vector3(0, _mesh.position.y, 0)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var gap: Vector3 = player.global_position - low
	if Vector2(gap.x, gap.z).length() < WIDE * 0.75 and low.y < player.global_position.y + 1.6 and low.y > player.global_position.y - 0.6:
		player.wounds.hurt(HURT, low + Vector3(0, 1.5, 0), "icicle")
		_break()
		return
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or beast.has_method("is_out") and beast.is_out() or not beast.has_method("cut"):
			continue
		var way: Vector3 = beast.chest() - low
		if Vector2(way.x, way.z).length() < WIDE + beast.girth() * 0.4 and absf(way.y) < 0.9:
			beast.cut(low + Vector3(0, 1, 0), PIERCE * Settings.might(), true)
			_break()
			return


func _break() -> void:
	_state = "gone"
	fallen = Day.count
	set_process(false)
	var at := Vector3(global_position.x, _floor + 0.2, global_position.z)
	_mesh.visible = false
	_mesh.position = Vector3.ZERO
	_mesh.rotation = Vector3.ZERO
	_speed = 0.0
	_shards.global_position = at
	_shards.restart()
	_say("icicle_smash", 5.0, at)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	player.quake(0.03 * clampf(1.5 - player.global_position.distance_to(at) / 8.0, 0.0, 1.0))
	get_tree().call_group("listeners", "hear", at, 14.0)
	if _once:
		get_tree().create_timer(5.0).timeout.connect(queue_free)


func hear(at: Vector3, loud: float) -> void:
	if _state == "hang" and loud >= LOUD and Vector2(at.x - global_position.x, at.z - global_position.z).length() < loud * 0.25 and absf(at.y - _floor) < 4.0:
		loosen()


func kindle(at: Vector3) -> void:
	if at.distance_to(global_position - Vector3(0, long * 0.5, 0)) < 1.3 + long * 0.4:
		loosen()


func wind_at() -> Vector3:
	return tip() if _state == "hang" else Vector3.INF


func blow(_from: Vector3, _power: float) -> void:
	loosen()


func pierced(from: Vector3, to: Vector3, _power: float) -> Vector3:
	if _state != "hang":
		return Vector3.INF
	var pair := Geometry3D.get_closest_points_between_segments(global_position, tip(), from, to)
	if pair[0].distance_to(pair[1]) > 0.32:
		return Vector3.INF
	loosen()
	return pair[1]


func _say(sound: String, louder: float, at := Vector3.INF) -> void:
	_sound.global_position = at if at.is_finite() else global_position
	_sound.stream = load("res://icecave/sounds/%s.ogg" % sound)
	_sound.pitch_scale = randf_range(0.92, 1.08)
	_sound.volume_db = louder
	_sound.play()


## 마디지며 가늘어지는 고드름. 정점 색은 icicle.gdshader가 읽는다
static func _shape(tall: float, wide: float, number: int) -> ArrayMesh:
	const AROUND := 9
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(int(tall * 7.0), 6)
	var lean := Vector2(dice.randf_range(-0.05, 0.05), dice.randf_range(-0.05, 0.05))
	var lumps: Array[float] = []
	for k in AROUND:
		lumps.append(dice.randf_range(0.86, 1.14))
	for i in rows + 1:
		var t := i / float(rows)
		var r := wide * pow(1.0 - t, 0.72) * (1.0 + 0.045 * sin(t * tall * 13.0) * (1.0 - t)) + 0.004 + wide * 0.55 * exp(-t * tall * 7.0)
		for k in AROUND:
			var a := k * TAU / AROUND
			tool.set_normal(Vector3(cos(a), -0.12, sin(a)).normalized())
			tool.set_color(Color(0.75 + 0.25 * t, 0.42, t, 0))
			tool.add_vertex(Vector3(cos(a) * r * lumps[k] + lean.x * t * t * tall, -t * tall, sin(a) * r * lumps[k] + lean.y * t * t * tall))
	for i in rows:
		for k in AROUND:
			var p := i * AROUND + k
			var q := i * AROUND + (k + 1) % AROUND
			for index: int in [p, q, q + AROUND, p, q + AROUND, p + AROUND]:
				tool.add_index(index)
	return tool.commit()
