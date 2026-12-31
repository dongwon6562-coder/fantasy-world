class_name Ferry
extends Node3D
## 거울 호수의 나룻배. 루벤에게 삯을 주면 섬으로 건너가고, 섬의 물가에 매어 둔 배로는 언제든 돌아올 수 있다.

const DOCK := Vector2(817.0, 638.5)
static var here: Ferry


func _ready() -> void:
	here = self
	name = "Ferry"
	var at := _shore()
	var spot := Spot.new(Wilds.on(at.x, at.y, 0.7), 3.4, func() -> String: return "배를 타고 마을로 돌아가기" if Indoors.now() == "" else "")
	spot.used.connect(cross.bind(false))
	add_child(spot)


## 섬의 서쪽 물가
static func _shore() -> Vector2:
	var level: float = Wilds.here.plan.mere[3]
	for i in 60:
		var x := 1000.0 - i * 0.5
		if Wilds.height(x, 628.0) < level + 0.35:
			return Vector2(x + 0.5, 628.0)
	return Vector2(985, 628)


func cross(out: bool) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var words := "노가 물을 가르는 소리만 들렸다. 안개 속에서 종탑이 천천히 커졌다." if out else "혼자 노를 저었다. 팔이 뻐근해질 즈음 나루의 등불이 보였다."
	Village.black_out(words, func() -> void:
		Day.pass_time(40.0)
		var to := _shore() + Vector2(1.6, 0) if out else DOCK
		var look := Vector2(1001, 620) if out else Vector2(790, 636)
		var health: float = player.wounds.health
		player.release(Wilds.on(to.x, to.y, 0.3), Wilds.on(look.x, look.y, 1.6))
		player.wounds.health = health)
