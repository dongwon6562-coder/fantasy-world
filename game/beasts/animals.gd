class_name Animals
extends Node3D
## 마을과 숲의 동물들. 닭은 농부네 뒷마당, 말 하누스는 헛간 뒤 풀밭, 개 버찌는 틸의 곁, 고양이 생강은 마을 여기저기, 사슴은 숲에 산다.
## 먹이고 쓰다듬으면 정이 들어 반기고, 개는 친구가 되면 따라다닌다. 알은 아침마다 둥지에 놓인다.

const YARD := Rect2(47.0, 10.2, 8.4, 4.4)         ## 닭이 다니는 뒷마당(x, z)
const COOP := Vector3(48.1, 0, 11.0)
const COOP_YAW := 20.0
const NESTS := Vector3(52.9, 0, 15.12)
const NEST_GAP := 0.40
const GRAIN := Vector3(54.7, 0, 14.4)
const PASTURE := [Vector3(59.6, 0, 11.0), Vector3(58.0, 0, 7.8), Vector3(61.6, 0, 8.4), Vector3(58.2, 0, 13.2), Vector3(61.4, 0, 12.6)]
const TROUGH := Vector3(61.2, 0, 14.9)
## 새로 둘러친 울타리. 농부네 뒷마당의 모서리에서 밀밭 울타리까지
const RAILS: Array[Vector2] = [Vector2(56.2, 9.4), Vector2(56.2, 5.6), Vector2(63.8, 5.6), Vector2(63.8, 12.4)]
const BED := Vector3(52.7, 0, 23.0)               ## 버찌가 자는 짚자리
## 생강이 하루를 보내는 자리: [자리, 보는 방향, 하는 일, 때]
const SUNNY := [
	[Vector3(1.7, 0, 21.8), 0.3, "sit", [4, 5]], [Vector3(-3.7, 0, 17.2), -1.0, "lie", [5]], [Vector3(6.4, 0, 21.4), -1.5, "sit", [5, 0]],
	[Vector3(23.6, 0, 21.0), 0.6, "lie", [4, 0]], [Vector3(3.4, 0, 16.2), -0.8, "sit", [0, 1]], [Vector3(23.6, 0, 21.0), 0.6, "lie", [1, 2, 3]],
]
const MEADOW := Vector3(-8.0, 0, -79.0)
const WAKE := 48.0               ## 플레이어가 이 안에 오면 움직인다
const SHOW := 62.0
const FRIEND := 6.0
const FED := 2.0                 ## 먹이면 쌓이는 정
const PETTED := 1.0
const FEEDS := 2                 ## 하루에 이만큼 먹으면 배가 부르다
const KNEEL := {"dog": 0.86, "cat": 0.66}       ## 쪼그려 앉은 눈높이
const NAMES := {"horse": "하누스", "dog": "버찌", "cat": "생강", "deer": "사슴", "fowl": "닭"}
const FOODS := {"horse": ["carrot", "apple", "turnip"], "dog": ["bread", "trout", "venison"], "cat": ["trout", "venison"], "deer": ["apple", "carrot", "berry"]}

var points := {}                 ## 이름: 쌓인 정
var fed := {}                    ## 이름: [날, 횟수]
var petted := {}                 ## 이름: 날
var taken := []                  ## 오늘 꺼낸 둥지
var egg_day := -1
var sprinkled := -9              ## 마지막으로 모이를 준 날
var allowed := false             ## 엘자가 달걀을 가져가도 좋다고 했다
var following := false           ## 버찌가 플레이어를 따라다닌다

var _herd := {}                  # 이름: Creature
var _spots := {}
var _files := {}                 # 읽는 중인 모형
var _busy := false
var _player: Node3D
var _look := 0.0
var _scatter: Node3D
var _scatter_left := 0.0
var _crowed := -1.0
var _trail: Array[Vector3] = []  # 플레이어가 지나온 자리. 버찌가 밟아 온다
var _fled := -99.0               # 사슴이 달아난 때(초)
var _time := 0.0
var _nest_floor := 0.0
var _eggs: Array[Node3D] = []
var _barked := -1                # 버찌가 늑대를 막아선 밤
var _apple: Node3D               # 사슴에게 내려놓은 먹이
var _apple_kind := ""
var _told := {}
var _here := {}                  # 저장할 때 있던 자리


func _ready() -> void:
	name = "Animals"
	add_to_group("animals")
	add_to_group("listeners")
	_build.call_deferred()
	Memory.keep(self, "animals")


func remember() -> Dictionary:
	var here := {}
	for who: String in ["dog", "cat", "horse"]:
		if _herd.has(who):
			var at: Vector3 = _herd[who].global_position
			here[who] = [at.x, at.y, at.z, _herd[who].heading()]
	return {points = points.duplicate(), fed = fed.duplicate(true), petted = petted.duplicate(), taken = taken.duplicate(), egg_day = egg_day, sprinkled = sprinkled,
			allowed = allowed, following = following, here = here, barked = _barked}


func recall(kept: Dictionary) -> void:
	points = kept.get("points", {}).duplicate()
	fed = {}
	for who: String in kept.get("fed", {}):
		fed[who] = [int(kept.fed[who][0]), int(kept.fed[who][1])]
	petted = {}
	for who: String in kept.get("petted", {}):
		petted[who] = int(kept.petted[who])
	taken = kept.get("taken", []).map(func(i: Variant) -> int: return int(i))
	egg_day = int(kept.get("egg_day", -1))
	sprinkled = int(kept.get("sprinkled", -9))
	allowed = kept.get("allowed", false)
	following = kept.get("following", false)
	_barked = int(kept.get("barked", -1))
	_here = kept.get("here", {})


# ---------------------------------------------------------------- 짓기

func _build() -> void:
	_player = get_tree().get_first_node_in_group("player")
	_prop("coop", COOP, COOP_YAW, Vector3(1.8, 1.5, 1.2))
	_nest_floor = _ground(NESTS)
	_prop("nests", NESTS, 180.0, Vector3(1.3, 0.55, 0.5))
	_prop("trough", TROUGH, 4.0, Vector3(1.4, 0.6, 0.45))
	_prop("bed", BED, 30.0)
	var tub := Kit.piece("bucket", "loads")
	_set_down(tub, GRAIN, 0.0)
	var grain := Kit.piece("grain", "pen")
	_set_down(grain, GRAIN, 0.0)
	grain.position.y += 0.20
	_fence()
	var spot := Spot.new(GRAIN + Vector3(0, _ground(GRAIN) + 0.3, 0), 1.9, _grain_label)
	spot.used.connect(_sprinkle)
	add_child(spot)
	for i in 3:
		var egg := Kit.piece("egg%d" % i, "pen")
		add_child(egg)
		egg.global_position = _nest(i) + Vector3(0.03 * (i - 1), 0.10, 0.02)
		egg.rotation = Vector3(0.1, i * 1.3, 0)
		_show_far(egg, 14.0)
		_eggs.append(egg)
		var nest := Spot.new(_nest(i) + Vector3(0, 0.14, -0.05), 1.9, _egg_label.bind(i))
		nest.used.connect(_take_egg.bind(i))
		add_child(nest)
	_refresh_eggs()


func _nest(i: int) -> Vector3:
	return Vector3(NESTS.x + (i - 1) * NEST_GAP, _nest_floor, NESTS.z)


func _prop(piece: String, at: Vector3, yaw: float, box := Vector3.ZERO) -> void:
	var node := Kit.piece(piece, "pen")
	_set_down(node, at, yaw)
	if box != Vector3.ZERO:
		var solid := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box
		shape.position.y = box.y * 0.5
		solid.add_child(shape)
		node.add_child(solid)


func _set_down(node: Node3D, at: Vector3, yaw: float) -> void:
	add_child(node)
	node.global_position = Vector3(at.x, _ground(at), at.z)
	node.rotation.y = deg_to_rad(yaw)
	_show_far(node, 55.0)


func _show_far(node: Node3D, far: float) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = far
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if far > 20.0 and not String(mesh.name).contains("straw") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fence() -> void:
	var solid := StaticBody3D.new()
	solid.add_to_group("hurdle")      # 말을 타고 뛰어넘을 수 있다
	add_child(solid)
	for i in RAILS.size() - 1:
		var a := RAILS[i]
		var b := RAILS[i + 1]
		var n := roundi(a.distance_to(b) / 1.9)
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			var from := Vector3(p.x, _ground(Vector3(p.x, 0, p.y)), p.y)
			var to := Vector3(q.x, _ground(Vector3(q.x, 0, q.y)), q.y)
			var rail := Kit.piece("rail", "pen")
			_set_down(rail, from, 0.0)
			var way := (to - from) / 1.9
			rail.global_basis = Basis(way, Vector3.UP, way.normalized().cross(Vector3.UP).normalized())
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3(from.distance_to(to) + 0.1, 3.0, 0.12)
			solid.add_child(shape)
			shape.global_position = (from + to) * 0.5 + Vector3(0, 1.3, 0)
			shape.rotation.y = -atan2(to.z - from.z, to.x - from.x)


func _ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 1.7, at.z), Vector3(at.x, -14, at.z))
	for i in 4:                         # 사람과 다른 동물은 땅이 아니다
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			break
		if not hit.collider is CharacterBody3D and not hit.collider is AnimatableBody3D:
			return hit.position.y
		query.exclude = query.exclude + [hit.rid]
	return 0.0


# ---------------------------------------------------------------- 불러오기와 치우기

## 이름, 종류, 털빛, 처음 자리
func _who() -> Array:
	return [
		["hen_0", "hen", "", Vector3(51.6, 0, 12.4)], ["hen_1", "hen", "white", Vector3(50.0, 0, 11.6)], ["hen_2", "hen", "black", Vector3(53.0, 0, 11.2)], ["hen_3", "hen", "", Vector3(49.6, 0, 13.4)],
		["cock", "cock", "", Vector3(51.0, 0, 11.0)], ["chick_0", "chick", "", Vector3(51.9, 0, 12.7)], ["chick_1", "chick", "", Vector3(51.4, 0, 12.8)], ["chick_2", "chick", "", Vector3(51.8, 0, 12.1)], ["chick_3", "chick", "", Vector3(51.3, 0, 12.2)],
		["horse", "horse", "", PASTURE[0]], ["dog", "dog", "", BED + Vector3(0.2, 0, 0.6)], ["cat", "cat", "", SUNNY[0][0]],
		["stag", "stag", "", MEADOW], ["doe_0", "doe", "", MEADOW + Vector3(2.4, 0, -1.2)], ["doe_1", "doe", "", MEADOW + Vector3(-2.2, 0, -2.0)],
	]


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if _player == null:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_gather_near()
		_mind_day()
	if not visible:
		return
	_leave_trail()
	_scatter_left = maxf(_scatter_left - delta, 0.0)
	if _scatter_left == 0.0 and _scatter != null:
		_scatter.queue_free()
		_scatter = null
	var eye := _player.global_position
	for who: String in _herd:
		var one: Creature = _herd[who]
		if one.visible:
			one.live(delta, eye)
			if one.kind in ["hen", "cock", "chick"]:
				_step_aside(one)


## 가까운 동물을 꺼내고 먼 동물은 재운다. 모형은 뒤에서 읽어 둔다
func _gather_near() -> void:
	var eye := _player.global_position
	for row: Array in _who():
		var who: String = row[0]
		if who == "horse" and Steed.here.is_out():      # 누가 타고 나갔다
			continue
		var home := _haunt(who, row[3])
		var one: Creature = _herd.get(who)
		var away := Vector2(eye.x - home.x, eye.z - home.z).length() if one == null else Vector2(eye.x - one.global_position.x, eye.z - one.global_position.z).length()
		if one == null:
			if away < SHOW and _is_loaded(row[1]) and _is_out(who):
				_bring(row, home)
				return                       # 한 번에 하나씩 꺼내 끊기지 않게 한다
			continue
		var near := away < WAKE and _is_out(who)
		if near and not one.visible:
			if Vector2(one.global_position.x - home.x, one.global_position.z - home.z).length() > 14.0 and not (who == "dog" and following):
				one.put(Vector3(home.x, _ground(home), home.z), randf() * TAU)
			one.visible = true
			one.process_mode = Node.PROCESS_MODE_INHERIT
		elif not near and one.visible and (away >= WAKE + 6.0 or not _is_out(who)):
			one.visible = false
			one.process_mode = Node.PROCESS_MODE_DISABLED


func _is_loaded(kind: String) -> bool:
	var file := "res://beasts/models/%s.glb" % kind
	if not _files.has(kind):
		_files[kind] = false
		ResourceLoader.load_threaded_request(file)
	if not _files[kind]:
		_files[kind] = ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS
		return false
	return true


func _bring(row: Array, home: Vector3) -> void:
	var one := Creature.make(row[1], row[0], row[2])
	add_child(one)
	_herd[row[0]] = one
	var at := home
	var yaw := randf() * TAU
	if _here.has(row[0]):
		var kept: Array = _here[row[0]]
		at = Vector3(kept[0], kept[1], kept[2])
		yaw = kept[3]
		_here.erase(row[0])
		one.put(at, yaw)
	else:
		one.put(Vector3(at.x, _ground(at), at.z), yaw)
	one.plan = _next.bind(one)
	if row[1] == "horse":
		fit_head(one)
		Steed.here.fit(one)
	elif row[1] in ["dog", "cat", "doe", "stag"]:
		var spot := Spot.new(Vector3(0, one.TRAITS[row[1]].head * 0.7, one.nose() * 0.55), {"doe": 3.0, "stag": 3.0}.get(row[1], 2.3), _label.bind(one))
		spot.used.connect(_use.bind(one))
		one.add_child(spot)
		_spots[row[0]] = spot


## 말머리에 먹이고 쓰다듬는 자리를 단다
func fit_head(one: Creature) -> void:
	var spot := Spot.new(Vector3(0, one.TRAITS.horse.head * 0.86, one.nose() * 0.72), 2.9, _label.bind(one))
	spot.used.connect(_use.bind(one))
	one.add_child(spot)
	_spots["horse"] = spot


## 타고 나가는 말을 내어 준다
func let_go(who: String) -> void:
	_herd.erase(who)
	_spots.erase(who)
	_here.erase(who)


## 지금 있어야 할 곳
func _haunt(who: String, first: Vector3) -> Vector3:
	match who:
		"dog":
			if following:
				return _player.global_position + _player.global_basis.z * 1.3
			var till := _till()
			return till.global_position if till != null else BED
		"cat": return _sunny()[0]
	return first


## 지금 밖에 나와 있는가
func _is_out(who: String) -> bool:
	if who in ["stag", "doe_0", "doe_1"]:
		if _time - _fled < 100.0 and not (_herd.has(who) and _herd[who].visible):
			return false
		var lairs: Lairs = get_tree().get_first_node_in_group("lairs")
		return _player.global_position.z < Forest.GATE + 6.0 and (lairs == null or not lairs.is_there("meadow")) and not Weather.is_raining()
	if who.begins_with("hen") or who == "cock" or who.begins_with("chick"):
		return not _is_roosting() or _herd.has(who) and _herd[who].visible and not _herd[who].has_meta("inside")
	return true


func _is_roosting() -> bool:
	return Day.night > 0.5 or Weather.is_raining()


func allow_eggs() -> void:
	allowed = true


## 버찌가 플레이어를 따라와 그 곁에 있는가
func is_dog_with(at: Vector3) -> bool:
	return following and _herd.has("dog") and _herd.dog.visible and _herd.dog.global_position.distance_to(at) < 9.0


func one(who: String) -> Creature:
	return _herd.get(who)


# ---------------------------------------------------------------- 하루

func _next(from: Vector3, one_: Creature) -> void:
	match one_.kind:
		"hen", "cock", "chick": _next_fowl(from, one_)
		"horse": _next_horse(from, one_)
		"dog": _next_dog(from, one_)
		"cat": _next_cat(from, one_)
		_: _next_deer(from, one_)


## 뒷마당의 빈자리
func _in_yard(at: Vector3, one_: Creature) -> Vector3:
	at.x = clampf(at.x, YARD.position.x, YARD.end.x)
	at.z = clampf(at.z, YARD.position.y, YARD.end.y)
	for block: Array in [[COOP, 1.35], [NESTS, 0.95], [GRAIN, 0.4]]:
		var away := Vector2(at.x - block[0].x, at.z - block[0].z)
		if away.length() < block[1]:
			away = (away if away.length() > 0.01 else Vector2.RIGHT).normalized() * block[1]
			at.x = block[0].x + away.x
			at.z = block[0].z + away.y
	at.y = one_.global_position.y
	return at


func _ramp() -> Vector3:
	return COOP + Vector3(0.0, 0, 1.85).rotated(Vector3.UP, deg_to_rad(COOP_YAW))


## 발판을 밟고 닭장 안으로 들어간다
func _climb_in(one_: Creature) -> void:
	one_.held = true
	var door := Vector3(COOP.x, one_.global_position.y, COOP.z) + Vector3(0, 0, 0.35).rotated(Vector3.UP, deg_to_rad(COOP_YAW))
	one_.stay("stand", 9.0, atan2(door.x - one_.global_position.x, door.z - one_.global_position.z))
	await get_tree().create_timer(randf_range(0.6, 2.4)).timeout
	one_.lift = 0.5
	one_.pace_to(door, 1.6)
	await get_tree().create_timer(1.7).timeout
	one_.lift = 0.0
	one_.held = false
	one_.set_meta("inside", true)
	one_.stay("stand", 1.0)


func _next_fowl(from: Vector3, one_: Creature) -> void:
	var here := one_.global_position
	if one_.scared > 0.0 and from.is_finite():
		var away := here - from if here.distance_to(from) > 0.1 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		away.y = 0.0
		one_.go([_in_yard(here + away.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)) * randf_range(1.6, 3.4), one_)], 1.0)
		one_.body.wag = 1.0
		if one_.kind == "chick":
			one_.say("cheep_%d" % randi_range(1, 5), 2.0)
		elif not one_.is_saying():
			one_.say("squawk_%d" % randi_range(1, 2), 0.0, 1.0)
		return
	one_.body.wag = 0.0
	if one_.has_meta("inside") and not _is_roosting():
		one_.remove_meta("inside")
	if _is_roosting():
		if here.distance_to(Vector3(_ramp().x, here.y, _ramp().z)) < 0.7:
			_climb_in(one_)
		else:
			one_.go([_in_yard(_ramp() + Vector3(randf_range(-0.2, 0.2), 0, 0), one_)], 0.35)
		return
	if _scatter_left > 0.0:
		var at := _scatter.global_position + Vector3(randf_range(-0.42, 0.42), 0, randf_range(-0.42, 0.42))
		if here.distance_to(_scatter.global_position) > 0.75:
			one_.go([_in_yard(at, one_)], 0.8)
		else:
			one_.stay("graze", randf_range(3.0, 6.0), atan2(_scatter.global_position.x - here.x, _scatter.global_position.z - here.z))
		return
	if one_.kind == "chick":             # 어미 곁을 떠나지 않는다
		var mother: Creature = _herd.get("hen_0")
		if mother != null and here.distance_to(mother.global_position) > 0.75:
			one_.go([_in_yard(mother.global_position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), one_)], clampf(here.distance_to(mother.global_position) * 0.4, 0.2, 1.0))
		elif randf() < 0.45:
			one_.go([_in_yard(here + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), one_)], 0.15)
		else:
			one_.stay(["graze", "stand"].pick_random(), randf_range(0.8, 3.0), randf() * TAU)
		if randf() < 0.3:
			one_.say("cheep_%d" % randi_range(1, 5), -8.0)
		return
	if one_.kind == "hen" and randf() < 0.22:
		one_.say("cluck_%d" % randi_range(1, 5), -7.0)
	var dice := randf()
	if dice < 0.42:
		one_.stay("graze", randf_range(3.0, 7.0))
	elif dice < 0.58:
		one_.stay("stand", randf_range(2.0, 6.0))
	elif dice < 0.64 and one_.kind == "hen" and one_.id != "hen_0":
		one_.stay("lie", randf_range(10.0, 25.0))
	else:
		one_.go([_in_yard(here + Vector3(randf_range(-2.2, 2.2), 0, randf_range(-1.6, 1.6)), one_)], 0.0)


## 사람이 다가오면 종종걸음으로 비킨다
func _step_aside(one_: Creature) -> void:
	if one_.scared > 0.0 or _player.is_working() or _busy:
		return
	var gap := one_.global_position - _player.global_position
	gap.y = 0.0
	var rush := Vector2(_player.velocity.x, _player.velocity.z).length()
	if gap.length() < (1.5 if rush > 2.4 else 0.55 if rush > 0.3 else 0.0) * (0.6 if points.get("fowl", 0.0) >= FRIEND else 1.0):
		if rush > 2.4:
			one_.bolt(_player.global_position, 1.2)
		else:
			one_.scared = 0.6
			one_.go([_in_yard(one_.global_position + gap.normalized() * 1.0, one_)], 0.45)


func _next_horse(from: Vector3, one_: Creature) -> void:
	var here := one_.global_position
	if one_.scared > 0.0 and from.is_finite():
		one_.say("neigh_%d" % randi_range(1, 2), 2.0)
		var others := PASTURE.filter(func(at: Vector3) -> bool: return Vector2(at.x - here.x, at.z - here.z).length() > 2.5)
		var far: Vector3 = others[0]
		for at: Vector3 in others:
			if Vector2(at.x - from.x, at.z - from.z).length() > Vector2(far.x - from.x, far.z - from.z).length():
				far = at
		one_.go([far], 0.7)
		return
	var gap := here.distance_to(_player.global_position)
	if points.get("horse", 0.0) >= FRIEND and gap < 11.0 and gap > 3.2 and randf() < 0.5 and _in_pasture(_player.global_position):
		one_.go([one_.reach_spot(_player.global_position, 0.9)], 0.05)      # 친구가 오면 다가온다
		one_.say("nicker_%d" % randi_range(1, 2), 0.0)
		return
	var dice := randf()
	if Day.night > 0.6:
		one_.stay("stand" if dice < 0.75 else "lie", randf_range(20.0, 50.0))
	elif dice < 0.50:
		one_.stay("graze", randf_range(8.0, 18.0))
	elif dice < 0.66:
		one_.stay("stand", randf_range(4.0, 9.0))
		if gap < 14.0:
			one_.watch(_player, 4.0)
		if randf() < 0.5:
			one_.say("snort_%d" % randi_range(1, 3), -3.0)
	else:
		var at: Vector3 = PASTURE.pick_random() + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		if one_.is_clear(here, at):
			one_.go([at], 0.0)


func _in_pasture(at: Vector3) -> bool:
	return at.x > 56.2 and at.x < 63.8 and at.z > 5.6 and at.z < 16.2


func _till() -> Node3D:
	var talk: Node = get_tree().get_first_node_in_group("till")
	if talk == null or not talk.owner.visible or talk.harm.is_out() or Place.is_indoors(talk.owner.global_position):
		return null
	return talk.owner


func _next_dog(from: Vector3, one_: Creature) -> void:
	var here := one_.global_position
	one_.body.wag = 0.0
	if one_.scared > 0.0 and from.is_finite():
		one_.say("yelp", -4.0, 1.35)
		var away := here - from
		away.y = 0.0
		var to := here + away.normalized() * 5.0
		one_.go([to if one_.is_clear(here, to) else here - away.normalized() * 0.4], 1.0)
		return
	var wolf: Wolf = get_tree().get_first_node_in_group("wolf")
	if wolf != null and wolf.is_here() and wolf.global_position.distance_to(here) < 26.0:
		if following and wolf.is_hunting() and wolf.global_position.distance_to(here) < 9.0 and _barked != Day.count and wolf.state == "prowl":
			_barked = Day.count             # 하룻밤에 한 번, 늑대를 막아서서 물러나게 한다
			wolf.blow(here, 0.7)
			get_tree().call_group("notice", "tell", "버찌가 늑대를 막아서며 짖는다!")
		one_.say("bark_%d" % randi_range(1, 4), 6.0)
		one_.stay("stand", randf_range(0.35, 0.8), atan2(wolf.global_position.x - here.x, wolf.global_position.z - here.z))
		return
	if following:
		_follow_player(one_)
		return
	var till := _till()
	var gap := here.distance_to(_player.global_position)
	if points.get("dog", 0.0) >= 3.0 and gap < 9.0 and petted.get("dog", -1) != Day.count and one_.is_clear(here, _player.global_position):
		if gap > 1.9:                       # 아는 사람을 보면 달려와 반긴다
			one_.go([one_.reach_spot(_player.global_position, 0.7)], 0.45)
		else:
			one_.watch(_player, 3.0)
			one_.body.wag = 1.0
			one_.stay("stand", 2.0, atan2(_player.global_position.x - here.x, _player.global_position.z - here.z))
		return
	if till == null:
		if here.distance_to(Vector3(BED.x, here.y, BED.z)) > 0.8:
			one_.go(SquareRoute.along(here, BED), 0.15)
		else:
			one_.stay("lie", randf_range(12.0, 30.0))
		return
	var far := here.distance_to(till.global_position)
	if far > 2.6:
		var beside := till.global_position + Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
		one_.go(_straight(beside) if far < 7.0 and one_.is_clear(here, beside) else SquareRoute.along(here, beside), clampf((far - 2.0) * 0.14, 0.05, 0.9))
		return
	one_.body.wag = 0.8 if randf() < 0.4 else 0.0
	one_.watch(till, 3.0)
	one_.stay("sit" if randf() < 0.6 else "stand", randf_range(1.2, 3.0), atan2(till.global_position.x - here.x, till.global_position.z - here.z))
	if randf() < 0.06:
		one_.say("bark_%d" % randi_range(1, 4), 0.0)


## 플레이어가 밟아 온 길을 그대로 따라온다. 실내에는 들어가지 않고 문밖에서 기다린다
func _follow_player(one_: Creature) -> void:
	var here := one_.global_position
	var to := _player.global_position
	var gap := Vector2(to.x - here.x, to.z - here.z).length()
	if gap < 2.4 or Place.is_indoors(to):
		if Place.is_indoors(to) and not _trail.is_empty() and here.distance_to(_trail[-1]) > 1.6 and here.distance_to(_trail[-1]) < 30.0:
			one_.go(_along_trail(here), 0.4)
			return
		one_.watch(_player, 2.0)
		one_.body.wag = 0.7 if randf() < 0.5 else 0.0
		one_.stay("sit" if _player.velocity.length() < 0.3 and randf() < 0.8 else "stand", randf_range(0.8, 1.6))
		return
	if gap > 30.0:                          # 놓쳤으면 보이지 않는 뒤쪽에서 다시 나타난다
		for at in _trail:
			if at.distance_to(to) > 9.0 and at.distance_to(to) < 16.0 and _player.facing(at + Vector3.UP * 0.5) < 0.2:
				one_.put(at, one_.heading())
				return
	var fast := clampf((gap - 1.8) * 0.16, 0.04, 1.0)
	var beside := one_.reach_spot(to, 0.9)
	one_.go(_straight(beside) if gap < 6.0 and one_.is_clear(here, beside) else _along_trail(here), fast)


func _straight(to: Vector3) -> Array[Vector3]:
	return [to]


func _along_trail(here: Vector3) -> Array[Vector3]:
	var best := 0
	for i in _trail.size():
		if _trail[i].distance_to(here) < _trail[best].distance_to(here) - 0.1:
			best = i
	var way: Array[Vector3] = []
	for i in range(best + 1, mini(best + 9, _trail.size() - 1)):
		way.append(_trail[i])
	if way.is_empty() and not _trail.is_empty():
		way.append(_trail[-1])
	return way


func _leave_trail() -> void:
	var at := _player.global_position
	if Place.is_indoors(at):
		return
	if _trail.is_empty() or _trail[-1].distance_to(at) > 0.7:
		if not _trail.is_empty() and _trail[-1].distance_to(at) > 12.0:      # 자고 일어나거나 다른 곳으로 옮겨졌다
			_trail.clear()
		_trail.append(at)
		if _trail.size() > 60:
			_trail.pop_front()


func _sunny() -> Array:
	var open := SUNNY.filter(func(row: Array) -> bool: return Day.part in row[3])
	return open[Day.count % open.size()] if not open.is_empty() else SUNNY[0]


func _next_cat(from: Vector3, one_: Creature) -> void:
	var here := one_.global_position
	one_.body.wag = 0.0
	one_.body.purr = 0.0
	if one_.scared > 0.0 and from.is_finite():
		one_.go(SquareRoute.along(here, Vector3(-10.4, 0, 22.0) if here.x < 11.0 else Vector3(23.6, 0, 21.0)), 1.0)
		return
	var gap := here.distance_to(_player.global_position)
	if points.get("cat", 0.0) >= 3.0 and gap < 6.0 and petted.get("cat", -1) != Day.count and one_.is_clear(here, _player.global_position):
		one_.body.wag = 1.0                 # 꼬리를 세우고 다가온다
		if gap > 1.3:
			one_.go([one_.reach_spot(_player.global_position, 0.6)], 0.15)
			if randf() < 0.7:
				one_.say("meow_%d" % randi_range(1, 6), -3.0)
		else:
			one_.watch(_player, 3.0)
			one_.stay("stand", 2.0)
		return
	var row := _sunny()
	if here.distance_to(Vector3(row[0].x, here.y, row[0].z)) > 0.9:
		one_.go(SquareRoute.along(here, row[0]), 0.06)
		return
	one_.stay(row[2] if randf() < 0.8 else "sit", randf_range(8.0, 20.0), row[1])
	if gap < 7.0:
		one_.watch(_player, 5.0)
		if randf() < 0.35:
			one_.say("meow_%d" % randi_range(1, 6), -5.0)


# ---------------------------------------------------------------- 숲의 사슴

func _next_deer(from: Vector3, one_: Creature) -> void:
	var here := one_.global_position
	if one_.scared > 0.0:
		if from.is_finite() or not one_.is_going():
			var away := here - (from if from.is_finite() else _player.global_position)
			away.y = 0.0
			var way := away.normalized()
			for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
				var to := here + way.rotated(Vector3.UP, turn) * 11.0
				if one_.is_clear(here, to) and to.z < Forest.EDGE + 4.0:
					way = way.rotated(Vector3.UP, turn)
					break
			one_.go([here + way * 11.0], 1.0)
		return
	if _apple != null and one_.id != "stag" and _player.global_position.distance_to(_apple.global_position) > (5.0 if points.get("deer", 0.0) < 4.0 else 1.2):
		if here.distance_to(_apple.global_position) > one_.nose() + 0.5:
			one_.go([one_.reach_spot(_apple.global_position, 0.05)], 0.0)
		else:
			one_.stay("graze", 5.0, atan2(_apple.global_position.x - here.x, _apple.global_position.z - here.z))
			_eat_apple(one_)
		return
	var dice := randf()
	if dice < 0.6:
		one_.stay("graze", randf_range(5.0, 12.0))
	elif dice < 0.75:
		one_.stay("stand", randf_range(2.0, 5.0))
		one_.watch(_player, 2.5)
	else:
		var to := MEADOW + Vector3(randf_range(-6.0, 6.0), 0, randf_range(-5.0, 4.0))
		to.y = here.y
		if one_.is_clear(here, to):
			one_.go([to], 0.0)


## 뛰거나 가까이 오면 달아난다. 정이 들수록 곁을 내준다
func _mind_deer() -> void:
	var rush := Vector2(_player.velocity.x, _player.velocity.z).length()
	var trust: float = points.get("deer", 0.0)
	var limit := (17.0 if rush > 2.4 else 10.0 if rush > 0.3 else 6.0) - trust * 1.1
	for who: String in ["stag", "doe_0", "doe_1"]:
		var one_: Creature = _herd.get(who)
		if one_ == null or not one_.visible:
			continue
		var gap := one_.global_position.distance_to(_player.global_position)
		if one_.scared > 0.0:
			if gap > 34.0 and _player.facing(one_.global_position + Vector3.UP) < 0.75 or gap > 46.0:
				one_.visible = false
				one_.process_mode = Node.PROCESS_MODE_DISABLED
				_fled = _time
			else:
				one_.scared = 3.0
		elif gap < limit and not _busy:
			for other: String in ["stag", "doe_0", "doe_1"]:
				if _herd.has(other):
					_herd[other].bolt(_player.global_position, 6.0)
			_fled = _time
			return
		elif gap < limit * 1.5:
			one_.watch(_player, 2.0)


func _eat_apple(one_: Creature) -> void:
	var food := _apple
	_apple = null
	one_.say("graze_%d" % randi_range(1, 3), 2.0)
	await get_tree().create_timer(2.6).timeout
	if is_instance_valid(food):
		food.queue_free()
	_add("deer", FED)
	_note_feed("deer")
	_tell_once("deer", "사슴이 놓아둔 먹이를 먹었다. 조금은 나를 믿는 것 같다.")


# ---------------------------------------------------------------- 때에 맞는 일

func _mind_day() -> void:
	if egg_day != Day.count and Day.part >= 4:
		egg_day = Day.count
		taken = []
		_refresh_eggs()
	_mind_deer()
	var cock: Creature = _herd.get("cock")
	var early := Day.part == 3 and Day.through() > 0.35 or Day.part == 4 and Day.through() < 0.5
	if early and _time - _crowed > 17.0:            # 수탉은 동틀 녘부터 아침까지 운다
		_crowed = _time + randf_range(0.0, 14.0)
		if cock != null and cock.visible and _player.global_position.distance_to(cock.global_position) < 40.0:
			if cock.scared == 0.0 and not cock.is_going():
				cock.stay("stand", 3.2)
				cock.body.voice = 1.0
				get_tree().create_timer(2.75).timeout.connect(func() -> void: cock.body.voice = 0.0)
				get_tree().create_timer(0.25).timeout.connect(cock.say.bind("crow", 8.0))
		else:
			_crow_far()


var _far_voice: AudioStreamPlayer3D


func _crow_far() -> void:
	if _far_voice == null:
		_far_voice = AudioStreamPlayer3D.new()
		_far_voice.stream = load("res://beasts/sounds/crow_far.ogg")
		_far_voice.unit_size = 26.0
		_far_voice.max_distance = 180.0
		_far_voice.volume_db = -6.0
		_far_voice.bus = "Outside"
		add_child(_far_voice)
		_far_voice.global_position = COOP + Vector3(0, 1, 0)
	_far_voice.play()


## 불이 터지거나 바람이 몰아치는 소리에 놀란다
func hear(at: Vector3, loud: float) -> void:
	for who: String in _herd:
		var one_: Creature = _herd[who]
		if one_.visible and one_.global_position.distance_to(at) < loud:
			one_.bolt(at, 4.0)


## 칼을 휘두르면 곁의 동물이 달아나고 정이 떨어진다. 다치지는 않는다
func dread(at: Vector3) -> void:
	for who: String in _herd:
		var one_: Creature = _herd[who]
		if one_.visible and one_.global_position.distance_to(at) < 2.6:
			one_.bolt(at, 5.0)
			_add(_heart(one_), -2.0)
			if who == "dog":
				following = false


# ---------------------------------------------------------------- 먹이기와 쓰다듬기

func _heart(one_: Creature) -> String:
	return "deer" if one_.kind in ["doe", "stag"] else "fowl" if one_.kind in ["hen", "cock", "chick"] else one_.id


## 지금 있는 자리. 사슴과 닭은 늘 지내는 곳
func where_is(who: String) -> Vector3:
	match who:
		"deer": return MEADOW
		"fowl": return Vector3(YARD.get_center().x, 0, YARD.get_center().y)
	if who == "horse" and Steed.here.is_out():
		return Steed.here.place()
	if _herd.has(who):
		return _herd[who].global_position
	# 아직 모형을 읽는 중이면 늘 지내는 자리를 알려 준다
	return {"horse": PASTURE[0], "dog": BED, "cat": SUNNY[0][0]}.get(who, Vector3.INF)


func is_friend(who: String) -> bool:
	return points.get(who, 0.0) >= FRIEND


func _add(who: String, much: float) -> void:
	var was := is_friend(who)
	points[who] = clampf(points.get(who, 0.0) + much, -4.0, 20.0)
	if much > 0.0:
		get_tree().call_group("notebook", "learn", "beast")
	if is_friend(who) and not was:
		get_tree().call_group("notice", "tell", {"horse": "하누스와 친구가 되었다. 이제 멀리서도 나를 알아본다.", "dog": "버찌와 친구가 되었다. 이제 따라오라고 할 수 있다.",
				"cat": "생강과 친구가 되었다. 다리에 몸을 비빈다.", "deer": "사슴이 나를 무서워하지 않는다. 손을 뻗어도 될 것 같다.", "fowl": "닭들이 나를 보면 모여든다."}[who])


func _meals(who: String) -> int:
	return fed[who][1] if fed.has(who) and fed[who][0] == Day.count else 0


func _note_feed(who: String) -> void:
	fed[who] = [Day.count, _meals(who) + 1]


## 지금 줄 수 있는 먹이. 없으면 빈 글
func _food_for(who: String) -> String:
	if _meals(who) >= FEEDS:
		return ""
	for item: String in FOODS.get(who, []):
		if item == "bread":
			var held: Bread = _player.held_bread()
			if held != null and held.is_food():
				return item
		elif Bag.count(item) > 0 and not _player.is_holding():
			return item
	return ""


func _label(one_: Creature) -> String:
	if _busy or one_.scared > 0.0 or _player.is_working() or not one_.visible:
		return ""
	var who := _heart(one_)
	var food := _food_for(who)
	if who == "deer":
		if is_friend("deer") and one_.global_position.distance_to(_player.global_position) < 2.4:
			return "쓰다듬기" if not _player.is_holding() else ""
		return "%s 내려놓기" % Bag.name_of(food) if food and _apple == null and one_.kind == "doe" else ""
	if food:
		return "%s에게 %s 주기" % [NAMES[who], "빵" if food == "bread" else Bag.name_of(food)]
	if _player.is_holding():
		return ""
	if who == "dog" and is_friend("dog") and petted.get("dog", -1) == Day.count:
		return "여기서 헤어지기" if following else "따라오라고 하기"
	return "%s 쓰다듬기" % NAMES[who]


func _use(one_: Creature) -> void:
	if _busy:
		return
	var who := _heart(one_)
	var label := _label(one_)
	if label == "":
		return
	if label.ends_with("하기") and who == "dog":
		following = true
		one_.say("bark_%d" % randi_range(1, 4), 2.0)
		one_.body.wag = 1.0
		one_.stay("stand", 1.0)
		get_tree().call_group("notice", "tell", "버찌가 꼬리를 치며 따라나선다.")
	elif label.ends_with("헤어지기"):
		following = false
		one_.stay("sit", 2.0)
		get_tree().call_group("notice", "tell", "버찌가 아쉬운 듯 돌아본다. 집은 혼자서도 찾아간다.")
	elif label.ends_with("내려놓기"):
		_lay_down(_food_for(who))
	elif label.ends_with("주기"):
		_feed(one_, who, _food_for(who))
	else:
		_pet(one_, who)


## 플레이어 앞에 다가와 마주 서게 한다
func _come(one_: Creature, gap: float) -> void:
	one_.held = true
	var at := _player.global_position
	var to := one_.reach_spot(at, gap)
	if one_.global_position.distance_to(to) > 0.12 and one_.global_position.distance_to(at) > one_.nose() + gap:
		one_.go([to], 0.0)
		var wait := 0.0
		while one_.is_going() and wait < 2.4:
			wait += get_process_delta_time()
			await get_tree().process_frame
	one_.stay("stand", 99.0, atan2(at.x - one_.global_position.x, at.z - one_.global_position.z))
	one_.watch(_player, 8.0)
	await get_tree().create_timer(0.35).timeout


func _free(one_: Creature) -> void:
	_busy = false
	if is_instance_valid(one_):
		one_.held = false
		one_.stay("stand", 1.2)


func _feed(one_: Creature, who: String, food: String) -> void:
	_busy = true
	var low: bool = one_.kind != "horse"
	_player.face(one_.head())
	if low:
		_player.kneel(one_.head(), 4.4, KNEEL.get(one_.kind, 0.98))
	await _come(one_, {"horse": 0.55, "dog": 0.10, "cat": 0.28}.get(one_.kind, 0.4))
	if not is_instance_valid(one_):
		_busy = false
		return
	var treat: Treat
	if food == "bread":
		_player.release_bread().queue_free()
		treat = Treat.make("bread")
	else:
		Bag.take(food)
		treat = Treat.make(food)
	_player.face(one_.mouth() + Vector3(0, 0.12 if one_.kind == "horse" else 0.02, 0))
	_player.hold_bread(treat)
	await get_tree().create_timer(0.85).timeout
	_player.offer(one_.mouth, 2.6)
	await get_tree().create_timer(0.35).timeout
	for i in 3:
		if not is_instance_valid(one_) or not is_instance_valid(treat):
			break
		one_.body.chew = 1.0
		one_.doing = "stand"
		one_.say("graze_%d" % randi_range(1, 3), 3.0 if one_.kind == "horse" else -2.0, 1.0 if one_.kind == "horse" else 1.35)
		treat.shrink(1.0 - (i + 1) / 3.0)
		await get_tree().create_timer(0.75).timeout
	if _player.held_food() == treat:
		_player.release_bread().queue_free()
	if not is_instance_valid(one_):
		_busy = false
		return
	_note_feed(who)
	_add(who, FED)
	one_.body.wag = 1.0
	match who:
		"horse": one_.say("nicker_%d" % randi_range(1, 2), 2.0)
		"dog": one_.say("bark_%d" % randi_range(1, 4), 0.0)
		"cat": one_.say("meow_%d" % randi_range(1, 6), -2.0)
	_tell_once(who + food, {"horse": "입술이 손바닥을 간질인다. 콧김이 따뜻하다.", "dog": "버찌가 순식간에 먹어 치우고 꼬리를 친다.", "cat": "생강이 냄새를 한참 맡더니 맛있게 먹는다."}[who])
	_free(one_)


func _pet(one_: Creature, who: String) -> void:
	_busy = true
	var low: bool = one_.kind not in ["horse", "doe", "stag"]
	_player.face(one_.head())
	if low:
		_player.kneel(one_.head(), 4.2, KNEEL.get(one_.kind, 0.98))
	await _come(one_, {"horse": 0.30, "dog": 0.0, "cat": 0.18}.get(one_.kind, 0.3))
	if not is_instance_valid(one_):
		_busy = false
		return
	_player.face(one_.head() + Vector3(0, -0.14 if one_.kind == "dog" else -0.06 if low else 0.04, 0))
	one_.body.wag = 1.0
	if who == "cat":
		one_.say("purr", -2.0)
	elif who == "horse":
		one_.say("snort_%d" % randi_range(1, 3), -2.0)
	var crown: float = {"dog": 0.12, "cat": 0.03}.get(one_.kind, 0.0)
	_player.stroke(func() -> Vector3: return one_.head() + Vector3(0, crown, 0) + one_.global_basis * Vector3(crown * 0.36, 0, 0), 2.4, {"dog": 0.085, "cat": 0.05}.get(one_.kind, 0.13), 34.0 if low else 28.0)
	var time := 0.0
	while time < 2.7 and is_instance_valid(one_):
		time += get_process_delta_time()
		one_.body.purr = smoothstep(0.4, 1.0, time) * (1.0 - smoothstep(2.2, 2.7, time)) * (0.5 if who == "horse" else 1.0)
		await get_tree().process_frame
	if not is_instance_valid(one_):
		_busy = false
		return
	one_.body.purr = 0.0
	if petted.get(who, -1) != Day.count:
		petted[who] = Day.count
		_add(who, PETTED)
	_tell_once(who + "_pet", {"horse": "하누스의 목덜미가 따뜻하고 단단하다.", "dog": "버찌가 배를 보일 듯이 몸을 기댄다.", "cat": "생강이 눈을 가늘게 뜨고 가르랑거린다.", "deer": "사슴의 털이 생각보다 뻣뻣하다. 숨소리가 들린다."}[who])
	_free(one_)


func _lay_down(food: String) -> void:
	_busy = true
	Bag.take(food)
	var ahead := _player.global_position - _player.global_basis.z * 0.8
	_player.kneel(ahead, 1.3)
	await get_tree().create_timer(0.8).timeout
	_apple_kind = food
	_apple = Kit.food(food)
	add_child(_apple)
	_apple.global_position = Vector3(ahead.x, _low(ahead) + 0.03, ahead.z)
	_tell_once("lay", "먹이를 내려놓았다. 조금 물러서서 기다려 보자.")
	await get_tree().create_timer(0.6).timeout
	_busy = false


func _low(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP * 3.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else at.y


func _tell_once(key: String, words: String) -> void:
	if not _told.has(key):
		_told[key] = true
		get_tree().call_group("notice", "tell", words)


# ---------------------------------------------------------------- 닭과 달걀

func _grain_label() -> String:
	return "" if _busy or _scatter_left > 0.0 or _is_roosting() or _player.is_working() or _player.is_holding() else "닭에게 모이 뿌리기"


func _sprinkle() -> void:
	_busy = true
	var to := _in_yard(_player.global_position.lerp(Vector3(51.6, 0, 12.6), 0.45), _herd.hen_0) if _herd.has("hen_0") else Vector3(51.6, 0, 12.6)
	_player.kneel(GRAIN + Vector3(0, _ground(GRAIN) + 0.25, 0), 0.9)
	await get_tree().create_timer(1.0).timeout
	to.y = _low(to + Vector3.UP)
	_player.face(to)
	await get_tree().create_timer(0.35).timeout
	_scatter = Kit.piece("scatter", "pen")
	add_child(_scatter)
	_scatter.global_position = to + Vector3(0, 0.012, 0)
	_show_far(_scatter, 12.0)
	_throw_grain(to)
	_scatter_left = 24.0
	for who: String in _herd:
		if _herd[who].kind in ["hen", "cock", "chick"]:
			_herd[who].stay("stand", randf_range(0.1, 0.9))
			if randf() < 0.5 and _herd[who].kind == "hen":
				_herd[who].say("cluck_%d" % randi_range(1, 5), -2.0)
	if sprinkled != Day.count:
		sprinkled = Day.count
		_add("fowl", FED)
		Bonds.shift("elsa", 0.5)
	_tell_once("grain", "닭들이 우르르 몰려와 모이를 쫀다.")
	_busy = false


func _throw_grain(to: Vector3) -> void:
	var from: Vector3 = _player.camera().global_transform * Vector3(0.16, -0.25, -0.45)
	var seeds := CPUParticles3D.new()
	seeds.one_shot = true
	seeds.amount = 46
	seeds.lifetime = 0.62
	seeds.explosiveness = 0.92
	seeds.local_coords = false
	seeds.direction = (to - from) * Vector3(1, 0, 1) + Vector3(0, 0.5, 0)
	seeds.spread = 13.0
	var flat := Vector2(to.x - from.x, to.z - from.z).length() / 0.62
	seeds.initial_velocity_min = flat * 0.8
	seeds.initial_velocity_max = flat * 1.2
	seeds.gravity = Vector3(0, -7.5, 0)
	var bit := BoxMesh.new()
	bit.size = Vector3(0.007, 0.005, 0.005)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.72, 0.52, 0.26)
	bit.material = gold
	seeds.mesh = bit
	seeds.finished.connect(seeds.queue_free)
	add_child(seeds)
	seeds.global_position = from
	seeds.emitting = true
	_rustle("res://forest/sounds/pick_2.ogg", -4.0)


## 오늘 알이 놓인 둥지. 전날 모이를 주었으면 셋 모두 찬다
func has_egg(i: int) -> bool:
	if i in taken or egg_day < 0:
		return false
	return sprinkled >= egg_day - 1 or i != egg_day % 3


func _refresh_eggs() -> void:
	for i in _eggs.size():
		_eggs[i].visible = has_egg(i)


func _egg_label(i: int) -> String:
	return "달걀 꺼내기" if has_egg(i) and not _busy and not _player.is_working() else ""


func _take_egg(i: int) -> void:
	if Bag.count("egg") >= Bag.ROOM:
		get_tree().call_group("notice", "tell", "가방에 달걀을 더 넣을 자리가 없다.")
		return
	_busy = true
	_player.kneel(_eggs[i].global_position, 1.3)
	await get_tree().create_timer(0.8).timeout
	taken.append(i)
	_refresh_eggs()
	_rustle("res://forest/sounds/pick_1.ogg", -8.0)
	Input.vibrate_handheld(20)
	var whole := Kit.piece("egg%d" % i, "pen")
	add_child(whole)
	var from := _eggs[i].global_position
	var eye: Camera3D = _player.camera()
	var fly := create_tween()
	fly.tween_method(func(t: float) -> void:
		whole.global_position = from.lerp(eye.global_transform * Vector3(0.10, -0.34, -0.30), t) + Vector3(0, sin(t * PI) * 0.12, 0), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fly.tween_callback(whole.queue_free)
	Bag.put("egg")
	if _herd.has("hen_%d" % (i + 1)) and _herd["hen_%d" % (i + 1)].visible:
		_herd["hen_%d" % (i + 1)].say("lay_%d" % randi_range(1, 2), -4.0)
	if not allowed and not Bonds.is_friend("elsa") and sprinkled != Day.count:
		_steal(from)
	else:
		get_tree().call_group("notice", "tell", "아직 따뜻한 달걀이다. (%d)" % Bag.count("egg"))
	await get_tree().create_timer(0.6).timeout
	_busy = false


## 허락 없이 집어 간다. 농부네 식구가 보면 엘자의 마음이 상한다
func _steal(at: Vector3) -> void:
	var seen := Village.witnesses(at, "").filter(func(who: String) -> bool: return who == "elsa" or who in Ties.family("elsa"))
	if seen.is_empty():
		get_tree().call_group("notice", "tell", "엘자네 달걀을 몰래 집어 들었다.")
		return
	for who: String in seen:
		Bonds.annoy(who)
	Bonds.shift("elsa", -1.5)
	get_tree().call_group("notice", "tell", "농부네 식구가 보고 있었다. 엘자에게 먼저 물어볼 걸 그랬다.")
	if "elsa" in seen:
		get_tree().call_group("elsa", "remark_on", "eggs_caught")


func _rustle(path: String, volume: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path)
	sound.volume_db = volume
	sound.pitch_scale = randf_range(0.92, 1.08)
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
