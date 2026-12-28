class_name HearthFire
extends BakeryFire
## 아랫마을의 불 하나: 집 안의 벽난로와 촛불, 또는 대장간의 화로.

var candles: Array[Vector3] = []
var only_candles := false        ## 촛불만 켠다
var tongues := [[0.0, 0.0, 0.46, 0.62], [0.06, 0.20, 0.34, 0.44], [0.06, -0.20, 0.36, 0.48], [-0.08, 0.11, 0.40, 0.58], [-0.08, -0.12, 0.36, 0.54], [0.14, 0.04, 0.30, 0.34]]    ## 불꽃마다 [x, z, 너비, 높이]
var strength := 0.85
var _at: Vector3
var _size := 1.0
var _heard := 0.0
var _sound: AudioStreamPlayer3D


## size는 불의 크기, heard는 소리가 들리는 거리(0이면 방 안에서 들을 때처럼 둔다)
func setup(at: Vector3, size: float, heard: float) -> void:
	_at = at
	_size = size
	_heard = heard


func _ready() -> void:
	for at in candles:
		_flame(at, 0.026, 0.055, CANDLE)
	if only_candles:
		return
	var fire := {speed = 1.25, wild = 1.0, strength = strength}
	for spot: Array in tongues:
		_flame(_at + Vector3(spot[0], 0, spot[1]) * _size, spot[2] * _size, spot[3] * _size, fire)
	_add_sparks(_at + Vector3(0, 0.18, 0))
	add_to_group("warm_fires")
	_sound = _add_sound(_at + Vector3(0, 0.2, 0))
	if _heard > 0.0:
		_sound.max_distance = _heard * 2.0
		_sound.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"


## 불이 타는 자리
func middle() -> Vector3:
	return to_global(_at)


func listen(on: bool) -> void:
	if _sound:
		_sound.stream_paused = not on
