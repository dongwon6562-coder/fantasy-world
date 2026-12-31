extends Node
## 가방에 든 재료. 시장에서 사거나 숲에서 얻어 여관 화덕에서 끓인다.

signal changed

## 재료마다 이름, 한 번에 사는 개수
const ITEMS := {
	"onion": ["양파", 2], "carrot": ["당근", 2], "turnip": ["순무", 2], "apple": ["사과", 2],
	"thyme": ["향초", 1], "root": ["쓴 뿌리", 1],
	"bolete": ["갈색 버섯", 1], "chanterelle": ["노란 버섯", 1], "flyagaric": ["붉은 버섯", 1], "berry": ["산딸기", 2], "trout": ["송어", 1], "egg": ["달걀", 1], "venison": ["사냥 고기", 1],
}
const ROOM := 9                  ## 한 가지를 이만큼까지 넣는다

var inside := {}                 ## 재료 이름: 개수


func _ready() -> void:
	Memory.keep(self, "bag")


func remember() -> Dictionary:
	return {inside = inside.duplicate()}


func recall(kept: Dictionary) -> void:
	inside = {}
	for item: String in kept.get("inside", {}):
		if ITEMS.has(item):
			inside[item] = int(kept.inside[item])
	changed.emit()


func count(item: String) -> int:
	return inside.get(item, 0)


func put(item: String, amount := 1) -> void:
	inside[item] = mini(count(item) + amount, ROOM)
	changed.emit()


## 하나 꺼낸다. 없으면 거짓
func take(item: String) -> bool:
	if count(item) < 1:
		return false
	inside[item] -= 1
	if inside[item] == 0:
		inside.erase(item)
	changed.emit()
	return true


func is_empty() -> bool:
	return inside.is_empty()


## "당근을", "사과를"처럼 받침에 맞춘 이름
func with_object(item: String) -> String:
	var name := name_of(item)
	return name + ("를" if (name.unicode_at(name.length() - 1) - 0xAC00) % 28 == 0 else "을")


func name_of(item: String) -> String:
	return ITEMS[item][0]
