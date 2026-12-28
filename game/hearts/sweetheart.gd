class_name Sweetheart
extends Guest
## 저녁에 우물가로 나온 사람. 플레이어가 오면 광장의 큰 나무를 두른 의자에 나란히 앉는다.

const WELL := {"at": [1.9, 18.0], "look": [1.2, 12.0]}
const TREE := Vector2(-5.6, 15.6)        ## 의자가 두른 나무
const ROUND := 1.42                      ## 나무에서 의자 가운데까지
const TOWARD := PI / 4.0                 ## 앉는 자리: 우물 쪽을 보는 면
const APART := 0.31                      ## 의자 면의 가운데에서 저마다 비켜 앉는 거리
const HIGH := 0.485

var seated := false
var told := []                           ## 오늘 저녁에 벌써 나눈 말
var player: Node3D

var _stood := Vector3.INF


func _init(name: String, who_: Node3D) -> void:
	super(name, "keep", WELL)
	player = who_


static func _bench(side: float) -> Vector3:
	var out := Vector2(cos(TOWARD), sin(TOWARD))
	var at := TREE + out * ROUND + out.orthogonal() * side
	return Vector3(at.x, 0.0, at.y)


## 화면이 어두운 동안 둘이 자리에 앉는다
func sit_down() -> void:
	var out := Vector3(cos(TOWARD), 0.0, sin(TOWARD))
	var mine := _bench(APART)
	var yours := _bench(-APART)
	seated = true
	here = true
	place = {at = [yours.x + out.x * 0.5, yours.z + out.z * 0.5], look = [yours.x + out.x * 2.0 + (mine.x - yours.x) * 2.2, yours.z + out.z * 2.0 + (mine.z - yours.z) * 2.2], seat = [yours.x, yours.z], sit = HIGH}
	errand._look_at = Guest.spot(place.look)
	body.walk.stand_at(Guest.spot(place.at) + Vector3.UP * 0.3, atan2(out.x, out.z))
	errand._sit_down(place, Guest.spot, true)      # 플레이어 쪽으로 조금 돌아앉는다
	_stood = mine + out * 0.75
	player.release(_stood, _stood + out * 5.0 + Vector3.UP * 1.4)
	player.sit(Vector3(mine.x, player.global_position.y, mine.z), out)


## 나란히 앉아 있던 플레이어를 일으킨다
func stand_up() -> void:
	if seated:
		seated = false
		if player.is_seated():
			player.stand(_stood + Vector3.UP * 0.05)


func leave() -> void:
	stand_up()
	if errand != null:
		errand._leave_seat()
	super()
