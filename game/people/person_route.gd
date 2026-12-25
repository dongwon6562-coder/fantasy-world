class_name PersonRoute
extends RefCounted
## 골목을 따라 걷는 길. 골목은 z를 따라 뻗고, 뒤로 갈수록 휘어진다(art/alley/layout.py의 center와 같다).

const STEP := 2.0
const LANE := 0.28               ## 문과 술통이 있는 왼쪽 벽에서 떨어져 걷는다


static func center(z: float) -> float:
	var t := maxf(-z - 13.0, 0.0)
	return -0.0095 * t * t + 0.00012 * t * t * t


static func along(from: Vector3, to: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var way := signf(to.z - from.z)
	var z := from.z + way * STEP * 0.5
	while (to.z - z) * way > STEP * 0.6:
		points.append(Vector3(center(z) + LANE, 0, z))
		z += way * STEP
	points.append(to)
	return points
