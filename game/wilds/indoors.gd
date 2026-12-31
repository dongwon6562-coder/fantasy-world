class_name Indoors
extends RefCounted
## 넓은 땅에 있는 집과 굴의 안을 한곳에서 묻는다. 길가 여관(RoadInn)과 남쪽과 북쪽 땅의 방들(VillageRoom)은 모두 하늘 높은 곳에 따로 떠 있다.
## 이름은 "roadinn"이나 VillageRoom.ROOMS의 열쇠. 바깥은 빈 글이다. 자리는 도면의 (x 동쪽, y 안쪽)로 적는다.


## 플레이어가 지금 들어가 있는 방
static func now() -> String:
	return "roadinn" if RoadInn.within else VillageRoom.within


static func of(at: Vector3) -> String:
	return "roadinn" if RoadInn.is_inside(at) else VillageRoom.of(at)


## 사람의 자리에 적힌 방
static func key(place: Dictionary) -> String:
	return "roadinn" if place.get("inn", false) else place.get("room", "")


static func origin(room: String) -> Vector3:
	return RoadInn.ORIGIN if room == "roadinn" else VillageRoom.ROOMS[room].origin


static func spot(room: String, x: float, y: float, z := 0.0) -> Vector3:
	return origin(room) + Vector3(x, z, -y)


static func flat(room: String, at: Vector3) -> Vector2:
	var o := origin(room)
	return Vector2(at.x - o.x, o.z - at.z)


static func plan(room: String) -> Dictionary:
	return RoadInn.plan if room == "roadinn" else VillageRoom.plan_of(room)


## 문 앞의 땅
static func step(room: String) -> Vector3:
	return RoadInn.step() if room == "roadinn" else VillageRoom.step(room)


static func is_moving() -> bool:
	return RoadInn.here != null and RoadInn.here.is_moving() or VillageRoom.moving
