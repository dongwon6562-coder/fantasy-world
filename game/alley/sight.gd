class_name Sight
extends Node
## 지금 서 있는 칸에서 집과 담에 가려 보이지 않는 조각은 그리지 않는다. 무엇이 보이는지는 art/light/sight.gd가 미리 재서 sight.json에 적어 둔다.
## 재지 않은 자리(집 안, 숲, 높은 곳)에서는 모두 그린다. 보이고 안 보이는 것을 따로 정하는 곳이 많아서 visible은 건드리지 않는다.

const TALLEST := 2.4             ## 땅에서 이보다 높은 눈은 재지 않았다

const HILL := Vector2(88.0, 178.0)       ## 마을과 동쪽 고개 사이의 비탈. 어디서든 보이는 것을 한데 모아 재었다

## 잰 것을 적은 파일과, 조각의 이름이 시작되는 노드
var file := "res://alley/sight.json"
var ground := Callable()     ## 땅의 높이. 비어 있으면 골목의 높이

var _cell := 3.0
var _cells := {}                 # 칸: 보이는 조각을 적은 비트
var _pieces: Array[GeometryInstance3D] = []
var _layers := PackedInt32Array()     # 본디 있던 층
var _casts := PackedInt32Array()      # 본디 드리우던 그림자
var _hidden := PackedByteArray()
var _at := ""


func _ready() -> void:
	if not FileAccess.file_exists(file):
		set_process(false)
		return
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	_cell = kept.cell
	for cell: String in kept.cells:
		_cells[cell] = Marshalls.base64_to_raw(kept.cells[cell])
	_gather.call_deferred(kept.names)        # 골목이 조각마다 층과 그림자를 정한 다음에


## 조각의 이름은 골목 장면에서 센 것이다
func base() -> Node:
	return get_tree().get_first_node_in_group("outside").get_parent()


func _gather(names: Array) -> void:
	for path: String in names:
		var piece := base().get_node_or_null(path) as GeometryInstance3D
		_pieces.append(piece)
		_layers.append(piece.layers if piece else 0)
		_casts.append(piece.cast_shadow if piece else 0)
	_hidden.resize(_pieces.size())


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _pieces.is_empty():
		return
	var eye := camera.global_position
	var at := "%d,%d" % [floori(eye.x / _cell), floori(eye.z / _cell)]
	if Place.is_indoors(eye) or eye.y > _floor(eye) + TALLEST or not _cells.has(at):
		at = ""
	if at == "" and _cells.has("hill") and eye.x > HILL.x and eye.x < HILL.y and not Place.is_indoors(eye):
		at = "slope" if eye.x > Outside.SLOPE and _cells.has("slope") else "hill"
	if at != _at:
		_at = at
		_show()


## 골목은 아치 쪽으로 내려가고 광장과 아랫마을은 평평하다
func _floor(eye: Vector3) -> float:
	if ground.is_valid():
		return ground.call(Vector2(eye.x, eye.z))
	return -1.3 * smoothstep(-12.0, -26.0, eye.z)


func _show() -> void:
	var bits: PackedByteArray = _cells.get(_at, PackedByteArray())
	for i in _pieces.size():
		var hide := int(not bits.is_empty() and bits[i >> 3] >> (i & 7) & 1 == 0)
		if hide == _hidden[i] or _pieces[i] == null:
			continue
		_hidden[i] = hide
		if _casts[i] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			_pieces[i].layers = 0 if hide else _layers[i]
			if _pieces[i].has_node("thin"):      # 멀리서 대신 그리는 성긴 잎
				_pieces[i].get_node("thin").layers = _pieces[i].layers
		else:                    # 보이지 않는 것도 그림자는 보일 수 있다
			_pieces[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hide else _casts[i] as GeometryInstance3D.ShadowCastingSetting
