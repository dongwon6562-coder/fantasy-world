class_name CountryTrees
extends WildTrees
## 나라의 밑땅에 서는 나무와 돌. 어디가 숲이고 어떤 숲인지는 땅의 그림(art/plan/base.py)이 정하고, 그 안의 한 그루 한 그루는 칸마다 정해진 씨앗으로 늘 같은 자리에 선다.

const GAP := 6.5                 ## 숲에서 나무 사이(m)


## 홀로 선 것이 받는 하늘빛. 숲속에서는 더 어둡다
const OPEN := {"fir_a": 0.46, "fir_b": 0.46, "elder_a": 0.45, "elder_b": 0.45}


var _spine := {}                 # 큰 나무 줄기의 자리와 굵기: {종류: [[높이, x, z, 반지름], ...]}
var _bare := []                  # 나무를 심지 않는 자리: [x, z, 반지름]
var _giants := {}                # 칸: [[종류, x, z, 돌림, 크기], ...](art/wilds/giant.py가 정한 자리)


func _init() -> void:
	_low = -60.0
	_top = 800.0
	var from: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://country/giants.json"))
	_spine = from.spine
	_bare = from.bare
	for one: Array in from.trees:
		_giants.get_or_add(Vector2i(floori(one[1] / CELL), floori(one[2] / CELL)), []).append(one)


func _more() -> Array:
	return ["res://wilds/models/giants.glb", "res://wilds/models/far_giants.glb"]


## 줄기는 높은 데까지 막고, 밑동은 뿌리만큼 넓다
func _harden_giant(body: StaticBody3D, kind: String, at: Transform3D) -> void:
	var rows: Array = _spine[kind]
	var size := at.basis.y.length()
	for i in rows.size() - 1:
		var post := CylinderShape3D.new()
		post.radius = maxf(rows[i][3], rows[i + 1][3]) * size * (1.25 if i == 0 else 1.0)
		post.height = (rows[i + 1][0] - rows[i][0]) * size + 0.4
		_block(body, post, Transform3D(Basis(), at * Vector3((rows[i][1] + rows[i + 1][1]) * 0.5, (rows[i][0] + rows[i + 1][0]) * 0.5, (rows[i][2] + rows[i + 1][2]) * 0.5)))


func _gather_plants() -> void:
	area = Rect2(Country.here.origin, Vector2(Country.here.cells) * Country.CELL)
	Country.here.shown.connect(func() -> void: _at = Vector2i(9999, 9999))


func _around(flat: Vector2) -> Array:
	var keys := []
	var from := Vector2i(((flat - Vector2(SEEN, SEEN)) / CELL).floor())
	var upto := Vector2i(((flat + Vector2(SEEN, SEEN)) / CELL).floor())
	for r in range(from.y, upto.y + 1):
		for c in range(from.x, upto.x + 1):
			var middle := _middle(Vector2i(c, r))
			if Country.wild(middle.x, middle.y):
				keys.append(Vector2i(c, r))
	return keys


func _grown(key: Vector2i) -> Dictionary:
	var grown := {}
	var country := Country.here
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(key)
	var big := []
	for c in range(-1, 2):
		for r in range(-1, 2):
			big.append_array(_giants.get(key + Vector2i(c, r), []))
	var bare := _bare.filter(func(one: Array) -> bool: return _middle(key).distance_to(Vector2(one[0], one[1])) < one[2] + CELL)
	for one: Array in _giants.get(key, []):
		grown.get_or_add(one[0], []).append(row(Vector3(one[1], Country.height(one[1], one[2]) - 0.15, one[2]), one[3], one[4], 0.42, dice.randf()))
	var side := int(CELL / GAP)
	var wide := CELL / side
	for i in side * side:
		var x := (key.x * CELL) + (i % side + dice.randf_range(0.08, 0.92)) * wide
		var z := (key.y * CELL) + (i / side + dice.randf_range(0.08, 0.92)) * wide
		var luck := dice.randf()
		var second := dice.randf()
		var cover := country.look_at_map("m", x, z)
		if cover.b > 0.55 or cover.a > 0.25 or not Country.wild(x, z):
			continue
		var wood := smoothstep(0.12, 0.62, cover.r)
		var kind := ""
		var size := 1.0
		if luck < maxf(wood * 0.80, 0.10 * smoothstep(0.02, 0.2, cover.b) if cover.b > 0.02 else 0.004) and cover.g < 0.6:
			if country.look_at_map("c", x, z).a > 0.2:
				continue
			var sort := country.look_at_map("k", x, z)
			if sort.g > 0.62 and wood > 0.7:          # 아주 깊은 데에는 가지가 낮은 떡갈나무가 드물다. 줄기가 높은 나무만 서서 눈높이가 트인다
				if second > 0.62:
					continue
				kind = ["elder_a", "elder_b", "elder_a", "elder_b", "fir_a", "fir_b", "oak_a"][mini(int(second / 0.62 * 7.0), 6)]
				size = dice.randf_range(0.8, 1.35)
			elif second < sort.r:
				kind = "fir_a" if dice.randf() < 0.5 else "fir_b"
				size = dice.randf_range(0.6, 1.2)
			elif second > 1.0 - sort.g * 0.28 and wood > 0.7:
				kind = "elder_a" if dice.randf() < 0.5 else "elder_b"
				size = dice.randf_range(0.7, 1.1)
			else:
				kind = "oak_a" if dice.randf() < 0.5 else "oak_b"
				size = dice.randf_range(0.6, 1.2) * lerpf(0.8, 1.0, wood)
		elif luck > 0.93 and wood > 0.5:
			kind = ["sapling", "fern", "fern", "fern", "log", "stump"][int(second * 5.99)]
			size = dice.randf_range(0.8, 1.3)
		elif luck > 1.0 - 0.16 * smoothstep(0.25, 0.8, cover.g) - 0.003:
			kind = "block"
			size = 0.35 + 2.2 * second * second * (0.35 + cover.g)
		var old := country.look_at_map("k", x, z).g if wood > 0.5 else 0.0
		if old > 0.55 and dice.randf() < 0.5:          # 깊은 숲의 바닥은 무리 지은 고사리로 덮인다
			var ferns: Array = grown.get_or_add("fern", [])
			for k in dice.randi_range(2, 5):
				var q := Vector2(x, z) + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.3, 2.4)
				if country.look_at_map("m", q.x, q.y).a < 0.25 and not bare.any(func(one: Array) -> bool: return Vector2(one[0], one[1]).distance_to(q) < one[2] * 0.6):
					ferns.append(row(Vector3(q.x, Country.height(q.x, q.y) - 0.08, q.y), dice.randf() * TAU, dice.randf_range(1.8, 4.2), 0.5, dice.randf()))
		if kind == "":
			continue
		var near := 99.0
		for one: Array in big:
			near = minf(near, Vector2(one[1], one[2]).distance_to(Vector2(x, z)) / one[4])
		if kind not in ["fern", "sapling"] and bare.any(func(one: Array) -> bool: return Vector2(one[0], one[1]).distance_to(Vector2(x, z)) < one[2]):
			continue
		if near < (2.6 if kind in ["fern", "sapling", "block"] else 9.0):          # 큰 나무 밑에는 빛이 적어 다른 나무가 서지 못한다
			continue
		if not grown.has(kind):
			grown[kind] = []
		grown[kind].append(row(Vector3(x, Country.height(x, z) - (0.12 * size if kind == "block" else 0.10), z), dice.randf() * TAU, size, lerpf(OPEN.get(kind, 0.9), OPEN.get(kind, 0.9) * 0.7, wood), dice.randf()))
	return grown
