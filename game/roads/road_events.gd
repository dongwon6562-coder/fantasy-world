class_name RoadEvents
extends Node3D
## 길에서 갑자기 벌어지는 일 다섯: 바퀴가 빠진 수레(cart), 고블린에게 둘러싸인 나그네(ambush), 산적의 통행세(toll), 길가에 쓰러진 사람(wounded, 가끔 산적의 함정), 떨어진 돈주머니(purse).
## 몇 분에 한 번, 걷는 앞쪽 길에 생긴다. 지나쳐도 되고, 멀어지면 저절로 끝난다. 싸우는 일은 길드에 이름을 올리고 칼을 찬 다음부터 생긴다.

const KINDS := ["cart", "wounded", "purse", "ambush", "toll"]
const FIRST := 70.0
const PAUSE := [170.0, 300.0]    ## 다음 일까지(초). 길 위에 있는 동안만 센다
const BEFORE := [62.0, 92.0]     ## 이만큼 앞의 길에 생긴다
const LEFT := 150.0              ## 이보다 멀어지면 끝난다
const TOLL := 5
const PURSE := 14
const TRAP := 0.4                ## 쓰러진 사람이 함정일 때가 있는 정도
const NEEDS := {"cart": ["city13", "city22"], "wounded": ["city14", "city28", "city20"], "purse": ["city19", "city23"], "ambush": ["city26", "city29"]}      ## 그 일의 말이 있는 모습. 오늘 하나도 없으면 그 일은 생기지 않는다
const TRAPPER := "city20"
const LIFTS := 2.8

static var fighting := false

var kind := ""                   ## 지금 벌어진 일
var stage := ""
var wait := FIRST                ## 다음 일까지
var purse := 0                   ## 주워서 아직 돌려주지 않은 돈

var _folk: RoadFolk
var _at := Vector2.ZERO
var _one: Crowd.Walker           # 그 일을 겪는 사람
var _band: Lairs.Band
var _cart: RoadCart
var _thing: Node3D               # 길에 떨어진 것: 주머니나 바퀴
var _spot: Spot
var _ask: Ask
var _loading: Ahead
var _time := 0.0
var _cried := 0.0
var _trap := false
var _ui: CanvasLayer
var _last := ""


static func is_fighting() -> bool:
	return fighting


func _ready() -> void:
	_folk = get_parent()
	fighting = false
	_spot = Spot.new(Vector3.ZERO, 2.4, _label)
	_spot.top_level = true
	_spot.used.connect(_use)
	add_child(_spot)


func is_on() -> bool:
	return kind != ""


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _on(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, _folk.ways.ground(at) + up, at.y)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


# ---------------------------------------------------------------- 고르고 벌이기
func _can(what: String) -> bool:
	if what == _last:
		return false
	match what:
		"cart": return Day.night < 0.5 and _folk.carts.is_empty()
		"purse": return Day.night < 0.5 and purse == 0
		"wounded": return true
		_: return Requests.joined and Gear.worn.get("sword", "") != ""


## 그 자리에서 싸움이나 일이 벌어져도 되는가. 마을과 쉼터, 이미 무언가 있는 자리는 피한다
func _is_empty(at: Vector2) -> bool:
	for one: Array in Wilds.SPOTS:
		if at.distance_to(one[1]) < one[2] + 22.0:
			return false
	for site: String in Lairs.SITES:
		if not Lairs.SITES[site].has("room") and _flat(Lairs.SITES[site].at).distance_to(at) < 60.0:
			return false
	return RoadCamps.name_at(_on(at)) == "" and absf(_folk.ways.ground(at) - Wilds.height(at.x, at.y)) < 0.25


func _process(delta: float) -> void:
	if not _folk.is_open_for_business() or _folk._player == null:
		return
	if kind == "":
		if _folk.is_outdoors() and not _folk.in_town and not _folk.hunting and not Village.locking and not Memory.risky:       # 다른 싸움이 벌어지는 동안에는 일이 생기지 않는다
			wait -= delta
			if wait < 0.0:
				wait = 6.0
				_try()
		return
	_time += delta
	var here := _folk.player_at()
	fighting = _band != null and _band.is_hunting()
	if _at.distance_to(here) > LEFT and not fighting or Indoors.now() != "":
		stop()
		return
	call("_mind_" + kind, delta, here)


func _try() -> void:
	var player := _folk._player
	var here := _folk.player_at()
	if _folk.line().nearest(here).away > 16.0:
		return
	var way := Vector2(player.velocity.x, player.velocity.z)
	if way.length() < 0.8:
		way = Vector2(-sin(player.rotation.y), -cos(player.rotation.y))
	way = way.normalized()
	var spots := _folk.line().ring(here, BEFORE[0], BEFORE[1]).filter(func(one: Array) -> bool:
		var at: Vector2 = _folk.line().lines[one[0]][one[1]]
		return (at - here).normalized().dot(way) > 0.35 and one[1] > 14 and one[1] < _folk.line().lines[one[0]].size() - 14 and _is_empty(at))
	var able := KINDS.filter(func(what: String) -> bool:
		return _can(what) and (not NEEDS.has(what) or NEEDS[what].any(_folk.has_look)))
	if spots.is_empty() or able.is_empty():
		return
	begin(able.pick_random(), spots.pick_random())


## 그 길의 그 점에서 일을 벌인다
func begin(what: String, spot: Array) -> void:
	stop()
	var line: PackedVector2Array = _folk.line().lines[spot[0]]
	if what == "cart" and spot[0] in RoadWays.NARROW:
		what = "wounded"
		if not NEEDS.wounded.any(_folk.has_look):
			return
	kind = what
	_last = what
	stage = "wait"
	_time = 0.0
	_cried = 0.0
	_at = line[spot[1]]
	var way := (line[spot[1] + 1] - line[spot[1] - 1]).normalized()
	if way.dot(_folk.player_at() - _at) < 0.0:       # way는 플레이어가 오는 쪽
		way = -way
	var side := Vector2(-way.y, way.x)
	match what:
		"cart":
			_folk.spawn(_folk.player_at(), "wain", [spot[0], spot[1], 1 if way.dot(line[spot[1] + 1] - line[spot[1]]) > 0.0 else -1])
			if _folk.carts.is_empty():
				stop()
				return
			_cart = _folk.carts[-1]
			_cart.held = "stuck"
			_cart.lean = 0.20
			_one = _cart.carter
			_one.doing = "event"
			_one.clear = true
			_one.at = _cart._back + Vector2(_cart.at - _cart._back).normalized().orthogonal() * -2.1
			_one.face = atan2(_folk.player_at().x - _one.at.x, _folk.player_at().y - _one.at.y)
			_one.high = _folk.ways.ground(_one.at)
			var wheel := _cart.wheels[0]
			wheel.reparent(self)
			_thing = wheel
			var out := (_cart.at - _cart._back).normalized()
			var lies := _cart._back + Vector2(out.y, -out.x) * 1.9 + out * 1.3
			wheel.global_transform = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2 - 0.08), _on(lies, 0.10))
			_spot.global_position = _on(_cart._back + Vector2(out.y, -out.x) * 1.35 + out * 1.0, 0.7)
		"wounded":
			_trap = _folk.has_look(TRAPPER) and Requests.joined and Gear.worn.get("sword", "") != "" and (randf() < TRAP or not (_folk.has_look("city14") or _folk.has_look("city28")))
			_one = _folk.stand([TRAPPER] if _trap else ["city14", "city28"], _at + side * 1.5, _at + way * 5.0)
			if not _lines_has("hurt"):
				_folk.forget(_one)
				_one = null
				kind = ""
				begin("purse", spot)
				return
			_one.fallen = true
			_one.bleed = 1e6
			_one.wounds = 0.0 if _trap else 0.6
			_spot.global_position = _on(_one.at, 0.4)
			if _trap:
				_load_band(["bandit1", "bandit2", "bandit3"])
		"purse":
			_thing = RoadProps.make("pouch", false, 60.0)
			add_child(_thing)
			_thing.global_position = _on(_at + side * 0.9)
			_thing.rotation.y = randf() * TAU
			_spot.global_position = _thing.global_position + Vector3(0, 0.15, 0)
			var i: int = spot[1] + (-1 if way.dot(line[spot[1] + 1] - line[spot[1]]) > 0.0 else 1) * 26
			var there := line[clampi(i, 0, line.size() - 1)]
			_one = _folk.stand(["city19", "city23"], there + side * 0.8, _at)
			_one.next = "talk"
			if not _lines_has("purse"):
				_folk.forget(_one)
				_one = null
		"ambush":
			_one = _folk.stand(["city26", "city29"], _at + side * 1.2, _at + way * 5.0)
			_one.fallen = true
			_one.bleed = 1e6
			_one.wounds = 0.3
			_load_band(["goblin"])
		"toll":
			_load_band(["bandit1", "bandit2", "bandit3"])


## 오늘의 모습 가운데 이 일의 말이 있는 사람이 나왔는가
func _lines_has(topic: String) -> bool:
	return _folk.life._lines_of(_one).has(topic)


func _load_band(who: Array) -> void:
	var files := PackedStringArray(Arms.MODELS)
	for one: String in who:
		files.append_array(PersonLook.needs(one))
	_loading = Ahead.new(files)


## 무리를 세운다. spots는 길 가운데에서 떨어진 자리
func _raise(who: Array, spots: Array, face: Vector2) -> void:
	_band = Lairs.Band.new()
	_band.total = who.size()
	add_child(_band)
	for i in who.size():
		var at: Vector2 = spots[i]
		var brute: Brute = Bandit.new(who[i]) if who[i] in Bandit.PEOPLE else Brute.new(who[i])
		if _at.x > 700.0:                # 마을에서 멀수록 단단하다
			brute.harden(1.3)
		brute.band = _band
		_band.add_child(brute)
		brute.gone.connect(func(_slain: bool) -> void: Requests.count_deed("hunt", "goblin" if who[i] == "goblin" else "bandit"))
		brute.setup({"bandit": "sword", "pike": "spear", "goblin": ["club", "cleaver", "club"][i % 3]}[who[i]], randf(), _on(at), atan2(face.x - at.x, face.y - at.y))
	_loading = null


# ---------------------------------------------------------------- 저마다의 일
## 다친 사람이나 마부가 가끔 소리쳐 부른다
func _call_for(topic: String, here: Vector2, reach := 17.0) -> void:
	_cried -= get_process_delta_time()
	if _cried < 0.0 and _one != null and _one.body != null and _one.at.distance_to(here) < reach and not _folk.life.is_saying(_one):
		_cried = randf_range(9.0, 14.0)
		_folk.life.say(_one, topic)


func _mind_cart(_delta: float, here: Vector2) -> void:
	if _one == null or _cart == null or not is_instance_valid(_cart):
		stop()
	elif stage == "wait":
		_one.face = atan2(here.x - _one.at.x, here.y - _one.at.y)
		_call_for("stuck", here)


func _mind_wounded(_delta: float, here: Vector2) -> void:
	if _one == null and stage != "trap":
		finish()
		return
	match stage:
		"wait":
			_call_for("hurt", here, 14.0)
			if not _one.fallen:           # 상처를 묶어 주었다(RoadLaw)
				stage = "thanks"
				_time = 0.0
				_one.wounds = 0.3
				Deeds.add("road_healed")
		"thanks":
			if _time > 2.4 and _one.chat <= 0.0 and _cried < 1e5:
				_cried = 1e6
				_folk.life.say(_one, "hurt_thanks")
				_reward(3)
			elif _time > 9.0:
				finish()
		"trap":
			if _time > 1.7 and _band == null and _loading != null and _loading.is_ready():
				var way := (here - _at).normalized()
				var side := Vector2(-way.y, way.x)
				_raise(["bandit", "pike"], [_at + side * 11.0 - way * 5.0, _at - side * 11.0 - way * 5.0], here)
				for one: Brute in _band.living():
					one.notice(false)
			if _band != null and _band.living().is_empty():
				finish()


func _mind_purse(_delta: float, here: Vector2) -> void:
	if _one == null:
		if purse > 0 and _time > 40.0:
			_keep_purse()
			finish()
		return
	_one.face = atan2(_at.x - _one.at.x, _at.y - _one.at.y) + sin(_time * 0.5) * 1.1
	_call_for("purse", here, 11.0)


func _mind_ambush(_delta: float, here: Vector2) -> void:
	if _band == null:
		if _loading != null and _loading.is_ready():
			var hard := 3 if Skill.rank() > 6 else 2
			var spots := []
			for i in hard:
				var angle := TAU * i / hard + 0.6
				spots.append(_one.at + Vector2(sin(angle), cos(angle)) * 1.9)
			_raise(["goblin", "goblin", "goblin"].slice(0, hard), spots, _one.at)
		return
	match stage:
		"wait":
			_call_for("ambush", here, 22.0)
			if _at.distance_to(here) < 8.0 and not _band.is_hunting() and not _band.living().is_empty():
				_band.living()[0].notice()
			if _band.living().is_empty():
				stage = "saved"
				_time = 0.0
				if _one != null and _one.bleed > 0.0:
					_folk.help_up(_one)
					_one.doing = "event"
					_one.wounds = 0.2
				else:
					finish()
		"saved":
			if _one == null:
				finish()
				return
			_one.face = atan2(here.x - _one.at.x, here.y - _one.at.y)
			if _time > 2.6 and _cried < 1e5 and _one.at.distance_to(here) < 16.0:
				_cried = 1e6
				_time = 3.0
				_folk.life.say(_one, "ambush_thanks")
				Deeds.add("road_saved")
				_reward(6)
				if Crowd.LOOKS[_one.look] == "city29":
					Bag.put("root", 2)
			elif _cried > 1e5 and _time > 11.0:
				finish()


func _mind_toll(_delta: float, here: Vector2) -> void:
	if _band == null:
		if _loading != null and _loading.is_ready():
			var way := (here - _at).normalized()
			var side := Vector2(-way.y, way.x)
			_raise(["bandit", "pike", "bandit"], [_at + way * 0.8, _at + side * 1.9, _at - side * 1.9], here)
			for one: Bandit in _band.living():
				one.waiting = true
		return
	var alive := _band.living()
	match stage:
		"wait":
			if not alive.is_empty() and not alive[0].waiting:
				stage = "fight"
			elif not alive.is_empty() and _flat(alive[0].global_position).distance_to(here) < 6.5 and not _folk._player.wounds.fallen:
				if Deeds.standing().y > 14.0:       # 이름난 사람은 알아본다
					stage = "over"
					_bandit_says(alive[0], "toll_known")
					_scatter(1.6)
				else:
					stage = "ask"
					_bandit_says(alive[0], "toll")
					_time = 0.0
		"ask":
			if not alive.is_empty() and not alive[0].waiting:
				stage = "fight"
				_drop_ask()
			elif _ask == null and _time > 1.4:
				_put_toll()
			elif _ask != null and _flat(alive[0].global_position).distance_to(here) > 13.0:      # 그냥 달아났다
				_drop_ask()
				stage = "fight"
				_bandit_says(alive[0], "toll_no")
				_anger()
		"fight":
			if alive.is_empty():
				Deeds.add("road_toll")
				finish()


func _put_toll() -> void:
	if get_tree().get_first_node_in_group("player").is_working():
		return
	var options := []
	var what: Array[String] = []
	if Purse.coins >= TOLL:
		options.append("동전 %s 닢을 준다" % Purse.words(TOLL))
		what.append("pay")
	options.append("못 준다고 한다")
	what.append("no")
	options.append("손바닥에 불을 피워 보인다")
	what.append("fire")
	_ask = Ask.put(self, "산적 셋이 길을 막아섰다. 어떻게 할까?", options)
	_ask.chosen.connect(func(i: int) -> void: _answer_toll(what[i]))


func _answer_toll(what: String) -> void:
	_ask = null
	var alive := _band.living()
	if stage != "ask" or alive.is_empty():
		return
	match what:
		"pay":
			if Purse.pay(TOLL):
				stage = "over"
				_bandit_says(alive[0], "toll_paid")
				_scatter(2.5, false)
		"no":
			stage = "fight"
			_bandit_says(alive[0], "toll_no")
			get_tree().create_timer(1.1).timeout.connect(_anger)
		"fire":
			stage = "over"
			_burn_hand()
			_bandit_says(alive[0], "toll_fear")
			Deeds.add("road_toll")
			_scatter(1.2)


## 마법은 드물어서, 손에서 피어난 불만 보고도 달아난다
func _burn_hand() -> void:
	var player := _folk._player
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.omni_range = 7.0
	light.light_energy = 0.0
	add_child(light)
	light.global_position = player.eye_position() - player.global_basis.z * 0.7 - Vector3(0, 0.35, 0)
	var fire := HearthFire.new()
	fire.setup(Vector3.ZERO, 0.22, 3.0)
	light.add_child(fire)
	var glow := create_tween()
	glow.tween_property(light, "light_energy", 3.0, 0.3)
	glow.tween_interval(1.3)
	glow.tween_property(light, "light_energy", 0.0, 0.4)
	glow.tween_callback(light.queue_free)


func _drop_ask() -> void:
	if _ask != null and is_instance_valid(_ask):
		_ask.queue_free()
	_ask = null


func _anger() -> void:
	if _band != null:
		for one: Brute in _band.living():
			one.notice(false)


## 산적들이 길을 비우고 떠난다. run이면 줄행랑을 친다
func _scatter(after: float, run := true) -> void:
	var band := _band
	get_tree().create_timer(after).timeout.connect(func() -> void:
		if is_instance_valid(band):
			for one: Bandit in band.living():
				if run:
					one._begin("flee")
				else:
					one._post += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.1
					one._walk().speed = 1.3
					var out := Vector3(_folk.player_at().x - _at.x, 0, _folk.player_at().y - _at.y).normalized().cross(Vector3.UP) * (1.0 if band.living().find(one) % 2 else -1.0)
					one._post = one.global_position + out * 6.0
					one._walk().go([one._post] as Array[Vector3]))


func _bandit_says(one: Bandit, topic: String) -> void:
	if one._ui == null:
		one._ui = _folk.life._ui
	one._call_out(topic, 3.0, true)


# ---------------------------------------------------------------- 손을 쓰는 일
func _label() -> String:
	if fighting or _folk._player == null or _folk._player.is_working() or _folk._player.riding.is_on() or Village.locking:
		return ""
	match kind:
		"cart": return "수레 받쳐 들기" if stage == "wait" else ""
		"purse": return "돈주머니 줍기" if _thing != null else ""
		"wounded": return "상처 살펴보기" if stage == "wait" and _trap else ""
	return ""


## 쓰러진 사람 곁에 뜨는 말(RoadLaw). 함정인 사람은 상처를 묶을 수 없다
func wound_label(one: Crowd.Walker, usual: String) -> String:
	return "" if one != null and one == _one and (_trap or kind == "ambush") else usual


func is_trap(one: Crowd.Walker) -> bool:
	return one != null and one == _one and _trap


func _use() -> void:
	match kind:
		"cart": _lift()
		"purse":
			purse = PURSE
			_thing.queue_free()
			_thing = null
			_time = 0.0
			_tell("묵직한 돈주머니를 주웠다. 동전이 %s 닢이나 들었다. 누군가 애타게 찾고 있을 것이다." % Purse.words(PURSE))
		"wounded":
			if _trap and stage == "wait":
				stage = "trap"
				_time = 0.0
				_tell("피가 한 방울도 없다. 덤불 쪽에서 쇠 부딪히는 소리가 난다.")
				_spring_trap(_one)


## 다친 척하던 사람이 벌떡 일어나 달아난다
func _spring_trap(one: Crowd.Walker) -> void:
	_folk.help_up(one)
	one.wounds = 0.0
	one.doing = "event"
	_folk.life.say(one, "trap")
	_one = null
	await get_tree().create_timer(2.2).timeout
	if one in _folk.walkers and not one.fallen:
		one.clear = false
		_folk._flee(one, _folk.player_at())


func _lift() -> void:
	stage = "lift"
	var player := _folk._player
	var cart := _cart
	player.kneel(_spot.global_position, LIFTS, 1.15)
	_folk.life.say(_one, "stuck_go")
	var wheel := _thing
	var from := wheel.global_transform
	var home := func() -> Transform3D: return cart.body.global_transform * Transform3D(Basis(), RoadCart.WHEELS[0])
	var rise := create_tween()
	rise.tween_interval(0.9)
	rise.tween_property(cart, "lean", -0.02, 0.8).set_trans(Tween.TRANS_SINE)
	rise.tween_method(func(part: float) -> void:
		if is_instance_valid(wheel) and is_instance_valid(cart):
			wheel.global_transform = from.interpolate_with(home.call(), part), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	rise.tween_property(cart, "lean", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE)
	await rise.finished
	if kind != "cart" or not is_instance_valid(cart) or not is_instance_valid(wheel):
		return
	wheel.reparent(cart.body)
	wheel.transform = Transform3D(Basis(), RoadCart.WHEELS[0])
	_thing = null
	stage = "thanks"
	await get_tree().create_timer(0.7).timeout
	if kind != "cart" or _one == null:
		return
	_folk.life.say(_one, "stuck_thanks")
	Deeds.add("road_cart")
	_reward(4)
	await get_tree().create_timer(6.5).timeout
	if kind == "cart" and _one != null and is_instance_valid(cart):
		_one.doing = "led"
		_one.clear = false
		cart.held = ""
		_one = null
		finish()


func _reward(coins: int) -> void:
	Purse.gain(coins)


## 돈주머니의 주인에게 말을 걸었다
func spoken_to(one: Crowd.Walker) -> void:
	if one != _one or kind != "purse" or _ask != null:
		return
	_folk._player.face(_folk.life._face_of(one))
	if purse < 1:
		_folk.life.say(one, "purse", true)
		return
	_ask = Ask.put(self, "주운 돈주머니를 어떻게 할까?", ["주인에게 돌려준다", "못 봤다고 한다"])
	_ask.chosen.connect(func(i: int) -> void:
		_ask = null
		if _one == null:
			return
		if i == 0:
			purse = 0
			Deeds.add("road_purse")
			_folk.life.say(_one, "purse_thanks")
			_reward(PURSE / 2)
		else:
			_folk.life.say(_one, "purse_lie")
			Deeds.add("road_kept")
			_keep_purse()
		var one_ := _one
		_one = null
		one_.next = ""
		get_tree().create_timer(6.0).timeout.connect(func() -> void:
			if one_ in _folk.walkers:
				_folk.release(one_))
		finish())


func _keep_purse() -> void:
	if purse > 0:
		Purse.gain(purse)
		purse = 0


# ---------------------------------------------------------------- 끝내기
## 이 사람은 달아났다
func lost(one: Crowd.Walker) -> void:
	if one == _one:
		_one = null


## 플레이어가 길에서 사람을 해쳤다. 벌어지던 일은 거기서 끝난다
func broken() -> void:
	if kind in ["cart", "purse"]:
		_drop_ask()


func finish() -> void:
	if _one != null and _one in _folk.walkers:
		_folk.release(_one)
	_one = null
	_keep_purse()
	kind = ""
	stage = ""
	fighting = false
	wait = randf_range(PAUSE[0], PAUSE[1])
	_clean()


## 치우고 처음으로 돌린다
func stop() -> void:
	if kind == "":
		return
	if _one != null and _one in _folk.walkers:
		_folk.forget(_one)
	if _cart != null and is_instance_valid(_cart) and _cart.held != "":
		_folk.carts.erase(_cart)
		_cart.queue_free()
	_one = null
	_keep_purse()
	kind = ""
	stage = ""
	fighting = false
	wait = randf_range(PAUSE[0], PAUSE[1]) * 0.6
	_clean()


func _clean() -> void:
	_drop_ask()
	if _thing != null and is_instance_valid(_thing):
		_thing.queue_free()
	_thing = null
	_cart = null
	_trap = false
	_loading = null
	if _band != null:                  # 뒤질 시간을 준다
		var band := _band
		_band = null
		get_tree().create_timer(60.0).timeout.connect(func() -> void:
			if is_instance_valid(band):
				band.queue_free())
