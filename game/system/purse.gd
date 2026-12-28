extends Node
## 플레이어가 가진 돈. 이 세계의 동전만 센다. 주고받을 때마다 소리와 글로 알린다.

const COUNT := ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열"]

signal moved(amount: int)       ## 받으면 0보다 크고 내면 작다

var coins := 0
var _clink := AudioStreamPlayer.new()


func _ready() -> void:
	_clink.volume_db = -8.0
	add_child(_clink)
	Memory.keep(self, "purse")


func remember() -> Dictionary:
	return {coins = coins}


func recall(kept: Dictionary) -> void:
	coins = maxi(int(kept.get("coins", 0)), 0)


func has(amount: int) -> bool:
	return coins >= amount


func gain(amount: int) -> void:
	coins += amount
	_tell("동전 %s 닢을 받았다." % words(amount))
	moved.emit(amount)


## 낼 돈이 모자라면 아무 일도 하지 않고 거짓을 돌려준다
func pay(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	_tell("동전 %s 닢을 냈다." % words(amount))
	moved.emit(-amount)
	return true


## 3은 "세", 12는 "12"
func words(amount: int) -> String:
	return COUNT[amount] if amount > 0 and amount < COUNT.size() else str(amount)


func _tell(what: String) -> void:
	_clink.stream = load("res://system/coins.ogg")
	_clink.pitch_scale = randf_range(0.94, 1.06)
	_clink.play()
	get_tree().call_group("notice", "tell", "%s 남은 돈은 %s." % [what, "동전 %s 닢" % words(coins) if coins > 0 else "없다"])
