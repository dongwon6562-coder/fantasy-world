class_name Room
extends Node3D
## 침대. 누워 자면 아침이 오고 상처가 낫는다. 여관의 내 방에도, 내 손으로 지은 집에도 있다. 좌표는 건물에서 본 자리다.

const INSIDE := ["hall", "loft", "room"]
const UP := 2.9                               ## 2층 바닥의 높이
const PILLOW := Vector3(-0.72, UP, -2.86)     ## 누웠을 때 머리가 놓이는 자리
const BEDSIDE := Vector3(-2.72, UP + 0.05, -2.55)     ## 일어나 서는 자리
const WINDOW := Vector3(-2.42, UP + 1.62, -0.2)       ## 아치 쪽으로 열린 창
const MORNING := 50.0                         ## 아침이 되고 이만큼 지나서 눈을 뜬다(초)

var pillow := PILLOW
var bedside := BEDSIDE
var window := WINDOW
var middle := Vector3(-1.5, UP + 0.6, -2.86)  ## 침대의 가운데
var gaze := Vector3(-0.8, 0.42, 0.1)          ## 누워서 보는 쪽
var lying := 0.95                             ## 베개를 벤 눈의 높이
var words := "침대에서 자기"
var is_inn := true                            ## 여관에서 잔 밤은 브루노가 센다

var _lying := false
var _asleep := false
var _screen := CanvasLayer.new()
var _dark := ColorRect.new()
var _words: Label


func _ready() -> void:
	var spot := Spot.new(middle, 2.0, _label)
	spot.used.connect(_use)
	spot.always = func() -> bool: return _lying
	add_child(spot)
	_screen.layer = 10
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.color = Color(0, 0, 0, 0)
	_dark.visible = false
	_screen.add_child(_dark)
	_words = UiStyle.label(UiStyle.REGULAR, 20, UiStyle.INK)
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.modulate.a = 0.0
	_screen.add_child(_words)
	add_child(_screen)


func _label() -> String:
	if _asleep or get_tree().get_first_node_in_group("player").held_load() != null:
		return ""
	return "일어나기" if _lying else words


## 누워 있거나 자고 있는가
func is_taken() -> bool:
	return _lying or _asleep


func _use() -> void:
	if _asleep:
		return
	if _lying:
		_get_up()
	elif _is_wolf_near():
		_tell("늑대가 가까이 있다. 잠들 수 없다.")
	elif get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()):
		_tell("쫓기는 중이다. 잠들 수 없다.")
	elif Day.is_morning():
		_tell("푹 자서 잠이 오지 않는다.")
	else:
		_sleep()


## 여관에서는 마을에 늑대가 있으면 잠들지 못한다. 숲 가장자리의 집까지는 쫓아오지 않는다
func _is_wolf_near() -> bool:
	var wolf: Node3D = get_tree().get_first_node_in_group("wolf")
	return wolf.is_here() and (is_inn or wolf.global_position.distance_to(global_position) < 25.0)


func _sleep() -> void:
	_asleep = true
	_lying = true
	var player := get_tree().get_first_node_in_group("player")
	var hurt: bool = player.wounds.health < 0.95
	player.sit(to_global(pillow), global_basis * gaze, lying)
	_dark.visible = true
	var fall := create_tween()
	fall.tween_interval(1.4)
	fall.tween_property(_dark, "color:a", 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	fall.tween_interval(0.6)
	await fall.finished
	if is_inn and Raid.will_wake():
		await _wake_to_bell()
		return
	Happenings.sleep_through()
	Day.skip_to("morning", MORNING)
	Weather.sleep_through()
	get_tree().call_group("errands", "start_day")
	if not is_inn:
		Hearts.wake()
	else:
		get_tree().call_group("innkeeper", "count_night")
	player.wounds.heal(1.0)
	player.hunger.sleep()
	player.face(to_global(window))
	_words.text = "눈을 감자 금세 아침이 되었다."
	var show_words := create_tween()
	show_words.tween_property(_words, "modulate:a", 1.0, 0.7)
	show_words.tween_interval(1.7)
	show_words.tween_property(_words, "modulate:a", 0.0, 0.7)
	await show_words.finished
	Memory.save()
	var wake := create_tween()
	wake.tween_property(_dark, "color:a", 0.0, 3.2).set_trans(Tween.TRANS_SINE)
	await wake.finished
	_dark.visible = false
	_asleep = false
	_tell("새소리에 눈을 떴다. 상처가 아물었다." if hurt else "새소리에 눈을 떴다. 몸이 가볍다.")


## 고블린이 쳐들어온 밤에는 종소리가 잠을 깨운다
func _wake_to_bell() -> void:
	Day.skip_to("night", Raid.WHEN * 420.0 + 0.5)
	get_tree().get_first_node_in_group("player").face(to_global(window))
	var wake := create_tween()
	wake.tween_interval(2.2)
	wake.tween_property(_dark, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	await wake.finished
	_dark.visible = false
	_asleep = false
	_get_up()


func _get_up() -> void:
	_lying = false
	var player := get_tree().get_first_node_in_group("player")
	player.stand(to_global(bedside))


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
