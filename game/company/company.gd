class_name Company
extends Node
## 함께 다니는 동료. 정이 든 콘라트, 루카, 이졸데 가운데 한 사람이 플레이어를 따라나선다.
## 누가 함께 있는지, 얼마나 함께 싸웠는지, 어디까지 이야기를 들려주었는지를 기억한다. 동료의 몸과 마음은 companion.gd가 맡는다.

const FAR_WORDS := 3             ## 같은 곳을 두고 다시 말을 꺼내기까지(일)
const TALES := 5
const CHATS := 8
const CHAT_EVERY := [75.0, 150.0]
const LEARN := 24                ## 이만큼 함께 싸우면 솜씨가 다 는다
const KEENER := 0.35             ## 그때 세지는 만큼
## 대화에서 고르는 말
const ASK := ["co_ask", "같이 갈래요?"]
const TOPICS := {"wait": ["co_wait", "여기서 기다려 줘요."], "come": ["co_come", "다시 같이 가요."], "camp": ["co_camp", "불 피우고 쉬었다 가요."], "how": ["co_how", "몸은 좀 어때요?"], "part": ["co_part", "오늘은 여기까지 해요."],
	"tale": ["co_tale", "이야기 들려주세요."], "song": ["co_song", "한 곡 들려주세요."], "go": ["co_go", "이제 다시 가요."]}

## 말에 어울리는 몸짓과 웃는 정도
const MOODS := {"join": ["explain", 0.5], "again": ["nod", 0.6], "other": ["nod", 0.0], "later": ["nod", -0.1], "part": ["greet", 0.6], "camp": ["nod", 0.5], "wet": ["loosen", 0.0], "nowhere": ["explain", 0.0], "ache": ["loosen", -0.1], "tale": ["explain", 0.25], "song": ["nod", 0.6], "won": ["nod", 0.7], "hard": ["loosen", -0.1], "back": ["", -0.5], "foe": ["", -0.3], "mind": ["", -0.4], "in": ["explain", 0.2], "morning": ["greet", 0.6], "dawn": ["loosen", 0.5], "walk": ["", 0.35], "ride": ["loosen", 0.3]}

static var here: Company

var who := ""                    ## 지금 함께하는 사람. 없으면 빈 글
var friend: Companion
var greet_morning := false
var tales := {}                  ## 이름: 들려준 이야기의 수
var fights := {}                 ## 이름: 함께 싸운 횟수
var walked := {}                 ## 이름: 처음 함께 나선 날

var _said := {}                  # "이름 곳": 마지막으로 그곳 이야기를 한 날
var _chats := {}                 # 이름: 걸으며 한 이야기의 차례
var _kept := {}
var _area := ""
var _area_time := 0.0
var _look := 1.0
var _chat_in := 60.0
var _hush := 0.0                 # 다음 말을 꺼내기까지
var _warned := ""
var _homeward := {}              # 헤어져 돌아가는 사람들
var _campfire: Campfire


func _init() -> void:
	here = self


func _ready() -> void:
	add_to_group("company")
	Memory.keep(self, "company")


func _exit_tree() -> void:
	if here == self:
		here = null


func remember() -> Dictionary:
	var kept := {who = who, tales = tales.duplicate(), fights = fights.duplicate(), walked = walked.duplicate(), said = _said.duplicate(), chats = _chats.duplicate(), homeward = _homeward.keys()}
	if friend != null and is_instance_valid(friend._me):
		var at := friend.at()
		kept.at = [at.x, at.y, at.z, friend.body.walk.heading()]
		kept.waiting = friend.waiting
		if friend.fire != null and friend.fire.is_lit():
			var fire := friend.fire
			kept.fire = [fire.global_position.x, fire.global_position.y, fire.global_position.z, fire.rotation.y]
	return kept


func recall(kept: Dictionary) -> void:
	_kept = kept
	for key: String in ["tales", "fights", "walked", "chats"]:
		var into: Dictionary = {}
		for name: String in kept.get(key, {}):
			into[name] = int(kept[key][name])
		match key:
			"tales": tales = into
			"fights": fights = into
			"walked": walked = into
			"chats": _chats = into
	for name: String in kept.get("homeward", []):
		_homeward[name] = 0.0
	for key: String in kept.get("said", {}):
		_said[key] = int(kept.said[key])


# ---------------------------------------------------------------- 다른 곳에서 묻는 것
## 몬스터가 노릴 수 있는 동료. 없으면 null
static func fighting() -> Companion:
	return here.friend if here != null and here.friend != null and here.friend.can_be_hit() else null


static func is_with(name: String) -> bool:
	return here != null and here.who == name and here.friend != null


## 싸우는 중이라 플레이어의 칼과 마법이 비켜 가는 동료인가
static func is_shielded(person: PersonTalk) -> bool:
	return here != null and here.friend != null and here.friend.errand._talk == person and here.friend.is_fighting()


## 같이 가자고 할 만한 사람이 눈앞에 있는가
func is_friend_near() -> bool:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	return who == "" and Companion.MAKE.keys().any(func(name: String) -> bool:
		if not can_ask(name) or not Village.is_alive(name):
			return false
		var one: Node3D = _errand_of(name).owner
		return one.visible and one.global_position.distance_to(player.global_position) < 4.0)


static func can_ask(name: String) -> bool:
	return Companion.MAKE.has(name) and Bonds.is_friend(name)


static func mood(key: String) -> Array:
	return MOODS.get(key.get_slice("_", 1), ["nod", 0.3])


# ---------------------------------------------------------------- 대화
## 대화에서 고를 말. 함께 다니는 동안에는 늘 하던 말 대신 이것이 나온다
func topics_for(talk: PersonTalk, usual: Array) -> Array:
	var name := talk._who
	if not is_with(name):
		return [ASK] + usual if can_ask(name) else usual
	var out := []
	if friend.fire != null and friend.fire.is_lit():
		out.append(TOPICS.tale)
		if name == "isolde":
			out.append(TOPICS.song)
		return out + [TOPICS.how, TOPICS.go, usual[-1]]
	if friend.waiting:
		out.append(TOPICS.come)
	else:
		out.append(TOPICS.wait)
		if may_camp():
			out.append(TOPICS.camp)
	out.append(TOPICS.how)
	if not Ruin.holds(friend.at()) and not Deep.holds(friend.at()) and not IceCave.holds(friend.at()):
		out.append(TOPICS.part)
	return out + [usual[-1]]


## 동료에게 고른 말에 대답한다. 다른 이야기면 거짓
func answer(talk: PersonTalk, topic: String) -> bool:
	if not topic.begins_with("co_"):
		return false
	var name := talk._who
	match topic:
		"co_ask":
			if who != "":
				talk._say("co_other", talk._offer_topics)
			elif talk.harm.health < 0.7 or not talk.owner.get_node("Errand").can_join():
				talk._say("co_later", talk._offer_topics)
			else:
				var first := not walked.has(name)
				talk._say("co_join" if first else "co_again", func() -> void:
					talk._end_talk()
					join(name))
		"co_wait":
			talk._say("co_wait", func() -> void:
				friend.waiting = true
				talk._end_talk())
		"co_come":
			friend.waiting = false
			talk._say("co_come", talk._end_talk)
		"co_camp":
			_make_camp(talk)
		"co_how":
			talk._say("co_fine" if talk.harm.health > 0.85 else "co_ache", talk._offer_topics)
		"co_part":
			talk._say("co_part", func() -> void:
				talk._end_talk()
				part())
		"co_tale":
			var next: int = tales.get(name, 0)
			if next >= TALES:
				talk._say("co_tale_again", talk._offer_topics)
				return true
			tales[name] = next + 1
			Bonds.add(name, "story")
			talk._say("co_tale_%d" % (next + 1), talk._offer_topics)
		"co_song":
			talk._say("co_song", func() -> void:
				friend.place = {tune = true}
				talk._end_talk())
		"co_go":
			talk._say("co_go", func() -> void:
				talk._end_talk()
				if friend != null and friend.fire != null:
					friend.fire.leave())
	return true


# ---------------------------------------------------------------- 만나고 헤어지기
func join(name: String, at_once := false) -> void:
	var errand: PersonErrand = _errand_of(name)
	if errand == null:
		return
	_homeward.erase(name)
	who = name
	if not walked.has(name):
		walked[name] = Day.count
	friend = Companion.new(name)
	friend.skill = _keenness(name)
	friend.call_in(errand, at_once)
	_chat_in = 50.0
	_area = _area_now()
	_area_time = 0.0
	if not at_once:
		get_tree().call_group("notice", "tell", "%s 함께 가기로 했다." % PersonHarm.with(PersonHarm.name_of(name), "과", "와"))
		get_tree().call_group("notebook", "learn", "company")


## 헤어진다. 마을 안이면 하던 일로, 밖이면 왔던 길로 돌아간다
func part() -> void:
	if friend == null:
		return
	var errand := friend.errand
	var back := friend._crumbs.duplicate()
	errand.dismiss()
	if Forest.is_outside(errand.owner.global_position) or City.holds(errand.owner.global_position) or Mountain.on_land(errand.owner.global_position):
		back.reverse()
		_homeward[friend_name(errand)] = 0.0
		errand.set("doing", "home")
		if back.size() > 1:
			errand._go(back, back[-1])
	else:
		errand.go_back()


static func friend_name(errand: PersonErrand) -> String:
	return errand.owner.who


## 동료가 떠났거나 죽었다. Companion.leave가 부른다
func on_left(one: Companion) -> void:
	if one == friend:
		friend = null
		who = ""
		if is_instance_valid(_campfire):
			_campfire.leave()


func _errand_of(name: String) -> PersonErrand:
	var talk: Node = get_tree().get_first_node_in_group(name)
	return talk.owner.get_node("Errand") if talk != null else null


func _keenness(name: String) -> float:
	return KEENER * minf(fights.get(name, 0) / float(LEARN), 1.0)


func count_fight(one: Companion) -> void:
	fights[one.who] = fights.get(one.who, 0) + 1
	one.skill = _keenness(one.who)
	Bonds.add(one.who, "work")
	say(one, "won_%d" % (fights[one.who] % 3) if one.harm().health > 0.5 else "hard")


func on_downed(one: Companion) -> void:
	Input.vibrate_handheld(200)
	get_tree().call_group("notice", "tell", "%s 쓰러졌다. 다가가서 상처를 묶어 주자." % PersonHarm.with(PersonHarm.name_of(one.who), "이", "가"))


# ---------------------------------------------------------------- 모닥불
func may_camp() -> bool:
	var at := friend.at()
	return not Place.is_indoors(at) and not City.holds(at) and (Forest.is_outside(at) or Mountain.on_land(at)) and not friend.is_fighting()


func _make_camp(talk: PersonTalk) -> void:
	if Weather.is_raining():
		talk._say("co_wet", talk._offer_topics)
		return
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var way := Companion._flat(-player.global_basis.z).normalized()
	var but: Array[RID] = [player.get_rid()]
	but.append((friend._me.get_node("Solid") as CollisionObject3D).get_rid())
	var at := Campfire.find_place(player.get_world_3d(), player.global_position, way, but)
	if not at.is_finite() or get_tree().get_nodes_in_group("beasts").any(func(beast: Node3D) -> bool: return beast.is_hunting()):
		talk._say("co_nowhere", talk._offer_topics)
		return
	talk._say("co_camp", func() -> void:
		talk._end_talk()
		if friend == null:
			return
		friend.waiting = false
		var gap: Vector3 = player.global_position - at
		_light_fire(at, atan2(gap.x, gap.z) - 1.15, false)
		get_tree().call_group("notebook", "learn", "camp"))


func _light_fire(at: Vector3, yaw: float, lit: bool) -> void:
	if is_instance_valid(_campfire):
		_campfire.queue_free()
	_campfire = Campfire.new()
	get_parent().add_child(_campfire)
	_campfire.global_position = at
	_campfire.rotation.y = yaw
	_campfire.setup(lit)
	friend.fire = _campfire


# ---------------------------------------------------------------- 먼저 꺼내는 말
## 곁에 있으면 한마디 한다. 싸우는 동안에는 외친다
func say(one: Companion, topic: String) -> void:
	var talk := one.errand._talk
	var key := "co_" + topic
	if not talk._lines.has(key):
		return
	if one.foe != null or talk._is_absorbed():
		talk.murmur(key + "_0", true)
	elif talk.remark_on(key):
		_hush = 7.0


func _process(delta: float) -> void:
	_see_home(delta)
	if not _kept.is_empty():
		_restore()
		return
	if friend == null:
		return
	_hush -= delta
	var harm := friend.harm()
	if harm.state == "dead":
		_mourn()
		return
	if harm.is_out() or friend.errand.guest != friend:
		return
	_look -= delta
	_warn()
	if friend.is_fighting() or _look > 0.0:
		return
	_look = 0.5
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if friend.fire != null and Weather.is_raining() and friend.fire.is_lit():
		friend.fire.leave()
		say(friend, "wet")
		return
	if _hush > 0.0 or friend.waiting or player.global_position.distance_to(friend.at()) > 8.0:
		return
	if greet_morning:
		greet_morning = false
		say(friend, "dawn" if friend.fire != null else "morning")
		return
	if friend.fire != null:
		return
	var area := _area_now()
	if area != _area:
		_area = area
		_area_time = 0.0
	_area_time += 0.5
	var key := who + " " + area
	if area and _area_time > 3.5 and _area_time < 20.0 and Day.count - int(_said.get(key, -99)) >= FAR_WORDS and friend.errand._talk._lines.has("co_in_" + area):
		_said[key] = Day.count
		say(friend, "in_" + area)
		return
	_chat_in -= 0.5
	if _chat_in <= 0.0:
		_chat_in = randf_range(CHAT_EVERY[0], CHAT_EVERY[1])
		var next: int = _chats.get(who, 0)
		_chats[who] = next + 1
		say(friend, "walk_%d" % (next % CHATS))


## 싸움이 시작되면 상대에 따라 외친다
func _warn() -> void:
	if friend.foe == null:
		if not friend.is_fighting():
			_warned = ""
		return
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if _warned == "":
		_warned = "met"
		var foe := friend.foe
		var kind: String = foe.kind if foe is Brute else "wyvern" if foe is Wyvern else "wolf" if foe is Wolf else "rock" if foe is Rockback else ""
		var word := "co_foe_" + kind
		if not friend.errand._talk._lines.has(word):
			word = "co_foe_goblin"
		friend.errand._talk.murmur("%s_%d" % [word, randi() % friend.errand._talk._lines[word].size()], true)
	elif _warned == "met" and player.wounds.health < 0.4 and not player.wounds.fallen:
		_warned = "cared"
		friend.errand._talk.murmur("co_mind_0", true)


func _area_now() -> String:
	var at: Vector3 = get_tree().get_first_node_in_group("player").global_position
	if Deep.holds(at):
		return "deep"
	if Ruin.holds(at):
		return "ruin"
	if FenCrypt.holds(at):
		return "deep"
	if IceCave.holds(at):
		return "icecave"
	if City.holds(at):
		return "city" if City.inside(at) else ""
	if Wilds.holds(at):
		return "wood" if Wilds.in_woods(at) else "plain"
	if Mountain.on_land(at):
		return "peak" if at.y > 78.0 else "mountain"
	if Hollow.is_built() and Hollow.here.opened and Vector2(at.x - Hollow.here.middle.x, at.z - Hollow.here.middle.z).length() < 9.0:
		return "hollow"
	if at.z < Forest.EDGE:
		return "night" if Day.night > 0.6 else "forest"
	return ""


# ---------------------------------------------------------------- 이어서 하기
## 저장된 때로 돌아왔다. 주민이 자리를 잡은 다음에 다시 부른다
func _restore() -> void:
	var name: String = _kept.get("who", "")
	if name == "":
		_kept = {}
		return
	var errand := _errand_of(name)
	if errand == null or not errand.is_set() or not errand._talk.harm._ready_to_live:
		return
	var kept := _kept
	_kept = {}
	if errand._talk.harm.state == "dead" or not kept.has("at"):
		return
	var down: bool = errand._talk.harm.is_out()
	join(name, true)
	friend.waiting = kept.get("waiting", false)
	if down:
		return
	friend.body.walk.stand_at(Vector3(kept.at[0], kept.at[1] + 0.3, kept.at[2]), kept.at[3])
	if kept.has("fire"):
		_light_fire(Vector3(kept.fire[0], kept.fire[1], kept.fire[2]), kept.fire[3], true)


## 숨을 거두었다. 몸에 찬 것은 그대로 두고 곁을 떠나보낸다
func _mourn() -> void:
	friend.errand.guest = null
	friend = null
	who = ""
	if is_instance_valid(_campfire):
		_campfire.leave()


## 헤어진 사람은 보이지 않게 되면 집에 돌아간 것으로 한다
func _see_home(delta: float) -> void:
	for name: String in _homeward.keys():
		_homeward[name] += delta
		var errand := _errand_of(name) as ResidentErrand
		if errand != null and not errand.is_set():
			continue
		if errand == null or errand.guest != null or errand._talk.harm.is_out():
			_homeward.erase(name)
		elif _homeward[name] > 2.0 and (errand._is_unseen(errand.owner.global_position) or _homeward[name] > 45.0):
			errand._body.walk.stand_at(ResidentErrand._spot(errand.home.at), 0.0)
			errand._leave()
			_homeward.erase(name)
