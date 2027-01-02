class_name GearPage
extends CanvasLayer
## 장비를 보는 화면. 대장간에서는 만들 것을 고르고(make), 가진 것을 맡겨 키우고(grow), 가방에서는 가진 것 가운데 쓸 것을 고른다(wear).
## 가운데의 물건은 손가락으로 돌려 볼 수 있다. 보는 동안 세상은 멈춘다.

signal chosen(what: String)

const FROM := {"scrap": "고블린과 그 천막", "leather": "고블린과 그 천막", "fang": "칼로 쫓아낸 늑대", "scale": "옛 유적의 바위등", "hide": "돌트롤", "charm": "고블린", "blue": "유적의 깊은 곳", "drake": "산꼭대기의 비룡", "talon": "산꼭대기의 비룡", "pelt": "숲의 사슴", "antler": "숲의 수사슴", "ivory": "숲의 이끼엄니", "bristle": "숲의 이끼엄니", "claw": "얼음 동굴의 서리귀", "rime": "언 호수의 서리지네", "hook": "언 호수의 서리지네", "toadskin": "안개 늪의 갈대등", "silk": "고목 숲의 거미", "bearskin": "고목 숲의 검은 멧곰", "livewood": "썩은 숲의 걷는 그루터기", "bladefeather": "바람 언덕의 칼깃새", "griffinfeather": "북쪽 봉우리의 그리핀", "giantbone": "바람 언덕의 거인", "crocskin": "큰 강의 강악어", "crabshell": "큰 강가의 바위집게", "glasswing": "안개 갈대밭의 큰잠자리", "serpentscale": "소용돌이 못의 큰 뱀"}
## 자리마다 견주는 것: [이름, 값의 이름, 없을 때의 값, 가장 작은 값, 가장 큰 값, 작을수록 좋은가]
const MEASURES := {
	"sword": [["한 번의 힘", "power", 1.0, 0.3, 3.0, false], ["빠르기", "quick", 1.0, 0.35, 1.9, false], ["닿는 거리", "reach", 0.0, -0.6, 1.25, false], ["숨 아끼기", "tire", 1.0, 0.5, 1.6, true]],
	"shield": [["받아 내는 힘", "stop", 1.0, 0.3, 2.3, false]],
	"armor": [["덜 다치기", "ward", 0.0, 0.0, 0.48, false], ["몸 가볍기", "pace", 1.0, 0.86, 1.0, false]],
	"bow": [["꿰뚫는 힘", "power", 1.0, 0.4, 1.6, false], ["화살 빠르기", "fast", 1.0, 0.5, 1.3, false], ["당기기 쉽기", "ease", 1.0, 0.5, 1.1, false]],
	"shoes": [["조용히 걷기", "hush", 1.0, 0.3, 1.1, true]],
	"cloak": [["추위 막기", "warm", 0.0, 0.0, 1.0, false]],
	"relic": [],
}
const STATES := ["말짱하다", "조금 무뎌졌다", "많이 무뎌졌다"]
## 가진 것이 없을 때: [이름, 얻는 길]
const NONE := {"armor": ["아직 갑옷이 없다", "대장장이 하겐에게 부탁하면 만들 수 있다."], "bow": ["아직 활이 없다", "여관에 묵는 이졸데가 쓰던 활을 하나 가지고 있다."], "shoes": ["평소에 신던 신이다", "사슴 가죽을 모아 가면 바느질하는 소피가 새로 지어 준다."], "cloak": ["겉옷이 없다", "겨울이 오면 천을 파는 리네트에게 두꺼운 망토가 있다."], "relic": ["아직 유물이 없다", "동쪽 벌판과 깊은 숲의 오래된 자리에 잠들어 있다고 한다. 하나만 지닐 수 있다."]}
const SPIN := 0.45

var _mode := "make"
var _slot := "sword"
var _picked := ""
var _panel: Panel
var _title: Label
var _coins: Label
var _tabs := {}
var _scroll := ScrollContainer.new()      # 무기가 많아 밀어 올려 본다
var _list: VBoxContainer
var _name: Label
var _text: Label
var _facts: VBoxContainer
var _act: Button
var _view: TextureRect
var _stage: SubViewport
var _turn: Button                # 만들기와 키우기를 오간다
var _sound := AudioStreamPlayer.new()
var _hold := Node3D.new()        # 돌아가는 받침
var _camera := Camera3D.new()
var _drag := 0.0


func _init() -> void:
	layer = 23                     # 저장 단추보다 위에 펼친다
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(0.985))
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = UiStyle.MARGIN
	_panel.offset_right = -UiStyle.MARGIN
	_panel.offset_top = 12
	_panel.offset_bottom = -12
	_panel.visible = false
	add_child(_panel)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 20
	box.offset_right = -20
	box.offset_top = 9
	box.offset_bottom = -11
	box.add_theme_constant_override("separation", 7)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	box.add_child(top)
	_title = UiStyle.label(UiStyle.BOLD, 18, UiStyle.GOLD)
	_title.custom_minimum_size.x = 118
	top.add_child(_title)
	for slot: String in Gear.SLOTS:
		var tab := UiStyle.button(Gear.SLOTS[slot])
		tab.custom_minimum_size = Vector2(60, 38)
		tab.pressed.connect(func() -> void:
			_slot = slot
			_picked = ""
			_scroll.scroll_vertical = 0
			_refresh())
		top.add_child(tab)
		_tabs[slot] = tab
	_turn = UiStyle.button("")
	_turn.custom_minimum_size = Vector2(92, 38)
	_turn.add_theme_color_override("font_color", UiStyle.GOLD)
	_turn.pressed.connect(func() -> void:
		_mode = "grow" if _mode == "make" else "make"
		_picked = ""
		_scroll.scroll_vertical = 0
		if not _has_tab(_slot):
			_slot = "sword"
		_refresh())
	top.add_child(_turn)
	add_child(_sound)
	_coins = UiStyle.label(UiStyle.REGULAR, 14, UiStyle.INK)
	_coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_coins)
	var close := UiStyle.button("닫기")
	close.custom_minimum_size = Vector2(70, 38)
	close.pressed.connect(shut)
	top.add_child(close)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	box.add_child(body)
	_scroll.custom_minimum_size.x = 158
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 8
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_theme_constant_override("separation", 5)
	_scroll.add_child(_list)
	_build_stage()
	body.add_child(_view)
	var sheet := VBoxContainer.new()
	sheet.custom_minimum_size.x = 262
	sheet.add_theme_constant_override("separation", 5)
	body.add_child(sheet)
	_name = UiStyle.label(UiStyle.BOLD, 19, UiStyle.INK)
	sheet.add_child(_name)
	var roll := ScrollContainer.new()      # 글이 길면 밀어 올려 본다. 단추는 늘 아래에 남는다
	roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	roll.scroll_deadzone = 8
	sheet.add_child(roll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.mouse_filter = Control.MOUSE_FILTER_PASS
	page.add_theme_constant_override("separation", 5)
	roll.add_child(page)
	_text = UiStyle.label(UiStyle.REGULAR, 14, Color(UiStyle.INK, 0.85))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_text)
	_facts = VBoxContainer.new()
	_facts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_facts.add_theme_constant_override("separation", 2)
	page.add_child(_facts)
	_act = UiStyle.button("")
	_act.custom_minimum_size.y = 44
	_act.pressed.connect(_do)
	sheet.add_child(_act)


## 물건을 세워 두고 비추는 작은 방
func _build_stage() -> void:
	_view = TextureRect.new()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.resized.connect(_fit)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventScreenDrag or event is InputEventMouseMotion and event.button_mask:
			_drag = event.relative.x * 0.011
			_hold.rotation.y += _drag)
	_stage = SubViewport.new()
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.scaling_3d_scale = 1.0
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.add_child(_stage)
	_view.texture = _stage.get_texture()
	var room := WorldEnvironment.new()
	room.environment = Environment.new()
	room.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_stage.add_child(room)
	for light: Array in [[Vector3(-42, 35, 0), 1.15, Color(1.0, 0.93, 0.83)], [Vector3(-12, -128, 0), 0.8, Color(0.62, 0.76, 1.0)], [Vector3(-20, -40, 0), 0.3, Color(1.0, 0.95, 0.9)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		sun.light_color = light[2]
		_stage.add_child(sun)
	_camera.fov = 30.0
	_stage.add_child(_camera)
	_stage.add_child(_hold)


## 화면의 진짜 화소 수에 맞춰 그려야 또렷하다. 두 배까지만
func _fit() -> void:
	_stage.size = Vector2i((_view.size * minf(get_viewport().get_final_transform().x.length(), 2.0)).max(Vector2(8, 8)))


func open(mode: String) -> void:
	_mode = mode
	_picked = ""
	get_tree().paused = true
	_panel.visible = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_refresh()


func is_open() -> bool:
	return _panel.visible


func shut() -> void:
	_panel.visible = false
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_clear()
	get_tree().paused = false


func _process(delta: float) -> void:
	if _panel.visible:
		_drag = move_toward(_drag, 0.0, delta * 0.1)
		_hold.rotation.y += SPIN * delta


## 이 쪽에 늘어놓을 장비
func _items() -> Array:
	return Gear.KINDS.keys().filter(func(item: String) -> bool:
		return Gear.KINDS[item].slot == _slot and (Gear.KINDS[item].has("needs") and not Gear.KINDS[item].has("by") if _mode == "make" else Gear.owned.has(item) and (_mode == "wear" or Gear.can_grow(item))))


func _has_tab(slot: String) -> bool:
	return _mode == "wear" or Gear.KINDS.keys().any(func(item: String) -> bool: return Gear.KINDS[item].slot == slot and (Gear.owned.has(item) and Gear.can_grow(item) if _mode == "grow" else Gear.KINDS[item].has("needs") and not Gear.KINDS[item].has("by")))


func _refresh() -> void:
	_title.text = "하겐의 대장간"
	_turn.visible = _mode != "wear"
	_turn.text = "키우기" if _mode == "make" else "만들기"
	_title.visible = _mode != "wear"      # 내 장비를 볼 때는 칸이 많아 제목을 둘 자리가 없다
	_coins.text = "동전 %s 닢" % Purse.words(Purse.coins) if Purse.coins > 0 else "동전이 없다"
	for slot: String in _tabs:
		_tabs[slot].visible = _has_tab(slot)
		_tabs[slot].add_theme_color_override("font_color", UiStyle.GOLD if slot == _slot else UiStyle.INK)
		_tabs[slot].add_theme_stylebox_override("normal", UiStyle.panel(1.0 if slot == _slot else 0.5))
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	var items := _items()
	if _picked not in items:
		_picked = Gear.worn[_slot] if Gear.worn[_slot] in items else items[0] if items else ""
	for item: String in items:
		var row := UiStyle.button(Gear.KINDS[item].name + (" +%d" % Gear.up_of(item) if Gear.up_of(item) > 0 else ""), HORIZONTAL_ALIGNMENT_LEFT)
		row.custom_minimum_size.y = 44
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		if item == _picked:
			row.add_theme_stylebox_override("normal", UiStyle.panel(1.0))
			row.add_theme_color_override("font_color", UiStyle.GOLD)
		row.pressed.connect(func() -> void:
			_picked = item
			_refresh())
		_list.add_child(row)
		if item == _picked:
			_bring.call_deferred(row)
	_show()


## 고른 줄이 보이게 밀어 올린다. 그사이 목록을 새로 썼으면 그만둔다
func _bring(row: Control) -> void:
	if is_instance_valid(row) and _scroll.is_ancestor_of(row):
		_scroll.ensure_control_visible(row)


func _show() -> void:
	for row in _facts.get_children():
		_facts.remove_child(row)
		row.queue_free()
	_act.visible = _picked != ""
	_clear()
	if _picked == "":
		_name.text = NONE.get(_slot, ["아직 없다"])[0]
		_text.text = NONE.get(_slot, NONE.armor)[1]
		return
	var one: Dictionary = Gear.KINDS[_picked]
	var mine: bool = Gear.owned.has(_picked)
	_name.text = Gear.title(_picked) if mine else one.name
	_text.text = one.text
	_put_on_stage(_picked)
	for measure: Array in MEASURES[_slot]:
		_facts.add_child(_bar(measure))
	if _slot == "sword":
		_fact(Handling.HANDS[Handling.of(_picked).hand], Color(UiStyle.INK, 0.8))
	if _mode == "make":
		var gap := Control.new()
		gap.custom_minimum_size.y = 3
		_facts.add_child(gap)
		for item: String in one.needs:
			var enough: bool = Gear.count(item) >= one.needs[item]
			_fact("%s %d / %d%s" % [Gear.STUFF[item][0], Gear.count(item), one.needs[item], "" if enough else "  (%s)" % FROM[item]], UiStyle.INK if enough else Color(0.93, 0.50, 0.36))
		var lacks := Gear.lacks(_picked)
		_act.disabled = not lacks.is_empty()
		_act.text = "%s 모자라다" % PersonHarm.with(lacks[0], "이", "가") if lacks else "두드려 만들기 (동전 %s 닢)" % Purse.words(one.price)
		return
	if _mode == "grow":
		_show_growth()
		return
	var wear: float = Gear.owned[_picked].wear
	if _slot == "relic":
		_fact(one.boon, UiStyle.GOLD)
		_fact("유물은 하나만 지닐 수 있다.", Color(UiStyle.INK, 0.8))
	else:
		_fact("%s. %s" % [STATES[0 if wear < 0.35 else 1 if wear < Gear.WEARY else 2], "" if wear < 0.35 else "하겐이 고쳐 준다."], Color(UiStyle.INK, 0.8))
	var on: bool = Gear.worn[_slot] == _picked
	var clothes := _slot in ["armor", "shoes", "cloak", "relic"]
	_act.disabled = on and not clothes
	_act.text = ("품에 넣어 두기" if on else "지니기") if _slot == "relic" else "벗기" if on and clothes else "쓰고 있다" if on else "신기" if _slot == "shoes" else "입기" if clothes else "이것을 들기"


## 하겐에게 맡겨 키우는 쪽
func _show_growth() -> void:
	var up := Gear.up_of(_picked)
	_fact("키운 횟수  %s%s" % ["◆".repeat(up), "◇".repeat(Gear.UP - up)], UiStyle.GOLD)
	if up >= Gear.UP:
		_fact(Gear.UP_WORDS[up - 1], Color(UiStyle.INK, 0.8))
		_act.disabled = true
		_act.text = "다 키웠다"
		return
	var cost: Array = Gear.UP_COST[up]
	for item: String in cost[0]:
		var enough: bool = Gear.count(item) >= cost[0][item]
		_fact("%s %d / %d%s" % [Gear.STUFF[item][0], Gear.count(item), cost[0][item], "" if enough else "  (%s)" % FROM[item]], UiStyle.INK if enough else Color(0.93, 0.50, 0.36))
	var lacks := Gear.lacks_up(_picked)
	_act.disabled = not lacks.is_empty()
	_act.text = "%s 모자라다" % PersonHarm.with(lacks[0], "이", "가") if lacks else "맡겨서 키우기 (동전 %s 닢)" % Purse.words(cost[1])


func _fact(words: String, color: Color) -> void:
	var row := UiStyle.label(UiStyle.REGULAR, 14, color)
	row.text = words
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.add_child(row)


## 막대 하나. 금빛은 이 물건, 흰 금은 지금 쓰는 것
func _bar(measure: Array) -> Control:
	var part := func(value: float) -> float:
		var much := clampf(inverse_lerp(measure[3], measure[4], value), 0.03, 1.0)
		return 1.03 - much if measure[5] else much
	var full: float = part.call(Handling.measure(_picked, measure[1]) if _slot == "sword" else Gear.worth_of(_picked, measure[1], measure[2]))
	var now: float = part.call(Handling.measure(Gear.worn.sword, measure[1]) if _slot == "sword" else Gear.worth(_slot, measure[1], measure[2]))
	var row := HBoxContainer.new()
	var words := UiStyle.label(UiStyle.REGULAR, 14, UiStyle.INK)
	words.text = measure[0]
	words.custom_minimum_size.x = 92
	row.add_child(words)
	var bar := Control.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var middle := bar.size.y * 0.5
		bar.draw_rect(Rect2(0, middle - 3, bar.size.x, 6), Color(UiStyle.INK, 0.14))
		bar.draw_rect(Rect2(0, middle - 3, bar.size.x * full, 6), UiStyle.GOLD)
		bar.draw_rect(Rect2(bar.size.x * now - 1, middle - 7, 2, 14), UiStyle.INK))
	row.add_child(bar)
	return row


func _clear() -> void:
	for thing in _hold.get_children():
		_hold.remove_child(thing)
		thing.queue_free()


## 어두운 방이라 하늘빛을 줄인다
func _shade(thing: Node3D) -> void:
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		if part.material_override is not ShaderMaterial:
			continue
		part.material_override = part.material_override.duplicate()
		part.material_override.set_shader_parameter("shade", 0.75 if _slot == "bow" else 0.30)


func _put_on_stage(what: String) -> void:
	var thing: Node3D = Suit.make(what) if _slot == "armor" else Stave.make(what) if _slot == "bow" else Cape.display(what) if _slot == "cloak" else Arms.make(what)
	_shade(thing)
	_hold.add_child(thing)
	_hold.rotation = Vector3(0, -0.5, 0)
	match _slot:
		"sword":                 # 칼끝을 위로 세운다
			thing.rotation.x = -PI / 2.0
			var span := Arms.span(what)
			thing.position = Vector3(0, -(span.x + span.y) * 0.5, 0)
			_hold.rotation = Vector3(0, 1.2, -0.42)
			_camera.position = Vector3(0, 0, maxf((span.y - span.x) * 2.0, 1.25))
			if Handling.of(what).hand == "second":      # 짝이 되는 하나를 곁에 엇갈려 둔다
				var pair := Arms.make(what)
				_shade(pair)
				pair.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), thing.position)
				var other := Node3D.new()
				other.add_child(pair)
				other.position = Vector3(0.05, 0, 0)
				other.rotation.x = 0.55
				thing.rotation.x -= 0.55
				_hold.add_child(other)
		"shield":
			_camera.position = Vector3(0, 0, 1.75)
			if what == "crab":
				_camera.position.z = 1.95
		"armor":
			thing.position = Vector3(0, -1.22, 0)
			_camera.position = Vector3(0, 0, 1.74)
		"bow":
			_hold.rotation = Vector3(0, 1.2, 0.62)
			_camera.position = Vector3(0, 0, 2.15)
		"cloak":
			thing.position = Vector3(0, -1.06, 0)
			_camera.position = Vector3(0, 0, 2.3)
		"relic":
			_hold.rotation = Vector3(0.12, 0.5, 0)
			_camera.position = Vector3(0, 0.0, {"plume": 0.96, "seal": 0.86, "core": 0.84, "bell": 0.88, "tear": 0.86, "armring": 0.78, "riverheart": 0.84}.get(what, 0.8))
		"shoes":
			_hold.rotation = Vector3(0.42, 0.7, 0)
			_camera.position = Vector3(0, 0.02, 0.92)


func _do() -> void:
	if _mode == "make":
		var what := _picked
		shut()
		chosen.emit(what)
		return
	if _mode == "grow":
		if Gear.grow(_picked):
			_sound.stream = load("res://guild/sounds/quench.ogg" if Gear.up_of(_picked) < Gear.UP else "res://guild/sounds/menace.ogg")
			_sound.play()
			get_tree().call_group("notice", "tell", Gear.UP_WORDS[Gear.up_of(_picked) - 1])
			get_tree().call_group("notebook", "learn", "grow")
		_refresh()
		return
	if Gear.worn[_slot] == _picked:
		Gear.take_off(_slot)
	else:
		Gear.wear(_picked)
	_refresh()
