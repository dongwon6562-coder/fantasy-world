class_name Market
extends Node3D
## 가판에서 채소와 약초를 산다. 무더기를 바라보면 단추가 뜨고, 주인이 자리에 있어야 살 수 있다.

const PRICE := 1
## 주인: [가판의 자리, 앞이 보는 각도(도), {앞에서 본 자리와 높이: [무더기, 파는 재료]}]. art/square/square.py의 STALLS와 같다
const STALLS := {
	"helga": [Vector3(6.6, 0, 12.4), 200.0, [[-0.95, 0.0, "apples", "apple"], [-0.30, 0.0, "onions", "onion"], [0.36, CRATE, "carrots", "carrot"], [0.98, 0.0, "turnips", "turnip"]]],
	"berta": [Vector3(-7.3, 0, 21.3), 12.0, [[-0.95, 0.0, "herbs", "thyme"], [-0.30, 0.0, "roots", "root"], [0.36, CRATE - 0.08, "herbs", "thyme"], [0.98, 0.0, "roots", "root"]]],
}
const CRATE := 0.19             ## 상자의 높이
const TOP := 0.86                ## 가판의 높이
const OUT := 0.34                ## 무더기가 앞으로 나온 만큼
const REACH := 2.3
const FAR := 40.0

var _bought := {}                # 주인마다 이번에 와서 산 횟수
var _last := {}                  # 주인마다 마지막으로 한 말


func _ready() -> void:
	var old := get_node("../Square/Static")
	for who: String in STALLS:
		var at: Vector3 = STALLS[who][0]
		var turn := deg_to_rad(STALLS[who][1])
		var stall := Node3D.new()
		stall.position = Vector3(at.x, _ground(at), at.z)
		stall.rotation.y = turn
		add_child(stall)
		for goods: Array in STALLS[who][2]:
			var pile := Node3D.new()
			pile.position = Vector3(OUT, TOP, -goods[0])
			stall.add_child(pile)
			var under := Kit.piece("crate", "loads") if goods[1] else Kit.piece("basket", "market")
			under.rotation.y = PI / 2 if goods[1] else goods[0] * 3.0
			pile.add_child(under)
			var heap := Kit.piece(goods[2], "market")
			heap.position.y = goods[1]
			heap.rotation.y = 0.0 if goods[1] else under.rotation.y
			pile.add_child(heap)
			for mesh: GeometryInstance3D in pile.find_children("*", "MeshInstance3D", true, false):
				mesh.layers |= 2
				mesh.visibility_range_end = FAR
			var spot := Spot.new(pile.position + Vector3(0.05, 0.16, 0), REACH, _label.bind(who, goods[3]))
			spot.used.connect(_buy.bind(who, goods[3], pile))
			stall.add_child(spot)
	# 가판과 함께 구운 바구니와 물건은 살 수 있는 무더기로 바꾼다
	for mesh: MeshInstance3D in old.find_children("*__stalls_*", "MeshInstance3D", true, false):
		if String(mesh.name).get_slice("__", 0) in ["food_apple_01", "yellow_onion", "wicker_basket_01", "wooden_bowl_02"] and not mesh.name == "wooden_bowl_02__stalls_3" or mesh.name == "wooden_crate_01__stalls_0" or mesh.name == "wooden_crate_01__stalls_2":
			mesh.queue_free()


## 돌바닥은 우물 쪽으로 살짝 기운다. art/square/square.py의 slope와 같다
static func _ground(at: Vector3) -> float:
	var r := clampf(Vector2(at.x - 0.6, at.z - 19.6).length() / 13.0, 0.0, 1.3)
	return 0.10 * r * r * clampf((at.z - 9.0) / 4.0, 0.0, 1.0)


func _seller(who: String) -> ResidentTalk:
	return get_tree().get_first_node_in_group(who)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


## 주인이 가판 뒤에 서서 손님을 받을 수 있는가
func _is_open(who: String) -> bool:
	var seller := _seller(who)
	return seller != null and seller.owner.visible and not seller.harm.is_out() and not Village.is_shunned_by(who) \
			and not seller.harm.grudge and seller.owner.get_node("Errand").is_at_post()


func _label(who: String, item: String) -> String:
	if not _is_open(who) or _seller(who).is_choosing() or _player().is_working():
		return ""
	var amount: int = Bag.ITEMS[item][1]
	return "%s%s 사기" % [Bag.name_of(item), " 둘" if amount == 2 else ""]


func _buy(who: String, item: String, pile: Node3D) -> void:
	var seller := _seller(who)
	if Bag.count(item) >= Bag.ROOM:
		get_tree().call_group("notice", "tell", "가방에 %s 더 넣을 자리가 없다." % Bag.with_object(item))
		return
	if not Purse.pay(PRICE):
		if not seller.remark_on("broke"):
			get_tree().call_group("notice", "tell", "돈이 없다. 한 닢이 필요하다.")
		return
	Bag.put(item, Bag.ITEMS[item][1])
	_pick(item, pile)
	seller.nod_at_sale()
	_bought[who] = _bought.get(who, 0) + 1
	var words := "sold_root" if item == "root" else "sold_more" if who == "helga" and _bought[who] == 4 else "sold"
	if words != _last.get(who, ""):
		_last[who] = words
		seller.remark_on(words)


## 산 것이 무더기에서 떠올라 가방으로 들어온다
func _pick(item: String, pile: Node3D) -> void:
	var eye: Camera3D = _player().camera()
	for i: int in Bag.ITEMS[item][1]:
		var whole := Kit.food(item)
		add_child(whole)
		var from := pile.global_position + Vector3(0.04 * i, 0.20, 0.05 * i)
		whole.global_position = from
		var spin := randf_range(-1.0, 1.0)
		var tween := create_tween()
		tween.tween_interval(i * 0.16)
		tween.tween_method(func(t: float) -> void:
			var to := eye.global_transform * Vector3(0.10, -0.34, -0.30)
			whole.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.13, 0)
			whole.rotation = Vector3(spin * t, spin * 2.0 * t, 0), 0.0, 1.0, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(func() -> void:
			_rustle()
			whole.queue_free())


func _rustle() -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load("res://kitchen/sounds/lay.ogg")
	sound.volume_db = -10.0
	sound.pitch_scale = randf_range(0.8, 1.0)
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
