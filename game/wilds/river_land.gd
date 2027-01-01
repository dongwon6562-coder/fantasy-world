class_name RiverLand
extends Node3D
## 큰 강에서 살아 움직이는 것들: 매어 둔 배와 배에 오르고 내리는 단추.

## 배를 매어 둔 자리와 뱃머리의 방향
const MOORED := {"rafters": [Vector2(-1786, -640), PI], "market": [Vector2(-1697, -121), 0.4], "canal": [Vector2(-1618, -212), 1.6], "thieves": [Vector2(-1833, -512), PI], "lampbank": [Vector2(-1892, 190), 0.1], "willows": [Vector2(-2158, 312), 0.3], "pool": [Vector2(-2398, 1012), 2.3], "twins": [Vector2(-2004, -1440), 0.0]}
const CISTERN := Vector3(-1537, -1.6, -330)          ## 도시 밑의 물 저장고(river_places.py의 CIST)
const BOWLS := [[-12, 1.78, -4.6], [-12, 1.78, 4.6], [9, 1.78, -12.2], [9, 1.78, 12.2], [20, 2.13, -4.4], [20, 2.13, 4.4], [-9, 1.78, 12.2], [-9, 1.78, -12.2], [-33.5, 2.6, 2.3], [-43.0, 3.6, -2.3]]
const POOL := Vector3(-2440, -7.18, 985)
const LAMPS := 112               ## 밤에 강물에 떠내려가는 종이 등불
const FROM := Vector2(-1910, 150)

static var here: RiverLand

var boats := {}
var _board := UiStyle.button("배에 오르기")
var _stand := UiStyle.button("일어서기")
var _left := {}                  # 두고 온 배의 자리
var _sod: Node3D          # 저장고의 지붕에 난 풀
var _look := 0.0
var _player: CharacterBody3D
var _fires: Array[WarFire] = []
var _whirl: MeshInstance3D
var _gold: MultiMeshInstance3D          # 노란 꽃밭의 꽃
var _lamps: MultiMeshInstance3D
var _paths: Array[PackedVector3Array] = []          # 등불이 떠내려가는 길. 물살을 따라 한 번만 잰다


func _ready() -> void:
	here = self
	name = "RiverLand"
	Rowboat.rowed = 0.0
	Rowboat.near = null
	Memory.keep(self, "river")
	var layer := CanvasLayer.new()
	layer.layer = 9
	for one: Array in [[_board, 236, _press], [_stand, 296, _press_stand]]:
		var button: Button = one[0]
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		button.offset_left = -UiStyle.MARGIN - 200
		button.offset_right = -UiStyle.MARGIN - 76
		button.offset_top = -one[1]
		button.offset_bottom = -one[1] + 50
		button.visible = false
		button.pressed.connect(one[2])
		layer.add_child(button)
	add_child(layer)
	_whirl = MeshInstance3D.new()
	_whirl.mesh = PlaneMesh.new()
	_whirl.mesh.size = Vector2(66, 66)
	_whirl.material_override = ShaderMaterial.new()
	_whirl.material_override.shader = load(Wilds.FOLDER + "shaders/whirl.gdshader")
	_whirl.material_override.render_priority = 1
	_whirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_whirl.position = POOL + Vector3.UP * 0.04
	_whirl.visibility_range_end = 620.0
	add_child(_whirl)
	_gold = MultiMeshInstance3D.new()
	_gold.multimesh = WarLand.flowers(6)
	_gold.material_override = ShaderMaterial.new()
	_gold.material_override.shader = load(Wilds.FOLDER + "shaders/goldbloom.gdshader")
	Country.here.dress(_gold.material_override)
	_gold.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(9000, 1200, 10000))
	_gold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gold.visible = false
	add_child(_gold)


func remember() -> Dictionary:
	var kept := _left.duplicate()
	for key: String in boats:
		kept[key] = [boats[key].global_position.x, boats[key].global_position.z, boats[key].heading]
	return {boats = kept, rowed = Rowboat.rowed}


func recall(kept: Dictionary) -> void:
	_left = kept.get("boats", {})
	Rowboat.rowed = kept.get("rowed", 0.0)
	for key: String in boats:
		boats[key].queue_free()
	boats.clear()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if _lamps != null and _lamps.visible:
		_drift()
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.15
	_scenery(_player.get_viewport().get_camera_3d())
	var at := Vector2(_player.global_position.x, _player.global_position.z)
	for key: String in MOORED:
		var kept: Array = _left.get(key, [MOORED[key][0].x, MOORED[key][0].y, MOORED[key][1]])
		var spot: Vector2 = Vector2(boats[key].global_position.x, boats[key].global_position.z) if boats.has(key) else Vector2(kept[0], kept[1])
		var away := spot.distance_to(at)
		if away < 220.0 and not boats.has(key) and Wilds.water_at(Vector3(spot.x, 0, spot.y)) > -INF:
			var boat := Rowboat.new()
			boat.key = key
			add_child(boat)
			boat.set_at(spot, kept[2])
			boats[key] = boat
		elif away > 300.0 and boats.has(key):
			_left[key] = [spot.x, spot.y, boats[key].heading]
			boats[key].queue_free()
			boats.erase(key)
	Rowboat.near = null
	for key: String in boats:
		var boat: Rowboat = boats[key]
		if boat._player != null and (boat.aboard or boat.can_board()) and (Rowboat.near == null or boat.aboard):
			Rowboat.near = boat
	var near := Rowboat.near
	var busy := Indoors.now() != ""
	_board.visible = near != null and not busy
	_stand.visible = near != null and not busy and (near.aboard or near.standing)
	if near != null:
		_board.text = "배에서 내리기" if near.aboard else "노 잡기" if near.standing else "배에 오르기"
		_stand.text = "일어서기" if near.aboard else "배에서 내리기"


func _press() -> void:
	var boat := Rowboat.near
	if boat == null:
		return
	if boat.aboard:
		boat.leave()
	else:
		boat.board()
	_look = 0.0


func _press_stand() -> void:
	var boat := Rowboat.near
	if boat == null:
		return
	if boat.aboard:
		boat.stand()
	else:
		boat.leave()
	_look = 0.0


## 저장고의 지붕이 된 언덕에 풀을 심는다. 벌판의 풀은 땅의 높이만 따라 서서 여기에는 나지 않는다
func _sow() -> void:
	if not WildPlaces.pieces.has("sodtuft"):
		return
	var space := get_world_3d().direct_space_state
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(CISTERN + Vector3(3, 30, 3), CISTERN + Vector3(3, 6, 3), 1)).is_empty():
		return          # 언덕이 아직 서지 않았다
	var dice := RandomNumberGenerator.new()
	dice.seed = 17
	var spots: Array[Transform3D] = []
	for i in 9000:
		var at := Vector3(dice.randf_range(-47.0, 39.0), 0, dice.randf_range(-29.0, 29.0))
		var out := minf(maxf(absf(at.x) - 32.5, absf(at.z) - 23.0), maxf(maxf(-46.6 - at.x, at.x + 22.0), absf(at.z) - 11.0))
		if out > 6.0 * dice.randf() or at.x < -46.6:          # 둘레의 땅으로 성기게 번져 금이 보이지 않는다
			continue
		at += Vector3(CISTERN.x, 0, CISTERN.z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 30, at.z), Vector3(at.x, CISTERN.y + 2.0, at.z), 1))
		if hit.is_empty():
			continue
		if hit.normal.y > 0.7 and hit.position.y > Country.height(at.x, at.z) - 0.05:
			spots.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(1.2, 2.3)), hit.position))
	if spots.size() < 200:
		return
	_sod = Node3D.new()
	add_child(_sod)
	var beds := {}          # 열두 걸음마다 나눠 담아 보이지 않는 쪽은 그리지 않는다
	for spot in spots:
		beds.get_or_add(Vector2i((Vector2(spot.origin.x, spot.origin.z) / 14.0).floor()), []).append(spot)
	for key: Vector2i in beds:
		var middle := Vector3((key.x + 0.5) * 14.0, 8, (key.y + 0.5) * 14.0)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = WildPlaces.pieces.sodtuft.values()[0]
		many.instance_count = beds[key].size()
		for i in many.instance_count:
			many.set_instance_transform(i, beds[key][i].translated(-middle))
		var bed := MultiMeshInstance3D.new()
		bed.multimesh = many
		bed.material_override = WildPlaces.look("roofgrass")
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.visibility_range_end = 62.0
		bed.position = middle
		_sod.add_child(bed)


## 도시 밑 저장고의 돌길 아래, 물이 발목에 오는 바닥인가
static func in_basin(at: Vector3) -> bool:
	return at.y < CISTERN.y - 0.1 and absf(at.x - CISTERN.x) < 42.0 and absf(at.z - CISTERN.z) < 24.0 and Indoors.now() == ""


## 가까이 왔을 때만 켜는 것: 저장고의 불, 강물의 등불
func _scenery(camera: Camera3D) -> void:
	if camera == null:
		return
	var eye := camera.global_position
	_gold.visible = Vector2(eye.x, eye.z).distance_to(Vector2(-2290, -130)) < 420.0
	var under := Vector2(eye.x, eye.z).distance_to(Vector2(CISTERN.x, CISTERN.z)) < 80.0
	if under and _fires.is_empty():
		for one: Array in BOWLS:
			var fire := WarFire.new(false, 0.0)
			fire.scale = Vector3.ONE * (0.34 if one[0] < -30 else 0.5)
			fire.position = CISTERN + Vector3(one[0], one[1], one[2])
			add_child(fire)
			_fires.append(fire)
	if under and _sod == null:
		_sow()
	if _sod != null:
		_sod.visible = under
	for fire in _fires:
		fire.visible = under
		fire.process_mode = Node.PROCESS_MODE_INHERIT if under else Node.PROCESS_MODE_DISABLED
	var lit := Day.night > 0.35 and Vector2(eye.x, eye.z).distance_to(FROM) < 420.0 and Indoors.now() == ""
	if lit and _lamps == null:
		_float()
		for at: Vector2 in [Vector2(-1877, 193), Vector2(-1876, 202)]:          # 시렁에 건 등불의 빛
			var glow := OmniLight3D.new()
			glow.light_color = Color(1.0, 0.56, 0.20)
			glow.omni_range = 11.0
			glow.light_energy = 2.2
			glow.position = Wilds.on(at.x, at.y, 2.1)
			_lamps.add_child(glow)
	if _lamps != null:
		_lamps.visible = lit


func _float() -> void:
	WildPlaces.gather()
	for start: Vector2 in [Vector2(-1921, 150), Vector2(-1906, 150), Vector2(-1893, 158), Vector2(-1889, 170), Vector2(-1889, 182), Vector2(-1890, 194), Vector2(-1896, 206)]:
		var at := start
		var path := PackedVector3Array()
		for i in 260:
			var level := Wilds.water_at(Vector3(at.x, 0, at.y))
			var flow := Country.flow_at(Vector3(at.x, 0, at.y))
			if level == -INF or flow.length() < 0.02:
				break
			path.append(Vector3(at.x, level, at.y))
			at += flow.normalized() * 1.2
		if path.size() > 40:
			_paths.append(path)
	_lamps = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var whole := ArrayMesh.new()
	for stuff: String in WildPlaces.pieces["floatlamp"]:
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, WildPlaces.pieces["floatlamp"][stuff].surface_get_arrays(0))
		whole.surface_set_material(whole.get_surface_count() - 1, WildPlaces.look(stuff))
	var shine := PlaneMesh.new()
	shine.size = Vector2.ONE
	whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shine.surface_get_arrays(0))
	var halo := ShaderMaterial.new()
	halo.shader = load(Wilds.FOLDER + "shaders/halo.gdshader")
	halo.render_priority = 2
	whole.surface_set_material(whole.get_surface_count() - 1, halo)
	many.mesh = whole
	many.instance_count = LAMPS if not _paths.is_empty() else 0
	many.custom_aabb = AABB(Vector3(-2120, -12, 100), Vector3(300, 12, 420))
	_lamps.multimesh = many
	_lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamps)


func _drift() -> void:
	var now := Time.get_ticks_msec() * 0.001
	for i in _lamps.multimesh.instance_count:
		var path := _paths[i % _paths.size()]
		var go := fposmod(now * 0.28 + i * 31.7, path.size() - 2.0)
		var at := path[int(go)].lerp(path[int(go) + 1], fmod(go, 1.0))
		at += Vector3(1.6 * sin(i * 2.1 + now * 0.05), 0.02 * sin(now * 1.3 + i), 1.6 * cos(i * 1.7))
		var small := smoothstep(0.0, 6.0, go) * smoothstep(0.0, 12.0, path.size() - 2.0 - go)
		_lamps.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3 + now * 0.07).scaled(Vector3.ONE * maxf(0.01, small * 1.5)), at))


## 지금 선 곳의 이름
static func name_at(at: Vector3) -> String:
	if at.x < -2560.0 or at.x > -1060.0 or at.z < -1560.0 or at.z > 1260.0:
		return ""
	for one: Array in WildPlaces.SPOTS:
		if Vector2(at.x, at.z).distance_to(one[1]) < one[2]:
			return one[0]
	return "큰 강가"
