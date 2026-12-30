class_name Raid
extends Node3D
## 고블린이 쳐들어오는 밤. 종이 울리면 싸울 줄 아는 주민들이 나와 맞서고, 고블린은 가판의 물건을 훔쳐 달아나려 한다.
## 얼마나 잃었는지, 누가 다쳤는지가 며칠 동안 마을에 남는다.

const WHEN := 0.12               ## 밤의 이만큼이 지나면 쳐들어온다
const TOWER := Vector3(-5.6, 8.0, 32.0)
const WAYS := [Vector3(-4.0, 0, -39.0), Vector3(58.0, 0, 36.0)]          ## 들어오고 나가는 길: 아치 너머, 아랫마을 밭 쪽
const COUNTS := [4, 6, 8]           ## 싸움의 세기마다 쳐들어오는 수
## 노리는 가판: [서는 곳, 보는 곳]
const STALLS := [[Vector3(5.2, 0, 12.6), Vector3(6.8, 0, 12.4)], [Vector3(5.9, 0, 17.6), Vector3(7.6, 0, 17.4)], [Vector3(-6.2, 0, 20.9), Vector3(-7.5, 0, 21.3)], [Vector3(5.4, 0, 24.6), Vector3(5.6, 0, 26.4)]]
const FIGHT := {"lothar": 0.8, "hagen": 0.7, "valter": 0.45, "luka": 0.45}          ## 맞서는 주민과 내리치는 힘
const LONGEST := 170.0
const THANKS := 8

## 쳐들어온 무리. 훔치는 것이 먼저라 하나가 플레이어를 보았다고 모두 덤비지는 않는다
class Gang:
	extends Lairs.Band

	func alarm(_who: Brute) -> void:
		pass


var stolen := 0
var slain := 0                   ## 쓰러진 고블린
var helped := 0                  ## 그 가운데 플레이어가 상대한 수
var began := false

var _raiders: Array[Raider] = []
var _band: Lairs.Band
var _guests := {}
var _fight := {}                 # 오늘 밤 맞서는 주민
var _player: Node3D
var _bell := AudioStreamPlayer3D.new()
var _rings := 0
var _ring_in := 0.0
var _time := 0.0
var _left := 0                   # 아직 들어오지 않은 수
var _next := 0.0
var _call := 0.0
var _ended := false
var _hurt := []                  # 싸우다 다친 주민


func _ready() -> void:
	name = "Raid"
	add_to_group("raid")
	_player = get_tree().get_first_node_in_group("player")
	_bell.stream = load("res://events/sounds/bell.ogg")
	_bell.unit_size = 22.0
	_bell.max_distance = 160.0
	_bell.position = TOWER
	add_child(_bell)
	if Happenings.is_on("raid"):     # 싸우던 가운데를 불러왔다
		begin()


static func needs() -> PackedStringArray:
	return PersonLook.needs("goblin")


## 지금 쳐들어올 때인가
static func is_time() -> bool:
	return Happenings.is_today("raid") and Day.part == 2 and Day.through() > WHEN and Day.through() < 0.8


## 잠든 플레이어를 종소리가 깨울 밤인가
static func will_wake() -> bool:
	return Happenings.is_today("raid") and Happenings.stage == "" and (Day.part in [0, 1] or Day.part == 2 and Day.through() <= WHEN)


func begin() -> void:
	began = true
	if not Happenings.is_on("raid"):
		Memory.save()            # 쓰러지면 돌아올 때
		Memory.keep_before()
	Happenings.start()
	_band = Gang.new()
	add_child(_band)
	_left = maxi(COUNTS[Settings.fight] + Flags.raiders(), 2)
	_fight = FIGHT.merged(Flags.fighters())
	_band.total = _left
	_rings = 10
	_next = 3.0
	Day.hurry = 1.0
	_send_home()
	get_tree().call_group("seat", "rouse")
	Memory.risky = true
	Input.vibrate_handheld(60)
	get_tree().call_group("notice", "tell", "종이 울린다. 고블린이 마을에 쳐들어왔다!")


## 싸울 줄 모르는 사람은 집으로 달아난다
func _send_home() -> void:
	for node in get_tree().get_nodes_in_group("errands"):
		var errand := node as PersonErrand
		if errand == null or errand.owner.get("who") in _fight or not errand.owner.visible or not errand.is_set() or errand._talk.harm.is_out() or Place.is_indoors(errand.owner.global_position):
			continue
		errand._talk.stop_short()
		errand.flee(LONGEST * 0.5)


func _process(delta: float) -> void:
	if _ended or not began:
		return
	_time += delta
	_toll(delta)
	_next -= delta
	if _left > 0 and _next <= 0.0:
		_next = randf_range(0.8, 2.2)
		_send()
	_call -= delta
	if _call <= 0.0:
		_call = 1.0
		_rally()
		_pair()
	for who: String in _guests:
		_guests[who].fight(delta)
	if _left == 0 and _raiders.is_empty() or _time > LONGEST or Day.part == 3 and Day.through() > 0.3:
		close()


func _toll(delta: float) -> void:
	_ring_in -= delta
	if _rings > 0 and _ring_in <= 0.0:
		_rings -= 1
		_ring_in = 0.95
		_bell.pitch_scale = randf_range(0.985, 1.01)
		_bell.play()


## 고블린 하나가 마을로 들어온다. 플레이어가 보고 있지 않은 길로 온다
func _send() -> void:
	_left -= 1
	var from: Vector3 = WAYS[0]
	var eye: Vector3 = _player.global_position
	if not Place.is_indoors(eye) and eye.distance_to(from) < 24.0 or _left % 3 == 2 and eye.distance_to(WAYS[1]) > 26.0:
		from = WAYS[1]
	var one := Raider.new("goblin")
	one.band = _band
	_band.add_child(one)
	from += Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
	from.y = _ground(from)
	one.setup(["club", "cleaver"].pick_random(), randf(), from, 0.0)
	var stall: Array = STALLS[(_left + Day.count) % STALLS.size()]
	one.goal = stall[0] + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	one.look = stall[1]
	one.way_out = from
	one.gone.connect(_on_gone.bind(one))
	one.escaped.connect(func() -> void: stolen += 1)
	_raiders.append(one)


func _ground(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 3, at.z), Vector3(at.x, -8, at.z)))
	return hit.position.y if hit else 0.0


func _on_gone(dead: bool, one: Raider) -> void:
	_raiders.erase(one)
	if dead:
		slain += 1
		if one.last_by == "player":
			helped += 1


## 싸울 줄 아는 사람들이 나온다
func _rally() -> void:
	for who: String in _fight:
		if _guests.has(who) and _guests[who].errand.guest == _guests[who]:
			continue
		if _guests.has(who):         # 다쳐서 물러났다
			if who not in _hurt:
				_hurt.append(who)
			continue
		var talk: PersonTalk = get_tree().get_first_node_in_group(who)
		if talk == null or not Village.is_well(who):
			continue
		var errand: PersonErrand = talk.owner.get_node("Errand")
		if not errand.can_come():
			continue
		var guest := Defender.new(who, "fight", {at = [0.4 - 1.6 * _guests.size(), 21.6], look = [0.0, 9.0]})
		guest.raid = self
		guest.might = _fight[who]
		_guests[who] = guest
		guest.pace = 2.4
		var goal := Guest.spot(guest.place.at)
		guest.call_in(errand, errand._is_unseen(goal) and (not talk.owner.visible or errand._is_unseen(talk.owner.global_position)))


## 고블린과 주민을 짝지어 준다
func _pair() -> void:
	for who: String in _guests:
		var guest: Defender = _guests[who]
		if guest.errand.guest != guest:
			continue
		guest.foe = null
		var best := 9.0
		for one in _raiders:
			var away := one.global_position.distance_to(guest.body.owner.global_position)
			if away < best and not one.is_out() and (one.foe == null or one.foe == guest):
				best = away
				guest.foe = one
		if guest.foe != null and best < 5.0 and guest.foe.state == "idle":
			guest.foe.foe = guest


func raiders() -> Array[Raider]:
	return _raiders


## 싸움이 끝났다
func close() -> void:
	if _ended:
		return
	_ended = true
	for one in _raiders:
		one.queue_free()
	_raiders.clear()
	for who: String in _guests:
		var guest: Guest = _guests[who]
		if guest.errand.guest == guest:
			guest.errand.dismiss()
			guest.errand.go_back()
			if helped > 0:
				Bonds.shift(who, 2.0)
	_guests.clear()
	Memory.risky = false
	var how := "won" if stolen <= 1 else "lost"
	Happenings.finish(how, {stolen = stolen, slain = slain, helped = helped, hurt = _hurt})
	var words := "고블린이 모두 물러갔다. 잃은 것은 없다." if stolen == 0 else "고블린이 물러갔다. 바구니 하나를 빼앗겼다." if stolen == 1 else "고블린이 바구니 %s를 지고 달아났다. 광장이 엉망이다." % ("둘" if stolen == 2 else "%d개" % stolen)
	get_tree().call_group("notice", "tell", words)
	if helped > 0:
		Purse.gain(THANKS)
		get_tree().call_group("notice", "tell", "함께 싸운 값이라며 로타르가 동전 %s 닢을 쥐여 준다." % Purse.words(THANKS) if Village.is_well("lothar") else "이웃들이 함께 싸운 값으로 동전 %s 닢을 모아 주었다." % Purse.words(THANKS))


## 잠들었거나 자리를 떠난 사이에 밤이 지나갔다
func pass_by() -> void:
	if not _ended:
		stolen = maxi(stolen, 2 + randi_range(0, 1))
		close()


func _exit_tree() -> void:
	if began and not _ended:
		Memory.risky = false
	for who: String in _guests:
		var guest: Guest = _guests[who]
		if is_instance_valid(guest.errand) and guest.errand.guest == guest:
			guest.errand.dismiss()
