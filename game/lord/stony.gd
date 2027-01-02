class_name Stony
extends CanvasLayer
## 돌닭과 눈이 마주치면 몸이 굳는다. 굳어 가는 동안 눈가가 잿빛으로 좁아지고 걸음이 무거워지다가, 다 굳으면 잠깐 꼼짝하지 못한다.

const LOOK := "shader_type canvas_item;
uniform float much = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV - 0.5;
	float edge = length(p * vec2(1.15, 1.0)) + (noise(UV * 9.0) - 0.5) * 0.16 + (noise(UV * 31.0) - 0.5) * 0.06;
	float near = smoothstep(1.02 - 0.95 * much, 1.12 - 0.72 * much, edge);
	float grain = noise(UV * 140.0) * 0.5 + noise(UV * 60.0) * 0.5;
	COLOR = vec4(vec3(0.34, 0.33, 0.31) * (0.62 + 0.5 * grain), near * smoothstep(0.0, 0.15, much) * 0.94);
}"
const HOLD := 1.7                ## 다 굳었을 때 꼼짝 못 하는 동안

static var here: Stony

var much := 0.0                  ## 굳은 정도 0~1
var held := 0.0
var _fed := 0.0
var _rect := ColorRect.new()


static func on(tree: SceneTree) -> Stony:
	if not is_instance_valid(here):
		here = Stony.new()
		tree.current_scene.add_child(here)
	return here


func _ready() -> void:
	layer = 3
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = LOOK
	_rect.material = look
	_rect.visible = false
	add_child(_rect)


## 노려보는 눈을 마주 보고 있다. 다 굳으면 참
func feed(amount: float) -> bool:
	if held > 0.0:
		return false
	_fed = 0.25
	much = minf(much + amount, 1.0)
	if much < 1.0:
		return false
	held = HOLD
	return true


func _process(delta: float) -> void:
	_fed -= delta
	if held > 0.0:
		held -= delta
		if held <= 0.0:
			much = 0.55
	elif _fed < 0.0:
		much = move_toward(much, 0.0, delta * 0.45)
	_rect.visible = much > 0.01
	if not _rect.visible:
		return
	_rect.material.set_shader_parameter("much", much)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player != null:
		if held > 0.0:
			player.slow(0.0, 0.1)
		elif much > 0.1:
			player.slow(1.0 - 0.65 * much, 0.1)
