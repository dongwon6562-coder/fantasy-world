extends SceneTree
## 채석장에서 구름 목장으로 오르는 길 앞의 턱(2.5m)을 비탈로 고친다. 높이와 그 위에 심은 것을 함께 옮긴다.
## godot --headless --path game -s ../art/roads/soften.gd      (art/wilds/pack.gd로 height.res를 다시 만들면 한 번 더)
const MIDDLE := Vector2(1509, -554)
const REACH := 17.0
const FULL := 9.0

var heights: Image
var corner: Vector2


func at(image: Image, x: float, z: float) -> float:
	var p := Vector2(x, z) - corner
	var c := int(p.x)
	var r := int(p.y)
	return lerpf(lerpf(image.get_pixel(c, r).r, image.get_pixel(c + 1, r).r, p.x - c), lerpf(image.get_pixel(c, r + 1).r, image.get_pixel(c + 1, r + 1).r, p.x - c), p.y - r)


func _initialize() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://wilds/plan.json"))
	corner = Vector2(plan.area[0], plan.area[1])
	heights = load("res://system/height_pack.gd").open("res://wilds/height.res")
	var old: Image = heights.duplicate()
	for z in range(int(MIDDLE.y - REACH), int(MIDDLE.y + REACH) + 1):
		for x in range(int(MIDDLE.x - REACH), int(MIDDLE.x + REACH) + 1):
			var much := 1.0 - smoothstep(FULL, REACH, Vector2(x, z).distance_to(MIDDLE))
			if much <= 0.0:
				continue
			var sum := 0.0
			var weight := 0.0
			for dz in range(-10, 11):
				for dx in range(-10, 11):
					var w := exp(-(dx * dx + dz * dz) / 32.0)
					sum += w * at(old, x + dx, z + dz)
					weight += w
			var p := Vector2i(Vector2(x, z) - corner)
			heights.set_pixelv(p, Color(lerpf(old.get_pixelv(p).r, sum / weight, much), 0, 0))
	var bed: Resource = load("res://wilds/plants.res")
	var moved := 0
	var most := 0.0
	for kind in bed.get_meta_list():
		var list: PackedFloat32Array = bed.get_meta(kind)
		for i in range(0, list.size(), 6):
			if Vector2(list[i], list[i + 2]).distance_to(MIDDLE) < REACH:
				var by := at(heights, list[i], list[i + 2]) - at(old, list[i], list[i + 2])
				most = maxf(most, absf(list[i + 1] - at(old, list[i], list[i + 2])))
				list[i + 1] += by
				moved += 1
		bed.set_meta(kind, list)
	print("옮긴 것 ", moved, " 땅에서 떨어진 정도 ", most)
	for z in range(-566, -544, 2):
		print(z, " ", range(1500, 1520, 3).map(func(x: int) -> float: return snappedf(at(heights, x, z), 0.1)))
	if not OS.has_environment("LOOK"):
		print(error_string(load("res://system/height_pack.gd").close(heights, "res://wilds/height.res")), error_string(ResourceSaver.save(bed, "res://wilds/plants.res", ResourceSaver.FLAG_COMPRESS)))
	quit()
