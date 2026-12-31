class_name Bandit
extends Brute
## 산적. 고블린의 마음(Brute)에 사람다운 싸움을 더한다. 칼잡이(bandit)는 방패로 막고 되받아치고, 창잡이(pike)는 거리를 두고 옆으로 비키며,
## 궁수(archer)는 물러서며 쏘고, 두목(chief)은 대검을 이어 휘두른다. 두목이 쓰러지거나 몇 남지 않으면 무기를 버리고 손을 든다.

const PEOPLE := ["bandit", "pike", "archer", "chief"]
const TITLES := {"bandit": "산적 칼잡이", "pike": "산적 창잡이", "archer": "산적 궁수", "chief": "산적 두목"}
const TALK := "res://den/talk/%s"
const SAID := ["spot", "join", "plead", "rage", "thanks", "lose", "idle", "toll", "toll_paid", "toll_no", "toll_fear", "toll_known"]       ## 자막이 함께 뜨는 말
const COVER := 1.05              ## 방패가 막아 주는 쪽의 반 너비(라디안)
const FRESH := 0.75              ## 휘두른 다음 방패를 다시 올릴 때까지
const SHOOT := [7.0, 19.0]       ## 활을 쏘기 좋은 거리
const PERCH_LEAVE := 5.2         ## 망루 밑에 이만큼 다가오면 뛰어내린다
const TURNS := 1.6               ## 활잡이 둘이 번갈아 쏘는 사이
const HOP := 0.62
const RAGE := 0.5                ## 두목은 힘이 이만큼 남으면 부하를 다시 일으키고 거칠어진다
const BEG := 0.12                ## 두목은 이만큼 남으면 무릎을 꿇는다
const WAIT := 70.0               ## 손을 들고 기다리는 시간

static var _lines := {}          # 말: {열쇠: [글]}
static var _mouths := {}
static var _busy := -9.0         # 누가 말을 마치는 때(초)

var perched := false             ## 망루 위에 서 있다
var waiting := false             ## 길을 막고 서서 돈을 기다린다. 먼저 덤비지 않는다
var _rang := false               # 방금 맞은 것이 방패나 칼에 걸렸다
var _answer := -1.0              # 막은 다음 되받아칠 때까지
var _since := 9.0                # 휘두른 다음 지난 시간
var _shot_wait := randf_range(0.6, 2.2)
var _chain := 0
var _furious := false
var _sand_wait := 0.0            # 두목이 다시 모래를 뿌릴 때까지
var _sanding := false
var _aim := Vector3.INF
var _hop := []                   # [뛴 자리, 내릴 자리]
var _hush := 0.0
var _ui: Node
var _mercy: Spot


func _init(what := "bandit") -> void:
	super(what)


func _make_body() -> GoblinBody:
	return BanditBody.new()


func _ready() -> void:
	super()
	add_to_group("bandits")
	_feet.unit_size = 3.0
	_feet.max_distance = 26.0
	_feet.volume_db = -6.0
	if _lines.is_empty():
		for one: String in PEOPLE:
			_lines[one] = load((TALK % one) + ".json").data
			var mouths := "%s/%s_mouth.json" % [TALK % one, one]
			_mouths[one] = load(mouths).data if ResourceLoader.exists(mouths) else {}
	_ui = get_tree().get_first_node_in_group("bandit_ui")
	_chat = randf_range(8.0, 40.0)


func _my_body() -> BanditBody:
	return body as BanditBody


func made_of() -> String:
	return "iron" if _rang or kind == "chief" and state not in ["daze", "down", "yield"] and randf() < 0.5 else "flesh"


func might() -> float:
	return 3.2 if kind == "chief" else super()


func is_out() -> bool:
	return state in ["flee", "dead", "yield"]


## 손을 들었다
func is_beaten() -> bool:
	return state == "yield"


func _treads() -> String:
	return "goblin"


func _leash() -> float:
	return 27.0


# ---------------------------------------------------------------- 말
## 때에 맞는 말을 한다. 여럿이 한꺼번에 떠들지 않고, 알아들어야 할 말에는 자막이 뜬다
func _call_out(topic: String, louder := 0.0, press := false) -> void:
	var all: Array = _lines[kind].get(topic, [])
	var now := Time.get_ticks_msec() / 1000.0
	if all.is_empty() or not press and now < _busy or _player != null and _player_gap().length() > 32.0:
		return
	var i := randi() % all.size()
	var key := "%s_%d" % [topic, i]
	if not _mouths[kind].has(key):
		return
	var sound: AudioStream = load("%s/%s.ogg" % [TALK % kind, key])
	body.body._loudness = louder
	body.body.talk(sound, _mouths[kind][key])
	_busy = now + sound.get_length() + 0.25
	if topic in SAID and _player != null and _player_gap().length() < 22.0 and _ui != null:
		_ui.show_line(TITLES[kind], all[i], false)
		var ui := _ui
		get_tree().create_timer(sound.get_length() + 0.7).timeout.connect(func() -> void:
			if is_instance_valid(ui) and ui._text.text == all[i]:
				ui.hide_line())


func _say(act: String, louder := 0.0) -> void:
	match act:
		"mutter":
			_hush -= 1.0
			if _hush <= 0.0:
				_hush = randf_range(2.0, 5.0)
				_call_out("idle", -3.0)
		"shout": _call_out("spot", 5.0, true)
		"bark":
			if randf() < 0.45:
				_call_out("swing", 3.0)
		"chat": _call_out("join", 2.0)
		"hurt":
			if randf() < 0.6:
				_call_out("pain", 3.0, true)


func _last_cry() -> void:
	_call_out("fall", 4.0, true)


# ---------------------------------------------------------------- 마음
func _choose_prey(delta: float) -> void:
	if kind != "archer":             # 궁수는 플레이어만 노린다
		super(delta)


func _process(delta: float) -> void:
	_since += delta
	_shot_wait -= delta
	if state == "swing":
		_since = 0.0
	super(delta)
	body.body.feel = "fear" if state in ["yield", "flee"] else "pain" if state in ["daze", "down"] else "anger" if is_hunting() else ""
	if kind == "archer" and state != "swing":
		_my_body().bow.aim = _mark_eye() - Vector3(0, 0.32, 0) if is_hunting() else Vector3.INF
	if state in ["idle", "chase"] and perched and _player != null and _flat(global_position - _post).length() > 1.15:       # 바람에 밀려 망루에서 떨어진다
		_fall_off()


func _idle(delta: float) -> void:
	if perched:                      # 망루에서는 천천히 둘러본다
		_walk().face(global_position + Vector3(sin(_post_yaw + sin(_time * 0.35) * 0.9), 0, cos(_post_yaw + sin(_time * 0.35) * 0.9)))
		_watch(delta)
		return
	super(delta)


func _watch(delta: float) -> void:
	if not waiting:
		super(delta)
	elif _player_gap().length() < 14.0:
		_walk().stop()
		_walk().face(_player.global_position)


## 무리의 다른 사람이 맞거나 소리쳤다
func notice(first := true) -> void:
	waiting = false
	super(first)


func _run_to(goal: Vector3, speed: float, delta: float) -> void:
	if not perched:
		super(goal, speed, delta)


func _press(delta: float, way: Vector3, away: float) -> void:
	if _answer >= 0.0:
		_answer -= delta
		if _answer < 0.0 and away < _k.reach + 0.4 and band.may_attack(self):
			_attack("bash" if kind == "bandit" and away < 1.7 and randf() < 0.5 else "sweep")
			return
	match kind:
		"archer":
			_shoot_from_afar(delta, way, away)
			return
		"pike":
			if away < 1.7 and band.may_attack(self) and randf() < 0.5 * delta * 8.0 and absf(_off(way)) < 0.6:
				_attack("sweep")
				return
			if away < 1.75 and not _is_shut(global_position + Vector3(0, 0.9, 0), -way.normalized(), 1.0):      # 창이 닿을 만큼 물러난다
				_walk().stop()
				_walk().face(_mark())
				_glide(-way.normalized() * 2.3 + way.normalized().cross(Vector3.UP) * _side * 0.6, delta)
				return
		"chief":
			if not _furious and hp < _k.hp * RAGE:
				_rage()
				return
			_leap_wait -= delta
			_sand_wait -= delta
			if _furious and _sand_wait < 0.0 and away > 2.4 and away < 5.6 and band.may_attack(self) and absf(_off(way)) < 0.35 and _can_see():
				_sand_wait = randf_range(9.0, 14.0)
				_attack("sweep")
				_sanding = true
				return
			if _leap_wait < 0.0 and away > 2.9 and away < 5.4 and band.may_attack(self) and absf(_off(way)) < 0.3 and _can_see():
				_leap_wait = randf_range(3.0, 6.0) if _furious else randf_range(5.0, 9.0)
				_attack("leap")
				_leaping = true
				return
	super(delta, way, away)


## 칼을 휘두르려 하면 창잡이는 옆으로, 다른 사람은 가끔 뒤로 뛴다. 칼잡이는 방패를 믿는다
func _dodge_blade(way: Vector3, away: float) -> void:
	var striking: bool = _prey == null and _player.blade.is_striking()
	if striking and not _was_striking and away < 3.0:
		var out := way.normalized()
		if kind == "pike" and randf() < 0.42:
			_walk().slide = (out.cross(Vector3.UP) * _side * 0.9 - out * 0.5) * 5.2
		elif kind == "archer" and randf() < 0.5:
			_walk().slide = -out * 5.0
	_was_striking = striking


func _circle(delta: float, way: Vector3, away: float) -> void:
	_throw_wait = 9.0
	super(delta, way, away)


func _pick_swing() -> String:
	var luck := randf()
	match kind:
		"pike": return "jab" if luck < 0.40 else "stab" if luck < 0.85 else "sweep"
		"chief": return "chop" if luck < 0.36 else "sweep" if luck < 0.72 else "stab"
	return "bash" if luck < 0.14 and _gap().length() < 1.6 else "chop" if luck < 0.55 else "sweep"


func _follow_up() -> String:
	var close: bool = _gap().length() < _k.reach + 0.6
	_chain += 1
	var next := ""
	if close and state == "swing":
		match kind:
			"bandit": next = {"sweep": "back", "bash": "chop"}.get(_swing, "") if _chain < 3 and randf() < 0.55 else ""
			"pike": next = "stab" if _swing == "jab" and randf() < 0.55 else ""
			"chief": next = {"sweep": "back", "back": "chop", "chop": "sweep", "stab": "sweep"}.get(_swing, "") if _chain < (4 if _furious else 3) and randf() < (0.75 if _furious else 0.55) else ""
	if next == "":
		_chain = 0
	return next


func _recover(delta: float) -> void:
	if _furious and _time > _wait * 0.55:
		_begin("chase")
		return
	super(delta)


# ---------------------------------------------------------------- 활
func _shoot_from_afar(delta: float, way: Vector3, away: float) -> void:
	if perched and away < PERCH_LEAVE and _k.reach > 0.0:
		_leap_down(way)
		return
	var tight := away < 4.6
	if tight and not perched and _shot_wait > -1.5:
		for turn: float in [0.4, -0.4, 1.0, -1.0, 1.5, -1.5]:     # 막히지 않은 쪽으로 물러선다
			var out := -way.normalized().rotated(Vector3.UP, turn * _side)
			if not _is_shut(global_position + Vector3(0, 0.9, 0), out, 1.6):
				_run_to(global_position + out * 5.0, _k.run, delta)
				return
	elif away > SHOOT[1] and not perched:
		_run_to(_mark(), _k.run * 0.8, delta)
		return
	_walk().stop()
	_walk().face(_mark())
	if not perched:
		if fmod(_time, 2.2) < delta and randf() < 0.5:
			_side = -_side
		_glide(way.normalized().cross(Vector3.UP) * _side * 0.7 - way.normalized() * (0.8 if away < SHOOT[0] else 0.0), delta)
	if _shot_wait < 0.0 and absf(_off(way)) < 0.45:
		if band.shot_wait > 0.0:
			_shot_wait = 0.4
		elif _can_see():
			band.shot_wait = TURNS
			_shot_wait = randf_range(1.8, 3.8)
			_attack("shot")
		else:
			_shot_wait = 0.6
			if not perched:           # 가려졌으면 옆으로 옮겨 본다
				_run_to(global_position + (way.normalized().cross(Vector3.UP) * _side + way.normalized() * 0.4) * 3.0, _k.run * 0.8, delta)


func _swinging(delta: float) -> void:
	if _swing == "shot":
		if body.windup() < 0.86:     # 놓기 바로 전에는 겨눈 자리를 바꾸지 못한다
			var lead: Vector3 = _player.velocity * (_gap().length() / LoosedArrow.FAST) * 0.55
			_aim = _mark_eye() - Vector3(0, 0.32, 0) + Vector3(lead.x, 0, lead.z)
		_my_body().bow.aim = _aim
	super(delta)


func _attack(how := "") -> void:
	_sanding = false
	super(how)


## 대검으로 땅을 긁어 모래를 눈에 뿌린다. 옆으로 비키거나 막으면 눈에 들지 않는다
func _on_struck() -> void:
	super()
	if not _sanding or state != "swing":
		return
	_sanding = false
	_leap_wait = 0.4                 # 눈이 안 보이는 사이에 덮친다
	_feet.stream = load("res://beasts/sounds/tusker_dirt.ogg")
	_feet.play()
	_spray_sand()
	var way := _player_gap()
	if way.length() > 7.0 or absf(_off(way)) > 0.42 or _player.blade.guarding or _player.sidestep.is_going():
		return
	await get_tree().create_timer(way.length() / 16.0).timeout
	if not _player.sidestep.is_going() and not _player.wounds.fallen:
		Grit.throw(_player)
		_player.jolt(Vector3(0.05, 0, 0.03), Vector3.ZERO)
		Input.vibrate_handheld(60)
		get_tree().call_group("notice", "tell", "모래가 눈에 들었다. 소리를 듣고 막아야 한다.")


func _spray_sand() -> void:
	var sand := CPUParticles3D.new()
	sand.one_shot = true
	sand.explosiveness = 0.92
	sand.amount = 130
	sand.lifetime = 0.9
	sand.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sand.emission_box_extents = Vector3(0.7, 0.05, 0.1)
	sand.direction = Vector3(0, 0.33, 1)
	sand.spread = 16.0
	sand.gravity = Vector3(0, -7.0, 0)
	sand.initial_velocity_min = 6.0
	sand.initial_velocity_max = 13.0
	sand.damping_min = 3.0
	sand.damping_max = 7.0
	sand.scale_amount_min = 0.4
	sand.scale_amount_max = 2.6
	sand.color = Color(0.42, 0.34, 0.23)
	sand.color_ramp = Speck.fade([[0.0, 0.9], [0.5, 0.6], [1.0, 0.0]])
	sand.mesh = Speck.mesh(0.045)
	get_parent().add_child(sand)
	sand.global_position = global_position + _ahead() * 1.4 + Vector3(0, 0.15, 0)
	sand.global_rotation.y = atan2(_ahead().x, _ahead().z)
	sand.emitting = true
	get_tree().create_timer(2.0).timeout.connect(sand.queue_free)


func _throw() -> void:
	var arrow := LoosedArrow.new()
	get_parent().add_child(arrow)
	var bow := _my_body().bow
	arrow.fly(bow._bow.global_position, _aim + Vector3(randf_range(-0.12, 0.12), randf_range(-0.10, 0.10), randf_range(-0.12, 0.12)), _k.hurt.shot, self, _player)


## 망루에서 마당으로 뛰어내린다
func _leap_down(way: Vector3) -> void:
	var out := -way.normalized()
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2]:
		var goal := _post + out.rotated(Vector3.UP, turn) * 2.3
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(goal + Vector3(0, 1.5, 0), goal - Vector3(0, 6, 0)))
		if hit and hit.position.y < _post.y - 1.5 and Den.holds(hit.position, -0.8):
			_hop = [global_position, hit.position]
			_walk().stop()
			_begin("hop")
			return


func _fall_off() -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position - Vector3(0, 6, 0)))
	_hop = [global_position, hit.position if hit else global_position - Vector3(0, 2.6, 0)]
	_begin("hop")
	hp = maxf(hp - 1.6, 0.4)


func _other(delta: float) -> void:
	match state:
		"hop":
			var part := clampf(_time / HOP, 0.0, 1.0)
			var at: Vector3 = (_hop[0] as Vector3).lerp(_hop[1], part)
			at.y = lerpf(_hop[0].y, _hop[1].y, part * part) + 0.35 * sin(PI * part)
			_walk().stand_at(at, _walk().heading())
			if part >= 1.0:
				perched = false
				_post = _hop[1]
				_feet.global_position = at
				_feet.stream = load("res://guild/sounds/topple.ogg")
				_feet.play()
				_begin("chase")
		"rage":
			_walk().face(_mark())
			if _time > 1.5:
				_begin("chase")
		"yield": _beg(delta)


# ---------------------------------------------------------------- 맞기
## 방패나 대검으로 받아 낼 수 있는가
func _covers(from: Vector3) -> bool:
	if state not in ["chase", "alarm", "recover"] or _since < FRESH:
		return false
	if absf(_off(_flat(from - global_position))) > COVER:
		return false
	return kind == "bandit" or kind == "chief" and randf() < 0.30


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	_rang = false
	if state == "dead":
		return true
	if state == "yield":
		_strike_beaten(from)
		return true
	var arrow := _flat(from - global_position).length() > 4.0
	if _covers(from):
		_rang = true
		_part = "body"
		_strain += power * (1.0 if heavy else 0.75)
		if heavy and not arrow or _strain > _k.poise * 1.5:      # 힘껏 치면 방패가 젖혀진다
			_strain = 0.0
			_reel(from, 1.5 if kind == "bandit" else 1.0)
			hp = maxf(hp - power * 0.3, 0.2)
			_call_out("pain", 3.0, true)
			return false
		_my_body().block = 1.0
		_walk().slide = _flat(global_position - from).normalized() * 1.3
		if randf() < 0.35:
			_call_out("block", 1.0)
		_teach()
		if randf() < 0.6 and not arrow:
			_answer = 0.16
		return false
	super(from, power, heavy)
	return true


## 처음 막히면 어떻게 뚫는지 한 번 알려 준다
func _teach() -> void:
	var book := get_tree().get_first_node_in_group("notebook")
	if _prey != null or book == null or book.notes.learned.has("bandit"):
		return
	get_tree().call_group("notebook", "learn", "bandit")
	get_tree().call_group("notice", "tell", "방패에 막혔다. 베기를 누르고 있다가 놓아 힘껏 치자.")


func parried() -> void:
	_chain = 0
	super()


func _take(amount: float, from: Vector3, shock: float) -> void:
	if state == "hop":
		hp -= amount
		if hp <= 0.0:
			_die(from)
		return
	if kind == "chief" and state != "dead" and hp - amount > 0.0 and hp - amount <= _k.hp * BEG:
		hp -= amount
		yield_up()
		return
	super(amount, from, shock)


func _daze() -> void:
	if _time > _dazed and kind != "chief" and (band.is_broken() or band.get("leaderless") == true):
		body.kneel = 0.0
		yield_up()
		return
	super()


## 두목이 고함쳐 모두를 부르고, 그때부터 쉬지 않고 휘두른다
func _rage() -> void:
	_furious = true
	_walk().stop()
	_begin("rage")
	_call_out("rage", 6.0, true)
	_player.quake(0.02)
	band.alarm(self)
	body.shaken = 0.0


func _die(from: Vector3) -> void:
	if _mercy != null:
		_mercy.queue_free()
		_mercy = null
	get_tree().call_group("notebook", "learn", "bandit")
	super(from)
	if kind == "chief" and band.has_method("lose_heart"):
		band.lose_heart(self)


# ---------------------------------------------------------------- 항복
## 무기를 버리고 무릎을 꿇는다. 보내 줄 수도, 벨 수도 있다
func yield_up() -> void:
	if is_out():
		return
	perched = false
	_walk().stop()
	_begin("yield")
	_my_body().give_up()
	body.kneel = 1.0
	_call_out("plead", 3.0, true)
	get_tree().call_group("notebook", "learn", "bandit")
	gone.emit(false)                 # 물리친 것으로 친다. 그 뒤로 죽거나 달아나도 다시 세지 않는다
	for link: Dictionary in gone.get_connections():
		gone.disconnect(link.callable)
	if kind == "chief" and band.has_method("lose_heart"):
		band.lose_heart(self)
	_mercy = Spot.new(Vector3(0, 0.9, 0), 2.3, func() -> String: return "보내 준다" if state == "yield" and _time > 1.0 else "")
	add_child(_mercy)
	_mercy.used.connect(_spare)


func _beg(_delta: float) -> void:
	_walk().face(_player.global_position)
	if _time > WAIT or _player_gap().length() > 40.0:
		_leave()


func _spare() -> void:
	_call_out("thanks", 0.0, true)
	Input.vibrate_handheld(25)
	get_tree().call_group("den", "remember_mercy", kind, true)
	await get_tree().create_timer(1.1).timeout
	_leave()


func _leave() -> void:
	if state != "yield":
		return
	if _mercy != null:
		_mercy.queue_free()
		_mercy = null
	body.kneel = 0.0
	_my_body().pleading = false
	_side = 1.0 if randf() < 0.5 else -1.0
	_begin("flee")


func _run_away() -> void:
	yield_up()


func _strike_beaten(from: Vector3) -> void:
	get_tree().call_group("den", "remember_mercy", kind, false)
	for one: Bandit in get_tree().get_nodes_in_group("bandits"):
		if one != self and one.is_beaten():
			one._leave()
	_begin("yield")
	hp = 0.0
	_die(from)


func _give_up() -> void:
	super()
	_call_out("lose", 0.0)


func _go_back(delta: float) -> void:
	if perched:
		_begin("idle")
		return
	super(delta)


func dazzled(from: Vector3, power: float) -> void:
	if state != "yield" and state != "hop":
		super(from, power)


func shoved(from: Vector3, power: float) -> void:
	if state != "yield" and state != "hop":
		super(from, power)


func blow(from: Vector3, power: float) -> void:
	if state != "yield" and state != "hop":
		super(from, power)


func burn(from: Vector3, fire := true) -> void:
	if state == "yield":
		_strike_beaten(from)
	else:
		super(from, fire)


# ---------------------------------------------------------------- 뒤지기
func _search() -> void:
	_searched = true
	if kind == "chief":
		get_tree().call_group("den", "take_key")
		return
	Gear.gain({"scrap": randi_range(1, 2), "leather": randi_range(1, 2)})
	Purse.gain(randi_range(1, 3))
	if kind == "archer":
		Gear.add_arrows(randi_range(2, 4))
