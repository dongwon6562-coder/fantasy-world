class_name Sidestep
extends CanvasLayer
## 비키기. 걷던 쪽으로, 가만히 있었으면 뒤로 몸을 던진다. 그 잠깐 동안에는 맞지 않는다.
## 맞기 바로 앞에 비키면 순간이 느리게 흐른다. 칼을 뽑았거나 무언가가 노리고 있을 때만 단추가 나온다.

const FAST := 7.4
const TIME := 0.46               ## 한 번 비키는 데 걸리는 시간
const SAFE := 0.30               ## 이 동안에는 맞지 않는다
const BREATH := 0.24
const AGAIN := 0.12              ## 비킨 다음 이만큼 쉬어야 또 비킬 수 있다
const NEAR := 4.5                ## 이 안의 상대가 덤비고 있어야 솜씨가 는다

var _button: Button
var _since := 9.0
var _twice := false              # 한 번 더 비킬 수 있다
var _grazed := false
var _fresh := false
var _choosing := false
var _look := 0.0
var _sound := AudioStreamPlayer.new()
@onready var _player: Node3D = get_parent()


func _ready() -> void:
	layer = 9
	_button = UiStyle.button("비키기")
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 92
	_button.offset_right = -UiStyle.MARGIN
	_button.offset_top = -258
	_button.offset_bottom = -178
	_button.button_down.connect(go)
	_button.visible = false
	add_child(_button)
	Coach.mark(_button, "step")
	add_child(_sound)
	add_to_group("beside_choices")


func make_room(choosing: bool) -> void:
	_choosing = choosing
	_look = 0.0


## 막 비킨 참인가. 이때 치면 뛰어들며 벤다(레벨 40)
func is_fresh() -> bool:
	return _fresh and _since < TIME + 0.55


func spend() -> void:
	_fresh = false


func is_going() -> bool:
	return _since < TIME


func go() -> void:
	var again := _twice and _since > 0.12
	if _since < TIME + AGAIN and not again:
		return
	if _player.wounds.fallen or _player.riding.is_on() or _player.is_working() or _player._seated or _player.held_load() != null or not _player.is_on_floor():
		return
	var blade: Blade = _player.blade
	var cost := BREATH * (0.6 if Skill.has("light") else 1.0) * (0.7 if Skill.on_path("hunter", 3) else 1.0) * (1.0 - Skill.gift("step")) / Skill.ease_of("step")
	if blade.breath < cost * 0.6:        # 숨이 턱에 찼다
		return
	blade.breath = maxf(blade.breath - cost, 0.0)
	blade.guard(false)
	var input: Vector2 = _player._stick_value + _player._keyboard()
	var way := Vector3(input.x, 0, input.y).normalized() if input.length() > 0.2 else Vector3.BACK
	way = Basis(Vector3.UP, _player._yaw) * way
	_twice = Skill.has("twice") and not again
	_grazed = false
	var foe := _striking()
	_since = 0.0
	_fresh = true
	_player.throw_self(way, FAST * (1.18 if Skill.can("step", 3) else 1.0) * (1.0 + 0.66 * Skill.gift("dash")) * lerpf(1.0, Skill.ease_of("step"), 0.5))
	_play("step_%d" % randi_range(1, 2), -5.0)
	if foe != null:
		if foe.threat() > 0.55:
			_graze(foe)
		else:
			Skill.practise("step", 0.5, foe)


## 이제 막 덤비는 상대 가운데 가장 급한 것
func _striking() -> Node3D:
	var best: Node3D = null
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and beast.has_method("threat") and beast.threat() > 0.0 and beast.global_position.distance_to(_player.global_position) < NEAR:
			if best == null or beast.threat() > best.threat():
				best = beast
	return best


## 지금은 맞지 않는다. 막 맞을 참이었으면 스쳐 지나간 것이다
func evades(foe: Node) -> bool:
	if _since > SAFE * (1.4 if Skill.can("step", 3) else 1.0) * (1.0 + Skill.gift("dash")):
		return false
	_graze(foe)
	return true


func _graze(foe: Node) -> void:
	if _grazed:
		return
	_grazed = true
	_play("graze", -1.0)
	Arts.fill(0.5 + Skill.gift("graze"))
	_player.slow(0.32, 0.84 if Skill.can("step", 4) else 0.42)
	if Skill.can("step", 5):
		_player.blade.breath = 1.0
	Input.vibrate_handheld(50)
	if foe != null:
		Skill.practise("step", 2.0, foe)
	if Skill.has("graze") or Skill.has("shadow") and _player.blade._way.art == "knife":
		_player.blade.enrage()


func _play(sound: String, louder: float) -> void:
	_sound.stream = load("res://guild/sounds/%s.ogg" % sound)
	_sound.pitch_scale = randf_range(0.95, 1.05)
	_sound.volume_db = louder
	_sound.play()


func _process(delta: float) -> void:
	_since += delta
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	_button.visible = not _choosing and not _player.riding.is_on() and _player.perch == null and (_player.blade.out or get_tree().get_nodes_in_group("beasts").any(func(beast: Node3D) -> bool: return beast.is_hunting() and beast.global_position.distance_to(_player.global_position) < 22.0))
