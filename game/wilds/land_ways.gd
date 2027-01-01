class_name LandWays
extends RefCounted
## 넓은 땅의 마을과 집 둘레에서 길 찾기. 장소마다 처음 쓸 때 벽과 물을 1m 칸에 적어 두고, 그 뒤로는 그 칸만 읽는다.
## 길가 여관과 주막의 안은 도면(hall.json)의 가구를 피해 다닌다.

const MARGIN := 34.0             ## 놓인 것들에서 이만큼 바깥까지 다닌다
const BODY := 0.45               ## 벽에서 떨어져 걷는 거리
const SQUARE := Vector2(-453, 1047)     ## 높은가지 마을의 광장 나무
const TRUNK := 2.7
const ROOM_CELL := 0.2

static var _grids := {}


## 그 자리가 든 장소. 없으면 빈 글
static func place_at(at: Vector3) -> String:
	for name: String in WildPlaces.LAID:
		if name != "fields" and _area(name).has_point(Vector2i(roundi(at.x), roundi(at.z))):
			return name
	return ""


static func _area(name: String) -> Rect2i:
	var box := Rect2(WildPlaces.LAID[name][0], Vector2.ZERO)
	for one: Array in WildPlaces.LAID[name][1]:
		box = box.expand(one[1])
	return Rect2i(box.grow(MARGIN))


## 걸어갈 길. 한 장소 안이면 벽을 피하고, 아니면 곧장 간다
static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var way: Array[Vector3] = []
	if from.y > Wilds.on(from.x, from.z).y + 5.0 and absf(from.y - to.y) < 2.5:      # 나무 위 마루. 가운데의 줄기만 돌아간다
		return _round_trunk(from, to)
	var name := place_at(from)
	if name and _area(name).has_point(Vector2i(roundi(to.x), roundi(to.z))):
		var grid := _grid(name)
		for point in _through(grid, Vector2(from.x, from.z), Vector2(to.x, to.z), 1.0, Vector2.ZERO):
			way.append(Wilds.on(point.x, point.y))
	way.append(to)
	return way


## 광장의 마루에서 줄기를 비켜 가는 길
static func _round_trunk(from: Vector3, to: Vector3) -> Array[Vector3]:
	var way: Array[Vector3] = []
	var a := Vector2(from.x, from.z) - SQUARE
	var b := Vector2(to.x, to.z) - SQUARE
	if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() < TRUNK:
		var turn := a.angle_to(b)
		for i in range(1, 4):
			var at := SQUARE + Vector2.from_angle(a.angle() + turn * i / 4.0) * maxf(lerpf(a.length(), b.length(), i / 4.0), TRUNK + 1.2)
			way.append(Vector3(at.x, to.y, at.y))
	way.append(to)
	return way


## 방 안의 길. 자리는 도면의 (x, y)
static func path_inside(room: String, from: Vector2, to: Vector2) -> Array[Vector2]:
	if not _grids.has("in " + room):
		_grids["in " + room] = _room_grid(room)
	var way := _through(_grids["in " + room], from, to, ROOM_CELL, Vector2(Indoors.plan(room).box[0], 0))
	way.append(to)
	return way


static func _through(grid: AStarGrid2D, from: Vector2, to: Vector2, cell: float, corner: Vector2) -> Array[Vector2]:
	var way: Array[Vector2] = []
	var a := _open_near(grid, Vector2i(((from - corner) / cell).round()))
	var b := _open_near(grid, Vector2i(((to - corner) / cell).round()))
	var cells := grid.get_id_path(a, b, true)
	var i := 0
	while i < cells.size() - 1:      # 곧게 갈 수 있는 데까지는 곧게 간다
		var next := i + 1
		for step: int in [16, 8, 4, 2]:
			if i + step < cells.size() and _is_clear(grid, cells[i], cells[i + step]):
				next = i + step
				break
		i = next
		way.append(Vector2(cells[i]) * cell + corner)
	if not way.is_empty():           # 마지막 칸은 정한 자리로 대신한다
		way.pop_back()
	return way


static func _is_clear(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var many := maxi(absi(a.x - b.x), absi(a.y - b.y)) * 2
	for i in many + 1:
		if grid.is_point_solid(Vector2i(Vector2(a).lerp(b, float(i) / many).round())):
			return false
	return true


static func _open_near(grid: AStarGrid2D, at: Vector2i) -> Vector2i:
	at = at.clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	for reach in 8:
		for dx in range(-reach, reach + 1):
			for dy in range(-reach, reach + 1):
				var cell := at + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == reach and grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
					return cell
	return at


static func _make(region: Rect2i) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = region
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	return grid


static func _grid(name: String) -> AStarGrid2D:
	if _grids.has(name):
		return _grids[name]
	WildPlaces.gather()
	var grid := _make(_area(name))
	_grids[name] = grid
	for one: Array in WildPlaces.LAID[name][1]:
		if not WildPlaces.solids.has(one[0]) or one[0] in ["jetty", "span", "arch", "sway"]:
			continue
		var at := Transform3D(Basis(Vector3.UP, one[2]), Wilds.on(one[1].x, one[1].y))
		var faces: PackedVector3Array = WildPlaces.solids[one[0]].get_faces()
		for i in range(0, faces.size(), 3):
			_mark(grid, at * faces[i], at * faces[i + 1], at * faces[i + 2], at.origin.y)
	for x in range(grid.region.position.x, grid.region.end.x, 2):
		for z in range(grid.region.position.y, grid.region.end.y, 2):
			if Wilds.depth(Wilds.on(x, z)) > 0.12:
				grid.fill_solid_region(Rect2i(x - 1, z - 1, 3, 3).intersection(grid.region))
	return grid


## 허리 높이를 지나는 면이 덮은 칸을 막는다
static func _mark(grid: AStarGrid2D, a: Vector3, b: Vector3, c: Vector3, base: float) -> void:
	if maxf(a.y, maxf(b.y, c.y)) < base + 0.45 or minf(a.y, minf(b.y, c.y)) > base + 1.8:
		return
	var many := ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / 0.4)
	for i in many + 1:
		for j in many + 1 - i:
			var point := a + (b - a) * float(i) / many + (c - a) * float(j) / many
			if point.y > base + 0.3 and point.y < base + 1.8:
				for dx: float in [-BODY, 0.0, BODY]:
					for dz: float in [-BODY, 0.0, BODY]:
						var cell := Vector2i(roundi(point.x + dx), roundi(point.z + dz))
						if grid.is_in_boundsv(cell):
							grid.set_point_solid(cell)


static func _room_grid(room: String) -> AStarGrid2D:
	var plan := Indoors.plan(room)
	var box: Array = plan.box
	var grid := _make(Rect2i(0, 0, ceili((box[1] - box[0]) / ROOM_CELL) + 1, ceili(box[2] / ROOM_CELL) + 1))
	var wall: Array = plan.get("door", [])              # 여관 객실의 칸막이. 문이 난 곳만 지난다
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var at := Vector2(x, y) * ROOM_CELL + Vector2(box[0], 0)
			var shut: bool = at.x < box[0] + 0.3 or at.x > box[1] - 0.3 or at.y < 0.25 or at.y > box[2] - 0.3
			shut = shut or not wall.is_empty() and absf(at.x - plan.wall - 0.06) < 0.32 and (at.y < wall[0] + 0.25 or at.y > wall[0] + wall[1] - 0.25)
			for one: Array in plan.solid:
				shut = shut or absf(at.x - one[0]) < one[2] / 2 + 0.2 and absf(at.y - one[1]) < one[3] / 2 + 0.2
			if shut:
				grid.set_point_solid(Vector2i(x, y))
	return grid
