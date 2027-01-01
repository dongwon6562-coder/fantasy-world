class_name WaterShot
extends Node3D
## 강의 큰 뱀이 뿜은 물덩이. 맞으면 밀려나고, 물에 떨어지면 배를 흔든다.

const FAST := 19.0

static var _ball: Mesh

var _way := Vector3.ZERO
var _much := 0.0
var _foe: RiverFoe
var _player: Node3D
var _time := 0.0


static func fly(parent: Node, from: Vector3, to: Vector3, much: float, foe: RiverFoe, player: Node3D) -> void:
	var made := WaterShot.new()
	var time := from.distance_to(to) / FAST
	made._way = (to - from) / time + Vector3.UP * 4.0 * time      # 포물선을 그려 떨어진다
	made._much = much
	made._foe = foe
	made._player = player
	parent.add_child(made)
	made.global_position = from


func _ready() -> void:
	if _ball == null:
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 14
		ball.rings = 8
		var wet := StandardMaterial3D.new()
		wet.albedo_color = Color(0.62, 0.76, 0.78, 0.72)
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wet.roughness = 0.08
		ball.material = wet
		_ball = ball
	for i in 5:
		var node := MeshInstance3D.new()
		node.mesh = _ball
		node.scale = Vector3.ONE * (1.0 - 0.16 * i)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _physics_process(delta: float) -> void:
	_time += delta
	_way.y -= 8.0 * delta
	global_position += _way * delta
	for i in get_child_count():
		(get_child(i) as Node3D).position = -_way * 0.028 * i + Vector3(sin(_time * 17.0 + i * 2.0), cos(_time * 15.0 + i), 0) * 0.08 * i
	if not is_instance_valid(_foe):
		queue_free()
		return
	var body: Vector3 = _player.global_position + Vector3(0, 0.9, 0)
	if global_position.distance_to(body) < 1.15:
		_foe._rock_boat(1.5)
		_player.wounds.hurt(_much, global_position - _way.normalized(), "riverserpent", _foe)
		if _foe._boat() == null or _foe._boat().standing:
			_player.throw_self((_way * Vector3(1, 0, 1)).normalized(), 5.5)
		_burst()
	elif global_position.y < maxf(Wilds.height(global_position.x, global_position.z), Wilds.water_at(global_position)) or _time > 4.0:
		if global_position.distance_to(body) < 4.0:
			_foe._rock_boat(0.9)
		_burst()


func _burst() -> void:
	_foe._splash(global_position, 3.0)
	queue_free()
