class_name InnFire
extends BakeryFire
## 여관의 살아 있는 빛: 벽난로의 불꽃과 불티, 등불, 촛불, 장작 타는 소리.

const GRATE := Vector3(-5.72, 0.10, -6.85)
## 불꽃의 자리(art/inn/rooms.py의 LANTERNS, CANDLES와 같다)
const HALL := [Vector3(-2.75, 1.96, -2.35), Vector3(-1.65, 2.04, -6.95), Vector3(-4.95, 4.76, -1.05), Vector3(-1.52, 0.987, -7.42), Vector3(-5.30, 1.735, -6.15)]
const MINE := [Vector3(-2.32, 3.76, -3.62)]

var _hall := Node3D.new()
var _mine := Node3D.new()
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	add_child(_hall)
	add_child(_mine)
	_into = _hall
	var fire := {speed = 1.25, wild = 1.0, strength = 0.85}
	for spot: Array in [[0.0, 0.0, 0.46, 0.62], [0.06, 0.20, 0.34, 0.44], [0.06, -0.20, 0.36, 0.48], [-0.08, 0.11, 0.40, 0.58], [-0.08, -0.12, 0.36, 0.54], [0.14, 0.04, 0.30, 0.34]]:
		_flame(GRATE + Vector3(spot[0], 0, spot[1]), spot[2], spot[3], fire)
	for at: Vector3 in HALL:
		_flame(at, 0.026, 0.055, CANDLE)
	_add_sparks(GRATE + Vector3(0, 0.18, 0))
	_sound = _add_sound(GRATE + Vector3(0.2, 0.2, 0))
	_into = _mine
	for at: Vector3 in MINE:
		_flame(at, 0.026, 0.055, CANDLE)
	Day.changed.connect(_follow_time)
	_follow_time()


func show_parts(hall: bool, mine: bool) -> void:
	_hall.visible = hall
	_sound.stream_paused = not hall
	_mine.visible = mine


## 내 방의 촛불은 해가 뜨면 끈다
func _follow_time() -> void:
	for flame: Node3D in _mine.get_children():
		flame.visible = Day.light < 0.3
