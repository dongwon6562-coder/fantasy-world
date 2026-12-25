class_name Outside
extends Node
## 바깥세상. 창 없는 실내에 있는 동안에는 골목을 통째로 쉬게 하고, 바깥의 소리를 먹먹하게 한다.
## 빵집과 여관이 저마다 제 사정을 알려 온다.

const PARTS := ["Static", "Nature", "Square", "Forest", "Life", "BreadStand", "Sun"]

const SQUARE_GONE := -46.0       ## 문밖으로 이만큼 나가면 광장은 집들에 가려 보이지 않는다

static var _hiders := {}         # 바깥을 가린 건물
static var _walls := {}          # 건물마다 소리를 막는 정도

var _far := false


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


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and (camera.global_position.z < SQUARE_GONE) != _far:
		_far = not _far
		get_parent().get_node("Square").visible = not _far and not is_hidden()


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
		node.visible = not alone and not (_far and path == "Square")
		node.process_mode = Node.PROCESS_MODE_DISABLED if alone else Node.PROCESS_MODE_INHERIT
	var muffled: float = _walls.values().max()
	var bus := AudioServer.get_bus_index("Outside")
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(18000.0, 420.0, sqrt(muffled))
	AudioServer.set_bus_volume_db(bus, lerpf(0.0, -9.0, muffled))
