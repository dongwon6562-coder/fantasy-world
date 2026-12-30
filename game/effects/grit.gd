class_name Grit
extends CanvasLayer
## 눈에 든 모래. 화면 가장자리부터 뿌옇게 흐려졌다가 몇 초에 걸쳐 걷힌다.

const LAST := 3.2

var _time := 0.0
var _look := ShaderMaterial.new()


static func throw(parent: Node) -> void:
	for old: Node in parent.get_tree().get_nodes_in_group("grit"):
		old._time = minf(old._time, 0.25)
		return
	parent.add_child(Grit.new())


func _ready() -> void:
	layer = 4
	add_to_group("grit")
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = load("res://effects/grit.gdshader")
	veil.material = _look
	add_child(veil)


func _process(delta: float) -> void:
	_time += delta
	_look.set_shader_parameter("much", smoothstep(0.0, 0.10, _time) * (1.0 - smoothstep(0.7, LAST, _time)))
	if _time > LAST:
		queue_free()
