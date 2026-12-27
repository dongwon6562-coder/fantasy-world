class_name Deep
extends Node3D
## 옛 유적의 더 깊은 곳. 푸른 돌이 있던 방의 동쪽 문 뒤로 계단이 이어지고, 빈 갑옷의 방, 돌창 복도, 화로의 방을 지나면 돌지기의 홀이다.
## 모형과 자리는 art/ruin/deep.py가 만든다. 누가 왜 지었는지는 여기서도 말하지 않는다.

const MODEL := "res://ruin/models/deep.glb"
const NEEDS: Array[String] = [MODEL, WardenBody.ARMOR, "res://people/models/troll.glb"]
const BOXES := {                 ## 방: [x 둘, z 둘]
	"down": [-26.3, -6.0, -115.3, -112.3], "guard": [-6.0, 8.0, -118.6, -109.0], "trap": [-0.4, 2.4, -132.6, -118.6], "braz": [-6.0, 8.0, -144.0, -132.6],
	"cell": [-11.8, -6.0, -141.0, -135.2], "pass": [8.0, 12.0, -139.6, -137.0], "boss": [12.0, 36.4, -149.3, -127.0], "hoard": [30.2, 36.4, -154.8, -149.3],
}
## 그 방에서 보이는 조각들
const SEEN := {
	"": ["down0"], "down": ["down0", "down1", "down2", "guard"], "guard": ["down1", "down2", "guard", "trap", "braz"], "trap": ["guard", "trap", "braz"],
	"braz": ["guard", "trap", "braz", "cell", "pass", "boss", "mural"], "cell": ["braz", "cell", "pass"], "pass": ["braz", "cell", "pass", "boss", "mural"],
	"boss": ["braz", "pass", "boss", "mural", "hoard", "back"], "hoard": ["boss", "mural", "hoard", "back"],
}
const FLOOR := -20.0
const DOOR := Vector3(-26.32, -10.0, -113.8)
const GRATE := Vector3(8.0, FLOOR, -138.3)
const VAULT := Vector3(33.4, FLOOR, -149.42)      ## 보물 방의 문
const CLOG := Vector3(-6.2, -19.0, -138.2)
const BACK := Vector3(31.05, -18.84, -151.8)      ## 바람을 새긴 돌. 손을 대면 마당으로 올려 보내 준다
const CHEST := Vector3(33.4, -19.52, -153.4)
const NICHE := Vector3(-10.6, -19.48, -138.2)
const THRONE := Vector3(33.6, -19.56, -138.3)
const OUTSIDE := Vector3(-28.5, 0.0, -118.0)
const FIRES: Array[Vector3] = [Vector3(-3.4, FLOOR, -141.8), Vector3(-4.2, FLOOR, -134.4), Vector3(4.6, FLOOR, -142.3)]
const BURN := 24.0               ## 묵은 숯은 이만큼 타다 꺼진다. 셋이 함께 타야 쇠창살이 오른다
const WAKE_AT := 13.0            ## 돌지기에게 이만큼 다가가면 깨어난다
const GUARDS := [[0, 0.30], [3, 0.62]]            ## 첫 방에서 깨어나는 갑옷: [받침, 생김새]
const LATE := [[Vector3(6.7, FLOOR, -135.6), 0.18], [Vector3(6.7, FLOOR, -141.0), 0.80]]     ## 화로의 방에서 깨어나는 갑옷
const DELAY := 0.42              ## 바닥돌을 밟고 돌창이 튀어나오기까지
const OUT := 0.9
const PIERCE := 0.34
const COINS := [[Vector3(-9.0, -19.98, -140.3), 4], [Vector3(32.9, -19.53, -153.2), 9], [Vector3(34.0, -19.53, -153.6), 8]]

static var here: Deep

var plan: Dictionary = load("res://ruin/deep.json").data
var opened := false              ## 돌문
var raised := false              ## 쇠창살
var cleared := false             ## 막힌 작은 방
var fallen := false              ## 돌지기가 쓰러졌다
var slain := []                  ## 다시 일어나지 않는 갑옷의 번호. 화로의 방은 10부터
var taken := []                  ## 가져간 것

var _ruin: Ruin
var _rooms := {}                 # 조각: 모형
var _lamps: Array[Dictionary] = []     # {node, room, bright}
var _doors := {}                 # 이름: {node, body}
var _built := false
var _asked := false
var _room := "?"
var _band: Lairs.Band
var _boss: Warden
var _husks := {}                 # 번호: 갑옷
var _fires: Array[Dictionary] = []
var _left := [0.0, 0.0, 0.0]     # 화로마다 남은 불
var _traps: Array[Dictionary] = []     # {z, side, plate, lances, state, time}
var _clog: Array[Dictionary] = []
var _tumbling := 0.0
var _clog_body: StaticBody3D
var _awake := 0.0                # 푸른 돌들이 밝아진 정도
var _time := 0.0
var _minding := false
var _told := {}                  # 이미 한 말
var _lifting := false
var _sound := AudioStreamPlayer3D.new()
var _lamp := OmniLight3D.new()   # 돌아가는 돌의 빛
var _dust := CPUParticles3D.new()


## 깊은 곳에 있는가
static func holds(at: Vector3) -> bool:
	return at.y < -6.5 and at.x > -26.3 and at.x < -5.0 and at.z > -115.4 and at.z < -112.2 or at.y < -11.5 and at.x > -12.5 and at.x < 37.0 and at.z > -155.5 and at.z < -108.0


## 어느 방인가. 깊은 곳이 아니면 빈 글
static func room_of(at: Vector3) -> String:
	if holds(at):
		for room: String in BOXES:
			var box: Array = BOXES[room]
			if at.x >= box[0] and at.x < box[1] and at.z >= box[2] and at.z < box[3]:
				return room
		return "guard"
	return ""


func _init(ruin: Ruin) -> void:
	_ruin = ruin


func _ready() -> void:
	name = "Deep"
	here = self
	add_to_group("deep")
	add_to_group("kindling")
	_ruin.block_with(plan.solid)
	_sound.unit_size = 9.0
	_sound.max_distance = 60.0
	add_child(_sound)
	Memory.keep(self, "deep")


func remember() -> Dictionary:
	return {opened = opened, raised = raised, cleared = cleared, fallen = fallen, slain = slain.duplicate(), taken = taken.duplicate(), told = _told.duplicate()}


func recall(kept: Dictionary) -> void:
	opened = kept.get("opened", false)
	raised = kept.get("raised", false)
	cleared = kept.get("cleared", false)
	fallen = kept.get("fallen", false)
	slain = kept.get("slain", []).map(func(one: Variant) -> int: return int(one))
	taken = kept.get("taken", []).duplicate()
	_told = kept.get("told", {}).duplicate()


# ---- 짓기 ----

## 유적의 지하에 들어서면 뒤에서 읽기 시작한다. 이미 깊은 곳에 서 있으면 다 될 때까지 기다린다
func _fetch(now: bool) -> void:
	if not _asked:
		_asked = true
		for file in NEEDS:
			ResourceLoader.load_threaded_request(file)
	for file in NEEDS:
		if not now and ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_build()


func _build() -> void:
	_built = true
	_ruin.take_apart(load(MODEL).instantiate())
	for room: String in ["down0", "down1", "down2", "guard", "trap", "braz", "cell", "pass", "boss", "mural", "hoard", "back"]:
		var part := _ruin.piece(room)
		for mesh: MeshInstance3D in part.get_children():
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		_rooms[room] = part
	var shades := Ruin.shades_of(plan.solid)
	add_child(shades)
	_rooms.shades = shades
	for one: Array in plan.crystals:
		if one[5] > 0.0:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(0.30, 0.60, 1.0)
			lamp.omni_range = 7.0 + 4.0 * one[4]
			lamp.omni_attenuation = 1.45
			lamp.position = Vector3(one[1], one[2] + 0.35, one[3])
			add_child(lamp)
			_lamps.append({node = lamp, room = one[0], bright = one[5] * 4.6})
	_add_door("slab", DOOR, 0.0, "slab", Vector3(0.34, 2.2, 1.9), -2.14, opened, _door_words, _open_door)
	_add_door("grate", GRATE, 0.0, "grate", Vector3(0.16, 2.5, 2.0), 2.36, raised, Callable(), Callable())
	_add_door("vault", VAULT, -PI / 2, "slab", Vector3(0.34, 2.2, 1.9), -2.14, fallen, func() -> String: return "" if fallen or _told.has("vault") else "돌문 살펴보기", func() -> void: _tell_once("vault", "여기에도 둥근 홈이 있다. 그런데 내 돌보다 훨씬 크다."))
	_set_traps()
	for i in FIRES.size():
		_fires.append(RuinFinds.make_fire(_ruin, self, FIRES[i]))
		_block(FIRES[i] + Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 0.7))
		var target := WindTarget.new(func(_from: Vector3, _power: float) -> void:
			if _fires[i].root.visible:
				_fires[i].flare = 1.0
				_left[i] = BURN
				_play("fire_burst", FIRES[i], 0.0, "res://player/"))
		target.position = FIRES[i] + Vector3(0, 1.0, 0)
		add_child(target)
		if raised:
			_light(i)
	_stack_clog()
	_place_foes()
	_place_finds()
	_add_dust()
	_show_rooms()


func _block(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body


## 위나 아래로 미끄러져 열리는 문
func _add_door(key: String, at: Vector3, yaw: float, piece: String, size: Vector3, slide: float, is_open: bool, words: Callable, used: Callable) -> void:
	var node := _ruin.piece(piece)
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	var body := _block(Vector3.ZERO, size)
	body.reparent(node, false)
	body.position = Vector3(0, size.y * 0.5, 0)
	_doors[key] = {node = node, body = body, shut = at.y, slide = slide}
	if is_open:
		node.position.y += slide
		body.process_mode = PROCESS_MODE_DISABLED
		(body.get_child(0) as CollisionShape3D).disabled = true
	if words.is_valid():
		var spot := Spot.new(at + Vector3(0, 1.15, 0) + Basis(Vector3.UP, yaw) * Vector3(-0.2, 0, 0), 2.2, words)
		spot.used.connect(used)
		add_child(spot)


func _slide(key: String, time: float) -> void:
	var door: Dictionary = _doors[key]
	var at: Vector3 = door.node.position + Vector3(0, 1.0, 0)
	_play("slab_slide" if key != "grate" else "grate_rise", at, 3.0)
	_shake_near(at, 0.03)
	var move := create_tween()
	move.tween_property(door.node, "position:y", door.shut + door.slide, time).set_trans(Tween.TRANS_SINE)
	move.parallel().tween_callback(func() -> void: (door.body.get_child(0) as CollisionShape3D).disabled = true).set_delay(time * 0.75)
	if key != "grate":
		_dust.position = door.node.position + Vector3(0, 0.3, 0)
		_dust.restart()


func _door_words() -> String:
	if opened:
		return ""
	return "푸른 돌을 홈에 대기" if Magic.stone else "" if _told.has("door") else "돌문 살펴보기"


func _open_door() -> void:
	if not Magic.stone:
		_tell_once("door", "가운데에 둥근 홈이 있다. 받침 위의 푸른 돌과 크기가 같다.")
		return
	opened = true
	var player := _player()
	var hand: Node3D = player.camera().get_node("Hand")
	if not hand.is_holding():
		hand.reach(0.7)
	_play("carving_wake", DOOR + Vector3(0, 1.1, 0), 2.0)
	await get_tree().create_timer(1.1).timeout
	_slide("slab", 3.4)
	_tell("돌문이 바닥으로 가라앉는다. 아래에서 찬 바람이 올라온다.")
	await get_tree().create_timer(0.8).timeout
	if not hand.is_holding():
		hand.lower()


# ---- 돌창 ----

func _set_traps() -> void:
	for one: Array in plan.lances:
		var plate := _ruin.piece("plate")
		plate.position = Vector3(1.0, FLOOR + 0.045, one[0])
		add_child(plate)
		var lances: Array[Node3D] = []
		for high: float in [0.45, 0.95, 1.45]:
			var lance := _ruin.piece("lance")
			lance.position = Vector3(1.0 + one[1] * 2.05, FLOOR + high, one[0])
			lance.rotation.y = 0.0 if one[1] > 0 else PI
			add_child(lance)
			lances.append(lance)
		var trap := {z = one[0], side = one[1], plate = plate, lances = lances, state = "ready", time = 0.0}
		_traps.append(trap)
		var target := WindTarget.new(func(_from: Vector3, _power: float) -> void: _spring(trap))
		target.position = plate.position + Vector3(0, 0.1, 0)
		add_child(target)


func _spring(trap: Dictionary) -> void:
	if trap.state == "ready":
		trap.state = "sprung"
		trap.time = 0.0
		_play("plate_click", trap.plate.position, 2.0)


func _run_traps(delta: float, feet: Vector3) -> void:
	for trap: Dictionary in _traps:
		trap.time += delta
		var pressed := false
		if feet.y < FLOOR + 0.6 and absf(feet.z - trap.z) < 0.44 and absf(feet.x - 1.0) < 0.64:
			pressed = true
			_spring(trap)
		trap.plate.position.y = move_toward(trap.plate.position.y, FLOOR + (0.045 if trap.state == "ready" and not pressed else 0.0), delta * 0.5)
		var out := 0.0
		match trap.state:
			"sprung":
				if trap.time > DELAY:
					trap.state = "out"
					trap.time = 0.0
					_play("lance", trap.plate.position + Vector3(0, 1, 0), 3.0)
					_shake_near(trap.plate.position, 0.012)
					var player := _player()
					if absf(feet.z - trap.z) < 0.46 and feet.y < FLOOR + 1.0 and feet.x > -0.2 and feet.x < 2.2:
						player.wounds.hurt(PIERCE, Vector3(1.0 + trap.side * 1.4, FLOOR + 1.0, trap.z), "lance")
			"out":
				out = clampf(trap.time / 0.05, 0.0, 1.0)
				if trap.time > OUT:
					trap.state = "back"
					trap.time = 0.0
					_play("lance_back", trap.plate.position + Vector3(0, 1, 0), -4.0)
			"back":
				out = 1.0 - smoothstep(0.0, 1.6, trap.time)
				if trap.time > 1.7 and not pressed:
					trap.state = "ready"
		for lance: Node3D in trap.lances:
			lance.position.x = 1.0 + trap.side * lerpf(2.05, 0.34, out)
	if _room == "trap" or _room == "guard" and feet.z < -117.0:
		_tell_once("plate", "바닥돌 하나가 살짝 솟아 있다. 양쪽 벽에는 구멍이 줄지어 있다.")


# ---- 화로와 쇠창살 ----

## 불이 그 자리에서 터졌다
func kindle(at: Vector3) -> void:
	for i in _fires.size():
		if not _fires[i].root.visible and _fires[i].at.distance_to(at) < 1.05:
			_light(i)
			_fires[i].flare = 0.8
			if _left.all(func(left: float) -> bool: return left > 0.0):
				_raise_grate()
			else:
				_tell_once("coal", "묵은 숯이라 오래 타지는 않을 것 같다. 불꽃이 쇠창살 쪽으로 기운다.")


func _light(i: int) -> void:
	_left[i] = BURN
	_fires[i].root.visible = true
	_fires[i].lamp.visible = true
	_fires[i].sound.play()


func _burn_down(delta: float) -> void:
	for i in _fires.size():
		var fire := _fires[i]
		if not fire.root.visible:
			continue
		if not raised:
			_left[i] -= delta
			if _left[i] <= 0.0:
				fire.root.visible = false
				fire.lamp.visible = false
				fire.sound.stop()
				continue
		RuinFinds.flicker(fire, _time, delta, clampf(_left[i] / 7.0, 0.15, 1.0))


func _raise_grate() -> void:
	if raised:
		return
	raised = true
	_left = [BURN, BURN, BURN]
	await get_tree().create_timer(0.9).timeout
	_slide("grate", 2.6)
	_tell("세 불이 함께 타오르자 쇠창살이 올라간다.")
	await get_tree().create_timer(2.2).timeout
	for key: int in _husks:
		if key >= 10 and is_instance_valid(_husks[key]):
			_husks[key].wake()


# ---- 막힌 작은 방 ----

func _stack_clog() -> void:
	for i in plan.clog.size():
		var one: Array = plan.clog[i]
		var node := _ruin.piece("block%d" % i)
		node.position = Vector3(one[0], one[1], one[2])
		node.rotation = Vector3(0, one[3], one[4])
		add_child(node)
		_clog.append({node = node, speed = Vector3.ZERO, spin = Vector3.ZERO, rest = false})
	_clog_body = _block(CLOG, Vector3(0.8, 2.2, 1.9))
	if cleared:
		_burst(CLOG + Vector3(3, 0, 0), 1.0)
		while _tumbling > 0.0:
			_tumble(1.0 / 60.0)
		return
	var target := WindTarget.new(func(from: Vector3, power: float) -> void:
		if cleared:
			return
		cleared = true
		_burst(from, power)
		_play("stones_fall", CLOG, 6.0)
		_dust.position = CLOG
		_dust.restart()
		_shake_near(CLOG, 0.05)
		_tell("돌무더기 뒤에 작은 방이 숨어 있었다."))
	target.position = CLOG + Vector3(0.3, 0, 0)
	add_child(target)


func _burst(from: Vector3, power: float) -> void:
	_clog_body.queue_free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for bit in _clog:
		var way: Vector3 = (bit.node.position - from).normalized()
		bit.speed = Vector3(-dice.randf_range(3.0, 6.5) * lerpf(1.0, power, 0.5), dice.randf_range(0.3, 1.8), way.z * 1.2 + dice.randf_range(-0.8, 0.8))
		bit.spin = Vector3(dice.randf_range(-4, 4), dice.randf_range(-4, 4), dice.randf_range(3, 9))
	_tumbling = 3.0


## 돌이 작은 방 안으로 굴러 들어가 양옆으로 밀려난다
func _tumble(delta: float) -> void:
	_tumbling -= delta
	for bit in _clog:
		if bit.rest:
			continue
		bit.speed.y -= 9.8 * delta
		var at: Vector3 = bit.node.position + bit.speed * delta
		if at.x > -6.5:
			at.z = clampf(at.z, -138.75, -137.65)
		elif bit.speed.y <= 0.0:
			at.z = move_toward(at.z, -140.0 if at.z < -138.2 else -136.3, delta * 2.6)
		at.x = maxf(at.x, -9.6)
		at.z = clampf(at.z, -140.3, -135.9)
		if at.y < FLOOR + 0.2:
			at.y = FLOOR + 0.2
			bit.speed = Vector3(bit.speed.x * 0.62, absf(bit.speed.y) * 0.22, bit.speed.z * 0.6)
			bit.spin *= 0.5
			if bit.speed.length() < 0.5 and at.x < -7.0:
				bit.rest = true
			elif at.x > -7.0:
				bit.speed.x = minf(bit.speed.x, -1.6)
		bit.node.position = at
		if bit.spin.length() > 0.05:
			bit.node.rotate(bit.spin.normalized(), bit.spin.length() * delta)
	if _tumbling <= 0.0:
		for bit in _clog:
			bit.rest = true


# ---- 빈 갑옷과 돌지기 ----

func _place_foes() -> void:
	_band = Lairs.Band.new()
	_band.site = "deep"
	_band.total = 1
	add_child(_band)
	for i in plan.stands.size():
		var stand: Array = plan.stands[i]
		var look := 0.5
		for one: Array in GUARDS:
			if one[0] == i:
				look = one[1]
		_stand_up(i, Vector3(stand[0], stand[1], stand[2]), stand[3], look)
	for i in LATE.size():
		_stand_up(10 + i, LATE[i][0], -PI / 2, LATE[i][1])
	if not fallen:
		_boss = Warden.new()
		_boss.band = _band
		_band.add_child(_boss)
		_boss.setup("blade", 0.5, THRONE, -PI / 2)
		_boss.gone.connect(_on_fallen)
		_boss.woke.connect(func() -> void:
			_play("carving_wake", THRONE + Vector3(0, 2, 0), 8.0)
			_player().quake(0.05))


func _stand_up(key: int, at: Vector3, yaw: float, look: float) -> void:
	if key in slain:
		return
	var husk := Sentinel.new()
	husk.band = _band
	_band.add_child(husk)
	husk.setup("blade", look, at, yaw)
	husk.gone.connect(func(_slain: bool) -> void:
		slain.append(key)
		Requests.count_deed("hunt", "husk"))
	_husks[key] = husk


func _on_fallen(_slain: bool) -> void:
	fallen = true
	Requests.count_deed("hunt", "warden")
	_tell("푸른 빛이 꺼진다. 안에는 아무도 없었다.")
	await get_tree().create_timer(3.4).timeout
	_slide("vault", 3.6)


## 쓰러진 돌지기의 가슴에서 돌을 꺼냈다
func take_heart() -> void:
	Magic.heart = true
	Finds.put("heart")
	_play("carving_wake", _player().global_position + Vector3(0, 1, 0), 0.0)
	_player().quake(0.02)
	await get_tree().create_timer(2.6).timeout
	_tell("돌지기의 돌은 아직 따뜻하다. 손안의 마법이 한층 깊어진다.")


## 갑옷은 가운데까지 들어서면, 돌지기는 가까이 다가가면 깨어난다
func _wake_foes(feet: Vector3) -> void:
	if _room == "guard" and feet.x > -0.5:
		for one: Array in GUARDS:
			if _husks.has(one[0]) and is_instance_valid(_husks[one[0]]) and _husks[one[0]].state == "still":
				_husks[one[0]].wake()
				_tell_once("husk", "빈 갑옷이 고개를 든다. 안에는 아무도 없다.")
	if is_instance_valid(_boss) and _boss.state == "still" and _room == "boss":
		_tell_once("throne", "홀 끝에 거대한 갑옷이 서 있다. 가슴에 푸른 돌이 박혀 있다.")
		if feet.distance_to(THRONE) < WAKE_AT:
			if not Memory.risky:
				Memory.save()
			_boss.wake()


## 싸우는 동안에는 저절로 저장하지 않는다. 쓰러지면 싸우기 바로 전으로 돌아간다
func _mind() -> void:
	var danger := _band.is_hunting()
	if danger == _minding:
		return
	_minding = danger
	if danger and not Memory.risky:
		Memory.save()
	Memory.risky = danger


# ---- 찾는 것 ----

func _place_finds() -> void:
	_offer_coins()
	if "ore" not in taken:
		_offer("ore", NICHE, _nuggets(2), "푸른 쇠 줍기", func() -> void: Gear.gain({"blue": 2}, "차갑고 푸르스름하다. "))
	if "hoard" not in taken:
		_offer("hoard", CHEST, _nuggets(4), "푸른 쇠 챙기기", func() -> void: Gear.gain({"blue": 4}, "벼려 놓고 쓰지 않은 쇠다. "))
	_lamp.light_color = Color(0.25, 1.0, 0.86)
	_lamp.omni_range = 4.0
	_lamp.position = BACK + Vector3(0.7, 0.1, 0)
	add_child(_lamp)
	var spot := Spot.new(BACK, 1.9, func() -> String: return "" if _lifting else "새긴 돌에 손 대기")
	spot.used.connect(_lift)
	add_child(spot)


## 푸른 쇠 덩이를 쌓은 것
func _nuggets(many: int) -> Node3D:
	var pile := Node3D.new()
	for i in many:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.26, 0.055, 0.085)
		bar.mesh = box
		var look := StandardMaterial3D.new()
		look.albedo_color = Color(0.16, 0.24, 0.34)
		look.metallic = 0.0
		look.roughness = 0.35
		look.emission_enabled = true
		look.emission = Color(0.010, 0.045, 0.10)
		bar.material_override = look
		bar.position = Vector3(0.05 * (i % 2) - 0.02, 0.03 + 0.058 * (i / 2), 0.11 * (i % 2) - 0.05)
		bar.rotation.y = 0.15 * sin(i * 2.7)
		pile.add_child(bar)
	return pile


func _offer(key: String, at: Vector3, thing: Node3D, words: String, gain: Callable) -> void:
	thing.position = at
	add_child(thing)
	var spot := Spot.new(Vector3(0, 0.05, 0), 2.6, func() -> String: return words)
	thing.add_child(spot)
	spot.used.connect(func() -> void:
		taken.append(key)
		thing.queue_free()
		_play("stone_pick", at)
		gain.call())


func _offer_coins() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in COINS.size():
		if "coin%d" % i in taken:
			continue
		var pile := Node3D.new()
		for k: int in COINS[i][1]:
			var coin := _ruin.piece("coin")
			coin.scale = Vector3.ONE * 2.0
			coin.position = Vector3(dice.randf_range(-0.10, 0.10), 0.008 + 0.004 * k, dice.randf_range(-0.10, 0.10))
			coin.rotation = Vector3(dice.randf_range(-0.15, 0.15), dice.randf() * TAU, dice.randf_range(-0.15, 0.15))
			pile.add_child(coin)
		_offer("coin%d" % i, COINS[i][0], pile, "옛 은화 줍기", func() -> void:
			Finds.put("coin", COINS[i][1])
			_play("coins", COINS[i][0], 0.0, "res://system/")
			_tell("검게 바랜 은화 %s 닢을 주웠다." % Purse.words(COINS[i][1])))


## 바람이 몸을 감아 마당으로 올려 보낸다
func _lift() -> void:
	_lifting = true
	var player := _player()
	player.face(BACK)
	_play("carving_wake", BACK, 3.0)
	var layer := CanvasLayer.new()
	layer.layer = 8
	var white := ColorRect.new()
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.color = Color(0.75, 0.95, 0.92, 0.0)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(white)
	add_child(layer)
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void:
		_play("wind_gust", player.global_position, 4.0, "res://player/")
		player.quake(0.05))
	tween.tween_property(white, "color:a", 1.0, 0.9).set_ease(Tween.EASE_IN)
	await tween.finished
	var query := PhysicsRayQueryParameters3D.create(OUTSIDE + Vector3(0, 1, 0), OUTSIDE - Vector3(0, 7, 0))
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	player.velocity = Vector3.ZERO
	player.global_position = (hit.position if hit else Vector3(OUTSIDE.x, -4.4, OUTSIDE.z)) + Vector3(0, 0.05, 0)
	player.face(player.global_position + Vector3(0, 1.4, 6))
	await get_tree().create_timer(0.35).timeout
	var out := create_tween()
	out.tween_property(white, "color:a", 0.0, 1.4)
	await out.finished
	layer.queue_free()
	_lifting = false
	_tell("바람이 나를 마당에 내려놓았다.")


func _add_dust() -> void:
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.7
	_dust.amount = 30
	_dust.lifetime = 2.4
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.5, 0.5, 0.9)
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 80.0
	_dust.gravity = Vector3(0, -0.3, 0)
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 1.6
	_dust.damping_max = 1.5
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 1.7
	_dust.color = Color(0.20, 0.175, 0.145)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.1, 0.35], [1.0, 0.0]])
	_dust.mesh = Speck.mesh(0.42)
	add_child(_dust)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _player() == null:
		return
	var eye := camera.global_position
	if not _built:
		var deep := holds(_player().global_position)
		if deep or Ruin.holds(eye):
			_fetch(deep)
		return
	_time += delta
	var room := room_of(eye)
	if room == "" and eye.y > -6.0:
		room = "out"
	if room != _room:
		_room = room
		_show_rooms()
	if room == "out":
		return
	var feet: Vector3 = _player().global_position
	if holds(feet):
		_tell_once("enter", "공기가 다르다. 오래 닫혀 있던 냄새가 난다.")
	_run_traps(delta, feet)
	_burn_down(delta)
	if _tumbling > 0.0:
		_tumble(minf(delta, 0.04))
	_wake_foes(feet)
	_mind()
	_shine(delta)


## 푸른 돌들은 숨 쉬듯 잔잔하다가, 돌지기가 깨어나면 환해진다
func _shine(delta: float) -> void:
	var goal := 0.0
	if is_instance_valid(_boss) and _boss.is_hunting():
		goal = 1.0 if _boss.fierce else 0.6
	_awake = move_toward(_awake, goal, delta * 0.5)
	_ruin.surface("crystal").set_shader_parameter("awake", _awake)
	for lamp in _lamps:
		if lamp.node.visible:
			lamp.node.light_energy = lamp.bright * (0.92 + 0.08 * sin(_time * 0.9 + lamp.node.position.x)) * (1.0 + 0.55 * _awake * float(lamp.room == "boss"))
	_lamp.light_energy = 0.5 + 0.2 * sin(_time * 1.3)


## 보이는 방만 그린다
func _show_rooms() -> void:
	if _room == "out":
		visible = false
	else:
		visible = true
		var seen: Array = SEEN.get(_room, SEEN[""])
		for room: String in _rooms:
			_rooms[room].visible = room == "shades" or room in seen
		for lamp in _lamps:
			lamp.node.visible = lamp.room in seen
		_lamp.visible = "back" in seen
		for key: int in _husks:
			if is_instance_valid(_husks[key]):
				_husks[key].visible = ("guard" if key < 10 else "braz") in seen or _husks[key].is_hunting()
		if is_instance_valid(_boss):
			_boss.visible = "boss" in seen
		for trap in _traps:
			trap.plate.visible = "trap" in seen
			for lance: Node3D in trap.lances:
				lance.visible = "trap" in seen


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _shake_near(at: Vector3, much: float) -> void:
	var away: float = _player().global_position.distance_to(at)
	_player().quake(much * clampf(1.5 - away / 12.0, 0.0, 1.0))


func _play(sound: String, at: Vector3, louder := 0.0, folder := "res://ruin/sounds/") -> void:
	_sound.stream = load(folder + sound + ".ogg")
	_sound.position = at
	_sound.volume_db = louder
	_sound.play()


func _tell_once(key: String, words: String) -> void:
	if not _told.has(key):
		_told[key] = true
		_tell(words)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
