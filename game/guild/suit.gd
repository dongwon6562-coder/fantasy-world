class_name Suit
extends RefCounted
## 갑옷 한 벌을 통째로 보여 주는 모형. 주민의 옷본에 가죽과 사슬을 입혀 만든다.

## 갑옷: [옷본을 빌리는 주민, {부품: 입힐 재질}]
const PARTS := {
	"leather": ["fritz", {"cloth__shirt": "cloth__padded", "cloth__vest": "leather__bracer", "leather__buttons": "steel__buckle"}],
	"mail": ["city20", {"cloth__shirt": "steel__mail"}],
	"bristle": ["fritz", {"cloth__shirt": "cloth__padded", "cloth__vest": "cloth__bristle", "leather__buttons": "steel__buckle"}],
	"bear": ["fritz", {"cloth__shirt": "cloth__padded", "cloth__vest": "cloth__bear", "leather__buttons": "steel__buckle"}],
	"croc": ["fritz", {"cloth__shirt": "cloth__padded", "cloth__vest": "leather__croc", "leather__buttons": "steel__buckle"}],
	"mire": ["fritz", {"cloth__shirt": "cloth__padded", "cloth__vest": "leather__mire", "leather__buttons": "steel__buckle"}],
}


## 발이 놓일 자리가 원점이다
static func make(what: String) -> Node3D:
	var root := Node3D.new()
	var all: Node = load("res://people/models/%s.glb" % PARTS[what][0]).instantiate()
	var wear: Dictionary = PARTS[what][1]
	for part: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		if wear.has(String(part.name)):
			var piece := MeshInstance3D.new()
			piece.mesh = part.mesh
			piece.name = wear[String(part.name)]
			var hanger := Node3D.new()      # 같은 재질의 부품이 둘이어도 이름이 바뀌지 않게 따로 건다
			hanger.add_child(piece)
			root.add_child(hanger)
	all.free()
	PersonLook.dress(root)
	return root
