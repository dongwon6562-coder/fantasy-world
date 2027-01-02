class_name ReedFerry
extends Node3D
## 하우케의 갈대 배. 갈대 배 마을과 북쪽 나루(영주의 땅 아래)를 잇는다. 마을에서는 하우케에게 말하고, 나루에서는 종을 울려 부른다.

const FARE := 3
const VILLAGE := Vector3(-1890.2, 1.8, 2659.6)
const QUAY := Vector2(-2943.0, 1697.0)
const BELL := Vector2(-2942.0, 1698.6)

static var here: ReedFerry


func _ready() -> void:
	here = self
	name = "ReedFerry"
	var spot := Spot.new(Wilds.on(BELL.x, BELL.y, 1.1), 3.4, func() -> String: return "나루의 종 울리기 (갈대 배 마을까지 동전 %s 닢)" % Purse.words(FARE) if can_call() else "")
	spot.used.connect(call_boat)
	add_child(spot)


## 하우케가 살아 있고 해가 있을 때만 배가 온다
static func can_call() -> bool:
	return Village.is_alive("hauke") and Day.night < 0.5


func call_boat() -> void:
	if Purse.pay(FARE):
		cross(false)
	else:
		get_tree().call_group("notice", "tell", "동전이 모자란다. 배가 와도 탈 수가 없다.")


func cross(north: bool) -> void:
	var words := "하우케가 삿대로 바닥을 두드렸다. 사각, 푹, 똑. 안개가 갈라졌다가 등 뒤에서 도로 닫혔다."
	if not north:
		words = "종소리가 안개 속으로 들어갔다. 한참 뒤에 삿대 소리가 먼저 왔고, 그다음에 배가 왔다."
	Village.black_out(words, func() -> void:
		Day.pass_time(35.0)
		var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
		var health: float = player.wounds.health
		if north:
			player.release(Wilds.on(QUAY.x, QUAY.y, 0.3), Wilds.on(QUAY.x + 14.0, QUAY.y + 30.0, 2.0))
		else:
			await Country.here.arrive(VILLAGE)
			for i in 90:          # 마을의 마루가 설 때까지 그 자리에 붙잡아 둔다
				player.release(VILLAGE + Vector3(0, 0.15, 0), VILLAGE + Vector3(-5, 1.5, -6))
				if absf(player.global_position.y - VILLAGE.y) < 0.3 and i > 5:
					break
				await get_tree().create_timer(0.05).timeout
		player.wounds.health = health)
