class_name BakeryDoor
extends AnimatableBody3D
## 빵집 문. 다가가서 단추를 누르면 안쪽으로 열리고, 멀어지면 저절로 닫힌다.

signal moved

const HINGE := Vector3(-1.95, 0, -8.95)
const MIDDLE := Vector3(-1.95, 1.2, -9.475)
const REACH := 1.75
const OPEN_ANGLE := deg_to_rad(100)

var openness := 0.0:
	set(value):
		openness = value
		rotation.y = OPEN_ANGLE * value
		moved.emit()

## 주인이 드나드는 동안에는 닫히지 않는다
var held := false
var _opening := false
var _away := 0.0
var _voice := AudioStreamPlayer3D.new()


func _init() -> void:
	position = HINGE
	sync_to_physics = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, 2.0, 1.05)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0, 1.1, -0.525)
	add_child(collider)
	_voice.position = Vector3(0, 1.1, -0.7)
	_voice.unit_size = 3.0
	add_child(_voice)


func _ready() -> void:
	add_to_group("bakery_door")
	var spot := Spot.new(MIDDLE - HINGE + Vector3(0, 0.3, 0), REACH, func() -> String: return "" if _opening or openness > 0.0 else "문 열기")
	spot.top_level = true     # 문이 돌아도 자리는 그대로
	spot.used.connect(open)
	add_child(spot)
	spot.global_position = MIDDLE + Vector3(0, 0.3, 0)


## 문에 붙은 모형을 넘겨받아 함께 돌게 한다. 모형은 세상 좌표로 만들어져 있다.
func take(node: MeshInstance3D) -> void:
	node.reparent(self, false)
	node.transform = Transform3D(Basis.IDENTITY, -HINGE)


func open() -> void:
	if _opening:
		return
	_opening = true
	_away = 0.0
	_swing(1.0, 1.25, "door_open")


func close() -> void:
	if not _opening:
		return
	_opening = false
	_swing(0.0, 1.0, "")


func _swing(to: float, time: float, sound: String) -> void:
	if sound:
		_play(sound)
	var tween := create_tween()
	tween.tween_property(self, "openness", to, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if to > 0.0 else Tween.EASE_IN)
	if to <= 0.0:
		tween.tween_callback(_play.bind("door_close"))


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var eye: Vector3 = player.eye_position()
	var distance := Vector2(eye.x - MIDDLE.x, eye.z - MIDDLE.z).length()
	if _opening and openness >= 1.0:
		_away = _away + delta if distance > REACH and not held else 0.0
		if _away > 0.8:
			close()


func _play(sound: String) -> void:
	_voice.stream = load("res://bakery/sounds/%s.ogg" % sound)
	_voice.play()
