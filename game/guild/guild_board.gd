class_name GuildBoard
extends Node3D
## 길드의 게시판. 오늘의 의뢰가 종이로 붙어 있고, 다가가 읽으면 맡거나 그만둘 수 있다.

const WIDE := 0.52
const HIGH := 0.70
const PLACES := [[4.82, 1.70, 0.030], [5.44, 1.65, -0.022], [6.06, 1.71, 0.014], [6.68, 1.65, -0.035]]     ## 종이를 붙이는 자리: 벽을 따라, 높이, 기울기
const FACE := -6.612             ## 게시판의 앞면
const PAPER := "res://guild/textures/paper"
const INK := Color(0.115, 0.075, 0.045)

var _hall: GuildHall
var _papers := {}                # 의뢰: 붙은 종이
var _lights: Array[Vector2] = []
var _page: BoardPage
var _look := 0.0


func _init(hall: GuildHall) -> void:
	_hall = hall


func _ready() -> void:
	var middle := GuildHall.at(FACE + 0.05, 5.75, 1.66)
	var spot := Spot.new(middle, 2.6, func() -> String: return "" if get_tree().get_first_node_in_group("player").is_working() else "의뢰 읽기")
	spot.used.connect(_read)
	add_child(spot)
	_page = BoardPage.new()
	add_child(_page)
	Requests.changed.connect(_hang)
	Memory.keep(self, "guild_board")      # 불러온 날의 종이를 다시 붙인다
	_hang()


func remember() -> Dictionary:
	return {}


func recall(_kept: Dictionary) -> void:
	_hang.call_deferred()


## 날이 바뀌거나, 의뢰를 맡긴 사람에게 일이 생기면 종이도 바뀐다
func _process(delta: float) -> void:
	_look -= delta
	if _look < 0.0:
		_look = 1.0
		_hang()


func _read() -> void:
	_page.show_page()


## 오늘의 종이만 남기고 새로 붙인다. 떼어 낸 자리는 비어 있다
func _hang() -> void:
	if not _hall.is_seen():
		return
	if _lights.is_empty():
		var out := (GuildHall.at(1, 0) - GuildHall.at(0, 0)).normalized()
		for place: Array in PLACES:
			_lights.append(_hall.light_spot("plank", GuildHall.at(FACE, place[0], place[1]), out))
	var board := Requests.board()
	for name: String in _papers.keys():
		if name not in board:
			_papers[name].queue_free()
			_papers.erase(name)
	var used := _papers.values().map(func(paper: Node3D) -> int: return paper.get_meta("place"))
	for name: String in board:
		if _papers.has(name):
			continue
		for i in PLACES.size():
			if i not in used:
				used.append(i)
				_papers[name] = _make_paper(name, i)
				add_child(_papers[name])
				break


func _make_paper(name: String, index: int) -> Node3D:
	var place: Array = PLACES[index]
	var root := Node3D.new()
	root.set_meta("place", index)
	root.transform = Transform3D(Basis(Vector3.UP, GuildHall.TURN + PI / 2.0) * Basis(Vector3.BACK, place[2]), GuildHall.at(FACE, place[0], place[1]))
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sheet(hash(name), _lights[index])
	sheet.material_override = _hall.material("paper", PAPER, {tint = Color(0.80, 0.76, 0.70)})
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sheet)
	var one: Dictionary = Requests.ALL[name]
	for line: Array in [[one.title, UiStyle.BOLD, 58, 0.265], [one.text, UiStyle.BOLD, 41, 0.195], ["%s   동전 %s 닢" % [PersonHarm.PEOPLE[one.who], Purse.words(one.pay)], UiStyle.BOLD, 42, -0.29]]:
		var words := Label3D.new()
		words.text = line[0]
		words.font = line[1]
		words.font_size = line[2]
		words.outline_size = 0
		words.modulate = INK
		words.pixel_size = 0.00072
		words.width = (WIDE - 0.07) / 0.00072
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.vertical_alignment = VERTICAL_ALIGNMENT_TOP if line[2] == 41 else VERTICAL_ALIGNMENT_CENTER
		words.position = Vector3(0, line[3], 0.013)
		words.visibility_range_end = 9.0
		root.add_child(words)
	return root


## 귀퉁이가 해지고 아래가 살짝 들린 종이
func _sheet(chance: int, light: Vector2) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = chance
	var shift := Vector2(dice.randf(), dice.randf())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 10
	var down := 14
	for r in down + 1:
		for c in across + 1:
			var u := float(c) / across
			var v := float(r) / down
			var x := (u - 0.5) * WIDE
			var y := (0.5 - v) * HIGH
			if c in [0, across]:
				x += dice.randf_range(-0.006, 0.004)
			if r in [0, down]:
				y += dice.randf_range(-0.007, 0.005)
			var corner := maxf(absf(u - 0.5) * 2.0 - 0.72, 0.0)
			var z := 0.004 + 0.020 * v * v * v * corner + 0.002 * sin(u * 9.0 + shift.x * 6.0) * v
			var edge := minf(minf(u, 1.0 - u) * WIDE, minf(v, 1.0 - v) * HIGH)
			var tone := lerpf(0.68, 1.0, smoothstep(0.0, 0.035, edge)) * (0.90 + 0.10 * (1.0 - v))
			tool.set_color(Color(tone, tone * lerpf(0.93, 1.0, smoothstep(0.0, 0.05, edge)), tone * lerpf(0.82, 1.0, smoothstep(0.0, 0.05, edge)), 1.0))
			tool.set_uv(shift + Vector2(u * WIDE, v * HIGH) / 0.6)
			tool.set_uv2(light)
			tool.add_vertex(Vector3(x, y, z))
	for r in down:
		for c in across:
			var a := r * (across + 1) + c
			var b := a + across + 1
			for i: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(i)
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()
