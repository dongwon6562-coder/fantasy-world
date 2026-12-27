class_name DanceGame
extends CanvasLayer
## 원에 끼어 함께 춤춘다. 줄어드는 고리가 가운데 원에 닿을 때 발을 구르면 박자가 맞는다.
## 틀려도 원은 계속 돈다. 잘 맞을수록 불티가 튀고 옆 사람들이 웃는다.

signal left

const EVERY := 2                 ## 이만큼의 박자마다 한 번 구른다
const GOOD := 0.13               ## 이 안이면 딱 맞았다(초)
const FINE := 0.24
const SIZE := 34.0

var _feast: Feast
var _player: Node3D
var _face := Control.new()
var _stamp: Button
var _quit: Button
var _score := 0.0
var _count := 0
var _done := -1                  # 마지막으로 구른 박자
var _beats := 0.0
var _flash := 0.0
var _word := ""
var _word_left := 0.0
var _gaze := Vector3.ZERO
var _sound := AudioStreamPlayer.new()
var _from := Vector3.ZERO


func begin(feast: Feast) -> void:
	_feast = feast
	layer = 9
	_player = get_tree().get_first_node_in_group("player")
	_from = _player.global_position
	Spot.hushed = true
	_player.work_at(_player.global_position, Feast.centre() + Vector3.UP * 1.4, 1.62, 0.1)
	_player.hide_hand(true)
	_gaze = Feast.centre() + Vector3.UP * 1.4
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_ring)
	add_child(_face)
	_stamp = UiStyle.button("발 구르기")
	UiStyle.place_action(_stamp, 1)
	_stamp.button_down.connect(stamp)
	add_child(_stamp)
	_quit = UiStyle.button("그만 추기")
	UiStyle.place_action(_quit, 2)
	_quit.pressed.connect(func() -> void: left.emit())
	add_child(_quit)
	_sound.stream = load("res://events/sounds/stamp.ogg")
	_sound.volume_db = -5.0
	add_child(_sound)


## 원에서 내 자리에 선다. figure는 Feast._figure
func stand(at: Vector3, centre: Vector3, figure: Array, beats: float, delta: float) -> void:
	_beats = beats
	var here := _player.global_position
	var to := here.lerp(Vector3(at.x, here.y, at.z), 1.0 - exp(-7.0 * delta))
	_player.global_position = to
	var into := (centre - to).normalized()
	var along := Vector3(into.z, 0, -into.x) * -signf(figure[0])
	var way: Vector3 = into.slerp(along, 0.38 * minf(absf(figure[0]), 1.0)) if figure[0] != 0.0 else into
	var goal: Vector3 = to + way.normalized() * 6.0 + Vector3.UP * (1.45 + 0.35 * figure[2])
	_gaze = _gaze.lerp(goal, 1.0 - exp(-3.0 * delta))
	_player.face(_gaze)
	_player.sway(sin(PI * beats) * 0.02)
	_flash = maxf(_flash - delta * 2.5, 0.0)
	_word_left -= delta
	var now := int(roundf(beats / EVERY))
	if beats - now * EVERY > FINE / _feast.beat and now > _done:      # 그냥 지나갔다
		_done = now
		if now > 1:
			_count += 1
	_face.queue_redraw()


func stamp() -> void:
	var now := int(roundf(_beats / EVERY))
	var off := absf(_beats - now * EVERY) * _feast.beat
	_sound.pitch_scale = randf_range(0.94, 1.06)
	_sound.play()
	_player.bob(0.6)
	if now <= _done:
		return
	_done = now
	_count += 1
	if off < GOOD:
		_score += 1.0
		_flash = 1.0
		_say("좋아요!")
		_feast.fair.burst()
		_feast.cheer_on()
	elif off < FINE:
		_score += 0.6
		_flash = 0.5
		_say("그렇지!")
	else:
		_say("조금 빨라요" if _beats < now * EVERY else "조금 늦어요")


func _say(word: String) -> void:
	_word = word
	_word_left = 0.8


## 맞춘 비율을 돌려주고 원에서 물러난다
func finish() -> float:
	Spot.hushed = false
	_player.hide_hand(false)
	_player.leave_work()
	var out := (_player.global_position - Feast.centre()).normalized()
	_player.global_position = Vector3(Feast.centre().x, _player.global_position.y, Feast.centre().z) + Vector3(out.x, 0, out.z).normalized() * 3.7
	queue_free()
	return _score / maxf(_count, 4.0)


func _draw_ring() -> void:
	var size := _face.size
	var at := Vector2(size.x - UiStyle.MARGIN - 98.0, size.y * 0.5 - 48.0)
	var part := fposmod(_beats, EVERY) / EVERY
	var gold := UiStyle.GOLD
	_face.draw_circle(at, SIZE, Color(0.08, 0.05, 0.03, 0.55))
	_face.draw_arc(at, SIZE, 0, TAU, 48, Color(gold, 0.85), 2.0, true)
	if _flash > 0.0:
		_face.draw_circle(at, SIZE * (0.6 + 0.4 * _flash), Color(1.0, 0.72, 0.35, 0.55 * _flash))
	var ring := SIZE + (1.0 - part) * 44.0
	_face.draw_arc(at, ring, 0, TAU, 56, Color(UiStyle.INK, 0.25 + 0.65 * part), 2.5, true)
	if _word_left > 0.0:
		var font := UiStyle.BOLD
		var wide := font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var place := at + Vector2(-wide * 0.5, -SIZE - 52.0)
		_face.draw_string(font, place + Vector2(0, 1), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0, 0, 0, 0.6 * minf(_word_left * 3.0, 1.0)))
		_face.draw_string(font, place, _word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(UiStyle.INK, minf(_word_left * 3.0, 1.0)))


func _exit_tree() -> void:
	Spot.hushed = false
