class_name Steed
extends Node3D
## 빌려 타는 말 하누스. 발터의 허락, 올라타기, 세워 두기, 휘파람, 밤사이 집으로 돌아가는 일을 맡는다.
## 풀밭에 있는 동안에는 Animals가 돌보고, 한 번 타고 나면 풀밭으로 돌아갈 때까지 여기서 돌본다.

const FEE := 3                   ## 하루 빌리는 값(닢)
const CALL := [9.0, 170.0]       ## 휘파람을 불 수 있는 거리
const TIED := 3.4                ## 가로대에서 이 안에 내리면 매어 둔다
const HOME := 26.0               ## 풀밭에서 이보다 멀리 두고 자면 혼자 돌아간다
## 말을 매는 가로대: [자리, 보는 쪽(도)]
const RAILS := [[Vector3(-8.2, 0, -44.5), 96.0], [Vector3(-12.5, -5.55, -143.6), 78.0], [Vector3(-146.6, 0, -57.2), 20.0]]

static var here: Steed

var free := false                ## 언제든 타도 좋다고 했다
var lent := -1                   ## 하루 빌린 날
var horse: Creature              ## 데리고 나온 말. 풀밭에 있으면 null
var tied := false
var has_called := false          ## 휘파람을 불어 보았다
var rode := false                ## 한 번이라도 타 보았다
var _away: Array = []            # 저장된 자리 [x, y, z, 방향]
var _spot: Spot
var _player: Node3D
var _day := -1
var _look := 0.0
var _coming := false
var _lost := false               # 달려올 길이 없다
var _whistle: Button
var _sound := AudioStreamPlayer.new()
var _choosing := false


func _ready() -> void:
	name = "Steed"
	here = self
	add_to_group("steed")
	add_to_group("beside_choices")
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_whistle = UiStyle.button("휘파람")
	_whistle.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_whistle.offset_left = UiStyle.MARGIN
	_whistle.offset_right = UiStyle.MARGIN + 92
	_whistle.offset_top = 58
	_whistle.offset_bottom = 100
	_whistle.visible = false
	_whistle.pressed.connect(call_horse)
	Coach.mark(_whistle, "whistle")
	layer.add_child(_whistle)
	add_child(layer)
	_build_rails.call_deferred()
	Memory.keep(self, "steed")


func remember() -> Dictionary:
	var at := _away
	if horse != null:
		var p := horse.global_position
		at = [p.x, p.y, p.z, horse.heading()]
	return {free = free, lent = lent, tied = tied, rode = rode, away = at.duplicate(), day = _day}


func recall(kept: Dictionary) -> void:
	free = kept.get("free", false)
	lent = int(kept.get("lent", -1))
	tied = kept.get("tied", false)
	rode = kept.get("rode", false)
	_away = kept.get("away", []).duplicate()
	_day = int(kept.get("day", -1))


func make_room(choosing: bool) -> void:
	_choosing = choosing


## 풀밭에 없는가
func is_out() -> bool:
	return horse != null or not _away.is_empty()


func is_allowed() -> bool:
	if not Village.is_alive("valter"):       # 주인이 없으면 하누스가 정한다
		var animals := _animals()
		return free or animals != null and animals.is_friend("horse")
	return free or lent == Day.count


## 데리고 나온 말이 있는 자리. 풀밭에 있으면 INF
func place() -> Vector3:
	return horse.global_position if horse != null else Vector3(_away[0], _away[1], _away[2]) if not _away.is_empty() else Vector3.INF


# ---------------------------------------------------------------- 허락

func lend(for_good: bool) -> void:
	if for_good:
		free = true
	else:
		lent = Day.count
	var home := _at_home()
	if home != null:
		home.body.saddle_up()


func _animals() -> Animals:
	return get_tree().get_first_node_in_group("animals")


func _at_home() -> Creature:
	var animals := _animals()
	return animals.one("horse") if animals != null else null


## 풀밭의 말에 올라탈 자리를 단다. Animals가 말을 꺼낼 때 부른다
func fit(one: Creature) -> void:
	_spot = Spot.new(Vector3(0, 1.25, -0.10), 2.6, _label.bind(one))
	_spot.used.connect(_mount.bind(one))
	one.add_child(_spot)
	if is_allowed():
		one.body.saddle_up()


func _label(one: Creature) -> String:
	if _player == null or _coming or one.held or one.scared > 0.0 or not one.visible or not _player.riding.can_mount():
		return ""
	return "하누스에 올라타기" if is_allowed() or horse != null else "하누스를 몰래 타기"


func _mount(one: Creature) -> void:
	if one.held:
		return
	if horse == null:
		if not is_allowed():
			_steal(one.global_position)
		horse = one
		_animals().let_go("horse")
		one.reparent(self)
		one.plan = _idle
	_away = []
	tied = false
	one.visible = true
	_player.riding.mount(one)
	if not rode:
		rode = true
		get_tree().call_group("notebook", "learn", "ride")


## 허락 없이 끌고 나간다. 농부네 식구가 보면 발터의 마음이 상한다
func _steal(at: Vector3) -> void:
	var seen := Village.witnesses(at, "").filter(func(who: String) -> bool: return who == "valter" or who in Ties.family("valter"))
	if seen.is_empty():
		get_tree().call_group("notice", "tell", "하누스를 몰래 끌고 나왔다. 들키기 전에 돌려놓자.")
		return
	for who: String in seen:
		Bonds.annoy(who)
	Bonds.shift("valter", -2.0)
	get_tree().call_group("notice", "tell", "농부네 식구가 보고 있었다. 발터에게 먼저 물어볼 걸 그랬다.")
	if "valter" in seen:
		get_tree().call_group("valter", "remark_on", "horse_caught")


# ---------------------------------------------------------------- 세워 둔 동안

func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_player.riding.left.connect(_on_left)
	delta = minf(delta, 0.05)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_mind()
	if horse != null and horse.visible and not horse.ridden:
		horse.live(delta, _player.global_position)


func _idle(_from: Vector3) -> void:
	var dice := randf()
	if dice < 0.45 and not tied and Riding.floor_at(horse.global_position) == "earth":
		horse.stay("graze", randf_range(7.0, 15.0))
	else:
		horse.stay("stand", randf_range(4.0, 9.0))
		if horse.global_position.distance_to(_player.global_position) < 12.0:
			horse.watch(_player, 4.0)
		if dice > 0.8:
			horse.say("snort_%d" % randi_range(1, 3), -4.0)


func _mind() -> void:
	if _day != Day.count and not _player.riding.is_on():
		if _day >= 0 and is_out() and not tied and place().distance_to(Animals.PASTURE[0]) > 4.0 and place().distance_to(_player.global_position) > HOME:
			_go_home(place().distance_to(Animals.PASTURE[0]) > HOME)
		_day = Day.count
	elif _day < 0:
		_day = Day.count
	var home := _at_home()
	if home != null and home.body.tack != null and not is_allowed() and not home.held:      # 빌린 날이 지났다
		home.body.unsaddle()
	if horse == null and not _away.is_empty() and place().distance_to(_player.global_position) < 60.0:
		_bring()
	elif horse != null and not horse.ridden and not _coming:
		var near := horse.global_position.distance_to(_player.global_position) < 70.0
		horse.visible = near
		horse.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if near and not is_allowed() and horse.global_position.distance_to(Animals.PASTURE[1]) < 7.5 and horse.global_position.distance_to(_player.global_position) > 9.0:
			_go_home(false)
	_whistle.visible = _can_call() and not _choosing


## 저장해 둔 자리에 다시 세운다
func _bring() -> void:
	var one := Creature.make("horse", "horse")
	add_child(one)
	horse = one
	one.put(Vector3(_away[0], _away[1], _away[2]), _away[3])
	one.plan = _idle
	_away = []
	fit(one)
	_animals().fit_head(one)
	one.body.saddle_up()


func _go_home(told: bool) -> void:
	if horse != null:
		horse.queue_free()
		horse = null
	_away = []
	tied = false
	if told:
		get_tree().call_group("notice", "tell", "하누스는 밤사이 혼자 풀밭으로 돌아갔다.")


func _on_left() -> void:
	if horse == null:
		return
	tied = false
	for rail: Array in RAILS:
		if Vector2(rail[0].x - horse.global_position.x, rail[0].z - horse.global_position.z).length() < TIED:
			tied = true
			get_tree().call_group("notice", "tell", "가로대에 고삐를 매었다. 하룻밤 두어도 기다린다.")
	horse.stay("stand", 4.0)


# ---------------------------------------------------------------- 휘파람

func _can_call() -> bool:
	if not is_out() or _coming or _player.riding.is_on() or _player.is_working() or _player.wounds.fallen or Spot.hushed:
		return false
	var at := _player.global_position
	var gap := at.distance_to(place())
	return gap > CALL[0] and gap < CALL[1] and not Place.is_indoors(at) and not (at.x < Mountain.WEST and at.x < Riding.SUMMIT)


## 휘파람을 알려 줄 만큼 말과 떨어졌는가
func is_calling_far() -> bool:
	return _whistle.is_visible_in_tree() and place().distance_to(_player.global_position) > 25.0


## 휘파람을 불면 어디선가 달려온다
func call_horse() -> void:
	if not _can_call():
		return
	_sound.stream = load("res://beasts/sounds/whistle.ogg")
	_sound.pitch_scale = randf_range(0.97, 1.03)
	_sound.volume_db = -5.0
	_sound.play()
	has_called = true
	if horse == null:
		_bring()
	_coming = true
	tied = false
	await get_tree().create_timer(1.5).timeout
	if horse == null or _player.riding.is_on():
		_coming = false
		return
	for i in 4:
		if await _run_in() or horse == null:
			break
		if i == 0 and _lost:
			break
	if horse != null:
		if _lost:
			get_tree().call_group("notice", "tell", "멀리서 울음소리만 들린다. 여기까지는 올 길이 없는 모양이다.")
		else:
			horse.stay("stand", 6.0)
			horse.watch(_player, 6.0)
			horse.say("nicker_%d" % randi_range(1, 2), 0.0)
	_coming = false


## 한 번 달려온다. 곁에 닿았으면 참. 길이 막혀 멈췄으면 거짓
func _run_in() -> bool:
	var way := _way_in()
	_lost = way.is_empty()
	if way.is_empty():
		return false
	horse.visible = true
	horse.process_mode = Node.PROCESS_MODE_INHERIT
	if horse.global_position.distance_to(way[0]) > 6.0:
		horse.put(way[0], atan2(way[1].x - way[0].x, way[1].z - way[0].z))
	horse.say("neigh_%d" % randi_range(1, 2), 3.0)
	horse.go([way[1]], 1.0)
	var wait := 0.0
	while horse != null and horse.is_going() and wait < 9.0:
		wait += get_process_delta_time()
		if horse.global_position.distance_to(way[1]) < 5.0:
			horse.slow_down()
		await get_tree().process_frame
	return horse != null and horse.global_position.distance_to(_player.global_position) < 5.5


## 달려올 길: [보이지 않는 곳, 플레이어 곁]. 없으면 빈 배열
func _way_in() -> Array[Vector3]:
	var at := _player.global_position
	var back := _player.global_basis.z * Vector3(1, 0, 1)
	var from := horse.global_position
	if from.distance_to(at) < 34.0 and absf(from.y - at.y) < 2.5:
		var to := at + (from - at).normalized() * 2.6
		if _is_open(from, to):
			return [from, Vector3(to.x, _ground(to), to.z)]
	for far: float in [30.0, 22.0, 15.0]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.1, -2.1, 2.7, -2.7, PI]:
			var way := (back.normalized()).rotated(Vector3.UP, turn)
			var start := at + way * far
			start.y = _ground(start)
			var stop := at + way.rotated(Vector3.UP, 0.25) * 2.6
			stop.y = _ground(stop)
			if is_finite(start.y) and is_finite(stop.y) and absf(stop.y - at.y) < 0.9 and absf(start.y - at.y) < far * 0.35 and not Place.is_indoors(start) and _is_open(start, stop):
				return [start, stop]
	return []


func _is_open(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var side := (to - from).normalized().cross(Vector3.UP) * 0.42
	for lean: Vector3 in [side + Vector3(0, 0.95, 0), Vector3(0, 0.95, 0) - side, Vector3(0, 0.42, 0)]:
		var query := PhysicsRayQueryParameters3D.create(from + lean, to + lean)
		query.exclude = [_player.get_rid(), horse.solid.get_rid()]
		if space.intersect_ray(query):
			return false
	var gap := from.distance_to(to)
	for i in range(1, int(gap / 2.0)):                       # 중간에 꺼진 데가 없는가
		var mid := from.lerp(to, i * 2.0 / gap)
		var low := _ground(mid)
		if not is_finite(low) or absf(low - mid.y) > 1.2:
			return false
	return true


func _ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 9.0, 0), at - Vector3(0, 12.0, 0))
	query.exclude = [_player.get_rid()] + ([horse.solid.get_rid()] if horse != null else [])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit and hit.normal.y > 0.6 else NAN


# ---------------------------------------------------------------- 가로대

func _build_rails() -> void:
	for rail: Array in RAILS:
		var at: Vector3 = rail[0]
		var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 90.0 if at.x < Mountain.WEST else 6.0, at.z), Vector3(at.x, -20.0, at.z))
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit and at.y == 0.0:      # 도시 앞의 땅은 가까이 가야 놓여서 높이를 적어 둔다
			at = hit.position
		var node := Kit.piece("rail", "pen")
		add_child(node)
		node.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(rail[1])), at - Basis(Vector3.UP, deg_to_rad(rail[1])) * Vector3(0.95, 0, 0))
		var other := Kit.piece("rail", "pen")      # 기둥이 한쪽에만 있어 돌려서 하나 더 댄다
		other.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(1.9, 0, 0))
		node.add_child(other)
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			mesh.layers |= 2
			mesh.visibility_range_end = 60.0
		var solid := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(2.0, 1.2, 0.14)
		shape.position = Vector3(0.95, 0.6, 0)
		solid.add_child(shape)
		node.add_child(solid)
