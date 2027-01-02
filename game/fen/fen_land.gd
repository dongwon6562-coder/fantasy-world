class_name FenLand
extends Node3D
## 안개 갈대밭(7번 땅)의 것들: 늘 엷게 끼는 물안개. 등불 길의 등불이 켜지면 둘레의 안개가 걷힌다.

const BOX := Rect2(-2980, 1600, 1680, 1820)
const ROAD := Rect2(-2300, 2565, 190, 432)          ## 등불 길. 여기의 등불은 사람이 켜야 한다
const FLAME := Vector3(0, 2.28, 0.62)               ## 기둥의 발치에서 잰 불의 자리(reed_village.py의 fenlamp)
const CLEARS := 26.0                                ## 등불 하나가 안개를 걷는 둘레

static var here: FenLand
static var mist := 0.0           ## 지금 보는 사람 둘레에 낀 안개(0~1). alley.gd가 하늘의 안개에 보탠다

var stilted := ""                ## 깃대길을 막 마쳤다(done, best). 요르크가 한 번 말한다
var full := ""                   ## 등불 길을 끝까지 켰다(lit). 비프케가 한 번 고마워한다(paid)
var lit := {}                    ## 켜 둔 등불. 번호 -> 켠 날. 아침이 오면 꺼진다
var lamps: Array[Dictionary] = []          ## at 불의 자리, road 등불 길의 것인가

var _look := 0.0
var _raised := false
var _pool: Array[OmniLight3D] = []
var _glow: MultiMeshInstance3D


func _ready() -> void:
	here = self
	name = "FenLand"
	Memory.keep(self, "fenland")


## 가까이 왔을 때 한 번 만든다
func _raise() -> void:
	_raised = true
	for key: String in WildPlaces.LAID:
		for one: Array in WildPlaces.LAID[key][1]:
			if one[0] == "fenlamp":
				var turn := Basis(Vector3.UP, one[2] as float)
				var foot := Vector3(one[1].x, one[4] if one.size() > 4 else Wilds.height(one[1].x, one[1].y), one[1].y)
				lamps.append({at = foot + turn * FLAME, road = ROAD.has_point(one[1])})
	for i in lamps.size():
		if lamps[i].road:
			var spot := Spot.new(lamps[i].at - Vector3(0, 1.1, 0), 2.4, func() -> String: return "" if is_lit(i) or Day.night < 0.35 else "등불 켜기")
			spot.used.connect(light.bind(i))
			add_child(spot)
	for i in 6:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.62, 0.28)
		lamp.omni_range = 18.0
		lamp.omni_attenuation = 1.3
		lamp.visible = false
		add_child(lamp)
		_pool.append(lamp)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	var fire := ShaderMaterial.new()
	fire.shader = load("res://fen/lampglow.gdshader")
	quad.material = fire
	_glow = MultiMeshInstance3D.new()
	_glow.multimesh = MultiMesh.new()
	_glow.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_glow.multimesh.mesh = quad
	_glow.multimesh.instance_count = lamps.size()
	_glow.multimesh.visible_instance_count = 0
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.custom_aabb = AABB(Vector3(-2980, -30, 1600), Vector3(1680, 90, 1820))
	add_child(_glow)


func is_lit(i: int) -> bool:
	return Day.night > 0.35 and (not lamps[i].road or lit.has(i))


## 등불 길의 등불을 켠다. 모두 켜면 길이 끝까지 이어진다
func light(i: int) -> void:
	if lit.has(i):
		return
	lit[i] = Day.count
	_look = 0.0
	Input.vibrate_handheld(20)
	var all := 0
	for one in lamps:
		all += 1 if one.road else 0
	if lit.size() == 1:
		get_tree().call_group("notice", "tell", "등불 둘레의 안개가 물러난다. 길 끝까지 %d개다." % all)
	elif lit.size() == all:
		if full == "":
			full = "lit"
		get_tree().call_group("notice", "tell", "등불이 모두 켜졌다. 안개섬까지 길이 이어졌다.")


## 켜진 등불의 빛이 닿는 정도(0~1). 안개를 걷고, 도깨비불이 다가오지 못한다
static func lamplight(at: Vector3) -> float:
	if here == null or Day.night < 0.35:
		return 0.0
	var best := 0.0
	for i in here.lamps.size():
		if here.is_lit(i):
			best = maxf(best, smoothstep(CLEARS, 7.0, here.lamps[i].at.distance_to(at)))
	return best


func _shine(eye: Vector3) -> void:
	var on: Array[Vector3] = []
	for i in lamps.size():
		if is_lit(i) and lamps[i].at.distance_squared_to(eye) < 420.0 * 420.0:
			on.append(lamps[i].at)
	on.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	_glow.multimesh.visible_instance_count = on.size()
	for i in on.size():
		_glow.multimesh.set_instance_transform(i, Transform3D(Basis(), on[i]))
	for i in _pool.size():
		_pool[i].visible = i < on.size() and on[i].distance_to(eye) < 60.0
		if _pool[i].visible:
			_pool[i].global_position = on[i]
			_pool[i].light_energy = 4.5 * smoothstep(0.3, 0.7, Day.night) * smoothstep(60.0, 40.0, on[i].distance_to(eye))


func remember() -> Dictionary:
	return {lit = lit.duplicate(), full = full, stilted = stilted}


func recall(kept: Dictionary) -> void:
	lit = {}
	full = kept.get("full", "")
	stilted = kept.get("stilted", "")
	for key: Variant in kept.get("lit", {}):
		lit[int(key)] = int(kept.lit[key])


## 지금 선 곳의 이름
static func name_at(at: Vector3) -> String:
	if not BOX.has_point(Vector2(at.x, at.z)):
		return ""
	for one: Array in WildPlaces.SPOTS:
		if Vector2(at.x, at.z).distance_to(one[1]) < one[2]:
			return one[0]
	return "안개 갈대밭"


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	if not _raised:
		if BOX.grow(500.0).has_point(Vector2(eye.x, eye.z)):
			_raise()
	else:
		_shine(eye + Vector3(0, 5000.0 * float(FenCrypt.inside), 0))
	if Day.night < 0.1 and not lit.is_empty():          # 아침이 오면 꺼진다
		lit.clear()
	var want := 0.0
	if BOX.grow(60.0).has_point(Vector2(eye.x, eye.z)) and not FenCrypt.inside:
		want = murk(eye) * lerpf(lerpf(0.50, 0.28, smoothstep(4.0, 30.0, Day.sun().y)), 0.62, maxf(1.0 - Day.light, Day.night)) * (1.0 - 0.82 * lamplight(eye))
	mist = move_toward(mist, want, 0.02)


## 이 자리에 안개가 끼는 정도. 물가의 낮은 데에 짙고, 높이 오르면 엷다
static func murk(at: Vector3) -> float:
	if FenReeds.map == null:
		return 0.0
	var sum := 0.0
	for i in 5:
		var p := Vector2(at.x, at.z) + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * PI / 2.0) * 60.0)
		if BOX.has_point(p):
			sum += FenReeds.map.get_pixel(clampi(int((p.x - BOX.position.x) / 4.0), 0, FenReeds.map.get_width() - 1), clampi(int((p.y - BOX.position.y) / 4.0), 0, FenReeds.map.get_height() - 1)).g
	return sum / 5.0 * smoothstep(34.0, 8.0, at.y - Wilds.height(at.x, at.z))
