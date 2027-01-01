class_name HotSpring
extends Spot
## 더운 샘. 몸을 담그면 상처와 추위가 가시고 시간이 흐른다. 싸우는 중에는 들어갈 수 없다.
## 남쪽 땅에 하나, 바람 언덕의 김 나는 골짜기에 웅덩이마다 둘씩 있다.

const MIDDLE := Vector2(1722, 1137)
## 김 나는 골짜기의 웅덩이: 가운데 x, z, 반지름
const POOLS := [Vector3(-870, 3800, 22), Vector3(-815, 3842, 17), Vector3(-900, 3862, 15), Vector3(-850, 3905, 20)]

var _named := "더운 샘에 몸 담그기"
var _pool := false


func _init(at := Vector3.INF) -> void:
	super(Wilds.on(MIDDLE.x, MIDDLE.y, 0.7) if at == Vector3.INF else at, 5.2 if at == Vector3.INF else 3.6, _words)
	if at != Vector3.INF:
		_named = "온천에 몸 담그기"
		_pool = true
	used.connect(_bathe)


## 김 나는 골짜기의 물가에 몸을 담글 자리를 놓는다. 땅을 읽은 다음에 부른다
static func lay(parent: Node) -> int:
	var laid := 0
	for pool: Vector3 in POOLS:
		for turn: float in [0.6, 2.7, 4.8]:
			var way := Vector2.from_angle(turn)
			for step in 40:                 # 가운데에서 밖으로 나가며 물이 얕아지는 데를 찾는다
				var at := Vector2(pool.x, pool.y) + way * (2.0 + step * 0.6)
				var water := Wilds.water_at(Wilds.on(at.x, at.y))
				var deep := water - Wilds.height(at.x, at.y)
				if step > 2 and water > -100.0 and deep < 0.55 and deep > 0.05:
					parent.add_child(HotSpring.new(Vector3(at.x, water + 0.15, at.y)))
					laid += 1
					break
	return laid


func _words() -> String:
	return "" if Village.locking or get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()) else _named


func _bathe() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var hurt: bool = player.wounds.health < 0.95
	var rest := "바람 소리가 아주 멀리서 들렸다."
	if hurt:
		rest = "상처가 따끔거리다가, 이내 아무렇지 않아졌다."
	elif _pool and Day.night > 0.7:
		rest = "별이 물에 떠 있다. 숨을 죽이니 별도 움직이지 않는다."
	elif _pool:
		rest = ["김 사이로 누군가의 웃음소리가 들렸다.", "언덕 위로 바람이 지나가는데, 여기까지는 닿지 않는다.", "발끝부터 천천히 녹아내린다."].pick_random()
	Village.black_out("어깨까지 더운 물에 잠겼다. %s" % rest, func() -> void:
		Day.pass_time(75.0)
		player.wounds.heal(1.0)
		player.warmth.sip(1.0))
