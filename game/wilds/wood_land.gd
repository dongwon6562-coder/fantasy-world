class_name WoodLand
extends Node3D
## 고목 숲에서 살아 움직이는 것들: 빛나는 버섯과 어미 나무 속의 빛, 나무 위 마을의 등불, 반딧불, 떠다니는 포자, 마녀의 솥, 하얀 사슴.

const GLOW := Vector2(-1152, 1012)
const MOTHER := Vector3(-150, 37.55, 1290)
const TOP := 31.0                                 ## 어미 나무 꼭대기 방의 바닥
const POOL := Vector2(-1010, 1800)
const STAG := Vector2(-1190, 610)
const KETTLE := Vector2(-129, 1606)
const ROT := Vector2(-340, 1810)
const TOWN := Vector2(-470, 1036)
const BLUE := Color(0.36, 0.78, 1.0)

static var here: WoodLand

var _glows: Array[OmniLight3D] = []      # 버섯의 푸른 빛
var _lamps: Array[OmniLight3D] = []      # 마을의 등불
var _motes := []                         # [알갱이, 밤에만인가, 보이는 거리]
var _look := 0.0
var _stag: Creature
var _stag_in := 0.0                      # 사슴이 다시 나오기까지
var _kettle: HearthFire


func _ready() -> void:
	here = self
	name = "WoodLand"
	for one: Array in [[0, 0, 2.6, 15.0], [14, 9, 1.8, 12.0], [-13, 12, 2.2, 13.0], [-9, -15, 1.8, 12.0], [17, -12, 2.0, 12.0], [2, 25, 1.8, 12.0]]:
		_glows.append(_lamp(Wilds.on(GLOW.x + one[0], GLOW.y + one[1], one[2]), BLUE, one[3]))
	for one: Array in Wilds.here.plan.laid.hightown[1]:          # 집마다 문 앞에 하나
		if one[0].begins_with("ringhouse") or one[0] == "highhall":
			var front := Vector3(sin(one[3]), 0, cos(one[3])) * (9.0 if one[0] == "highhall" else 5.3)
			_lamps.append(_lamp(Vector3(one[1], one[5] + 2.0, one[2]) + front, Color(1.0, 0.62, 0.30), 12.0))
	for spot: Vector3 in [Vector3(-450.2, 42.6, 1043.4), Vector3(-455.8, 42.6, 1050.6), Vector3(-474.5, 41.0, 1000.5), Vector3(-487.5, 41.4, 1001.5)]:          # 광장과 두 어귀
		_lamps.append(_lamp(spot, Color(1.0, 0.62, 0.30), 12.0))
	_motes.append([_drift(Wilds.on(POOL.x, POOL.y, 1.3), Vector3(26, 1.3, 26), 90, Color(2.2, 3.1, 0.6), 0.085, true), true, 120.0])
	_motes.append([_drift(Vector3(TOWN.x, 41.0, TOWN.y), Vector3(60, 7.0, 46), 70, Color(2.2, 2.9, 0.6), 0.075, true), true, 150.0])
	_motes.append([_drift(Wilds.on(GLOW.x, GLOW.y, 3.0), Vector3(34, 3.4, 34), 120, Color(0.7, 1.7, 2.3), 0.045, false), false, 110.0])
	_motes.append([_drift(MOTHER + Vector3.UP * 15.0, Vector3(6.0, 15.0, 6.0), 90, Color(0.6, 1.4, 1.9), 0.035, false), false, 60.0])
	_motes.append([_drift(Wilds.on(ROT.x, ROT.y, 2.0), Vector3(36, 2.4, 36), 110, Color(0.03, 0.025, 0.035), 0.06, false), false, 110.0])
	for i in 7:          # 나선 길을 따라 벽에 붙은 버섯의 빛. 낮에도 속은 어둡다
		var f := i / 7.0
		var a := 0.75 + TAU * 2.9 * f - 1.15
		var high := 2.6 + (TOP - 1.0) * f
		var lamp := _lamp(MOTHER + Vector3(sin(a) * 5.0, high, cos(a) * 5.0), BLUE, 13.0)
		lamp.set_meta("always", true)
		_glows.append(lamp)
	for i in 4:          # 꼭대기 방: 알 무더기와 버섯의 빛
		var a := i * TAU / 4.0 + 0.5
		var lamp := _lamp(MOTHER + Vector3(sin(a) * 6.2, TOP + 2.6, cos(a) * 6.2), BLUE, 13.0)
		lamp.set_meta("always", true)
		_glows.append(lamp)
	var floor_ := StaticBody3D.new()      # 꼭대기 방의 바닥을 두껍게 받친다
	var disc := CollisionShape3D.new()
	disc.shape = CylinderShape3D.new()
	disc.shape.radius = 6.45
	disc.shape.height = 1.2
	floor_.position = MOTHER + Vector3(0, TOP - 0.62, 0)
	floor_.add_child(disc)
	add_child(floor_)
	_kettle = HearthFire.new()
	_kettle.setup(Vector3.ZERO, 0.5, 8.0)
	_kettle.position = Wilds.on(KETTLE.x, KETTLE.y, 0.12)
	add_child(_kettle)


func _lamp(at: Vector3, color: Color, far: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.omni_range = far
	lamp.omni_attenuation = 1.1
	lamp.light_specular = 0.2
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 50.0
	lamp.distance_fade_length = 20.0
	lamp.visible = false
	add_child(lamp)
	return lamp


## 떠다니는 알갱이. winks면 반딧불처럼 몇 번 켜졌다 꺼진다
func _drift(at: Vector3, box: Vector3, count: int, color: Color, size: float, winks: bool) -> CPUParticles3D:
	var some := CPUParticles3D.new()
	some.position = at
	some.amount = count
	some.lifetime = 7.0
	some.preprocess = 7.0
	some.randomness = 0.6
	some.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	some.emission_box_extents = box
	some.spread = 180.0
	some.gravity = Vector3.ZERO
	some.initial_velocity_min = 0.08
	some.initial_velocity_max = 0.35
	some.color = color
	some.color_ramp = Speck.fade([[0.0, 0.0], [0.12, 1.0], [0.24, 0.05], [0.42, 1.0], [0.55, 0.05], [0.76, 1.0], [1.0, 0.0]] if winks else [[0.0, 0.0], [0.25, 0.8], [0.7, 0.8], [1.0, 0.0]])
	some.mesh = Speck.mesh(size)
	some.emitting = false
	some.visible = false
	add_child(some)
	return some


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	var gone := 0.5 - _look
	_look = 0.5
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var inside := Vector2(eye.x - MOTHER.x, eye.z - MOTHER.z).length() < 15.0
	var dark := smoothstep(0.12, 0.5, Day.night)
	if dark > 0.02 and Vector2(eye.x - TOWN.x, eye.z - TOWN.y).length() < 150.0:
		_lamps.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	for i in _lamps.size():          # 마루가 한 덩이라 빛을 여덟까지만 받는다. 가까운 일곱만 켠다
		_lamps[i].visible = dark > 0.02 and i < 7 and _lamps[i].global_position.distance_to(eye) < 72.0
		_lamps[i].light_energy = 6.0 * dark
	for lamp in _glows:
		var much := 1.0 if lamp.has_meta("always") else dark
		lamp.visible = much > 0.02 and lamp.global_position.distance_to(eye) < (26.0 if lamp.has_meta("always") else 72.0) and (inside or not lamp.has_meta("always"))
		lamp.light_energy = (3.6 if lamp.has_meta("always") else 6.0) * much
	for one: Array in _motes:
		var some: CPUParticles3D = one[0]
		some.visible = eye.distance_to(some.global_position) < one[2]
		some.emitting = some.visible and (not one[1] or dark > 0.5) and not Weather.is_raining()
	var warm := eye.distance_to(_kettle.global_position) < 70.0
	_kettle.visible = warm
	_kettle.process_mode = Node.PROCESS_MODE_INHERIT if warm else Node.PROCESS_MODE_DISABLED
	_kettle.listen(warm)
	_watch_stag(eye, gone)


## 하얀 사슴: 해가 질 무렵부터 아침까지 샘가에 서 있다. 가까이 가면 숲으로 사라지고 한참 뒤에야 돌아온다
func _watch_stag(eye: Vector3, gone: float) -> void:
	_stag_in = maxf(_stag_in - gone, 0.0)
	var away := Vector2(eye.x, eye.z).distance_to(STAG)
	if _stag == null:
		if _stag_in <= 0.0 and _late() and away < 150.0 and away > 40.0:
			_stag = Creature.make("stag", "white_stag", "snowy")
			add_child(_stag)
			_stag.put(Wilds.on(STAG.x + 4.2, STAG.y + 1.5), -1.3)
			_stag.sure = true
			_stag.stay("stand", 60.0)
		return
	var to := Vector2(_stag.global_position.x, _stag.global_position.z)
	if to.distance_to(STAG) > 46.0 or away > 190.0 or not _late():
		if to.distance_to(Vector2(eye.x, eye.z)) > 34.0:
			_stag.queue_free()
			_stag = null
			_stag_in = 240.0
	elif to.distance_to(Vector2(eye.x, eye.z)) < 17.0 and _stag.doing != "walk":
		var off := (to - Vector2(eye.x, eye.z)).normalized()
		var path: Array[Vector3] = []
		for k in range(1, 9):
			path.append(Wilds.on(to.x + off.x * k * 7.0, to.y + off.y * k * 7.0))
		_stag.go(path, 1.0)
	elif _stag.doing == "stand" and randf() < 0.02:
		_stag.stay("graze", randf_range(4.0, 9.0))


static func _late() -> bool:
	return Day.part < 4


## 지금 선 곳의 이름
static func name_at(at: Vector3) -> String:
	if at.x > 60.0 or at.x < -1420.0 or at.z < 120.0 or at.z > 2260.0:
		return ""
	for one: Array in WildPlaces.SPOTS:
		if Vector2(at.x, at.z).distance_to(one[1]) < one[2]:
			return one[0]
	return "고목 숲" if Country.here.look_at_map("m", at.x, at.z).r > 0.3 else ""
