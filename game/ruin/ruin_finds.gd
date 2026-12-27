class_name RuinFinds
extends Node3D
## 유적에서 건드릴 수 있는 것: 바람을 가르쳐 주는 새긴 돌, 길을 막은 돌무더기, 화로 셋, 푸른 돌, 새김돌, 흩어진 은화.
## 무엇이 어떻게 생겼는지만 말하고, 누가 왜 두었는지는 말하지 않는다.

const CARVING := Vector3(-44.30, -8.24, -123.9)
const RELIC := Vector3(-28.05, -8.86, -113.8)
const TABLET := Vector3(-41.05, -9.38, -125.9)
## 은화가 놓인 자리와 개수
const COINS := [[Vector3(-40.75, -9.40, -122.1), 2], [Vector3(-42.6, -10.40, -110.2), 3], [Vector3(-30.3, -10.40, -118.2), 2], [Vector3(-26.75, -10.0, -112.75), 3]]
const PASSAGE := Vector3(-42.6, -8.35, -120.2)
const FLARE := 2.6               ## 바람에 불길이 커졌다가 가라앉는 시간
const WARM := Color(1.0, 0.50, 0.17)

var opened := false              ## 막힌 길이 뚫렸다
var lit := [false, false, false]
var taken := []                  ## 이미 가져간 것: relic, tablet, coin0...

var _ruin: Ruin
var _clog: Array[Dictionary] = []      # {node, speed, spin, rest}
var _flying := 0.0
var _wall: StaticBody3D
var _fires: Array[Dictionary] = []     # {root, lamp, sound, flare, at}
var _awake := 0.0                # 새긴 돌이 빛나는 정도
var _learning := false
var _lamp := OmniLight3D.new()   # 새긴 돌의 빛
var _glow := OmniLight3D.new()   # 푸른 돌의 빛
var _time := 0.0
var _glints: Array[MeshInstance3D] = []
var _saw_clog := false
var _found := false              # 유적에 와 본 적이 있다
var _sound := AudioStreamPlayer3D.new()
var _dust := CPUParticles3D.new()


func _init(ruin: Ruin) -> void:
	_ruin = ruin


func _ready() -> void:
	name = "Finds"
	add_to_group("kindling")
	_sound.unit_size = 7.0
	_sound.max_distance = 40.0
	add_child(_sound)
	_stack_clog()
	for i in _ruin.plan.braziers.size():
		_add_brazier(i)
	_add_carving()
	_add_dust()
	Memory.keep(self, "ruin")
	_place_finds()


func remember() -> Dictionary:
	return {opened = opened, lit = lit.duplicate(), taken = taken.duplicate(), found = _found}


func recall(kept: Dictionary) -> void:
	opened = kept.get("opened", false)
	taken = kept.get("taken", []).duplicate()
	_found = kept.get("found", false)
	var was: Array = kept.get("lit", [])
	for i in mini(was.size(), lit.size()):
		if was[i]:
			_light_up(i)
	if opened:
		_burst_open(Vector3(-42.6, -8.4, -122.4), 1.0)
		while _flying > 0.0:
			_tumble(1.0 / 60.0)


func _process(delta: float) -> void:
	_time += delta
	if _flying > 0.0:
		_tumble(minf(delta, 0.04))
	_glow_carving(delta)
	for fire: Dictionary in _fires:
		flicker(fire, _time, delta)
	for i in _glints.size():
		if is_instance_valid(_glints[i]):
			_glints[i].scale = Vector3.ONE * maxf(pow(maxf(sin(_time * 1.7 + i * 2.1), 0.0), 6.0), 0.02)
	if "relic" not in taken:
		_glow.light_energy = 0.5 + 0.12 * sin(_time * 1.6)
	var player := get_tree().get_first_node_in_group("player")
	if not _found and player != null and player.global_position.y > Ruin.ROOF and Ruin.COURT.grow(2.0).has_point(Vector2(player.global_position.x, player.global_position.z)):
		_found = true
		_tell("숲이 삼킨 돌담이다. 바닥에 아래로 내려가는 계단이 있다.")
	if not opened and not _saw_clog:
		if player != null and player.global_position.distance_to(PASSAGE + Vector3(0, -1, 0)) < 2.6 and player.facing(PASSAGE) > 0.75:
			_saw_clog = true
			_tell("돌과 뿌리가 길을 막았다. 틈으로 찬 바람이 샌다. 손으로는 어림없다.")


# ---- 막힌 길 ----

func _stack_clog() -> void:
	for i in _ruin.plan.clog.size():
		var spot: Array = _ruin.plan.clog[i]
		var node := _ruin.piece("clog%d" % i)
		node.transform = Transform3D(Basis(Vector3.UP, spot[3]) * Basis(Vector3.RIGHT, spot[4]), Vector3(spot[0], spot[1], spot[2]))
		add_child(node)
		_clog.append({node = node, speed = Vector3.ZERO, spin = Vector3.ZERO, rest = false, root = i >= 13})
	_wall = StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 2.3, 0.6)
	var shape := CollisionShape3D.new()
	shape.shape = box
	_wall.add_child(shape)
	_wall.position = PASSAGE
	add_child(_wall)
	var target := WindTarget.new(func(from: Vector3, power: float) -> void:
		if not opened and from.z < PASSAGE.z:
			opened = true
			_burst_open(from, power)
			_play_at("stones_fall", PASSAGE, 6.0)
			_dust.restart()
			get_tree().call_group("listeners", "hear", PASSAGE + Vector3(0, 0, 1.5), 10.0)
			get_tree().get_first_node_in_group("player").quake(0.05)
			_tell("막혔던 길이 뚫렸다."))
	target.position = PASSAGE
	add_child(target)


func _burst_open(from: Vector3, power: float) -> void:
	_wall.queue_free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in _clog.size():
		var bit := _clog[i]
		var way: Vector3 = (bit.node.position - from).normalized()
		bit.speed = Vector3(way.x * 1.5 + dice.randf_range(-0.9, 0.9), dice.randf_range(0.4, 2.0), dice.randf_range(3.4, 7.0) * lerpf(1.0, power, 0.5))
		bit.spin = Vector3(dice.randf_range(3, 9), dice.randf_range(-4, 4), dice.randf_range(-4, 4))
	_flying = 3.0


## 돌이 날아가 홀 바닥에 구른다. 한쪽으로 치우쳐 멈춰 지나갈 자리를 남긴다
func _tumble(delta: float) -> void:
	_flying -= delta
	for bit: Dictionary in _clog:
		if bit.rest:
			continue
		var node: Node3D = bit.node
		bit.speed.y -= 9.8 * delta
		var at: Vector3 = node.position + bit.speed * delta
		if at.z < -119.0:                     # 아직 좁은 길 안이다
			at.x = clampf(at.x, -43.0, -42.2)
		elif at.z < -116.4 and bit.speed.y <= 0.0:
			at.x = move_toward(at.x, -43.3 if at.x < -42.6 else -41.5, delta * 2.2)
		at.x = clampf(at.x, -43.75, -38.5)
		at.z = minf(at.z, -109.0)
		var ground := (-9.4 if at.z < -119.2 else lerpf(-9.4, -10.4, clampf((at.z + 119.2) / 1.5, 0.0, 1.0))) + (0.12 if bit.root else 0.17)
		if at.y < ground:
			at.y = ground
			bit.speed = Vector3(bit.speed.x * 0.6, absf(bit.speed.y) * 0.22, bit.speed.z * 0.62)
			bit.spin *= 0.5
			if bit.speed.length() < 0.5:
				bit.rest = true
		node.position = at
		if bit.spin.length() > 0.05:
			node.rotate(bit.spin.normalized(), bit.spin.length() * delta)
	if _flying <= 0.0:
		for bit: Dictionary in _clog:
			bit.rest = true


# ---- 화로 ----

func _add_brazier(index: int) -> void:
	var spot: Array = _ruin.plan.braziers[index]
	var at := Vector3(spot[0], spot[1], spot[2])
	_fires.append(make_fire(_ruin, self, at))
	var target := WindTarget.new(func(_from: Vector3, _power: float) -> void:
		if lit[index]:
			_fires[index].flare = 1.0
			_play_at("fire_burst", at, 0.0, "res://player/"))
	target.position = at + Vector3(0, 1.0, 0)
	add_child(target)


## 타는 불이 일렁인다. 바람을 받으면(flare) 커졌다가 가라앉는다
static func flicker(fire: Dictionary, time: float, delta: float, strong := 1.0) -> void:
	if not fire.root.visible:
		return
	fire.flare = move_toward(fire.flare, 0.0, delta / FLARE)
	var much: float = fire.flare * fire.flare
	var wave := 0.88 + 0.14 * sin(time * 17.0 + fire.at.x) * sin(time * 9.3 + fire.at.z)
	fire.root.scale = Vector3(1.0 + 0.5 * much, 1.0 + 1.6 * much, 1.0 + 0.5 * much) * lerpf(0.45, 1.0, strong)
	fire.lamp.light_energy = (2.0 + 4.5 * much) * wave * strong
	fire.lamp.omni_range = 6.5 + 4.5 * much


## 아직 불이 없는 화로를 세운다: {root 불꽃, lamp, sound, flare, at 불이 있는 자리}
static func make_fire(ruin: Ruin, into: Node3D, at: Vector3) -> Dictionary:
	var node := ruin.piece("brazier")
	node.position = at
	into.add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = 0.42
	drum.height = 1.0
	shape.shape = drum
	shape.position.y = 0.5
	body.add_child(shape)
	node.add_child(body)
	var root := Node3D.new()
	root.position = Vector3(0, 0.84, 0)
	root.visible = false
	node.add_child(root)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	var flame := ShaderMaterial.new()
	flame.shader = load("res://bakery/shaders/flame.gdshader")
	flame.set_shader_parameter("speed", 1.1)
	flame.set_shader_parameter("strength", 2.6)
	for i in 4:
		var tongue := MeshInstance3D.new()
		tongue.mesh = quad
		tongue.material_override = flame
		tongue.position = [Vector3(0, 0, 0), Vector3(-0.15, -0.02, 0.10), Vector3(0.14, -0.02, 0.08), Vector3(0.02, -0.02, -0.15)][i]
		tongue.scale = Vector3(0.52, 0.80, 1.0) * [1.0, 0.72, 0.78, 0.7][i]
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(tongue)
	var lamp := OmniLight3D.new()
	lamp.light_color = WARM
	lamp.omni_attenuation = 1.2
	lamp.position = at + Vector3(0, 1.75, 0)
	lamp.visible = false
	into.add_child(lamp)
	var crackle := AudioStreamPlayer3D.new()
	crackle.stream = load("res://bakery/sounds/fire.ogg")
	crackle.stream.loop = true
	crackle.unit_size = 2.2
	crackle.max_distance = 16.0
	crackle.position.y = 1.0
	node.add_child(crackle)
	return {root = root, lamp = lamp, sound = crackle, flare = 0.0, at = at + Vector3(0, 0.95, 0)}


## 불이 그 자리에서 터졌다. 가까운 화로에 옮겨붙는다
func kindle(at: Vector3) -> void:
	for i in _fires.size():
		if not lit[i] and _fires[i].at.distance_to(at) < 1.05:
			_light_up(i)
			_fires[i].flare = 0.8
			_tell("화로에 불이 붙었다.")


func _light_up(index: int) -> void:
	lit[index] = true
	_fires[index].root.visible = true
	_fires[index].lamp.visible = true
	_fires[index].sound.play()


# ---- 새긴 돌 ----

func _add_carving() -> void:
	_lamp.light_color = Color(0.25, 1.0, 0.86)
	_lamp.omni_range = 4.5
	_lamp.position = CARVING + Vector3(0.7, 0.1, 0)
	_lamp.light_energy = 0.0
	add_child(_lamp)
	var spot := Spot.new(CARVING, 1.9, func() -> String: return "" if Magic.knows_wind or _learning else "새긴 돌에 손 대기")
	spot.used.connect(_learn)
	add_child(spot)


## 배우기 전에는 숨 쉬듯 희미하게, 손을 대면 환하게, 배운 뒤에는 잔잔하게 빛난다
func _glow_carving(delta: float) -> void:
	var goal := 1.0 if _learning else 0.24 if Magic.knows_wind else 0.10 + 0.07 * sin(_time * 1.3)
	_awake = move_toward(_awake, goal, delta * 0.55)
	_ruin.surface("carving").set_shader_parameter("awake", _awake)
	_lamp.light_energy = _awake * _awake * 2.4
	_lamp.visible = _awake > 0.05


func _learn() -> void:
	_learning = true
	var player := get_tree().get_first_node_in_group("player")
	var hand: Node3D = player.camera().get_node("Hand")
	var bare: bool = not hand.is_holding()
	player.face(CARVING)
	_play_at("carving_wake", CARVING, 3.0)
	if bare:
		hand.reach(0.8)
	await get_tree().create_timer(2.6).timeout
	player.quake(0.035)
	Magic.knows_wind = true
	get_tree().call_group("wind_spell", "make_room", false)
	_play_at("wind_gust", CARVING, 0.0, "res://player/")
	_tell("바람이 손끝에 감긴다. 이제 바람을 부를 수 있다.")
	await get_tree().create_timer(1.2).timeout
	if bare and not hand.is_holding():
		hand.lower()
	_learning = false


# ---- 찾는 것 ----

func _place_finds() -> void:
	if "relic" not in taken:
		var relic := _ruin.piece("relic")
		relic.position = RELIC
		_glow.light_color = Color(0.35, 0.85, 1.0)
		_glow.omni_range = 3.2
		_glow.position = Vector3(-0.25, 0.25, 0)
		relic.add_child(_glow)
		_offer("relic", relic, "푸른 돌 집기", func() -> void:
			Magic.stone = true
			_play_at("carving_wake", RELIC, 0.0)
			player_shiver()
			_tell("푸른 돌을 집었다. 손안에서 마법이 맑아진다.")
			# 받침에서 돌이 떨어지는 소리가 홀까지 울린다
			await get_tree().create_timer(1.6).timeout
			_play_at("stones_fall", RELIC, 0.0)
			get_tree().call_group("listeners", "hear", RELIC, 14.0))
	if "tablet" not in taken:
		var tablet := _ruin.piece("tablet")
		tablet.position = TABLET
		tablet.rotation = Vector3(0, 0.6, 0)
		_offer("tablet", tablet, "새김돌 줍기", func() -> void:
			Finds.put("tablet")
			_play_at("stone_pick", TABLET)
			_tell("손바닥만 한 새김돌이다. 벽에 새긴 것과 같은 소용돌이가 있다."))
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in COINS.size():
		if "coin%d" % i in taken:
			continue
		var pile := Node3D.new()
		pile.position = COINS[i][0]
		for k: int in COINS[i][1]:
			var coin := _ruin.piece("coin")
			coin.scale = Vector3.ONE * 2.0
			coin.position = Vector3(dice.randf_range(-0.07, 0.07), 0.008 + 0.004 * k, dice.randf_range(-0.07, 0.07))
			coin.rotation = Vector3(dice.randf_range(-0.15, 0.15), dice.randf() * TAU, dice.randf_range(-0.15, 0.15))
			pile.add_child(coin)
		var glint := MeshInstance3D.new()      # 빛 마법을 받으면 은이 반짝인다
		glint.mesh = Speck.mesh(0.07)
		glint.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glint.mesh.material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glint.mesh.material.billboard_keep_scale = true
		glint.mesh.material.albedo_color = Color(0.8, 0.85, 0.95)
		glint.mesh.material.disable_fog = true
		glint.position.y = 0.035
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pile.add_child(glint)
		_glints.append(glint)
		_offer("coin%d" % i, pile, "옛 은화 줍기", func() -> void:
			Finds.put("coin", COINS[i][1])
			_play_at("coins", COINS[i][0], 0.0, "res://system/")
			_tell("검게 바랜 은화 %s 닢. 처음 보는 무늬다." % Purse.words(COINS[i][1])))


func _offer(key: String, thing: Node3D, words: String, gain: Callable) -> void:
	add_child(thing)
	var spot := Spot.new(Vector3(0, 0.03, 0), 2.7, func() -> String: return words)
	thing.add_child(spot)
	spot.used.connect(func() -> void:
		taken.append(key)
		thing.queue_free()
		gain.call())


func player_shiver() -> void:
	get_tree().get_first_node_in_group("player").quake(0.02)


func _add_dust() -> void:
	_dust.emitting = false
	_dust.one_shot = true
	_dust.position = PASSAGE + Vector3(0, 0, 0.6)
	_dust.explosiveness = 0.85
	_dust.amount = 26
	_dust.lifetime = 2.2
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.6, 0.9, 0.2)
	_dust.direction = Vector3(0, 0, 1)
	_dust.spread = 35.0
	_dust.gravity = Vector3(0, -0.3, 0)
	_dust.initial_velocity_min = 0.6
	_dust.initial_velocity_max = 3.2
	_dust.damping_max = 2.0
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 1.7
	_dust.color = Color(0.20, 0.175, 0.145)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.1, 0.35], [1.0, 0.0]])
	_dust.mesh = Speck.mesh(0.42)
	add_child(_dust)


func _play_at(sound: String, at: Vector3, louder := 0.0, folder := "res://ruin/sounds/") -> void:
	_sound.stream = load(folder + sound + ".ogg")
	_sound.position = at
	_sound.volume_db = louder
	_sound.play()


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
