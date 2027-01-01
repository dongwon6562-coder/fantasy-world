class_name RiverStreets
extends RoadWays
## 다리 도시의 거리. 이름 없는 사람들(RoadFolk)이 이 안에서는 길 대신 거리를 오간다.
## 거리의 선과 높이는 streets.json에 있다(게임 안에서 바닥을 재어 적었다). 다리와 물길 위에서도 바닥을 딛는다.

const MIDDLE := Vector2(-1655, -195)
const NEAR := 205.0              ## 이 안에 들어오면 사람들이 나와 있다
const LEFT := 245.0
const SQUARE := Vector2(-1576, -176)
const KINDS := ["food", "roots", "", "cloth", "pots", "bread", "brass", "", "baskets", "food"]      ## 장터의 가판 열. 빈 이름은 가판이 없는 자리(art/wilds/river_town.py의 STALLS)
const TURN := 0.4                ## 만나는 거리로 꺾어 드는 정도
## 서서 이야기하는 자리: [x, z, 사람 수]
const GROUPS := [[-1620.0, -239.5, 3], [-1651.0, -234.6, 2], [-1702.0, -233.8, 2], [-1748.0, -237.4, 2], [-1640.5, -170.0, 2], [-1607.5, -146.0, 3], [-1593.5, -188.0, 2], [-1559.0, -178.0, 2], [-1639.8, -112.0, 3], [-1801.5, -207.0, 2], [-1595.0, -290.0, 2], [-1569.0, -210.5, 2],
	[-1596.5, -167.5, 3], [-1553.5, -169.0, 3], [-1554.0, -187.0, 2], [-1598.0, -189.5, 2], [-1576.0, -158.5, 3], [-1573.0, -194.0, 3], [-1562.5, -157.5, 2], [-1586.0, -195.5, 2]]

var _joints := {}                # 길: {번호: [다른 길, 번호]}


func _init() -> void:
	super(false)
	var from: Dictionary = load("res://river/streets.json").data
	for street: String in from:
		var row: Array = from[street]
		var line := PackedVector2Array()
		for i in range(0, row.size(), 3):
			line.append(Vector2(row[i], row[i + 2]))
			if i > 0:
				_lay(Vector2(row[i - 3], row[i - 1]), row[i - 2], Vector2(row[i], row[i + 2]), row[i + 1])
		lines[street] = line
	for a: String in lines:
		_joints[a] = {}
		for b: String in lines:
			if a == b:
				continue
			var best := [INF, 0, 0]
			for i in lines[a].size():
				for k in lines[b].size():
					var away: float = lines[a][i].distance_to(lines[b][k])
					if away < best[0]:
						best = [away, i, k]
			if best[0] < 5.0:
				_joints[a][best[1]] = [b, best[2]]
	for i in 10:
		if KINDS[i] != "":
			var back := 1.0 if i < 5 else -1.0
			plan.stalls.append({kind = KINDS[i], number = i, at = SQUARE + Vector2(-12.0 + 6.0 * (i % 5), 11.2 * back), back = back})


func _lay(a: Vector2, low: float, b: Vector2, high: float) -> void:
	for cell: Vector2i in [_cell_of(a), _cell_of(b)]:
		if not _decks.has(cell):
			_decks[cell] = []
		_decks[cell].append([a, low, b, high])


static func holds(at: Vector2, reach := NEAR) -> bool:
	return at.distance_to(MIDDLE) < reach


func ground(at: Vector2) -> float:
	var cell := _cell_of(at)
	var least := 5.5
	var high := -INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for one: Array in _decks.get(cell + Vector2i(dx, dy), []):
				var near := Geometry2D.get_closest_point_to_segment(at, one[0], one[2])
				var away := near.distance_to(at)
				if away < least:
					least = away
					high = lerpf(one[1], one[3], (near - one[0]).length() / maxf((one[2] - one[0]).length(), 0.01))
	return high if high > -INF else Wilds.height(at.x, at.y)


## 거리를 따라 걷다가, 만나는 데서 가끔 다른 거리로 접어든다
func walk(street: String, i: int, dir: int, far: float, _carts := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := far
	var fresh := 4
	while left > 0.0:
		var line: PackedVector2Array = lines[street]
		if i < 0 or i >= line.size():
			break
		out.append(line[i])
		left -= STEP
		fresh -= 1
		if fresh < 0 and _joints[street].has(i) and (randf() < TURN or i == 0 or i == line.size() - 1):
			var to: Array = _joints[street][i]
			street = to[0]
			i = to[1]
			var size: int = lines[street].size()
			dir = 1 if i < size * 0.15 else -1 if i > size * 0.85 else [1, -1].pick_random()
			fresh = 4
			continue
		i += dir
	return out
