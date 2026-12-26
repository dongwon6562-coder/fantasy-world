class_name House
extends Node3D
## 내 집 짓기. 로타르에게서 빈터를 사고, 나무와 돌을 날라 주춧돌부터 지붕까지 올린다. 원점은 마루의 한가운데다.

const PRICE := 20                ## 터의 값
const YAW := -25.0
const STONES := 6                ## 주춧돌에 드는 돌무더기
const PARTS := {                 ## 짓는 차례: [단추의 글, 통나무]
	"floor": ["마루 깔기", 4], "frame": ["기둥 세우기", 4], "roof": ["지붕 올리기", 6], "bed": ["침대 짜기", 2],
}
const WALLS := {"wall": "벽 쌓기", "window": "창 내기", "door": "문 달기"}
const MOST_WINDOWS := 6
## 터에 놓인 것들. 집에서 본 자리(x, z)
const PILE := Vector2(-5.3, 1.2)
const BLOCK := Vector2(-4.6, 3.7)
const HEAP := Vector2(-7.6, 5.6)
const BED := Vector3(-2.52, 0, -1.20)
const REACH := 5.0

static var mine: House           ## 세상에 하나뿐인 내 집
static var seen := false         ## 빈터를 둘러보았다

var model := HouseModel.new()
var felling := Felling.new()
var home: Home                   ## 다 지은 집의 물건들

var _mine := false
var _logs := 0
var _stones := 0
var _done := {}                  # floor, frame, roof, bed
var _bed: Node3D
var _load: Load
var _carried := false
var _start := Spot.new(Vector3.ZERO, 2.1)
var _goal := Spot.new(Vector3.ZERO, 3.4)
var _on := false                 # 짓는 중
var _busy := false
var _slot := -1                  # 바라보는 칸
var _ghost := MeshInstance3D.new()
var _pile := Node3D.new()
var _axe: Node3D
var _screen := CanvasLayer.new()
var _actions := VBoxContainer.new()
var _hint: Label
var _shown := ""                 # 지금 화면에 있는 단추들
var _place := ""
var _told := []                  # 집을 두고 한마디 한 사람
var _corner := -1.0              # 침대를 놓은 구석: 왼쪽 -1, 오른쪽 1


static func standing() -> bool:
	return is_instance_valid(mine)


static func ground(from: Node3D, at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.0, 0), at - Vector3(0, 4.0, 0))
	var player: CollisionObject3D = from.get_tree().get_first_node_in_group("player")
	if player != null:
		query.exclude = [player.get_rid()]
	var hit := from.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else at


func _ready() -> void:
	mine = self
	seen = false
	add_to_group("house")
	add_to_group("carriers")
	var plot: Array = (get_parent() as Forest).plan.plot
	position = Vector3(plot[0], plot[1] + HouseModel.BASE, plot[2])
	rotation.y = deg_to_rad(YAW)
	add_child(model)
	_mark_plot()
	var look := Spot.new(Vector3(0, 0.6, 0), 5.0, func() -> String: return "빈터 둘러보기" if not _mine else "")
	look.used.connect(_survey)
	add_child(look)
	var work := Spot.new(_on_ground(BLOCK, 0.55), 2.6, _work_label)
	work.used.connect(start)
	add_child(work)
	var heap := Spot.new(_on_ground(HEAP, 0.35), 2.7, func() -> String: return "돌 들기" if _mine and _stones < STONES and not _player().is_holding() else "")
	heap.used.connect(func() -> void: take_up("stones", to_global(_on_ground(HEAP, 0.5))))
	add_child(heap)
	_start.label = func() -> String: return ("통나무 들기" if _load.kind == "logs" else "돌 들기") if _load != null and not _carried and not _player().is_holding() else ""
	_start.used.connect(_lift)
	_start.top_level = true
	add_child(_start)
	_goal.label = func() -> String: return "여기에 내려놓기" if _is_near_goal() else ""
	_goal.always = _is_near_goal
	_goal.used.connect(_deliver)
	add_child(_goal)
	add_child(felling)
	_build_screen()
	Memory.keep(self, "house")


func remember() -> Dictionary:
	var walls := []
	for i in HouseModel.SLOTS:
		walls.append(model.wall(i))
	var kept := {seen = seen, mine = _mine, logs = _logs, stones = _stones, done = _done.keys(), told = _told, walls = walls}
	if _load != null:
		var at: Vector3 = _load.global_position if not _carried else _player().global_position
		kept.merge({load = _load.kind, x = at.x, y = at.y, z = at.z, carried = _carried})
	return kept


func recall(kept: Dictionary) -> void:
	seen = kept.get("seen", false)
	_mine = kept.get("mine", false)
	_logs = int(kept.get("logs", 0))
	_stones = int(kept.get("stones", 0))
	_told = kept.get("told", [])
	model.build("base", float(_stones) / STONES)
	var walls: Array = kept.get("walls", [])
	for i in walls.size():
		if walls[i]:
			model.set_wall(i, walls[i])
			if walls[i] == "door":
				model.door.moved.connect(_muffle)
	for what: String in kept.get("done", []):
		_done[what] = true
		if what == "bed":
			_make_bed()
		else:
			model.build(what, 1.0)
	if kept.has("load"):
		_load = Load.new(kept.load)
		add_child(_load)
		_load.global_position = Vector3(kept.x, kept.y, kept.z)
		_start.global_position = _load.global_position + Vector3(0, 0.3, 0)
		if kept.get("carried", false):
			_lift.call_deferred()
	_refresh()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)


## 집에서 본 자리(x, z)의 땅에서 high만큼 위
func _on_ground(at: Vector2, high: float) -> Vector3:
	return Vector3(at.x, high - HouseModel.BASE, at.y)


# ---------------------------------------------------------------- 터

func is_mine() -> bool:
	return _mine


## 침대까지 들인, 다 지은 집인가
func is_finished() -> bool:
	return _done.has("bed") and model.is_covered()


## 지붕과 벽이 둘러싼 안쪽인가. 세상의 자리로 묻는다
func holds(at: Vector3) -> bool:
	if not model.is_covered():
		return false
	var here := to_local(at)
	return absf(here.x) < HouseModel.LONG and absf(here.z) < HouseModel.WIDE and here.y > -0.3 and here.y < 3.5


## 마루를 밟고 있는가
func has_floor(at: Vector3) -> bool:
	var here := to_local(at)
	return _done.has("floor") and absf(here.x) < HouseModel.LONG + 0.1 and absf(here.z) < HouseModel.WIDE + 0.1 and here.y > -0.2


## 다 지은 집을 아직 이야기하지 않은 사람인가. 묻고 나면 이야기한 것으로 친다
func is_news_to(who: String) -> bool:
	if not is_finished() or who in _told:
		return false
	_told.append(who)
	return true


func bed_place() -> Vector3:
	return Vector3(BED.x * -_corner, BED.y, BED.z)


func _survey() -> void:
	seen = true
	_tell("볕이 잘 드는 빈터다. 경비병 로타르가 맡아 둔 마을 땅이라고 적혀 있다.")


## 로타르에게 값을 치렀다
func own() -> void:
	seen = true
	_mine = true
	_refresh()


func _mark_plot() -> void:
	for at: Vector2 in [Vector2(-4.0, 3.2), Vector2(4.0, 3.2), Vector2(4.0, -3.2), Vector2(-4.0, -3.2)]:
		var stake := HouseModel.piece("stake")
		stake.position = _on_ground(at, 0.0)
		stake.add_to_group("plot_stakes")
		add_child(stake)
	var block := HouseModel.piece("block")
	block.position = _on_ground(BLOCK, -0.02)
	add_child(block)
	_axe = HouseModel.piece("axe")
	var tilt := Basis.from_euler(Vector3(deg_to_rad(-32), deg_to_rad(40), 0))
	_axe.transform = Transform3D(tilt, _on_ground(BLOCK, 0.0) + Vector3(0, 0.50, 0) - tilt * Vector3(0, -0.10, -0.53))
	add_child(_axe)
	var heap := HouseModel.piece("heap")
	heap.position = _on_ground(HEAP, 0.0)
	add_child(heap)
	_pile.position = _on_ground(PILE, 0.0)
	add_child(_pile)


func _refresh() -> void:
	_axe.visible = not _mine or not _on
	for stake: Node3D in get_tree().get_nodes_in_group("plot_stakes"):
		stake.visible = not _done.has("floor")
	for log_ in _pile.get_children():
		log_.queue_free()
	var rows := [5, 4, 3, 2, 1]
	var left := mini(_logs, 15)
	for row in rows.size():
		for k in mini(rows[row], left):
			var log_ := HouseModel.piece("cut")
			log_.position = Vector3((k - (rows[row] - 1) * 0.5) * 0.245, 0.11 + row * 0.205, 0.04 * sin(k * 2.3 + row))
			log_.rotation = Vector3(0, PI / 2 + 0.03 * sin(k * 5.1 + row), 0)
			_pile.add_child(log_)
		left -= rows[row]
		if left <= 0:
			break
	if is_finished() and home == null:
		_move_in()


# ---------------------------------------------------------------- 나르기

## 짐을 새로 안아 든다
func take_up(kind: String, at: Vector3) -> void:
	if _load != null and not _carried:       # 던져둔 짐은 있던 자리에 남지 않고 더미로 옮겨진 것으로 한다
		_store(_load.kind)
		_load.queue_free()
	_load = Load.new(kind)
	add_child(_load)
	_load.global_position = at
	_lift()


func _lift() -> void:
	if _carried or _load == null:
		return
	_carried = true
	_load.lift(_player())
	_goal.position = _on_ground(PILE if _load.kind == "logs" else Vector2(0, 0), 0.5)


func _is_near_goal() -> bool:
	if not _carried:
		return false
	var here := to_local(_player().global_position)
	return Vector2(here.x, here.z).distance_to(PILE) < 2.6 if _load.kind == "logs" else absf(here.x) < HouseModel.LONG + 1.6 and absf(here.z) < HouseModel.WIDE + 1.6


func put_down() -> void:
	if not _carried:
		return
	_carried = false
	var player := _player()
	_load.put_down(self, ground(self, player.global_position - player.global_basis.z * 0.75))
	_start.global_position = player.global_position - player.global_basis.z * 0.75 + Vector3(0, 0.3, 0)


func _store(kind: String) -> void:
	if kind == "logs":
		_logs += Felling.PER
	else:
		_stones = mini(_stones + 1, STONES)
		model.build("base", float(_stones) / STONES)


func _deliver() -> void:
	if not _carried:
		return
	_carried = false
	var kind := _load.kind
	var player := _player()
	var to := to_global(_goal.position) if kind == "logs" else player.global_position - player.global_basis.z * 0.8
	_load.put_down(self, ground(self, to))
	var gone := _load
	_load = null
	await get_tree().create_timer(0.45).timeout
	Felling.play(self, "axe_3" if kind == "logs" else "stone_%d" % randi_range(1, 3), gone.global_position, -6.0)
	gone.queue_free()
	_store(kind)
	_refresh()
	if kind == "logs":
		_tell("통나무 %d" % _logs)
	elif _stones < STONES:
		_tell("주춧돌을 놓았다. (%d/%d)" % [_stones, STONES])
	else:
		_tell("주춧돌을 다 놓았다. 이제 통나무로 마루를 깔 차례다.")


# ---------------------------------------------------------------- 짓기

func _work_label() -> String:
	if not _mine or _on or _player().is_holding() or is_finished() and _logs == 0:
		return ""
	return "집 짓기"


func start() -> void:
	if _on:
		return
	_on = true
	Spot.hushed = true
	_player().arranging = true
	_player().hide_hand(true)
	get_tree().call_group("beside_choices", "make_room", true)
	_screen.visible = true
	_shown = ""


func stop() -> void:
	if not _on or _busy:
		return
	_on = false
	_slot = -1
	_ghost.visible = false
	Spot.hushed = false
	_player().arranging = false
	_player().hide_hand(false)
	get_tree().call_group("beside_choices", "make_room", false)
	_screen.visible = false


## 수첩에 적을 다음 할 일. 다 지었거나 내 터가 아니면 비어 있다
func todo() -> String:
	if not _mine or is_finished():
		return ""
	var next := _next()
	if next == "base":
		return "빈터 옆의 돌무더기에서 돌을 날라 주춧돌을 놓는다. (%d/%d)" % [_stones, STONES]
	if next == "walls":
		return "벽을 두르고 문을 하나 단다. 벽마다 통나무가 든다. 지금 쌓아 둔 통나무는 %d개." % _logs
	var part: Array = PARTS.get(next, ["지붕 올리기", 6])
	return "%s: 통나무 %d개가 든다. 지금 %d개 있다. 나무는 도끼를 들고 숲에서 벤다." % [part[0], part[1], _logs]


## 다음에 지을 것
func _next() -> String:
	if _stones < STONES:
		return "base"
	for what: String in ["floor", "frame"]:
		if not _done.has(what):
			return what
	if _done.has("roof"):
		return "" if _done.has("bed") else "bed"
	return "walls" if not _can_roof() else "roof"


func _count(kind: String) -> int:
	var sum := 0
	for i in HouseModel.SLOTS:
		sum += int(model.wall(i) == kind)
	return sum


func _can_roof() -> bool:
	return _count("") == 0 and _count("door") == 1


func _process(_delta: float) -> void:
	var player := _player()
	if player == null:
		return
	if _carried and player.wounds.fallen:
		put_down()
	var now := Place.of(player.global_position)
	if now != _place:
		_place = now
		_muffle()
	if not _on:
		return
	var here := to_local(player.global_position)
	if player.wounds.fallen or Vector2(here.x, here.z).length() > 14.0:
		_busy = false
		stop()
		return
	if _busy:
		return
	var step := _next()
	_slot = _find_slot() if step in ["walls", "roof"] else -1
	_show_ghost()
	_offer(step)


## 바라보는 벽의 칸. 안에서도 밖에서도 고를 수 있다
func _find_slot() -> int:
	var camera: Camera3D = _player().camera()
	var from := to_local(camera.global_position)
	var way := (global_basis.inverse() * -camera.global_basis.z).normalized()
	var best := -1
	var nearest := REACH
	for i in HouseModel.SLOTS:
		var into := HouseModel.slot(i).affine_inverse()
		var eye := into * from
		var look := into.basis * way
		if absf(look.z) < 0.05:
			continue
		var t := -eye.z / look.z
		var hit := eye + look * t
		if t > 0.2 and t < nearest and absf(hit.x) < 0.8 and hit.y > -0.4 and hit.y < 2.5:
			nearest = t
			best = i
	return best


func _show_ghost() -> void:
	_ghost.visible = _slot >= 0
	if _slot >= 0:
		_ghost.transform = HouseModel.slot(_slot) * Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0))


func _offer(step: String) -> void:
	var found := []
	var hint := ""
	match step:
		"base":
			hint = "주춧돌 %d/%d. 무더기에서 돌을 날라 오자" % [_stones, STONES]
		"":
			hint = "집이 다 되었다. 문을 열고 들어가 보자"
		"walls", "roof":
			var left := _count("")
			hint = "벽을 세울 칸을 바라보기 (남은 칸 %d)" % left if step == "walls" and left > 0 else "문이 하나 있어야 한다. 벽을 헐고 문을 달자" if step == "walls" else "지붕을 올리면 벽을 더 고칠 수 없다"
			if _slot >= 0:
				if model.wall(_slot) == "":
					for kind: String in WALLS:
						if kind == "door" and _count("door") > 0 or kind == "window" and _count("window") >= MOST_WINDOWS:
							continue
						found.append([kind, "%s (통나무 1)" % WALLS[kind]])
				else:
					found.append(["clear", "헐기"])
			if step == "roof":
				found.append(["roof", "%s (통나무 %d)" % PARTS.roof])
		_:
			found.append([step, "%s (통나무 %d)" % PARTS[step]])
			hint = {"floor": "주춧돌 위에 마루를 깐다", "frame": "마루 둘레에 기둥을 세운다", "bed": "안쪽 구석에 침대를 놓는다"}[step]
	hint += "\n통나무 %d" % _logs
	if _hint.text != hint:
		_hint.text = hint
		_hint.reset_size()
	var now := str(found)
	if now == _shown:
		return
	_shown = now
	for child in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	for one: Array in found:
		_button(one[1], _make.bind(one[0]))
	_button("그만하기", stop)


func _button(text: String, act: Callable) -> void:
	var button := UiStyle.button(text)
	button.custom_minimum_size = Vector2(190, 46)
	button.pressed.connect(act)
	_actions.add_child(button)


func _make(what: String) -> void:
	if _busy:
		return
	if what == "clear":
		model.set_wall(_slot, "")
		_logs += 1
		Felling.play(self, "axe_2", _ghost.global_position, -5.0)
		_refresh()
		return
	var cost: int = PARTS[what][1] if PARTS.has(what) else 1
	if _logs < cost:
		_tell("통나무가 모자란다. (%d/%d)" % [_logs, cost])
		return
	_logs -= cost
	_refresh()
	_busy = true
	for child: Button in _actions.get_children():
		child.disabled = true
	var slot := _slot
	var time := {"floor": 3.4, "frame": 3.0, "roof": 5.2, "bed": 1.6}.get(what, 1.5) as float
	if what == "bed":
		_make_bed()
	var raise := create_tween()
	raise.tween_method(func(t: float) -> void:
		if what in WALLS:
			model.set_wall(slot, what, t)
		elif what == "bed":
			HouseModel.show_built(_bed, t)
		else:
			model.build(what, t), 0.0, 1.0, time)
	_hammer(time, to_global(HouseModel.slot(slot).origin + Vector3(0, 1, 0)) if what in WALLS else global_position + Vector3(0, 1, 0))
	await raise.finished
	if PARTS.has(what):
		_done[what] = true
	_busy = false
	_shown = ""
	if what == "door":
		model.door.moved.connect(_muffle)
	_refresh()
	match what:
		"frame": _tell("기둥이 섰다. 칸마다 벽과 창과 문을 고르자.")
		"roof": _tell("지붕까지 올렸다. 비를 피할 내 집이 생겼다.")
		"bed":
			stop()
			_tell("침대를 짰다. 이제 여기서 잘 수 있다.")
			Memory.save()


func _hammer(time: float, at: Vector3) -> void:
	var gone := 0.0
	while gone < time - 0.1:
		var wait := randf_range(0.20, 0.42)
		Felling.play(self, "hammer_%d" % randi_range(1, 3), at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), -5.0)
		Input.vibrate_handheld(18)
		gone += wait
		await get_tree().create_timer(wait).timeout


func _make_bed() -> void:
	if _bed != null:
		return
	# 문이 난 구석을 피한다
	for i: int in [7, 8, 9]:
		if model.wall(i) == "door":
			_corner = 1.0
	_bed = HouseModel.piece("bed")
	_bed.position = bed_place()
	add_child(_bed)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.05, 0.7, 2.05)
	shape.position.y = 0.35
	body.add_child(shape)
	_bed.add_child(body)
	var rest := Room.new()
	rest.is_inn = false
	rest.middle = Vector3(0, 0.6, 0)
	rest.pillow = Vector3(0, 0, -0.72)
	rest.bedside = Vector3(-_corner * 0.98, 0.05, 0.25)
	rest.window = Vector3(-_corner * 1.5, 1.4, 3.0)
	rest.gaze = Vector3(-_corner * 0.45, 0.30, 1.0)
	_bed.add_child(rest)


## 핀이 궤짝과 상과 걸상을 들여놓는다. 여관의 궤짝에 넣어 둔 물건도 여기서 꺼낼 수 있다
func _move_in() -> void:
	home = Cabin.new(self)
	add_child.call_deferred(home)


## 벽이 바깥의 소리를 막는다
func _muffle() -> void:
	var shut := model.door == null or model.door.openness < 0.3
	get_tree().call_group("outside", "tell", "cabin", false, (0.6 if shut else 0.25) if _place == "cabin" else 0.0)


# ---------------------------------------------------------------- 화면

func _build_screen() -> void:
	_screen.layer = 9
	_screen.visible = false
	_actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_actions.grow_vertical = Control.GROW_DIRECTION_BOTH
	_actions.offset_right = -UiStyle.MARGIN
	_actions.offset_left = -UiStyle.MARGIN - 190
	_actions.add_theme_constant_override("separation", 8)
	_screen.add_child(_actions)
	_hint = UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	var backing := UiStyle.panel(0.5)
	backing.border_color.a = 0.0
	backing.content_margin_top = 6
	backing.content_margin_bottom = 6
	_hint.add_theme_stylebox_override("normal", backing)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 18
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.add_child(_hint)
	add_child(_screen)
	var plane := QuadMesh.new()
	plane.size = Vector2(1.4, 2.2)
	_ghost.mesh = plane
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.albedo_color = Color(1.0, 0.80, 0.42, 0.16)
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ghost.material_override = gold
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)
