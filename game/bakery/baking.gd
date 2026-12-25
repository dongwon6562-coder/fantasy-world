class_name BakeryWork
extends Node3D
## 빵 굽기: 작업대에서 반죽을 들고, 화덕에 넣고, 노릇해지면 꺼낸다. 오래 두면 탄다.

const BAKE_TIME := 34.0                             ## 노릇해지기까지 걸리는 시간(초)
const TABLE := Vector3(-4.35, 1.0, -7.62)
const MOUTH := Vector3(-5.30, 1.12, -9.42)
const BAKE_PLACE := Vector3(-5.66, 0.985, -9.62)    ## 불 옆의 구울 자리
const DOUGHS := 6

var _doughs: Array[MeshInstance3D] = []
var _loaf: Bread                 # 화덕 속의 빵
var _placed: Array[Bread] = []   # 작업대에 내려놓은 빵
var _moving := false
var _steam: CPUParticles3D
var _told := 0
var _today := 0


func _init(room: Node3D) -> void:
	for i in DOUGHS:
		_doughs.append(room.find_child("dough__dough%d" % i, true, false))


func _ready() -> void:
	_spot(TABLE, 1.75, _table_label, _use_table)
	_spot(MOUTH, 1.9, _oven_label, _use_oven)
	_steam = _make_steam()
	add_child(_steam)
	_today = Day.count
	Memory.keep(self, "oven")
	Day.changed.connect(_restock)


func remember() -> Dictionary:
	return {
		doughs = _doughs.filter(func(dough: MeshInstance3D) -> bool: return dough.visible).size(), today = _today,
		loaf = _loaf.remember() if _loaf else {}, placed = _placed.map(func(bread: Bread) -> Dictionary: return bread.remember()),
	}


func recall(kept: Dictionary) -> void:
	_today = int(kept.get("today", 0))
	for i in DOUGHS:
		_doughs[i].visible = i >= DOUGHS - int(kept.get("doughs", DOUGHS))
	for bread: Dictionary in kept.get("placed", []):
		_place(Bread.revive(bread))
	if kept.get("loaf", {}):
		_loaf = Bread.revive(kept.loaf)
		_loaf.position = BAKE_PLACE
		_loaf.rotation = Vector3(0, 0.6, 0)
		_told = 0 if _loaf.baked < Bread.PALE else 1 if _loaf.baked < Bread.BURNT else 2
		add_child(_loaf)


func _place(bread: Bread) -> void:
	var i := _placed.size()
	bread.position = Vector3(-3.92 + 0.17 * (i % 3), 0.983 + 0.075 * floorf(i / 3.0), -7.25 - 0.02 * (i % 2))
	bread.rotation = Vector3(0, i * 1.7, 0)
	_placed.append(bread)
	add_child(bread)


## 날이 밝으면 작업대에 새 반죽이 놓인다. 플레이어가 보고 있을 때는 미룬다
func _restock() -> void:
	if is_inside_tree() and _today != Day.count and Place.of(_player().global_position) != "bakery":
		_today = Day.count
		for dough in _doughs:
			dough.visible = true


func _process(delta: float) -> void:
	if _loaf == null or _moving:
		return
	_loaf.baked = minf(_loaf.baked + delta / BAKE_TIME, 2.0)
	var burnt := smoothstep(Bread.BURNT - 0.15, 1.8, _loaf.baked)
	_steam.emitting = _loaf.baked > 0.45
	_steam.color = Color(0.9, 0.82, 0.74, 0.10).lerp(Color(0.05, 0.045, 0.04, 0.42), burnt)
	if _told == 0 and _loaf.baked > Bread.PALE + 0.12:
		_told = 1
		_tell("고소한 냄새가 난다. 껍질에 색이 돌기 시작했다.")
	elif _told == 1 and _loaf.baked > Bread.BURNT - 0.08:
		_told = 2
		_tell("탄 냄새가 난다!")


func _spot(at: Vector3, reach: float, label: Callable, action: Callable) -> void:
	var spot := Spot.new(at, reach, label)
	spot.used.connect(action)
	add_child(spot)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)


func _table_label() -> String:
	var held: Bread = _player().held_bread()
	if held == null:
		return "반죽 들기" if _doughs.any(func(dough: MeshInstance3D) -> bool: return dough.visible) else ""
	return "반죽 내려놓기" if held.origin == "dough" else "빵 내려놓기"


func _use_table() -> void:
	var held: Bread = _player().held_bread()
	if held == null:
		for dough in _doughs:
			if dough.visible:
				dough.visible = false
				break
		var bread := Bread.new()
		bread.baked = 0.0
		bread.origin = "dough"
		_player().hold_bread(bread)
		return
	_player().release_bread()
	if held.origin == "dough":
		held.queue_free()
		for dough in _doughs:
			if not dough.visible:
				dough.visible = true
				break
	else:   # 작업대 앞쪽에 나란히 놓는다
		_place(held)


func _oven_label() -> String:
	if _moving:
		return ""
	var held: Bread = _player().held_bread()
	if _loaf == null:
		return "화덕에 넣기" if held != null and held.origin == "dough" else ""
	return "빵 꺼내기" if held == null else ""


func _use_oven() -> void:
	if _loaf == null:
		_loaf = _player().release_bread()
		_loaf.origin = "baked"
		_told = 0
		add_child(_loaf)
		await _slide(MOUTH + Vector3(0.25, -0.04, -0.10), BAKE_PLACE)
	else:
		_steam.emitting = false
		await _slide(BAKE_PLACE, MOUTH + Vector3(0.25, -0.04, -0.10))
		var bread := _loaf
		_loaf = null
		remove_child(bread)
		_player().hold_bread(bread)
		if bread.baked < Bread.PALE:
			_tell("아직 허옇다. 조금 이르게 꺼냈다.")
		elif bread.baked > Bread.BURNT:
			_tell("새까맣게 탔다.")
		else:
			_tell("노릇하게 잘 구워졌다.")


func _slide(from: Vector3, to: Vector3) -> void:
	_moving = true
	_loaf.position = from
	_loaf.rotation = Vector3(0, 0.6, 0)
	var tween := create_tween()
	tween.tween_property(_loaf, "position", to, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	_moving = false


func _make_steam() -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.position = BAKE_PLACE + Vector3(0, 0.07, 0)
	steam.emitting = false
	steam.amount = 14
	steam.lifetime = 1.7
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.045
	steam.direction = Vector3(0.5, 1, 0)
	steam.spread = 12.0
	steam.gravity = Vector3(0.12, 0.05, 0)
	steam.initial_velocity_min = 0.12
	steam.initial_velocity_max = 0.22
	steam.scale_amount_min = 0.10
	steam.scale_amount_max = 0.18
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	steam.color_ramp = ramp
	var puff := QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = load("res://bakery/shaders/steam.gdshader")
	puff.material = material
	steam.mesh = puff
	return steam
