class_name Fiddler
extends Node3D
## 이졸데 곁에서 북과 피리를 맡은 사람. 악기를 쥐고 춤곡의 박자에 맞춰 손을 움직인다. 모형은 art/festival/instruments.py.

const HOLES := [Vector3(-0.115, 0, 0.012), Vector3(-0.285, 0, 0.012)]     ## 피리에서 본 왼손과 오른손

var _guest: Guest
var _feast: Feast
var _kind := ""
var _mesh: Node3D
var _much := 0.0
var _last := 0


func setup(guest: Guest, kind: String, feast: Feast) -> void:
	_guest = guest
	_kind = kind
	_feast = feast
	top_level = true
	_mesh = load("res://events/models/%s.glb" % kind).instantiate()
	PersonLook.dress(_mesh, "lute")
	for mesh: GeometryInstance3D in _mesh.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 30.0
	add_child(_mesh)
	_mesh.visible = false


func _process(delta: float) -> void:
	var body := _guest.body
	var ready: bool = _guest.here and not _guest.errand._talk.harm.is_out() and body.walk.is_seated() and body.walk.sitting > 0.98
	_much = move_toward(_much, float(ready), delta / 0.6)
	_mesh.visible = _much > 0.0
	if _much <= 0.0:
		body.grasp.erase("left")
		body.grasp.erase("right")
		return
	var now := _feast.beats() if _feast.is_dancing() else 0.0
	var on := smoothstep(0.0, 1.0, _much)
	if _kind == "flute":
		_blow(body, now, on)
	else:
		_drum(body, now, on)


## 피리를 입술에 대고 옆으로 뻗어 든다. 쉴 때는 무릎께로 내린다
func _blow(body: PersonBody, now: float, on: float) -> void:
	var up := on * (1.0 if _feast.is_dancing() and _guest.is_free() else 0.25)
	var mouth := body.seen_from() + Vector3(-0.004, -0.076, 0.052)
	var low := Vector3(0.10, body.waist[3] + 0.16 if not body.waist.is_empty() else 1.0, 0.26)
	var at := low.lerp(mouth, smoothstep(0.0, 1.0, up))
	at.y += sin(now * PI) * 0.004
	var turn := Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, 0.10)
	var hold := Transform3D(turn, at)
	global_transform = body.skeleton.global_transform * hold
	body.grasp.left = {at = hold * HOLES[0], along = turn * Vector3(-0.35, 0.85, 0.35), much = on, fist = 0.55 + 0.10 * sin(now * TAU)}
	body.grasp.right = {at = hold * HOLES[1], along = turn * Vector3(0.45, 0.80, 0.35), much = on, fist = 0.55 + 0.10 * sin(now * TAU + 2.0)}


## 무릎에 세운 북을 왼손으로 붙들고 오른손의 채로 친다. 첫 박은 세게, 나머지는 가볍게
func _drum(body: PersonBody, now: float, on: float) -> void:
	var hips: float = body.waist[3] if not body.waist.is_empty() else 0.5
	var at := Vector3(0.09, hips - 0.13, 0.31)
	var turn := Basis(Vector3.UP, -0.55) * Basis(Vector3.RIGHT, -0.30)
	global_transform = body.skeleton.global_transform * Transform3D(turn, at)
	body.grasp.left = {at = at + turn * Vector3(0.10, 0.205, -0.02), along = turn * Vector3(-1.0, 0.1, 0.0), much = on, fist = 0.75}
	var part := fmod(now, 1.0)
	var strong := 1.0 if int(now) % 4 == 0 else 0.65
	var lift := (sin(PI * minf(part * 1.15, 1.0)) * 0.13 * strong) if _feast.is_dancing() else 0.05
	body.grasp.right = {at = at + turn * Vector3(-0.10, -0.02, 0.09 + lift), along = turn * Vector3(0.45, 0.55, -0.55), much = on, fist = 0.85}
	if _mesh.has_node("wood__stick"):
		var stick: Node3D = _mesh.get_node("wood__stick")
		stick.position = Vector3(-0.10, -0.02, 0.09 + lift)
		stick.rotation = Vector3(0.0, 0.5 + lift * 2.0, 0.0)


func _exit_tree() -> void:
	if _guest.body != null:
		_guest.body.grasp.erase("left")
		_guest.body.grasp.erase("right")
