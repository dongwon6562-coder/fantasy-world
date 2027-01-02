class_name WildGrass
extends Node3D
## 벌판의 풀. 같은 포기 묶음을 보는 사람 둘레의 칸마다 옮겨 놓고, 키와 자리는 셰이더가 땅의 그림에서 읽는다.

const CELLS := [4.0, 6.0, 8.0, 12.0]             ## 둘레마다 묶음 하나의 크기. 작을수록 화면 밖의 것을 잘 뺀다
const RINGS := [[0.0, 7.0], [7.0, 17.0], [17.0, 36.0], [36.0, 68.0]]       ## 멀수록 간단한 포기가 선다
const SPACE := [0.80, 0.80, 1.0, 1.2]            ## 포기 사이(m)
## 포기마다 [이삭, 잎, 바닥 잎]의 수, 마디, 퍼진 너비, 잎의 굵기
const TUFTS := [[[6, 36, 96], 3, 0.66, 0.0064], [[5, 21, 31], 2, 0.72, 0.0125], [[2, 11, 16], 2, 0.82, 0.023], [[2, 7, 7], 1, 0.95, 0.038]]

## 밭에 심은 것: 이삭 달린 줄기가 빽빽하다
const SOWN_SPACE := [0.50, 0.60, 0.80, 1.2]
const SOWN := [[[26, 10, 0], 3, 0.40, 0.0062], [[20, 6, 0], 2, 0.46, 0.0105], [[14, 4, 0], 2, 0.60, 0.018], [[11, 3, 0], 1, 0.90, 0.034]]

## 숲 바닥의 고사리: [잎줄기 수, 한쪽 깃의 수]
const FERN_RINGS := [[0.0, 9.0], [9.0, 26.0], [26.0, 52.0]]
const FERN_CELLS := [4.0, 8.0, 12.0]
const FERN_SPACE := [1.0, 1.0, 1.3]
const FERNS := [[8, 13], [7, 6], [6, 0]]

static var woods: Image         ## 8m마다 숲이 우거진 정도
static var cells: Image         ## 4m마다 밭이 들었는가: 0 없음, 100 섞임, 200 가득

var _sown := false
var _fern := false               # 숲 바닥의 고사리인가
var _country := false            # 나라의 밑땅(Country)에 심는 것인가
var _rings := []                 # [{nodes, look, many, count}]
var _grow := 1.0
var _pressed := false            # 갈대등이 풀을 눕혀 두었는가
var _player: Node3D


func _init(sown := false, country := false, fern := false) -> void:
	_fern = fern
	_sown = sown
	_country = country


func _ready() -> void:
	add_to_group("quality")
	if cells == null and not _country:
		cells = (load(Wilds.FOLDER + "textures/cells.png") as Texture2D).get_image()
	for i in _belts().size():
		var look := ShaderMaterial.new()
		look.shader = load((Country.FOLDER if _country else Wilds.FOLDER) + "shaders/grass.gdshader")
		if _country:
			Country.here.dress(look)
		else:
			Wilds.here.dress(look)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		look.set_shader_parameter("crop", 1.0 if _sown else 0.0)
		look.set_shader_parameter("fern", 1.0 if _fern else 0.0)
		many.mesh = _fronds.callv(FERNS[i]) if _fern else _tuft.callv(SOWN[i] if _sown else TUFTS[i])
		var wide: float = (FERN_CELLS if _fern else CELLS)[i]
		var side := roundi(wide / (FERN_SPACE if _fern else SOWN_SPACE if _sown else SPACE)[i])
		many.instance_count = side * side
		var order := range(side * side)          # 화질을 낮추면 뒤에서부터 덜 그린다: 고르게 성겨지도록 섞는다
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for k in range(order.size() - 1, 0, -1):
			var j := dice.randi_range(0, k)
			var kept: int = order[k]
			order[k] = order[j]
			order[j] = kept
		for k in order.size():
			many.set_instance_transform(k, Transform3D(Basis(), Vector3((order[k] % side + 0.5) * wide / side, 0, (order[k] / side + 0.5) * wide / side)))
		_rings.append({nodes = [], look = look, many = many, wide = wide, cell = Vector2i(9999, 9999)})
	set_quality(Quality.LEVELS[Quality.level])


func set_quality(now: Dictionary) -> void:
	_grow = now.grass
	for i in _rings.size():
		var ring: Dictionary = _rings[i]
		ring.many.visible_instance_count = int(ring.many.instance_count * clampf(0.45 + 0.55 * _grow, 0.3, 1.0))
		ring.look.set_shader_parameter("from", _belts()[i][0] * lerpf(0.6, 1.0, _grow))
		ring.look.set_shader_parameter("reach", _belts()[i][1] * lerpf(0.6, 1.0, _grow))
		ring.look.set_shader_parameter("last", 1.0 if i == _rings.size() - 1 else 0.0)
		ring.cell = Vector2i(9999, 9999)


func _belts() -> Array:
	return FERN_RINGS if _fern else RINGS


## 고사리 한 포기: 둥글게 휘어 퍼지는 잎줄기마다 깃이 두 줄로 난다. feathers가 0이면 잎줄기 하나를 길쭉한 면으로 그린다
func _fronds(count: int, feathers: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 29
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var t := PackedInt32Array()
	for b in count:
		var way := TAU * (b + dice.randf_range(-0.3, 0.3)) / count
		var out := Vector3(cos(way), 0, sin(way))
		var side := Vector3(-sin(way), 0, cos(way))
		var far := dice.randf_range(0.42, 0.66)
		var high := dice.randf_range(0.42, 0.66)
		var tone := dice.randf()
		var spine := func(f: float) -> Vector3: return out * far * (f * 0.55 + f * f * 0.45) + Vector3.UP * high * sin(f * 2.15) * 0.92
		if feathers == 0:
			for p in 3:
				var at: Vector3 = spine.call([0.12, 0.55, 1.0][p])
				var w: float = [0.05, 0.13, 0.01][p]
				for s: float in [-1.0, 1.0]:
					v.append(at + side * s * w)
					n.append((Vector3.UP + out * 0.35 + side * s * 0.3).normalized())
					c.append(Color([0.15, 0.7, 1.0][p], tone, 0.0))
			var from := v.size() - 6
			for q in 2:
				t.append_array([from + q * 2, from + q * 2 + 1, from + q * 2 + 2, from + q * 2 + 1, from + q * 2 + 3, from + q * 2 + 2])
			continue
		for p in feathers:
			var f := 0.16 + 0.84 * (p + 0.5) / feathers
			var at: Vector3 = spine.call(f)
			var run: Vector3 = (spine.call(minf(f + 0.05, 1.0)) - at).normalized()
			var long := 0.215 * sin(PI * clampf(1.06 - f, 0.0, 1.0) ** 0.72) * 1.02 + 0.012
			var thick := 0.84 * far / feathers * (0.62 if feathers > 8 else 0.70)
			for s: float in [-1.0, 1.0]:
				var tip := at + side * s * long + run * long * 0.34 - Vector3.UP * long * 0.24
				var i := v.size()
				if feathers < 9:          # 조금만 떨어져도 깃 하나는 세모 하나면 된다
					v.append_array([at - run * thick, at + run * thick, tip])
					for e in 3:
						n.append((Vector3.UP + out * 0.3 + side * s * 0.35).normalized())
						c.append(Color(clampf(f * 0.8 + 0.12, 0.0, 1.0), tone, 0.0))
					t.append_array([i, i + 1, i + 2])
					continue
				v.append_array([at - run * thick, at.lerp(tip, 0.45) + run * thick * 1.05, tip, at.lerp(tip, 0.45) - run * thick * 0.85])
				for e in 4:
					n.append((Vector3.UP + out * 0.3 + side * s * 0.35).normalized())
					c.append(Color(clampf(f * 0.8 + 0.12 + 0.1 * (e % 2), 0.0, 1.0), tone, 0.0))
				t.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## 한 포기: 이삭 달린 줄기, 휘어진 잎, 바닥을 덮는 짧은 잎의 수. 정점 색 R 높이, G 잎마다 다른 값, B 이삭
func _tuft(many: Array, most: int, wide: float, thick: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var t := PackedInt32Array()
	for b: int in many[0] + many[1] + many[2]:
		var kind := 0 if b < many[0] else 1 if b < many[0] + many[1] else 2
		var parts: int = [most, maxi(most - 1, 1), 1][kind]
		var a := dice.randf() * TAU
		var far := sqrt(dice.randf()) * wide
		var root := Vector3(cos(a) * far, 0, sin(a) * far)
		var way := dice.randf() * TAU
		var lean := Vector3(cos(way), 0, sin(way)) * dice.randf_range(0.06, 0.30)
		var side := Vector3(-sin(way), 0, cos(way)).rotated(Vector3.UP, dice.randf_range(-0.7, 0.7)) * thick * dice.randf_range(0.7, 1.3)
		var high := dice.randf_range(0.22, 0.62) if kind == 1 else dice.randf_range(0.07, 0.26)
		var ear := 1.0 if kind == 0 else 0.0
		if kind == 2:
			side *= 1.9 if _sown else 3.0
			lean *= 0.6
		if kind == 1 and not _sown:
			side *= 1.45
		if _sown:
			side *= 0.8 if ear else 1.0
			high = dice.randf_range(0.80, 1.0) if ear else dice.randf_range(0.45, 0.75)
			lean *= 0.55
		elif ear:
			high = dice.randf_range(0.62, 0.98)
			side *= 0.75
		var reach := clampf(high / 0.5, 0.32, 1.0)      # 짧은 잎은 바람에 덜 휘고 그늘에 있다
		var from := v.size()
		var tone := dice.randf()
		var face := side.cross(Vector3.UP).normalized() * 0.8 + Vector3.UP * 0.5
		# 밀은 가는 줄기 끝에 통통한 이삭이 달린다: [높이, 너비]
		var shape: Array = [] if not _sown or not ear or most == 1 else [[0.0, 0.75], [0.84, 0.5], [0.87, 1.6], [0.95, 1.55]] if most == 3 else [[0.0, 0.8], [0.80, 0.6], [0.87, 1.7]]
		parts = shape.size() if shape else parts
		for p in parts:
			var f: float = shape[p][0] if shape else float(p) / parts
			var at := root + Vector3.UP * high * f + lean * f * f
			var w := 1.0 - 0.45 * f
			if ear and p == parts - 1 and p > 0:
				w = 2.7 if _sown else 2.3
			if shape:
				w = shape[p][1]
			for s: float in [-1.0, 1.0]:
				v.append(at + side * s * w)
				n.append((face + side.normalized() * s * 0.4).normalized())
				c.append(Color(f * reach, tone, ear * smoothstep(0.845, 0.865, f) if shape else ear * smoothstep(0.45, 0.6, f)))
		v.append(root + Vector3.UP * high * (1.0 - 0.06 * lean.length()) + lean)
		n.append(face.normalized())
		c.append(Color(reach, tone, ear))
		for p in parts - 1:
			var i := from + p * 2
			t.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2])
		var last := from + (parts - 1) * 2
		t.append_array([last, last + 1, last + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	elif _country or _player.global_position.x > Wilds.WEST:
		for ring: Dictionary in _rings:
			ring.look.set_shader_parameter("walker", _player.global_position)
	if is_instance_valid(Toad.here) and (Toad.here.is_near() or _pressed):
		_pressed = Toad.here.is_near()
		for ring: Dictionary in _rings:
			ring.look.set_shader_parameter("flat_", Toad.here.trampled())
	var eye := camera.global_position
	for i in _rings.size():
		var ring: Dictionary = _rings[i]
		var cell := Vector2i(floori(eye.x / ring.wide), floori(eye.z / ring.wide))
		if cell != ring.cell:
			ring.cell = cell
			_spread(ring, cell, _belts()[i][0] * lerpf(0.6, 1.0, _grow), _belts()[i][1] * lerpf(0.6, 1.0, _grow))


## 이 칸에 그릴 것이 있는가. 밭이 가득한 칸에는 들풀이, 밭이 없는 칸에는 밀이 없다
func _grows(corner: Vector3, wide: float) -> bool:
	if _country:
		return Country.here.grows(corner.x, corner.z, wide, _sown, _fern)
	if _fern:
		if woods == null:
			woods = (load(Wilds.FOLDER + "textures/woods.png") as Texture2D).get_image()
		for r in range(floori((corner.z - Wilds.AREA.position.y) / 8.0), floori((corner.z + wide - 0.01 - Wilds.AREA.position.y) / 8.0) + 1):
			for c in range(floori((corner.x - Wilds.AREA.position.x) / 8.0), floori((corner.x + wide - 0.01 - Wilds.AREA.position.x) / 8.0) + 1):
				if woods.get_pixel(clampi(c, 0, woods.get_width() - 1), clampi(r, 0, woods.get_height() - 1)).r8 > 66:
					return true
		return false
	var a := Vector2i(((Vector2(corner.x, corner.z) - Wilds.AREA.position) / 4.0).floor())
	var b := Vector2i(((Vector2(corner.x + wide - 0.01, corner.z + wide - 0.01) - Wilds.AREA.position) / 4.0).floor())
	for r in range(a.y, b.y + 1):
		for c in range(a.x, b.x + 1):
			var much := cells.get_pixel(clampi(c, 0, cells.get_width() - 1), clampi(r, 0, cells.get_height() - 1)).r8
			if much > 50 if _sown else much < 150:
				return true
	return false


## 이 둘레에 드는 칸마다 묶음을 하나씩 놓는다
func _spread(ring: Dictionary, cell: Vector2i, from: float, upto: float) -> void:
	var used := 0
	var wide: float = ring.wide
	var most := ceili(upto / wide) + 1
	for r in range(-most, most + 1):
		for c in range(-most, most + 1):
			var away := Vector2(c, r).length() * wide
			if away > upto + wide * 1.42 + 1.0 or away < from - wide * 1.42 - 1.0:
				continue
			var corner := Vector3((cell.x + c) * wide, 0, (cell.y + r) * wide)
			if not _country and (corner.x < Wilds.AREA.position.x or corner.z < Wilds.AREA.position.y or corner.x + wide > Wilds.AREA.end.x or corner.z + wide > Wilds.AREA.end.y):
				continue
			if not _grows(corner, wide):
				continue
			if used == ring.nodes.size():
				var fresh := MultiMeshInstance3D.new()
				fresh.multimesh = ring.many
				fresh.material_override = ring.look
				fresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(fresh)
				ring.nodes.append(fresh)
			var node: MultiMeshInstance3D = ring.nodes[used]
			node.position = corner
			var middle := Country.height(corner.x + wide * 0.5, corner.z + wide * 0.5) if _country else Wilds.height(corner.x + wide * 0.5, corner.z + wide * 0.5)
			node.custom_aabb = AABB(Vector3(-1, middle - 7.0, -1), Vector3(wide + 2.0, 15.0, wide + 2.0))
			node.visible = true
			used += 1
	for k in range(used, ring.nodes.size()):
		ring.nodes[k].visible = false
