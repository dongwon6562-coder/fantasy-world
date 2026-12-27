extends SceneTree
## warden.py가 만든 갑옷 조각들을 재질마다 한 덩어리로 이어, 돌트롤의 뼈대에 바로 입힐 모형으로 굽는다.
## godot --headless --path game -s ../art/guild/warden.gd -- <warden.glb>   -> game/guild/models/warden.res

const TO := "res://guild/models/warden.res"
const NEAR := {"arm": 0.30, "elbow": 0.17, "hand": 0.15, "knee": 0.18, "leg": 0.27}      ## 갑옷 틈으로 속이 보이는 마디와 둘레
const LAYOUT := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT

var _bags := {}
var _skeleton: Skeleton3D


func _initialize() -> void:
	var file := GLTFDocument.new()
	var state := GLTFState.new()
	file.append_from_file(OS.get_cmdline_user_args()[0], state)
	var all := file.generate_scene(state)
	var troll: Node = load("res://people/models/troll.glb").instantiate()
	_skeleton = troll.find_children("*", "Skeleton3D", true, false)[0]
	var kept := Resource.new()
	var blade := {}
	for piece: Node in all.get_children():
		for part: Node in piece.get_children():
			var stuff := String(part.name).split("__")[1]
			var mesh: Mesh = part.mesh.get_mesh() if part is ImporterMeshInstance3D else part.mesh
			if piece.name == "blade":
				blade[stuff] = _bake(mesh.surface_get_arrays(0), Mesh.ARRAY_CUSTOM_RGB_FLOAT * 0 + LAYOUT)
			else:
				_sew(String(piece.name), stuff, mesh.surface_get_arrays(0))
	for mesh: MeshInstance3D in troll.find_children("skin_*", "MeshInstance3D", true, false):
		if mesh.name != "skin_head":
			_lining(mesh)
	var armor := {}
	for stuff: String in _bags:
		var bag: Dictionary = _bags[stuff]
		var to := []
		to.resize(Mesh.ARRAY_MAX)
		for slot: int in bag:
			to[slot] = bag[slot]
		armor[stuff] = _bake(to, LAYOUT)
		print(stuff, " ", bag[Mesh.ARRAY_INDEX].size() / 3)
	kept.set_meta("armor", armor)
	kept.set_meta("blade", blade)
	print("saved ", ResourceSaver.save(kept, TO, ResourceSaver.FLAG_COMPRESS))
	quit()


func _bag(stuff: String) -> Dictionary:
	if not _bags.has(stuff):
		_bags[stuff] = {Mesh.ARRAY_VERTEX: PackedVector3Array(), Mesh.ARRAY_NORMAL: PackedVector3Array(), Mesh.ARRAY_COLOR: PackedColorArray(), Mesh.ARRAY_TEX_UV: PackedVector2Array(), Mesh.ARRAY_BONES: PackedInt32Array(), Mesh.ARRAY_WEIGHTS: PackedFloat32Array(), Mesh.ARRAY_INDEX: PackedInt32Array()}
	return _bags[stuff]


## 조각 하나를 뼈에 묶는다. "half_"는 윗마디와 반씩, 망토는 아래로 갈수록 허리를 따른다
func _sew(piece: String, stuff: String, from: Array) -> void:
	var bag := _bag(stuff)
	var name := piece.split("-")[0]
	var bone := _skeleton.find_bone(name.trim_prefix("half_"))
	assert(bone >= 0, piece)
	var other := _skeleton.get_bone_parent(bone) if name.begins_with("half_") else bone
	var share := 0.5
	var hips := _skeleton.find_bone("hips")
	var first: int = bag[Mesh.ARRAY_VERTEX].size()
	for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		bag[slot].append_array(from[slot])
	for k in from[Mesh.ARRAY_VERTEX].size():
		if stuff == "rag" and name == "spine_3":
			other = hips
			share = 1.0 - minf(from[Mesh.ARRAY_COLOR][k].g * 1.3, 0.85)
		bag[Mesh.ARRAY_BONES].append_array([bone, other, 0, 0])
		bag[Mesh.ARRAY_WEIGHTS].append_array([share, 1.0 - share, 0.0, 0.0])
	for k: int in from[Mesh.ARRAY_INDEX]:
		bag[Mesh.ARRAY_INDEX].append(k + first)


## 갑옷 틈으로 보이는 데만 몸을 남긴다
func _lining(mesh: MeshInstance3D) -> void:
	var from := mesh.mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
	var wide := bones.size() / spots.size()
	var skin := mesh.skin
	var centers := []
	for side in ["left_", "right_"]:
		for joint: String in NEAR:
			centers.append([_skeleton.get_bone_global_rest(_skeleton.find_bone(side + joint)).origin, NEAR[joint]])
	var bag := _bag("mail")
	var to := {}
	for tri in from[Mesh.ARRAY_INDEX].size() / 3:
		var corner: int = from[Mesh.ARRAY_INDEX][tri * 3]
		var at := spots[corner]
		var bone := _name(skin, bones[corner * wide])
		var finger := bone.contains("hand_")
		if at.y > 1.75 and not bone.contains("arm") and not bone.contains("elbow"):
			continue                     # 목과 어깨는 깃과 덮개가 다 가린다
		if not finger and not centers.any(func(c: Array) -> bool: return at.distance_to(c[0]) < c[1]):
			continue
		for k in 3:
			var i: int = from[Mesh.ARRAY_INDEX][tri * 3 + k]
			if not to.has(i):
				to[i] = bag[Mesh.ARRAY_VERTEX].size()
				bag[Mesh.ARRAY_VERTEX].append(spots[i])
				bag[Mesh.ARRAY_NORMAL].append(from[Mesh.ARRAY_NORMAL][i])
				bag[Mesh.ARRAY_COLOR].append(Color(0.75, 0.3, 0.2))
				bag[Mesh.ARRAY_TEX_UV].append(from[Mesh.ARRAY_TEX_UV][i])
				for w in 4:
					bag[Mesh.ARRAY_BONES].append(_skeleton.find_bone(_name(skin, bones[i * wide + w])))
					bag[Mesh.ARRAY_WEIGHTS].append(weights[i * wide + w])
			bag[Mesh.ARRAY_INDEX].append(to[i])


func _name(skin: Skin, bind: int) -> String:
	var name := skin.get_bind_name(bind)
	return name if name else _skeleton.get_bone_name(skin.get_bind_bone(bind))


## 선 자세의 자리와 겉의 방향을 따로 적어 둔다. 무늬와 이끼가 움직임을 따라 미끄러지지 않게 한다
func _bake(arrays: Array, layout: int) -> ArrayMesh:
	arrays = arrays.duplicate()
	var tool := SurfaceTool.new()
	arrays[Mesh.ARRAY_TANGENT] = null
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	var to := tool.commit_to_arrays()
	var at := PackedFloat32Array()
	var way := PackedFloat32Array()
	for k in to[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = to[Mesh.ARRAY_VERTEX][k]
		var n: Vector3 = to[Mesh.ARRAY_NORMAL][k]
		at.append_array([p.x, p.y, p.z])
		way.append_array([n.x, n.y, n.z])
	to[Mesh.ARRAY_CUSTOM0] = at
	to[Mesh.ARRAY_CUSTOM1] = way
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, to, [], {}, null, "", layout)
	made.generate_lods(25.0, 60.0, [])
	return made.get_mesh()
