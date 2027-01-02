class_name FoeMarks
extends CanvasLayer
## 몬스터의 머리 위에 이름과 레벨을 적는다. 나와 견주어 색이 달라진다: 흐린 색은 쉬운 상대, 흰색은 비슷한 상대, 주황은 힘든 상대, 붉은색은 달아나야 할 상대.

const FAR := 30.0                ## 나를 노리는 것은 이만큼 멀어도 보인다
const NEAR := 17.0               ## 나를 모르는 것은 가까이 가야 보인다
const MOST := 6
const LOOK := 0.2
const EASY := Color(0.80, 0.83, 0.78)
const EVEN := Color(1.0, 0.965, 0.90)
const HARD := Color(1.0, 0.66, 0.28)
const DEADLY := Color(1.0, 0.30, 0.22)

var _draw := Control.new()
var _seen := {}                  # 몬스터 -> 보이는 정도 0~1
var _clear := {}                 # 지금 눈앞에 있는 것
var _wait := 0.0
@onready var _player: Node3D = get_parent()


func _ready() -> void:
	layer = 6
	add_to_group("foe_marks")
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_paint)
	add_child(_draw)


static func color(level: int, me: int) -> Color:
	var gap := level - me
	if gap >= 25:
		return DEADLY
	return HARD if gap >= 8 else EASY if gap <= -10 else EVEN


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		_find()
	var any := not _seen.is_empty()
	for beast: Variant in _seen.keys():
		if not is_instance_valid(beast):
			_seen.erase(beast)
			continue
		_seen[beast] = move_toward(_seen[beast], float(_clear.has(beast)), delta * 4.0)
		if _seen[beast] <= 0.0:
			_seen.erase(beast)
	if any:
		_draw.queue_redraw()


func _find() -> void:
	_clear.clear()
	if _player.is_working() or _player.wounds.fallen:
		return
	var eye: Camera3D = _player.camera()
	var found := []
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		var far := beast.global_position.distance_to(eye.global_position)
		if far < (FAR if beast.is_hunting() else NEAR) and Foe.shows(beast) and not eye.is_position_behind(beast.chest()):
			found.append([far, beast])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for one: Array in found.slice(0, MOST):
		if _is_seen(eye.global_position, one[1]):
			_clear[one[1]] = true
			if not _seen.has(one[1]):
				_seen[one[1]] = 0.01


func _is_seen(from: Vector3, beast: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, beast.chest(), 1)
	query.exclude = [_player.get_rid()]
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.position.distance_to(beast.chest()) < beast.girth() + 0.6 or beast.is_ancestor_of(hit.collider)


func _paint() -> void:
	var eye: Camera3D = _player.camera()
	var me := Skill.rank()
	var taken: Array[Rect2] = []     # 앞에서 적은 이름의 자리. 겹치면 위로 비킨다
	for beast: Variant in _seen:
		if not is_instance_valid(beast) or eye.is_position_behind(beast.chest()):
			continue
		var top: Vector3 = beast.chest() + Vector3(0, beast.girth() * 0.9 + 0.35, 0)
		if beast is Brute:
			top.y = beast.global_position.y + beast._k.height + 0.12
		var at := eye.unproject_position(top)
		at.y = maxf(at.y, 60.0)
		var far: float = eye.global_position.distance_to(top)
		var size := int(lerpf(20.0, 15.0, clampf(far / FAR, 0.0, 1.0)))
		var level := Foe.level(beast)
		var words := "%s  Lv.%d" % [Foe.NAMES[Foe.kind_of(beast)], level]
		var ink := color(level, me)
		ink.a *= _seen[beast]
		var wide := UiStyle.BOLD.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var corner := (at - Vector2(wide * 0.5, 0)).round()
		var box := Rect2(corner - Vector2(4, size), Vector2(wide + 8, size + 4))
		for other in taken:
			if box.intersects(other):
				box.position.y = other.position.y - box.size.y
		taken.append(box)
		corner.y = box.position.y + size
		_draw.draw_string_outline(UiStyle.BOLD, corner, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.05, 0.03, 0.02, 0.55 * _seen[beast]))
		_draw.draw_string(UiStyle.BOLD, corner, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
		var spots := Knack.spots_of(beast)
		for i in spots:                  # 단검으로 찌른 급소의 표시
			var dot := Vector2(at.x + (i - (Knack.SPOTS - 1) * 0.5) * 13.0, corner.y + 11.0)
			_draw.draw_circle(dot, 5.2, Color(0.05, 0.03, 0.02, 0.5 * _seen[beast]), true, -1.0, true)
			_draw.draw_circle(dot, 4.0, Color(1.0, 0.42, 0.26, _seen[beast]), true, -1.0, true)
