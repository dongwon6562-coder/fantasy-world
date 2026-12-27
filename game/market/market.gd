class_name Market
extends Node3D
## 가판에서 채소와 약초, 내 방에 놓을 천과 그릇을 산다. 무더기를 바라보면 단추가 뜨고, 주인이 자리에 있어야 살 수 있다.

const PRICE := 1
## 주인: [가판의 자리, 앞이 보는 각도(도), {앞에서 본 자리와 높이: [무더기, 파는 재료]}]. art/square/square.py의 STALLS와 같다
const STALLS := {
	"helga": [Vector3(6.6, 0, 12.4), 200.0, [[-0.95, 0.0, "apples", "apple"], [-0.30, 0.0, "onions", "onion"], [0.36, CRATE, "carrots", "carrot"], [0.98, 0.0, "turnips", "turnip"]]],
	"berta": [Vector3(-7.3, 0, 21.3), 12.0, [[-0.95, 0.0, "herbs", "thyme"], [-0.30, 0.0, "roots", "root"], [0.36, CRATE - 0.08, "herbs", "thyme"], [0.98, 0.0, "roots", "root"]]],
}
const TOP := 0.86                ## 가판의 높이
## 내 방에 놓을 물건을 파는 가판: [가판의 자리, 각도, {앞에서 본 자리, 앞으로 나온 만큼, 높이, 파는 물건, 보여 줄 모형, 돌린 각도, 뒤로 기울인 각도}]
const WARES := {
	"linet": [Vector3(7.4, 0, 17.4), 176.0, [[-0.02, 0.36, TOP, "starrug", "roll", 0.0, 0.0], [0.32, 0.40, TOP, "blanket_blue", "blanket_blue", PI / 2, 0.0],
			[0.76, 0.40, TOP, "blanket_green", "blanket_green", PI / 2, 0.0], [1.13, 0.42, TOP, "curtain", "fold", PI / 2, 0.0], [0.72, -0.70, 1.80, "tapestry", "tapestry", PI / 2, 0.0]]],
	"gunter": [Vector3(5.6, 0, 26.2), 100.0, [[-0.98, 0.30, TOP, "jar", "jar", 0.0, 0.0], [-0.60, 0.46, TOP, "vase", "vase", 0.0, 0.0],
			[-0.17, 0.44, TOP, "teaset", "teaset", PI / 2, 0.0], [0.26, 0.42, TOP, "candle", "candle", PI / 2, 0.0], [0.62, 0.46, TOP + 0.13, "dish", "dish", PI / 2, 0.24]]],
}
const CRATE := 0.19             ## 상자의 높이
const OUT := 0.34                ## 무더기가 앞으로 나온 만큼
const REACH := 2.3
const FAR := 40.0

var _bought := {}                # 주인마다 이번에 와서 산 횟수
var _piles := []                 # [물건, 가판에 놓은 모형]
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
	_set_out_wares(old)
	# 가판과 함께 구운 바구니와 물건은 살 수 있는 무더기로 바꾼다
	for mesh: MeshInstance3D in old.find_children("*__stalls_*", "MeshInstance3D", true, false):
		if String(mesh.name).get_slice("__", 0) in ["food_apple_01", "yellow_onion", "wicker_basket_01", "wooden_bowl_02"] and not mesh.name == "wooden_bowl_02__stalls_3" or mesh.name == "wooden_crate_01__stalls_0" or mesh.name == "wooden_crate_01__stalls_2":
			mesh.queue_free()


func _set_out_wares(old: Node3D) -> void:
	for who: String in WARES:
		var at: Vector3 = WARES[who][0]
		var stall := Node3D.new()
		stall.position = Vector3(at.x, _ground(at), at.z)
		stall.rotation.y = deg_to_rad(WARES[who][1])
		add_child(stall)
		for goods: Array in WARES[who][2]:
			var pile := Node3D.new()
			pile.position = Vector3(goods[1], goods[2], -goods[0])
			stall.add_child(pile)
			var piece := Decor.model(goods[4], "")
			piece.rotation = Vector3(0, goods[5], goods[6])
			pile.add_child(piece)
			for mesh: GeometryInstance3D in pile.find_children("*", "MeshInstance3D", true, false):
				mesh.layers |= 2
				mesh.visibility_range_end = FAR
			var spot := Spot.new(pile.position + Vector3(0.05, 0.10 if goods[1] > 0.0 else 0.0, 0), REACH if goods[1] > 0.0 else 3.4, _ware_label.bind(who, goods[3]))
			spot.used.connect(_buy_ware.bind(who, goods[3]))
			stall.add_child(spot)
			_piles.append([goods[3], pile])
		if who == "linet":       # 가판과 함께 구운 천 가운데 새 물건이 놓일 자리의 것을 걷어 낸다
			for mesh: MeshInstance3D in old.find_children("linen__stalls_1", "MeshInstance3D", true, false):
				_clear(mesh, stall.global_transform.affine_inverse() * mesh.global_transform)
	for mesh: MeshInstance3D in old.find_children("*__stalls_3", "MeshInstance3D", true, false):
		if String(mesh.name).get_slice("__", 0) in ["ceramic_pot", "brass_pot_01"]:
			mesh.queue_free()
	_show_wares.call_deferred()


func _clear(node: MeshInstance3D, to_stall: Transform3D) -> void:
	var made := ArrayMesh.new()
	for i in node.mesh.get_surface_count():
		var arrays := node.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var left := PackedInt32Array()
		for t in range(0, index.size(), 3):
			var middle := to_stall * ((points[index[t]] + points[index[t + 1]] + points[index[t + 2]]) / 3.0)
			var along := -middle.z
			var goods := middle.y < 1.25 and middle.x > -0.3 and along > -0.29
			var hung := middle.x < -0.60 and middle.y < 2.56 and along > -0.20
			if not goods and not hung:
				left.append_array([index[t], index[t + 1], index[t + 2]])
		arrays[Mesh.ARRAY_INDEX] = left
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(i, node.mesh.surface_get_material(i))
	node.mesh = made


## 다 팔린 것은 가판에서 치운다
func _show_wares() -> void:
	for pile: Array in _piles:
		pile[1].visible = _home().count(pile[0]) < Decor.KINDS[pile[0]].most


func _home() -> Home:
	return get_tree().get_first_node_in_group("home")


func _ware_label(who: String, what: String) -> String:
	if not _is_open(who) or _seller(who).is_choosing() or _player().is_working() or _home().count(what) >= Decor.KINDS[what].most:
		return ""
	return "%s 사기 (%s 닢)" % [Decor.name_of(what), Purse.words(Decor.KINDS[what].price)]


## 산 물건은 핀이 내 방의 궤짝까지 날라다 준다
func _buy_ware(who: String, what: String) -> void:
	var seller := _seller(who)
	if not Purse.pay(Decor.KINDS[what].price):
		if not seller.remark_on("broke"):
			get_tree().call_group("notice", "tell", "돈이 모자란다. %s 닢이 필요하다." % Purse.words(Decor.KINDS[what].price))
		return
	_home().receive(what)
	_show_wares()
	_rustle()
	seller.nod_at_sale()
	Bonds.add(who, "trade")
	_bought[who] = _bought.get(who, 0) + 1
	var words := "sold_tapestry" if what == "tapestry" else "sold_more" if _bought[who] == 3 else "sold"
	if words != _last.get(who, "") and not (words == "sold" and _seller("finn").harm.is_out()):
		_last[who] = words
		seller.remark_on(words)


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
	return "%s%s 사기%s" % [Bag.name_of(item), " 둘" if amount == 2 else "", "" if _price() == PRICE else " (%s 닢)" % Purse.words(_price())]


## 가판을 털렸거나 밭이 잠긴 뒤 며칠은 채소가 귀하다
static func _price() -> int:
	return PRICE + int(Happenings.fresh().get("how", "") in ["lost", "flooded"])


func _buy(who: String, item: String, pile: Node3D) -> void:
	var seller := _seller(who)
	if Bag.count(item) >= Bag.ROOM:
		get_tree().call_group("notice", "tell", "가방에 %s 더 넣을 자리가 없다." % Bag.with_object(item))
		return
	if not Purse.pay(_price()):
		if not seller.remark_on("broke"):
			get_tree().call_group("notice", "tell", "돈이 모자란다. %s 닢이 필요하다." % Purse.words(_price()))
		return
	Bag.put(item, Bag.ITEMS[item][1])
	_pick(item, pile)
	seller.nod_at_sale()
	Bonds.add(who, "trade")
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
