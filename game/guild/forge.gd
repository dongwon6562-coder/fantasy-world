class_name Forge
extends Node3D
## 하겐의 대장간에서 내 손으로 쇠를 벼린다. 풀무를 당겨 쇠를 달구고, 노랗게 달아올랐을 때 꺼내, 하겐이 잡아 준 쇠의 두꺼운 곳을 골라 두드린다.
## 식은 쇠나 이미 얇은 곳을 치면 솜씨가 떨어진다. 어떤 장비가 되는지는 Gear, 대장간의 자리는 art/lower가 정한다.

const COALS := Vector3(40.14, 0.43, 18.27)      ## 쇠끝을 묻는 숯불
const ANVIL := Vector3(41.29, 0.333, 20.07)     ## 모루의 윗면
## 때마다 [내가 서는 곳, 보는 곳, 눈높이, 화면을 당기는 정도], 하겐이 서는 곳
const VIEWS := {"heat": [Vector3(41.12, 0, 19.62), Vector3(40.24, 0.46, 18.42), 1.46, 0.84], "strike": [Vector3(41.36, 0, 20.96), Vector3(41.29, 0.40, 20.05), 1.50, 0.76]}
const ASIDE := Vector3(41.98, 0, 20.35)         ## 화로에서 모루로 갈 때 모루를 돌아가는 자리
const STANDS := {"heat": Vector3(39.86, 0, 19.36), "strike": Vector3(41.14, 0, 19.34)}
const PLACES := 4                ## 두드릴 자리
const THIN := 0.44               ## 이보다 얇아지면 다 된 것이다
const BLOW := 0.20               ## 제대로 한 번 쳤을 때 얇아지는 만큼
const SOFT := 0.56               ## 이보다 뜨거워야 잘 펴진다
const STIFF := 0.36              ## 이보다 식으면 갈라진다
const BURN := 0.98               ## 이보다 뜨거우면 쇠가 탄다
const READY := 0.72              ## 노랗다
const COOL := 0.052              ## 모루 위에서 1초에 식는 만큼
const BAR := Vector3(0.30, 0.030, 0.036)
const SLAB := Vector3(0.27, 0.024, 0.115)       ## 방패와 갑옷에 댈 쇠판
const JAW := 0.42                ## 집게의 손잡이에서 쇠를 무는 데까지
## 망치의 자세: 모루의 맞을 자리에서 본 [손의 자리, 망치 머리가 있는 자리]
const REST := [Vector3(0.30, 0.10, 0.42), Vector3(0.16, 0.22, 0.17)]
const RAISED := [Vector3(0.46, 0.34, 0.36), Vector3(0.44, 0.66, 0.40)]
const STRUCK := [Vector3(0.10, 0.100, 0.255), Vector3(0.0, 0.070, 0.0)]
const SHOULDER := Vector3(0.62, -0.34, 0.20)    ## 눈에서 본 팔이 오는 쪽. 소매 끝이 보이지 않을 만큼 옆이다
const PULL_REST := Vector3(0.12, 0.13, -0.60)
const PULL_DOWN := Vector3(0.11, -0.10, -0.54)

var what := ""                   ## 벼리는 것. 비었으면 쉬는 중
var state := ""                  ## heat 달구기, strike 두드리기, move 자리 옮기기, done 다 됐다
var heat := 0.0
var thick := [1.0, 1.0, 1.0, 1.0]
var faults := 0.0                ## 잘못한 만큼. 솜씨에서 뺀다

var _hagen: Node3D
var _body: PersonBody
var _talk: PersonTalk
var _errand: ResidentErrand
var _draft := 0.0                # 풀무가 보낸 바람
var _pull := 0.0                 # 손잡이를 당긴 정도
var _busy := false               # 망치가 움직이는 중
var _place := 0                  # 모루 위에 올린 자리
var _slide := 0.0                # 쇠를 밀고 당긴 거리
var _spoken := {}
var _quiet := 0.0
var _blank := MeshInstance3D.new()
var _look: ShaderMaterial
var _tongs: Node3D
var _maul := Node3D.new()
var _fist: Node3D                # 망치를 쥔 팔
var _handle := Node3D.new()
var _light := OmniLight3D.new()
var _sparks := CPUParticles3D.new()
var _better := false             # 전에 벼린 것보다 낫다
var _show: Node3D                # 다 된 물건
var _sound := AudioStreamPlayer3D.new()
var _screen := CanvasLayer.new()
var _dark := ColorRect.new()
var _hint: Label
var _pump: Button
var _take: Button
var _quit: Button
var _page: GearPage
var _pose: Array = REST


func _ready() -> void:
	add_to_group("forge")
	_look = ShaderMaterial.new()
	_look.shader = load("res://guild/shaders/blank.gdshader")
	_blank.mesh = _bar()
	_blank.material_override = _look
	_light.light_color = Color(1.0, 0.46, 0.14)
	_light.omni_range = 2.2
	_light.omni_attenuation = 1.3
	_sound.unit_size = 5.0
	_build_sparks()
	for thing: Node3D in [_blank, _light, _maul, _handle, _sound]:
		add_child(thing)
		thing.visible = false
	_build_screen()


func is_busy() -> bool:
	return what != ""


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


## 무엇을 만들지 고르는 쪽을 펼친다
func open_page(talk: PersonTalk) -> void:
	_talk = talk
	if _page == null:
		_page = GearPage.new()
		add_child(_page)
		_page.chosen.connect(start)
	_page.open("make")


# ---------------------------------------------------------------- 들고 나기

func start(thing: String) -> void:
	if what != "" or not Gear.spend(thing):
		return
	what = thing
	Gear.making = thing
	heat = 0.12
	thick = [1.0, 1.0, 1.0, 1.0]
	faults = 0.0
	_spoken = {}
	_hagen = _talk.owner
	_body = _hagen.get_node("Body")
	_errand = _hagen.get_node("Errand")
	_errand._going = false
	_errand.doing = "forge"
	_errand._stay = 9999.0
	if _errand.work_tool != null:
		_errand.work_tool.set_process(false)
		for tool: Node3D in _errand.work_tool._held.values():
			tool.visible = false
	Spot.hushed = true
	_player().hide_hand(true)
	get_tree().call_group("beside_choices", "make_room", true)
	if _tongs == null:
		_make_tools()
	_look.set_shader_parameter("size", BAR if Gear.KINDS[what].slot == "sword" else SLAB)
	_begin()


## 눈을 한 번 깜박이는 사이에 저마다 제자리에 선다
func _begin() -> void:
	state = "move"
	_dark.visible = true
	await create_tween().tween_property(_dark, "color:a", 1.0, 0.25).finished
	if what == "":
		return
	var way := COALS - STANDS.heat as Vector3
	_errand._going = false
	_body.walk.stop()
	_body.walk.stand_at(Vector3(STANDS.heat.x, _hagen.global_position.y, STANDS.heat.z), atan2(way.x, way.z))
	_errand._look_at = Vector3(COALS.x, 0, COALS.z)
	_place_blank()
	for thing: Node3D in [_blank, _light, _tongs]:
		thing.visible = true
	_view("heat", VIEWS.heat[0], 0.05)
	_screen.visible = true
	_to_fire()
	await get_tree().create_timer(0.35).timeout
	await create_tween().tween_property(_dark, "color:a", 0.0, 0.5).finished
	_dark.visible = false


## 쇠끝을 숯불에 묻는다
func _place_blank() -> void:
	var way := ((Vector3(COALS.x, 0, COALS.z) - Vector3(_hagen.global_position.x, 0, _hagen.global_position.z)).normalized() + Vector3(0, -0.10, 0)).normalized()
	_blank.global_transform = Transform3D(_along(way), COALS - way * 0.24)


## 그만둔다. 낸 것은 돌려받는다
func give_up() -> void:
	if what == "" or state in ["done", "quench"]:
		return
	for item: String in Gear.KINDS[what].needs:
		Gear.put(item, Gear.KINDS[what].needs[item])
	Purse.gain(Gear.KINDS[what].price)
	_leave()


func _leave() -> void:
	what = ""
	Gear.making = ""
	state = ""
	_busy = false
	for thing: Node3D in [_blank, _light, _tongs, _maul, _handle]:
		thing.visible = false
	if _show != null:
		_show.queue_free()
		_show = null
	_screen.visible = false
	_body.grasp.erase("right")
	if _errand.work_tool != null:
		_errand.work_tool.set_process(true)
	if _errand.doing == "forge":
		_errand._visit(0)
	Spot.hushed = false
	var player := _player()
	player.zoom = 1.0
	player.hide_hand(false)
	get_tree().call_group("beside_choices", "make_room", false)
	player.leave_work()


func _to_fire() -> void:
	state = "move"
	_maul.visible = false
	_refresh()
	_stand("heat")
	if _player().global_position.distance_to(VIEWS.strike[0]) < 0.6:
		_view("heat", ASIDE, 0.5)
		await get_tree().create_timer(0.5).timeout
	_view("heat", VIEWS.heat[0], 0.7)
	await get_tree().create_timer(0.8).timeout
	if what == "":
		return
	state = "heat"
	_draft = 0.0
	_handle.visible = true
	_say("fg_pull" if not _spoken.has("fg_pull") else "fg_red")
	_refresh()


func _to_anvil() -> void:
	state = "move"
	_handle.visible = false
	_refresh()
	_stand("strike")
	_view("strike", ASIDE, 0.55)
	await get_tree().create_timer(0.55).timeout
	_view("strike", VIEWS.strike[0], 0.55)
	await get_tree().create_timer(0.65).timeout
	if what == "":
		return
	state = "strike"
	_place = thick.find(thick.max())
	_pose = REST
	_maul.visible = true
	_say("fg_hit", true)
	_refresh()


func _view(name: String, at: Vector3, time: float) -> void:
	var view: Array = VIEWS[name]
	_player().work_at(at, view[1], view[2] + minf(_ground() - _player().global_position.y, 0.3), time)
	_player().zoom = view[3]


func _ground() -> float:
	return _hagen.global_position.y


func _stand(name: String) -> void:
	var goal: Vector3 = COALS if name == "heat" else ANVIL
	_errand._go([STANDS[name]] as Array[Vector3], Vector3(goal.x, 0, goal.z))


# ---------------------------------------------------------------- 매 프레임

func _process(delta: float) -> void:
	if what == "":
		return
	if _errand.doing != "forge" or _talk.harm.is_out():      # 하겐이 자리를 떠났다
		give_up()
		return
	_talk._close_wait = 20.0
	_quiet += delta
	_pull = move_toward(_pull, 0.0, delta / 0.75)
	_draft = move_toward(_draft, 0.0, delta * 0.55)
	match state:
		"heat":
			var goal := 0.44 + 0.72 * smoothstep(0.0, 1.0, _draft)      # 바람이 없으면 검붉은 데서 멈춘다
			heat = lerpf(heat, goal, 1.0 - exp(-(0.30 if goal > heat else 0.07) * delta))
			if heat > BURN:
				faults += delta * 0.10
				if fmod(_quiet, 0.35) < delta:
					_burst(_tip(), 10, 1.6)
					_play("res://guild/sounds/sizzle.ogg", _tip(), -4.0)
				_say("fg_burn")
			elif heat > READY:
				_say("fg_now")
			_take.disabled = heat < SOFT
		"strike", "move":
			heat = maxf(heat - COOL * lerpf(1.0, 0.85, Life.ease_of("forge")) * (0.75 if Life.has("forge", 1) else 1.0) * delta * (1.0 if state == "strike" else 0.4), 0.0)
			if state == "strike" and heat < STIFF and not _busy:
				_reheat()
	if state in ["heat", "strike", "move"]:
		_hold(delta)
	_look.set_shader_parameter("heat", heat)
	_look.set_shader_parameter("thick", Vector4(thick[0], thick[1], thick[2], thick[3]))
	_look.set_shader_parameter("flash", maxf(float(_look.get_shader_parameter("flash") if _look.get_shader_parameter("flash") != null else 0.0) - delta * 5.0, 0.0))
	if state != "done":
		_light.global_position = _blank.global_transform * Vector3(0.18, 0.10, 0)
	_light.light_energy = 0.9 if state == "done" else 2.6 * smoothstep(0.30, 0.95, heat)
	get_tree().call_group("lower", "fan", _draft)
	var camera: Camera3D = _player().camera()
	if _handle.visible:
		var down := smoothstep(0.0, 1.0, sin(minf(_pull, 1.0) * PI))
		_handle.global_transform = camera.global_transform * Transform3D(Basis.from_euler(Vector3(-0.10, 0.18, 0.05)), PULL_REST.lerp(PULL_DOWN, down))
	if _maul.visible:
		_maul.global_transform = _swing_at(_pose)
		_reach_from(camera.global_position + _player().global_basis * SHOULDER)


## 하겐의 손과 집게, 그가 잡은 쇠
func _hold(delta: float) -> void:
	var front := _hagen.global_position
	var goal: Transform3D
	if state == "heat" or (state == "move" and not _maul.visible and _errand._look_at.z < 19.0):
		var way := (Vector3(COALS.x, 0, COALS.z) - Vector3(front.x, 0, front.z)).normalized()
		var dip := (way + Vector3(0, -0.10, 0)).normalized()
		goal = Transform3D(_along(dip), COALS - dip * 0.24)
	else:
		_slide = lerpf(_slide, _offset(_place), 1.0 - exp(-14.0 * delta))
		var way := Vector3(0.80, 0, 0.60)
		goal = Transform3D(_along(way), ANVIL - way * _slide)
	if state == "move":              # 걷는 동안에는 천천히 옮긴다
		_blank.global_transform = _blank.global_transform.interpolate_with(goal, 1.0 - exp(-5.0 * delta))
	else:
		_blank.global_transform = _blank.global_transform.interpolate_with(goal, 1.0 - exp(-16.0 * delta))
	var jaw := _blank.global_transform * Vector3(0.02, 0.012, 0)
	var skeleton: Transform3D = _body.skeleton.global_transform.orthonormalized()
	var side := skeleton.basis.x      # 모형의 왼쪽
	var wrist := jaw - _blank.global_basis.x.normalized() * JAW + Vector3(0, 0.13, 0) - side * 0.03
	var along := (jaw - wrist).normalized()
	_body.grasp.right = {at = skeleton.affine_inverse() * wrist, along = skeleton.basis.inverse() * along, much = 1.0}
	if _body.grasp.right.has("held_at"):
		wrist = skeleton * _body.grasp.right.held_at
	along = (jaw - wrist).normalized()
	_tongs.global_transform = Transform3D(Basis.looking_at(-along, Vector3.UP), jaw - along * JAW)


## x가 way를 향하는 틀
func _along(way: Vector3) -> Basis:
	var side := way.cross(Vector3.UP).normalized()
	return Basis(way, side.cross(way), side)


## 집게가 문 끝에서 그 자리까지의 거리
func _offset(place: int) -> float:
	return (place + 0.5) / PLACES * _long()


func _long() -> float:
	var size: Vector3 = _look.get_shader_parameter("size")
	return size.x * (1.0 + 0.55 * (1.0 - (thick[0] + thick[1] + thick[2] + thick[3]) / 4.0))


func _tip() -> Vector3:
	return _blank.global_transform * Vector3(_long() * 0.85, 0.02, 0)


# ---------------------------------------------------------------- 하는 일

func pump() -> void:
	if state != "heat" or _pull > 0.35:
		return
	_pull = 1.0
	_draft = minf(_draft + 0.42, 1.0)
	_play("res://guild/sounds/pump_%d.ogg" % randi_range(1, 2), COALS, 0.0)
	Input.vibrate_handheld(20)
	_burst(COALS + Vector3(0, 0.05, 0), 9, 0.9)


func take_out() -> void:
	if state == "heat" and heat >= SOFT:
		_to_anvil()


## 화면에서 짚은 곳에 가장 가까운 자리를 두드린다
func _unhandled_input(event: InputEvent) -> void:
	if state != "strike" or not (event is InputEventScreenTouch and event.pressed):
		return
	var camera: Camera3D = _player().camera()
	var best := -1
	var least := 90.0
	for i in PLACES:
		var gap := camera.unproject_position(_blank.global_transform * Vector3(_offset(i), 0.02, 0)).distance_to(event.position)
		if gap < least:
			least = gap
			best = i
	if best >= 0:
		get_viewport().set_input_as_handled()
		strike(best)


## 다 식었다. 다시 화로로 간다
func _reheat() -> void:
	_say("fg_cold", true)
	_to_fire()


func strike(place: int) -> void:
	if state != "strike" or _busy:
		return
	if heat < STIFF:
		_reheat()
		return
	_busy = true
	_place = place
	var swing := create_tween()
	swing.tween_method(func(t: float) -> void: _pose = _mix(REST, RAISED, t), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	swing.tween_method(func(t: float) -> void: _pose = _mix(RAISED, STRUCK, t), 0.0, 1.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await swing.finished
	if what == "":
		return
	_land(place)
	var back := create_tween()
	back.tween_method(func(t: float) -> void: _pose = _mix(STRUCK, REST, t), 0.0, 1.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await back.finished
	_busy = false
	if what != "" and thick.max() <= THIN:
		_quench()


func _land(place: int) -> void:
	var at := ANVIL + Vector3(0, 0.02, 0)
	var soft := heat >= SOFT
	var player := _player()
	player.jolt(Vector3(-0.012, 0, 0.006), Vector3.ZERO)
	player.quake(0.003)
	Input.vibrate_handheld(45 if soft else 80)
	if thick[place] <= THIN:         # 이미 얇은 곳
		faults += 0.09 * _slip()
		thick[place] = maxf(thick[place] - 0.05, 0.28)
		_play("res://guild/sounds/clang_%d.ogg" % randi_range(1, 2), at, -2.0)
		_say("fg_thin")
	elif heat < STIFF + 0.03:
		faults += 0.07 * _slip()
		_play("res://guild/sounds/clang_%d.ogg" % randi_range(1, 2), at, -2.0)
	else:
		thick[place] = maxf(thick[place] - BLOW * (1.3 if Life.has("forge", 4) else 1.0) * (1.0 if soft else 0.55), 0.36)
		heat -= 0.006
		if soft:
			Life.practise("forge", 0.12)
		_play("res://people/sounds/anvil_%d.ogg" % randi_range(1, 4), at, 0.0)
		if soft and _quiet > 5.0:
			_say("fg_good")
	_look.set_shader_parameter("flash", 1.0 if soft else 0.3)
	_look.set_shader_parameter("hit", (place + 0.5) / PLACES)
	_burst(at, 26 if soft else 8, 2.4 if soft else 1.4)


## 잘못 두드린 것이 흠으로 남는 만큼
func _slip() -> float:
	return lerpf(1.0, 0.8, Life.ease_of("forge")) * (0.6 if Life.has("forge", 2) else 1.0)


## 0 쓸 만한, 1 잘 벼린, 2 빼어난
func fine() -> int:
	return 2 if faults < 0.10 or Life.has("forge", 5) else 1 if faults < 0.38 else 0


func _quench() -> void:
	state = "quench"
	_refresh()
	_say("fg_quench", true)
	await get_tree().create_timer(1.3).timeout
	if what == "":
		return
	_play("res://guild/sounds/quench.ogg", ANVIL, 2.0)
	Village.black_out("쇠를 물에 담그고, 하겐과 함께 갈고 맞추었다.", _reveal)
	while Village.locking:
		await get_tree().process_frame
	if what != "":
		_say("fg_done_" + "abc"[fine()], true)
		_refresh()


## 다 된 것을 모루 위에 놓는다
func _reveal() -> void:
	state = "done"
	_better = not Gear.owned.has(what) or Gear.owned[what].fine < fine()
	Gear.receive(what, fine())      # 받아 들기 전에 게임이 꺼져도 남는다
	Gear.making = ""
	Bonds.add("hagen", "trade")
	Life.practise("forge", 2.0 + fine())
	if Life.has("forge", 3):
		Gear.put("scrap", 2)
	get_tree().call_group("notebook", "learn", "forge")
	for thing: Node3D in [_blank, _light, _tongs, _maul]:
		thing.visible = false
	_body.grasp.erase("right")
	_hagen.get_node("Body").walk.face(_player().global_position)
	_errand._look_at = _player().global_position
	var slot: String = Gear.KINDS[what].slot
	_show = Suit.make(what) if slot == "armor" else Arms.make(what)
	add_child(_show)
	if slot == "sword":
		_show.global_transform = lay(what)
	elif slot == "shield":
		_show.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28)), ANVIL + Vector3(0, 0.36, 0.02))
	else:
		_show.global_transform = Transform3D(Basis(Vector3.UP, 0.25), Vector3(ANVIL.x, _ground() - 0.18, ANVIL.z - 0.40))
	_light.visible = true
	_light.global_position = ANVIL + Vector3(0.25, 0.75, 0.55)
	_player().zoom = 0.94 * wide(what) if slot == "sword" else 0.80
	var look := ANVIL + Vector3(0, {"sword": 0.02, "shield": 0.30, "armor": 0.60}[slot], 0)
	_player().work_at(VIEWS.strike[0], look, VIEWS.strike[2], 0.1)


## 다 된 무기를 모루 위에 가로로 눕힌 자리. 긴 것은 가운데가 모루에 오게 한다
func lay(weapon: String) -> Transform3D:
	var turned := Basis(Vector3.UP, deg_to_rad(68)) * Basis(Vector3.BACK, PI / 2.0)
	var span := Arms.span(weapon)
	if span.y - span.x < 1.1 and span.y > 0.7:
		return Transform3D(turned, ANVIL + Vector3(-0.50, 0.022, -0.14))
	return Transform3D(turned, ANVIL + Vector3(0, 0.030, 0) - turned.z * (span.x + span.y) * 0.5)


## 긴 무기는 화면에 다 들어오게 물러나고, 짧은 것은 다가가 본다
func wide(weapon: String) -> float:
	var span := Arms.span(weapon)
	return clampf((span.y - span.x) / 1.15, 0.7, 1.25)


func receive() -> void:
	if state != "done":
		return
	var made := what
	_leave()
	get_tree().call_group("notice", "tell", "%s %s." % [PersonHarm.with(Gear.title(made), "을", "를"), {"sword": "등에 멨다" if Handling.of(made).hand == "two" else "허리에 찼다", "shield": "등에 멨다", "armor": "입었다"}[Gear.KINDS[made].slot]] if _better else "전에 벼린 것이 더 낫다. 그대로 쓰기로 했다.")
	_talk.murmur("fg_give_0", true)


## 같은 말은 때마다 한 번만 한다. now면 하던 말을 끊는다
func _say(line: String, now := false) -> void:
	if (_spoken.has(line) and not now) or (_quiet < 1.2 and not now):
		return
	if now:
		_body.hush()
	elif _body.is_talking():
		return
	_spoken[line] = true
	if line in ["fg_good", "fg_thin", "fg_burn"]:      # 다시 할 수 있는 말
		_spoken.erase(line)
	if line in ["fg_thin", "fg_burn"] and _quiet < 4.0:
		return
	_quiet = 0.0
	_talk.murmur(line + "_0", true)


# ---------------------------------------------------------------- 모양

func _make_tools() -> void:
	_tongs = Arms.make("tongs")
	add_child(_tongs)
	var maul := Arms.make("maul")
	maul.rotation.y = PI
	_maul.add_child(maul)
	_fist = _arm()
	_maul.add_child(_fist)
	var pull := Arms.make("pull")
	pull.rotation.y = PI / 2.0
	_handle.add_child(pull)
	var hand := _arm()
	var back := Vector3(0, -0.80, 0.60)
	hand.basis = Basis(Vector3.LEFT.cross(back), Vector3.LEFT, back)
	hand.position = -(hand.basis * Kitchen.GRIP)
	_handle.add_child(hand)
	for tool: Node3D in [_maul, _handle, _tongs]:
		for mesh: GeometryInstance3D in tool.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _arm() -> Node3D:
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "grip")
	return arm


func _mix(from: Array, to: Array, t: float) -> Array:
	return [from[0].lerp(to[0], t), from[1].lerp(to[1], t)]


## 손과 머리의 자리로 망치를 세운다. 망치는 -z로 뻗고 머리는 손에서 0.272 앞에 있다
func _swing_at(pose: Array) -> Transform3D:
	var top := ANVIL + Vector3(0, (_look.get_shader_parameter("size") as Vector3).y * thick[_place], 0)
	var way: Vector3 = (pose[1] - pose[0]).normalized()
	var up := (Vector3.UP - way * way.dot(Vector3.UP)).normalized()
	var side := way.cross(up)
	return Transform3D(Basis(side, up, -way), top + pose[1] - way * 0.272)


## 망치를 쥔 팔이 늘 내 어깨에서 뻗어 오게 돌린다
func _reach_from(shoulder: Vector3) -> void:
	var way := -_maul.global_basis.z
	var hand := _maul.global_transform * Vector3(0, 0, 0.05)
	var back := (shoulder - hand).normalized()
	back = (back - way * back.dot(way) * 0.8).normalized()      # 손목은 조금만 꺾인다
	var along := (-way + back * way.dot(back)).normalized()
	_fist.global_basis = Basis(along.cross(back), along, back)
	_fist.global_position = hand - _fist.global_basis * Kitchen.GRIP


## 길이와 두께와 너비가 1인 막대. x로 뻗고 바닥이 0이다
func _bar() -> ArrayMesh:
	var around: Array[Vector2] = []
	for corner: Array in [[0.5, 1.0, 0.0], [-0.5, 1.0, 90.0], [-0.5, 0.0, 180.0], [0.5, 0.0, 270.0]]:
		for k in 4:
			var a := deg_to_rad(corner[2] + k * 30.0)
			around.append(Vector2(corner[0] - 0.14 * signf(corner[0]) + 0.14 * cos(a), corner[1] - 0.22 * (1.0 if corner[1] > 0.5 else -1.0) + 0.22 * sin(a)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := around.size()
	var rows := 49
	for i in rows:
		var t := i / float(rows - 1)
		var pinch := 1.0 - 0.35 * pow(absf(t * 2.0 - 1.0), 14.0)
		for k in n + 1:
			var p := around[k % n]
			tool.set_uv(Vector2(t, k / float(n)))
			tool.add_vertex(Vector3(t, (p.y - 0.5) * pinch + 0.5, p.x * pinch))
	for i in rows - 1:
		for k in n:
			var a := i * (n + 1) + k
			for j: int in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				tool.add_index(j)
	for end in 2:
		var start_ := (rows - 1) * (n + 1) * end
		for k in range(1, n - 1):
			for j: int in ([0, k, k + 1] if end == 0 else [0, k + 1, k]):
				tool.add_index(start_ + j)
	tool.generate_normals()
	return tool.commit()


func _build_sparks() -> void:
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.lifetime = 0.5
	_sparks.direction = Vector3.UP
	_sparks.spread = 82.0
	_sparks.gravity = Vector3(0, -7.0, 0)
	_sparks.scale_amount_min = 0.4
	_sparks.scale_amount_max = 1.1
	_sparks.color = Color(1.0, 0.50, 0.14)
	_sparks.color_ramp = Speck.fade([[0.0, 1.0], [0.6, 0.8], [1.0, 0.0]])
	_sparks.mesh = Speck.mesh(0.013)
	_sparks.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	add_child(_sparks)


func _burst(at: Vector3, amount: int, fast: float) -> void:
	_sparks.amount = amount
	_sparks.initial_velocity_min = fast * 0.3
	_sparks.initial_velocity_max = fast
	_sparks.global_position = at
	_sparks.restart()


func _play(file: String, at: Vector3, volume: float) -> void:
	_sound.stream = load(file)
	_sound.volume_db = volume
	_sound.pitch_scale = randf_range(0.95, 1.05)
	_sound.global_position = at
	_sound.play()


# ---------------------------------------------------------------- 화면

func _build_screen() -> void:
	_screen.layer = 9
	_screen.visible = false
	_hint = UiStyle.label(UiStyle.REGULAR, 16, UiStyle.INK)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 18
	_hint.offset_bottom = 44
	_hint.offset_left = 190
	_hint.offset_right = -190
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.add_child(_hint)
	var cover := CanvasLayer.new()
	cover.layer = 8
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.color = Color(0, 0, 0, 0)
	_dark.visible = false
	cover.add_child(_dark)
	add_child(cover)
	_pump = _button("풀무 당기기", 0, pump)
	_pump.offset_left -= 40
	_pump.offset_bottom += 26
	_take = _button("쇠 꺼내기", 2, take_out)
	_take.offset_left -= 40
	_quit = _button("그만하기", -2, give_up)
	add_child(_screen)


func _button(text: String, row: int, act: Callable) -> Button:
	var made := UiStyle.button(text)
	UiStyle.place_action(made, row)
	made.pressed.connect(act)
	_screen.add_child(made)
	return made


func _refresh() -> void:
	_pump.visible = state in ["heat", "done"]
	_pump.text = "받아 들기" if state == "done" else "풀무 당기기"
	for act: Callable in [pump, receive]:
		if _pump.pressed.is_connected(act):
			_pump.pressed.disconnect(act)
	_pump.pressed.connect(receive if state == "done" else pump)
	_take.visible = state == "heat"
	_quit.visible = state in ["heat", "strike"]
	_hint.text = {"heat": "풀무를 당겨 쇠를 노랗게 달구기", "strike": "쇠의 두꺼운 곳을 손으로 짚어 두드리기", "done": "%s %s" % [Gear.FINE[fine()], Gear.KINDS[what].name] if what else ""}.get(state, "")
