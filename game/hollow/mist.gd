class_name HollowMist
extends Node3D
## 빈터를 감춘 안개. 둘레에 두꺼운 안개 덩이를 세우고, 걷힌 뒤에는 발목 높이의 옅은 안개만 남는다.

const THICK := 0.92
const THIN := 0.20

var _look := ShaderMaterial.new()
var _low := ShaderMaterial.new()
var _dense := 1.0
var _goal := 1.0
var _screen := CanvasLayer.new()
var _white := ColorRect.new()


func _init(ring: Array, middle: Vector3) -> void:
	var shader: Shader = load("res://hollow/shaders/mist.gdshader")
	_look.shader = shader
	_low.shader = shader
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i in range(0, ring.size(), 3):          # 둘레를 두 겹으로 두른다
		for row in 2:
			var far := 0.80 + 0.22 * row
			var at := middle + (Vector3(ring[i], ring[i + 1], ring[i + 2]) - middle) * far
			_puff(_look, at + Vector3(dice.randf_range(-0.8, 0.8), 1.6 + 1.7 * row, dice.randf_range(-0.8, 0.8)), Vector2(6.4, 5.4), dice.randf() * 50.0, 60.0)
	for i in 11:
		var a := i * 2.4
		if absf(angle_difference(a, 0.72)) < 0.75:          # 고목 집이 있는 쪽은 비운다
			continue
		_puff(_low, middle + Vector3(cos(a), 0, sin(-a)) * (2.0 + i * 0.6) + Vector3(0, 0.35, 0), Vector2(5.5, 1.3), dice.randf() * 50.0, 32.0)


func _ready() -> void:
	_screen.layer = 8
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.color = Color(0.80, 0.84, 0.84, 0.0)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.visible = false
	_screen.add_child(_white)
	add_child(_screen)


func _puff(look: ShaderMaterial, at: Vector3, size: Vector2, seed_: float, upto: float) -> void:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	node.mesh = quad
	node.material_override = look
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = upto
	node.extra_cull_margin = 4.0
	node.set_instance_shader_parameter("seed", seed_)
	add_child(node)


func clear(on: bool, at_once := false) -> void:
	_goal = 0.0 if on else 1.0
	if at_once:
		_dense = _goal


## 온통 하얘졌다가 다시 걷힌다. 가장 짙을 때 change를 부른다
func swallow(change: Callable) -> void:
	_white.visible = true
	_white.color = Color(0.80, 0.84, 0.84).lerp(Color(0.05, 0.06, 0.08), Day.night)
	_white.color.a = 0.0
	var tween := create_tween()
	tween.tween_property(_white, "color:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(change)
	tween.tween_interval(0.5)
	tween.tween_property(_white, "color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_white.visible = false


func _process(delta: float) -> void:
	_dense = move_toward(_dense, _goal, delta / 5.0)
	_look.set_shader_parameter("dense", THICK * _dense)
	_low.set_shader_parameter("dense", maxf(THIN * lerpf(0.35, 1.0, Day.night), _dense * 0.6))
	for node: Node3D in get_children().filter(func(one: Node) -> bool: return one is MeshInstance3D and (one as MeshInstance3D).material_override == _look):
		node.visible = _dense > 0.01
