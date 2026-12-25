class_name Door
extends AnimatableBody3D
## 경첩에 달린 문. 다가가서 단추를 누르면 안쪽으로 열리고, 멀어지면 저절로 닫힌다.

signal moved

const REACH := 1.75

var openness := 0.0:
	set(value):
		openness = value
		rotation.y = _angle * value
		moved.emit()

## 주인이 드나드는 동안에는 닫히지 않는다
var held := false
## 잠겨 있으면 그 까닭. 방 안에서는 잠겨 있어도 나갈 수 있다
var locked := ""
var _hinge: Vector3
var _middle: Vector3              # 닫힌 문의 가운데. 문이 돌아도 그대로다
var _angle: float
var _label := ""
var _opening := false
var _away := 0.0
var _voice := AudioStreamPlayer3D.new()


## width는 경첩에서 닫힌 문이 뻗는 쪽과 폭, angle은 다 열렸을 때 도는 각도(라디안)
func _init(hinge: Vector3, width: Vector3, angle: float, label := "문 열기") -> void:
	position = hinge
	_hinge = hinge
	_middle = hinge + width * 0.5 + Vector3.UP * 1.5
	_angle = angle
	_label = label
	sync_to_physics = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(absf(width.x), 0.12), 2.0, maxf(absf(width.z), 0.12))
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = width * 0.5 + Vector3.UP * 1.1
	add_child(collider)
	_voice.position = width * 0.67 + Vector3.UP * 1.1
	_voice.unit_size = 3.0
	add_child(_voice)


func _ready() -> void:
	var spot := Spot.new(Vector3.ZERO, REACH, func() -> String: return "" if _opening or openness > 0.0 else _label)
	spot.top_level = true     # 문이 돌아도 자리는 그대로
	spot.used.connect(_use)
	add_child(spot)
	_middle = (get_parent() as Node3D).to_global(_middle)
	spot.global_position = _middle


## 문에 붙은 모형을 넘겨받아 함께 돌게 한다. 모형은 건물 좌표로 만들어져 있다.
func take(node: MeshInstance3D) -> void:
	node.reparent(self, false)
	node.transform = Transform3D(Basis.IDENTITY, -_hinge)


func _use() -> void:
	if locked and Place.of(get_tree().get_first_node_in_group("player").global_position) != "room":
		_play("door_close")
		get_tree().call_group("notice", "tell", locked)
	else:
		open()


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
	var distance := Vector2(eye.x - _middle.x, eye.z - _middle.z).length() if absf(eye.y - _middle.y) < 1.6 else 9.0
	if _opening and openness >= 1.0:
		_away = _away + delta if distance > REACH and not held else 0.0
		if _away > 0.8:
			close()


func _play(sound: String) -> void:
	_voice.stream = load("res://bakery/sounds/%s.ogg" % sound)
	_voice.play()
