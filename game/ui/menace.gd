class_name Menace
extends CanvasLayer
## 위험을 알린다. 막을 수 없는 공격은 몸에서 붉은 빛이 번쩍이고 낮은 소리가 난다. 이것은 막아도 막히지 않으니 비켜야 한다.
## 눈에 보이지 않는 쪽에서 덤비는 것이 있으면 화면 가장자리에 그쪽을 짚어 준다.

## 막을 수 없는 것: 몬스터의 이름 -> 그때의 상태나 휘두르기
const DEADLY := {
	"troll": ["pound", "ram"], "ogre": ["pound", "ram"], "gatekeeper": ["pound", "ram"], "husk": ["stab"], "warden": ["stab"], "chief": ["leap"],
	"hillgiant": ["stomp", "pound"], "barrowgiant": ["stomp", "pound"], "lancer": ["charge"], "woodbear": ["slam"], "stump": ["smash"], "spidermother": ["leap", "fall"],
	"hydra": ["strike"], "mudman": ["grab"], "stoneknight": ["bash"], "blackrider": ["charge", "leap", "wave"],
	"croc": ["roll"], "rockcrab": ["rush"], "riverserpent": ["strike"], "griffin": ["dive"], "wyvern": ["aim", "dive"], "tusker": ["charge"], "toad": ["crouch", "leap"],
	"creeper": ["warn", "burst", "aim", "charge"], "gaunt": ["crouch", "leap"], "rock": ["aim", "ram"], "alpha": ["charge"],
}
const FAR := 34.0
const FLASH := 0.55
const RED := Color(1.0, 0.16, 0.10)

var _draw := Control.new()
var _lit := {}                   # 몬스터 -> 번쩍인 뒤 지난 시간
var _beside := {}                # 안 보이는 데서 덤비는 것 -> 또렷함
var _sound := AudioStreamPlayer.new()
@onready var _player: Node3D = get_parent()


func _ready() -> void:
	layer = 7
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_paint)
	add_child(_draw)
	_sound.stream = load("res://guild/sounds/menace.ogg")
	add_child(_sound)


## 지금 하는 짓이 막을 수 없는 것인가
static func is_deadly(foe: Object) -> bool:
	if foe == null or not is_instance_valid(foe):
		return false
	var all: Array = DEADLY.get(Foe.kind_of(foe), [])
	if all.is_empty():
		return false
	var state := str(foe.get("state"))
	return str(foe.get("_swing")) in all if state == "swing" else state in all


## 막으려다 맞았다. 처음이면 뜻을 알려 준다
static func teach(tree: SceneTree) -> void:
	var book := tree.get_first_node_in_group("notebook")
	if book != null and not book.notes.learned.has("menace"):
		tree.call_group("notebook", "learn", "menace")
		tree.call_group("notice", "tell", "붉게 번쩍이는 공격은 막을 수 없다. 옆으로 비키자.")


func _process(delta: float) -> void:
	var eye: Camera3D = _player.camera()
	var busy := false
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or beast.global_position.distance_to(eye.global_position) > FAR or not beast.is_hunting():
			_lit.erase(beast)
			_beside.erase(beast)
			continue
		if is_deadly(beast):
			if not _lit.has(beast):
				_lit[beast] = 0.0
				_sound.pitch_scale = randf_range(0.95, 1.05)
				_sound.play()
				Input.vibrate_handheld(30)
		elif _lit.get(beast, 9.0) > FLASH:
			_lit.erase(beast)
		var hid: bool = beast.has_method("threat") and beast.threat() > 0.15 and not eye.is_position_in_frustum(beast.chest())
		var much := move_toward(_beside.get(beast, 0.0), float(hid), delta * (7.0 if hid else 3.0))
		if much > 0.0:
			_beside[beast] = much
		else:
			_beside.erase(beast)
	for beast: Variant in _lit.keys() + _beside.keys():
		if not is_instance_valid(beast):
			_lit.erase(beast)
			_beside.erase(beast)
		elif _lit.has(beast) and _lit[beast] <= FLASH:
			busy = true
	for beast: Variant in _lit:
		_lit[beast] += delta
	if busy or not _beside.is_empty() or _draw.visible:
		_draw.visible = busy or not _beside.is_empty()
		_draw.queue_redraw()


func _paint() -> void:
	var eye: Camera3D = _player.camera()
	for beast: Variant in _lit:
		if _lit[beast] > FLASH or not is_instance_valid(beast) or eye.is_position_behind(beast.chest()):
			continue
		var part: float = _lit[beast] / FLASH
		var at := eye.unproject_position(beast.chest() + Vector3(0, beast.girth() * 0.35, 0))
		var big := clampf(900.0 / maxf(eye.global_position.distance_to(beast.chest()), 2.0), 70.0, 260.0) * (0.55 + 0.45 * smoothstep(0.0, 0.18, part))
		var ink := Color(RED, 1.0 - smoothstep(0.35, 1.0, part))
		for ray: Array in [[0.0, 1.0], [PI / 2, 0.42], [PI / 4, 0.26], [-PI / 4, 0.26]]:      # 가늘고 긴 별빛
			var way: Vector2 = Vector2.RIGHT.rotated(ray[0]) * big * ray[1]
			var side: Vector2 = way.orthogonal().normalized() * big * 0.026
			for sign_: float in [1.0, -1.0]:
				_draw.draw_primitive([at + way * sign_, at + side, at - side], [Color(ink, 0.0), ink, ink], [])
		_draw.draw_circle(at, big * 0.040, Color(1.0, 0.72, 0.62, ink.a), true, -1.0, true)
	var middle := _draw.size * 0.5
	for beast: Variant in _beside:
		if not is_instance_valid(beast):
			continue
		var way: Vector3 = eye.global_basis.inverse() * (beast.chest() - eye.global_position)
		var turn := atan2(way.x, -way.z)
		var out := Vector2(sin(turn), -cos(turn))
		var at := middle + out * Vector2(middle.x * 0.62, middle.y * 0.74)
		var ink := Color(RED if is_deadly(beast) else Color(1.0, 0.62, 0.30), 0.85 * _beside[beast])
		var along := out.orthogonal() * 46.0
		_draw.draw_primitive([at + out * 15.0, at + along, at - out * 3.0], [ink, Color(ink, 0.0), ink], [])
		_draw.draw_primitive([at + out * 15.0, at - along, at - out * 3.0], [ink, Color(ink, 0.0), ink], [])
