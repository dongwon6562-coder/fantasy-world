extends Node
## 빵집 주인이 플레이어를 알아보고, 인사하고, 이야기하고, 빵을 건네는 흐름.

const TALK := "res://people/talk/"
const NOTICE_DISTANCE := 7.0     ## 이 안에 들어오면 쳐다본다
const HELLO_DISTANCE := 3.4      ## 이 안에 들어오면 먼저 인사한다
const TALK_DISTANCE := 2.6       ## 이 안에서 말을 걸 수 있다
const LEAVE_DISTANCE := 4.2      ## 이보다 멀어지면 대화가 끝난다
const CLOSE_DISTANCE := 0.75
const SLEEP_DISTANCE := 30.0     ## 이보다 멀면 움직임을 멈춰 힘을 아낀다
const DOORWAY := -1.9            ## 이보다 x가 작으면 플레이어는 빵집 안에 있다
const TOPICS := [["town", "여긴 어떤 마을이에요?"], ["life", "빵집은 오래 하셨어요?"], ["shop", "가게 안을 봐도 돼요?"], ["bread", "빵 냄새가 좋네요."], ["bye", "이만 가 볼게요."]]
const CONFESS := ["confess", "아까 그 빵, 제가 가져갔어요."]
const EXCUSES := [["sorry", "미안해요. 제가 가져갔어요."], ["deny", "글쎄요, 모르겠는데요."]]
## 대사마다 어울리는 몸짓과 웃는 정도
const MOODS := {
	"hello_0": ["greet", 0.9], "again_0": ["greet", 0.8], "close_0": ["laugh", 1.0],
	"town_0": ["explain", 0.35], "town_1": ["point", 0.05], "life_0": ["explain", 0.3], "life_1": ["laugh", 0.9],
	"bread_0": ["offer", 0.8], "more_0": ["offer", 0.9], "enough_0": ["laugh", 0.8], "taste_0": ["nod", 0.9], "bye_0": ["nod", 0.8],
	"shop_0": ["point", 0.6], "shop_1": ["explain", 0.5], "baked_good_0": ["laugh", 1.0], "baked_pale_0": ["explain", 0.2], "baked_burnt_0": ["laugh", 1.0],
	"caught_0": ["point", -0.35], "crumbs_0": ["explain", -0.25], "sorry_0": ["nod", 0.5], "deny_0": ["nod", -0.4], "wary_0": ["nod", -0.2], "refuse_0": ["explain", -0.3],
	"confess_0": ["nod", 0.6], "late_0": ["explain", 0.4], "goodnight_0": ["nod", 0.5],
}

var _body: PersonBody
var _ui: CanvasLayer
var _player: Node3D
var _lines: Dictionary
var _mouths: Dictionary
var _queue: Array = []           # 남은 대사 [이름, 글]
var _after := Callable()
var _met := false                # 한 번이라도 인사했는가
var _greeted := false            # 이번에 다가온 뒤 인사했는가
var _in_talk := false
var _breads := 0                 # 오늘 거저 준 빵
var _today := 0
var _missing := 0                # 선반에서 사라진 빵. 다음에 마주치면 따진다
var _grudge := false             # 거짓말을 들은 뒤, 사실대로 말할 때까지
var _judged: Bread               # 이미 한마디 한, 직접 구운 빵
var _options: Array = []         # 지금 화면에 띄운 선택지
var _close_wait := 0.0
var _chore_wait := 6.0           # 다음에 혼자 무언가 하기까지


func setup(body: PersonBody, ui: CanvasLayer) -> void:
	_body = body
	_ui = ui
	_lines = load(TALK + "baker.json").data
	_mouths = load(TALK + "baker_mouth.json").data
	_body.finished_talking.connect(_on_line_finished)
	_ui.prompt_pressed.connect(_start_talk)
	_ui.choice_pressed.connect(_choose)
	_ui.skip_pressed.connect(_skip)
	add_to_group("baker")
	Memory.keep(self, "baker")


func remember() -> Dictionary:
	return {met = _met, breads = _breads, today = _today, missing = _missing, grudge = _grudge or _options == EXCUSES}


func recall(kept: Dictionary) -> void:
	_met = kept.get("met", false)
	_breads = int(kept.get("breads", 0))
	_today = int(kept.get("today", 0))
	_missing = int(kept.get("missing", 0))
	_grudge = kept.get("grudge", false)


## 선반의 빵 수가 바뀌었다
func count_missing(change: int) -> void:
	_missing += change


func _process(delta: float) -> void:
	if _body == null:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var eye: Vector3 = _player.eye_position()
	var distance := Vector2(eye.x - owner.global_position.x, eye.z - owner.global_position.z).length()
	_body.set_process(distance < SLEEP_DISTANCE)
	_body.looking = distance < NOTICE_DISTANCE
	_body.target = eye
	_close_wait -= delta
	if _in_talk and distance > LEAVE_DISTANCE:   # 하던 말만 마치고 그만둔다
		_queue.clear()
		_after = Callable()
		if _options == EXCUSES:   # 대답하지 않고 가 버리면 모른다고 한 셈이다
			_grudge = true
		_end_talk()
	if distance > NOTICE_DISTANCE:
		_greeted = false
	var busy := _in_talk or _body.is_talking() or not _queue.is_empty()
	if not busy and distance < HELLO_DISTANCE and eye.x > DOORWAY and _remark():
		_greeted = true
		_met = true
	elif not busy and distance < HELLO_DISTANCE and not _greeted:
		_greeted = true
		_say(("wary" if _grudge else "late" if Day.is_late() else "again") if _met else "hello")
		_met = true
	elif not busy and distance < CLOSE_DISTANCE and _close_wait <= 0.0:
		_close_wait = 25.0
		_say("close")
	_ui.show_prompt(not _in_talk and distance < TALK_DISTANCE and _player.is_facing(_body.eye_position()))
	if busy or _body.is_moving():
		_chore_wait = randf_range(7.0, 16.0)
	else:
		_chore_wait -= delta
		if _chore_wait <= 0.0:
			_body.gesture(["wipe", "wipe", "loosen"].pick_random())
	if not busy:
		_body.cheer = 0.35 if distance < HELLO_DISTANCE else 0.0


## 가게에서 나온 플레이어에게 할 말이 있으면 한다
func _remark() -> bool:
	var held: Bread = _player.held_bread()
	if _missing > 0:
		_missing = 0
		_in_talk = true
		_say("caught" if held != null and held.origin == "stolen" else "crumbs", _offer.bind(EXCUSES))
		return true
	if held != null and held.origin == "baked" and held != _judged:
		_judged = held
		_say("baked_pale" if held.baked < Bread.PALE else "baked_burnt" if held.baked > Bread.BURNT else "baked_good")
		return true
	return false


func _say(topic: String, after := Callable()) -> void:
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
	var mood: Array = MOODS[line[0]]
	_body.cheer = mood[1]
	_body.gesture(mood[0])
	_body.talk(load(TALK + line[0] + ".ogg"), _mouths[line[0]])
	_ui.show_line("빵집 주인", line[1])


func _on_line_finished() -> void:
	await get_tree().create_timer(0.35).timeout
	if not _body.is_talking():
		_next_line()


func _skip() -> void:
	if _body.is_talking():
		_body.hush()
		_next_line()


func _start_talk() -> void:
	if _in_talk:
		return
	_in_talk = true
	_greeted = true
	_player.face(_body.eye_position())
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
	_body.cheer = 0.0 if _grudge else 0.5
	_offer([CONFESS] + TOPICS.filter(func(topic: Array) -> bool: return topic[0] != "life") if _grudge else TOPICS)


func _offer(options: Array) -> void:
	if not _in_talk:
		return
	_options = options
	_ui.show_choices(options.map(func(option: Array) -> String: return option[1]))


func _choose(index: int) -> void:
	var topic: String = _options[index][0]
	_options = []
	_ui.hide_choices()
	match topic:
		"sorry", "confess":
			_grudge = false
			_say(topic, _offer_topics)
		"deny":
			_grudge = true
			_say("deny", _end_talk)
		"bye":
			_say("goodnight" if Day.is_late() else "bye", _end_talk)
		"bread":
			_give_bread()
		_:
			_say(topic, _offer_topics)


func _give_bread() -> void:
	if _grudge:
		_say("refuse", _offer_topics)
		return
	if _today != Day.count:   # 날이 바뀌면 다시 후해진다
		_today = Day.count
		_breads = 0
	if _breads >= 2 or _player.is_holding():
		_say("enough", _offer_topics)
		return
	_say("bread" if _breads == 0 else "more", _offer_topics)
	_breads += 1
	await get_tree().create_timer(1.3).timeout
	get_tree().call_group("bread_stand", "take_loaf")
	_player.hold_bread(Bread.new(), _on_bread_eaten)


func _on_bread_eaten() -> void:
	if _body.looking and not _body.is_talking():
		_say("taste", _offer_topics if _in_talk else Callable())


func _end_talk() -> void:
	_in_talk = false
	_options = []
	_ui.hide_choices()
