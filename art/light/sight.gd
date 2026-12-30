extends SceneTree
## 마을의 자리마다 무엇이 보이는지 미리 재서 game/alley/sight.json에 적는다. 집에 가려 안 보이는 것은 게임이 아예 그리지 않는다.
## 걸어 다닐 수 있는 자리를 칸으로 나누고, 칸마다 몇 군데에 서서 네 쪽을 그려 본다. 조각마다 다른 빛깔로 칠해 어떤 조각이 보이는지 안다.
## 잎과 풀, 유리는 뒤를 가리지 않는 것으로 치고, 보인 것을 하나씩 걷어 내며 그 뒤까지 본다.
## 맨 끝에 city를 붙이면 큰 도시를 재서 game/city/sight.json에 적는다.
## bake 대신 hill <몇 번째> <모두 몇> <임시 폴더>는 동쪽 언덕(마을과 고개 사이)에서 내려다보이는 것을 한꺼번에 재서 sight.json의 "hill" 칸에 더한다. 맨 끝에 slope를 붙이면 고개 가까이(x 140부터)를 재서 "slope" 칸에 더한다. 합칠 때는 join <임시 폴더> hill(또는 slope).
##
## godot --path game -s ../art/light/sight.gd -- bake <몇 번째> <모두 몇> <임시 폴더>   그래픽이 있어야 한다. 여럿이 나누어 돌릴 수 있다
## godot --headless --path game -s ../art/light/sight.gd -- join <임시 폴더>            나눈 것을 합쳐 적는다

const CELL := 3.0
const SPOTS := 3                 # 칸마다 서 보는 자리
const EYES := [1.62, 1.15, 1.62]       # 선 눈높이와 앉은 눈높이
const SIZE := Vector2i(420, 640)
const REACH := Rect2(-16, -47, 102, 112)      # 재는 곳
const STEP := 0.5
const SEE_THROUGH := ["glass", "lampglass", "rope", "water", "steel", "iron"]
const OUT := "res://alley/sight.json"
const LEVELS := 9
const CITY_REACH := Rect2(-37, -254, 50, 112)
const CITY_OUT := "res://city/sight.json"
const AROUND := {"Static": 2, "Nature": 1}     ## 이만큼 떨어진 칸에서 보이는 것까지 그린다. 칸을 넘어가는 사이에 비는 것이 없게 한다
const ALWAYS := ["land", "soil", "castle"]     ## 멀리까지 이어지는 것은 늘 그린다
const LEAST := 5                 # 이보다 적은 점으로만 보이면 안 보이는 것으로 친다. 한 점은 0.2도쯤이다

var _city := false
var _hill := false
var _slope := false              # 언덕의 위쪽. 멀어서 작게 보이는 것은 뺀다
var _town: Node3D
var _nodes: Array[MeshInstance3D] = []
var _names: PackedStringArray = []
var _thin: Array[bool] = []
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _paint: Array[ShaderMaterial] = []
var _black: ShaderMaterial


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	_city = words[-1] == "city"
	_hill = words[0] == "hill"
	_slope = words[-1] == "slope"
	if words[0] == "join" and words[-1] in ["hill", "slope"]:
		_join_hill(words[1])
		quit()
		return
	if words[0] == "join":
		_join(words[1])
		quit()
		return
	RenderingServer.render_loop_enabled = false
	_town = load("res://alley/alley.tscn").instantiate()
	root.add_child(_town)
	current_scene = _town
	for i in 4:
		await physics_frame
	if _city:
		var player := _town.get_node("Player")
		player.set_physics_process(false)
		player.global_position = Vector3(-11, 0, -190)
		while _town.get_node("City").town == null:
			await physics_frame
		_town.get_node("City").crowd.set_process(false)
		for i in 4:
			await physics_frame
	if words[0] == "hill":
		await _measure_hill(int(words[1]), int(words[2]), words[3])
		quit()
		return
	var spots := _walkable()
	_gather()
	_prepare()
	var mine := int(words[1])
	var all := int(words[2])
	var found := {}
	var before := "%s/part%d.json" % [words[3], mine]
	if FileAccess.file_exists(before):
		found = JSON.parse_string(FileAccess.get_file_as_string(before)).cells
	var cells := spots.keys()
	cells.sort()
	var started := Time.get_ticks_msec()
	for i in cells.size():
		if i % all != mine or found.has("%d,%d" % [cells[i].x, cells[i].y]):
			continue
		var seen := {}
		var picks := _spread(spots[cells[i]])
		for k in picks.size():
			await _look_around(picks[k] + Vector3(0, EYES[k], 0), seen)
		found["%d,%d" % [cells[i].x, cells[i].y]] = seen.keys()
		if found.size() % 10 == 0:
			_keep(words[3], mine, found)
			print("칸 ", found.size(), " / ", cells.size() / all, "  ", (Time.get_ticks_msec() - started) / 1000, "초")
	_keep(words[3], mine, found)
	quit()


## 언덕은 넓어서 칸을 나누지 않고, 어디서든 보이는 것을 모두 모은다
func _measure_hill(mine: int, all: int, folder: String) -> void:
	var wilds: Script = load("res://wilds/wilds.gd")
	var eyes: Array[Vector3] = []
	for x: float in ([140.0, 152.0, 164.0, 176.0] if _slope else [90.0, 100.0, 114.0, 132.0, 152.0, 174.0]):
		for z: float in ([-44.0, 0.0, 41.0, 90.0] if _slope else [-44.0, -8.0, 22.0, 41.0, 62.0, 100.0]):
			eyes.append(Vector3(x, wilds.height(x, z) + 1.9, z))
	_gather()
	_prepare()
	var seen := {}
	for i in eyes.size():
		if i % all == mine:
			await _look_around(eyes[i], seen, 3)
			print(i, " ", seen.size())
	_keep(folder, mine, {("slope" if _slope else "hill"): seen.keys()})


func _join_hill(folder: String) -> void:
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT))
	var bits := PackedByteArray()
	bits.resize(ceili(kept.names.size() / 8.0))
	var shown := {}
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("part"):
			var part: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "/" + file))
			for i: float in part.cells.get("hill", part.cells.get("slope", [])):
				shown[kept.names.find(part.names[int(i)])] = true
	for i in kept.names.size():
		if kept.names[i].get_file().get_slice("__", 0) in ALWAYS:
			shown[i] = true
	if OS.get_cmdline_user_args()[-1] == "slope":          # 집과 담, 나무는 작게 보여도 남긴다. hill을 먼저 합친다
		var below := Marshalls.base64_to_raw(kept.cells.hill)
		for i in kept.names.size():
			var word: PackedStringArray = kept.names[i].get_file().split("__")
			if below[i >> 3] >> (i & 7) & 1 and word[0] not in ["glass", "iron", "grasscard"] and word[1].get_slice("_", 0) not in ["props", "plants", "stalls", "street", "cart", "meadow"]:
				shown[i] = true
	var trees := {}                  # 줄기가 보이는 나무는 잎까지 그린다
	for i: int in shown:
		if "bark_" in kept.names[i]:
			trees[kept.names[i].get_base_dir() + kept.names[i].get_file().split("__")[1].get_slice("_", 0)] = true
	for i in kept.names.size():
		if trees.has(kept.names[i].get_base_dir() + kept.names[i].get_file().split("__")[1].get_slice("_", 0)):
			shown[i] = true
	for i: int in shown:
		bits[i / 8] |= 1 << i % 8
	kept.cells[OS.get_cmdline_user_args()[-1]] = Marshalls.raw_to_base64(bits)
	var text := FileAccess.open(OUT, FileAccess.WRITE)
	text.store_string(JSON.stringify(kept))
	text.close()
	print("언덕에서 보이는 조각 ", shown.size(), " / ", kept.names.size())


## 도중에 꺼져도 이어서 잴 수 있게 열 칸마다 적어 둔다
func _keep(folder: String, mine: int, found: Dictionary) -> void:
	var file := FileAccess.open("%s/part%d.json" % [folder, mine], FileAccess.WRITE)
	file.store_string(JSON.stringify({names = _names, cells = found}))
	file.close()


## 처음 자리에서 걸어서 닿는 곳을 모두 찾는다: 칸 -> [자리]
func _walkable() -> Dictionary:
	var space := root.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.24
	body.height = 1.3
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	var people: Array[RID] = []
	for one: CollisionObject3D in _town.find_children("*", "CollisionObject3D", true, false):
		if not one is StaticBody3D or one is AnimatableBody3D and one.name == "Solid":
			people.append(one.get_rid())
	ask.exclude = people
	var spots := {}
	var from := Vector3(-11, -2.75, -190) if _city else Vector3(0, 0, 3)
	var todo: Array[Vector3] = [from]
	var been := {Vector2i(roundi(from.x / STEP), roundi(from.z / STEP)): true}
	while not todo.is_empty():
		var at: Vector3 = todo.pop_back()
		var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		spots.get_or_add(cell, []).append(at)
		for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var key := Vector2i(roundi(at.x / STEP), roundi(at.z / STEP)) + way
			var to := Vector2(key) * STEP
			if been.has(key) or not (CITY_REACH if _city else REACH).has_point(to):
				continue
			var ray := PhysicsRayQueryParameters3D.create(Vector3(to.x, at.y + 0.9, to.y), Vector3(to.x, at.y - 1.2, to.y))
			ray.exclude = people
			var floor := space.intersect_ray(ray)
			if not floor or absf(floor.position.y - at.y) > 0.55:
				continue
			ask.transform.origin = floor.position + Vector3(0, 0.34 + 0.65, 0)
			if space.intersect_shape(ask, 1).is_empty():
				been[key] = true
				todo.append(floor.position)
	print("걸을 수 있는 칸 ", spots.size())
	return spots


## 칸 안에서 서로 멀리 떨어진 자리를 고른다
func _spread(all: Array) -> Array:
	var picks := [all[0]]
	while picks.size() < mini(SPOTS, all.size()):
		var best: Vector3 = all[0]
		var far := -1.0
		for at: Vector3 in all:
			var gap: float = picks.map(func(p: Vector3) -> float: return p.distance_to(at)).min()
			if gap > far:
				far = gap
				best = at
		picks.append(best)
	return picks


func _gather() -> void:
	for path: String in ["City/Town/Static", "City/Town/Nature"] if _city else ["Static", "Nature", "Square/Static", "Square/Nature", "Lower/Static", "Lower/Nature"]:
		for node: MeshInstance3D in _town.get_node(path).find_children("*__*", "MeshInstance3D", true, false):
			var key := String(node.name).get_slice("__", 0)
			_nodes.append(node)
			_names.append(path + "/" + node.name)
			_thin.append(_town.PLANTS.has(key) or key.ends_with("branches") or key in SEE_THROUGH)
	print("조각 ", _nodes.size())


## 조각만 남기고 따로 그릴 곳을 마련한다
func _prepare() -> void:
	var world := World3D.new()
	_view.size = SIZE * 2 if _hill else SIZE
	_view.own_world_3d = true
	_view.world_3d = world
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.use_debanding = false
	_view.use_hdr_2d = true          # 칠한 빛깔이 바뀌지 않고 그대로 나온다
	_view.msaa_3d = Viewport.MSAA_DISABLED
	root.add_child(_view)
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled; uniform vec3 paint; void fragment() { ALBEDO = paint; }"
	for i in _nodes.size():
		var made := ShaderMaterial.new()
		made.shader = shader
		var n := i + 1
		made.set_shader_parameter("paint", Vector3(n % LEVELS, n / LEVELS % LEVELS, n / (LEVELS * LEVELS)) / (LEVELS - 1.0))
		_paint.append(made)
	_black = ShaderMaterial.new()
	_black.shader = shader
	_black.set_shader_parameter("paint", Vector3.ZERO)
	for i in _nodes.size():
		var copy := MeshInstance3D.new()
		copy.mesh = _nodes[i].mesh
		copy.lod_bias = 2.0
		_view.add_child(copy)
		copy.global_transform = _nodes[i].global_transform
		copy.material_override = _paint[i]
		_nodes[i] = copy
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_camera.environment = plain
	_camera.near = 0.05
	_camera.far = 400.0
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = 91.0
	_view.add_child(_camera)
	_camera.current = true
	current_scene = null
	_town.queue_free()
	await process_frame


func _look_around(eye: Vector3, seen: Dictionary, sides := 4) -> void:
	for side in sides:
		_camera.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0 * side) * Basis(Vector3.RIGHT, 0.12), eye)
		_camera.force_update_transform()      # 한 장 안에서 옮겨도 바로 따라오게 한다
		for i in _nodes.size():
			_nodes[i].visible = not _thin[i]
			if not _thin[i]:
				_nodes[i].material_override = _paint[i]
		await _shoot(seen)
		for i in _nodes.size():
			if not _thin[i]:
				_nodes[i].material_override = _black
		for turn in 7:           # 앞의 잎을 걷어 내며 그 뒤의 잎을 본다
			var left := 0
			for i in _nodes.size():
				if _thin[i]:
					_nodes[i].visible = not seen.has(i)
					left += int(not seen.has(i))
			if left == 0 or await _shoot(seen) == 0:
				break


## 한 장 그려 새로 보인 조각을 적는다. 새로 보인 수를 돌려준다
func _shoot(seen: Dictionary) -> int:
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	var image := _view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var data := image.get_data()
	var before := seen.size()
	var last := 0
	var from := 0
	var dots := {}
	for i in range(0, data.size(), 3):
		var word := data[i] | data[i + 1] << 8 | data[i + 2] << 16
		if word != last:
			if last != 0:
				dots[last] = dots.get(last, 0) + (i - from) / 3
			last = word
			from = i
	if last != 0:
		dots[last] = dots.get(last, 0) + (data.size() - from) / 3
	for word: int in dots:
		var step := 255.0 / (LEVELS - 1)
		var n := roundi((word & 255) / step) + roundi((word >> 8 & 255) / step) * LEVELS + roundi((word >> 16) / step) * LEVELS * LEVELS
		var off := 0.0           # 두 조각의 가장자리에서 섞인 빛깔은 세지 않는다
		for k in 3:
			var level := (word >> 8 * k & 255) / step
			off = maxf(off, absf(level - roundf(level)))
		if off > 0.05:
			continue
		if dots[word] >= (16 if _slope else 5 if _hill else LEAST) and n > 0 and n <= _nodes.size():
			seen[n - 1] = true
	return seen.size() - before


## 둘레의 칸에서 보이는 것까지 함께 적는다
func _join(folder: String) -> void:
	var names: Array = []
	var cells := {}
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("part"):
			var part: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "/" + file))
			names = part.names
			cells.merge(part.cells)
	var out := {}
	var shown := 0
	for cell: String in cells:
		var at := cell.split(",")
		var bits := PackedByteArray()
		bits.resize(ceili(names.size() / 8.0))
		for x in range(-2, 3):
			for z in range(-2, 3):
				for i: float in cells.get("%d,%d" % [int(at[0]) + x, int(at[1]) + z], []):
					if maxi(absi(x), absi(z)) <= AROUND[names[i].get_base_dir().get_file()]:
						bits[int(i) / 8] |= 1 << int(i) % 8
		for i in names.size():
			if names[i].get_file().get_slice("__", 0) in ALWAYS:
				bits[i / 8] |= 1 << i % 8
			shown += bits[i / 8] >> i % 8 & 1
		out[cell] = Marshalls.raw_to_base64(bits)
	var text := FileAccess.open(CITY_OUT if _city else OUT, FileAccess.WRITE)
	text.store_string(JSON.stringify({cell = CELL, names = names, cells = out}))
	text.close()
	print("칸 ", out.size(), ", 조각 ", names.size(), ", 한 칸에서 보이는 조각 평균 ", shown / maxi(out.size(), 1))
