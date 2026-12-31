class_name HotSpring
extends Spot
## 더운 샘. 몸을 담그면 상처와 추위가 가시고 시간이 흐른다. 싸우는 중에는 들어갈 수 없다.

const MIDDLE := Vector2(1722, 1137)


func _init() -> void:
	super(Wilds.on(MIDDLE.x, MIDDLE.y, 0.7), 5.2, _words)
	used.connect(_bathe)


func _words() -> String:
	return "" if get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()) else "더운 샘에 몸 담그기"


func _bathe() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var hurt: bool = player.wounds.health < 0.95
	Village.black_out("어깨까지 더운 물에 잠겼다. %s" % ("상처가 따끔거리다가, 이내 아무렇지 않아졌다." if hurt else "바람 소리가 아주 멀리서 들렸다."), func() -> void:
		Day.pass_time(75.0)
		player.wounds.heal(1.0)
		player.warmth.sip(1.0))
