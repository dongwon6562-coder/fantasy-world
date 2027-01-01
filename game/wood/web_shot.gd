class_name WebShot
extends Node3D
## 거미 어미가 뱉은 줄 뭉치. 맞으면 발이 묶여 느려진다. 칼을 휘두를 때마다 더 빨리 풀린다.

const FAST := 13.0
const HOLD := 3.4
const SLOW := 0.32

static var _mesh: Mesh

var _way := Vector3.FORWARD
var _hurt := 0.0
var _foe: Node3D
var _player: Node3D
var _time := 0.0
var _held := 0.0
var _tail: MeshInstance3D
var _from := Vector3.ZERO


static func fly(parent: Node, from: Vector3, way: Vector3, much: float, foe: Node3D, player: Node3D) -> WebShot:
	var made := WebShot.new()
	made._way = way
	made._hurt = much
	made._foe = foe
	made._player = player
	made._from = from
	parent.add_child(made)
	made.global_position = from
	return made


func _ready() -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = _knot()
	ball.material_override = WoodFoe.silk()
	add_child(ball)
	_tail = WoodFoe.thread(0.004)
	add_child(_tail)


## 헝클어진 실뭉치
static func _knot() -> Mesh:
	if _mesh == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		for i in 60:
			var a := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized() * 0.20
			var b := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized() * 0.20
			var side := (b - a).cross(Vector3.UP).normalized() * 0.008
			var up := (b - a).cross(side).normalized() * 0.008
			for w: Vector3 in [side, up]:
				for p: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w, a + w, a - w, b + w, b + w, a - w, b - w]:
					tool.set_normal(p.normalized())
					tool.add_vertex(p)
		_mesh = tool.commit()
	return _mesh


func _physics_process(delta: float) -> void:
	_time += delta
	if _held > 0.0:
		_hold(delta)
		return
	var from := global_position
	var to := from + _way * FAST * delta
	rotate_object_local(Vector3.UP, delta * 7.0)
	var body := Geometry3D.get_closest_point_to_segment(_player.global_position + Vector3(0, 0.9, 0), from, to)
	var off := body - _player.global_position
	global_position = to
	WoodFoe.stretch(_tail, to, to - _way * minf(_from.distance_to(to), 1.6))
	if Vector2(off.x, off.z).length() < 0.48 and off.y > 0.0 and off.y < 1.8:
		_catch()
	elif _time > 1.5:
		queue_free()


func _catch() -> void:
	var was: float = _player.wounds.health
	_player.wounds.hurt(_hurt, _from, "spidermother", null)
	if _player.wounds.health >= was:      # 막았거나 비켰다
		queue_free()
		return
	for other: Node in get_parent().get_children():      # 겹쳐 묶지 않는다
		if other is WebShot and other != self and other._held > 0.0:
			other._held = HOLD
			queue_free()
			return
	_held = HOLD
	get_tree().call_group("notice", "tell", "끈적한 줄이 발을 묶었다.")
	_player.drag *= SLOW
	_tail.visible = false
	scale = Vector3(2.6, 0.9, 2.6)
	_player.blade.swung.connect(_loosen)


func _loosen() -> void:
	_held -= 0.9


func _hold(delta: float) -> void:
	_held -= delta
	global_position = _player.global_position + Vector3(0, 0.12, 0)
	if _held <= 0.0:
		queue_free()


func _exit_tree() -> void:
	if scale.x > 1.5 and is_instance_valid(_player):
		_player.drag /= SLOW
