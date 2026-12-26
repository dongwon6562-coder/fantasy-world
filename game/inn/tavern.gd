class_name Tavern
extends Node3D
## 여관의 저녁. 탁자에 둘러앉은 손님들이 떠들고, 웃고, 잔을 들고, 이졸데의 류트에 맞춰 노래한다.
## 플레이어는 그 사이에 앉아 건배하고 손뼉을 친다. 안이 보일 때만 돈다. 좌표는 여관 건물에서 본 자리다.

const TABLE := Vector3(-1.62, 0.74, -6.95)       ## 긴 탁자
const STOOL := Vector3(-0.90, 0.0, -7.05)        ## 늘 비워 두는 자리. 플레이어가 앉는다
const STOOL_VIEW := Vector3(-0.96, -0.10, 0.26)
const SONG := "res://people/sounds/lute_2.ogg"
const EARS := 9.0
const PRICE := 1                 ## 맥주 한 잔
const CLAPS := 8                 ## 이만큼 손뼉을 치면 이졸데가 알아준다
const TREAT := 1.5               ## 한 잔 산 사람에게 드는 정

## 탁자에서 오가는 이야기. 나오는 사람이 모두 와 있을 때만 하고, 하루에 한 번씩만 한다. 줄마다 [말하는 사람, 대사]
const TALKS := [
	[["samir", "tav_a_0"], ["gunter", "tav_a_0"], ["linet", "tav_a_0"], ["gunter", "tav_laugh_0"]],
	[["linet", "tav_b_0"], ["konrad", "tav_a_0"], ["samir", "tav_b_0"], ["linet", "tav_laugh_0"]],
	[["gunter", "tav_b_0"], ["linet", "tav_c_0"], ["gunter", "tav_c_0"], ["samir", "tav_laugh_0"]],
	[["luka", "tav_a_0"], ["bea", "tav_a_0"], ["luka", "tav_b_0"], ["bea", "tav_laugh_0"]],
	[["helga", "tav_a_0"], ["finn", "tav_a_0"], ["hagen", "tav_a_0"], ["helga", "tav_laugh_0"]],
	[["hagen", "tav_b_0"], ["konrad", "tav_b_0"], ["helga", "tav_b_0"], ["hagen", "tav_laugh_0"]],
	[["finn", "tav_b_0"], ["hagen", "tav_c_0"], ["finn", "tav_c_0"], ["helga", "tav_laugh_0"]],
	[["bea", "tav_b_0"], ["konrad", "tav_c_0"], ["bea", "tav_c_0"], ["konrad", "tav_laugh_0"]],
]

var inn: Inn
var treated := -1                ## 모두에게 한 잔 산 날
var cheers := 0                  ## 오늘 함께 건배한 횟수

var _player: Node3D
var _guests: Array[ResidentErrand] = []
var _look_in := 0.0
var _talk_wait := 6.0
var _toast_wait := 35.0
var _sips := {}                  # 이름: 다음에 마실 때까지
var _told := []                  # 오늘 한 이야기의 번호
var _day := -1
var _lute: Lute
var _called := false             # 다 같이 부르자고 이미 말했다
var _solo := AudioStreamPlayer3D.new()
var _all := AudioStreamPlayer3D.new()
var _words: Dictionary
var _joined := false             # 둘째 번이 시작되어 모두 따라 부른다
var _claps := 0
var _clap := AudioStreamPlayer.new()
var _act: Button
var _seat := Seat.new()
var _welcomed := -1
var _raising := false


func _ready() -> void:
	add_to_group("tavern")
	inn = get_parent()
	_words = load("res://people/sounds/song.json").data
	for sound: AudioStreamPlayer3D in [_solo, _all]:
		sound.unit_size = 4.0
		sound.max_distance = 30.0
		add_child(sound)
	_solo.stream = load("res://people/sounds/song_solo.ogg")
	_all.stream = load("res://people/sounds/song_all.ogg")
	_solo.volume_db = -5.0
	_all.volume_db = -4.0
	_all.position = TABLE + Vector3.UP * 0.4
	_clap.stream = load("res://inn/sounds/clap.ogg")
	_clap.volume_db = -7.0
	add_child(_clap)
	_seat.position = STOOL
	add_child(_seat)
	_seat.view = (Place.INN.basis * STOOL_VIEW).normalized()
	var layer := CanvasLayer.new()
	layer.layer = 9
	_act = UiStyle.button("건배하기")
	UiStyle.place_action(_act, 2)
	_act.visible = false
	_act.pressed.connect(_on_act)
	layer.add_child(_act)
	add_child(layer)
	Memory.keep(self, "tavern")


func remember() -> Dictionary:
	return {treated = treated, day = _day, told = _told, welcomed = _welcomed}


func recall(kept: Dictionary) -> void:
	treated = int(kept.get("treated", -1))
	_day = int(kept.get("day", -1))
	_told = kept.get("told", []).map(func(i: float) -> int: return int(i))
	_welcomed = int(kept.get("welcomed", -1))


## 지금 앉아 있는 손님들
func guests() -> Array[ResidentErrand]:
	return _guests


func is_open() -> bool:
	return _guests.size() >= 3


func is_singing() -> bool:
	return _all.playing


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.4
		_count()
	_sing()
	_show_act()
	if not inn.is_hall_seen() or _guests.is_empty():
		return
	if _day != Day.count:
		_day = Day.count
		_told.clear()
		cheers = 0
	_welcome()
	for errand in _guests:
		_sip(errand, delta)
	if is_singing():
		return
	_talk_wait -= delta
	if _talk_wait <= 0.0:
		_talk_wait = randf_range(3.0, 6.0)
		_start_talk()
	_toast_wait -= delta
	if _toast_wait <= 0.0:
		_toast_wait = randf_range(70.0, 120.0)
		if _at_long().size() >= 3 and not _is_noisy():
			toast(_at_long().pick_random())


func _count() -> void:
	_guests.clear()
	_lute = null
	if not inn.is_hall_seen():
		return
	for errand: Node in get_tree().get_nodes_in_group("errands"):
		if errand is ResidentErrand and errand.is_at_inn() and errand.is_seated() and not errand._talk.harm.is_out():
			_guests.append(errand)
			if errand.lute != null:
				_lute = errand.lute
	var glad := "joy" if is_open() and not _is_uneasy() else ""
	for errand in _guests:
		errand._talk.spirits = glad if randf() < 0.05 else "" if randf() < 0.05 else errand._talk.spirits


## 늑대가 우는 밤에는 떠들지 않는다
func _is_uneasy() -> bool:
	return get_tree().get_first_node_in_group("wolf").is_here()


func _at_long() -> Array[ResidentErrand]:
	return _guests.filter(func(errand: ResidentErrand) -> bool: return errand.mug != null and Place.in_inn(errand.mug.rest).distance_to(TABLE) < 1.4)


## 누가 말하고 있거나 플레이어와 이야기하는 중인가
func _is_noisy() -> bool:
	return _guests.any(func(errand: ResidentErrand) -> bool: return errand._talk.partner != null or errand._talk.is_busy()) or not _guests[0]._talk._is_floor_free()


func _errand_of(who: String) -> ResidentErrand:
	for errand in _guests:
		if errand.owner.who == who:
			return errand
	return null


## 오늘 아직 안 한 이야기 가운데 할 사람이 다 와 있는 것을 꺼낸다
func _start_talk() -> void:
	if _is_noisy() or _is_uneasy():
		return
	for i in TALKS.size():
		if i in _told:
			continue
		var script := []
		for line: Array in TALKS[i]:
			var errand := _errand_of(line[0])
			if errand == null:
				break
			script.append([errand._talk, line[1]])
		if script.size() < TALKS[i].size():
			continue
		_told.append(i)
		_talk_wait = randf_range(16.0, 30.0)
		script[0][0].converse(script[1][0], script)
		return


## 곁에서 누가 말했다. 같은 탁자의 사람들도 듣고, 우스우면 따라 웃는다
func heard(speaker: PersonTalk, feel: String) -> void:
	if speaker.partner == null or not Place.is_indoors(speaker.owner.global_position):
		return
	for errand in _guests:
		if errand._talk in speaker.circle or errand.owner.global_position.distance_to(speaker.owner.global_position) > 2.2:
			continue
		errand._body.listen(feel, 4.0)
		if feel == "laugh" and randf() < 0.6:
			_laugh_soon(errand)


func _laugh_soon(errand: ResidentErrand) -> void:
	await get_tree().create_timer(randf_range(0.25, 0.9)).timeout
	if is_instance_valid(errand) and errand.is_seated():
		errand._talk.murmur("tav_laugh_0")


func _sip(errand: ResidentErrand, delta: float) -> void:
	if errand.mug == null:
		return
	var who: String = errand.owner.who
	_sips[who] = _sips.get(who, randf_range(3.0, 16.0)) - delta
	if _sips[who] > 0.0 or errand.mug.is_busy() or errand._talk.is_busy() or errand._body.is_talking() or errand._body.is_acting():
		return
	_sips[who] = randf_range(14.0, 34.0)
	errand.mug.drink()


# ---------------------------------------------------------------- 건배
## who가 외치면 둘레의 모두가 잔을 든다
func toast(first: ResidentErrand, line := "tav_cheer_0", near := true) -> void:
	var table: Array[ResidentErrand] = _at_long() if near else _guests
	if table.is_empty() or _raising:
		return
	_raising = true
	_toast_wait = maxf(_toast_wait, 60.0)
	if first != null:
		first._talk.murmur(line, true)
	await get_tree().create_timer(0.5).timeout
	for errand in table:
		if is_instance_valid(errand) and errand.mug != null and not errand._talk._in_talk:
			errand.mug.toast(randf_range(0.0, 0.25))
			errand._body.listen("laugh", 5.0)
	await get_tree().create_timer(2.0).timeout
	_raising = false
	for i in 3:
		_knock("res://inn/sounds/toast_%d.ogg" % randi_range(1, 3), TABLE + Vector3(0, 0.45, 0.2 * i))
		await get_tree().create_timer(randf_range(0.04, 0.12)).timeout
	for errand in table:
		if is_instance_valid(errand) and errand != first and randf() < 0.45:
			errand._talk.murmur("tav_cheer_0")
			await get_tree().create_timer(randf_range(0.1, 0.4)).timeout


func _knock(sound: String, at: Vector3) -> void:
	var one := AudioStreamPlayer3D.new()
	one.stream = load(sound)
	one.position = at
	one.unit_size = 2.0
	one.max_distance = 14.0
	one.pitch_scale = randf_range(0.93, 1.07)
	one.finished.connect(one.queue_free)
	add_child(one)
	one.play()


# ---------------------------------------------------------------- 노래
## 이졸데가 춤곡을 타려 한다. 손님이 넉넉하면 다 같이 부르자고 먼저 말한다. 참이면 조금 기다렸다 탄다
func call_song(errand: ResidentErrand) -> bool:
	if _called or not is_open() or _is_uneasy():
		return false
	_called = true
	errand._talk.murmur("tav_call_0", true)
	return true


## 류트가 춤곡을 타기 시작했다
func start_song(errand: ResidentErrand) -> void:
	_called = false
	if not is_open():
		return
	_joined = false
	_claps = 0
	_solo.global_position = errand._body.chest() + Vector3.UP * 0.3
	_solo.play()
	_all.play()
	errand._body.sing(_words)


func _sing() -> void:
	if not _all.playing:
		return
	if _lute == null or not _lute.is_singing_along():
		var paused := _lute != null and _lute.is_paused()
		_solo.stream_paused = paused
		_all.stream_paused = paused
		if not paused:
			_end_song(false)
		return
	_solo.stream_paused = false
	_all.stream_paused = false
	var turn: float = _words.turn
	var at := _all.get_playback_position()
	if not _joined and at > turn - 0.7:
		_joined = true
		for errand in _guests:
			if errand.mug != null and not errand._talk.is_busy():
				errand._talk.spirits = "joy"
				errand.mug.sing(randf_range(0.0, 0.08))
				errand._body.sing(_words, at)
	if at > turn * 2.0:
		_end_song(true)


func _end_song(whole: bool) -> void:
	_solo.stop()
	_all.stop()
	for errand in _guests:
		errand._body.song_at = -1.0
		if errand.mug != null:
			errand.mug.let_go()
			if whole:
				errand._body.listen("laugh", 5.0)
				if randf() < 0.5:
					_laugh_soon(errand)
	if whole and _claps >= CLAPS:
		var bard := _errand_of("isolde")
		if bard != null:
			Bonds.add("isolde", "gift")
			await get_tree().create_timer(1.6).timeout
			if is_instance_valid(bard):
				bard._talk.murmur("tav_after_0", true)


# ---------------------------------------------------------------- 플레이어
func _show_act() -> void:
	var here := inn.is_hall_seen() and Place.of(_player.global_position) == "hall" and not _guests.is_empty() and not Spot.hushed
	var busy := not here or _guests.any(func(errand: ResidentErrand) -> bool: return errand._talk.is_choosing())
	if not busy and is_singing():
		_act.text = "손뼉 치기"
		_act.visible = true
	else:
		_act.text = "건배하기"
		_act.visible = not busy and not _raising and _player.held_food() is Ale and _seat.is_taken() and _at_long().size() > 0


func _on_act() -> void:
	if is_singing():
		_claps += 1
		_clap.pitch_scale = randf_range(0.93, 1.08)
		_clap.play()
		return
	cheers += 1
	get_tree().call_group("notebook", "learn", "tavern")
	_player.raise_cup()
	toast(_at_long().pick_random())
	if cheers == 1:
		for errand in _at_long():
			Bonds.shift(errand.owner.who, 0.5)


## 빈자리에 앉으면 누가 반긴다
func _welcome() -> void:
	if _welcomed == Day.count or not _seat.is_taken() or _is_noisy():
		return
	var hosts := _at_long().filter(func(errand: ResidentErrand) -> bool: return errand._talk._mouths.has("tav_join_0"))
	if hosts.is_empty():
		return
	_welcomed = Day.count
	hosts.pick_random()._talk.murmur("tav_join_0", true)


## 모두에게 한 잔씩 돌리는 값
func round_price() -> int:
	return _guests.size() * PRICE


## 플레이어가 모두에게 한 잔 샀다
func treat() -> void:
	treated = Day.count
	for errand in _guests:
		Bonds.shift(errand.owner.who, TREAT)
	await get_tree().create_timer(0.6).timeout
	toast(null, "", false)
	await get_tree().create_timer(5.5).timeout
	for errand in _guests.duplicate():
		if is_instance_valid(errand) and randf() < 0.6 and errand._talk._mouths.has("tav_treat_0"):
			errand._talk.murmur("tav_treat_0", true)
			await get_tree().create_timer(2.6).timeout
