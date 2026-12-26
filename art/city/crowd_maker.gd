extends Node
## 인파를 가볍게 그리는 모형을 만든다. 사람마다 game/city/people/<이름>.res 하나.
## 사용: godot --headless --path game --fixed-fps 60 -s ../art/city/crowd.gd -- city12 city14 ...   (light.gd 다음에)
##
## 실제 사람(PersonBody, PersonWalk)을 세워 걷고 말하고 앉게 하고, 그동안 뼈가 놓인 자리를 그림 한 장에 적는다(한 줄이 한 장면, 뼈마다 3칸).
## 게임은 그림을 읽어 점을 옮기므로 수백 명을 한꺼번에 그릴 수 있다. 모형은 거리에 따라 셋이다.

const OUT := "res://city/people/"
const PEOPLE := "res://people/models/"
const SPEED := 1.12              ## 이 빠르기로 걸으며 적는다
## 몸짓: [장면 수, 길이(초)]. walk의 길이는 두 걸음에 걸린 시간으로 잰다
const CLIPS := {"walk": [24, 0.0], "stand": [18, 6.0], "talk": [48, 7.0], "listen": [18, 5.0], "browse": [30, 6.0], "sit": [18, 6.0], "clap": [22, 1.9], "run": [18, 0.0]}
const LOOP := 0.7                ## 끝이 처음과 이어지도록 이만큼은 섞는다(초)
const FEW := 480                 ## 가장 먼 모형의 삼각형 수
const LEVELS := [1.0, 0.34, 0.085]     ## 거리마다 남기는 삼각형의 비율
var _root: Node3D
var _body: PersonBody
var _skin: Skin
var _bones := PackedInt32Array()


func work(people: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var ground := StaticBody3D.new()
	var plane := CollisionShape3D.new()
	plane.shape = WorldBoundaryShape3D.new()
	ground.add_child(plane)
	add_child(ground)
	for i in 3:
		await get_tree().physics_frame
	for who in people:
		await _person(who)


func _person(who: String) -> void:
	seed(hash(who))
	_root = Node3D.new()
	add_child(_root)
	var figure := PersonLook.make_far(who)
	_root.add_child(figure)
	var voice := AudioStreamPlayer3D.new()
	_root.add_child(voice)
	_body = PersonBody.new()
	_root.add_child(_body)
	_body.owner = _root
	_body.setup(figure, voice, who, true)
	_body.set_process(false)
	var whole: MeshInstance3D = _body.skeleton.get_node("whole")
	_skin = whole.skin
	_bones.clear()
	for i in _skin.get_bind_count():
		var bone := _skin.get_bind_bone(i)
		_bones.append(bone if bone >= 0 else _body.skeleton.find_bone(_skin.get_bind_name(i)))
	var rows: Array[PackedFloat32Array] = []
	var clips := {}
	var stride := 0.0
	for clip: String in CLIPS:
		var shots: Array[PackedFloat32Array] = []
		var length: float = CLIPS[clip][1]
		var count: int = CLIPS[clip][0]
		if clip in ["walk", "run"]:
			var found := _record_steps(count, SPEED if clip == "walk" else 2.5)
			shots = found[0]
			length = found[1]
			if clip == "walk":
				stride = found[2]
		else:
			shots = _record(clip, count, length)
		shots.append(shots[0])            # 마지막 장면 다음에 처음을 한 번 더 두면 늘 다음 줄과 섞을 수 있다
		clips[clip] = [rows.size(), count, length]
		rows.append_array(shots)
	var wide := _bones.size() * 3
	var data := PackedFloat32Array()
	for row in rows:
		data.append_array(row)
	var image := Image.create_from_data(wide, rows.size(), false, Image.FORMAT_RGBAF, data.to_byte_array())
	image.convert(Image.FORMAT_RGBAH)
	var found := Resource.new()
	found.set_meta("poses", ImageTexture.create_from_image(image))
	found.set_meta("clips", clips)
	found.set_meta("stride", stride)
	var meshes := []
	for i in LEVELS.size():
		meshes.append(_simplify(whole.mesh, LEVELS[i], who))
	found.set_meta("meshes", meshes)
	found.set_meta("height", _body.height())
	ResourceSaver.save(found, OUT + who + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: 뼈 %d, 장면 %d, 두 걸음 %.2fm, 삼각형 %s, %dKB" % [who, _bones.size(), rows.size(), stride, str(meshes.map(func(m: Mesh) -> int: return m.surface_get_array_index_len(0) / 3)),
			FileAccess.open(OUT + who + ".res", FileAccess.READ).get_length() / 1024])
	_root.queue_free()
	await get_tree().process_frame


func _tick(delta: float) -> void:
	_body._process(delta)


## 지금 뼈가 놓인 자리. 뼈마다 3 x 4 행렬의 세 줄
func _pose() -> PackedFloat32Array:
	var row := PackedFloat32Array()
	for i in _bones.size():
		var at := _body.skeleton.get_bone_global_pose(_bones[i]) * _skin.get_bind_pose(i)
		row.append_array([at.basis.x.x, at.basis.y.x, at.basis.z.x, at.origin.x, at.basis.x.y, at.basis.y.y, at.basis.z.y, at.origin.y, at.basis.x.z, at.basis.y.z, at.basis.z.z, at.origin.z])
	return row


## 두 걸음을 고르게 나누어 적는다. [장면들, 걸린 시간, 간 거리]
func _record_steps(count: int, speed: float) -> Array:
	var walk := _body.walk
	walk.speed = speed
	walk.stand_at(Vector3.ZERO, 0.0)
	_body.looking = false
	walk.go([Vector3(0, 0, 60)] as Array[Vector3])
	var step := 1.0 / 120.0
	for i in 480:
		_straight()
		_tick(step)
	var last := 0.0
	while true:                     # 왼발을 떼는 때를 기다린다
		_straight()
		_tick(step)
		var now: float = walk._feet[0].time
		if last < 0.0 and now >= 0.0:
			break
		last = now
	var from := _root.position.z
	var shots: Array[PackedFloat32Array] = []
	last = 0.0
	while true:
		shots.append(_pose())
		_straight()
		_tick(step)
		var now: float = walk._feet[0].time
		if last < 0.0 and now >= 0.0:
			break
		last = now
	var far := _root.position.z - from
	var picked: Array[PackedFloat32Array] = []
	for i in count:
		picked.append(shots[int(i * shots.size() / float(count))])
	walk.stop()
	walk.stand_at(Vector3.ZERO, 0.0)
	return [picked, shots.size() * step, far]


## 앞만 보고 걷는다
func _straight() -> void:
	_body._idle_wait = 9.0
	_body._idle_look = Vector2(_body._face_yaw, _body._face_pitch + 2.0)
	_body._habit_wait = 9.0


func _record(clip: String, count: int, length: float) -> Array[PackedFloat32Array]:
	var step := 1.0 / 60.0
	_body._habit = ""
	_body._habit_much = 0.0
	_body._habit_wait = 60.0
	_body.walk.stand_at(Vector3.ZERO, 0.0)
	_body.rest_hands = {}
	var acts := []
	match clip:
		"talk": acts = [[0.5, "beat"], [2.9, "open"], [4.9, "beat_left"]]
		"clap": acts = [[0.0, "clap"]]
		"listen":
			_body._habit = "clasp"
			_body._habit_wait = 60.0
		"browse":
			_body._habit = "hip"
			_body._habit_wait = 60.0
			acts = [[2.0, "chin"]]
		"sit":
			_body.walk.sit(Vector3(0, 0, -0.42), 0.0, 0.46, true)
			var hip := _body.walk
			_body.rest_hands = {"left": {at = Vector3(0.12, 0.60, -0.02), along = Vector3(-0.2, 0.05, 1), much = 1.0, fist = 0.2}, "right": {at = Vector3(-0.12, 0.60, -0.02), along = Vector3(0.2, 0.05, 1), much = 1.0, fist = 0.2}}
	for i in 240:                   # 몸이 자리를 잡을 때까지
		_look_for(clip, 0.0)
		if clip == "clap" and i == 239 - 114:
			_body.act("clap")
		_tick(step)
	var shots: Array[PackedFloat32Array] = []
	var total := int((length + LOOP) / step) + 3
	for i in total:
		for act: Array in acts:
			if absf(i * step - act[0]) < step * 0.5:
				_body.act(act[1])
		_look_for(clip, i * step)
		shots.append(_pose())
		_tick(step)
	var picked: Array[PackedFloat32Array] = []
	for i in count:
		var t := length * i / count
		var row := shots[int(t / step)].duplicate()
		if t < LOOP:                # 처음 조금은 끝난 뒤의 모습에서 이어진다
			var after := shots[int((t + length) / step)]
			var part := smoothstep(0.0, 1.0, t / LOOP)
			for k in row.size():
				row[k] = lerpf(after[k], row[k], part)
		picked.append(row)
	if clip == "sit":
		_body.walk.get_up()
		_body.walk.stand_at(Vector3.ZERO, 0.0)
		_body.rest_hands = {}
	return picked


## 몸짓마다 보는 곳
func _look_for(clip: String, t: float) -> void:
	var turn := Vector2(_body._face_yaw, _body._face_pitch)
	match clip:
		"browse": turn += Vector2(sin(t * TAU / 6.0) * 22.0, 24.0)
		"stand": turn += Vector2(sin(t * TAU / 6.0) * 20.0, 0.0)
		"sit": turn += Vector2(sin(t * TAU / 6.0) * 16.0, 3.0)
		"talk": turn += Vector2(sin(t * TAU / 7.0) * 7.0, 1.0 + sin(t * TAU / 3.5) * 2.0)
		"listen": turn += Vector2(sin(t * TAU / 5.0) * 4.0, 2.0 + sin(t * TAU / 2.5) * 2.5)
	_body._idle_look = turn
	_body._idle_wait = 9.0


## 가까이 모인 점들을 하나로 합쳐 삼각형이 most보다 적어질 때까지 줄인다. 스무 걸음 밖에서만 보인다
func _cluster(arrays: Array, index: PackedInt32Array, most: int) -> PackedInt32Array:
	var cell := 0.03
	while true:
		var place := {}
		var found := PackedInt32Array()
		var seen := {}
		for i in range(0, index.size(), 3):
			var three := []
			for k in 3:
				var at := index[i + k]
				var key := "%s %d" % [(arrays[Mesh.ARRAY_VERTEX][at] / cell).round(), int(arrays[Mesh.ARRAY_TEX_UV][at].x)]
				three.append(place.get_or_add(key, at))
			var mark: Array = three.duplicate()
			mark.sort()
			if three[0] != three[1] and three[1] != three[2] and three[0] != three[2] and not seen.has(mark):
				seen[mark] = true
				found.append_array(three)
		if found.size() / 3 <= most or cell > 0.09:
			return found
		cell *= 1.12
	return index


## 뼈와 무게를 셰이더가 읽는 자리로 옮기고, 삼각형을 줄인다
func _simplify(mesh: Mesh, keep: float, who: String) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if keep < 1.0:
		var maker := ImporterMesh.new()
		var bare := []
		bare.resize(Mesh.ARRAY_MAX)
		for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			bare[kind] = arrays[kind]
		maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, bare)
		maker.generate_lods(60.0, 60.0, [])
		var goal := index.size() * keep
		for i in maker.get_surface_lod_count(0):
			var lod := maker.get_surface_lod_indices(0, i)
			if absf(lod.size() - goal) < absf(index.size() - goal):
				index = lod
	if keep < 0.2:
		index = _cluster(arrays, index, FEW)
	var total: int = arrays[Mesh.ARRAY_VERTEX].size()
	var each: int = arrays[Mesh.ARRAY_BONES].size() / total
	var place := {}
	var fresh := PackedInt32Array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var spots := PackedVector2Array()
	var bones := PackedByteArray()
	var weights := PackedByteArray()
	for at in index:
		if not place.has(at):
			place[at] = points.size()
			points.append(arrays[Mesh.ARRAY_VERTEX][at])
			normals.append(arrays[Mesh.ARRAY_NORMAL][at])
			colors.append(arrays[Mesh.ARRAY_COLOR][at])
			spots.append(arrays[Mesh.ARRAY_TEX_UV][at] if arrays[Mesh.ARRAY_TEX_UV] else Vector2.ZERO)
			var pairs := []
			for k in each:
				pairs.append([arrays[Mesh.ARRAY_WEIGHTS][at * each + k], arrays[Mesh.ARRAY_BONES][at * each + k]])
			pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			var sum := 0.0
			for k in 4:
				sum += pairs[k][0]
			for k in 4:
				bones.append(pairs[k][1])
				weights.append(roundi(pairs[k][0] / sum * 255.0))
		fresh.append(place[at])
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_COLOR] = colors
	made[Mesh.ARRAY_TEX_UV] = spots
	made[Mesh.ARRAY_CUSTOM0] = bones
	made[Mesh.ARRAY_CUSTOM1] = weights
	made[Mesh.ARRAY_INDEX] = fresh
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	out.custom_aabb = AABB(Vector3(-0.9, -0.1, -0.9), Vector3(1.8, 2.2, 1.8))
	return out
