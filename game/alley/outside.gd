class_name Outside
extends Node
## 바깥세상. 창 없는 실내에 있는 동안에는 골목을 통째로 쉬게 하고, 바깥의 소리를 먹먹하게 한다.
## 빵집과 여관이 저마다 제 사정을 알려 온다.

const PARTS := ["Static", "Nature", "Square", "Forest", "Life", "BreadStand", "Sun", "Animals"]

## 멀리 가 있는 동안 모형과 그림을 내려놓는 것들
const VILLAGE := ["Static", "Nature", "Square", "Lower", "Guild", "Bakery", "Inn", "BreadStand", "Animals", "Market", "Baker/Model", "Neighbor/Model", "Innkeeper/Model"]

const SQUARE_GONE := -46.0       ## 문밖으로 이만큼 나가면 광장은 집들에 가려 보이지 않는다
## 아랫마을에서도 보이는 광장의 것들. 나머지는 집들에 가린다
const SKYLINE := ["h0", "h1", "h2", "h3", "h4", "tower", "walls", "roof", "house"]

static var _hiders := {}         # 바깥을 가린 건물
static var _walls := {}          # 건물마다 소리를 막는 정도

const CITY_FROM := -150.0        ## 이보다 북쪽이면 마을은 숲에 가려 보이지 않는다
const CITY_ROAD := -100.0        ## 마을 동쪽에서 이보다 북쪽이면 도시로 가는 왕의 길이다. 마을은 숲 너머에 있다
const HIGH := 20.0               ## 산에서 이보다 오르면 마을이 내려다보인다
const RIDGE := 178.0             ## 동쪽 고개를 이만큼 넘으면 마을은 산등성이에 가린다
const SLOPE := 140.0             ## 고개로 오르는 비탈에서 이만큼 멀어지면 사람과 짐승은 너무 작아 그리지 않는다
const CITY_REST := -192.0       ## 큰 도시로 이만큼 들어서면 마을의 모형과 그림을 내려놓고
const CITY_BACK := -180.0       ## 이만큼 되돌아오면 다시 읽기 시작한다. 마을이 보이는 곳(CITY_FROM)까지 걸어올 시간이 있다
const WILD_REST := 236.0        ## 동쪽 벌판에서도 같다
const WILD_BACK := 222.0
const GATE_SEEN := -186.0        ## 큰 도시에서 이보다 깊이 들면 성문 밖 숲도 보이지 않는다

var _where := ""                 # 카메라가 있는 곳: near(골목과 광장), far(마을 밖), lower(아랫마을), high(산 위), city(큰 도시의 문 앞), deep(그 안쪽), hill(마을 동쪽의 비탈), slope(그 위쪽), wild(그 너머의 벌판)
var _through := false            # 광장과 아랫마을 사이의 길 너머가 보이는가
var _hidden_square: Array[Node3D] = []
var _stow: Stow
var _hush := 0.0                 # 눈이 바깥 소리를 삼키는 정도


func _init() -> void:
	_hiders.clear()
	_walls.clear()


func _ready() -> void:
	add_to_group("outside")
	if AudioServer.get_bus_index("Outside") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Outside")
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectLowPassFilter.new())
	for player in get_parent().get_node("Life").find_children("*", "AudioStreamPlayer", true, false):
		player.bus = "Outside"
		player.process_mode = Node.PROCESS_MODE_ALWAYS   # 골목이 쉬는 동안에도 문밖의 소리는 들린다


## 마을이 보이지 않는 먼 곳에 있는 동안에는 마을의 모형과 그림을 내려놓는다
func _rest_village(eye: Vector3) -> void:
	if _stow == null:
		var town := get_parent()
		var roots: Array[Node] = []
		for path: String in VILLAGE:
			roots.append(town.get_node(path))
		_stow = Stow.new(roots)
		_stow.name = "Stow"
		add_child(_stow)
	if _where not in ["city", "deep", "wild"]:
		if not _stow.is_whole():
			_stow.finish()
	elif not Deep.holds(eye):
		if _where == "wild":
			_stow.out = eye.x > (WILD_BACK if _stow.out else WILD_REST) or Country.open(eye) and not Country.TOWN.grow(230.0).has_point(Vector2(eye.x, eye.z))
		else:
			_stow.out = eye.z < (CITY_BACK if _stow.out else CITY_REST)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if absf(_hush - (Weather.snow * 0.6 + Weather.snowfall * 0.4)) > 0.021:
		_set_sound()
	var eye := camera.global_position
	var where := "wild" if eye.x > RIDGE or Country.open(eye) else "city" if eye.x > 46.0 and eye.z < CITY_ROAD else "slope" if eye.x > SLOPE else "hill" if eye.x > 92.0 else "high" if eye.x < Mountain.WEST and eye.y > HIGH else "deep" if eye.z < GATE_SEEN and not Wilds.holds(eye) else "city" if eye.z < CITY_FROM else "far" if eye.z < SQUARE_GONE else "lower" if eye.x > Homes.EDGE and eye.z > 0.0 else "near"
	var through := Homes.sees_through(eye) if where == "lower" or where == "near" and eye.z > SquareRoute.GATE_Z else false
	if where != _where or through != _through:
		_where = where
		_through = through
		_rest_village(eye)
		_show_parts()
	_rest_village(eye)


## 집들에 가려 보이지 않는 곳은 그리지 않는다
func _show_parts() -> void:
	var outside := not is_hidden()
	var town := get_parent()
	var away := _where in ["city", "deep", "wild"]
	town.get_node("Square").visible = outside and _where != "far" and not away
	town.get_node("Static").visible = outside and _where != "lower" and not away
	town.get_node("Nature").visible = outside and not away
	town.get_node("BreadStand").visible = outside and not away
	town.get_node("Forest").visible = outside and _where not in ["deep", "wild"]
	var lairs := town.get_node("Forest/Apart/Lairs")
	var below := VillageRoom.within in VillageRoom.DENS                   # 굴 안에는 몬스터가 있어 함께 깨어 있다
	lairs.visible = below or outside and _where != "deep"
	lairs.process_mode = Node.PROCESS_MODE_PAUSABLE if below else Node.PROCESS_MODE_INHERIT
	town.get_node("Wilds").visible = outside and _where != "deep"
	Country.here.near_trees(_where in ["wild", "high", "slope", "hill"])
	if _where in ["high", "slope"]:                  # 사람과 짐승은 너무 멀어 보이지 않는다
		away = true
	for path: String in ["Life", "Animals"]:
		if outside:
			town.get_node(path).visible = not away
			town.get_node(path).process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT
	(town.get_node("Lower") as Lower).show_outside(outside and (_where in ["lower", "high", "slope", "hill"] or _through), outside)
	var trimmed := _where == "lower" and not _through
	if trimmed == _hidden_square.is_empty():
		for i in _hidden_square.size():
			if is_instance_valid(_hidden_square[i]):      # 가려 둔 사이에 치운 물건도 있다
				_hidden_square[i].visible = true
		_hidden_square.clear()
		if trimmed:
			for node: Node3D in town.get_node("Square").find_children("*__*", "MeshInstance3D", true, false):
				if node.visible and String(node.name).get_slice("__", 1).get_slice("_", 0) not in SKYLINE:
					node.visible = false
					_hidden_square.append(node)


## 지금 바깥이 통째로 쉬고 있는가
func is_hidden() -> bool:
	return _hiders.values().has(true)


## 건물 하나가 바깥을 가리는지, 소리를 얼마나 막는지 알린다
func tell(who: String, hidden: bool, wall: float) -> void:
	_hiders[who] = hidden
	_walls[who] = wall
	var alone: bool = is_hidden()
	RenderingServer.global_shader_parameter_set("indoors", 1.0 if alone else 0.0)
	for path: String in PARTS:
		var node := get_parent().get_node(path)
		node.visible = not alone
		node.process_mode = Node.PROCESS_MODE_DISABLED if alone else Node.PROCESS_MODE_INHERIT
	_show_parts()
	_set_sound()


func _set_sound() -> void:
	var muffled: float = _walls.values().max() if _walls else 0.0
	var bus := AudioServer.get_bus_index("Outside")
	# 쌓인 눈은 소리를 삼킨다. 눈이 오는 동안에는 더하다
	_hush = snappedf(Weather.snow * 0.6 + Weather.snowfall * 0.4, 0.02)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(18000.0, 420.0, sqrt(muffled)) * lerpf(1.0, 0.30, _hush)
	AudioServer.set_bus_volume_db(bus, lerpf(0.0, -9.0, muffled) - 4.0 * _hush)
