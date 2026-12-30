class_name BakeryWork
extends Node3D
## 빵 굽기: 작업대에서 반죽을 들고, 화덕에 넣고, 노릇해지면 꺼낸다. 오래 두면 탄다.

const BAKE_TIME := 34.0                             ## 노릇해지기까지 걸리는 시간(초)
const TABLE := Vector3(-4.35, 1.0, -7.62)
const MOUTH := Vector3(-5.30, 1.12, -9.42)
const BAKE_PLACES: Array[Vector3] = [Vector3(-5.66, 0.985, -9.62), Vector3(-5.47, 0.985, -9.46), Vector3(-5.45, 0.985, -9.68)]    ## 불 옆의 구울 자리
const DOUGHS := 6

var _doughs: Array[MeshInstance3D] = []
var _loaves: Array[Bread] = [null, null, null]     # 화덕 속의 빵
var _placed: Array[Bread] = []   # 작업대에 내려놓은 빵
var _moving := false
var _steams: Array[CPUParticles3D] = []
var _told: Array[int] = [0, 0, 0]
var _today := 0


func _init(room: Node3D) -> void:
	for i in DOUGHS:
		_doughs.append(room.find_child("dough__dough%d" % i, true, false))


func _ready() -> void:
	_spot(TABLE, 1.75, _table_label, _use_table)
	_spot(MOUTH, 1.9, _oven_label, _use_oven)
	add_to_group("bakery_work")
	for place in BAKE_PLACES:
		_steams.append(_make_steam(place))
		add_child(_steams[-1])
	_today = Day.count
	Memory.keep(self, "oven")
	Day.changed.connect(_restock)


func remember() -> Dictionary:
	return {
		doughs = _doughs.filter(func(dough: MeshInstance3D) -> bool: return dough.visible).size(), today = _today,
		loaves = _loaves.map(func(bread: Bread) -> Dictionary: return bread.remember() if bread != null else {}), placed = _placed.map(func(bread: Bread) -> Dictionary: return bread.remember()),
	}


func recall(kept: Dictionary) -> void:
	_today = int(kept.get("today", 0))
	for i in DOUGHS:
		_doughs[i].visible = i >= DOUGHS - int(kept.get("doughs", DOUGHS))
	for bread: Dictionary in kept.get("placed", []):
		_place(Bread.revive(bread))
	var inside: Array = kept.get("loaves", [kept.get("loaf", {})])      # 0.1.10까지는 하나만 구웠다
	for i in mini(inside.size(), _loaves.size()):
		if inside[i]:
			var bread := Bread.revive(inside[i])
			bread.position = BAKE_PLACES[i]
			bread.rotation = Vector3(0, 0.6 + i * 1.3, 0)
			_told[i] = 0 if bread.baked < Bread.PALE else 1 if bread.baked < Bread.BURNT else 2
			_loaves[i] = bread
			add_child(bread)


## 작업대에 올려 둔, 손대지 않은 구운 빵의 수
func baked_loaves() -> int:
	return _placed.filter(_is_whole).size()


func _is_whole(bread: Bread) -> bool:
	return bread.origin == "baked" and bread.eaten == 0


## 주인이 구운 빵을 거둬 간다. 그 가운데 노릇한 것의 수를 돌려준다
func hand_in(count: int) -> int:
	var ready := _placed.filter(_is_whole)
	ready.sort_custom(func(a: Bread, b: Bread) -> bool: return _is_golden(a) and not _is_golden(b))
	var good := 0
	for bread: Bread in ready.slice(0, count):
		good += int(_is_golden(bread))
		_placed.erase(bread)
		bread.queue_free()
	var rest := _placed
	_placed = []
	for bread in rest:
		remove_child(bread)
		_place(bread)
	return good


static func _is_golden(bread: Bread) -> bool:
	return bread.baked >= Bread.PALE and bread.baked <= Bread.BURNT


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
	for i in _loaves.size():
		var bread := _loaves[i]
		if bread == null or bread.has_meta("moving"):
			continue
		var ripe := bread.baked >= Bread.PALE + 0.12      # 노릇해진 뒤에는 솜씨가 좋을수록 천천히 탄다
		var pace := lerpf(1.0, 0.45, Life.ease_of("bake")) if ripe else 1.25 if Life.has("bake", 1) else 1.0
		bread.baked = minf(bread.baked + delta / BAKE_TIME * pace, 1.12 if Life.has("bake", 5) and bread.baked <= 1.12 else 2.0)
		var burnt := smoothstep(Bread.BURNT - 0.15, 1.8, bread.baked)
		_steams[i].emitting = bread.baked > 0.45
		_steams[i].color = Color(0.9, 0.82, 0.74, 0.10).lerp(Color(0.05, 0.045, 0.04, 0.42), burnt)
		if _told[i] == 0 and bread.baked > Bread.PALE + 0.12:
			_told[i] = 1
			_tell("고소한 냄새가 난다. 껍질에 색이 돌기 시작했다.")
		elif _told[i] == 1 and bread.baked > Bread.BURNT - 0.08:
			_told[i] = 2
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
	if held == null and _player().is_holding():
		return ""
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
	if held != null:
		return "화덕에 넣기" if held.origin == "dough" and _loaves.has(null) else ""
	return "빵 꺼내기" if not _player().is_holding() and _loaves.any(func(bread: Bread) -> bool: return bread != null) else ""


func _use_oven() -> void:
	if _player().held_bread() != null:
		var free := _loaves.find(null)
		var dough: Bread = _player().release_bread()
		dough.origin = "baked"
		_told[free] = 0
		_loaves[free] = dough
		add_child(dough)
		dough.rotation = Vector3(0, 0.6 + free * 1.3, 0)
		await _slide(dough, MOUTH + Vector3(0.25, -0.04, -0.10), BAKE_PLACES[free])
		return
	# 가장 많이 구워진 것부터 꺼낸다
	var best := -1
	for i in _loaves.size():
		if _loaves[i] != null and (best < 0 or _loaves[i].baked > _loaves[best].baked):
			best = i
	var bread := _loaves[best]
	_steams[best].emitting = false
	await _slide(bread, BAKE_PLACES[best], MOUTH + Vector3(0.25, -0.04, -0.10))
	_loaves[best] = null
	remove_child(bread)
	bread.craft = Life.level("bake") / Growth.STRIDE
	Life.practise("bake", 1.0 if _is_golden(bread) else 0.3)
	_player().hold_bread(bread)
	if bread.baked < Bread.PALE:
		_tell("아직 허옇다. 조금 이르게 꺼냈다.")
	elif bread.baked > Bread.BURNT:
		_tell("새까맣게 탔다.")
	else:
		_tell("노릇하게 잘 구워졌다.")


func _slide(bread: Bread, from: Vector3, to: Vector3) -> void:
	_moving = true
	bread.set_meta("moving", true)
	bread.position = from
	var tween := create_tween()
	tween.tween_property(bread, "position", to, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	bread.remove_meta("moving")
	_moving = false


func _make_steam(place: Vector3) -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.position = place + Vector3(0, 0.07, 0)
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
