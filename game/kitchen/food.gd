class_name Food
extends Node3D
## 손에 들고 먹는 것의 바탕. 빵(Bread), 수프(Soup), 사과(Apple)가 이것을 이어받는다.

var origin := "gift"             ## 어디서 났는가

var eaten := 0:                  ## 지금까지 먹은 입
	set(value):
		eaten = value
		_show_eaten()


func _show_eaten() -> void:
	pass


## 몇 입에 다 먹는가
func bites() -> int:
	return 3


func is_food() -> bool:
	return true


## 단추에 쓸 말
func verb() -> String:
	return "한 입 먹기"


## 첫 입에 드는 생각. 할 말이 없으면 빈 글
func taste() -> String:
	return ""


## 한 입에 차는 배
func filling() -> float:
	return 0.1


## 한 입에 낫는 상처
func healing() -> float:
	return Wounds.MEAL


## 베어 물 때와 삼킬 때의 소리
func sounds() -> Array:
	return ["res://player/bite.ogg", "res://player/chew.ogg"]


func has_crumbs() -> bool:
	return true


## 제 손까지 함께 그리는가. 참이면 손바닥을 편 손을 감춘다
func brings_hand() -> bool:
	return false


## 제 손까지 그리는 것이 남의 손에 있는 동안 그 손을 감춘다
func show_hand(_on: bool) -> void:
	pass


## 건넬 때 손바닥에 올리지 않고 옆을 감싸 쥐는가
func is_gripped() -> bool:
	return false


## 다 먹었을 때 몸에 남는 것
func leave_in(_eater: Node3D) -> void:
	pass


func remember() -> Dictionary:
	return {}


## 기억해 둔 먹을 것을 되살린다
static func revive(kept: Dictionary) -> Food:
	match kept.get("kind", "bread"):
		"soup":
			return Soup.revive(kept)
		"ale":
			return Ale.revive(kept)
		"wine":
			return Wine.revive(kept)
		"goatwine":
			return GoatWine.revive(kept)
		"cheesebread":
			return CheeseBread.revive(kept)
		"pumpkinpie":
			return PumpkinPie.revive(kept)
		"apple":
			return Apple.revive(kept)
	return Bread.revive(kept)
