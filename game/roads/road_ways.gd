class_name RoadWays
extends CityWays
## 길 위의 사람들이 걷는 길. plan.json의 ways를 그대로 따라가고, 길이 만나는 데서는 다른 길로 접어든다.
## 다리 위에서는 땅이 아니라 다리의 높이를 딛는다. 도시의 칸 지도(CityWays)는 쓰지 않는다.

const ROADS := ["road", "king", "wheat", "mill", "south", "bank", "abbey", "quarry", "lakeroad", "vineroad", "hillroad", "southroad", "mineroad", "alproad", "highroad", "overroad", "passroad", "ferryroad", "saltroad", "cliffroad", "downroad", "warroad"]
const NARROW := ["highroad", "mill", "quarry", "passroad", "overroad", "abbey", "cliffroad"]      ## 수레가 다니지 않는 길
const STEP := 2.0                ## 길에 찍힌 점 사이
const JOINT := 7.0               ## 끝이 이만큼 가까운 길로 이어 간다
const CELL := 8.0

var lines := {}                  ## 길: PackedVector2Array
var _decks := {}                 # 칸: [[점, 높이, 점, 높이], …]


func _init(wild := true) -> void:
	super(false)
	plan = {rings = [], stalls = [], benches = [], doors = []}
	if not wild:
		return
	for road: String in ROADS:
		var from: Array = Wilds.here.plan.ways[road]
		var line := PackedVector2Array()
		for i in range(0, from.size(), 3):
			var at := Vector2(from[i], from[i + 2])
			if road == "king" and at.x < 112.0:      # 도시의 성문 앞은 도시의 것이다
				continue
			line.append(at)
		lines[road] = line
		_find_decks(from)


## 땅에서 들려 있는 곳이 이어지면 다리다. 비탈에서 한두 점이 뜬 것은 다리가 아니다
func _find_decks(from: Array) -> void:
	var first := -1
	var top := 0.0
	for i in range(0, from.size(), 3):
		var up: float = from[i + 1] - Wilds.height(from[i], from[i + 2])
		if up > 0.3:
			first = i if first < 0 else first
			top = maxf(top, up)
		if first >= 0 and (up <= 0.3 or i + 3 >= from.size()):
			if top > 0.7 and i - first > 6:
				for k in range(maxi(first, 3), i + 1, 3):
					var a := Vector2(from[k - 3], from[k - 1])
					var b := Vector2(from[k], from[k + 2])
					for cell: Vector2i in [_cell_of(a), _cell_of(b)]:
						if not _decks.has(cell):
							_decks[cell] = []
						_decks[cell].append([a, from[k - 2], b, from[k + 1]])
			first = -1
			top = 0.0


func _cell_of(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor())


func is_open(_at: Vector2) -> bool:
	return true


func room(_at: Vector2) -> float:
	return 2.0


func ground(at: Vector2) -> float:
	var low := Wilds.height(at.x, at.y)
	var cell := _cell_of(at)
	var least := 1.9
	var high := low
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for one: Array in _decks.get(cell + Vector2i(dx, dy), []):
				var near := Geometry2D.get_closest_point_to_segment(at, one[0], one[2])
				var away := near.distance_to(at)
				if away < least:
					least = away
					high = lerpf(one[1], one[3], (near - one[0]).length() / maxf((one[2] - one[0]).length(), 0.01))
	return maxf(low, high)


## 길을 벗어나 곧장
func path(_from: Vector2, to: Vector2, _lane := 0.0) -> PackedVector2Array:
	return PackedVector2Array([to])


## 그 자리에서 가장 가까운 길 위의 점: {road, i, away}
func nearest(at: Vector2, only := []) -> Dictionary:
	var best := {road = "", i = 0, away = INF}
	for road: String in only if only else lines:
		var line: PackedVector2Array = lines[road]
		var i := 0
		while i < line.size():          # 멀면 성큼성큼 건너뛴다
			var away := line[i].distance_to(at)
			if away < best.away:
				best = {road = road, i = i, away = away}
			i += maxi(int((away - best.away) / STEP * 0.9), 1)
	return best


## 길 위에서 나에게서 near~far만큼 떨어진 점들: [길, 번호]
func ring(at: Vector2, near: float, far: float) -> Array:
	var out := []
	for road: String in lines:
		var line: PackedVector2Array = lines[road]
		var i := 0
		while i < line.size():
			var away := line[i].distance_to(at)
			if away >= near and away <= far:
				out.append([road, i])
			i += maxi(int((away - far) / STEP), 3)
	return out


## 그 점에서 dir(1, -1) 쪽으로 걷는 길. 끝나면 만나는 다른 길로 이어지고, 없으면 거기서 끝난다
func walk(road: String, i: int, dir: int, far: float, carts := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := far
	var been := [road]
	while left > 0.0:
		var line: PackedVector2Array = lines[road]
		while i >= 0 and i < line.size() and left > 0.0:
			out.append(line[i])
			i += dir
			left -= STEP
		if left <= 0.0 or out.is_empty():
			break
		var others: Array = ROADS.filter(func(one: String) -> bool: return one not in been and not (carts and one in NARROW))
		var next := nearest(out[-1], others) if others else {away = INF}
		if next.away > JOINT:
			break
		road = next.road
		been.append(road)
		i = next.i
		var size: int = lines[road].size()
		dir = 1 if i < size * 0.15 else -1 if i > size * 0.85 else [1, -1].pick_random()
	return out
