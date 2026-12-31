class_name GoatWine
extends Ale
## 구름 목장의 산양 젖으로 담근 술. 뽀얗고 시큼하다.

func _init() -> void:
	super()
	var top := _mug.find_child("foam", true, false)
	for mesh: MeshInstance3D in [top] + top.find_children("*", "MeshInstance3D", true, false):
		var milk := StandardMaterial3D.new()
		milk.albedo_color = Color(0.80, 0.76, 0.66)
		milk.roughness = 0.22
		mesh.material_override = milk


func taste() -> String:
	return "시큼해서 눈이 감긴다. 그런데 한 모금이 더 당긴다."


func remember() -> Dictionary:
	return {kind = "goatwine", eaten = eaten}


static func revive(kept: Dictionary) -> Food:
	var wine := GoatWine.new()
	wine.eaten = clampi(int(kept.get("eaten", 0)), 0, SIPS - 1)
	return wine
