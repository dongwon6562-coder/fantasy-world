class_name Feast
extends Node3D
## 등불 축제의 저녁. 해가 넘어가면 등불이 켜지고 사람들이 광장에 모여 먹고, 악기를 타고, 불가에서 손을 잡고 돈다.
## 밤이 깊으면 저마다 소원을 빌며 하늘등을 띄우고 집으로 돌아간다. 플레이어는 앉아 먹고, 춤추고, 놀고, 소원을 빈다.
## 춤의 자리는 모두 음악의 시각에서 셈하므로 언제 끼어들어도 박자가 맞는다.

const LIGHTS := 0.36             ## 노을의 이만큼이 지나면 등불을 켜고 모인다
const FLOAT := 0.24              ## 밤의 이만큼이 지나면 하늘등을 띄운다
const CLOSE := 0.42              ## 밤의 이만큼이 지나면 불을 끄고 헤어진다
const NEAR := 26.0               ## 이 안에 있으면 축제에 온 것이다
const EDGE := 1.36               ## 춤추는 사람 사이의 거리
const RESTS := 20.0              ## 한 곡이 끝나고 쉬는 시간
const PAIR := 32                 ## 춤이 한 바퀴 도는 박자: 열여섯 박은 돌고, 네 박씩 불가로 모였다 물러나기를 두 번
const MUSIC := "res://events/sounds/dance.ogg"

const TABLE := ["samir", "gunter", "linet", "konrad", "hagen", "helga", "finn", "fritz", "hilda", "berta"]
const DANCE := ["bea", "luka", "klara", "jan", "sophie", "neighbor", "elsa", "valter", "ida"]
const PLAY := ["isolde", "kaspar", "greta"]
const RUN := ["lotti", "mina", "till", "niko"]
const TRAIL := [[-2.4, 20.8], [-4.8, 24.4], [-7.2, 26.2], [-6.6, 18.4], [-2.6, 17.9], [3.6, 20.6], [5.4, 23.8], [3.3, 27.9]]
const OTTO := {"at": [-6.9, 27.0], "look": [-10.4, 28.3]}

var fair: Fairground
var guests := {}                 ## 이름: Guest
var beat := 0.5                  ## 한 박자(초)
var joined := false              ## 플레이어가 춤추고 있다
var did := {}                    ## 플레이어가 한 일: dance, wish, throw, toast, eat

var _music := AudioStreamPlayer3D.new()
var _score: Dictionary
var _player: Node3D
var by_hand := false             ## 시험할 때는 소리 없이 시각만 흐르게 한다

var _dancing := false
var _clock := 0.0                # 춤곡이 시작된 뒤 흐른 시간
var _rest := 8.0
var _ring: Array[Guest] = []     # 지금 손을 잡고 도는 사람들
var _turn := 0.0                 # 원이 돈 각도
var _call := 0.0                 # 사람을 부를 때까지
var _ended := false
var _floating := false
var _sips := {}
var _toast_in := 14.0
var _talk_in := 10.0
var _told := []
var _shades := MultiMeshInstance3D.new()
var _dance: DanceGame
var _spot: Spot
var _seat: Seat
var _lanterns: SkyLanterns
var _wish: Spot
var _asking := false
var _visited := false


func _ready() -> void:
	name = "Feast"
	process_priority = -5            # 몸이 움직이기 전에 손과 발의 자리를 정해 둔다
	add_to_group("feast")
	_player = get_tree().get_first_node_in_group("player")
	_score = load("res://events/dance.json").data
	beat = _score.beat
	_music.stream = load(MUSIC)
	_music.unit_size = 7.0
	_music.max_distance = 60.0
	_music.volume_db = -3.0
	_music.position = Guest.spot(Fairground.plan().stage.at[1]) + Vector3.UP * 1.3
	add_child(_music)
	SquareRoute.festive(true)
	var fire := centre()
	_spot = Spot.new(fire + Vector3.UP * 1.2, 5.0, _dance_label)
	_spot.used.connect(_join)
	add_child(_spot)
	_seat = Seat.new()               # 상 끝에 늘 비워 두는 자리
	add_child(_seat)
	_seat.move(Vector3(-2.1, 0.0, 22.75), Vector3(0.55, -0.05, 0.4))
	_lanterns = SkyLanterns.new()
	add_child(_lanterns)
	_wish = Spot.new(Vector3(-1.7, 1.1, 19.0), 2.6, func() -> String: return "" if not _floating or did.has("wish") or _asking else "하늘등 띄우기")
	_wish.used.connect(_ask_wish)
	add_child(_wish)
	add_child(ThrowGame.new())
	_add_shades()
	Happenings.slept.connect(func() -> void:
		if Happenings.is_on("feast"):
			close(_how()))
	if Happenings.is_on("feast"):    # 축제 가운데 저장한 것을 불러왔다
		did = Happenings.notes.duplicate()
		_open(true)


static func centre() -> Vector3:
	var fire: Array = Fairground.plan().fire
	return Vector3(fire[0], 0.0, fire[2])


func is_open() -> bool:
	return Happenings.is_on("feast") and not _ended


func is_dancing() -> bool:
	return _dancing and not _ended


## 등불을 켜고 사람들을 부른다
func _open(at_once := false) -> void:
	Happenings.start()
	Happenings.notes = did.duplicate()
	fair.kindle(true, at_once)
	_call = 0.0 if at_once else 2.0
	Weather.hold("clear")
	if not at_once:
		get_tree().call_group("notice", "tell", "광장에 등불이 하나둘 켜진다. 축제가 시작되었다." if _is_near() else "광장 쪽에서 북소리가 들린다. 오늘은 등불 축제다.")
	_gather(at_once or not _is_near())


func _is_near() -> bool:
	return Place.of(_player.global_position) == "street" and SquareRoute.has(_player.global_position)


func _process(delta: float) -> void:
	if _player == null or fair == null or _ended:
		return
	if not Happenings.is_on("feast"):
		if Happenings.is_today("feast") and (Day.part == 0 and Day.through() > LIGHTS or Day.part == 1 or Day.part == 2 and Day.through() < FLOAT):
			_open()
		return
	if _is_near():
		_visited = true
	if Village.unpaid() > 0 and _is_near() or get_tree().get_nodes_in_group("talkers").any(func(talk: PersonTalk) -> bool: return guests.has(talk._who) and talk.owner.get_node("Errand").is_fleeing()):
		close("ruined")
		return
	if Day.part == 2 and Day.through() > CLOSE or Day.part == 3:
		close(_how())
		return
	if not _floating and Day.part == 2 and Day.through() > FLOAT:
		_float_lanterns()
	_call -= delta
	if _call <= 0.0:
		_call = 3.0
		_gather(false)
	_play(delta)
	_move_ring(delta)
	_dine(delta)
	_cast_shades()


## 무엇을 함께 했는가에 따라 마을이 달리 기억한다
func _how() -> String:
	return "shared" if did.size() >= 2 else "seen" if _visited else "missed"


# ---------------------------------------------------------------- 모이기
func _gather(at_once: bool) -> void:
	var calls := []
	for i in TABLE.size():
		calls.append([TABLE[i], "table"])
	for who: String in DANCE:
		calls.append([who, "dance"])
	for who: String in PLAY:
		calls.append([who, "play"])
	for who: String in RUN:
		calls.append([who, "run"])
	calls.append(["baker", "keep"])
	for one: Array in calls:
		var who: String = one[0]
		if guests.has(who):
			if guests[who].errand.guest == guests[who]:
				continue
			guests.erase(who)        # 다쳤거나 달아났다
		var talk: PersonTalk = get_tree().get_first_node_in_group(who)
		if talk == null or not Village.is_alive(who):
			continue
		var errand: PersonErrand = talk.owner.get_node("Errand")
		if not errand.can_come():
			continue
		var guest := Guest.new(who, one[1], _place_for(who, one[1]))
		var goal := Guest.spot(guest.place.at)
		var sudden: bool = at_once or errand._is_unseen(goal) and (not talk.owner.visible or errand._is_unseen(talk.owner.global_position))
		if not sudden and (not talk.owner.visible or Place.is_indoors(talk.owner.global_position)):
			if Place.is_indoors(talk.owner.global_position) and Place.is_together(talk.owner.global_position, _player.global_position) or not errand._is_unseen(Guest.door(errand)):
				continue             # 보는 앞에서 사라지거나 나타나지 않는다
		guests[who] = guest
		guest.pace = 1.0 if one[1] != "run" else 1.8
		guest.call_in(errand, sudden)
		_equip(guest)


func _place_for(who: String, role: String) -> Dictionary:
	var plan := Fairground.plan()
	match role:
		"table":
			var seat: Dictionary = plan.seats[TABLE.find(who) + (0 if TABLE.find(who) < 5 else 5)]
			var out := (Vector2(seat.seat[0], seat.seat[1]) - Vector2(seat.look[0], seat.look[1])).normalized() * 0.52
			return {at = [seat.seat[0] + out.x, seat.seat[1] + out.y], look = seat.look, seat = seat.seat, sit = 0.45, table = plan.table, mug = seat.mug, reach = 0.42, do = ["nod"]}
		"dance":
			var at := _slot(DANCE.find(who), DANCE.size() + 1, 0.0)
			return {at = [at.x, at.z], look = [centre().x, centre().z]}
		"play":
			var stool: Array = plan.stage.at[[1, 0, 2][PLAY.find(who)]]
			return {at = [stool[0], stool[1] + 0.30], look = [stool[0] + 1.6, stool[1] + 6.0], seat = stool, sit = 0.43, tune = who == "isolde"}
		"run":
			var from: Array = TRAIL[RUN.find(who) * 2]
			return {at = from, look = [0.0, 19.0]}
	return OTTO


func _equip(guest: Guest) -> void:
	guest.errand._talk.spirits = "joy"
	match guest.role:
		"run":
			for i in TRAIL.size():
				guest.trail.append(TRAIL[(i + RUN.find(guest.who) * 2) % TRAIL.size()])
		"play":
			if guest.who == "isolde":
				return
			var tune := Fiddler.new()
			guest.body.owner.add_child(tune)
			tune.setup(guest, "flute" if guest.who == "kaspar" else "drum", self)
			guest.tool = tune


# ---------------------------------------------------------------- 음악과 춤
## 지금 몇 박째인가. 북이 먼저 치는 동안은 0이다
func beats() -> float:
	return maxf(_clock - float(_score.lead), 0.0) / beat if is_dancing() else 0.0


## 소리의 시각을 따라가되 장면마다 고르게 흐르게 한다
func _keep_time(delta: float) -> void:
	_clock += delta
	var heard := _music.get_playback_position() + AudioServer.get_time_since_last_mix()
	if not by_hand and absf(heard - _clock) > 0.12:
		_clock = heard
	if _clock > float(_score.lead) + float(_score.count) * beat:
		_stop_dance()


func _play(delta: float) -> void:
	if _dancing:
		_keep_time(delta)
		return
	if _floating:
		return
	_rest -= delta
	if _rest > 0.0 or not guests.has("isolde") or not guests.isolde.here:
		return
	_ring.assign(_dancers())
	if _ring.size() < 4:
		_rest = 3.0
		return
	_music.play()
	_dancing = true
	_clock = 0.0
	for guest in _ring:
		guest.busy = true
		guest.body.walk.led = true
	_turn = 0.0


func _dancers() -> Array:
	return DANCE.filter(func(who: String) -> bool: return guests.has(who) and guests[who].here and guests[who].is_free()).map(func(who: String) -> Guest: return guests[who])


func _stop_dance() -> void:
	_dancing = false
	_rest = RESTS
	for guest in _ring:
		guest.let_go()
	if joined:
		_leave_dance(true)
	for guest: Guest in guests.values():
		if guest.role in ["table", "dance", "keep"] and guest.is_free() and randf() < 0.7:
			guest.body.act("clap") if guest.role != "table" else guest.body.listen("joy", 4.0)
	_ring.clear()


## 원에서 i번째 자리. closer는 불가로 다가선 거리
func _slot(i: int, count: int, closer: float) -> Vector3:
	var reach := EDGE / (2.0 * sin(PI / count)) - closer
	var angle := _turn + TAU * i / count
	return centre() + Vector3(cos(angle), 0, sin(angle)) * reach


## 박자마다 원이 어떻게 움직이는가: [도는 빠르기(m/s), 불가로 다가선 거리, 손을 든 정도]
func _figure(at: float) -> Array:
	var part := fmod(at, PAIR)
	var way := 1.0 if int(at / PAIR) % 2 == 0 else -1.0
	if part < 16.0:
		return [0.92 * way * smoothstep(0.0, 1.0, part) * smoothstep(16.0, 14.6, part), 0.0, 0.0]
	var push := fmod(part - 16.0, 8.0)
	var closer := smoothstep(0.0, 3.4, push) * smoothstep(8.0, 4.4, push)
	return [0.0, closer * 0.62, closer]


func _move_ring(delta: float) -> void:
	if not _dancing:
		return
	for guest in _ring.duplicate():
		if guest.errand.guest != guest or guest.errand._talk.harm.is_out():      # 달아났거나 쓰러졌다
			guest.let_go()
			_ring.erase(guest)
	var count := _ring.size() + int(joined)
	if count < 3:
		_music.stop()
		_stop_dance()
		return
	var now := _figure(beats())
	var before := _figure(maxf(beats() - 0.1, 0.0))
	var reach := EDGE / (2.0 * sin(PI / count))
	_turn += now[0] / reach * delta
	var inward: float = (now[1] - before[1]) / (0.1 * beat)
	var spots: Array[Vector3] = []
	for i in count:
		spots.append(_slot(i, count, now[1]))
	var bounce := absf(sin(PI * beats()))
	for i in _ring.size():
		var guest := _ring[i]
		var walk := guest.body.walk
		var at := spots[i]
		var into := (centre() - at).normalized()
		var along := Vector3(into.z, 0, -into.x) * signf(now[0]) if now[0] != 0.0 else into
		var faces := into.slerp(along, 0.42 * minf(absf(now[0]), 1.0)).normalized()
		var yaw := lerp_angle(walk.heading(), atan2(faces.x, faces.z), 1.0 - exp(-5.0 * delta))
		var here: Vector3 = guest.body.owner.global_position
		at = here.lerp(at, 1.0 - exp(-9.0 * delta))
		at.y = walk._ground(at)
		var went := at - here        # 발은 몸이 실제로 가는 쪽으로 딛는다
		went.y = 0.0
		if went.length() > 0.002:
			walk.side_way = went.normalized()
		walk.lead(at, yaw, absf(now[0]) if now[0] != 0.0 else absf(inward))
		walk.low = 0.030 * (1.0 - bounce)
		guest.body.feel = "joy"
	for i in _ring.size():
		_join_hands(_ring[i], spots[i], spots[(i + 1) % count], spots[posmod(i - 1, count)], now[2], bounce)
	if joined:
		_dance.stand(spots[count - 1], centre(), now, beats(), delta)


## 양옆 사람과 손을 맞잡는다. 불가로 모일 때는 손을 높이 든다
func _join_hands(guest: Guest, mine: Vector3, left: Vector3, right: Vector3, lift: float, bounce: float) -> void:
	var into := guest.body.skeleton.global_transform.affine_inverse()
	var tall := guest.body.height() / 1.7
	for side: String in ["left", "right"]:
		var other := left if side == "left" else right
		var middle := mine.lerp(other, 0.485)
		middle.y = guest.body.owner.global_position.y + lerpf(0.98 + bounce * 0.05, 1.66, lift) * lerpf(1.0, tall, 0.5)
		guest.body.grasp[side] = {at = into * middle, much = 1.0, fist = 0.55}


func _dance_label() -> String:
	if not is_dancing() or joined or _ring.is_empty() or _player.held_load() != null or _seat.is_taken():
		return ""
	return "함께 춤추기"


func _join() -> void:
	joined = true
	_dance = DanceGame.new()
	add_child(_dance)
	_dance.begin(self)
	_dance.left.connect(_leave_dance.bind(false))


## 춤에서 물러난다. whole이면 곡이 끝날 때까지 춘 것이다
func _leave_dance(whole: bool) -> void:
	if not joined:
		return
	joined = false
	var good: float = _dance.finish()
	_dance = null
	if whole and good >= 0.55 or did.has("dance"):
		note("dance")
		if whole:
			for guest in _ring:
				Bonds.shift(guest.who, 0.7)
			get_tree().call_group("notice", "tell", "곡이 끝나자 모두가 손뼉을 치며 웃는다.")
	elif whole:
		note("dance")
		get_tree().call_group("notice", "tell", "발은 엉켰지만 아무도 탓하지 않는다. 손을 잡고 돌았으니 그만이다.")


func note(deed: String) -> void:
	did[deed] = true
	Happenings.notes = did.duplicate()


## 박자를 잘 맞추면 둘레의 사람들이 웃고 소리친다
func cheer_on() -> void:
	for guest in _ring:
		guest.body.listen("laugh", 2.5)
	if randf() < 0.3 and not _ring.is_empty():
		_ring.pick_random().errand._talk.murmur("tav_laugh_0")


# ---------------------------------------------------------------- 잔칫상
func _diners() -> Array:
	return guests.values().filter(func(guest: Guest) -> bool: return guest.role == "table" and guest.is_free() and (guest.errand as ResidentErrand).is_seated() and guest.errand.mug != null)


func _dine(delta: float) -> void:
	if not _is_near():
		return
	var all := _diners()
	for guest: Guest in all:
		_sips[guest.who] = _sips.get(guest.who, randf_range(3.0, 18.0)) - delta
		if _sips[guest.who] <= 0.0 and not guest.errand.mug.is_busy() and not guest.body.is_talking() and not guest.body.is_acting():
			_sips[guest.who] = randf_range(14.0, 34.0)
			guest.errand.mug.drink()
	_toast_in -= delta
	if _toast_in <= 0.0 and all.size() > 2:
		_toast_in = randf_range(45.0, 80.0)
		_toast(all)
	_talk_in -= delta
	if _talk_in <= 0.0 and all.size() > 2:
		_talk_in = randf_range(7.0, 14.0)
		_chat(all)


func _toast(all: Array) -> void:
	var first: Guest = all.pick_random()
	var table := all.filter(func(guest: Guest) -> bool: return absf(guest.place.look[1] - first.place.look[1]) < 0.5)
	first.errand._talk.murmur("tav_cheer_0", true)
	for guest: Guest in table:
		guest.errand.mug.toast(randf_range(0.4, 0.75))
		guest.body.listen("laugh", 5.0)
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	for i in 3:
		_knock("res://inn/sounds/toast_%d.ogg" % randi_range(1, 3), Guest.spot(first.place.look) + Vector3.UP * 1.1)
		await get_tree().create_timer(randf_range(0.04, 0.12)).timeout


func _knock(sound: String, at: Vector3) -> void:
	var one := AudioStreamPlayer3D.new()
	one.stream = load(sound)
	one.position = at
	one.unit_size = 2.0
	one.max_distance = 16.0
	one.pitch_scale = randf_range(0.93, 1.07)
	one.finished.connect(one.queue_free)
	add_child(one)
	one.play()


## 주점에서 하던 이야기를 잔칫상에서도 한다
func _chat(all: Array) -> void:
	if not _player_hears(all[0]):
		return
	for i in Tavern.TALKS.size():
		if i in _told:
			continue
		var script := []
		for line: Array in Tavern.TALKS[i]:
			for guest: Guest in all:
				if guest.who == line[0]:
					script.append([guest.errand._talk, line[1]])
		if script.size() < Tavern.TALKS[i].size():
			continue
		_told.append(i)
		_talk_in = randf_range(16.0, 28.0)
		script[0][0].converse(script[1][0], script)
		return
	var funny: Guest = all.pick_random()
	funny.errand._talk.murmur("tav_laugh_0")


func _player_hears(guest: Guest) -> bool:
	return guest.errand._talk._is_floor_free() and guest.body.owner.global_position.distance_to(_player.global_position) < 11.0


# ---------------------------------------------------------------- 하늘등
func _float_lanterns() -> void:
	_floating = true
	if _dancing:
		_music.stop()
		_stop_dance()
	_lanterns.begin(self)
	get_tree().call_group("notice", "tell", "하늘등을 띄울 때가 되었다. 사람들이 저마다 소원을 빈다.")
	var elder: Guest = guests.get("berta")
	if elder != null and elder.is_free():
		elder.errand._talk.murmur("ev_feast_float_0", true)


const WISHES := [["home", "원래 살던 곳으로 돌아가게 해 주세요."], ["stay", "여기서 오래오래 살게 해 주세요."], ["gone", "먼저 떠난 이들이 편안하기를."]]


func _ask_wish() -> void:
	_asking = true
	_wish.visible = false
	var ask := Ask.put(self, "종이 등에 불을 붙였다. 무엇을 빌까?", WISHES.map(func(one: Array) -> String: return one[1]))
	var pick: int = await ask.chosen
	_asking = false
	Happenings.wish = WISHES[pick][0]
	note("wish")
	var from: Vector3 = _player.eye_position()
	var ahead: Vector3 = -_player.camera().global_basis.z
	ahead.y = 0.0
	_lanterns.release(from + ahead.normalized() * 0.85 + Vector3.DOWN * 0.35, true)
	get_tree().call_group("notice", "tell", "등이 손을 떠나 천천히 떠오른다.")


# ---------------------------------------------------------------- 발밑의 그림자
## 불을 등진 쪽으로 드리운 그림자. 실제 그림자는 너무 무거워 부드러운 얼룩으로 대신한다
func _add_shades() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	many.mesh = quad
	many.instance_count = 16
	many.visible_instance_count = 0
	_shades.multimesh = many
	var ink := ShaderMaterial.new()
	ink.shader = load("res://events/shaders/shade.gdshader")
	_shades.material_override = ink
	_shades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shades.custom_aabb = AABB(centre() - Vector3(8, 1, 8), Vector3(16, 3, 16))
	add_child(_shades)


func _cast_shades() -> void:
	var fire := centre()
	var n := 0
	if fair.lit > 0.05:
		for guest: Guest in guests.values():
			var at: Vector3 = guest.body.owner.global_position
			var out := Vector3(at.x - fire.x, 0, at.z - fire.z)
			var away := out.length()
			if away > 5.0 or away < 0.6 or n >= 16:
				continue
			out /= away
			var long := 1.5 + away * 0.55
			var side := Vector3(out.z, 0, -out.x)
			_shades.multimesh.set_instance_transform(n, Transform3D(Basis(side * 0.62, Vector3.UP, out * long), Vector3(at.x, at.y + 0.014, at.z) + out * (long * 0.5 - 0.12)))
			n += 1
	_shades.multimesh.visible_instance_count = n


# ---------------------------------------------------------------- 끝
## 등불을 끄고 헤어진다. how는 어떻게 끝났는가
func close(how: String) -> void:
	if _ended:
		return
	_ended = true
	_dancing = false
	_music.stop()
	for guest in _ring:
		guest.let_go()
	_ring.clear()
	if joined:
		_leave_dance(false)
	_seat.visible = false
	_shades.visible = false
	fair.kindle(false)
	Weather.hold("")
	var names := guests.keys()
	for who: String in names:
		var guest: Guest = guests[who]
		if guest.errand.guest == guest:
			guest.errand.dismiss()
			guest.errand.go_back()
	guests.clear()
	SquareRoute.festive(false)
	Happenings.finish(how, {wish = Happenings.wish if did.has("wish") else "", did = did.keys()})
	if how == "shared":
		for who: String in names:
			Bonds.shift(who, 0.5)
	if how != "ruined" and _is_near():
		get_tree().call_group("notice", "tell", "등불이 꺼지고 사람들이 집으로 돌아간다. 광장에 재 냄새가 남았다.")


func _exit_tree() -> void:
	SquareRoute.festive(false)
	for guest: Guest in guests.values():
		if is_instance_valid(guest.errand) and guest.errand.guest == guest:
			guest.errand.dismiss()
	if Weather.held == "clear":
		Weather.hold("")
