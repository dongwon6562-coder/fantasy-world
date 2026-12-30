class_name PersonTalk
extends Node
## 사람이 플레이어를 알아보고, 먼저 말을 걸고, 고른 말에 대답하는 흐름. 주민끼리 이야기할 때도 쓴다.
## 사람마다 다른 말과 반응은 이것을 이어받아 정한다. 한 번에 한 사람만 플레이어에게 말한다.

const EARSHOT := 12.0           ## 이보다 멀리서 하는 말은 곁의 대화를 막지 않는다
const NOTICE_DISTANCE := 7.0     ## 이 안에 들어오면 쳐다본다
const HELLO_DISTANCE := 3.4      ## 이 안에 들어오면 먼저 인사한다
const TALK_DISTANCE := 2.6       ## 이 안에서 말을 걸 수 있다
const LEAVE_DISTANCE := 4.2      ## 이보다 멀어지면 대화가 끝난다
const CLOSE_DISTANCE := 0.75
const HEAR_DISTANCE := 9.0       ## 주민끼리 하는 말의 자막이 보이는 거리
const SLEEP_DISTANCE := 30.0     ## 이보다 멀면 움직임을 멈춰 힘을 아낀다

const HARM := "res://people/talk/harm/%s/"
const GUILD := "res://people/talk/guild/%s/"      ## 의뢰를 맡겼거나 꾸러미를 받는 사람들의 말
## 다치고, 보고, 떠나보낸 일에 관한 말에 어울리는 몸짓
const HARM_MOODS := {"pain": ["startle", -0.6], "beg": ["", -0.5], "saved": ["nod", 0.5], "witness": ["startle", -0.5], "murder": ["startle", -0.7], "fear": ["startle", -0.5], "victim": ["startle", -0.35], "sorry": ["nod", 0.0], "unforgiven": ["nod", -0.4], "wounded": ["nod", 0.0], "hero": ["greet", 0.8], "mourn": ["nod", -0.35], "kin": ["nod", -0.6]}
const RUEFUL := [["harm_sorry", "미안해요. 제가 잘못했어요."], ["harm_leave", "가 볼게요."]]
const GIFT := ["gift_which", "이거 드릴게요."]
const SEASON := "res://people/talk/season/%s/"     ## 계절을 두고 하는 말과 겨울 겉옷 이야기
const SEASON_MOODS := {"autumn": ["explain", 0.5], "snow": ["nod", 0.7], "cold": ["", 0.2], "spring": ["nod", 0.8]}
const EVENTS := "res://people/talk/events/%s/"     ## 축제, 고블린 습격, 큰비, 산의 비룡을 두고 하는 말
const EVENT_MOODS := {"feast": ["laugh", 0.8], "raid_soon": ["explain", -0.2], "raid_won": ["greet", 0.7], "raid_lost": ["nod", -0.4], "flood_soon": ["explain", -0.1], "flood_saved": ["greet", 0.7], "flood_flooded": ["nod", -0.4], "ice": ["startle", -0.1], "healed": ["greet", 0.85], "wyvern_near": ["explain", -0.1], "wyvern_slain": ["greet", 0.7]}
const COMPANY := "res://people/talk/company/%s/"   ## 플레이어와 함께 다니는 동안의 말
const PARCEL := ["guild_parcel", "길드에서 꾸러미를 가져왔어요."]
const STORY := ["story", "속이야기 좀 들려주세요."]
const CROWD := 6                 ## 화면에 한꺼번에 뜨는 선택지의 수
const SCARED := 75.0             ## 무서운 일을 본 뒤 숨어 있는 시간

static var _floor: PersonTalk    # 플레이어에게 말하고 있는 사람

## 화면에 보일 이름
var title := ""
## 대사마다 어울리는 몸짓과 웃는 정도
var moods := {}
## 이야기 나누는 다른 주민
var partner: PersonTalk
var circle: Array = []           ## 함께 이야기하는 사람들. 둘이 말할 때도 셋이 말할 때도 있다
var spirits := ""                ## 말하지 않을 때의 마음. 주점의 저녁이 정한다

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
var _wind_wait := 0              # 이때까지는 바람을 또 맞아도 말하지 않는다
var _magic := {}                 # 본 마법: ice, heal -> 말했는가
var _cared := false              # 다친 플레이어를 이미 챙겼다
var _wolf: Wolf
var _who := ""
var _shouting := false           # 자막 없이 소리치는 중
var _ached := -1                 # 상처 이야기를 한 날
var _spoke_of := {}              # 날씨 이야기: 종류 -> 한 날
var _warmed := -1                # 친구로 반긴 날
## 다치고 죽는 일
var harm: PersonHarm


## 인사를 나눈 사이인가
func has_met() -> bool:
	return _met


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
	add_to_group("windblown")
	add_to_group(who)
	Memory.keep(self, who)
	_who = who
	var more: Dictionary = load(HARM % who + who + ".json").data
	_lines = _lines.duplicate()
	for topic: String in more:
		_lines["harm_" + topic] = more[topic]
	_mouths = _mouths.duplicate()
	more = load(HARM % who + who + "_mouth.json").data
	for key: String in more:
		_mouths["harm_" + key] = more[key]
	if ResourceLoader.exists(GUILD % who + who + ".json"):
		more = load(GUILD % who + who + ".json").data
		for topic: String in more:
			_lines["guild_" + topic] = more[topic]
		more = load(GUILD % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["guild_" + key] = more[key]
	if ResourceLoader.exists(EVENTS % who + who + "_mouth.json"):
		more = load(EVENTS % who + who + ".json").data
		for topic: String in more:
			_lines["ev_" + topic] = more[topic]
		more = load(EVENTS % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["ev_" + key] = more[key]
	if ResourceLoader.exists(SEASON % who + who + "_mouth.json"):
		more = load(SEASON % who + who + ".json").data
		for topic: String in more:
			_lines["se_" + topic] = more[topic]
		more = load(SEASON % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["se_" + key] = more[key]
	if ResourceLoader.exists(Hearts.LINES % who + who + "_mouth.json"):
		more = load(Hearts.LINES % who + who + ".json").data
		for topic: String in more:
			_lines["he_" + topic] = more[topic]
		more = load(Hearts.LINES % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["he_" + key] = more[key]
	if ResourceLoader.exists(COMPANY % who + who + "_mouth.json"):
		more = load(COMPANY % who + who + ".json").data
		for topic: String in more:
			_lines["co_" + topic] = more[topic]
		more = load(COMPANY % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["co_" + key] = more[key]
	if ResourceLoader.exists(Lore.LINES % who + who + "_mouth.json"):
		more = load(Lore.LINES % who + who + ".json").data
		for topic: String in more:
			_lines["lo_" + topic] = more[topic]
		more = load(Lore.LINES % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["lo_" + key] = more[key]
	if ResourceLoader.exists(Deeds.LINES % who + who + "_mouth.json"):
		more = load(Deeds.LINES % who + who + ".json").data
		for topic: String in more:
			_lines["de_" + topic] = more[topic]
		more = load(Deeds.LINES % who + who + "_mouth.json").data
		for key: String in more:
			_mouths["de_" + key] = more[key]
	harm = PersonHarm.new()
	owner.add_child.call_deferred(harm)
	harm.ready.connect(func() -> void: harm.setup(who, _body, self), CONNECT_ONE_SHOT)


func body() -> PersonBody:
	return _body


## 플레이어와 이야기하는 중인가
func is_busy() -> bool:
	return _in_talk or not _queue.is_empty() or (_body.is_talking() and partner == null and not _shouting)


## 플레이어가 고를 말이 화면에 떠 있는가
func is_choosing() -> bool:
	return _in_talk


func is_showing_line() -> bool:
	return _ui.speaking


## 곁에 있고 한가하면 한마디 한다
func remark_on(topic: String) -> bool:
	if is_busy() or partner != null or _is_absorbed() or not _is_floor_free() or not _is_together() or _distance > HEAR_DISTANCE or harm.is_out() or _is_fleeing():
		return false
	_greeted = true
	_met = true
	_say(topic)
	return true


func is_inside() -> bool:
	return Place.is_indoors(owner.global_position)


func eyes() -> Vector3:
	return _body.eye_position()


## 플레이어와 함께 다니는 중인가
func is_companion() -> bool:
	return owner.get_node("Errand").guest is Companion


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
	_body.lag = 2 if _distance > 24.0 else 1 if _distance > PersonLook.FAR_FROM else 0
	_body.looking = near < NOTICE_DISTANCE
	_body.target = eye
	if partner != null:   # 서로 보며 이야기하다가, 다가온 사람을 흘끗 본다
		_body.looking = true
		_body.target = eye if near < HELLO_DISTANCE and fmod(Time.get_ticks_msec() / 1000.0, 7.0) < 1.6 else partner.eyes()
	var guest: Guest = owner.get_node("Errand").guest
	if guest != null and guest.gaze != Vector3.INF and partner == null and not is_busy():
		_body.looking = true
		_body.target = guest.gaze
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
		if _distance < EARSHOT or _in_talk:
			_floor = self
	elif partner == null and _is_floor_free() and not _is_fleeing() and not _is_absorbed():
		if near < HELLO_DISTANCE and (_reckon() or _remark() or _tell_event() or _tell_rumor()):
			_greeted = true
			_met = true
		elif near < HELLO_DISTANCE and not _greeted:
			_greeted = true
			if is_companion() or Hearts.is_with_me(self) and not Hearts.is_at_home(self):       # 늘 곁에 있으니 인사는 하지 않는다
				return
			_say(_hail() if _met else "hello")
			_met = true
		elif near < CLOSE_DISTANCE and _close_wait <= 0.0 and not is_companion() and not (_body.walk and _body.walk.is_seated()):
			_close_wait = 25.0
			_say("close")
	_ui.show_prompt(_wants_prompt() and not get_tree().get_nodes_in_group("talkers").any(func(other: PersonTalk) -> bool:
		return other != self and (other._in_talk or (other._wants_prompt() and _player.facing(other.eyes()) > _player.facing(eyes())))))
	if not busy and partner == null:
		if not _body.is_listening():
			_body.feel = _idle_feel()
		_body.cheer = 0.35 if near < HELLO_DISTANCE else 0.0
	_live(delta, busy)


## 말하지 않을 때의 마음
func _idle_feel() -> String:
	if harm.state == "hurt":
		return "pain"
	return "fear" if _is_fleeing() else spirits


func _wants_prompt() -> bool:
	return _player != null and not _player.riding.is_on() and not _in_talk and not _is_fleeing() and not _is_absorbed() and _distance < (LEAVE_DISTANCE if is_companion() and _player.is_seated() else TALK_DISTANCE) and _is_together() and _player.is_facing(eyes()) and not get_tree().get_nodes_in_group("bag_menu").any(func(bag: CanvasLayer) -> bool: return bag.is_open())


## 달아나는 사람은 말을 섞지 않는다
func _is_fleeing() -> bool:
	return owner.get_node("Errand").is_fleeing()


## 춤추는 동안에는 말을 걸 수 없다
func _is_absorbed() -> bool:
	var guest: Guest = owner.get_node("Errand").guest
	return guest != null and guest.busy


## 플레이어 곁에서 말하는 사람은 한 번에 한 명. 멀리 여관에서 떠드는 사람은 세지 않는다
func _is_floor_free() -> bool:
	return not is_instance_valid(_floor) or _floor == self or not _floor.is_busy() or _floor._distance > EARSHOT


## 다른 주민과 이야기하다가도 끊고 할 말이 있는가
func _is_urgent() -> bool:
	return false


## 늑대가 울었다. 하던 이야기를 그만두고 몸을 피한다
func hear_howl() -> void:
	if is_companion() or Hearts.is_at_home(self):
		return
	_part()
	_alarm = owner.visible
	owner.get_node("Errand").take_shelter()


## 하던 말과 이야기를 뚝 그친다
func stop_short() -> void:
	_part()
	_queue.clear()
	_after = Callable()
	_end_talk()
	_body.hush()
	_ui.hide_line()


## 대화가 아니라 누구에게나 들리게 외친다
func shout(topic: String) -> void:
	if not owner.visible or harm.state == "dead" or not _mouths.has("harm_%s_0" % topic):
		return
	stop_short()
	_shouting = true
	_utter("harm_%s_0" % topic, _text_of("harm_%s_0" % topic), _can_be_heard() and _is_floor_free())


## 대화가 아닌 한마디. 웃음소리나 건배처럼 곁에서 저절로 나오는 말이다
func murmur(key: String, shown := false) -> void:
	if not owner.visible or is_busy() or partner != null or harm.is_out() or not _mouths.has(key):
		return
	_shouting = true
	_utter(key, _text_of(key), shown and _can_be_heard() and _is_floor_free())


## 사람이 다치거나 죽는 것을 보았다. topic이 비었으면 쓰러진 사람을 뒤늦게 발견한 것이다
func see_crime(topic: String, _at: Vector3) -> void:
	owner.get_node("Errand").part_ways()
	stop_short()
	_body.gesture("startle")
	await get_tree().create_timer(randf_range(0.2, 1.1)).timeout
	if harm.is_out():
		return
	if topic:
		shout(topic)
	owner.get_node("Errand").flee(SCARED)


## 쓰러져 있는 동안에는 말을 걸 수 없다
func fall_silent() -> void:
	stop_short()
	_ui.show_prompt(false)
	_alarm = false
	remove_from_group("talkers")
	set_process(false)


func speak_again() -> void:
	add_to_group("talkers")
	set_process(true)


## 살려 준 사람에게 인사하고 집으로 간다
func thank() -> void:
	var home := func() -> void: owner.get_node("Errand").flee(PersonHarm.HIDE)
	if _player != null and _player.global_position.distance_to(owner.global_position) < LEAVE_DISTANCE and _is_floor_free():
		_met = true
		_greeted = true
		_say("harm_saved", home)
	else:
		home.call()


## 다친 일, 죽은 사람, 플레이어가 한 짓을 아는 만큼 먼저 꺼낸다
func _reckon() -> bool:
	if _lines.has("harm_kin") and Village.is_kin_angry(_who):
		if _greeted:
			return false
		_say("harm_kin")
		return true
	if Village.is_shunned_by(_who):
		if _greeted:
			return false
		_say("harm_fear")
		return true
	if harm.grudge:
		if _greeted:
			return false
		_in_talk = true
		_say("harm_victim", _offer.bind(RUEFUL))
		return true
	if not _met:
		return false
	for item: Dictionary in Village.untold(_who, "death"):
		if item.told.is_empty() or not _greeted:   # 같은 자리에서 잇달아 늘어놓지 않는다
			item.told.append(_who)
			_say("harm_mourn_" + item.whom if _lines.has("harm_mourn_" + item.whom) else "harm_mourn_other")
			return true
	for item: Dictionary in Village.untold(_who, "saved"):
		item.told.append(_who)
		_say("harm_hero")
		return true
	for item: Dictionary in Village.untold(_who, "kind"):
		item.told.append(_who)
		if _lines.has("kin_" + item.whom) and not _greeted:
			_say("kin_" + item.whom)
			return true
	if _lines.has("guild_thanks") and Requests.is_owed_thanks(_who):
		_say("guild_thanks")
		return true
	if harm.state == "hurt" and _ached != Day.count and not _greeted:
		_ached = Day.count
		_say("harm_wounded")
		return true
	return false


## 플레이어가 불을 던졌다
func see_fire(at: Vector3, reach: float) -> void:
	if is_companion() or not owner.visible or not _is_together() or eyes().distance_to(at) > reach:
		return
	if _fire == "":
		_fire = "seen"
	if not is_busy():
		_body.gesture("startle")


## 플레이어가 얼음이나 치유 마법을 쓰는 것을 보았다. 놀라고, 다음에 말을 걸 때 그 이야기를 꺼낸다
func see_magic(kind: String, at: Vector3, reach: float) -> void:
	if is_companion() or not owner.visible or harm.is_out() or not _is_together() or eyes().distance_to(at) > reach or eyes().distance_to(at) > 4.0 and owner.global_basis.z.dot(at - eyes()) < 0.0:
		return
	if not _magic.has(kind):
		_magic[kind] = false
		if not is_busy() and _who != "irma":
			_body.gesture("startle")


## 서리를 맞았다. 다치지는 않지만 춥고 놀란다
func chilled() -> void:
	if Company.is_shielded(self):
		return
	_part()
	_body.gesture("startle")
	if _wind_wait > Time.get_ticks_msec():
		return
	_wind_wait = Time.get_ticks_msec() + 20000
	Bonds.annoy(_who)
	stop_short()
	_body.gesture("startle")
	var word := "ice" if _lines.has("ice") else "ev_ice"
	if _lines.has(word):
		_met = true
		_greeted = true
		_magic.ice = true
		_say(word)


## 마법으로 낫게 해 준 사람에게 고마워한다
func thank_for_magic() -> void:
	var word := "healed" if _lines.has("healed") else "ev_healed"
	_magic.heal = true
	if _lines.has(word) and not is_busy() and _is_floor_free():
		_met = true
		_greeted = true
		_say(word)


## 플레이어가 코앞에서 칼을 뽑았다. 늑대가 와 있을 때는 고마운 칼이다
func see_blade() -> void:
	if not is_companion() and owner.visible and _is_together() and _distance < 3.6 and not is_busy() and not harm.is_out() and _who != "gerda" and not (_wolf != null and _wolf.is_here()):
		_part()
		_body.gesture("startle")


## 불이 코앞까지 날아왔다
func dodge_fire() -> void:
	if Company.is_shielded(self):
		return
	_part()
	stop_short()
	if _fire == "":
		_fire = "seen"
	_say("fire_close")


func wind_at() -> Vector3:
	return eyes() if owner.visible and not harm.is_out() and not Company.is_shielded(self) else Vector3.INF


## 플레이어가 부른 바람에 떠밀려 비틀거린다. 다치지는 않지만 좋아하지도 않는다
func blow(_from: Vector3, _power: float) -> void:
	_part()
	_body.gesture("startle")
	if _wind_wait > Time.get_ticks_msec():
		return
	_wind_wait = Time.get_ticks_msec() + 20000
	Bonds.annoy(_who)
	stop_short()
	_body.gesture("startle")
	_met = true
	_greeted = true
	_say("wind")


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


## 늘 하는 인사 대신 날씨나 정든 마음을 먼저 꺼내기도 한다. 같은 말은 하루에 한 번
func _hail() -> String:
	var dear := Hearts.hail(self)
	if dear:
		return dear
	var usual := _greeting()
	var errand: Node = owner.get_node("Errand")
	if errand is ResidentErrand and errand.is_at_inn() and _lines.has("evening") and _spoke_of.get("evening", -1) != Day.count:
		_spoke_of["evening"] = Day.count
		return "evening"
	if errand is ResidentErrand and errand.is_at_home() and _lines.has("guest") and _spoke_of.get("guest", -1) != Day.count:
		_spoke_of["guest"] = Day.count
		return "guest"
	if usual not in ["again", "inside", "morning"]:
		return usual
	if _lines.has("house") and House.standing() and House.mine.is_news_to(_who):
		return "house"
	if _lines.has("ruin") and Finds.is_news_to(_who):
		return "ruin"
	var sky := "rain" if Weather.is_raining() else "mist" if Weather.mist > 0.6 else ""
	if _lines.has(sky) and _spoke_of.get(sky, -1) != Day.count and usual != "morning":
		_spoke_of[sky] = Day.count
		return sky
	var season := _season_word()
	if season and usual != "morning":
		return season
	if Bonds.is_friend(_who) and _warmed != Day.count:
		_warmed = Day.count
		return "friend"
	return usual


## 계절을 두고 하는 말. 계절마다 한 번, 겨울에는 눈이 올 때와 맑을 때 한 번씩 한다
func _season_word() -> String:
	var word := ""
	match Season.now():
		Season.AUTUMN: word = "se_autumn" if Season.days_in() >= 1 else ""
		Season.WINTER: word = "se_snow" if Weather.is_snowing() else "se_cold"
		Season.SPRING: word = "se_spring"
	if word == "" or not _lines.has(word) or not _mouths.has(word + "_0") or Day.count - _spoke_of.get(word, -99) < Season.LONG:
		return ""
	_spoke_of[word] = Day.count
	return word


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


## only가 있으면 그 줄 하나만 말한다
func _say(topic: String, after := Callable(), only := -1) -> void:
	_shouting = false
	_floor = self   # 같은 순간에 다른 사람도 입을 열지 않게 바로 알린다
	_queue.clear()
	for i in _lines[topic].size():
		if only < 0 or i == only:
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
	var folder := Deeds.LINES % _who if key.begins_with("de_") else Lore.LINES % _who if key.begins_with("lo_") else Hearts.LINES % _who if key.begins_with("he_") else SEASON % _who if key.begins_with("se_") else COMPANY % _who if key.begins_with("co_") else EVENTS % _who if key.begins_with("ev_") else HARM % _who if key.begins_with("harm_") else GUILD % _who if key.begins_with("guild_") else _folder
	var mood: Array = moods[key] if folder == _folder else Deeds.mood(key) if key.begins_with("de_") else Lore.mood(key) if key.begins_with("lo_") else Hearts.mood(key) if key.begins_with("he_") else SEASON_MOODS.get(key.get_slice("_", 1), ["explain", 0.6]) if key.begins_with("se_") else ["nod", 0.6] if key.begins_with("guild_") else _event_mood(key) if key.begins_with("ev_") else Company.mood(key) if key.begins_with("co_") else HARM_MOODS[key.trim_prefix("harm_").get_slice("_", 0)]
	_body.cheer = mood[1]
	_body.feel = PersonFeel.of(key, mood)
	if mood[0] and (mood[0] != "explain" or _body.waist.is_empty()):
		_body.gesture(mood[0])
	elif mood[0] == "explain":
		_body.act(PersonActs.SUITS[_body.feel].pick_random())
	for other: PersonTalk in circle:
		if other != self:
			other._body.listen(_body.feel)
	get_tree().call_group("tavern", "heard", self, _body.feel)
	_body.talk(load(folder + key.trim_prefix("harm_").trim_prefix("guild_").trim_prefix("ev_").trim_prefix("co_").trim_prefix("se_").trim_prefix("he_").trim_prefix("lo_").trim_prefix("de_") + ".ogg"), _mouths[key])
	if shown:
		_ui.show_line(title, text, _in_talk)


static func _event_mood(key: String) -> Array:
	var parts := key.split("_")
	return EVENT_MOODS.get(parts[1] + "_" + parts[2], EVENT_MOODS.get(parts[1], ["nod", 0.0]))


## 큰 사건을 두고 할 말이 있으면 먼저 꺼낸다
func _tell_event() -> bool:
	if not _met:
		return false
	var word := Happenings.word_for(_who, func(name: String) -> bool: return _lines.has(name) and _mouths.has(name + "_0"))
	if word == "":
		return false
	_say(word)
	return true


## 내가 한 일이나 종탑의 깃발을 두고 할 말이 있으면 먼저 꺼낸다
func _tell_rumor() -> bool:
	if not _met or _greeted or is_companion():
		return false
	var word := Deeds.word_for(_who, func(name: String) -> bool: return _lines.has(name) and _mouths.has(name + "_0"))
	if word == "":
		return false
	_say(word)
	return true


func _on_line_finished() -> void:
	if partner != null:
		return
	if _shouting:
		_shouting = false
		_ui.hide_line()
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
	circle = [self, other]
	for line: Array in script:
		if line[0] not in circle:
			circle.append(line[0])
	for person: PersonTalk in circle:
		person.circle = circle
		person.partner = other if person == self else self
	for line: Array in script:
		var speaker: PersonTalk = line[0]
		var key: String = line[1]
		speaker._utter(key, speaker._text_of(key), speaker._can_be_heard())
		while partner == other and speaker._body.is_talking():
			await get_tree().process_frame
			if not is_inside_tree():   # 그사이 다른 때를 불러왔다
				return false
		speaker._ui.hide_line()
		if partner == other and not (line[1] as String).ends_with("laugh_0"):
			await get_tree().create_timer(0.3).timeout
			if not is_inside_tree():
				return false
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
	var all := circle.duplicate()
	for person: PersonTalk in all:
		person.partner = null
		person.circle = []
	for person: PersonTalk in all:
		person._body.listen("", 0.0)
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
	Bonds.add(_who, "talk")
	if Village.is_shunned_by(_who):   # 말을 걸어도 받아 주지 않는다
		_met = true
		_say("harm_fear", _offer.bind(RUEFUL))
	elif _lines.has("harm_kin") and Village.is_kin_angry(_who):
		_met = true
		_say("harm_kin", _end_talk)
	elif harm.grudge:
		_met = true
		_say("harm_victim", _offer.bind(RUEFUL))
	elif _met:
		_body.hush()
		_queue.clear()
		_ui.hide_line()
		_offer_topics()
	else:
		_met = true
		_say("hello", _offer_topics)


func _offer_topics() -> void:
	if not _in_talk or Hearts.leads(self):
		return
	_body.cheer = 0.5
	var topics := _topics()
	if owner.get_node("Errand").get("doing") == "late":
		topics = [["harm_go", "늑대가 와요! 얼른 들어가세요!"], topics[-1]]
	else:
		topics = _with_heart(topics)
	_offer(topics)


## 선물과 속이야기는 누구에게나 할 수 있다. 자리가 모자라면 늘 묻는 말을 뺀다
func _with_heart(topics: Array) -> Array:
	topics = Flags.topics(self) + Hearts.topics(self) + topics
	var more := []
	if _lines.has("guild_parcel") and Requests.has_parcel_for(_who):
		more.append(PARCEL)
	if Finds.topic_for(_who):
		more.append(Finds.topic_for(_who))
	if Bonds.is_friend(_who) and not Bonds.has_done(_who, "story"):
		more.append(STORY)
	if not Bag.is_empty() and not Bonds.has_done(_who, "gift"):
		more.append(GIFT)
	if more.size() < 3 and Lore.topic_for(_who, _lines):     # 늘 묻는 말이 둘은 남게 한다
		more.push_front(Lore.topic_for(_who, _lines))
	return topics.slice(0, mini(topics.size() - 1, CROWD - 1 - more.size())) + more + [topics[-1]]


func _offer_gifts() -> void:
	var options := []
	for item: String in Bag.ITEMS:
		if Bag.count(item) > 0 and options.size() < CROWD - 1:
			options.append(["give_" + item, Bag.name_of(item)])
	_offer(options + [["keep", "아니에요."]])


## 숲에서 얻은 것을 산다. prices는 하나의 값. 없으면 none을 말한다
func _offer_sale(prices: Dictionary, none: String) -> void:
	var options := []
	for item: String in prices:
		var worth := floori(Bag.count(item) * prices[item])
		if worth > 0:
			options.append(["sell_" + item, "%s %d (동전 %s 닢)" % [Bag.name_of(item), Bag.count(item), Purse.words(worth)]])
	if options.is_empty():
		_say(none, _offer_topics)
	else:
		_offer(options + [["keep", "아니에요."]])


## 가진 것을 모두 넘기고 값을 받는다
func _sell(item: String, price: float, words: String) -> void:
	var worth := floori(Bag.count(item) * price)
	for i in ceili(worth / price):
		Bag.take(item)
	Purse.gain(worth)
	Bonds.add(_who, "trade")
	_say(words, _offer_topics)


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
	match topic:
		"harm_leave":
			_end_talk()
		"harm_go":
			_say("howl", func() -> void:
				_end_talk()
				owner.get_node("Errand").flee(SCARED))
		"harm_sorry":
			if Village.is_shunned_by(_who):
				_say("harm_unforgiven", _end_talk)
			else:
				harm.grudge = false
				_say("harm_sorry", _end_talk)
		"guild_parcel":
			Requests.count_deed("parcel", _who)
			_say("guild_parcel", _offer_topics)
		"gift_which":
			_offer_gifts()
		"keep":
			_offer_topics()
		_ when topic.begins_with("lo_"):
			Lore.hear(_who, topic.trim_prefix("lo_"))
			_say(topic, _offer_topics)
		_ when topic.begins_with("de_"):
			Flags.answer(self, topic)
		_ when topic.begins_with("he_"):
			Hearts.answer(self, topic)
		"story":
			Bonds.add(_who, "story")
			_say("story", _offer_topics)
		_ when topic.begins_with("give_"):
			var item := topic.trim_prefix("give_")
			if Bag.take(item):
				Bonds.give(_who, item)
				_say("gift", _offer_topics)
			else:
				_offer_topics()
		_:
			_answer(topic)


func _end_talk() -> void:
	_in_talk = false
	_options = []
	_ui.hide_choices()


## "gossip_theft_1"은 gossip_theft의 둘째 줄이다
func _text_of(key: String) -> String:
	var parts := key.rsplit("_", true, 1)
	return _lines[parts[0]][int(parts[1])]
