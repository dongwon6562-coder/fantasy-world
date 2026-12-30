class_name Homes
extends RefCounted
## 아랫마을에서 들어갈 수 있는 집. 자리와 크기는 art/lower/build_lower.py homes가 homes.json에 적는다.

const NAMES := {"n1": "프리츠와 힐다의 집", "n2": "대장장이네 집", "n3": "농부네 집"}
const EDGE := 17.8               ## 여기서 동쪽이 아랫마을이다
const PASS := Vector2(18.8, 21.4)     ## 광장에서 나가는 길의 양쪽 담(z)

static var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://lower/homes.json"))


## 그 자리가 들어 있는 집("home_n1"). 집 밖이면 빈 글
static func of(at: Vector3) -> String:
	if at.x < EDGE or at.x > 60.0:
		return ""
	for name: String in all:
		var p := inside(name, at)
		if absf(p.x) < all[name].half[0] + 0.06 and absf(p.z) < all[name].half[1] + 0.06:
			return "home_" + name
	return ""


## 집 한가운데를 0으로, 문이 +x를 보게 돌린 자리
static func inside(name: String, at: Vector3) -> Vector3:
	return (at - spot(all[name].middle)).rotated(Vector3.UP, -deg_to_rad(all[name].yaw))


static func outside(name: String, at: Vector3) -> Vector3:
	return at.rotated(Vector3.UP, deg_to_rad(all[name].yaw)) + spot(all[name].middle)


static func spot(p: Array) -> Vector3:
	return Vector3(p[0], p[1], p[2])


## 널문 밖, 아랫마을 쪽인가
static func has(at: Vector3) -> bool:
	return at.x > 11.6 and at.z > PASS.x - 0.6 and at.z < PASS.y + 0.6 or at.x > EDGE and at.z > 0.0 and at.x < Wilds.WEST


## 광장과 아랫마을은 좁은 길로만 이어져 있다. at에서 그 길 너머가 보이는가
static func sees_through(at: Vector3) -> bool:
	if at.x > 12.0 and at.x < 18.4:
		return true
	var near := Vector2(18.95, 21.25)
	var low := -INF
	var high := INF
	for x: float in [12.35, 18.0]:
		var far := x - at.x
		var a := (near.x - at.z) / far
		var b := (near.y - at.z) / far
		low = maxf(low, minf(a, b))
		high = minf(high, maxf(a, b))
	return low < high
