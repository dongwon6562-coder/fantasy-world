class_name CityLife
extends Node3D
## 큰 도시의 말과 장사. 곁의 사람에게 말을 걸면 저마다의 목소리로 한마디 하고, 가판의 주인과는 물건을 사고판다.
## 말은 art/city/lines.json에, 소리는 talk/<모습>/에 있다.

const TALK := "res://city/talk/%s/%s"
const REACH := 2.3
const SELLERS := {"food": "과일 장수", "roots": "채소 장수", "bread": "빵 장수", "cloth": "포목 장수", "pots": "그릇 장수", "brass": "놋그릇 장수", "baskets": "바구니 장수"}
## 가판마다 파는 것. 먹을 것은 가방에 두 개씩, 살림은 여관의 내 방으로 간다
const FOOD := {"food": ["apple"], "roots": ["carrot", "onion", "turnip", "thyme"], "baskets": ["thyme", "root"]}
const GOODS := {"cloth": ["redrug", "blanket_red", "nighttapestry"], "pots": ["bluetea", "reddish", "vase"], "brass": ["silverstand"]}
const BREAD := 1                 ## 그 자리에서 먹는 빵의 값
## 숲에서 난 것은 도시가 더 비싸게 산다
const WORTH := {"trout": 3.0, "chanterelle": 3.0, "bolete": 1.0, "flyagaric": 2.0, "berry": 1.0, "egg": 1.0, "venison": 5.0}
const BUYERS := ["food", "roots", "baskets", "bread"]
const LEAVE := ["leave", "다음에 올게요."]

var crowd: Crowd
var law: CityLaw

var _spot := Spot.new(Vector3.ZERO, REACH, _label)
var _ui: CanvasLayer = load("res://ui/talk_ui.gd").new()
var _lines := {}
var _mouths := {}
var _near: Crowd.Walker          # 말을 걸 수 있는 사람
var _with: Crowd.Walker          # 이야기하는 사람
var _deal := false               # 흥정하는 중
var _options := []
var _said := {}                  # 모습마다 마지막으로 한 말
var _hailed := {}                # 불러 세운 가판: 번호 -> 때
var _chirp := 9.0                # 다음에 먼저 말을 거는 때
var _warned := 0
var _player: Node3D
var _hush := 0.0


func _ready() -> void:
	add_to_group("city")
	_player = get_tree().get_first_node_in_group("player")
	add_child(_ui)
	_ui.choice_pressed.connect(_choose)
	_ui.skip_pressed.connect(_skip)
	_spot.top_level = true
	_spot.used.connect(_greet)
	add_child(_spot)


func _process(delta: float) -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var eye: Vector3 = _player.eye_position()
	_near = null
	if not _deal and not law.wanted:
		var best := 0.80
		for one in crowd.walkers:
			if one.body == null or one.fallen or one.doing in ["flee", "chase"] or one == _with and one.stall < 0:
				continue
			var face := _face_of(one)
			var facing: float = _player.facing(face)
			if eye.distance_to(face) < (3.0 if one.stall >= 0 else REACH) and facing > best:
				best = facing
				_near = one
		if _near != null:
			_spot.reach = 3.0
			_spot.global_position = _face_of(_near)
	if _with != null:
		_with.chat = maxf(_with.chat, 0.4)
		if _with.body == null or _with.fallen or _with.doing in ["flee", "chase"] or eye.distance_to(_face_of(_with)) > 4.4:
			_part()
		elif not _with.body.person.is_talking():
			_hush += delta
			if _hush > 0.5:
				_ui.hide_line()
				if not _deal:
					_part()
	else:
		_call_out(delta, eye)


func _face_of(one: Crowd.Walker) -> Vector3:
	return one.body.person.eye_position() if one.body != null else Vector3(one.at.x, one.high + 1.6, one.at.y)


## 가판의 주인은 다가온 손님을 부르고, 스쳐 가던 사람도 가끔 말을 건다
func _call_out(delta: float, eye: Vector3) -> void:
	_chirp -= delta
	if _chirp > 0.0 or law.wanted or _is_someone_talking():
		return
	_chirp = 0.6
	for one in crowd.walkers:
		if one.body == null or one.fallen or one.doing in ["flee", "chase"] or eye.distance_to(_face_of(one)) > 2.5:
			continue
		if one.stall >= 0 and one.doing == "keep" and Time.get_ticks_msec() - int(_hailed.get(one.stall, -999999)) > 90000 and not law.is_feared():
			_hailed[one.stall] = Time.get_ticks_msec()
			_say(one, "keep", false)
			_chirp = 6.0
			return
		if one.stall < 0 and one.spoken == 0 and _player.is_facing(_face_of(one)) and randf() < 0.05:
			_say(one, _word_for(one), false)
			_chirp = randf_range(25.0, 50.0)
			return


func _is_someone_talking() -> bool:
	return get_tree().get_nodes_in_group("talkers").any(func(other: PersonTalk) -> bool: return other.is_showing_line())


func _label() -> String:
	if _near == null or _deal or _player.is_working() or _player.riding.is_on() or Village.locking:
		return ""
	return "%s와 흥정하기" % _title(_near) if _near.stall >= 0 and _near.doing == "keep" and not law.is_feared() else "말 걸기"


func _title(one: Crowd.Walker) -> String:
	if Crowd.LOOKS[one.look] in Crowd.GUARD:
		return "성 경비병" if one.post.y < -240.0 else "경비병" if one.post.y < -170.0 else "성문 경비병"
	if one.stall >= 0:
		return SELLERS[crowd.ways.plan.stalls[one.stall].kind]
	return {"bench": "쉬고 있는 사람", "ring": "이야기하던 사람", "stall": "장 보러 온 사람", "watch": "구경하던 사람"}.get(one.doing, "지나가던 사람")


## 지금 이 사람이 할 만한 말
func _word_for(one: Crowd.Walker) -> String:
	var lines := _lines_of(one)
	if law.is_feared():
		return "scared"
	if lines.has("castle") and one.post.y < -240.0 and one.spoken % 2 == 0:
		return "castle"
	if one.spoken == 1:
		return "again"
	if Weather.is_raining() and randf() < 0.6:
		return "rain"
	if Day.part == 4 and randf() < 0.5:
		return "morning"
	if Day.part in [0, 1] and randf() < 0.5:
		return "evening"
	return "pass"


func _lines_of(one: Crowd.Walker) -> Dictionary:
	var who := Crowd.LOOKS[one.look]
	if not _lines.has(who):
		_lines[who] = load(TALK % [who, who + ".json"]).data
		_mouths[who] = load(TALK % [who, who + "_mouth.json"]).data
	return _lines[who]


## held는 내가 말을 걸어서 하는 말인가. 지나가며 하는 말은 누르는 것을 막지 않는다
func _say(one: Crowd.Walker, topic: String, held := true) -> void:
	var who := Crowd.LOOKS[one.look]
	var texts: Array = _lines_of(one)[topic]
	var i := randi() % texts.size()
	if _said.get(who, "") == "%s_%d" % [topic, i]:
		i = (i + 1) % texts.size()
	var key := "%s_%d" % [topic, i]
	_said[who] = key
	_with = one
	_hush = 0.0
	one.spoken += 1
	one.chat = 1.0
	_utter(one, key)
	_ui.show_line(_title(one), texts[i], held)


func _utter(one: Crowd.Walker, key: String) -> void:
	var who := Crowd.LOOKS[one.look]
	var person := one.body.person
	person.feel = {"scared": "fear", "pain": "pain", "again": "joy", "sold": "joy", "bought": "joy", "broke": "doubt", "morning": "joy", "halt": "anger", "seize": "anger"}.get(key.get_slice("_", 0), ["", "joy", "proud"].pick_random())
	person.cheer = -0.5 if person.feel in ["fear", "pain", "anger"] else 0.4
	person.act(PersonActs.SUITS[person.feel].pick_random())
	person.talk(load(TALK % [who, key + ".ogg"]), _mouths[who][key])


## 자막 없이 외친다
func cry(one: Crowd.Walker, topic: String) -> void:
	if one.body == null:
		return
	if _with == one:
		_part()
	_lines_of(one)
	_utter(one, topic + "_0")


func _greet() -> void:
	var one := _near
	if one == null:
		return
	_part()
	_player.face(_face_of(one))
	if one.stall >= 0 and one.doing == "keep" and not law.is_feared():
		_hailed[one.stall] = Time.get_ticks_msec()
		_deal = true
		_say(one, "keep")
		_offer()
	else:
		_say(one, _word_for(one))


func _part() -> void:
	if _with != null:
		_with.chat = 0.0
		if _with.body != null and not _with.fallen:
			_with.body.person.hush()
			_with.body.person.feel = ""
	_with = null
	_ui.hide_line()
	if _deal:
		_deal = false
		_ui.hide_choices()


func _skip() -> void:
	if _with != null and _with.body != null:
		_with.body.person.hush()
		_hush = 0.5


# ---------------------------------------------------------------- 흥정

func _home() -> Home:
	return get_tree().get_first_node_in_group("home")


func _offer() -> void:
	var kind: String = crowd.ways.plan.stalls[_with.stall].kind
	_options = []
	for item: String in FOOD.get(kind, []):
		if Bag.count(item) < Bag.ROOM:
			_options.append(["food " + item, "%s%s 사기 (한 닢)" % [Bag.name_of(item), " 둘" if Bag.ITEMS[item][1] == 2 else ""]])
	for what: String in GOODS.get(kind, []):
		if _home().count(what) < Decor.KINDS[what].most:
			_options.append(["goods " + what, "%s 사기 (%s 닢)" % [Decor.name_of(what), Purse.words(Decor.KINDS[what].price)]])
	if kind == "bread":
		_options.append(["bread", "갓 구운 빵 사 먹기 (한 닢)"])
	if kind in BUYERS:
		for item: String in WORTH:
			if Bag.count(item) > 0 and _options.size() < 5 and _pay_for(item) > 0:
				_options.append(["sell " + item, "%s %d 팔기 (%s 닢 받기)" % [Bag.name_of(item), Bag.count(item), Purse.words(_pay_for(item))]])
	_options.append(LEAVE)
	_ui.show_choices(_options.map(func(option: Array) -> String: return option[1]))


func _pay_for(item: String) -> int:
	return floori(WORTH[item] * Bag.count(item))


func _choose(index: int) -> void:
	if _with == null or index >= _options.size():
		return
	var what: String = _options[index][0].get_slice(" ", 1)
	match _options[index][0].get_slice(" ", 0):
		"leave":
			_part()
			return
		"food":
			if _charge(1):
				Bag.put(what, Bag.ITEMS[what][1])
		"goods":
			if _charge(Decor.KINDS[what].price):
				_home().receive(what)
				get_tree().call_group("notice", "tell", "%s 짐꾼에게 맡겼다. 여관의 내 방으로 온다." % Decor.with_object(what))
		"bread":
			var hunger: Node = _player.hunger
			if hunger.full > 0.96:
				get_tree().call_group("notice", "tell", "배가 불러서 더는 못 먹겠다.")
			elif _charge(BREAD):
				hunger.eat(0.34)
				_crunch()
		"sell":
			var worth := _pay_for(what)
			while Bag.take(what):
				pass
			Purse.gain(worth)
			_say(_with, "bought")
	_offer()


func _charge(price: int) -> bool:
	if not Purse.pay(price):
		_say(_with, "broke")
		return false
	_say(_with, "sold")
	return true


func _crunch() -> void:
	for i in 3:
		get_tree().create_timer(0.3 + i * 0.7).timeout.connect(func() -> void:
			var sound := AudioStreamPlayer.new()
			sound.stream = load("res://player/%s.ogg" % ("bite" if i == 0 else "chew"))
			sound.volume_db = -8.0
			sound.finished.connect(sound.queue_free)
			add_child(sound)
			sound.play())


# ---------------------------------------------------------------- 칼과 불

func alarm() -> void:
	_part()
	for one in crowd.walkers:
		if one.body != null and not one.fallen and Crowd.LOOKS[one.look] in Crowd.GUARD:
			cry(one, "halt")
			return


## 칼을 뽑으면 곁의 사람이 물러서고 경비병이 한마디 한다
func see_blade() -> void:
	if not City.inside(_player.global_position):
		return
	var here := Vector2(_player.global_position.x, _player.global_position.z)
	for one in crowd.walkers:
		if one.hidden or one.fallen or one.at.distance_to(here) > 9.0:
			continue
		if Crowd.LOOKS[one.look] in Crowd.GUARD:
			if one.body != null and Time.get_ticks_msec() > _warned and _with == null:
				_warned = Time.get_ticks_msec() + 30000
				_say(one, "sword", false)
		elif one.at.distance_to(here) < 3.0 and one.body != null:
			one.body.person.gesture("startle")


func see_fire(from: Vector3) -> void:
	if City.inside(from):
		crowd.panic(from, 13.0, false)
