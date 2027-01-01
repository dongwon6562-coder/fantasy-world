class_name Stave
extends Node3D
## 활. 손에 쥐는 자리가 원점이고 위아래가 y, 과녁 쪽이 z다. 시위를 당긴 만큼 두 날개가 안으로 휜다.
## 모형은 art/company/gear.py가 만든다. kind는 ash 물푸레나무 활, horn 뿔을 덧댄 활.

const BRACE := 0.165             ## 시위가 활에서 떨어진 거리
const PARTS := {"ash": ["bow", "limb"], "horn": ["hornbow", "hornlimb"], "silk": ["hornbow", "hornlimb"]}
const ROOT := 0.16               ## 날개의 뿌리가 손에서 떨어진 거리
const TIPS := {"ash": Vector3(0, 0.492, -0.083), "horn": Vector3(0, 0.478, -0.075), "silk": Vector3(0, 0.478, -0.075)}      ## 날개의 뿌리에서 시위를 거는 곳까지

var kind := "ash"
var pull := 0.47                 ## 다 당겼을 때 손과 활 사이

var _limbs: Array[Node3D] = []
var _string: Array[MeshInstance3D] = []


static func make(kind_ := "ash", pull_ := 0.47) -> Stave:
	var made := Stave.new()
	made.kind = kind_
	made.pull = pull_
	made._build()
	return made


func _build() -> void:
	add_child(Arms.make(PARTS[kind][0]))
	var flax := StandardMaterial3D.new()
	flax.albedo_color = Color(0.55, 0.48, 0.36) if kind != "silk" else Color(0.86, 0.88, 0.86)
	flax.roughness = 0.9
	for i in 2:
		var root := Node3D.new()
		root.position = Vector3(0, ROOT * (1 - 2 * i), 0)
		var limb := Arms.make(PARTS[kind][1])
		limb.rotation.z = PI * i
		root.add_child(limb)
		add_child(root)
		_limbs.append(root)
		var cord := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.0013
		tube.bottom_radius = 0.0013
		tube.height = 1.0
		tube.radial_segments = 6
		tube.rings = 0
		cord.mesh = tube
		cord.material_override = flax
		add_child(cord)
		_string.append(cord)
	bend(Vector3(0, 0, -BRACE))


## 그리는 층과 보이는 거리를 정한다
func dress(layers: int, far := 0.0) -> void:
	for mesh: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false) + _string:
		mesh.layers = layers
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far == 0.0 else mesh.cast_shadow
		mesh.visibility_range_end = far
	for cord in _string:
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cord.visibility_range_end = 18.0 if far > 0.0 else 0.0


## 시위를 그 자리까지 당긴다. 날개는 당긴 만큼 안으로 휜다
func bend(nock: Vector3) -> void:
	var much := clampf((-nock.z - BRACE) / (pull - BRACE), -0.1, 1.0)
	for i in 2:
		var up := 1.0 - 2.0 * i
		_limbs[i].rotation.x = -0.27 * much * up * (pull / 0.47)
		var end: Vector3 = TIPS[kind]
		var tip: Vector3 = _limbs[i].position + _limbs[i].basis * Vector3(0, end.y * up, end.z)
		var way := nock - tip
		_string[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), (tip + nock) * 0.5)
