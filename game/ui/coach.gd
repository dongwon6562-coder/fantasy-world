class_name Coach
extends CanvasLayer
## 처음 하는 사람에게 조작을 하나씩 알려 준다. 필요한 때에만 뜨고, 직접 해 보면 사라져 다시 나오지 않는다.
## 단추를 만드는 곳에서 mark()로 이름을 붙여 두면 그 단추 둘레에 금빛 고리를 그린다.

const CALM := 1.6                ## 하나를 해낸 뒤 다음 것이 나오기까지
const LATER := 25.0              ## 하지 않고 넘긴 것은 이만큼 뒤에 다음으로 넘어간다
const BASICS := ["look", "walk", "talk", "notebook", "guide"]

## 이름: {text 알려 줄 말, ring 고리를 두를 단추, drag 손가락을 그릴 쪽, stay 보여 주는 시간}. 앞에 있을수록 먼저 나온다
const LESSONS := {
	"strike": {text = "누르면 베고, 누르고 있다가 놓으면 힘껏 베어요", ring = "cut", stay = 14.0},
	"guard": {text = "맞기 바로 전에 막으면 상대가 비틀거려요", ring = "guard", stay = 12.0},
	"art": {text = "맞히고 막으면 위의 금빛 눈금이 차요. 차면 기술을 써 봐요", ring = "art", stay = 12.0},
	"finish": {text = "비틀거리는 상대에게 마무리가 뜨면 바로 눌러요", ring = "cut", stay = 6.0},
	"step": {text = "비키면 그 순간에는 맞지 않아요", ring = "step", stay = 12.0},
	"fire": {text = "불을 던지면 짐승이 겁을 먹어요", ring = "fire", stay = 12.0},
	"brace": {text = "바람이 몰아치면 멈춰 서서 버텨요. 바위 뒤는 안전해요", stay = 9.0},
	"ride": {text = "왼쪽을 밀면 나아가고, 기울이면 돌고, 당기면 멈춰요", drag = "left", stay = 14.0},
	"spur": {text = "앞으로 밀면서 박차를 넣으면 내달려요", ring = "spur", stay = 14.0},
	"pull": {text = "누르고 있으면 시위를 당겨요. 그대로 끌어 겨누고, 놓으면 쏴요", ring = "pull", stay = 16.0},
	"low": {text = "몸을 숙이면 짐승이 잘 알아채지 못해요", ring = "low", stay = 12.0},
	"bow": {text = "활을 꺼내 볼 수 있어요", ring = "bow", stay = 14.0},
	"look": {text = "화면 오른쪽을 끌면 둘러봐요", drag = "right", stay = 40.0},
	"walk": {text = "화면 왼쪽을 끌면 걸어요. 끝까지 밀면 빨라져요", drag = "left", stay = 40.0},
	"hungry": {text = "배가 고파요. 가방에서 꺼내 먹거나 빵집에 들러요", ring = "bag", stay = 12.0},
	"dark": {text = "어두우면 빛을 불러요", ring = "light", stay = 20.0},
	"talk": {text = "사람에게 다가가 바라보면 말을 걸 수 있어요", ring = "talk", stay = 60.0},
	"notebook": {text = "할 일과 지도는 수첩에 있어요", ring = "notebook", stay = 30.0},
	"guide": {text = "수첩에서 길 안내를 받으면 나침반이 이끌어 줘요", ring = "notebook", stay = 12.0},
	"sleep": {text = "밤에는 여관 위층의 내 방에서 자요. 돈이 없으면 외상도 돼요", stay = 9.0},
	"draw": {text = "길드 앞 허수아비에게 칼을 연습할 수 있어요", ring = "draw", stay = 14.0},
	"wind": {text = "바람은 불을 키우고 가벼운 것을 밀어내요", ring = "wind", stay = 12.0},
	"ice": {text = "물을 바라보고 얼리면 밟고 건널 수 있어요", ring = "ice", stay = 14.0},
	"heal": {text = "다친 사람이나 시든 풀을 바라보고 눌러요. 배가 고파져요", ring = "heal", stay = 14.0},
	"easier": {text = "싸움이 벅차면 메뉴의 설정에서 세기를 낮출 수 있어요", ring = "menu", stay = 9.0},
	"whistle": {text = "휘파람을 불면 말이 달려와요", ring = "whistle", stay = 14.0},
	"friend": {text = "정이 든 사람은 같이 길을 나서 주기도 해요. 가자고 말해 봐요", ring = "talk", stay = 10.0},
	"camp": {text = "길동무에게 말을 걸면 불을 피우고 쉬어 갈 수 있어요", ring = "talk", stay = 10.0},
	"menu": {text = "하던 곳은 저절로 이어져요. 설정과 저장은 메뉴에 있어요", ring = "menu", stay = 9.0},
}

var known := {}                  ## 해 보았거나 넘긴 것

var _now := ""
var _time := 0.0
var _wait := 2.5
var _shown := 0.0                # 보이는 정도
var _good := 0.0                 # 해낸 뒤 반짝이는 정도
var _from := {}                  # 이 안내가 나왔을 때의 형편
var _turned := 0.0
var _walked := 0.0
var _yaw := 0.0
var _at := Vector3.ZERO
var _box := PanelContainer.new()
var _text: Label
var _draw := Control.new()
@onready var _player: Node3D = get_parent()


static func mark(button: Control, name: String) -> void:
	button.add_to_group("coach_" + name)


func _ready() -> void:
	layer = 10
	add_to_group("coach")
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_paint)
	add_child(_draw)
	var skin := UiStyle.panel(0.74)
	skin.content_margin_left = 22
	skin.content_margin_right = 22
	skin.content_margin_top = 8
	skin.content_margin_bottom = 9
	_box.add_theme_stylebox_override("panel", skin)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.offset_top = 74
	_text = UiStyle.label(UiStyle.REGULAR, 17, UiStyle.INK)
	_box.add_child(_text)
	add_child(_box)
	_box.modulate.a = 0.0
	_yaw = _player.rotation.y
	_at = _player.global_position
	if Memory.has_past() and not Memory.knows("coach"):      # 안내가 생기기 전부터 하던 사람은 걷는 법을 안다
		for name: String in BASICS:
			known[name] = true
	Memory.keep(self, "coach")


func remember() -> Dictionary:
	return {known = known.duplicate()}


func recall(kept: Dictionary) -> void:
	known = kept.get("known", {}).duplicate()


## 처음부터 다시 알려 준다
func again() -> void:
	known.clear()
	_now = ""
	_wait = 1.0
	_turned = 0.0
	_walked = 0.0


func _process(delta: float) -> void:
	_turned += absf(angle_difference(_yaw, _player.rotation.y))
	_yaw = _player.rotation.y
	var step := _player.global_position - _at
	_at = _player.global_position
	if step.length() < 1.0:
		_walked += Vector2(step.x, step.z).length()
	_good = move_toward(_good, 0.0, delta * 1.6)
	var fits := _now != "" and not _is_busy()
	_shown = move_toward(_shown, 1.0 if fits or _good > 0.0 else 0.0, delta * 4.0)
	_box.modulate.a = _shown
	_draw.queue_redraw()
	if _now == "":
		_wait -= delta
		if _wait <= 0.0 and _shown <= 0.0 and not _is_busy():
			_wait = 0.4
			_pick()
		return
	if _is_done(_now):
		_finish(true)
	elif fits:
		_time += delta
		if _time > LESSONS[_now].stay or not _is_time(_now):
			_finish(false)


func _pick() -> void:
	for name: String in LESSONS:
		if not known.has(name) and _is_time(name):
			if _is_done(name):           # 가르치기 전에 스스로 해냈다
				known[name] = true
				continue
			_now = name
			_time = 0.0
			_from = {turned = _turned, walked = _walked}
			_text.text = LESSONS[name].text
			_box.reset_size()
			return


func _finish(did: bool) -> void:
	# 때가 지나 사라진 싸움의 안내는 다음 싸움에서 다시 알려 준다
	if did or _time > LESSONS[_now].stay:
		known[_now] = true
	if did:
		_good = 1.0
	_now = ""
	_wait = CALM


## 다른 것을 하는 동안에는 안내를 감춘다
func _is_busy() -> bool:
	if _player.wounds.fallen or _player.is_working() or Spot.hushed and not _player.riding.is_on() or _is_bag_open():
		return true
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if person.is_choosing():
			return true
	return false


## 지금 알려 줄 만한 때인가
func _is_time(name: String) -> bool:
	var blade: Blade = _player.blade
	match name:
		"look": return true
		"ride": return _player.riding.is_on()
		"spur": return _player.riding.is_on() and known.has("ride")
		"whistle": return Steed.here.is_calling_far()
		"brace": return is_instance_valid(Gale.here) and Gale.here.is_coming()
		"walk": return true
		"talk": return known.has("walk") and not Memory.risky and Day.part in [0, 4, 5]
		"notebook": return known.has("talk") and not Memory.risky
		"guide": return known.has("notebook") and not Memory.risky
		"dark": return known.has("walk") and not Memory.risky and (Day.night > 0.55 or Ruin.is_under(_at)) and not Place.is_indoors(_at)
		"hungry": return not Memory.risky and _player.hunger.full <= Hunger.HUNGRY
		"sleep": return known.has("walk") and not Memory.risky and Day.part == 2 and Day.count == 0
		"draw": return Requests.armed and not blade.out and not Memory.risky and _is_near_dummy()
		"strike": return blade.out
		"art": return blade.arts.is_ready() and Memory.risky
		"finish": return blade.out and is_instance_valid(blade._prone)
		"bow": return Gear.owned.has("ash") and not _player.bow.out and not blade.out and not Memory.risky and _at.z < Forest.GATE
		"pull": return _player.bow.out and Gear.arrows > 0
		"low": return _player.bow.out and known.has("pull") and Herd.here.deer.any(func(one: Deer) -> bool: return not one.dead and one.at.distance_to(_at) < 45.0)
		"guard", "step": return blade.out and known.has("strike") and _is_near_foe()
		"fire": return Memory.risky and not blade.out
		"wind": return Magic.knows_wind and not Memory.risky
		"ice": return Magic.knows_ice and not Memory.risky
		"heal": return Magic.knows_heal and not Memory.risky
		"easier": return Settings.falls > 1 and Settings.fight > 0 and not Memory.risky
		"friend": return not Memory.risky and Company.here.is_friend_near()
		"camp": return not Memory.risky and Company.here.friend != null and Company.here.may_camp() and not Weather.is_raining() and _player.wounds.health < 0.75
		"menu": return known.has("guide") and not Memory.risky and Day.part != 2
	return false


func _is_done(name: String) -> bool:
	var blade: Blade = _player.blade
	match name:
		"ride": return _player.riding.speed > 2.5
		"spur": return _player.riding.speed > Riding.CANTER + 1.0
		"whistle": return Steed.here.has_called
		"look": return _turned - _from.get("turned", 0.0) > 0.9
		"brace": return Gale.here.strength > 0.85 and not _player.is_striding()
		"walk": return _walked - _from.get("walked", 0.0) > 3.0
		"talk": return not (_notebook().notes.met() as Array).is_empty()
		"notebook": return _notebook().was_opened()
		"guide": return (get_tree().get_first_node_in_group("guide") as Guide).is_on()
		"hungry": return _is_bag_open()
		"dark": return _player.get_node("Camera/LightSpell").lit
		"draw": return blade.out
		"bow": return _player.bow.out
		"pull": return _player.bow.shots > 0
		"low": return _player.low
		"strike": return blade.struck_hard
		"art": return Arts.used > 0
		"finish": return blade.finished > 0
		"guard": return blade.guarding
		"step": return _player.sidestep.is_going()
		"fire": return Magic.used.get("fire", 0) > 0
		"wind": return Magic.used.get("wind", 0) > 1
		"ice": return Magic.used.get("ice", 0) > 0
		"heal": return Magic.used.get("heal", 0) > 0
		"friend": return Company.here.who != ""
		"camp": return Company.here.friend != null and Company.here.friend.fire != null
	return false


func _notebook() -> Notebook:
	return get_tree().get_first_node_in_group("notebook")


func _is_bag_open() -> bool:
	var bag := get_tree().get_first_node_in_group("bag_menu")
	return bag != null and bag.is_open()


func _is_near_foe() -> bool:
	for foe: Node3D in get_tree().get_nodes_in_group("beasts"):
		if foe.visible and foe.global_position.distance_to(_at) < 8.0:
			return true
	return false


func _is_near_dummy() -> bool:
	var dummy := get_tree().get_first_node_in_group("dummy") as Node3D
	return dummy != null and dummy.global_position.distance_to(_at) < 9.0


# ---------------------------------------------------------------- 그림

func _paint() -> void:
	if _shown <= 0.01:
		return
	if _good > 0.0:                      # 해냈다: 글 상자 둘레로 금빛이 퍼진다
		var glow := Rect2(_box.position, _box.size).grow(10.0 * (1.0 - _good))
		_draw.draw_rect(glow, Color(UiStyle.GOLD, 0.8 * _good), false, 1.5, true)
	if _now == "":
		return
	var lesson: Dictionary = LESSONS[_now]
	if lesson.has("drag"):
		_paint_finger(lesson.drag)
	elif lesson.has("ring"):
		var button := get_tree().get_first_node_in_group("coach_" + lesson.ring) as Control
		if button != null and button.is_visible_in_tree():
			_paint_ring(button.get_global_rect())


## 단추 둘레에서 금빛이 숨 쉬듯 번진다
func _paint_ring(at: Rect2) -> void:
	for i in 2:
		var t := fposmod(_time * 0.7 + i * 0.5, 1.0)
		var skin := StyleBoxFlat.new()
		skin.draw_center = false
		skin.border_color = Color(UiStyle.GOLD, (1.0 - t) * 0.95 * _shown)
		skin.set_border_width_all(2)
		skin.set_corner_radius_all(int(6.0 + 10.0 * t))
		_draw.draw_style_box(skin, at.grow(2.0 + 12.0 * t))


## 화면을 끄는 손가락 자국
func _paint_finger(side: String) -> void:
	var wide := _draw.size
	var t := fposmod(_time / 2.2, 1.0)
	var push := smoothstep(0.12, 0.55, t) * (1.0 - smoothstep(0.86, 1.0, t))
	var here := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.80, 0.97, t)) * _shown
	var from := Vector2(wide.x * 0.22, wide.y * 0.66) if side == "left" else Vector2(wide.x * 0.60, wide.y * 0.60)
	var way := Vector2(0, -52) if side == "left" else Vector2(110, 0)
	var tip := from + way * push
	if side == "left":
		_draw.draw_arc(from, 58.0, 0, TAU, 64, Color(UiStyle.INK, 0.30 * here), 1.5, true)
	for k in 10:                         # 지나온 자리가 옅게 남는다
		_draw.draw_circle(from.lerp(tip, k / 10.0), 9.0 + 5.0 * k / 10.0, Color(UiStyle.GOLD, 0.045 * here * k / 4.0), true, -1.0, true)
	_draw.draw_circle(tip, 19.0, Color(UiStyle.INK, 0.42 * here), true, -1.0, true)
	_draw.draw_arc(tip, 24.0, 0, TAU, 48, Color(UiStyle.GOLD, 0.85 * here), 1.6, true)
