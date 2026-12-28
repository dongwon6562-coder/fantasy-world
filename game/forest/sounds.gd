class_name ForestSounds
extends Node3D
## 숲에 들어서면 들리는 새와 바람, 개울 물소리. 가까울수록 크다. 골목의 소리는 멀어질수록 작아진다.

const LOUD := {"forest": -7.0, "stream": -6.0}

var _players := {}


func _ready() -> void:
	for name: String in LOUD:
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load("res://forest/sounds/%s.ogg" % name)
		stream.loop = true
		player.stream = stream
		player.volume_db = -80.0
		player.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
		add_child(player)
		_players[name] = player


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := camera.global_position
	var water: Vector3 = get_parent().on_stream(at)
	# 겨울에는 가장자리가 얼어 물소리도 여려진다
	_turn("stream", (0.62 if Season.is_winter() else 1.0) * (1.0 - smoothstep(1.5, 26.0, Vector2(at.x - water.x, at.z - water.z).length())))
	# 밤에는 새가 자고, 비가 오면 빗소리가 대신한다
	_turn("forest", smoothstep(-50.0, -72.0, at.z) * (1.0 - Day.night) * (1.0 - 0.7 * Weather.rain) * (1.0 if not Season.is_winter() else 0.42 - 0.2 * Weather.snowfall))


func _turn(name: String, loud: float) -> void:
	var player: AudioStreamPlayer = _players[name]
	if loud <= 0.002:
		if player.playing:
			player.stop()
		return
	if not player.playing:
		player.play(randf() * player.stream.get_length())
	player.volume_db = linear_to_db(loud * loud) + LOUD[name]
