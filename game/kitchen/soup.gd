class_name Soup
extends Food
## 그릇에 담은 수프. 들고 다니며 마신다. 식으면 김이 사라지지만 맛은 같다.

const SIPS := 5
const COOL := 150.0              ## 식는 데 걸리는 시간
const RIM := 0.0500              ## 그릇 안쪽 반지름
const FULL := 0.050              ## 가득 담았을 때 국물의 높이

var dish := {}                   ## Recipe.judge가 셈한 한 그릇
var contents := []
var warmth := 1.0

var _broth: MeshInstance3D
var _bits := Node3D.new()
var _steam: CPUParticles3D


func _init(contents_ := ["onion"], done := 1.0, scorch := 0.0, craft := 0) -> void:
	contents = contents_.duplicate()
	origin = "cooked"
	dish = Recipe.judge(contents, done, scorch, craft)
	dish.craft = craft
	dish.done = done
	dish.scorch = scorch
	var bowl := Kit.piece("bowl")
	add_child(bowl)
	_broth = Kit.broth(RIM)
	_broth.material_override.set_shader_parameter("color", Recipe.color(contents, done, scorch))
	_broth.material_override.set_shader_parameter("thick", Recipe.thickness(contents, done))
	_broth.material_override.set_shader_parameter("herbs", float(contents.has("thyme")))
	_broth.material_override.set_shader_parameter("scorch", scorch)
	add_child(_broth)
	add_child(_bits)
	var solid := contents.filter(func(kind: String) -> bool: return kind not in ["thyme", "bread"])
	for i in mini(solid.size() * 2, 6):
		var kind: String = solid[i % solid.size()]
		var whole := Kit.food(kind)
		var slice: Node3D = whole.get_child(1 + (i * 2 + 1) % (whole.get_child_count() - 2))
		whole.remove_child(slice)
		whole.free()
		var turn := i * 2.4 + 0.5
		slice.position = Vector3(cos(turn), 0, sin(turn)) * RIM * (0.25 + 0.38 * (i % 2)) + Vector3(0, -0.004, 0)
		slice.rotation = Vector3(turn, turn * 2.0, 1.35 + 0.25 * sin(turn * 3.0))
		slice.scale = Vector3.ONE * Kit.bite_scale(kind) * 0.55
		Kit.cook(slice, 1.0)
		_bits.add_child(slice)
	_steam = Kit.steam(0.03, 0.055, 9)
	_steam.position.y = FULL
	add_child(_steam)
	eaten = 0


func _process(delta: float) -> void:
	warmth = maxf(warmth - delta * Day.hurry / COOL, 0.0)
	_steam.emitting = warmth > 0.25
	_steam.color = Color(0.92, 0.90, 0.86, 0.16 * warmth)


func _show_eaten() -> void:
	if _broth == null:
		return
	var left := 1.0 - float(eaten) / SIPS
	var level := lerpf(0.016, FULL, left)
	_broth.position.y = level
	_broth.scale = Vector3.ONE * RIM * lerpf(0.66, 1.0, left)
	_bits.position.y = level
	for i in _bits.get_child_count():
		_bits.get_child(i).visible = i < ceili(left * _bits.get_child_count())
	_bits.scale = Vector3.ONE * lerpf(0.7, 1.0, left)


func bites() -> int:
	return SIPS


func verb() -> String:
	return "마시기"


func taste() -> String:
	return "%s. %s" % [dish.title, dish.words]


func filling() -> float:
	return dish.fill / SIPS


func healing() -> float:
	return dish.heal / SIPS


func sounds() -> Array:
	return ["res://kitchen/sounds/sip.ogg", ""]


func has_crumbs() -> bool:
	return false


func leave_in(eater: Node3D) -> void:
	if dish.get("sick", 0.0) > 0.0:
		eater.wounds.sicken(dish.sick)
	if dish.hearty > 0.0:
		eater.hunger.hearty = dish.hearty
		eater.warmth.sip(0.5)
		get_tree().call_group("notice", "tell", "속이 따뜻하고 든든하다. 몸이 가볍다.")


func remember() -> Dictionary:
	return {kind = "soup", contents = contents, done = dish.done, scorch = dish.scorch, craft = dish.craft, eaten = eaten, warmth = warmth}


static func revive(kept: Dictionary) -> Food:
	var soup := Soup.new(kept.get("contents", ["onion"]), kept.get("done", 1.0), kept.get("scorch", 0.0), int(kept.get("craft", 0)))
	soup.eaten = clampi(int(kept.get("eaten", 0)), 0, SIPS - 1)
	soup.warmth = kept.get("warmth", 0.0)
	return soup
