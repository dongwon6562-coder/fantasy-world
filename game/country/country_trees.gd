class_name CountryTrees
extends WildTrees
## 나라의 밑땅에 서는 나무와 돌. 어디가 숲이고 어떤 숲인지는 땅의 그림(art/plan/base.py)이 정하고, 그 안의 한 그루 한 그루는 칸마다 정해진 씨앗으로 늘 같은 자리에 선다.

const GAP := 6.5                 ## 숲에서 나무 사이(m)


## 홀로 선 것이 받는 하늘빛. 숲속에서는 더 어둡다
const OPEN := {"fir_a": 0.46, "fir_b": 0.46, "elder_a": 0.45, "elder_b": 0.45}


func _init() -> void:
	_low = -60.0
	_top = 800.0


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
			if second < sort.r:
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
		if kind == "":
			continue
		if not grown.has(kind):
			grown[kind] = []
		grown[kind].append(row(Vector3(x, Country.height(x, z) - (0.12 * size if kind == "block" else 0.10), z), dice.randf() * TAU, size, lerpf(OPEN.get(kind, 0.9), OPEN.get(kind, 0.9) * 0.7, wood), dice.randf()))
	return grown
