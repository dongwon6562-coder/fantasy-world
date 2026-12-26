class_name PersonActs
extends RefCounted
## 말하면서 하는 손짓. 손이 가는 자리를 적고 팔은 PersonBody가 맞춘다. 키와 몸집이 달라도 손이 옷을 뚫지 않는다.
## 때마다 [시각, 왼손, 오른손]. 손은 [옆, 위, 앞, 새끼손가락에서 집게손가락 쪽(없으면 손목을 펴 둔다), 주먹 쥔 정도]이고, null이면 쉬는 자리다.
## 옆은 몸 가운데에서 그 손 쪽으로, 위는 엉덩이뼈에서, 앞은 배에서 잰 거리(m)다.

const OUT := Vector3(0.95, 0.10, 0.25)           ## 손바닥이 위를 본다
const ACROSS := Vector3(-0.35, 0.85, 0.30)       ## 손날을 세운다

const ACTS := {
	# 두 손을 벌려 펴 보인다
	"open": [[0.0, null, null], [0.45, [0.23, 0.24, 0.16, OUT, 0.05], [0.23, 0.22, 0.15, OUT, 0.05]], [1.10, [0.27, 0.20, 0.17, OUT, 0.0], [0.27, 0.19, 0.16, OUT, 0.0]], [1.7, [0.24, 0.23, 0.15, OUT, 0.1], [0.24, 0.21, 0.14, OUT, 0.1]], [2.5, null, null]],
	# 한 손으로 말마디를 짚는다
	"beat": [[0.0, null, null], [0.35, null, [0.13, 0.30, 0.15, ACROSS, 0.45]], [0.60, null, [0.12, 0.23, 0.18, ACROSS, 0.45]], [0.90, null, [0.13, 0.30, 0.15, ACROSS, 0.4]], [1.20, null, [0.12, 0.22, 0.19, ACROSS, 0.4]], [1.55, null, [0.16, 0.27, 0.15, ACROSS, 0.3]], [2.2, null, null]],
	"beat_left": [[0.0, null, null], [0.35, [0.13, 0.30, 0.15, ACROSS, 0.45], null], [0.60, [0.12, 0.23, 0.18, ACROSS, 0.45], null], [0.95, [0.14, 0.30, 0.15, ACROSS, 0.4], null], [1.25, [0.13, 0.22, 0.18, ACROSS, 0.4], null], [2.0, null, null]],
	# 어깨를 으쓱한다
	"shrug": [[0.0, null, null], [0.35, [0.30, 0.25, 0.08, OUT, 0.0], [0.30, 0.25, 0.08, OUT, 0.0]], [0.95, [0.31, 0.26, 0.09, OUT, 0.0], [0.31, 0.26, 0.09, OUT, 0.0]], [1.6, null, null]],
	# 가슴에 손을 얹는다
	"heart": [[0.0, null, null], [0.55, null, [-0.02, 0.38, 0.030, null, 0.12]], [1.9, null, [-0.02, 0.375, 0.028, null, 0.12]], [2.7, null, null]],
	# 턱을 만지며 생각한다
	"chin": [[0.0, null, null], [0.70, null, [0.01, 0.585, 0.045, Vector3(-0.5, 0.75, 0.2), 0.75]], [2.3, null, [0.01, 0.580, 0.045, Vector3(-0.5, 0.75, 0.2), 0.75]], [3.1, null, null]],
	# 손을 내저어 넘긴다
	"wave_off": [[0.0, null, null], [0.35, null, [0.18, 0.36, 0.15, ACROSS, 0.1]], [0.65, null, [0.33, 0.27, 0.19, ACROSS, 0.05]], [1.4, null, null]],
	# 손뼉
	"clap": [[0.0, null, null], [0.30, [0.10, 0.27, 0.16, ACROSS, 0.0], [0.10, 0.27, 0.16, ACROSS, 0.0]], [0.42, [0.018, 0.27, 0.17, ACROSS, 0.0], [0.018, 0.27, 0.17, ACROSS, 0.0]], [0.72, [0.10, 0.27, 0.16, ACROSS, 0.0], [0.10, 0.27, 0.16, ACROSS, 0.0]], [0.84, [0.018, 0.27, 0.17, ACROSS, 0.0], [0.018, 0.27, 0.17, ACROSS, 0.0]], [1.14, [0.10, 0.27, 0.16, ACROSS, 0.0], [0.10, 0.27, 0.16, ACROSS, 0.0]], [1.26, [0.018, 0.27, 0.17, ACROSS, 0.0], [0.018, 0.27, 0.17, ACROSS, 0.0]], [1.9, null, null]],
}
## 마음마다 어울리는 손짓. ""은 손을 쓰지 않는다
const SUITS := {
	"": ["open", "beat", "beat_left", ""], "joy": ["open", "heart", "beat"], "laugh": ["open", "wave_off", ""], "surprise": [""], "fear": [""], "anger": ["beat", "beat", "wave_off"],
	"stern": ["beat", ""], "sad": ["heart", ""], "pain": [""], "care": ["heart", "open"], "doubt": ["shrug", "chin"], "proud": ["beat_left", "open", "heart"],
}


## 지금 두 손이 있을 자리. {left, right}마다 PersonBody.grasp와 같은 꼴. 끝났으면 빈 사전
static func at(kind: String, time: float, waist: Array) -> Dictionary:
	var keys: Array = ACTS[kind]
	if time >= keys[-1][0]:
		return {}
	var k := 0
	while keys[k + 1][0] < time:
		k += 1
	var part := smoothstep(0.0, 1.0, inverse_lerp(keys[k][0], keys[k + 1][0], time))
	var hands := {}
	for i: int in [1, 2]:
		var from: Variant = keys[k][i]
		var to: Variant = keys[k + 1][i]
		if from == null and to == null:
			continue
		var much := lerpf(float(from != null), float(to != null), part)
		var a: Array = from if from != null else to
		var b: Array = to if to != null else from
		var out := 1.0 if i == 1 else -1.0
		var size: float = waist[3] / 0.909
		var place := Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), part)
		var hold := {at = Vector3(place.x * out * size, waist[3] + place.y * size, waist[0] + place.z * size), much = much, fist = lerpf(a[4], b[4], part)}
		if a[3] != null:
			hold.along = Vector3(a[3].x * out, a[3].y, a[3].z)
		hands["left" if i == 1 else "right"] = hold
	return hands


static func lasts(kind: String) -> float:
	return ACTS[kind][-1][0]
