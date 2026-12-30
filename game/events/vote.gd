class_name Vote
extends Node3D
## 깃발을 정하는 저녁. 마을 사람들이 종탑 앞에 반원으로 모이고, 저마다 돌을 놓는다. 내 돌까지 센 다음 이긴 깃발이 올라간다.
## 내가 끝내 오지 않으면 사람들끼리 정한다.

const FRONT := Vector3(-4.6, 0, 26.6)            ## 로타르가 서는 자리
const TABLE := Vector3(-3.35, 0, 25.75)
const NEAR := 24.0
const TOWER := Vector3(-5.6, 8.0, 32.0)

var guests := {}
var ended := false
var holds_flag := false          ## 깃발이 정해졌지만 아직 올리지 않았다

var _player: Node3D
var _spot: Spot
var _call := 0.0
var _bell := AudioStreamPlayer3D.new()
var _rope := AudioStreamPlayer3D.new()
var _busy := false
var _leave_in := -1.0
var _told := false
var _bowls: Node3D
var _asked := false


func _ready() -> void:
	name = "Vote"
	add_to_group("vote")
	Flags.stage = "vote"
	_player = get_tree().get_first_node_in_group("player")
	_bell.stream = load("res://events/sounds/bell.ogg")
	_bell.unit_size = 20.0
	_bell.max_distance = 140.0
	_bell.position = TOWER
	add_child(_bell)
	_rope.stream = load("res://events/sounds/hoist.ogg")
	_rope.unit_size = 9.0
	_rope.position = Vector3(-5.6, 3.0, 29.0)
	add_child(_rope)
	_spot = Spot.new(TABLE + Vector3.UP * 0.95, 3.2, func() -> String: return "" if _busy or ended else "돌 놓기")
	_spot.used.connect(_begin)
	add_child(_spot)
	_set_table()
	if Weather.held == "":
		Weather.hold("clear")
	_bell.play()
	get_tree().call_group("notice", "tell", "종이 한 번 울린다. 사람들이 종탑 앞으로 모인다.")
	Flags.changed.emit()


func _exit_tree() -> void:
	Spot.hushed = false


## 돌을 담는 나무 그릇 셋을 올린 작은 상
func _set_table() -> void:
	_bowls = Node3D.new()
	add_child(_bowls)
	_bowls.position = TABLE
	_bowls.rotation.y = atan2(FRONT.x - TABLE.x, FRONT.z - TABLE.z) + PI
	_plank(Vector3(1.10, 0.045, 0.46), Vector3(0, 0.80, 0))
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.16, 0.16]:
			_plank(Vector3(0.055, 0.79, 0.055), Vector3(x, 0.395, z))
		_plank(Vector3(0.04, 0.07, 0.34), Vector3(x, 0.70, 0))
	_plank(Vector3(0.90, 0.06, 0.03), Vector3(0, 0.30, 0))
	for i in 3:
		_bowl(Vector3((i - 1) * 0.34, 0.8225, 0), StoneCount.COLOURS[Flags.SIDES[i]])


func _plank(size: Vector3, at: Vector3) -> void:
	var one := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	one.mesh = box
	one.position = at
	one.material_override = Banners.wood(size, at.x * 3.0 + at.z)
	_bowls.add_child(one)


## 깎은 나무 그릇과, 그 안에 섞여 쌓인 물들인 돌들
func _bowl(at: Vector3, dye: Color) -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(0)
	var line := [Vector2(0.0, 0.0), Vector2(0.060, 0.0), Vector2(0.075, 0.008), Vector2(0.112, 0.045), Vector2(0.126, 0.078), Vector2(0.121, 0.084), Vector2(0.114, 0.078), Vector2(0.098, 0.044), Vector2(0.058, 0.018), Vector2(0.0, 0.014)]
	for j in line.size():
		for i in 25:
			var a := i * TAU / 24.0
			made.set_uv(Vector2(i / 24.0 * 0.8, float(j) / line.size() * 0.5))
			made.add_vertex(Vector3(cos(a) * line[j].x, line[j].y, sin(a) * line[j].x))
	for j in line.size() - 1:
		for i in 24:
			var k := j * 25 + i
			for v: int in [k, k + 1, k + 25, k + 1, k + 26, k + 25]:
				made.add_index(v)
	made.generate_normals()
	var bowl := MeshInstance3D.new()
	bowl.mesh = made.commit()
	bowl.position = at
	bowl.material_override = Banners.wood(Vector3(0.3, 0.1, 0.1), at.x * 9.0)
	bowl.material_override.set_shader_parameter("hue", Vector3(0.25, 0.155, 0.080))
	_bowls.add_child(bowl)
	var pebble := SphereMesh.new()
	pebble.radius = 0.024
	pebble.height = 0.036
	pebble.radial_segments = 12
	pebble.rings = 6
	var paint := ShaderMaterial.new()
	paint.shader = load("res://events/shaders/prop.gdshader")
	var deep := dye.srgb_to_linear() * 0.55
	paint.set_shader_parameter("hue", Vector3(deep.r, deep.g, deep.b))
	paint.set_shader_parameter("grain", 0.0)
	paint.set_shader_parameter("shine", 0.45)
	for i in 9:
		var one := MeshInstance3D.new()
		one.mesh = pebble
		one.material_override = paint
		var a := i * 2.4
		var r := 0.082 * sqrt(i / 9.0)
		one.position = at + Vector3(cos(a) * r, 0.034 + r * 0.32 + 0.010 * (i % 3), sin(a) * r)
		one.rotation = Vector3(0.3 * (i % 3), a, 0.2 * (i % 2))
		one.scale = Vector3(1.0, 0.9 + 0.1 * (i % 3), 0.86)
		_bowls.add_child(one)


## 반원의 자리들: 앞줄부터 채운다
static func places() -> Array:
	var out := []
	for row: Array in [[3.6, 7, 1.02], [4.9, 9, 0.98], [6.2, 10, 0.86]]:
		for i in int(row[1]):
			var a: float = lerpf(-row[2], row[2], float(i) / (row[1] - 1)) + 0.30
			var at := FRONT + Vector3(sin(a), 0, -cos(a)) * float(row[0])
			if SquareRoute.clear(at).distance_to(at) > 0.05:         # 우물과 가판을 비켜 선다
				continue
			if absf(at.x - TABLE.x) < 0.8 and absf(at.z - TABLE.z) < 0.8:
				continue
			out.append(at)
	return out


func _process(delta: float) -> void:
	if ended:
		_leave_in -= delta
		if _leave_in <= 0.0 and _leave_in > -100.0:
			_leave_in = -1000.0
			_dismiss()
			queue_free()
		return
	_call -= delta
	if _call <= 0.0:
		_call = 2.0
		_gather()
	if not _told and is_near() and guests.size() > 8:
		_told = true
		get_tree().call_group("notice", "tell", "종탑 앞에서 돌을 놓아 깃발을 정한다.")
	if _busy:
		return
	if Village.wanted() != "" and is_near() or get_tree().get_nodes_in_group("talkers").any(func(talk: PersonTalk) -> bool: return guests.has(talk._who) and talk.owner.get_node("Errand").is_fleeing()):
		Flags.stage = "open"             # 소란이 나서 다음 날로 미룬다
		Flags.on = Day.count + 1
		Flags.changed.emit()
		get_tree().call_group("notice", "tell", "사람들이 놀라 흩어진다. 깃발은 내일 저녁에 정하기로 했다.")
		_close(0.1)
	elif not Flags.is_vote_evening():
		holds_flag = is_near()
		var side := Flags.settle("")
		_show(side, holds_flag)


func is_near() -> bool:
	return _player.global_position.distance_to(FRONT) < NEAR and Place.of(_player.global_position) == "street"


# ---------------------------------------------------------------- 모이기
func _gather() -> void:
	var spots := places()
	var calls := ["lothar"] + Flags.minds.keys().filter(func(who: String) -> bool: return who not in ["lothar", "innkeeper"])       # 여관 주인은 가게를 비우지 못해 돌만 보낸다
	for who: String in calls:
		if guests.has(who):
			if guests[who].errand.guest == guests[who]:
				continue
			guests.erase(who)
		var talk := get_tree().get_first_node_in_group(who) as PersonTalk
		if talk == null or not Village.is_well(who):
			continue
		var errand: PersonErrand = talk.owner.get_node("Errand")
		if not errand.can_come():
			continue
		var at: Vector3 = FRONT if who == "lothar" else spots[(calls.find(who) - 1) % spots.size()]
		var look := FRONT + Vector3(1.2, 0, -5.0) if who == "lothar" else FRONT
		var guest := Guest.new(who, "watch", {at = [at.x, at.z], look = [look.x, look.z]})
		var sudden: bool = not is_near() or errand._is_unseen(at) and (not talk.owner.visible or errand._is_unseen(talk.owner.global_position))
		if not sudden and (not talk.owner.visible or Place.is_indoors(talk.owner.global_position)):
			if Place.is_indoors(talk.owner.global_position) and Place.is_together(talk.owner.global_position, _player.global_position) or not errand._is_unseen(Guest.door(errand)):
				continue             # 보는 앞에서 사라지거나 나타나지 않는다
		guests[who] = guest
		guest.pace = 1.35
		guest.call_in(errand, sudden)


# ---------------------------------------------------------------- 돌 놓기
func _begin() -> void:
	if _busy or ended:
		return
	_busy = true
	var lead := get_tree().get_first_node_in_group("lothar") as PersonTalk
	if lead != null and guests.has("lothar") and guests.lothar.here and lead._lines.has("de_vote") and not lead.is_busy():
		_player.face(lead.eyes())
		lead._say("de_vote", _ask)
		get_tree().create_timer(16.0).timeout.connect(_ask)      # 말이 끊겨도 이어 간다
	else:
		_ask()


func _ask() -> void:
	if _asked or not is_inside_tree():
		return
	_asked = true
	var ask := Ask.put(self, "어느 돌을 놓을까", ["푸른 돌 · 어린 왕의 깃발", "붉은 돌 · 공작의 깃발", "초록 돌 · 마을의 깃발", "돌을 놓지 않는다"])
	ask.chosen.connect(func(index: int) -> void: _settle((Flags.SIDES + ["none"])[index]))


func _settle(stone: String) -> void:
	var stones := Flags.tally()
	holds_flag = true
	var side := Flags.settle(stone)
	Memory.save()
	var sheet := StoneCount.new()
	sheet.stones = stones
	sheet.mine = stone
	sheet.winner = side
	add_child(sheet)
	await sheet.finished
	_show(side, true)


## 이긴 깃발이 올라간다
func _show(side: String, seen: bool) -> void:
	if ended:
		return
	ended = true
	_busy = true
	if not seen:
		_close(0.1)
		return
	_leave_in = 26.0
	var lead := get_tree().get_first_node_in_group("lothar") as PersonTalk
	if lead != null and lead._lines.has("de_vote_" + side) and not lead.is_busy():
		lead._say("de_vote_" + side)
	await get_tree().create_timer(2.2).timeout
	holds_flag = false
	if Banners.here != null:
		Banners.here.raise()
	_rope.play()
	for who: String in guests:
		guests[who].gaze = Banners.TOWER[0]
	await get_tree().create_timer(Banners.RISE - 0.4).timeout
	for i in 3:
		get_tree().create_timer(i * 1.5).timeout.connect(_bell.play)
	for who: String in guests:
		var guest: Guest = guests[who]
		if guest.errand.guest != guest or guest.errand._talk.is_busy():
			continue
		var glad: bool = Flags.minds.get(who, "") == side
		guest.body.feel = "joy" if glad else ["sad", "stern", "care"].pick_random()
		guest.errand._talk.spirits = guest.body.feel
		get_tree().create_timer(randf_range(0.0, 1.6)).timeout.connect(func() -> void:
			if guest.errand != null and guest.errand.guest == guest:
				guest.body.gesture("greet" if glad and randf() < 0.5 else "laugh" if glad else "nod"))


func _close(wait: float) -> void:
	ended = true
	_leave_in = wait


func _dismiss() -> void:
	if Weather.held == "clear" and not Happenings.is_on("feast"):
		Weather.hold("")
	for who: String in guests:
		var guest: Guest = guests[who]
		if guest.errand.guest == guest:
			guest.gaze = Vector3.INF
			guest.errand.dismiss()
			guest.errand.go_back()
	guests.clear()
