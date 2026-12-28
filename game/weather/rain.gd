extends Node3D
## 보이고 들리는 비와 눈: 빗줄기, 튀는 물방울, 눈송이, 빗소리와 먼 천둥, 젖은 바닥에 비치는 등불.

const HERE := "res://weather/"
const DROPS := 1500              ## 화질이 가장 좋을 때의 빗방울 수
const SPLASHES := 420
const FLAKES := 2600
## 지붕의 그림과 그것이 덮는 땅(낮은 쪽 구석의 x, z와 너비, 깊이). art/weather/weather.py와 같다
const ROOFS := {
	"roofs": Vector4(-32.0, -64.0, 102.0, 128.0),
	"roofs_city": Vector4(-40.0, -256.0, 56.0, 100.0),
}
const GLINTS := ["glint_a", "glint_b", "glint_c"]

var _drops: MultiMeshInstance3D
var _splashes: MultiMeshInstance3D
var _flakes: MultiMeshInstance3D
var _heavy: AudioStreamPlayer
var _light: AudioStreamPlayer
var _thunder := AudioStreamPlayer.new()
var _thunder_in := 25.0
var _glint_in := 0.0
var _under := "roofs"            # 지금 쓰는 지붕의 그림
var _plenty := 1.0               # 화질에 따른 빗방울의 비율


func _ready() -> void:
	add_to_group("quality")
	_drops = _scatter("rain", DROPS)
	_splashes = _scatter("splash", SPLASHES)
	_flakes = _scatter("flake", FLAKES)
	_heavy = _loop("rain")
	_light = _loop("drizzle")
	add_child(Footprints.new())
	_thunder.stream = load(HERE + "sounds/thunder.ogg")
	_thunder.bus = "Outside"
	add_child(_thunder)
	set_quality(Quality.LEVELS[Quality.level])


func set_quality(now: Dictionary) -> void:
	_plenty = lerpf(0.45, 1.0, clampf(inverse_lerp(0.4, 1.0, now.grass), 0.0, 1.0))
	_drops.multimesh.visible_instance_count = int(DROPS * _plenty)
	_splashes.multimesh.visible_instance_count = int(SPLASHES * _plenty)
	_flakes.multimesh.visible_instance_count = int(FLAKES * _plenty)


func _scatter(shader: String, amount: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	many.mesh = quad
	many.instance_count = amount
	for i in amount:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var material := ShaderMaterial.new()
	material.shader = load(HERE + "shaders/%s.gdshader" % shader)
	material.render_priority = 2
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-200, -40, -200), Vector3(400, 80, 400))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _loop(sound: String) -> AudioStreamPlayer:
	var stream: AudioStreamOggVorbis = load(HERE + "sounds/%s.ogg" % sound)
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Outside"
	add_child(player)
	return player


func _process(delta: float) -> void:
	var rain: float = Weather.rain
	var outdoors: bool = not get_tree().get_first_node_in_group("outside").is_hidden()
	_drops.visible = rain > 0.01 and outdoors
	_flakes.visible = Weather.snowfall > 0.01 and outdoors
	_splashes.visible = rain > 0.05 and outdoors
	_hush(_heavy, smoothstep(0.35, 1.0, rain), -5.0)
	_hush(_light, smoothstep(0.0, 0.3, rain) * (1.0 - 0.6 * smoothstep(0.5, 1.0, rain)), -6.0)
	if rain > 0.7:
		_thunder_in -= delta
		if _thunder_in <= 0.0:
			_thunder_in = randf_range(35.0, 95.0)
			_thunder.pitch_scale = randf_range(0.8, 1.05)
			_thunder.volume_db = randf_range(-13.0, -4.0)
			_thunder.play()
	_glint_in -= delta
	if _glint_in <= 0.0:
		_glint_in = 0.4
		_mirror_lamps()
		_look_up()


## 큰 도시에 다가가면 도시의 지붕을, 돌아오면 마을의 지붕을 쓴다
func _look_up() -> void:
	var camera := get_viewport().get_camera_3d()
	var now := "roofs_city" if City.is_built() and camera != null and camera.global_position.z < City.EDGE_Z else "roofs"
	if now != _under:
		_under = now
		RenderingServer.global_shader_parameter_set("roofs", load(HERE + "textures/%s.png" % now))
		RenderingServer.global_shader_parameter_set("roofs_at", ROOFS[now])


func _hush(player: AudioStreamPlayer, level: float, loudest: float) -> void:
	if level <= 0.001:
		player.stop()
		return
	if not player.playing:
		player.play(randf() * 10.0)
	player.volume_db = linear_to_db(level) + loudest


## 가까운 등불 셋을 젖은 바닥에 비춘다
func _mirror_lamps() -> void:
	var lamps: Array[OmniLight3D] = []
	var camera := get_viewport().get_camera_3d()
	if camera != null and Weather.wet > 0.02:
		for lamp: OmniLight3D in get_tree().get_nodes_in_group("street_lamps"):
			if lamp.visible:
				lamps.append(lamp)
		var eye := camera.global_position
		lamps.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	for i in GLINTS.size():
		var value := Vector4.ZERO
		if i < lamps.size():
			var at := lamps[i].global_position
			value = Vector4(at.x, at.y, at.z, lamps[i].light_energy)
		RenderingServer.global_shader_parameter_set(GLINTS[i], value)
