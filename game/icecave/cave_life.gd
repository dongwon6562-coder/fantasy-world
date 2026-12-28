class_name CaveLife
extends Node3D
## 얼음 동굴에서 벌어지는 일: 서리귀 다섯, 언 호수 밑의 서리지네, 금 간 고드름, 불로 녹이는 얼음벽, 먼저 왔던 사람이 남긴 것.
## 누가 왜 이 굴을 찾아왔는지는 다 말하지 않는다.

## 서리귀가 서성이는 자리와 바라보는 쪽
const GAUNTS := [[Vector3(-226.6, 73.9, -114.6), 1.6], [Vector3(-243.6, 61.8, -90.2), 1.9], [Vector3(-249.4, 61.6, -94.6), 0.6], [Vector3(-250.8, 61.6, -89.4), 2.4], [Vector3(-262.0, 54.6, -76.0), 3.0]]
const RETURN := 6                ## 쓰러진 서리귀의 자리에 이만큼 지나면 다른 것이 찾아온다(일)
## 금 간 고드름: 자리(천장은 스스로 찾는다)와 길이
const ICICLES := [[Vector3(-228.2, 75.0, -113.0), 1.5], [Vector3(-241.6, 64.0, -92.6), 2.1], [Vector3(-245.8, 64.0, -89.2), 2.6], [Vector3(-248.6, 64.0, -93.6), 3.0], [Vector3(-251.2, 64.0, -90.6), 2.3], [Vector3(-246.6, 64.0, -95.6), 2.0],
	[Vector3(-265.6, 50.0, -57.6), 3.2], [Vector3(-276.0, 50.0, -55.4), 3.4], [Vector3(-273.4, 50.0, -44.6), 3.0], [Vector3(-279.6, 50.0, -50.4), 3.2], [Vector3(-264.8, 50.0, -48.8), 2.8]]
const WALL := Vector3(-247.1, 61.7, -100.2)       ## 작은 방을 막은 얼음벽
const THICK := 3                 ## 불을 이만큼 맞으면 녹는다
const PACK := Vector3(-245.6, 62.05, -108.4)
const HOARD := Vector3(-289.6, 47.7, -34.6)
const CRACK := Vector3(-287.2, 48.9, -34.4)       ## 둥지 안쪽의 바람 새는 틈
const OUTSIDE := Vector3(-206.4, 77.0, -116.6)
const RAIN := [1.3, 2.4]         ## 사나워지면 이만큼마다 고드름이 떨어진다

var cave: IceCave
var beaten := -1                 ## 서리지네를 쓰러뜨린 날
var stripped := false            ## 껍질을 벗겨 냈다
var melted := 0                  ## 얼음벽이 불을 맞은 횟수
var gone := {}                   ## 서리귀의 번호: 쓰러진 날
var taken := []

var creeper: Creeper
var _foes := {}                  # 번호: 서리귀
var _icicles: Array[LooseIcicle] = []
var _hinted := {}                # 이번에 이미 한 말
var _told := {}                  # 한 번만 하는 말
var _dropped := {}               # 고드름의 번호: 떨어진 날
var _wall := MeshInstance3D.new()
var _wall_body := StaticBody3D.new()
var _melt := 0.0
var _steam := CPUParticles3D.new()
var _sound := AudioStreamPlayer3D.new()
var _under := AudioStreamPlayer.new()
var _built := false
var _minding := false
var _rain := 2.0
var _going := false
var _day := -1


func _init(own: IceCave) -> void:
	cave = own


func _ready() -> void:
	name = "CaveLife"
	add_to_group("cave_life")
	add_to_group("kindling")
	_sound.unit_size = 8.0
	_sound.max_distance = 70.0
	add_child(_sound)
	_under.stream = load("res://icecave/sounds/beneath.ogg")
	(_under.stream as AudioStreamOggVorbis).loop = true
	_under.volume_db = -60.0
	add_child(_under)
	Memory.keep(self, "icecave")


func remember() -> Dictionary:
	var drops := _dropped.duplicate()
	for i in _icicles.size():
		if _icicles[i].fallen >= 0:
			drops[str(i)] = _icicles[i].fallen
		else:
			drops.erase(str(i))
	return {beaten = beaten, stripped = stripped, melted = melted, gone = gone.duplicate(), taken = taken.duplicate(), told = _told.duplicate(), drops = drops}


func recall(kept: Dictionary) -> void:
	beaten = int(kept.get("beaten", -1))
	stripped = kept.get("stripped", false)
	melted = clampi(int(kept.get("melted", 0)), 0, THICK)
	gone = kept.get("gone", {}).duplicate()
	taken = kept.get("taken", []).duplicate()
	_told = kept.get("told", {}).duplicate()
	_dropped = kept.get("drops", {}).duplicate()


## 굴에 처음 다가갈 때 짓는다
func _build() -> void:
	_built = true
	_day = Day.count
	for i in ICICLES.size():
		var one := LooseIcicle.new(ICICLES[i][0], ICICLES[i][1], 100 + i)
		add_child(one)
		one.hang()
		_icicles.append(one)
	_regrow()
	_fill()
	creeper = Creeper.new()
	creeper.lake = cave.look("ice", "lake")
	add_child(creeper)
	creeper.slain.connect(_on_slain)
	if beaten >= 0:
		creeper.lie_dead()
		_offer_shell()
	_raise_wall()
	_place_finds()


## 며칠이 지나면 고드름이 다시 자라고 빈자리에 다른 서리귀가 찾아온다
func _regrow() -> void:
	for i in _icicles.size():
		var day: int = maxi(int(_dropped.get(str(i), -1)), _icicles[i].fallen)
		_icicles[i].restore(day if day >= 0 and Day.count - day < LooseIcicle.REGROW else -1)
	_dropped.clear()


func _fill() -> void:
	for i in GAUNTS.size():
		var key := str(i)
		if gone.has(key) and Day.count - int(gone[key]) < RETURN or _foes.has(i) and is_instance_valid(_foes[i]) and not _foes[i].is_out():
			continue
		gone.erase(key)
		if _foes.has(i) and is_instance_valid(_foes[i]):
			_foes[i].queue_free()
		var one := Gaunt.new(GAUNTS[i][0], GAUNTS[i][1])
		add_child(one)
		one.slain.connect(func() -> void: gone[key] = Day.count)
		_foes[i] = one


# ---------------------------------------------------------------- 날마다

func _process(delta: float) -> void:
	var player := _player()
	if player == null:
		return
	var at := player.global_position
	var near := at.distance_to(IceCave.MOUTH) < 60.0 or IceCave.holds(at)
	if not _built:
		if near:
			_build()
		return
	var room := IceCave.room_of(at)
	_rest(near)
	if not near:
		_mind()
		return
	if room == "" and Day.count != _day and at.distance_to(IceCave.MOUTH) > 20.0:
		_day = Day.count
		_regrow()
		_fill()
	if room != "":
		_tell_once("enter", "바깥의 바람 소리가 뚝 끊긴다. 얼음이 푸르게 숨을 쉬는 것 같다.")
		get_tree().call_group("notebook", "learn", "icecave")
	if room == "wind" and not _told.has("hush"):
		_tell_once("hush", "여기서는 발소리가 끝없이 울린다. 몸을 숙이고 천천히 걷자.")
	if room == "lake" and beaten < 0:
		_tell_once("lake", "바닥이 통째로 언 호수다. 얼음이 낮게 운다.")
	_mind()
	_rumble(delta, room)
	_drip(delta, room)
	if _melt > 0.0:
		_melt = maxf(_melt - delta * 0.8, 0.0)
		_show_wall()


## 멀리 있으면 몬스터도 쉰다. 보이지 않는 방의 것은 그리지 않는다
func _rest(near: bool) -> void:
	var seen: Array = IceCave.SEEN.get(cave._room, [])
	for i: int in _foes:
		var foe: Gaunt = _foes[i]
		if not is_instance_valid(foe):
			continue
		foe.process_mode = PROCESS_MODE_INHERIT if near and (foe.get_node_or_null("Chill") == null or not Chill.is_frozen(foe)) else PROCESS_MODE_DISABLED
		foe.visible = near and IceCave.room_of(foe.global_position + Vector3(0, 0.5, 0)) in seen
	creeper.process_mode = PROCESS_MODE_INHERIT if near and ("lake" in seen or creeper.is_hunting()) else PROCESS_MODE_DISABLED
	creeper.visible = creeper.visible and "lake" in seen
	for one in _icicles:
		one.visible = near


## 싸우는 동안에는 저절로 저장하지 않는다. 쓰러지면 싸우기 바로 전으로 돌아간다
func _mind() -> void:
	var danger: bool = creeper.is_hunting() or _foes.values().any(func(foe: Variant) -> bool: return is_instance_valid(foe) and foe.is_hunting())
	if danger == _minding:
		return
	_minding = danger
	if danger and not Memory.risky:
		Memory.save()
	Memory.risky = danger


## 호수 밑에서 무엇이 지나가는 울림
func _rumble(delta: float, room: String) -> void:
	var goal := -60.0
	if beaten < 0 and room in ["lake", "nest"] and creeper.is_below():
		goal = -4.0
	_under.volume_db = move_toward(_under.volume_db, goal, delta * 40.0)
	if goal > -50.0 and not _under.playing:
		_under.play()
	elif _under.volume_db < -55.0 and _under.playing:
		_under.stop()


## 서리지네가 사나워지면 천장의 고드름이 사람 둘레로 떨어진다
func _drip(delta: float, room: String) -> void:
	if not creeper.fierce or not creeper.is_hunting() or room != "lake":
		return
	_rain -= delta
	if _rain > 0.0:
		return
	_rain = randf_range(RAIN[0], RAIN[1])
	var at: Vector3 = _player().global_position + _player().velocity * 0.7 + Vector3(randf_range(-2.4, 2.4), 2.0, randf_range(-2.4, 2.4))
	var one := LooseIcicle.new(at, randf_range(1.6, 2.6), randi(), true)
	add_child(one)
	one.hang()
	one.loosen()


## 큰 소리는 굴 전체의 고드름을 흔든다
func hear(at: Vector3, loud: float) -> void:
	get_tree().call_group("listeners", "hear", at, loud)


## 싸움에서 알게 되는 것. 굴에 들어올 때마다 한 번씩만 말한다
func hint(key: String, words: String) -> void:
	if not _hinted.has(key):
		_hinted[key] = true
		_tell(words)


# ---------------------------------------------------------------- 얼음벽

func _raise_wall() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(4.6, 4.2)
	sheet.subdivide_width = 24
	sheet.subdivide_depth = 22
	var tool := SurfaceTool.new()
	tool.create_from(sheet, 0)
	var data := MeshDataTool.new()
	data.create_from_surface(tool.commit(), 0)
	var bumps := FastNoiseLite.new()
	bumps.seed = 5
	bumps.frequency = 0.55
	for i in data.get_vertex_count():
		var v := data.get_vertex(i)
		v.z = bumps.get_noise_2d(v.x, v.y) * 0.55 + 0.25 * cos(v.y * 0.7)
		data.set_vertex(i, v)
		var rim := smoothstep(2.3, 0.9, Vector2(v.x, v.y * 1.1).length())
		var pack := smoothstep(0.75, 0.3, Vector2(v.x * 0.8, v.y + 0.95).length())       # 얼음 너머로 비치는 짐
		data.set_vertex_color(i, Color(lerpf(0.35, 0.95, rim) * (1.0 - 0.45 * pack), lerpf(0.13, 0.20, rim) * (1.0 - 0.45 * pack), 0.05 * rim * (1.0 - pack), 0.0))
	var mesh := ArrayMesh.new()
	data.commit_to_surface(mesh)
	tool.create_from(mesh, 0)
	tool.generate_normals()
	_wall.mesh = tool.commit()
	_wall.material_override = cave.look("ice", "")
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wall)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4.4, 4.2, 0.5)
	_wall_body.add_child(shape)
	_wall.add_child(_wall_body)
	_steam.amount = 26
	_steam.lifetime = 1.8
	_steam.one_shot = true
	_steam.emitting = false
	_steam.explosiveness = 0.35
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam.emission_box_extents = Vector3(1.0, 1.2, 0.3)
	_steam.direction = Vector3.UP
	_steam.spread = 40.0
	_steam.gravity = Vector3(0, 0.5, 0)
	_steam.initial_velocity_max = 0.9
	_steam.scale_amount_min = 0.6
	_steam.scale_amount_max = 1.7
	_steam.color = Color(0.78, 0.88, 0.94)
	_steam.color_ramp = Speck.fade([[0.0, 0.0], [0.2, 0.32], [1.0, 0.0]])
	_steam.mesh = Speck.mesh(0.9)
	_steam.position = WALL + Vector3(0, 1.2, 0.6)
	add_child(_steam)
	var spot := Spot.new(WALL + Vector3(0, 1.3, 0.7), 2.6, func() -> String: return "얼음벽 들여다보기" if melted < THICK and not _hinted.has("wall") else "")
	spot.used.connect(func() -> void: hint("wall", "얼음 너머에 누가 놓고 간 짐이 비친다. 칼로는 어림없다. 불이라면 녹을까."))
	add_child(spot)
	_show_wall()


## 녹을수록 얇아지며 바닥으로 가라앉는다
func _show_wall() -> void:
	var left := 1.0 - (melted - _melt) / THICK
	_wall.visible = left > 0.02
	_wall.position = WALL + Vector3(0, 1.75 - 3.4 * (1.0 - left) * (1.0 - left), 0)
	_wall_body.process_mode = PROCESS_MODE_INHERIT if melted < THICK else PROCESS_MODE_DISABLED
	(_wall_body.get_child(0) as CollisionShape3D).set_deferred("disabled", melted >= THICK)


## 불이 그 자리에서 터졌다
func kindle(at: Vector3) -> void:
	if not _built or melted >= THICK or at.distance_to(WALL + Vector3(0, 1.2, 0)) > 2.2:
		return
	melted += 1
	_melt = 1.0
	_steam.restart()
	_play("res://icecave/sounds/melt.ogg", WALL + Vector3(0, 1, 0), 3.0)
	_tell(["", "얼음이 땀을 흘리듯 녹아내린다. 조금 얇아졌다.", "저편이 또렷이 비친다. 한 번만 더.", "얼음벽이 무너져 내렸다. 안에 작은 방이 있다."][melted])


# ---------------------------------------------------------------- 찾는 것

func _place_finds() -> void:
	if "pack" not in taken:
		var pack := _bundle()
		_offer("pack", PACK, pack, "얼어붙은 짐 풀어 보기", _open_pack)
	if "hoard" not in taken:
		_offer("hoard", HOARD, _ores(), "둥지의 푸른 쇠 줍기", func() -> void: Gear.gain({"blue": 3}, "뼈 사이에서 빛나고 있었다. "))
	var way := Spot.new(CRACK, 2.6, func() -> String: return "" if _going or creeper.is_hunting() else "바람 새는 틈으로 나가기")
	way.used.connect(_leave)
	add_child(way)


## 먼저 왔던 사람의 짐: 둘둘 만 담요와 가죽 자루
func _bundle() -> Node3D:
	var pile := Node3D.new()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.22, 0.17, 0.12)
	cloth.roughness = 0.95
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.36, 0.30, 0.20)
	rope.roughness = 1.0
	var roll := CapsuleMesh.new()
	roll.radius = 0.15
	roll.height = 0.72
	var sack := SphereMesh.new()
	sack.radius = 0.24
	sack.height = 0.44
	for part: Array in [[roll, cloth, Vector3(0, 0.36, 0), Vector3(0, 0.3, PI / 2)], [sack, cloth, Vector3(0.05, 0.18, 0.02), Vector3(0.1, 0, 0.2)]]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = part[1]
		node.position = part[2]
		node.rotation = part[3]
		pile.add_child(node)
	for side: float in [-0.18, 0.18]:
		var loop := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.142
		ring.outer_radius = 0.172
		loop.mesh = ring
		loop.material_override = rope
		loop.position = Vector3(side, 0.36, -side * 0.3)
		loop.rotation = Vector3(0, 0.3, PI / 2)
		pile.add_child(loop)
	return pile


func _ores() -> Node3D:
	var pile := Node3D.new()
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.16, 0.24, 0.34)
	look.roughness = 0.35
	look.emission_enabled = true
	look.emission = Color(0.012, 0.055, 0.12)
	for i in 5:
		var lump := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.10 - 0.010 * i
		ball.height = 0.15 - 0.012 * i
		ball.radial_segments = 7
		ball.rings = 3
		lump.mesh = ball
		lump.material_override = look
		lump.position = Vector3(cos(i * 2.4) * 0.15, 0.05, sin(i * 2.4) * 0.15)
		lump.rotation = Vector3(i, i * 1.7, 0.4)
		pile.add_child(lump)
	return pile


func _open_pack() -> void:
	Purse.gain(14)
	Gear.gain({"blue": 1, "pelt": 2})
	await get_tree().create_timer(3.2).timeout
	_tell("쪽지가 얼어붙어 있다. \"놈의 등은 바위 같다. 일어설 때 배를 보았다. 불을 더 가져왔어야 했다.\"")
	get_tree().call_group("notebook", "learn", "creeper")


func _offer(key: String, at: Vector3, thing: Node3D, words: String, gain: Callable) -> void:
	add_child(thing)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 2.5, 0)))
	thing.position = hit.position if hit else at
	var spot := Spot.new(Vector3(0, 0.3, 0), 2.4, func() -> String: return words)
	thing.add_child(spot)
	spot.used.connect(func() -> void:
		taken.append(key)
		thing.queue_free()
		_play("res://ruin/sounds/stone_pick.ogg", at, 0.0)
		gain.call())


func _on_slain() -> void:
	beaten = Day.count
	stripped = false
	Requests.count_deed("hunt", "creeper")
	get_tree().call_group("notebook", "learn", "creeper")
	await get_tree().create_timer(2.6).timeout
	_tell("긴 몸이 풀썩 내려앉았다. 호수가 조용해졌다.")
	_offer_shell()


func _offer_shell() -> void:
	if stripped:
		return
	var spot := Spot.new(Vector3.ZERO, 3.2, func() -> String: return "서리 껍질 벗겨 내기")
	add_child(spot)
	spot.global_position = creeper.body.head.origin + Vector3(0, 0.3, 0)
	spot.used.connect(func() -> void:
		stripped = true
		spot.queue_free()
		Gear.gain({"rime": 5, "hook": 1}, "손이 시리다. "))


## 틈으로 기어 나오면 굴의 어귀다
func _leave() -> void:
	_going = true
	var player := _player()
	player.face(CRACK)
	_play("res://player/wind_gust.ogg", CRACK, -4.0)
	var layer := CanvasLayer.new()
	layer.layer = 8
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0.02, 0.04, 0.06, 0.0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dark)
	add_child(layer)
	var fall := create_tween()
	fall.tween_property(dark, "color:a", 1.0, 0.9)
	fall.tween_interval(0.7)
	await fall.finished
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(OUTSIDE + Vector3(0, 3, 0), OUTSIDE - Vector3(0, 7, 0)))
	player.velocity = Vector3.ZERO
	player.global_position = (hit.position if hit else OUTSIDE) + Vector3(0, 0.05, 0)
	player.face(player.global_position + Vector3(5, 1.2, 2))
	await get_tree().create_timer(0.4).timeout
	if Company.here != null and Company.here.friend != null:
		Company.here.friend.rejoin()
	var rise := create_tween()
	rise.tween_property(dark, "color:a", 0.0, 1.3)
	await rise.finished
	layer.queue_free()
	_going = false
	_tell("좁은 틈을 한참 기어올라 바깥으로 나왔다. 햇빛이 낯설다." if Day.night < 0.5 else "좁은 틈을 한참 기어올라 바깥으로 나왔다. 별이 가깝다.")


# ---------------------------------------------------------------- 도움

func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _play(path: String, at: Vector3, louder: float) -> void:
	_sound.stream = load(path)
	_sound.global_position = at
	_sound.volume_db = louder
	_sound.play()


func _tell_once(key: String, words: String) -> void:
	if not _told.has(key):
		_told[key] = true
		_tell(words)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
