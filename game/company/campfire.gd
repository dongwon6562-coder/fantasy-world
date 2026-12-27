class_name Campfire
extends Node3D
## 길에서 쉬어 가는 모닥불. 걸터앉을 통나무와 솥, 짚자리가 있다. 곁에 있으면 상처가 빨리 아물고, 동료가 불을 지키는 동안 아침까지 잘 수 있다.
## 자리는 모두 모닥불에서 본 자리다. 모형은 고블린 천막의 것을 빌려 쓴다(art/guild/camp.py).

const SIZE := 1.1
const SEATS := [Vector3(1.25, 0, 0.55), Vector3(-1.15, 0, 0.75)]        ## 통나무 가운데. 앞은 플레이어, 뒤는 동료
const LOG_TOP := 0.225
const BED := Vector3(0.35, 0, 2.15)
const CLEARED := 2.9            ## 풀이 밟혀 누운 둘레
const LIGHTS := 2.6              ## 부싯돌을 쳐서 불이 붙기까지
const ROOM := 2.5                ## 이만큼은 둘레가 비어야 한다
const WARMS := 60.0              ## 불가에서 상처가 다 아무는 시간(초)
const STAYS := 60.0              ## 떠난 뒤 이만큼 멀어지면 치운다

var _fire: HearthFire
var _light := OmniLight3D.new()
var _noise := FastNoiseLite.new()
var _time := 0.0
var _burn := 0.0                 # 불이 붙은 정도 0~1
var _over := false
var _seated := false
var _bed: Room
var _flint := AudioStreamPlayer3D.new()


## 그 둘레에서 불을 피울 만큼 비고 평평한 곳을 찾는다. 없으면 INF
static func find_place(world: World3D, near: Vector3, way: Vector3, but: Array[RID]) -> Vector3:
	var space := world.direct_space_state
	for far: float in [2.6, 3.6, 4.8]:
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
			var middle := near + way.rotated(Vector3.UP, turn) * far
			var ground := _ground(space, middle, but)
			if not ground.is_finite() or absf(ground.y - near.y) > 1.2:
				continue
			var fits := true
			for i in 10:
				var point := ground + Vector3(sin(TAU * i / 10.0), 0, cos(TAU * i / 10.0)) * (ROOM if i % 2 == 0 else ROOM * 0.55)
				var foot := _ground(space, point, but)
				if not foot.is_finite() or absf(foot.y - ground.y) > 0.32:
					fits = false
					break
				var query := PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 0.7, foot + Vector3.UP * 0.7)
				query.exclude = but
				if space.intersect_ray(query):
					fits = false
					break
			if fits:
				return ground
	return Vector3.INF


static func _ground(space: PhysicsDirectSpaceState3D, at: Vector3, but: Array[RID]) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, at + Vector3.DOWN * 2.5)
	query.exclude = but
	var hit := space.intersect_ray(query)
	return hit.position if hit and hit.normal.y > 0.88 else Vector3.INF


## 장면에 넣고 자리를 정한 다음에 부른다. lit이면 이미 타고 있다
func setup(lit: bool) -> void:
	_burn = float(lit)
	_noise.frequency = 1.0
	_build()
	var middle := to_global(Vector3(0.1, 0, 0.75))
	RenderingServer.global_shader_parameter_set("camp", Vector4(middle.x, middle.y, middle.z, CLEARED))
	var sit := Spot.new(_seat(0) + Vector3(0, 0.25, 0), 2.2, func() -> String: return "" if _over or _burn < 1.0 or _seated else "불가에 앉기")
	sit.used.connect(_sit)
	add_child(sit)
	var rise := Spot.new(Vector3(0, 0.15, 0), 2.4, func() -> String: return "일어나기" if _seated else "")
	rise.used.connect(_stand)
	add_child(rise)
	if not lit:
		_flint.stream = load("res://company/sounds/flint.ogg")
		_flint.unit_size = 4.0
		_flint.position.y = 0.3
		add_child(_flint)
		_flint.play()


func _build() -> void:
	var all: Node = load(GoblinCamp.MODEL).instantiate()
	for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var name_ := String(node.name).split("__")
		if name_[0] == "fire":
			_put(node.mesh, name_[1], Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO))
		elif name_[0] == "tent" and name_[1] in ["straw", "wool"]:
			_put(_low_part(node.mesh), name_[1], Transform3D(Basis(Vector3.UP, PI / 2.0), BED + Vector3(0, 0.07 if name_[1] == "wool" else 0.02, 0)))
	all.free()
	_fire = HearthFire.new()
	_fire.setup(Vector3(0, 0.10, 0), 0.72, 14.0)
	add_child(_fire)
	_light.position = Vector3(0, 0.75, 0)
	_light.light_color = Color(1.0, 0.48, 0.17)
	_light.omni_range = 7.5
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 40.0
	add_child(_light)
	_bed = Room.new()
	_bed.is_inn = false
	_bed.words = "불가에서 자기"
	_bed.pillow = BED + Vector3(-0.55, 0.02, 0)
	_bed.bedside = BED + Vector3(0.0, 0.1, 0.75)
	_bed.middle = BED + Vector3(0, 0.2, 0)
	_bed.window = Vector3(0.6, 1.0, 0)
	_bed.gaze = Vector3(0.75, 0.55, -0.6)
	_bed.lying = 0.42


## 천막에서 땅에 깔린 것만 남긴다. 지붕을 기운 천 조각은 뺀다
static func _low_part(mesh: Mesh) -> ArrayMesh:
	var parts := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var all: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0, all.size(), 3):
		if points[all[i]].y < 0.3 and points[all[i + 1]].y < 0.3 and points[all[i + 2]].y < 0.3:
			kept.append_array(all.slice(i, i + 3))
	parts[Mesh.ARRAY_INDEX] = kept
	var low := ArrayMesh.new()
	low.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return low


func _put(mesh: Mesh, stuff: String, at: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	node.material_override = HouseModel.material("camp_" + stuff, GoblinCamp.LOOKS[stuff][0], GoblinCamp.LOOKS[stuff][1])
	node.visibility_range_end = 60.0
	if stuff != "bark":
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _seat(i: int) -> Vector3:
	return SEATS[i] * SIZE


func height() -> float:
	return LOG_TOP * SIZE


func seat_of_friend() -> Vector3:
	return to_global(_seat(1))


## 불을 가로지르지 않고 자리까지 가는 길
func way_to_seat(from: Vector3) -> Array[Vector3]:
	var here := to_local(from)
	var seat := _seat(1)
	var path: Array[Vector3] = []
	var a := atan2(here.x, here.z)
	var turn := angle_difference(a, atan2(seat.x, seat.z))
	for i in range(1, 4):
		if absf(turn) > 0.5:
			var angle := a + turn * i / 4.0
			path.append(to_global(Vector3(sin(angle), 0, cos(angle)) * 2.0))
	path.append(to_global(seat * 1.12))
	return path


func is_lit() -> bool:
	return _burn >= 1.0 and not _over


func is_seated() -> bool:
	return _seated


func is_over() -> bool:
	return _over


## 자리를 뜬다. 불은 재를 덮고, 멀어진 뒤에 치운다
func leave() -> void:
	if _over:
		return
	_over = true
	if _seated:
		_stand()


func _sit() -> void:
	_seated = true
	var player := _player()
	var seat := to_global(_seat(0) * 1.02)
	var to_friend := seat_of_friend().lerp(global_position, 0.55) + Vector3(0, 0.55, 0)
	player.sit(seat, (to_friend - (seat + Vector3(0, 0.95, 0))).normalized(), 0.95)


func _stand() -> void:
	_seated = false
	var out := _seat(0) * 1.5
	_player().stand(Vector3.INF if not is_inside_tree() else to_global(out) + Vector3(0, 0.15, 0))


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_time += delta
	if _over:
		_burn = move_toward(_burn, 0.0, delta / 3.0)
	elif _burn < 1.0 and _time > LIGHTS:
		_burn = move_toward(_burn, 1.0, delta / 1.8)
	if not _over and _burn >= 1.0 and _bed.get_parent() == null:
		add_child(_bed)
	elif _over and is_instance_valid(_bed) and _bed.get_parent() != null and not _bed.is_taken():
		_bed.queue_free()
	_fire.visible = _burn > 0.02
	_fire.scale = Vector3.ONE * lerpf(0.35, 1.0, _burn)
	_fire.listen(_burn > 0.3)
	_light.visible = _burn > 0.02
	_light.light_energy = _burn * lerpf(2.8, 0.9, Day.light) * (1.0 + _noise.get_noise_1d(_time * 7.0) * 0.24 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.16)
	var player := _player()
	if player == null:
		return
	var away := player.global_position.distance_to(global_position)
	if is_lit() and away < 3.5:
		player.wounds.heal(delta / WARMS)
	if _over and away > STAYS and not is_instance_valid(_bed):
		queue_free()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("camp", Vector4.ZERO)
	if is_instance_valid(_bed) and _bed.get_parent() == null:
		_bed.free()
