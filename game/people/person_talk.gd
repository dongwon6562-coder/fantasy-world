class_name PersonTalk
extends Node
## 사람이 플레이어를 알아보고, 먼저 말을 걸고, 고른 말에 대답하는 흐름. 주민끼리 이야기할 때도 쓴다.
## 사람마다 다른 말과 반응은 이것을 이어받아 정한다. 한 번에 한 사람만 플레이어에게 말한다.

const NOTICE_DISTANCE := 7.0     ## 이 안에 들어오면 쳐다본다
const HELLO_DISTANCE := 3.4      ## 이 안에 들어오면 먼저 인사한다
const TALK_DISTANCE := 2.6       ## 이 안에서 말을 걸 수 있다
const LEAVE_DISTANCE := 4.2      ## 이보다 멀어지면 대화가 끝난다
const CLOSE_DISTANCE := 0.75
const HEAR_DISTANCE := 9.0       ## 주민끼리 하는 말의 자막이 보이는 거리
const SLEEP_DISTANCE := 30.0     ## 이보다 멀면 움직임을 멈춰 힘을 아낀다

static var _floor: PersonTalk    # 플레이어에게 말하고 있는 사람

## 화면에 보일 이름
var title := ""
## 대사마다 어울리는 몸짓과 웃는 정도
var moods := {}
## 이야기 나누는 다른 주민
var partner: PersonTalk

var _body: PersonBody
var _ui: CanvasLayer
var _player: Node3D
var _folder := ""
var _lines: Dictionary
var _mouths: Dictionary
var _queue: Array = []           # 남은 대사 [이름, 글]
var _after := Callable()
var _met := false                # 한 번이라도 인사했는가
var _greeted := false            # 이번에 다가온 뒤 인사했는가
var _in_talk := false
var _morning := 0                # 아침 인사를 한 마지막 날
var _options: Array = []         # 지금 화면에 띄운 선택지
var _close_wait := 0.0
var _distance := INF             # 플레이어까지
var _alarm := false              # 늑대 울음을 듣고 아직 말하지 않았다
var _fire := ""                  # 불을 본 일: "" 못 봄, "seen" 보고 아직 말하지 않음, "told" 말함
var _cared := false              # 다친 플레이어를 이미 챙겼다
var _wolf: Wolf


## 대사는 folder/who.json에, 입 모양은 folder/who_mouth.json에 있다
func setup(body: PersonBody, ui: CanvasLayer, folder: String, who: String) -> void:
	_body = body
	_ui = ui
	_folder = folder
	_lines = load(folder + who + ".json").data
	_mouths = load(folder + who + "_mouth.json").data
	_body.finished_talking.connect(_on_line_finished)
	_ui.prompt_pressed.connect(_start_talk)
	_ui.choice_pressed.connect(_choose)
	_ui.skip_pressed.connect(_skip)
	add_to_group("talkers")
	add_to_group(who)
	Memory.keep(self, who)


## 플레이어와 이야기하는 중인가
func is_busy() -> bool:
	return _in_talk or not _queue.is_empty() or (_body.is_talking() and partner == null)


func is_inside() -> bool:
	return Place.is_indoors(owner.global_position)


func eyes() -> Vector3:
	return _body.eye_position()


## 플레이어와 같은 쪽(골목 또는 가게 안)에 있는가
func _is_together() -> bool:
	return owner.visible and Place.is_together(owner.global_position, _player.global_position)


func _process(delta: float) -> void:
	if _body == null:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var eye: Vector3 = _player.eye_position()
	_distance = Vector2(eye.x - owner.global_position.x, eye.z - owner.global_position.z).length()
	var near := _distance if _is_together() else INF
	_body.asleep = _distance > SLEEP_DISTANCE
	_body.looking = near < NOTICE_DISTANCE
	_body.target = eye
	if partner != null:   # 서로 보며 이야기하다가, 다가온 사람을 흘끗 본다
		_body.looking = true
		_body.target = eye if near < HELLO_DISTANCE and fmod(Time.get_ticks_msec() / 1000.0, 7.0) < 1.6 else partner.eyes()
	_close_wait -= delta
	if _in_talk and near > LEAVE_DISTANCE:   # 하던 말만 마치고 그만둔다
		_queue.clear()
		_after = Callable()
		_walked_away()
		_end_talk()
	if _distance > NOTICE_DISTANCE:
		_greeted = false
	if partner != null and near < HELLO_DISTANCE and _is_urgent():
		_part()
	var busy := is_busy()
	if busy:
		_floor = self
	elif partner == null and _is_floor_free():
		if near < HELLO_DISTANCE and _remark():
			_greeted = true
			_met = true
		elif near < HELLO_DISTANCE and not _greeted:
			_greeted = true
			_say(_greeting() if _met else "hello")
			_met = true
		elif near < CLOSE_DISTANCE and _close_wait <= 0.0:
			_close_wait = 25.0
			_say("close")
	_ui.show_prompt(_wants_prompt() and not get_tree().get_nodes_in_group("talkers").any(func(other: PersonTalk) -> bool:
		return other != self and (other._in_talk or (other._wants_prompt() and _player.facing(other.eyes()) > _player.facing(eyes())))))
	if not busy and partner == null:
		_body.cheer = 0.35 if near < HELLO_DISTANCE else 0.0
	_live(delta, busy)


func _wants_prompt() -> bool:
	return _player != null and not _in_talk and _distance < TALK_DISTANCE and _is_together() and _player.is_facing(eyes())


func _is_floor_free() -> bool:
	return not is_instance_valid(_floor) or _floor == self or not _floor.is_busy()


## 다른 주민과 이야기하다가도 끊고 할 말이 있는가
func _is_urgent() -> bool:
	return false


## 늑대가 울었다. 하던 이야기를 그만두고 몸을 피한다
func hear_howl() -> void:
	_part()
	_alarm = owner.visible
	owner.get_node("Errand").take_shelter()


## 플레이어가 불을 던졌다
func see_fire(at: Vector3, reach: float) -> void:
	if not owner.visible or not _is_together() or eyes().distance_to(at) > reach:
		return
	if _fire == "":
		_fire = "seen"
	if not is_busy():
		_body.gesture("startle")


## 불이 코앞까지 날아왔다
func dodge_fire() -> void:
	_part()
	_in_talk = false
	_options = []
	_ui.hide_choices()
	_body.hush()
	if _fire == "":
		_fire = "seen"
	_say("fire_close")


## 누구나 하는 급한 말: 다친 사람, 늑대 울음, 맨손의 불
func _alert() -> String:
	if _wolf == null:
		_wolf = get_tree().get_first_node_in_group("wolf")
	var health: float = _player.wounds.health
	if health > 0.9:
		_cared = false
	elif health < 0.7 and not _cared:
		_cared = true
		return "hurt"
	if _alarm:
		_alarm = false
		if _wolf.is_here():
			return "shelter" if is_inside() else "howl"
	if _fire == "seen":
		_fire = "told"
		return "fire"
	return ""


## 다시 만났을 때 할 인사
func _greeting() -> String:
	return "again"


## 오늘 처음 하는 아침 인사인가
func _is_first_morning() -> bool:
	if Day.part != 4 or _morning == Day.count:
		return false
	_morning = Day.count
	return true


## 먼저 꺼낼 말이 있으면 하고 참을 돌려준다
func _remark() -> bool:
	return false


## 대화를 걸었을 때 고를 수 있는 말: [이름, 글]
func _topics() -> Array:
	return []


## 고른 말에 대답한다
func _answer(topic: String) -> void:
	_say(topic, _offer_topics)


## 대답을 듣지 않고 가 버렸다
func _walked_away() -> void:
	pass


## 매 프레임 사람마다 따로 하는 일
func _live(_delta: float, _busy: bool) -> void:
	pass


func _say(topic: String, after := Callable()) -> void:
	_floor = self   # 같은 순간에 다른 사람도 입을 열지 않게 바로 알린다
	_queue.clear()
	for i in _lines[topic].size():
		_queue.append(["%s_%d" % [topic, i], _lines[topic][i]])
	_after = after
	_next_line()


func _next_line() -> void:
	if _queue.is_empty():
		_ui.hide_line()
		var after := _after
		_after = Callable()
		if after.is_valid():
			after.call()
		return
	var line: Array = _queue.pop_front()
	_utter(line[0], line[1], true)


func _utter(key: String, text: String, shown: bool) -> void:
	var mood: Array = moods[key]
	_body.cheer = mood[1]
	_body.gesture(mood[0])
	_body.talk(load(_folder + key + ".ogg"), _mouths[key])
	if shown:
		_ui.show_line(title, text)


func _on_line_finished() -> void:
	if partner != null:
		return
	await get_tree().create_timer(0.35).timeout
	if not _body.is_talking() and partner == null:
		_next_line()


func _skip() -> void:
	if _body.is_talking() and partner == null:
		_body.hush()
		_next_line()


## 다른 주민과 주고받는다. script는 [말하는 사람, 대사 이름]의 차례.
## 플레이어가 끼어들면 그만두고 거짓을 돌려준다
func converse(other: PersonTalk, script: Array) -> bool:
	partner = other
	other.partner = self
	for line: Array in script:
		var speaker: PersonTalk = line[0]
		var key: String = line[1]
		speaker._utter(key, speaker._text_of(key), speaker._can_be_heard())
		while partner == other and speaker._body.is_talking():
			await get_tree().process_frame
		speaker._ui.hide_line()
		if partner == other:
			await get_tree().create_timer(0.3).timeout
		if partner != other:
			return false
	_part()
	return true


func _can_be_heard() -> bool:
	return _player != null and _distance < HEAR_DISTANCE and _is_together()


## 주민끼리의 이야기를 끝낸다
func _part() -> void:
	if partner == null:
		return
	var other := partner
	partner = null
	other.partner = null
	for person: PersonTalk in [self, other]:
		person._body.hush()
		person._ui.hide_line()


func _start_talk() -> void:
	if _in_talk:
		return
	_part()
	_floor = self
	_in_talk = true
	_greeted = true
	_player.face(eyes())
	if _met:
		_body.hush()
		_queue.clear()
		_ui.hide_line()
		_offer_topics()
	else:
		_met = true
		_say("hello", _offer_topics)


func _offer_topics() -> void:
	if not _in_talk:
		return
	_body.cheer = 0.5
	_offer(_topics())


func _offer(options: Array) -> void:
	if not _in_talk:
		return
	_options = options
	_ui.show_choices(options.map(func(option: Array) -> String: return option[1]))


func _choose(index: int) -> void:
	if index >= _options.size():
		return
	var topic: String = _options[index][0]
	_options = []
	_ui.hide_choices()
	_answer(topic)


func _end_talk() -> void:
	_in_talk = false
	_options = []
	_ui.hide_choices()


## "gossip_theft_1"은 gossip_theft의 둘째 줄이다
func _text_of(key: String) -> String:
	var parts := key.rsplit("_", true, 1)
	return _lines[parts[0]][int(parts[1])]
