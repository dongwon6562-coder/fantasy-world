class_name Gather
extends Node3D
## 숲에서 캐고 따는 것: 버섯, 산딸기, 향초. 자리는 plan.json에 있고, 날마다 그중 몇 곳에만 난다. 비가 온 뒤에 버섯이 많다.
## 모형은 플레이어가 다가갈 때만 꺼내 놓는다.

const NEAR := 24.0               ## 이 안에 들어오면 모형을 꺼낸다
const FAR := 30.0                ## 이보다 멀어지면 치운다
const REGROW := 2                ## 딴 자리에 다시 날 때까지의 날수
const FRESH := 1                 ## 비가 온 뒤 이만큼의 날 동안 버섯이 많다
## 종류마다: 마른 날과 비 온 뒤에 나는 비율, 한 번에 얻는 개수, 단추의 말, 모형의 크기
const KINDS := {
	"bolete": [0.34, 0.90, 1, "갈색 버섯 따기", 1.25], "chanterelle": [0.45, 0.95, 1, "노란 버섯 따기", 1.5], "flyagaric": [0.40, 0.80, 1, "붉은 버섯 따기", 1.25],
	"berry": [0.62, 0.62, 2, "산딸기 따기", 1.0], "thyme": [0.60, 0.60, 1, "향초 캐기", 2.4],
}
## 봄, 여름, 가을, 겨울에 나는 정도. 버섯은 가을이 제철이고 겨울에는 아무것도 없다
const YIELD := {"bolete": [0.5, 1.0, 1.4, 0.0], "chanterelle": [0.4, 1.0, 1.4, 0.0], "flyagaric": [0.0, 0.8, 1.6, 0.0], "berry": [0.0, 1.2, 0.8, 0.0], "thyme": [1.3, 1.0, 0.8, 0.0]}
const FIRST := {
	"bolete": "갓이 갈색이고 줄기가 굵다. 먹어도 되는 것 같다.", "chanterelle": "살구 냄새가 나는 노란 버섯이다. 귀해 보인다.",
	"flyagaric": "붉은 갓에 흰 점. 예쁘지만 먹으면 안 될 것 같다.", "berry": "잘 익은 산딸기다. 손끝이 빨갛게 물들었다.", "thyme": "개울가에서 향초를 찾았다.",
}

var forest: Forest               ## 모형을 빌려 오는 곳
var _spots := {}                 # "종류 번호": [자리, 돌림, 크기, 트인 정도]
var _shown := {}                 # 지금 꺼내 놓은 것
var _picked := {}                # 딴 날
var _known := {}                 # 한 번이라도 딴 것
var _rained := -9                # 마지막으로 비가 온 날
var _look := 0.0
var _busy := false


func _ready() -> void:
	_sow()
	Weather.rain_began.connect(func() -> void: _rained = Day.count)
	add_to_group("gather")
	add_to_group("healable")
	Memory.keep(self, _key())


## 무엇이 어디에 나는가
func _sow() -> void:
	forest = get_parent()
	var grow: Dictionary = forest.plan.grow
	for kind: String in grow:
		var rows: Array = forest.rows(grow[kind])
		for i in rows.size():
			_spots["%s %d" % [kind, i]] = rows[i]


func _key() -> String:
	return "gather"


## 살펴볼 것도 없이 먼 곳인가
func _is_far(here: Vector3) -> bool:
	return here.z > Forest.GATE - 10.0


func remember() -> Dictionary:
	return {picked = _picked.duplicate(), known = _known.duplicate(), rained = _rained}


func recall(kept: Dictionary) -> void:
	_picked = {}
	for key: String in kept.get("picked", {}):
		_picked[key] = int(kept.picked[key])
	_known = kept.get("known", {}).duplicate()
	_rained = int(kept.get("rained", -9))
	for key: String in _shown.keys():
		_shown[key].queue_free()
	_shown.clear()


## 오늘 난 것 가운데 가장 가까운 자리
func nearest(kind: String, from: Vector3) -> Vector3:
	var best := Vector3.INF
	for key: String in _spots:
		if key.get_slice(" ", 0) == kind and is_grown(key) and _spots[key][0].origin.distance_squared_to(from) < best.distance_squared_to(from):
			best = _spots[key][0].origin
	return best


## 치유 마법이 닿을 수 있는 곳: 요 며칠 사이에 내가 캐거나 딴 자리. 다시 돋아난다
func heal_at(from: Vector3, way: Vector3) -> Dictionary:
	for key: String in _picked:
		if Day.count - _picked[key] >= REGROW or _shown.has(key) or not _spots.has(key):
			continue
		var at: Vector3 = _spots[key][0].origin
		if at.distance_to(from) < 3.4 and (at - from).normalized().dot(way) > 0.86:
			return {at = at + Vector3(0, 0.1, 0), do = func(_power: float) -> void:
				_picked.erase(key)
				if is_grown(key) and not _shown.has(key):
					_put_out(key), word = "캐낸 자리에서 새순이 돋아난다."}
	return {}


## 오늘 그 자리에 났는가. 같은 날에는 늘 같은 답이다
func is_grown(key: String) -> bool:
	if _picked.has(key) and Day.count - _picked[key] < REGROW:
		return false
	var kind := key.get_slice(" ", 0)
	var share: float = KINDS[kind][1 if Day.count - _rained <= FRESH else 0] * YIELD[kind][Season.now()]
	return float(hash("%s %d" % [key, Day.count >> 1]) % 1000) / 1000.0 < share


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var here := player.global_position
	if _is_far(here) and _shown.is_empty():
		return
	for key: String in _spots:
		var away: float = here.distance_to(_spots[key][0].origin)
		if _shown.has(key):
			if away > FAR:
				_shown[key].queue_free()
				_shown.erase(key)
		elif away < NEAR and is_grown(key):
			_put_out(key)


func _put_out(key: String) -> void:
	var kind := key.get_slice(" ", 0)
	var row: Array = _spots[key]
	var root := Node3D.new()
	root.transform = row[0]
	add_child(root)
	_shown[key] = root
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(key)
	if kind == "berry":
		root.add_child(forest.piece("bramble__0", row[1]))
		root.add_child(forest.piece("fruit__0", row[1]))
	else:
		var count := 1 if kind in ["flyagaric", "thyme"] else chance.randi_range(2, 3)
		for i in count:
			var one := _upright(kind)
			var turn := chance.randf() * TAU + i * TAU / count
			one.position = Vector3(cos(turn), 0, sin(turn)) * (0.09 * i + 0.02) * KINDS[kind][4] + Vector3(0, -0.012, 0)
			one.basis = Basis(Vector3(cos(turn), 0, -sin(turn)), chance.randf_range(0.0, 0.22)) * Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * KINDS[kind][4] * (chance.randf_range(0.75, 1.1) if i == 0 else chance.randf_range(0.45, 0.8)))
			root.add_child(one)
	var spot := Spot.new(Vector3(0, 0.16, 0), 2.5, _label.bind(key))
	spot.used.connect(_pick.bind(key))
	root.add_child(spot)


## 도마에 눕혀 놓던 모형을 바로 세운다. 밑동이 원점에 온다
func _upright(kind: String) -> Node3D:
	var root := Node3D.new()
	var food := Kit.food(kind)
	var low := INF
	var top := 0.0
	for slice: Node3D in food.get_children():
		var size: Vector3 = slice.get_meta("size")
		low = minf(low, slice.position.x - size.x * 0.5)
		top = maxf(top, slice.position.y + size.y * 0.5)
	food.rotation.z = PI / 2.0
	food.position = Vector3(top * 0.5, -low, 0)
	root.add_child(food)
	return root


func _label(key: String) -> String:
	if _busy or get_tree().get_first_node_in_group("player").is_working():
		return ""
	return KINDS[key.get_slice(" ", 0)][3]


func _pick(key: String) -> void:
	if _busy or not _shown.has(key):
		return
	var kind := key.get_slice(" ", 0)
	if Bag.count(kind) >= Bag.ROOM:
		get_tree().call_group("notice", "tell", "가방에 %s 더 넣을 자리가 없다." % Bag.with_object(kind))
		return
	_busy = true
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var root: Node3D = _shown[key]
	player.kneel(root.global_position + Vector3(0, 0.08, 0), 1.25)
	await get_tree().create_timer(0.7).timeout
	if not is_instance_valid(root):          # 그사이 다른 때를 불러왔다
		_busy = false
		return
	_sound("res://forest/sounds/pick_%d.ogg" % randi_range(1, 3), -4.0)
	Input.vibrate_handheld(25)
	var eye: Camera3D = player.camera()
	var gone: Array[Node] = root.get_children().filter(func(child: Node) -> bool: return not child is Spot)
	if kind == "berry":
		gone = [gone[1]]
	for i in gone.size():
		var one: Node3D = gone[i]
		var from := one.global_position
		var size := one.scale
		var fly := create_tween()
		fly.tween_interval(i * 0.10)
		fly.tween_method(func(t: float) -> void:
			one.global_position = from.lerp(eye.global_transform * Vector3(0.10, -0.34, -0.30), t) + Vector3(0, sin(t * PI) * 0.10, 0)
			one.scale = size * lerpf(1.0, 0.6, t), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fly.tween_callback(one.queue_free)
	for child in root.get_children():
		if child is Spot:
			child.queue_free()
	_picked[key] = Day.count
	Bag.put(kind, KINDS[kind][2])
	if not _known.has(kind):
		_known[kind] = true
		get_tree().call_group("notebook", "learn", "gather")
		get_tree().call_group("notice", "tell", FIRST[kind])
	else:
		get_tree().call_group("notice", "tell", "%s 땄다. (%d)" % [Bag.with_object(kind), Bag.count(kind)])
	await get_tree().create_timer(0.6).timeout
	_busy = false


func _sound(path: String, volume: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path)
	sound.volume_db = volume
	sound.pitch_scale = randf_range(0.92, 1.08)
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
