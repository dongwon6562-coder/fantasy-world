class_name Chart
extends Control
## 수첩에 그린 마을과 숲의 지도. 끌어서 움직이고 두 손가락으로 키운다. 그림과 치수는 art/notebook/chart.py와 같다.

signal picked(key: String)

## 종이들. 아주 큰 그림이라 수첩을 펼친 동안에만 읽어 둔다(warm, forget)
const SHEETS := {
	"country": "res://notebook/chart_country.webp",       # 모두의 밑에 까는 나라 전체의 지도. 1픽셀이 8m(art/notebook/chart_country.py)
	"village": "res://notebook/chart.webp",
	"ruin": "res://notebook/chart_ruin.webp",
	"city": "res://notebook/chart_city.webp",              # 위쪽에 이어 붙인 종이. 큰 도시
	"mountain": "res://notebook/chart_mountain.webp",      # 왼쪽에 이어 붙인 종이. 바람 부는 산. 절반 크기로 그려 두었다
	"wilds": "res://notebook/chart_wilds_0.webp",          # 오른쪽에 이어 붙인 종이 둘. 동쪽 벌판부터 동쪽 관문까지. 6분의 1 크기로 그려 두었다
	"east": "res://notebook/chart_wilds_1.webp",
	"peaks": "res://notebook/chart_north_0.webp",         # 그 위에 이어지는 둘. 북쪽 산지
	"snow": "res://notebook/chart_north_1.webp",
	"south": "res://notebook/chart_south_0.webp",         # 그 밑에 이어지는 둘. 거울 호수와 포도 언덕
	"far": "res://notebook/chart_south_1.webp",
	"white": "res://notebook/chart_white_0.webp",         # 맨 밑에 이어지는 둘. 하얀 절벽과 나루 읍
	"cliff": "res://notebook/chart_white_1.webp",
	"war": "res://notebook/chart_war_0.webp",             # 그 밑의 둘. 옛 전쟁의 들
	"keep": "res://notebook/chart_war_1.webp",
}
const PICTURE_SIZE := Vector2(2448, 2754)
const CITY_SIZE := Vector2(2448, 2430)
const MOUNTAIN_SIZE := Vector2(3600, 5184)
const WILDS_AT := Vector2(2448, -10008)
const WILDS_SIZE := Vector2(37224, 15948)
const SOUTH_AT := Vector2(2448, 5940)
const SOUTH_SIZE := Vector2(37224, 14940)
const WHITE_AT := Vector2(2448, 20880)
const WHITE_SIZE := Vector2(37224, 21600)
const WAR_AT := Vector2(2448, 42480)
const WAR_SIZE := Vector2(37224, 18720)
const NORTH_AT := Vector2(2448, -25560)
const NORTH_SIZE := Vector2(37224, 15552)
const COUNTRY_AT := Vector2(-13536.0 * 18.0, PICTURE_SIZE.y * 0.5 + (-9751.5 * sin(TILT) * 18.0) - (88.0 - 30.0 * 0.92349 / 8.0) * 144.0)
const COUNTRY_SIZE := Vector2(3200, 2302) * 144.0
const COUNTRY_CLOSE := 0.012     ## 나라의 지도는 성겨서 이보다 키우지 않는다
const FADE := Vector2(0.0065, 0.016)       ## 멀리서 볼 때 자세한 종이들이 스며 사라지는 배율
const TOWNS := ["citygate", "kornau", "lakeside", "vinehill", "minetown", "cloudfarm", "naru", "irontown", "hightown", "wooltown"]     ## 나라를 한눈에 볼 때도 이름을 적는 곳
const RUIN_AT := Vector2(403, 206)
const X0 := -64.0
const Z_MID := -48.5             ## 그림에 담은 z의 가운데
const TILT := deg_to_rad(52.0)
const PX := 18.0                 ## 1미터에 이만큼의 점
const CLOSE := 0.62
const START := 0.34
const INK := Color(0.19, 0.115, 0.07)
const HALO := Color(0.95, 0.88, 0.74, 0.92)
const RED := Color(0.70, 0.17, 0.10)

var chosen := ""                 ## 고른 곳
var goal := NOWHERE_GOAL         ## 길 안내의 목적지가 있는 자리
var way: Array[Vector3] = []     ## 거기까지의 길
var pins: Array[Vector3] = []    ## 약속이 있는 자리
var me := Vector3.ZERO
var facing := 0.0
var found: Array = []            ## 찾아낸 곳

const NOWHERE_GOAL := Vector3.INF

static var _sheets := {}        # 읽어 둔 종이

var _scale := START
var _middle := Vector2.ZERO      # 화면 가운데에 오는 그림의 점
var _fingers := {}
var _moved := 0.0
var _far := 0.12
var _over := Control.new()       # 핀과 화살표는 번지지 않게 위에 따로 그린다
var _names := {}                 # 지금 보이는 이름표: 곳 -> Rect2


## 수첩을 펼치면 뒤에서 읽기 시작한다
static func warm() -> void:
	for key: String in SHEETS:
		if not _sheets.has(key):
			ResourceLoader.load_threaded_request(SHEETS[key])


## 수첩을 덮으면 메모리에서 내린다
static func forget() -> void:
	_collect()                    # 읽던 것이 남아 있으면 받아서 함께 버린다
	_sheets.clear()


## 다 읽은 종이를 받아 둔다. 새로 받은 것이 있으면 참
static func _collect() -> bool:
	var had := _sheets.size()
	for key: String in SHEETS:
		if not _sheets.has(key) and ResourceLoader.load_threaded_get_status(SHEETS[key]) == ResourceLoader.THREAD_LOAD_LOADED:
			_sheets[key] = ResourceLoader.load_threaded_get(SHEETS[key])
	return _sheets.size() > had


func _process(_delta: float) -> void:
	if _collect():
		queue_redraw()
	if _sheets.size() == SHEETS.size():
		set_process(false)


## 이어 붙인 종이 전체. 큰 도시는 마을 지도의 위쪽, 산은 두 장의 왼쪽이라 0보다 작다
static func _whole() -> Rect2:
	return Rect2(-MOUNTAIN_SIZE.x, -CITY_SIZE.y, PICTURE_SIZE.x + MOUNTAIN_SIZE.x, MOUNTAIN_SIZE.y).merge(Rect2(WILDS_AT, WILDS_SIZE)).merge(Rect2(SOUTH_AT, SOUTH_SIZE)).merge(Rect2(NORTH_AT, NORTH_SIZE)).merge(Rect2(WHITE_AT, WHITE_SIZE)).merge(Rect2(WAR_AT, WAR_SIZE)).merge(Rect2(COUNTRY_AT, COUNTRY_SIZE))


## 자세히 그린 종이가 있는 자리인가
static func _drawn(at: Vector2) -> bool:
	for sheet: Rect2 in [Rect2(-MOUNTAIN_SIZE.x, -CITY_SIZE.y, PICTURE_SIZE.x + MOUNTAIN_SIZE.x, MOUNTAIN_SIZE.y), Rect2(WILDS_AT, WILDS_SIZE), Rect2(SOUTH_AT, SOUTH_SIZE), Rect2(NORTH_AT, NORTH_SIZE), Rect2(WHITE_AT, WHITE_SIZE), Rect2(WAR_AT, WAR_SIZE)]:
		if sheet.has_point(at):
			return true
	return false


static func spot(at: Vector3) -> Vector2:
	return Vector2((at.x - X0) * PX, PICTURE_SIZE.y * 0.5 + ((at.z - Z_MID) * sin(TILT) - at.y * cos(TILT)) * PX)


func _init() -> void:
	warm()
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var look := ShaderMaterial.new()
	look.shader = preload("res://notebook/map.gdshader")
	material = look
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_marks)
	add_child(_over)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_RESIZED, NOTIFICATION_READY]:
		(material as ShaderMaterial).set_shader_parameter("size", size)
		_far = minf(size.y / _whole().size.y, size.x / _whole().size.x) * 1.35
		_settle()


func show_at(at: Vector3, zoom := START) -> void:
	_scale = COUNTRY_CLOSE * 0.6 if not _drawn(spot(at)) else zoom * (0.36 if Wilds.holds(at) else 1.0)      # 벌판은 넓어서 멀리서 본다
	_middle = spot(at) + Vector2(size.x * 0.22 / _scale, 0)      # 두 쪽 사이의 접힌 곳에 놓이지 않게 한다
	_settle()


func zoom_by(much: float, at := size * 0.5) -> void:
	var under := _middle + (at - size * 0.5) / _scale
	_scale = clampf(_scale * much, _far, CLOSE if _drawn(under) else maxf(COUNTRY_CLOSE, _scale))
	_middle = under - (at - size * 0.5) / _scale
	_settle()


## 그림 밖이 보이지 않게 한다
func _settle() -> void:
	_scale = clampf(_scale, _far, CLOSE)
	var half := size * 0.5 / _scale
	var whole := _whole()
	var middle := whole.get_center()
	_middle.x = clampf(_middle.x, minf(whole.position.x + half.x, middle.x), maxf(whole.end.x - half.x, middle.x))
	_middle.y = clampf(_middle.y, minf(whole.position.y + half.y, middle.y), maxf(whole.end.y - half.y, middle.y))
	queue_redraw()
	_over.queue_redraw()


## 세상의 자리가 지금 종이의 어디에 있는가
func on_page(at: Vector3) -> Vector2:
	return _on_page(spot(at))


func _on_page(at: Vector2) -> Vector2:
	return (at - _middle) * _scale + size * 0.5


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
			if _fingers.size() == 1:
				_moved = 0.0
		else:
			if _fingers.size() == 1 and _moved < 10.0:
				_tap(event.position)
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_moved += event.relative.length()
		if _fingers.size() >= 2:
			var other: Vector2 = _fingers[_fingers.keys().filter(func(i: int) -> bool: return i != event.index)[0]]
			var before: float = other.distance_to(_fingers[event.index])
			_middle -= event.relative * 0.5 / _scale
			if before > 1.0:
				zoom_by(other.distance_to(event.position) / before, (other + event.position) * 0.5)
		else:
			_middle -= event.relative / _scale
			_settle()
		_fingers[event.index] = event.position


func _tap(at: Vector2) -> void:
	var best := ""
	var least := 26.0
	for key: String in _names:
		var box: Rect2 = _names[key]
		var away := at.distance_to(at.clamp(box.position, box.end))
		if away < least:
			best = key
			least = away
	chosen = best
	picked.emit(best)
	queue_redraw()


func _draw() -> void:
	# 아직 읽는 중인 종이는 비워 둔다. 읽는 대로 하나씩 나타난다
	if _sheets.has("country"):
		draw_texture_rect(_sheets.country, Rect2(_on_page(COUNTRY_AT), COUNTRY_SIZE * _scale), false, Color(1, 1, 1, 1.0 - 0.8 * smoothstep(0.016, 0.035, _scale)))      # 크게 키우면 번져 보이니 옅게 남긴다
	var clear := smoothstep(FADE.x, FADE.y, _scale)
	if clear > 0.0:
		_draw_near(Color(1, 1, 1, clear))
	_draw_way()
	_draw_names()


func _draw_near(near: Color) -> void:
	if _sheets.has("village"):
		draw_texture_rect(_sheets.village, Rect2(_on_page(Vector2.ZERO), PICTURE_SIZE * _scale), false, near)
	if _sheets.has("city"):
		draw_texture_rect(_sheets.city, Rect2(_on_page(Vector2(0, -CITY_SIZE.y)), CITY_SIZE * _scale), false, near)
	if _sheets.has("mountain"):
		draw_texture_rect(_sheets.mountain, Rect2(_on_page(Vector2(-MOUNTAIN_SIZE.x, -CITY_SIZE.y)), MOUNTAIN_SIZE * _scale), false, near)
	if _sheets.has("wilds"):
		draw_texture_rect(_sheets.wilds, Rect2(_on_page(WILDS_AT), WILDS_SIZE * Vector2(0.5, 1.0) * _scale), false, near)
	if _sheets.has("east"):
		draw_texture_rect(_sheets.east, Rect2(_on_page(WILDS_AT + WILDS_SIZE * Vector2(0.5, 0.0)), WILDS_SIZE * Vector2(0.5, 1.0) * _scale), false, near)
	for half in 2:
		var top: String = ["peaks", "snow"][half]
		if _sheets.has(top):
			draw_texture_rect(_sheets[top], Rect2(_on_page(NORTH_AT + NORTH_SIZE * Vector2(0.5 * half, 0.0)), NORTH_SIZE * Vector2(0.5, 1.0) * _scale), false, near)
		var key: String = ["south", "far"][half]
		if _sheets.has(key):
			draw_texture_rect(_sheets[key], Rect2(_on_page(SOUTH_AT + SOUTH_SIZE * Vector2(0.5 * half, 0.0)), SOUTH_SIZE * Vector2(0.5, 1.0) * _scale), false, near)
		var low: String = ["white", "cliff"][half]
		if _sheets.has(low):
			draw_texture_rect(_sheets[low], Rect2(_on_page(WHITE_AT + WHITE_SIZE * Vector2(0.5 * half, 0.0)), WHITE_SIZE * Vector2(0.5, 1.0) * _scale), false, near)
		var last: String = ["war", "keep"][half]
		if _sheets.has(last):
			draw_texture_rect(_sheets[last], Rect2(_on_page(WAR_AT + WAR_SIZE * Vector2(0.5 * half, 0.0)), WAR_SIZE * Vector2(0.5, 1.0) * _scale), false, near)
	if "ruin" in found and _sheets.has("ruin"):
		draw_texture_rect(_sheets.ruin, Rect2(_on_page(RUIN_AT), _sheets.ruin.get_size() * _scale), false, near)


func _draw_marks() -> void:
	for at in pins:
		_stamp("pin", _on_page(spot(at)), 26.0, 0.0, 0.92)
	if goal.is_finite():
		_stamp("star", _on_page(spot(goal)), 24.0, 0.5)
	_draw_me()


## 걸어온 듯한 점선
func _draw_way() -> void:
	if way.is_empty():
		return
	var line := PackedVector2Array([_on_page(spot(me))])
	for at in way:
		line.append(_on_page(spot(Vector3(at.x, _height(at), at.z))))
	var left := 5.0
	for i in line.size() - 1:
		var step := line[i + 1] - line[i]
		var long := step.length()
		var at := left
		while at < long:
			var from := line[i] + step * (at / long)
			draw_line(from, from + step.normalized() * minf(5.0, long - at), Color(RED, 0.85), 2.4, true)
			at += 10.0
		left = at - long


## 숲으로 갈수록 낮아지는 땅. 지도에 점선을 얹는 데에만 쓴다
static func _height(at: Vector3) -> float:
	if City.holds(at):
		return lerpf(-5.0, -1.0, smoothstep(-150.0, -205.0, at.z)) + 3.7 * smoothstep(-238.0, -244.5, at.z)
	if Wilds.holds(at):
		return Wilds.height(at.x, at.z)
	if Mountain.on_land(at):
		return Mountain.near_path(at).y
	return -smoothstep(-22.0, -46.0, at.z) * 2.6 - smoothstep(-60.0, -96.0, at.z) * 1.4 + smoothstep(-100.0, -112.0, at.z) * 0.4


func _draw_names() -> void:
	_names.clear()
	var font: Font = NoteStyle.FONT
	var keys := Landmarks.PLACES.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return Landmarks.PLACES[a][3] < Landmarks.PLACES[b][3])
	if chosen:                     # 고른 곳은 늘 보인다
		keys.erase(chosen)
		keys.push_front(chosen)
	for key: String in keys:
		if _scale < FADE.y and key not in TOWNS and key != chosen:
			continue
		var one: Array = Landmarks.PLACES[key]
		if key in Landmarks.FOUND and key not in found or one[3] > _scale and key != chosen:
			continue
		var at := _on_page(spot(one[1]))
		if not Rect2(Vector2(-30, -10), size + Vector2(60, 20)).has_point(at):
			continue
		var big := 22 if one[3] == 0.0 else 19
		var name := Landmarks.place_name(key)
		var wide := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		var box := Rect2(at + Vector2(-wide * 0.5, 4), Vector2(wide, big))
		if _names.values().any(func(other: Rect2) -> bool: return other.grow(1).intersects(box)):
			continue
		_names[key] = box
		var foot := box.position + Vector2(0, big * 0.80)
		draw_string_outline(font, foot, name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 6, HALO)
		draw_string(font, foot, name, HORIZONTAL_ALIGNMENT_LEFT, -1, big, RED if key == chosen else INK)
		draw_circle(at, 2.6, HALO)
		draw_circle(at, 1.8, RED if key == chosen else INK)


func _draw_me() -> void:
	var at := _on_page(spot(me))
	# 기울여 본 지도이므로 화살표도 눕힌 방향으로 돌린다
	var way_ := Vector2(-sin(facing), -cos(facing) * sin(TILT))
	_over.draw_circle(at, 15.0, Color(HALO, 0.6), true, -1, true)
	_stamp("me", at, 26.0, 0.5, 1.0, way_.angle() + PI * 0.5)


func _stamp(kind: String, at: Vector2, wide: float, foot := 0.0, alpha := 1.0, turn := 0.0) -> void:
	_over.draw_set_transform(at, turn)
	_over.draw_texture_rect(Face.mark(kind), Rect2(Vector2(-wide * 0.5, -wide * (1.0 - foot)), Vector2(wide, wide)), false, Color(1, 1, 1, alpha))
	_over.draw_set_transform(Vector2.ZERO)
