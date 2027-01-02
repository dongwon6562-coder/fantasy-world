class_name Regalia
extends RefCounted
## 성 사람들이 몸에 지닌 것을 뼈에 매단다: 어린 왕의 큰 왕관, 공작의 어깨 사슬, 시종장의 열쇠. 모형은 art/castle/regalia.py가 만든다.
## 사신들의 귀고리와 목걸이, 갑옷(art/envoys/envoy_gear.py)도, 로데리크의 어깨 갑옷(art/lord/gear.py)도 여기서 건다.

## [물건, 뼈, 모형에서의 자리, 도는 각(도)]
const WORN := {
	"julian": [["crown", "head", Vector3(0.004, 1.632, 0.030), Vector3(-9, 0, 5)]],
	"hartmann": [["chain", "spine_3", Vector3.ZERO, Vector3.ZERO]],
	"ottilie": [["keys", "hips", Vector3(-0.155, 0.905, 0.075), Vector3(0, -62, 0)]],
	"siegrid": [["badge", "spine_3", Vector3.ZERO, Vector3.ZERO], ["gorget", "spine_3", Vector3.ZERO, Vector3.ZERO], ["plates_left_up", "left_arm", Vector3.ZERO, Vector3.ZERO], ["plates_right_up", "right_arm", Vector3.ZERO, Vector3.ZERO],
		["plates_left_low", "left_elbow", Vector3.ZERO, Vector3.ZERO], ["plates_right_low", "right_elbow", Vector3.ZERO, Vector3.ZERO]],
	"izrik": [["envoy_beads", "spine_3", Vector3.ZERO, Vector3.ZERO], ["izrik_rings", "head", Vector3.ZERO, Vector3.ZERO]],
	"pelka": [["pelka_rings", "head", Vector3.ZERO, Vector3.ZERO]],
	"dorg": [["dorg_rings", "head", Vector3.ZERO, Vector3.ZERO]],
	"bernhard": [["bernhard_badge", "spine_3", Vector3.ZERO, Vector3.ZERO], ["bernhard_gorget", "spine_3", Vector3.ZERO, Vector3.ZERO], ["bernhard_plates_left_up", "left_arm", Vector3.ZERO, Vector3.ZERO], ["bernhard_plates_right_up", "right_arm", Vector3.ZERO, Vector3.ZERO],
		["bernhard_plates_left_low", "left_elbow", Vector3.ZERO, Vector3.ZERO], ["bernhard_plates_right_low", "right_elbow", Vector3.ZERO, Vector3.ZERO]],
	"agnes": [["agnes_circlet", "head", Vector3.ZERO, Vector3.ZERO]],
	"roderik": [["roderik_gorget", "spine_3", Vector3.ZERO, Vector3.ZERO], ["roderik_plates_left_up", "left_arm", Vector3.ZERO, Vector3.ZERO], ["roderik_plates_right_up", "right_arm", Vector3.ZERO, Vector3.ZERO],
		["roderik_plates_left_low", "left_elbow", Vector3.ZERO, Vector3.ZERO], ["roderik_plates_right_low", "right_elbow", Vector3.ZERO, Vector3.ZERO]],
}


## 매달고, 매단 것들을 돌려준다
static func dress(body: PersonBody, who: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for one: Array in WORN.get(who, []):
		var bone: String = one[1]
		var index := body.skeleton.find_bone(bone)
		var hook := BoneAttachment3D.new()
		hook.bone_name = bone
		body.skeleton.add_child(hook)
		var thing := Arms.make(one[0])
		thing.transform = body.skeleton.get_bone_global_rest(index).affine_inverse() * Transform3D(Basis.from_euler(one[3] * PI / 180.0), one[2])
		for part: GeometryInstance3D in thing.find_children("*", "GeometryInstance3D", true, false):
			part.layers |= 2
			part.visibility_range_end = 40.0
		hook.add_child(thing)
		out.append(thing)
	return out
