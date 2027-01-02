class_name Knack
extends Control
## 무기마다 다른 싸움의 이치. 같은 단추를 눌러도 무기마다 이기는 길이 다르다. Blade의 자식이고, 화면에는 숨 눈금 아래의 작은 칸으로 보인다.
## 칼: 막고 쳐 낼수록 되갚을 힘이 쌓이고, 힘껏 베면 한꺼번에 풀린다.
## 창: 창끝이 닿는 거리에서는 깊고, 바짝 붙으면 얕다.
## 대검: 힘을 다 모은 순간 번쩍인다. 그때 놓으면 훨씬 세다. 모으는 동안에는 덜 다친다.
## 단검: 같은 상대를 이어 찌르면 급소의 표시가 쌓이고, 다 차면 한꺼번에 터진다.

const ROOM := 3.0                ## 칼이 담는 되갚을 힘
const OWED := 0.55               ## 한 칸이 힘껏 베기에 보태는 만큼
const KEEPS := 9.0               ## 쌓인 것이 이만큼은 식지 않는다
const TIP := 0.60                ## 닿는 거리의 이보다 바깥이 창끝이다
const HAFT := 0.36               ## 이보다 안쪽은 자루다
const DEEP := 1.35
const SHALLOW := 0.72
const GLINT := 0.30              ## 대검이 번쩍이는 동안
const TIMELY := 1.60
const STEADY := 0.65             ## 대검에 힘을 모으는 동안 다치는 만큼
const SPOTS := 5                 ## 단검의 표시가 이만큼 차면 터진다
const BURST := 2.7
const FADES := 5.0
const DIM := Color(0, 0, 0, 0.45)

static var spots := {}           ## 몬스터의 번호 -> [표시의 수, 마지막으로 찌른 때(초)]. foe_marks.gd가 그린다

var owed := 0.0                  ## 쌓인 되갚을 힘(칸)
var tips := 0                    ## 창끝으로 맞힌 횟수
var timely := 0                  ## 번쩍일 때 놓은 횟수
var bursts := 0                  ## 급소를 터뜨린 횟수
var repaid := 0                  ## 되갚은 횟수

var _quiet := 0.0
var _flash := 0.0
var _glint := -1.0               # 번쩍인 뒤 지난 시간. 번쩍이지 않았으면 -1
var _word := ""                  # 잠깐 띄우는 말
var _word_left := 0.0
var _sound := AudioStreamPlayer.new()
@onready var _blade: Blade = get_parent().get_parent()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	UiStyle.place_corner(self, 192, 0, 106, 66)
	add_child(_sound)


static func spots_of(beast: Object) -> int:
	return spots.get(beast.get_instance_id(), [0])[0]


func _art() -> String:
	return _blade._way.art


## 막았거나 쳐 냈다
func bore(much: float) -> void:
	if _art() != "blade":
		return
	var before := int(owed)
	owed = minf(owed + much, ROOM)
	_quiet = 0.0
	if int(owed) > before:
		_flash = 1.0
		_play("ready", -11.0, 0.9 + 0.14 * int(owed))


## 힘껏 벨 때 곱하는 만큼. 대검은 번쩍일 때 놓았는지, 칼은 얼마나 쌓였는지를 본다
func release() -> float:
	var much := 1.0
	match _art():
		"blade":
			if int(owed) > 0:
				much += OWED * int(owed)
				repaid += 1
				_say("되갚기" if int(owed) < int(ROOM) else "모두 되갚기")
				_play("slay", -4.0, 1.1)
				_blade.owner.punch(0.35 * int(owed))
				owed = 0.0
		"great":
			if _glint >= 0.0 and _glint < _window():
				much = TIMELY
				timely += 1
				_say("딱 맞게")
				_play("slay", -3.0, 0.8)
				_blade.owner.punch(0.9)
				Arts.fill(0.25)
	_glint = -1.0
	return much


## 힘을 다 모았다
func full() -> void:
	if _art() == "great":
		_glint = 0.0
		_flash = 1.0
		_play("parry", -9.0, 1.5)


func _window() -> float:
	return GLINT


func is_glinting() -> bool:
	return _glint >= 0.0 and _glint < _window() and _blade._charge >= 0.0


## 모으기를 그만두었다
func idle() -> void:
	_glint = -1.0


func tough() -> float:
	return STEADY if _art() == "great" and _blade._charge >= 0.0 else 1.0


## 거리에 따라 창이 드는 만큼
func depth(beast: Node3D, from: Vector3) -> float:
	if _art() != "spear" or _blade.arts.is_busy():
		return 1.0
	var far: float = (beast.chest() - from).length() - beast.girth() * 0.8
	var part: float = far / _blade._reach()
	if part > TIP:
		tips += 1
		_say("창끝")
		_play("graze", -6.0, 1.5)
		return DEEP
	return SHALLOW if part < HAFT else 1.0


## 단검으로 한 번 찔렀다. 표시가 다 찼으면 참
func prick(beast: Node3D, deep: bool) -> bool:
	if _art() != "knife":
		return false
	var key := beast.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var kept: Array = spots.get(key, [0, now])
	var many: int = (kept[0] if now - float(kept[1]) < FADES else 0) + (2 if deep else 1)
	if many >= SPOTS:
		spots.erase(key)
		bursts += 1
		_say("급소")
		_play("slay", -2.0, 1.25)
		_blade.owner.punch(0.8)
		_blade.owner.stop_short(0.05)
		return true
	spots[key] = [many, now]
	return false


func _say(words: String) -> void:
	_word = words
	_word_left = 0.8


func _process(delta: float) -> void:
	_quiet += delta
	_flash = move_toward(_flash, 0.0, delta * 2.5)
	_word_left = maxf(_word_left - delta, 0.0)
	if _glint >= 0.0:
		_glint += delta
	if _quiet > KEEPS:
		owed = maxf(owed - delta * 0.3, 0.0)
	if not spots.is_empty() and Engine.get_process_frames() % 30 == 0:
		var now := Time.get_ticks_msec() / 1000.0
		for key: int in spots.keys():
			if now - float(spots[key][1]) > FADES or not is_instance_id_valid(key):
				spots.erase(key)
	visible = _blade.out and _blade._cut_button.visible
	if visible:
		queue_redraw()


func _draw() -> void:
	if _art() == "blade" and owed > 0.0:
		for i in int(ROOM):
			var at := Vector2(size.x - 8.0 - (ROOM - 1 - i) * 18.0, size.y - 8.0)
			var much := clampf(owed - i, 0.0, 1.0)
			_shield(at, 7.0, DIM)
			if much > 0.0:
				_shield(at, 6.0 * much, UiStyle.GOLD.lerp(Color.WHITE, 0.6 * _flash) if much >= 1.0 else Color(UiStyle.GOLD, 0.45))
	if _word_left > 0.0:
		var ink := Color(1.0, 0.90, 0.68, clampf(_word_left * 2.5, 0.0, 1.0))
		var at := Vector2(0, size.y - 14.0 - 10.0 * (0.8 - _word_left))
		draw_string_outline(UiStyle.BOLD, at, _word, HORIZONTAL_ALIGNMENT_LEFT, size.x - 66.0, 22, 5, Color(0.05, 0.03, 0.02, 0.6 * ink.a))
		draw_string(UiStyle.BOLD, at, _word, HORIZONTAL_ALIGNMENT_LEFT, size.x - 66.0, 22, ink)


## 작은 방패 모양
func _shield(at: Vector2, big: float, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-big, -big), at + Vector2(big, -big), at + Vector2(big * 0.9, big * 0.2), at + Vector2(0, big * 1.15), at + Vector2(-big * 0.9, big * 0.2)]), ink)


func _play(sound: String, louder: float, pitch: float) -> void:
	_sound.stream = load("res://guild/sounds/%s.ogg" % sound)
	_sound.volume_db = louder
	_sound.pitch_scale = pitch
	_sound.play()
