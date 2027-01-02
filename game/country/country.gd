class_name Country
extends Node3D
## 아우렌펠트 나라 전체의 밑땅. 땅은 1024m 칸으로 나뉘어 있고(country/land), 플레이어 둘레의 칸 열여섯만 읽어 창 하나(가로세로 4096m)에 붙인다.
## 그 너머는 나라 전체를 성기게 담은 그림(index.res)으로 그린다. 칸을 만드는 법은 art/plan/base.py.

const FOLDER := "res://country/"
const CELL := 1024.0             ## 칸 하나의 폭(m)
const N := 256                   ## 칸 하나의 점 수. 4m마다
const STEP := 4.0
const WIN := 4                   ## 창의 폭(칸)
const FAR := 16.0                ## 먼 그림의 높이 간격
const FIRM := 64.0               ## 부딪히는 면 한 장의 폭
const REACH := 110.0

const SEA := -30.0
const SHOWN := {"h": "height_tex", "r": "relief_tex", "m": "cover_tex", "c": "tint_tex"}

const TOWN := Rect2(-62, -306, 134, 372)         ## 마을, 숲, 유적, 큰 도시(art/plan/old_land.npz)
const GATE := Vector2(26, 46)                    ## 마을의 밭 끝에 낸 남쪽 문(x의 처음과 끝)
const MOUNT := Rect2(-442, -272, 388, 424)       ## 바람 부는 산
const EDGE := 40.0

static var here: Country

signal shown                     ## 창의 그림이 바뀌었다

var origin: Vector2
var cells: Vector2i
var ground: ShaderMaterial
var corner := Vector2i(-99, -99)         ## 창의 왼쪽 위 칸

var _index: Resource
var _water: ShaderMaterial
var _trees: CountryTrees
var _tiles: CountryTiles
var _looks: Array[ShaderMaterial] = []   # 땅의 그림을 읽는 재질들
var _have := {}                          # 걸어 다닐 수 있는 칸
var _land := {}                          # 그림이 있는 칸
var _far: Image
var _heights: Image                      # 창의 높이
var _maps := {}                          # 창의 그림들
var _texs := {}
var _cells := {}                         # 읽은 칸: {칸: {h, r, m, c}}
var _task := -1
var _coming := {}
var _next := Vector2i.ZERO
var _firm := {}
var _trod := Vector2.INF
var _air: Environment
var _aired := false
var _lock := Mutex.new()


func _init() -> void:
	here = self


func _ready() -> void:
	name = "Country"
	_index = load(FOLDER + "index.res")
	origin = _index.get_meta("origin")
	cells = _index.get_meta("cells")
	for at: Vector2i in _index.get_meta("have"):
		_have[at] = true
	for i in cells.x * cells.y:
		_land[Vector2i(i % cells.x, i / cells.x)] = true
	_far = _index.get_meta("h")
	ground = ShaderMaterial.new()
	ground.shader = load(FOLDER + "shaders/ground.gdshader")
	var sources := {"turf": "res://mountain/textures/turf", "litter": "res://forest/textures/litter", "cliff": "res://mountain/textures/cliff", "gravel": "res://mountain/textures/gravel", "pebble": "res://forest/textures/pebble"}
	for part: String in sources:
		ground.set_shader_parameter(part + "_tex", load(sources[part] + ".webp"))
		ground.set_shader_parameter(part + "_detail", load(sources[part] + "_n.webp"))
	ground.set_shader_parameter("far_height", ImageTexture.create_from_image(_far))
	for part: String in ["m", "c"]:
		var image: Image = _index.get_meta(part)
		image.generate_mipmaps()
		ground.set_shader_parameter({"m": "far_cover", "c": "far_tint"}[part], ImageTexture.create_from_image(image))
	ground.set_shader_parameter("country", Vector4(origin.x, origin.y, cells.x * CELL, cells.y * CELL))
	_looks.append(ground)
	_tiles = CountryTiles.new(Rect2(origin, Vector2(cells) * CELL).grow(4096.0), ground)
	add_child(_tiles)
	_lay_sea()
	add_child(WildGrass.new(false, true))
	add_child(WildGrass.new(true, true))
	add_child(WildGrass.new(false, true, true))
	_trees = CountryTrees.new()
	add_child(_trees)
	add_child(CountryBridges.new(_index.get_meta("bridges")))


## 바다는 나라보다 넓은 판 하나다. 뭍은 저절로 그 위로 솟는다
func _lay_sea() -> void:
	_water = ShaderMaterial.new()
	_water.shader = load(FOLDER + "shaders/water.gdshader")
	dress(_water)
	var look := _water.duplicate() as ShaderMaterial
	look.set_shader_parameter("sea", 1.0)
	dress(look)
	var plane := PlaneMesh.new()
	plane.size = Vector2(cells) * CELL + Vector2(24000, 24000)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(origin.x + cells.x * CELL * 0.5, SEA, origin.y + cells.y * CELL * 0.5)
	add_child(node)


## 칸의 강과 호수의 물판(8m 격자). 물가는 땅의 높이가 자르므로 물길보다 조금 넓게 편다. 바다는 여기서 빼고 _lay_sea가 맡는다
func _sheet(water: PackedByteArray) -> ArrayMesh:
	var m := N / 2
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var t := PackedInt32Array()
	var at := PackedInt32Array()
	at.resize((m + 1) * (m + 1))
	at.fill(-1)
	for r in m:
		for c in m:
			var quad := [Vector2i(c, r), Vector2i(c + 1, r), Vector2i(c + 1, r + 1), Vector2i(c, r + 1)]
			var most := 0
			var shown_ := false
			for q: Vector2i in quad:
				var k := mini(q.y, m - 1) * m + mini(q.x, m - 1)
				var level := water.decode_u16(k * 2)
				most = maxi(most, level)
				shown_ = shown_ or level > 0 and level * 0.02 - 80.0 > SEA + 0.03
			if not shown_:
				continue
			for q: Vector2i in quad:
				var i := q.y * (m + 1) + q.x
				if at[i] < 0:
					var k := mini(q.y, m - 1) * m + mini(q.x, m - 1)
					var level := water.decode_u16(k * 2)
					at[i] = v.size()
					v.append(Vector3(q.x * 8.0, (level if level > 0 else most) * 0.02 - 80.0, q.y * 8.0))
					uv.append(Vector2(water.decode_s8(m * m * 2 + k * 2), water.decode_s8(m * m * 2 + k * 2 + 1)) / 127.0)
			var i := r * (m + 1) + c
			for k: int in [i, i + 1, i + m + 2, i, i + m + 2, i + m + 1]:
				t.append(at[k])
	if v.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = t
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## 물의 높이. 물이 없는 곳이면 -INF
static func water_at(at: Vector3) -> float:
	var key := here._cell(at.x, at.z)
	if not here._cells.has(key):
		return SEA if height(at.x, at.z) < SEA else -INF
	var p := Vector2i(((Vector2(at.x, at.z) - here.origin - Vector2(key) * CELL) / 8.0).round()).clamp(Vector2i.ZERO, Vector2i(N / 2 - 1, N / 2 - 1))
	var level: int = here._cells[key].w.decode_u16((p.y * N / 2 + p.x) * 2)
	var up := level * 0.02 - 80.0
	return up if level > 0 and up > height(at.x, at.z) else -INF


## 물이 흐르는 쪽과 세기(0~1). 호수와 바다, 물이 없는 곳은 0
static func flow_at(at: Vector3) -> Vector2:
	var key := here._cell(at.x, at.z)
	if Wilds.fine(at.x, at.z) or not here._cells.has(key):
		return Vector2.ZERO
	var p := Vector2i(((Vector2(at.x, at.z) - here.origin - Vector2(key) * CELL) / 8.0).round()).clamp(Vector2i.ZERO, Vector2i(N / 2 - 1, N / 2 - 1))
	var k := (p.y * N / 2 + p.x) * 2 + N * N / 2
	return Vector2(here._cells[key].w.decode_s8(k), here._cells[key].w.decode_s8(k + 1)) / 127.0


## 풀처럼 땅의 그림을 함께 읽는 것에 그림을 입힌다. 창이 옮겨 가면 함께 옮긴다
func dress(look: ShaderMaterial) -> void:
	_looks.append(look)
	for key: String in ["far_height", "far_cover", "far_tint", "country", "window"] + SHOWN.values():
		look.set_shader_parameter(key, ground.get_shader_parameter(key))
	look.set_shader_parameter("fen_tex", load("res://fen/reeds.png"))


## 이 자리의 그림 값. part: m 덮개, c 빛깔, k 숲의 갈래
func look_at_map(part: String, x: float, z: float) -> Color:
	var image: Image = _maps.get(part)
	if image == null:
		return Color(0, 0, 1, 0)
	var p := Vector2i(((Vector2(x, z) - origin - Vector2(corner) * CELL) * image.get_width() / (WIN * CELL)).round())
	return image.get_pixelv(p.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))


## 풀(또는 밭에 심은 것)이 자랄 수 있는 칸인가
func grows(x: float, z: float, wide: float, sown: bool, fern := false) -> bool:
	if _maps.is_empty() or Wilds.AREA.encloses(Rect2(x, z, wide, wide)) or not wild(x, z):
		return false
	var middle := Vector2(x, z) + Vector2(wide, wide) * 0.5
	var cover := look_at_map("m", middle.x, middle.y)
	if fern and cover.r < 0.20:
		return false
	if cover.b > 0.9 or sown and cover.r > 0.85 or cover.g > 0.85:
		return false
	return not sown or look_at_map("c", middle.x, middle.y).a > 0.05


## 이 자리가 나라의 땅인가
static func holds(at: Vector3) -> bool:
	return here != null and here._have.has(here._cell(at.x, at.z))


func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(((Vector2(x, z) - origin) / CELL).floor())


static func height(x: float, z: float) -> float:
	return here._high(x, z)


func _high(x: float, z: float) -> float:
	if _heights != null:
		var p := (Vector2(x, z) - origin - Vector2(corner) * CELL) / STEP
		if p.x >= 0.0 and p.y >= 0.0 and p.x < _heights.get_width() - 1.001 and p.y < _heights.get_height() - 1.001:
			return _lean(_heights, p)
	return _lean(_far, ((Vector2(x, z) - origin) / FAR).clamp(Vector2.ZERO, Vector2(_far.get_size()) - Vector2(1.01, 1.01)))


static func _lean(image: Image, p: Vector2) -> float:
	var c := int(p.x)
	var r := int(p.y)
	var a := lerpf(image.get_pixel(c, r).r, image.get_pixel(c + 1, r).r, p.x - c)
	return lerpf(a, lerpf(image.get_pixel(c, r + 1).r, image.get_pixel(c + 1, r + 1).r, p.x - c), p.y - r)


func _physics_process(_delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player != null:
		follow(player.global_position)
		if open(player.global_position) or Wilds.holds(player.global_position):
			_sink_fog(player.global_position, _delta)


## 골짜기에 까는 안개는 둘레에서 가장 낮은 땅에 맞춰 가라앉힌다. 그러지 않으면 바닷가의 낮은 땅이 온통 뿌옇다
func _sink_fog(at: Vector3, delta: float) -> void:
	if _air == null:
		var world := get_viewport().get_world_3d()
		_air = world.environment
		if _air == null:
			return
	var least := -2.0
	for i in 9:
		var away := Vector2.from_angle(i * TAU / 8.0) * (700.0 if i < 8 else 0.0)
		least = minf(least, _high(at.x + away.x, at.z + away.y))
	_air.fog_height = lerpf(_air.fog_height, least - 4.0, 1.0 - exp(-delta * 0.5) if _aired else 1.0)
	_aired = true


## 둘레의 칸을 읽고 밟을 땅을 깐다
func follow(at: Vector3) -> void:
	if _task >= 0 and WorkerThreadPool.is_group_task_completed(_task):
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
		_show()
	var middle := (Vector2(at.x, at.z) - origin) / CELL
	if (Vector2(corner) + Vector2(WIN, WIN) * 0.5 - middle).length() > 1.8:          # 멀리 옮겨 왔다
		arrive(at)
		return
	if _task < 0 and (Vector2(corner) + Vector2(WIN, WIN) * 0.5 - middle).abs() > Vector2(0.75, 0.0) or _task < 0 and absf(corner.y + WIN * 0.5 - middle.y) > 0.75:
		_fetch(Vector2i((middle - Vector2(WIN, WIN) * 0.5).round()))
	if _heights != null:
		_lay(Vector2(at.x, at.z))


## 바로 읽는다. 멀리 옮겨 갔을 때
func arrive(at: Vector3) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
	var middle := (Vector2(at.x, at.z) - origin) / CELL
	_fetch(Vector2i((middle - Vector2(WIN, WIN) * 0.5).round()))
	WorkerThreadPool.wait_for_group_task_completion(_task)
	_task = -1
	_show()
	_trod = Vector2.INF
	_lay(Vector2(at.x, at.z))


func _fetch(to: Vector2i) -> void:
	_next = to
	_coming = {}
	var wanted: Array[Vector2i] = []
	for r in WIN:
		for c in WIN:
			var key := to + Vector2i(c, r)
			if _have.has(key) and not _cells.has(key):
				wanted.append(key)
	_task = WorkerThreadPool.add_group_task(_read.bind(wanted), maxi(wanted.size(), 1), 2, false, "나라의 땅")


## 칸 하나를 푼다(다른 스레드). 높이에서 비탈의 방향과 움푹한 정도도 함께 셈한다
func _read(i: int, wanted: Array[Vector2i]) -> void:
	if i >= wanted.size():
		return
	var cell: Resource = ResourceLoader.load(FOLDER + "land/%d_%d.res" % [wanted[i].x, wanted[i].y], "", ResourceLoader.CACHE_MODE_IGNORE)
	var raw: PackedByteArray = cell.get_meta("h")
	var h := PackedFloat32Array()
	h.resize(N * N)
	for k in N * N:
		h[k] = raw.decode_u16(k * 2) * 0.02 - 80.0
	var relief := PackedByteArray()
	relief.resize(N * N * 4)
	for r in N:
		var up := maxi(r - 1, 0) * N
		var down := mini(r + 1, N - 1) * N
		var wide_z := STEP * (down - up) / N
		for c in N:
			var a := maxi(c - 1, 0)
			var b := mini(c + 1, N - 1)
			var k := r * N + c
			var gx := (h[r * N + b] - h[r * N + a]) / (STEP * (b - a))
			var gz := (h[down + c] - h[up + c]) / wide_z
			var l := 1.0 / sqrt(1.0 + gx * gx + gz * gz)
			relief[k * 4] = int(127.5 - gx * l * 127.5)
			relief[k * 4 + 1] = int(127.5 - gz * l * 127.5)
			relief[k * 4 + 2] = int(clampf(0.86 + (h[k] * 4.0 - h[r * N + a] - h[r * N + b] - h[up + c] - h[down + c]) * 0.10, 0.35, 1.0) * 255.0)
			relief[k * 4 + 3] = 255
	var one := {"h": Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array()), "r": Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, relief)}
	for part: String in ["m", "c"]:
		one[part] = Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, cell.get_meta(part))
	one.w = cell.get_meta("w")
	one.sheet = _sheet(one.w)
	one.k = Image.create_from_data(32, 32, false, Image.FORMAT_RG8, cell.get_meta("k"))
	_lock.lock()
	_coming[wanted[i]] = one
	_lock.unlock()


## 읽은 칸을 창에 붙여 땅에 입힌다
func _show() -> void:
	corner = _next
	_cells.merge(_coming)
	_coming = {}
	for key: Vector2i in _cells.keys():
		if key.x < corner.x or key.y < corner.y or key.x >= corner.x + WIN or key.y >= corner.y + WIN:
			if _cells[key].has("water"):
				_cells[key].water.queue_free()
			_cells.erase(key)
		elif _cells[key].sheet != null:          # 새로 온 칸의 물
			var node := MeshInstance3D.new()
			node.mesh = _cells[key].sheet
			node.material_override = _water
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position = Vector3(origin.x + key.x * CELL, 0, origin.y + key.y * CELL)
			add_child(node)
			_cells[key].water = node
			_cells[key].sheet = null
	var size := N * WIN
	var kinds := Image.create_empty(32 * WIN, 32 * WIN, false, Image.FORMAT_RG8)
	for key: Vector2i in _cells:
		kinds.blit_rect(_cells[key].k, Rect2i(0, 0, 32, 32), (key - corner) * 32)
	_maps.k = kinds
	for part: String in ["h", "r", "m", "c"]:
		var image := Image.create_empty(size, size, false, Image.FORMAT_RF if part == "h" else Image.FORMAT_RGBA8)
		image.fill({"h": Color(-34, 0, 0), "r": Color(0.5, 0.5, 1), "m": Color(0, 0, 0.9, 0), "c": Color(0.7, 0.7, 0.45, 0)}[part])
		for key: Vector2i in _cells:
			image.blit_rect(_cells[key][part], Rect2i(0, 0, N, N), (key - corner) * N)
		if part == "h":
			_heights = image
		_maps[part] = image
		if _texs.has(part):
			_texs[part].update(image)
		else:
			_texs[part] = ImageTexture.create_from_image(image)
			for look: ShaderMaterial in _looks:
				look.set_shader_parameter(SHOWN[part], _texs[part])
	var at := origin + Vector2(corner) * CELL
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("window", Vector4(at.x, at.y, WIN * CELL, WIN * CELL))
	shown.emit()


## 둘레에 부딪히는 면을 깐다. 보이는 땅과 같은 2m 격자다
func _lay(at: Vector2) -> void:
	if at.distance_to(_trod) < 10.0:
		return
	_trod = at
	var from := Vector2i(((at - Vector2(REACH, REACH)) / FIRM).floor())
	var upto := Vector2i(((at + Vector2(REACH, REACH)) / FIRM).floor())
	for r in range(from.y, upto.y + 1):
		for c in range(from.x, upto.x + 1):
			var key := Vector2i(c, r)
			if not _firm.has(key) and holds(Vector3((c + 0.5) * FIRM, 0, (r + 0.5) * FIRM)) and not _built(Rect2(Vector2(key) * FIRM, Vector2(FIRM, FIRM))):
				_firm[key] = _floor(Vector2(key) * FIRM)
	for key: Vector2i in _firm.keys():
		if (Vector2(key) * FIRM + Vector2(FIRM, FIRM) * 0.5).distance_to(at) > REACH * 2.2:
			_firm[key].queue_free()
			_firm.erase(key)


## 제 땅을 따로 가진 네모 안에 통째로 들었는가
static func _built(box: Rect2) -> bool:
	return Wilds.AREA.encloses(box) or TOWN.encloses(box) or MOUNT.encloses(box)


func _floor(at: Vector2) -> StaticBody3D:
	var n := int(FIRM / 2.0)
	var v := PackedVector3Array()
	for r in n + 1:
		for c in n + 1:
			var p := at + Vector2(c, r) * 2.0
			var deep := minf(minf(p.x - Wilds.AREA.position.x, Wilds.AREA.end.x - p.x), minf(p.y - Wilds.AREA.position.y, Wilds.AREA.end.y - p.y))
			v.append(Vector3(c * 2.0, _high(p.x, p.y) if deep < 0.0 else Wilds.height(p.x, p.y) - minf(deep * 0.5, 1.5), r * 2.0))      # 촘촘한 벌판과는 가장자리에서 꼭 맞고, 그 안에서는 밑으로 숨는다
	var t := PackedVector3Array()
	for r in n:
		for c in n:
			var i := r * (n + 1) + c
			for k: int in [i, i + 1, i + n + 2, i, i + n + 2, i + n + 1]:
				t.append(v[k])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(t)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	var body := StaticBody3D.new()
	body.position = Vector3(at.x, 0, at.y)
	body.add_child(solid)
	add_child(body)
	return body


## 나무를 심을 수 있는 자리인가. 옛 마을의 터만 뺀다. 촘촘한 벌판 안은 땅의 그림이 막는다
static func wild(x: float, z: float) -> bool:
	return here._land.has(here._cell(x, z)) and not old(x, z)


## 마을과 숲, 도시, 산이 선 옛 땅. 저마다 제 땅을 따로 갖고 있다
static func old(x: float, z: float) -> bool:
	return TOWN.has_point(Vector2(x, z)) or MOUNT.has_point(Vector2(x, z))


## 밑땅이 드러나 있어 걸어 다니는 자리인가
static func open(at: Vector3) -> bool:
	return not Wilds.fine(at.x, at.z) and not old(at.x, at.z) and holds(at)


## 더 갈 수 없는 쪽. 나라의 끝과, 아직 길을 내지 않은 옛 땅의 뒤쪽
func limit(at: Vector3) -> Vector3:
	var out := Vector3.ZERO
	var flat := Vector2(at.x, at.z)
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var to := flat + way * EDGE
		if not _have.has(_cell(to.x, to.y)):
			out += Vector3(way.x, 0, way.y)
	if open(at):
		for rect: Rect2 in [TOWN, MOUNT]:
			var near := flat.clamp(rect.position, rect.end)
			if near.distance_to(flat) < 9.0 and not (flat.x > GATE.x and flat.x < GATE.y and flat.y > 50.0):
				out += Vector3(near.x - flat.x, 0, near.y - flat.y).normalized()
	return out


## 시험용: 새 땅의 볼 만한 곳으로 차례로 옮겨 준다. 출시 전에 지운다
const TOUR := [["다리 도시의 광장", -1552, -165, 60], ["물 위의 시장 앞", -1641, -112, 90, 1.4], ["뗏목꾼의 나루", -1752, -676, 60], ["도적의 숨은 나루", -1838, -512, 60], ["등불 띄우는 강가", -1866, 198, 90], ["노란 꽃밭", -2262, -118, 90], ["소용돌이 못", -2374, 1030, 55], ["양털 마을", -470, 2664, 20], ["날개 벼랑", -494, 3062, 30], ["거인의 무덤", -160, 3350, 90], ["거인의 발자국", -1150, 3310, 90], ["높은가지 마을의 다리", -479, 996, 242], ["검게 썩은 숲", -340, 1846, 0], ["서쪽 큰 들의 밀밭", -5410, 1464, 200], ["일곱 호수", -7560, -3148, 20], ["남쪽 바닷가", 1496, 10340, 250], ["용의 등뼈", 9890, 7152, 60]]
static var _toured := -1


static func call_up() -> String:
	var player: Node3D = here.get_tree().get_first_node_in_group("player")
	if Place.is_indoors(player.global_position):
		return "집 밖에서 눌러 주세요"
	if player.riding.horse != null:
		return "말에서 내린 다음 눌러 주세요"
	_toured = (_toured + 1) % (TOUR.size() + 1)
	if _toured == TOUR.size():
		player.recall({"x": 0.0, "y": 0.0, "z": 3.0, "yaw": 0.0})
		return "마을로 돌아왔어요"
	var to: Array = TOUR[_toured]
	var at := Vector3(to[1], 0, to[2])
	here.arrive(at)
	at.y = to[4] if to.size() > 4 else Wilds.height(at.x, at.z) + 0.3
	player.velocity = Vector3.ZERO
	player.global_position = at
	player._yaw = deg_to_rad(to[3])
	return "%s (%d/%d)" % [to[0], _toured + 1, TOUR.size()]


static func name_at(at: Vector3) -> String:
	var wood := WoodLand.name_at(at)
	if wood == "":
		wood = WindLand.name_at(at)
	if wood == "":
		wood = RiverLand.name_at(at)
	if wood == "":
		wood = LordLand.name_at(at)
	if wood == "":
		wood = FenLand.name_at(at)
	return wood if wood else "아우렌펠트"


## 마을 안에서는 먼 산의 나무를 하나씩 그리지 않고 숲의 빛깔로만 칠한다
func near_trees(on: bool) -> void:
	_trees.visible = on
	_tiles.ease(not on)
	ground.set_shader_parameter("crowd", Vector2(540, 760) if on else Vector2(90, 160))
