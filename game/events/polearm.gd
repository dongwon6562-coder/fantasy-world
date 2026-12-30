class_name Polearm
extends Node3D
## 사람이 오른손에 세워 든 창. 밑동은 땅을 짚고, 내지를 때는 앞으로 눕는다.

const HELD := Vector3(-0.30, 1.12, 0.22)         ## 쥔 손. 키 175cm인 사람의 좌표
const UP := Vector3(-0.05, 1.0, 0.03)
const AHEAD := Vector3(0.10, 0.10, 1.0)
const THRUST := 0.75

var when := Callable()            ## 있으면 참일 때만 들고 있는다

var _body: PersonBody
var _spear: Node3D
var _span := Vector2(-1.0, 1.0)
var _held := false
var _push := 9.0                  # 내지르기 시작한 뒤 흐른 시간


func setup(body: PersonBody) -> void:
	_body = body


func _ready() -> void:
	top_level = true
	_spear = Arms.make("spear")
	_span = Arms.span("spear")
	add_child(_spear)
	for part: GeometryInstance3D in _spear.find_children("*", "GeometryInstance3D", true, false):
		part.layers |= 2
		part.visibility_range_end = 40.0


## 앞으로 내지른다
func thrust() -> void:
	_push = 0.0


func _process(delta: float) -> void:
	_push += delta
	visible = _body.owner.visible and not _body.fallen and (not when.is_valid() or when.call())
	if not visible:
		if _held:
			_held = false
			_body.grasp.erase("right")
		return
	_held = true
	var tall := _body.height() / 1.75
	var t := _push / THRUST
	var low := 0.0 if t >= 1.0 else smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.65, 1.0, t))
	var out := 0.0 if t >= 1.0 else smoothstep(0.25, 0.42, t) * (1.0 - smoothstep(0.5, 0.85, t))
	var along := UP.normalized().slerp(AHEAD.normalized(), low)
	var hand := (HELD + Vector3(0.10 * low, 0.04 * low, -0.16 * low + 0.42 * out)) * tall
	_body.grasp["right"] = {at = hand, along = along, much = 1.0, fist = 0.9}
	var place := _body.skeleton.global_transform.orthonormalized()
	var side := along.cross(Vector3.RIGHT).normalized()
	var turn := Basis(side.cross(along).normalized(), side, along)       # 창끝이 +z다
	var foot := lerpf(hand.y - 0.02, 0.75, low)                          # 세웠을 때는 밑동이 땅에 닿는다
	global_transform = place * Transform3D(turn, hand - along * (foot + _span.x))


func _exit_tree() -> void:
	if _body != null and _held:
		_body.grasp.erase("right")
