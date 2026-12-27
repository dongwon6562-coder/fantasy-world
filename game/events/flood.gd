class_name Flood
extends Node3D
## 큰비. 아침부터 비가 쏟아지고, 낮이 되면 밭 너머의 개울이 넘쳐 아랫마을로 물이 든다.
## 농부네 집 문 앞에 모래주머니를 쌓는다. 이웃들도 나르지만, 플레이어가 돕지 않으면 대개 늦는다.
## 물은 밤사이에 빠지고, 집을 지켰는지는 며칠 동안 마을에 남는다.

const LOW := -1.00               ## 땅 밑. 물이 보이지 않는다
const FIELDS := -0.84            ## 밭만 잠긴 높이
const HIGH := -0.60              ## 가장 많이 불었을 때
const WARN := 0.08               ## 낮의 이만큼이 지나면 밭이 잠기기 시작한다
const BREAK := 0.20              ## 이때부터 개울이 넘친다. 플레이어가 멀리 있으면 LATE까지 기다린다
const LATE := 0.42
const RISE := 145.0              ## 넘친 물이 문턱에 닿기까지 걸리는 시간
const NEED := 21                 ## 쌓아야 하는 모래주머니
const HOME := "n3"
const PILE := Vector3(42.6, 0, 24.3)     ## 흙을 채운 주머니를 부려 놓은 곳
const HELP := ["jan", "luka", "valter", "hagen"]
const THANKS := 6
const AWAY := 0.96               ## 문에서 벽까지의 거리

var bags := 0                    ## 쌓은 주머니
var mine := 0                    ## 그 가운데 내가 쌓은 것
var level := LOW
var began := false

var _water := MeshInstance3D.new()
var _pool := MeshInstance3D.new()        # 집 안에 든 물
var _paint: ShaderMaterial
var _wall := Node3D.new()
var _slope := StaticBody3D.new()
var _heap := Node3D.new()
var _take: Spot
var _put: Spot
var _load: Load
var _player: Node3D
var _guests := {}
var _rise := 0.0
var _roar := AudioStreamPlayer3D.new()
var _call := 0.0
var _thud := AudioStreamPlayer3D.new()
var _splash := AudioStreamPlayer.new()
var _walked := 0.0
var _last := Vector3.ZERO
var _door := Transform3D()       # 문의 한가운데. -z가 바깥쪽


static func needs() -> PackedStringArray:
	return ["res://events/models/water.res", "res://events/models/bag_0.res", "res://events/models/bag_1.res", "res://events/models/bag_2.res", "res://bakery/textures/sack.webp", "res://bakery/textures/sack_n.webp"]


## 주머니 하나
static func bag(k: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = load("res://events/models/bag_%d.res" % (k % 3))
	node.material_override = HouseModel.material("sandbag", "res://bakery/textures/sack", {tint = Color(0.62, 0.56, 0.46)}, true)
	return node


func _ready() -> void:
	name = "Flood"
	add_to_group("flood")
	add_to_group("carriers")
	_player = get_tree().get_first_node_in_group("player")
	var home: Dictionary = Homes.all[HOME]
	var hinge := Homes.spot(home.hinge)
	var other := Homes.spot(home.other)
	var middle := hinge.lerp(other, 0.5)
	var out := Vector3(-(other - hinge).z, 0, (other - hinge).x).normalized()
	if out.dot(middle - Homes.spot(home.middle)) < 0.0:
		out = -out
	_door = Transform3D(Basis.looking_at(out, Vector3.UP), middle)
	_make_water(home)
	add_child(_wall)
	_wall.global_transform = Transform3D(_door.basis, _on_ground(_door * Vector3(0, 0, -AWAY)))
	_add_slope()
	_add_heap()
	_take = Spot.new(Vector3.ZERO, 2.3, func() -> String: return "모래주머니 들기" if _is_working() and _load == null and not _player.is_holding() else "")
	_take.used.connect(_lift)
	add_child(_take)
	_take.global_position = _on_ground(PILE) + Vector3(0, 0.4, 0)
	_put = Spot.new(Vector3.ZERO, 2.6, func() -> String: return "문 앞에 쌓기" if _load != null else "")
	_put.always = func() -> bool: return _load != null and _player.global_position.distance_to(_put.global_position) < 2.6
	_put.used.connect(_stack)
	add_child(_put)
	_put.global_position = _wall.global_position + Vector3(0, 0.3, 0)
	var sound: AudioStreamOggVorbis = load("res://forest/sounds/stream.ogg")
	sound.loop = true
	_roar.stream = sound
	_roar.unit_size = 9.0
	_roar.max_distance = 60.0
	_roar.bus = "Outside"
	_roar.position = Vector3(55, 0, 30)
	add_child(_roar)
	_thud.stream = load("res://kitchen/sounds/set_down.ogg")
	_thud.unit_size = 4.0
	_wall.add_child(_thud)
	_splash.volume_db = -14.0
	add_child(_splash)
	_take_up()


## 불러온 저장에 맞춰 물과 벽을 되돌린다
func _take_up() -> void:
	bags = int(Happenings.notes.get("bags", 0))
	mine = int(Happenings.notes.get("mine", 0))
	_rise = float(Happenings.notes.get("rise", 0.0))
	for i in bags:
		_lay(i)
	if Happenings.is_on("flood"):
		began = true
		_call = 1.0
	level = _goal()
	_show_level()


func _on_ground(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 1.0, at.z), Vector3(at.x, -4.0, at.z)))
	return hit.position if hit else Vector3(at.x, -0.7, at.z)


func _make_water(home: Dictionary) -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://events/shaders/flood.gdshader")
	_paint.set_shader_parameter("home", Vector4(home.middle[0], home.middle[2], home.half[0] + 0.10, home.half[1] + 0.10))
	_paint.set_shader_parameter("home_yaw", deg_to_rad(home.yaw))
	_water.mesh = load("res://events/models/water.res")
	_water.material_override = _paint
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	var plane := PlaneMesh.new()
	plane.size = Vector2(home.half[0], home.half[1]) * 2.0
	_pool.mesh = plane
	var still: ShaderMaterial = _paint.duplicate()
	still.set_shader_parameter("inside", 1.0)
	_pool.material_override = still
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	_pool.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(home.yaw)), Homes.spot(home.middle))
	_pool.visible = false


## 벽을 발로 넘어 다닐 수 있게 낮은 비탈로 막는다
func _add_slope() -> void:
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = [Vector3(-1.1, 0, -0.55), Vector3(1.1, 0, -0.55), Vector3(-1.1, 0, 0.45), Vector3(1.1, 0, 0.45), Vector3(-0.95, 0.30, -0.08), Vector3(0.95, 0.30, -0.08), Vector3(-0.95, 0.30, 0.06), Vector3(0.95, 0.30, 0.06)]
	shape.shape = hull
	shape.disabled = true
	_slope.add_child(shape)
	_wall.add_child(_slope)


## 쌓을 주머니의 더미
func _add_heap() -> void:
	add_child(_heap)
	_heap.global_position = _on_ground(PILE)
	for i in 14:
		var one := bag(i)
		var row := 0 if i < 7 else 1 if i < 11 else 2
		var k: int = i - [0, 7, 11][row]
		one.position = Vector3((k - [3.0, 1.5, 1.0][row]) * 0.33, 0.125 * row, (k % 2) * 0.10 - 0.05)
		one.rotation = Vector3(0, PI / 2 + sin(i * 2.7) * 0.18, 0)
		one.visibility_range_end = 45.0
		_heap.add_child(one)


## 주머니 하나를 벽에 놓는다. 세 줄로, 어긋나게 쌓는다
func _lay(i: int) -> Node3D:
	var row := 0 if i < 8 else 1 if i < 15 else 2
	var k: int = i - [0, 8, 15][row]
	var one := bag(i)
	var deep := 2 if row == 0 else 1
	var many: int = [4, 7, 6][row]
	var side: float = (k % many - (many - 1) * 0.5) * [0.53, 0.32, 0.34][row]
	one.position = Vector3(side, 0.112 * row, [-0.17, 0.0, 0.0][row] + (0.32 * (k / many) if deep == 2 else 0.0))
	one.rotation = Vector3(0, (0.0 if row == 0 else PI / 2) + sin(i * 3.1) * 0.10, sin(i * 1.7) * 0.03)
	one.visibility_range_end = 60.0
	_wall.add_child(one)
	_slope.get_child(0).set_deferred("disabled", i < 7)
	return one


func _is_working() -> bool:
	return began and Happenings.is_on("flood")


# ---------------------------------------------------------------- 물
## 지금 물이 있어야 할 높이
func _goal() -> float:
	var over := Happenings.kind == "flood" and Happenings.stage == "over"
	if over:
		if Day.part in [5, 0, 1]:
			return HIGH
		return lerpf(HIGH, LOW, Day.through()) if Day.part == 2 else LOW
	if began:
		return lerpf(FIELDS, HIGH, minf(_rise, 1.0))
	if Day.part == 5:
		return lerpf(LOW, FIELDS, smoothstep(WARN, BREAK, Day.through()))
	return LOW


func _show_level() -> void:
	_water.visible = level > LOW + 0.01
	_water.position.y = level
	var lost: bool = not Happenings.past.is_empty() and Happenings.past[-1].kind == "flood" and Happenings.past[-1].how == "flooded" and int(Happenings.past[-1].day) == Day.count
	var floor_: float = Homes.all[HOME].floor
	var wet: bool = lost and level > floor_ - 0.02
	_pool.visible = wet
	if wet:
		_pool.global_position.y = move_toward(_pool.global_position.y, level, 0.0006) if _pool.global_position.y > floor_ else floor_ + 0.004


func depth_at(at: Vector3) -> float:
	return maxf(level - at.y, 0.0) if _water.visible and Homes.has(at) and at.x > 40.0 and Homes.of(at) != "home_" + HOME or _pool.visible and Homes.of(at) == "home_" + HOME else 0.0


func _process(delta: float) -> void:
	if _player == null:
		return
	level = move_toward(level, _goal(), delta * Day.hurry * 0.02)
	_show_level()
	_wade(delta)
	var loud := smoothstep(LOW + 0.05, HIGH, level) * float(_water.visible)
	_roar.volume_db = linear_to_db(maxf(loud, 0.001)) - 1.0
	if loud > 0.02 and not _roar.playing:
		_roar.play()
	elif loud <= 0.02 and _roar.playing:
		_roar.stop()
	if not began:
		if Happenings.is_today("flood") and Day.part == 5 and Day.through() > BREAK and (_is_near() or Day.through() > LATE):
			begin()
		return
	if not Happenings.is_on("flood"):
		return
	_rise += delta * Day.hurry / RISE
	Happenings.notes = {bags = bags, mine = mine, rise = _rise}
	_call -= delta
	if _call <= 0.0:
		_call = 1.5
		_rally()
	for who: String in _guests:
		_guests[who].haul(delta)
	if _load != null and _player.wounds.fallen:
		put_down()
	if bags >= NEED:
		close("saved")
	elif _rise >= 1.0:
		close("flooded")


func _is_near() -> bool:
	var at := _player.global_position
	return at.z > -45.0 and Place.of(at) != "city"


## 물속을 걷는 플레이어: 걸음이 느려지고 물소리가 난다
func _wade(delta: float) -> void:
	var deep := depth_at(_player.global_position)
	_player.drag = lerpf(_player.drag, 1.0 - clampf(deep * 1.6, 0.0, 0.45), 1.0 - exp(-5.0 * delta))
	if deep < 0.03:
		return
	_walked += Vector2(_player.global_position.x - _last.x, _player.global_position.z - _last.z).length()
	_last = _player.global_position
	if _walked > 0.75:
		_walked = 0.0
		_splash.stream = load("res://weather/sounds/step_wet_%d.ogg" % randi_range(1, 3) if deep < 0.10 else "res://kitchen/sounds/slosh_%d.ogg" % randi_range(1, 3))
		_splash.pitch_scale = randf_range(0.8, 1.0)
		_splash.play()


# ---------------------------------------------------------------- 벽 쌓기
func begin() -> void:
	began = true
	Happenings.start()
	_call = 0.0
	Input.vibrate_handheld(40)
	get_tree().call_group("notice", "tell", "개울이 넘쳤다! 아랫마을의 농부네 집으로 물이 든다. 문 앞에 모래주머니를 쌓아야 한다.")


func _rally() -> void:
	for who: String in HELP:
		if _guests.has(who) and _guests[who].errand.guest == _guests[who]:
			continue
		var talk: PersonTalk = get_tree().get_first_node_in_group(who)
		if talk == null or not Village.is_well(who):
			continue
		var errand: PersonErrand = talk.owner.get_node("Errand")
		if not errand.can_come():
			continue
		var guest := Hauler.new(who, "work", {at = [PILE.x - 0.7 + 0.35 * _guests.size(), PILE.z + 0.85], look = [PILE.x, PILE.z]})
		guest.flood = self
		guest.pace = randf_range(1.35, 1.55)
		_guests[who] = guest
		var goal := Guest.spot(guest.place.at)
		guest.call_in(errand, errand._is_unseen(goal) and (not talk.owner.visible or errand._is_unseen(talk.owner.global_position)))


## 벽 앞에 서는 자리
func wall_spot(i: int) -> Vector3:
	return _wall.global_transform * Vector3((i % 5 - 2) * 0.45, 0, -0.95)


func wall_at() -> Vector3:
	return _wall.global_position


## 주머니 하나가 더 쌓였다
func add_bag(by_player: bool) -> void:
	if not _is_working() or bags >= NEED:
		return
	var one := _lay(bags)
	var rest := one.position
	one.position.y += 0.25
	one.create_tween().tween_property(one, "position", rest, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_thud.pitch_scale = randf_range(0.75, 0.9)
	_thud.play()
	bags += 1
	if by_player:
		mine += 1
		if mine == 1:
			get_tree().call_group("notice", "tell", "이웃들과 함께 벽을 쌓는다. 물이 문턱에 닿기 전에 끝내야 한다.")
	if bags == NEED - 6:
		get_tree().call_group("notice", "tell", "조금만 더 쌓으면 된다.")


func _lift() -> void:
	if _load != null or not _is_working():
		return
	_load = Load.new("sandbag")
	add_child(_load)
	_load.global_position = _heap.global_position + Vector3(0, 0.35, 0)
	_load.lift(_player)


func _stack() -> void:
	if _load == null:
		return
	_load.put_down(self, _wall.global_position + Vector3(0, 0.2, 0))
	var was := _load
	_load = null
	get_tree().create_timer(0.42).timeout.connect(was.queue_free)
	get_tree().create_timer(0.36).timeout.connect(add_bag.bind(true))


## 가던 길에 내려놓는다. 주머니는 더미로 돌아간 것으로 한다
func put_down() -> void:
	if _load == null:
		return
	_load.put_down(self, _on_ground(_player.global_position - _player.global_basis.z * 0.6))
	var was := _load
	_load = null
	get_tree().create_timer(20.0).timeout.connect(was.queue_free)


## 벽을 다 쌓았거나 물이 먼저 넘었다
func close(how: String) -> void:
	if Happenings.stage == "over":
		return
	put_down()
	Happenings.finish(how, {mine = mine})
	for who: String in _guests:
		var guest: Guest = _guests[who]
		if guest.errand.guest == guest:
			guest.errand.dismiss()
			guest.errand.go_back()
	_guests.clear()
	if how == "saved":
		get_tree().call_group("notice", "tell", "벽이 물을 막아 냈다. 농부네 집은 무사하다." if mine > 0 else "이웃들이 쌓은 벽이 물을 막아 냈다.")
	else:
		get_tree().call_group("notice", "tell", "물이 벽을 넘었다. 농부네 집에 흙탕물이 들어찬다.")
	if mine > 0:
		for who: String in ["valter", "elsa", "kaspar"]:
			Bonds.shift(who, 3.0 if how == "saved" else 1.5)
	if mine > 2 and how == "saved":
		Purse.gain(THANKS)
		get_tree().call_group("notice", "tell", "농부 발터가 고맙다며 동전 %s 닢을 쥐여 준다." % Purse.words(THANKS))


## 자거나 멀리 떠난 사이에 하루가 지나갔다
func pass_by() -> void:
	if Happenings.stage != "over":
		close("saved" if bags >= NEED - 4 else "flooded")


## 수첩에 적을 할 일
func promises() -> Array:
	if not _is_working():
		return []
	return [{key = "flood", title = "농부네 집 지키기", from = "아랫마을 이웃들", ready = false, goal = "place farm", text = "문 앞에 모래주머니를 쌓자. %d개 가운데 %d개를 쌓았다." % [NEED, bags]}]


func _exit_tree() -> void:
	if _player != null:
		_player.drag = 1.0
	for who: String in _guests:
		var guest: Guest = _guests[who]
		if is_instance_valid(guest.errand) and guest.errand.guest == guest:
			guest.errand.dismiss()
