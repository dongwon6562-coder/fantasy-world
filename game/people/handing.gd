class_name Handing
extends Node3D
## 이야기하던 사람과 플레이어가 물건과 동전을 손에서 손으로 주고받는다. 플레이어에 붙어 있다.
## 셈은 Purse와 player.gd가 이미 끝냈고, 여기서는 보여 주기만 한다. 곁에 이야기하던 사람이 없으면 아무 일도 하지 않는다.

const NEAR := 2.7                ## 이보다 멀면 손이 닿지 않는다
const ARM := 0.54                ## 내민 손이 어깨에서 앞으로 나가는 거리
const DROP := 0.13               ## 내민 손이 어깨에서 내려간 높이
const RAISE := 0.50
const PASS := 0.30
const MOST := 5                  ## 손에 보이는 동전은 이만큼까지
const FLAT := Vector3(0.95, 0.10, 0.25)          ## 손바닥이 위를 본다
const PLAYER_PALM := Vector3(0.09, -0.155, -0.50)

const IN_HAND := Transform3D(Vector3(1, 0, 0), Vector3(0, 0.995, 0.05), Vector3(0, -0.05, 0.995), Vector3(-0.014, -0.0185, 0.0150))    ## 플레이어의 손바닥에 놓인 동전

static var _coin: ArrayMesh

var _hand: Node3D
var _busy := false


func setup(hand: Node3D) -> void:
	_hand = hand
	Purse.moved.connect(_pass_coins)


## 지금 플레이어와 이야기하며 물건을 건넬 수 있는 사람. 없으면 null
func giver() -> PersonTalk:
	var best: PersonTalk = null
	var near := NEAR
	if not is_inside_tree():         # 불러오는 동안에는 건넬 사람이 없다
		return null
	for talk: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if not talk.is_busy() or not talk.owner.is_visible_in_tree():
			continue
		var body := talk.body()
		var far: float = talk.owner.global_position.distance_to(global_position)
		if far < near and not body.fallen and not body.is_lying() and body.hurt < 0.5 and _free_side(body):
			near = far
			best = talk
	return best


## 그 사람이 물건을 내밀고 플레이어가 받아 든다
func give(food: Food, eaten: Callable, talk: PersonTalk) -> void:
	_hand.expect(food, eaten)
	while _busy:
		await get_tree().process_frame
	if not _is_due(food):
		return
	if not _can_go_on(talk):       # 동전을 세는 사이에 그 사람이 떠났거나 쓰러졌다
		add_child(food)
		food.global_position = _hand.get_parent().to_global(PLAYER_PALM)
		_hand.take(food)
		return
	_busy = true
	var body := talk.body()
	var side := _free_side(body)
	add_child(food)
	food.top_level = true
	food.show_hand(false)
	var time := 0.0
	var reaching := false
	while time < RAISE + 0.25 and _can_go_on(talk) and side and _is_due(food):
		_show_palm(body, side, smoothstep(0.0, RAISE, time), 0.10, food.is_gripped())
		food.global_transform = _in_palm(body, side, food)
		food.scale = Vector3.ONE * clampf(time / 0.2, 0.05, 1.0)
		if time > RAISE - 0.15 and not reaching:
			reaching = true
			_hand.reach_for(food.global_position, 0.38)
		await get_tree().process_frame
		time += get_process_delta_time()
	if is_instance_valid(food):
		food.scale = Vector3.ONE
	if _is_due(food):
		_hand.take(food)
	elif is_instance_valid(food) and food.get_parent() == self:        # 받기도 전에 다른 곳에 내려놓았다
		remove_child(food)
	await _withdraw(talk, side, 0.12)
	_busy = false


## amount가 0보다 크면 플레이어가 받고, 작으면 낸다
func _pass_coins(amount: int) -> void:
	var talk := giver()
	if talk == null or _busy or amount == 0:
		return
	_busy = true
	var body := talk.body()
	var side := _free_side(body)
	var pile := _make_pile(mini(absi(amount), MOST))
	add_child(pile)
	pile.visible = false
	var paying := amount < 0
	var bare: bool = not _hand.is_holding()
	if bare:
		_hand.reach_for(_hand.get_parent().to_global(PLAYER_PALM), RAISE)
	var time := 0.0
	while time < RAISE + PASS + 0.22 and _can_go_on(talk) and side:
		var fist := 0.12 if time < RAISE + PASS else 0.12 + 0.78 * float(paying) * smoothstep(0.0, 0.2, time - RAISE - PASS)
		if not paying:
			fist = lerpf(0.85, 0.05, smoothstep(RAISE - 0.2, RAISE, time))
		_show_palm(body, side, smoothstep(0.0, RAISE, time), fist, false)
		var theirs := _in_palm(body, side, null)
		var mine: Transform3D = _hand.global_transform * IN_HAND if bare else _hand.get_parent().global_transform * Transform3D(Basis.IDENTITY, Vector3(0.05, -0.30, -0.35))
		var part := smoothstep(RAISE, RAISE + PASS, time)
		pile.visible = (time < RAISE + PASS + 0.12) if paying else time > RAISE - 0.12
		pile.global_transform = mine.interpolate_with(theirs, part) if paying else theirs.interpolate_with(mine, part)
		pile.global_position.y += sin(part * PI) * 0.05
		_scatter(pile, part)
		await get_tree().process_frame
		time += get_process_delta_time()
	if paying or not bare:
		pile.queue_free()
	else:                                  # 받은 동전은 손을 내릴 때까지 손바닥에 있다
		pile.top_level = false
		pile.reparent(_hand)
		get_tree().create_timer(0.55).timeout.connect(pile.queue_free)
	if bare and not _hand.is_holding():
		_hand.lower()
	await _withdraw(talk, side, 0.9 if paying else 0.12)
	_busy = false


## 아직 플레이어가 받기로 되어 있는 물건인가. 받기 전에 버렸거나 내려놓았을 수 있다
func _is_due(food: Variant) -> bool:
	return is_instance_valid(food) and _hand.held() == food


func _can_go_on(talk: PersonTalk) -> bool:
	return is_instance_valid(talk) and talk.is_inside_tree() and not talk.body().fallen


## 비어 있는 손. 오른손이 먼저다
func _free_side(body: PersonBody) -> String:
	for side: String in ["right", "left"]:
		if not body.grasp.has(side) or body.grasp[side].get("light", false):
			return side
	return ""


func _show_palm(body: PersonBody, side: String, much: float, fist: float, gripped: bool) -> void:
	var out := 1.0 if side == "left" else -1.0
	var shoulder := body.shoulder(side)
	var way := body.skeleton.global_transform.affine_inverse() * global_position
	way.y = 0.0
	var ahead := way.normalized() * minf(ARM, maxf(way.length() - 0.55, 0.30))
	var at := Vector3(shoulder.x * 0.25, shoulder.y - DROP, 0) + ahead
	var along := Vector3(0.12 * out, 1.0, 0.20) if gripped else FLAT * Vector3(out, 1, 1)
	body.grasp[side] = {at = at, along = along, much = much, fist = 0.42 if gripped else fist, held = body.grasp.get(side, {}).get("held", Transform3D.IDENTITY)}


## 손바닥에 놓인 물건의 자리. 물건은 늘 똑바로 선다
func _in_palm(body: PersonBody, side: String, food: Food) -> Transform3D:
	var palm: Transform3D = body.skeleton.global_transform.orthonormalized() * (body.grasp[side].held as Transform3D)
	var turn := Basis(Vector3.UP, global_rotation.y)       # 받을 사람 쪽에서 보아 바르게 놓인다
	if food != null and food.is_gripped():
		return Transform3D(turn, palm.origin + palm.basis.y * 0.045 - palm.basis.x * 0.060)
	if food == null:             # 동전은 손바닥에 눕는다
		return Transform3D(palm.basis, palm.origin + palm.basis.y * 0.012 + palm.basis.z * 0.006)
	return Transform3D(turn, palm.origin + palm.basis.y * 0.014 + palm.basis.z * 0.012)


func _withdraw(talk: PersonTalk, side: String, fist: float) -> void:
	var time := 0.0
	while time < RAISE and _can_go_on(talk) and side:
		_show_palm(talk.body(), side, 1.0 - smoothstep(0.0, RAISE, time), fist, false)
		await get_tree().process_frame
		time += get_process_delta_time()
	if is_instance_valid(talk) and side:
		talk.body().grasp.erase(side)


## 손으로 두드려 만든 동전 한 닢. 테두리와 가운데 무늬가 도드라지고 둘레는 고르지 않다
static func _strike() -> ArrayMesh:
	const AROUND := 24
	const PROFILE := [[0.0, 0.0016, 0.9], [0.0022, 0.0017, 1.0], [0.0034, 0.0011, 0.5], [0.0052, 0.0011, 0.6], [0.0062, 0.0015, 0.95], [0.0072, 0.0011, 0.5], [0.0104, 0.0011, 0.55], [0.0114, 0.0017, 1.0], [0.0128, 0.0016, 1.0], [0.0135, 0.0007, 0.7], [0.0135, -0.0004, 0.5], [0.0, -0.0004, 0.5]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(ring: int, step: int) -> void:
		var turn := TAU * step / AROUND
		var far: float = PROFILE[ring][0] * (1.0 + 0.035 * sin(turn * 2.0 + 0.6) + 0.02 * sin(turn * 5.0))
		var high: float = PROFILE[ring][1]
		if ring in [4, 5]:           # 여덟 갈래 별무늬
			far += 0.0014 * cos(turn * 8.0)
		var worn: float = PROFILE[ring][2] * (0.88 + 0.12 * sin(turn * 3.0 + ring))
		tool.set_color(Color(worn, worn, worn))
		tool.set_uv(Vector2(cos(turn), sin(turn)) * far)
		tool.add_vertex(Vector3(cos(turn) * far, high, sin(turn) * far))
	for ring in PROFILE.size() - 1:
		for step in AROUND:
			for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				put.call(ring + corner[0], (step + corner[1]) % AROUND)
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


func _make_pile(count: int) -> Node3D:
	if _coin == null:
		_coin = _strike()
	var pile := Node3D.new()
	var metal := PersonLook.cloth_of("steel__coin")
	pile.top_level = true
	for i in count:
		var coin := MeshInstance3D.new()
		coin.material_override = metal
		coin.mesh = _coin
		coin.layers = 7           # 사람과 손을 비추는 빛을 모두 받는다
		pile.add_child(coin)
		coin.set_meta("lie", Vector3(cos(i * 2.4) * 0.017 * float(i > 0), 0.0012 + i * 0.0021, sin(i * 2.4) * 0.016 * float(i > 0)))
		coin.rotation = Vector3(0.10 * sin(i * 3.1), i * 1.3, 0.12 * cos(i * 2.2))
	return pile


## 날아가는 동안에는 조금 흩어진다
func _scatter(pile: Node3D, part: float) -> void:
	var loose := sin(part * PI)
	for i in pile.get_child_count():
		var coin: Node3D = pile.get_child(i)
		coin.position = coin.get_meta("lie") + Vector3(sin(i * 5.1), cos(i * 3.7), sin(i * 2.3)) * 0.014 * loose
		coin.rotation.x = 0.10 * sin(i * 3.1) + loose * (2.0 + i)
