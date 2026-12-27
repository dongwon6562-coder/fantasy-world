class_name Load
extends Node3D
## 두 손으로 나르는 짐: 물통, 그릇 상자, 사과 바구니, 통나무와 돌. 뛰거나 부딪히면 쏟아지고 깨진다.

const SAFE := 1.95               ## 이보다 빠르면 상한다(초속 미터)
const TOP := 2.9                 ## 짐을 들고 낼 수 있는 가장 빠른 걸음
const LOSS := 0.105              ## 1초에 상하는 정도. 빠를수록 커진다
const HELD := Vector3(0, -0.43, -0.60)
## 짐마다: 모형, 손이 받치는 폭의 반과 높이, 낮은 짐을 더 들어 올리는 만큼, 반쯤 상했을 때의 말, 다 상했을 때의 말
const KINDS := {
	"water": {pieces = ["bucket"], wide = 0.172, low = 0.165, lift = 0.0, words = ["물이 출렁거린다. 천천히 걸어야겠다.", "물이 반이나 쏟아졌다."], sound = "slosh_%d", sounds = 3},
	"crate": {pieces = ["crate"], wide = 0.205, low = 0.105, lift = 0.150, words = ["상자 속에서 그릇이 부딪친다. 천천히 걸어야겠다.", "안에서 그릇 깨지는 소리가 났다."], sound = "clink_%d", sounds = 3},
	"logs": {wide = 0.30, low = -0.03, lift = 0.02, tough = true},
	"stones": {wide = 0.245, low = 0.08, lift = 0.05, tough = true},
	"sandbag": {wide = 0.22, low = -0.01, lift = 0.05, tough = true},
	"apples": {pieces = ["basket", "apples"], wide = 0.175, low = 0.080, lift = 0.165, words = ["사과가 굴러떨어진다. 천천히 걸어야겠다.", "사과가 반이나 떨어졌다."], sound = "soft_%d", sounds = 4},
}

var kind := "water"
var health := 1.0:               ## 남은 정도
	set(value):
		health = clampf(value, 0.0, 1.0)
		_show_health()

var _holder: CharacterBody3D
var _body := Node3D.new()        # 흔들리는 짐
var _hands := Node3D.new()
var _water: MeshInstance3D
var _heap: Node3D
var _speed := 0.0
var _sway := Vector2.ZERO
var _swing := Vector2.ZERO       # 흔들리는 빠르기
var _time := 0.0
var _noise := 0.0
var _told := 0
var _shade := -1.0               # 집 안에서는 하늘빛이 덜 닿는다


func _init(what := "water") -> void:
	kind = what
	add_child(_body)
	if kind == "logs":
		for i in Felling.PER:
			var log_ := HouseModel.piece("cut")
			log_.position = [Vector3(0.05, 0.05, -0.12), Vector3(-0.04, 0.03, 0.12)][i]
			log_.rotation = Vector3(i * 2.1, [0.03, -0.03][i], 0.0)
			_body.add_child(log_)
	elif kind == "stones":
		_body.add_child(HouseModel.piece("stones"))
	elif kind == "sandbag":
		_body.add_child(Flood.bag(randi() % 3))
	for piece: String in KINDS[kind].get("pieces", []):
		var part := Kit.piece(piece, "loads")
		_body.add_child(part)
		if piece == "apples":
			_heap = part
	if kind == "water":
		_water = Kit.broth(0.118)
		var material: ShaderMaterial = _water.material_override
		material.set_shader_parameter("color", Color(0.055, 0.075, 0.08))
		material.set_shader_parameter("fat", 0.0)
		_body.add_child(_water)
	for side: float in [-1.0, 1.0]:
		var arm: Node3D = load("res://people/models/arm_hold.glb").instantiate()
		PersonLook.dress(arm)
		Gear.keep_dressed(arm, "hold")
		var hand := Node3D.new()
		hand.add_child(arm)
		# 손바닥으로 양옆을 받치고, 팔은 화면 아래 구석에서 온다
		hand.position = Vector3(side * KINDS[kind].wide, KINDS[kind].low, 0.05)
		hand.basis = Basis.from_euler(Vector3(deg_to_rad(34), side * deg_to_rad(16), side * deg_to_rad(72))) * Basis.from_scale(Vector3(side, 1, 1))
		_hands.add_child(hand)
	_hands.visible = false
	_body.add_child(_hands)
	for mesh: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _hands.is_ancestor_of(mesh) or mesh == _water else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_show_health()


func top_speed() -> float:
	return 2.5 if KINDS[kind].has("tough") else TOP


func _fade(delta: float) -> void:
	if KINDS[kind].has("tough"):
		return
	var goal := 0.85 if Place.is_indoors(global_position) else 0.0
	if _shade == goal:
		return
	_shade = goal if _shade < 0.0 else move_toward(_shade, goal, delta)
	for part: Node3D in _body.get_children():
		if part != _hands and part != _water:
			Kit.cook(part, 0.0, _shade)


func _show_health() -> void:
	if _water != null:
		_water.position.y = lerpf(0.05, 0.205, health)
		_water.scale = Vector3(1, 1, 1) * 0.118 * lerpf(0.86, 1.0, health)
	if _heap != null:
		_heap.scale = Vector3(1.0, 1.0, 1.0) * lerpf(0.80, 1.0, health)
		_heap.position.y = -0.055 * (1.0 - health)
		_heap.visible = health > 0.1


## 바닥에서 들어 올려 가슴 앞에 안는다
func lift(player: CharacterBody3D) -> void:
	_holder = player
	var from := global_transform
	reparent(player.camera(), false)
	player.carry(self)
	global_transform = from
	_hands.visible = true
	_play("res://kitchen/sounds/set_down.ogg", -10.0, 1.15)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var start := transform
	tween.tween_method(func(t: float) -> void: transform = start.interpolate_with(Transform3D(Basis.IDENTITY, HELD + Vector3(0, KINDS[kind].lift, 0)), t), 0.0, 1.0, 0.75)


func put_down(world: Node3D, at: Vector3) -> void:
	_holder.put_load_down()
	var way := _holder.global_rotation.y
	_holder = null
	_hands.visible = false
	reparent(world, true)
	_body.rotation = Vector3.ZERO
	_body.position = Vector3.ZERO
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "global_position", at, 0.45)
	tween.tween_property(self, "global_rotation", Vector3(0, way, 0), 0.45)
	tween.chain().tween_callback(_play.bind("res://kitchen/sounds/set_down.ogg", -3.0, 0.9))


func _process(delta: float) -> void:
	_fade(delta)
	if _holder == null:
		if _water != null:
			_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-2.0 * delta))
			_water.rotation = Vector3(_sway.y, 0, _sway.x)
		return
	var now := Vector2(_holder.velocity.x, _holder.velocity.z).length()
	var pull := (now - _speed) / maxf(delta, 0.001)
	_speed = now
	_time += delta * now
	# 짐은 걸음보다 조금 늦게 따라 흔들린다
	var push := Vector2(cos(_time * PI / 0.72) * 0.55 * now, clampf(pull, -6.0, 6.0) * 0.35 + sin(_time * TAU / 0.72) * 0.30 * now)
	_swing += (push - _sway * 60.0 - _swing * 5.0) * delta
	_sway += _swing * delta
	_sway = _sway.limit_length(0.22)
	# 고개를 숙이거나 들어도 짐은 반쯤만 따라온다
	var nod: float = get_parent().rotation.x
	_body.rotation = Vector3(-nod * 0.45 + _sway.y * 0.30, 0, _sway.x * 0.30)
	_body.position = Vector3(_sway.x * 0.10, -absf(_sway.y) * 0.05 + sin(nod) * 0.10, 0)
	if _water != null:
		_water.rotation = Vector3(-_body.rotation.x - _sway.y * 0.8 - nod, 0, -_body.rotation.z - _sway.x * 0.8)
	_noise -= delta
	if KINDS[kind].has("tough"):
		return
	if now > SAFE:
		_lose(LOSS * (now - SAFE) / 0.7 * delta)
	elif now > 1.0 and _noise <= 0.0 and kind != "apples":
		_noise = randf_range(1.6, 2.6)
		_play(_sound(), -20.0, randf_range(0.9, 1.1))


## 물리거나 부딪히면 한꺼번에 잃는다
func shake(amount: float) -> void:
	if KINDS[kind].has("tough"):
		return
	_lose(amount)


func _lose(amount: float) -> void:
	health -= amount
	if _noise <= 0.0 and health > 0.05:
		_noise = randf_range(0.40, 0.75)
		_play(_sound(), -7.0, randf_range(0.9, 1.1))
		_spill()
	var words: Array = KINDS[kind].words
	if _told == 0 and health < 0.93:
		_told = 1
		get_tree().call_group("notice", "tell", words[0])
	elif _told == 1 and health < 0.5:
		_told = 2
		get_tree().call_group("notice", "tell", words[1])


func _sound() -> String:
	return "res://kitchen/sounds/%s.ogg" % (KINDS[kind].sound % randi_range(1, KINDS[kind].sounds))


func _play(path: String, volume: float, pitch: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = load(path)
	sound.volume_db = volume
	sound.pitch_scale = pitch
	sound.unit_size = 2.0
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()


## 눈에 보이게 떨어진다: 물방울이 튀거나 사과가 굴러간다
func _spill() -> void:
	if kind == "crate":
		return
	var world := get_tree().current_scene
	var from := _body.global_transform * Vector3(randf_range(-0.10, 0.10), 0.22, -0.10)
	var ground := _holder.global_position.y
	var way := Vector3(_holder.velocity.x, 0, _holder.velocity.z) * 0.6 + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	if kind == "water":
		var drops := CPUParticles3D.new()
		drops.one_shot = true
		drops.explosiveness = 0.9
		drops.amount = 12
		drops.lifetime = 0.5
		drops.direction = Vector3(way.x, 1.6, way.z).normalized()
		drops.spread = 28.0
		drops.initial_velocity_min = 0.8
		drops.initial_velocity_max = 1.9
		drops.gravity = Vector3(0, -9.0, 0)
		drops.color = Color(0.62, 0.70, 0.74, 0.8)
		drops.mesh = Speck.mesh(0.014)
		world.add_child(drops)
		drops.global_position = from
		drops.finished.connect(drops.queue_free)
		drops.emitting = true
		return
	var apple := Kit.piece("bitten0", "apple")
	world.add_child(apple)
	var tween := apple.create_tween()
	tween.tween_method(func(t: float) -> void:
		var fall := minf(t / 0.35, 1.0)
		apple.global_position = Vector3(from.x + way.x * t, lerpf(from.y, ground, fall * fall) + (absf(sin((t - 0.35) * 9.0)) * 0.08 * maxf(1.0 - t, 0.0) if t > 0.35 else 0.0), from.z + way.z * t)
		apple.rotation = Vector3(way.z, 0, -way.x) * t * 9.0, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(6.0)
	tween.tween_callback(apple.queue_free)
