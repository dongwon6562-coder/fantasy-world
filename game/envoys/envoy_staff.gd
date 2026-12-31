class_name EnvoyStaff
extends Node3D
## 이즈릭이 땅에 짚고 선 지팡이. 꼭대기에 뿔 없는 왕이 스스로 자른 뿔 조각이 묶여 있다. 모형은 art/envoys/envoy_gear.py가 만든다.
## 서 있을 때는 끝이 땅에 닿아 있고, 걸으면 한 걸음 걸러 앞으로 옮겨 짚는다.

const LENGTH := 0.815            ## 쥐는 자리에서 땅까지
const AT := Vector3(-0.275, 0.80, 0.135)      ## 오른손 자리. 모델의 좌표
const STRIDE := 1.15             ## 지팡이를 한 번 옮기는 동안 걷는 거리

var _body: PersonBody
var _staff: Node3D
var _walked := 0.0
var _last := Vector3.ZERO
var _lean := 0.0


func setup(body: PersonBody) -> void:
	_body = body
	_staff = Arms.make("envoy_staff")
	_staff.top_level = true
	for part: GeometryInstance3D in _staff.find_children("*", "GeometryInstance3D", true, false):
		part.layers |= 2
		part.visibility_range_end = 46.0
	add_child(_staff)


func _process(delta: float) -> void:
	if _body == null or _body.asleep:
		return
	var down := _body.is_lying() or _body.fallen
	_staff.visible = not down
	if down:
		_body.grasp.erase("right")
		return
	var here := _body.skeleton.global_position
	var moving := _body.is_moving()
	if moving:
		_walked += Vector2(here.x - _last.x, here.z - _last.z).length()
	_last = here
	var part := fposmod(_walked / STRIDE, 1.0)
	var swing := cos(part * TAU) * 0.17 if moving else 0.0       # 앞에 짚고, 몸이 지나가고, 다시 옮긴다
	_lean = lerpf(_lean, swing, 1.0 - exp(-10.0 * delta))
	var lift := maxf(-sin(part * TAU), 0.0) * 0.05 if moving else 0.0
	var hand := AT + Vector3(0, lift, _lean * 0.35)
	var along := Vector3(-0.02, 1.0, -_lean * 0.9 + 0.03).normalized()
	_body.grasp.right = {at = hand, along = along, much = 1.0, wide = 0.7}
	if _body.grasp.right.has("held_at"):
		hand = _body.grasp.right.held_at
	var turn := Basis.looking_at(-along, Vector3(0, 0, -1))
	_staff.global_transform = _body.skeleton.global_transform.orthonormalized() * Transform3D(turn, hand)
