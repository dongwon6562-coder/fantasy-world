class_name Wine
extends Ale
## 리하르트의 저장고에서 맛보는 붉은 포도주. 잔은 맥주와 같고, 거품 대신 검붉은 술이 차 있다.

func _init() -> void:
	super()
	var top := _mug.find_child("foam", true, false)
	for mesh: MeshInstance3D in [top] + top.find_children("*", "MeshInstance3D", true, false):
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.13, 0.008, 0.016)
		red.roughness = 0.07
		mesh.material_override = red


func taste() -> String:
	return "삼 년 묵은 포도주. 떫다가, 한참 뒤에 단맛이 돌아온다."


func remember() -> Dictionary:
	return {kind = "wine", eaten = eaten}


static func revive(kept: Dictionary) -> Food:
	var wine := Wine.new()
	wine.eaten = clampi(int(kept.get("eaten", 0)), 0, SIPS - 1)
	return wine
