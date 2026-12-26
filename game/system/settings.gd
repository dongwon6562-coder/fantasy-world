extends Node
## 플레이어가 고른 설정. 저장 칸과 상관없이 하나만 있고, 처음부터 다시 시작해도 남는다.

const FILE := "user://settings.json"
const USUAL := {"look": 1.0, "flip": false, "sound": 1.0, "voice": 1.0}

var look := 1.0                  ## 화면을 끌 때 도는 빠르기의 배수
var flip := false                ## 위아래를 뒤집는다
var sound := 1.0:                ## 모든 소리의 크기. 0이면 소리를 끈다
	set(value):
		sound = value
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.0001)))
		AudioServer.set_bus_mute(0, value < 0.01)
var voice := 1.0                 ## 사람 목소리의 크기


func _ready() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not kept is Dictionary:
		return
	look = clampf(float(kept.get("look", look)), 0.3, 2.5)
	flip = bool(kept.get("flip", flip))
	sound = clampf(float(kept.get("sound", sound)), 0.0, 1.0)
	voice = clampf(float(kept.get("voice", voice)), 0.0, 1.0)


func keep() -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({look = look, flip = flip, sound = sound, voice = voice}))


func reset() -> void:
	for name: String in USUAL:
		set(name, USUAL[name])
	keep()


## 목소리의 크기를 데시벨로
func voice_db() -> float:
	return linear_to_db(maxf(voice, 0.0001))
