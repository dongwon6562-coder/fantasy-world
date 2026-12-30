class_name Stow
extends Node
## 멀어진 곳의 모형과 그림을 내려놓고, 돌아오면 뒤에서 읽어 다시 입힌다. 노드와 하던 일은 그대로 둔다.
## 파일에서 읽은 것만 내려놓는다. 다른 곳이 함께 쓰는 그림은 엔진이 그대로 쥐고 있다.

const STEP_MS := 1.5             ## 한 장에 이 시간까지만 일한다

var out := false                 ## 내려놓은 채로 두고 싶은가

var _roots: Array[Node]
var _things := []                # [무엇, 자리, 파일, 덧입힌 재질]
var _done := 0                   # 이만큼 내려놓았다
var _ahead: Ahead

var _queue := []                 # 모으는 동안 아직 보지 않은 노드
var _ours := []
var _looks := {}                 # 이미 본 재질
var _turn := 0


func _init(roots: Array[Node]) -> void:
	_roots = roots


## 하나도 내려놓지 않은 온전한 모습인가
func is_whole() -> bool:
	return _done == 0


func is_empty() -> bool:
	return out and _done > 0 and _done == _things.size()


func _process(_delta: float) -> void:
	if out:
		_take_down()
	elif _done > 0:
		_bring_back(false)
	else:
		_queue.clear()               # 모으다 만 것은 버리고 다음에 새로 모은다


## 곧바로 보여야 할 때 기다리지 않고 모두 되돌린다
func finish() -> void:
	out = false
	if _done > 0:
		_bring_back(true)


func _take_down() -> void:
	var from := Time.get_ticks_usec()
	if _done == 0 and not _gather(from):
		return
	while _done < _things.size():
		var one: Array = _things[_done]
		_done += 1
		if is_instance_valid(one[0]):
			if one[1] == "":
				one[0].mesh = null
			else:
				one[0].set_shader_parameter(one[1], null)
		if _is_late(from):
			return
	_ahead = null


func _is_late(from: int) -> bool:
	return Time.get_ticks_usec() - from > STEP_MS * 1000.0


func _bring_back(now: bool) -> void:
	if _ahead == null:
		var files := PackedStringArray()
		var seen := {}
		for one: Array in _things.slice(0, _done):
			var file: String = one[2].get_slice("::", 0)
			if not seen.has(file):
				seen[file] = true
				files.append(file)
		_ahead = Ahead.new(files)
	if now:
		_ahead.wait()
	elif not _ahead.is_ready():
		return
	var from := Time.get_ticks_usec()
	while _done > 0:
		_done -= 1
		var one: Array = _things[_done]
		if is_instance_valid(one[0]):
			if one[1] != "":
				if one[0].get_shader_parameter(one[1]) == null:       # 그사이 새로 입힌 것은 그대로 둔다
					one[0].set_shader_parameter(one[1], load(one[2]))
			elif one[0].mesh == null:
				one[0].mesh = load(one[2])
				for i: int in one[3]:
					one[0].set_surface_override_material(i, one[3][i])
		if not now and _is_late(from):
			return
	_ahead = null
	_things.clear()


## 내려놓을 것을 몇 장에 나누어 모은다. 다 모았으면 참
func _gather(from: int) -> bool:
	if _queue.is_empty():
		_things.clear()
		_looks.clear()
		_queue = [get_tree().root]
		_ours.clear()
		for root in _roots:
			if is_instance_valid(root):
				_ours.append(root)
		_turn = 0
	while _turn < 2:                 # 먼저 다른 곳을 훑는다. 손과 칼처럼 다른 곳도 함께 쓰는 재질은 건드리지 않는다
		while not _queue.is_empty():
			var node: Variant = _queue.pop_back()
			if not is_instance_valid(node):
				continue
			if _turn == 0 and node in _ours:
				continue
			_queue.append_array(node.get_children())
			if node is GeometryInstance3D:
				_look_at(node)
			if _is_late(from) and not _queue.is_empty():
				return false
		_turn += 1
		_queue.assign(_ours if _turn == 1 else [])
	return true


func _look_at(node: GeometryInstance3D) -> void:
	_note(node.material_override)
	_note(node.material_overlay)
	var piece := node as MeshInstance3D
	if piece == null or piece.mesh == null:
		return
	var worn := {}
	for i in piece.get_surface_override_material_count():
		var over := piece.get_surface_override_material(i)
		if over:
			worn[i] = over
			_note(over)
	if _turn == 1 and _is_filed(piece.mesh):
		_things.append([piece, "", piece.mesh.resource_path, worn])


func _note(look: Material) -> void:
	if look == null or _looks.has(look):
		return
	_looks[look] = true
	var material := look as ShaderMaterial
	if _turn == 0 or material == null or material.shader == null or material.resource_path.begins_with("res://"):       # 모형에 든 재질은 모형과 함께 간다
		return
	for one: Dictionary in material.shader.get_shader_uniform_list():
		var value: Variant = material.get_shader_parameter(one.name)
		if value is Texture and _is_filed(value):
			_things.append([material, one.name, value.resource_path])


## 다시 읽을 수 있는 파일에서 왔는가
func _is_filed(made: Resource) -> bool:
	return made.resource_path.begins_with("res://") and ResourceLoader.exists(made.resource_path.get_slice("::", 0))
