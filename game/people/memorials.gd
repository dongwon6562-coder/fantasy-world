class_name Memorials
extends Node3D
## 떠난 사람이 늘 서 있던 자리에 이웃들이 꽃과 초를 놓는다. 밤이면 촛불이 켜진다.

const PLACES := {
	"baker": Vector3(-1.05, 0, -8.75), "neighbor": Vector3(1.05, 0, -3.3), "innkeeper": Vector3(-2.75, 0, -34.2), "helga": Vector3(5.0, 0, 12.6),
	"linet": Vector3(5.75, 0, 17.5), "gunter": Vector3(5.2, 0, 24.45), "finn": Vector3(-1.9, 0, 28.6), "berta": Vector3(-5.7, 0, 21.5), "lothar": Vector3(-3.2, 0, 28.9), "gerda": Vector3(1.75, 0, 31.2),
	"hagen": Vector3(43.0, 0, 22.6), "ida": Vector3(37.0, 0, 22.9), "valter": Vector3(51.0, 0, 30.9), "elsa": Vector3(52.6, 0, 23.0), "kaspar": Vector3(58.6, 0, 22.7), "fritz": Vector3(25.3, 0, 20.9), "hilda": Vector3(20.6, 0, 20.1), "jan": Vector3(28.6, 0, 27.9), "klara": Vector3(26.9, 0, 24.4), "greta": Vector3(34.9, 0, 27.0), "bea": Vector3(34.9, 0, 30.4), "sophie": Vector3(43.0, 0, 29.2), "luka": Vector3(46.2, 0, 28.6), "samir": Vector3(-7.4, 0, 27.6), "isolde": Vector3(-1.2, 0, 24.0), "konrad": Vector3(-7.9, 0, 18.6),
	"irma": Vector3(23.0, -5.9, -117.2),
	"rosa": Vector3(-30.55, -0.99, -237.45), "ambros": Vector3(8.45, -0.95, -224.11), "mila": Vector3(-13.80, -1.24, -205.21), "egon": Vector3(-14.60, -1.04, -226.60), "oskar": Vector3(-29.60, -0.95, -224.00),
	# 넓은 땅의 사람들. 높이는 땅이 정한다
	"adelheid": Vector3(846.5, 0, -290), "lorenz": Vector3(934, 0, -296), "gustav": Vector3(836, 0, -296.5), "luise": Vector3(858, 0, -313), "joachim": Vector3(749, 0, -424), "viola": Vector3(647, 0, -558), "dorothea": Vector3(1484, 0, -214.5), "vinzenz": Vector3(1499, 0, -212), "marco": Vector3(1468, 0, -211), "clemens": Vector3(1476, 0, -212), "izrik": Vector3(1215.5, 0, -318.5), "pelka": Vector3(1210, 0, -318), "dorg": Vector3(1208.5, 0, -324), "bernhard": Vector3(1206, 0, -252), "heinrich": Vector3(1077, 0, 177), "katharina": Vector3(2049, 0, -284), "emil": Vector3(2056, 0, -279),
	"mathilde": Vector3(775.5, 0, 643.0), "ruben": Vector3(819.0, 0, 641.5), "richard": Vector3(1501.5, 0, 727.0), "frida": Vector3(1512.0, 0, 700.0),
	"johanna": Vector3(457.5, 0, -1107.5), "wolfram": Vector3(459.5, 0, -1164.5), "odilia": Vector3(1628.5, 0, -1155.5), "florian": Vector3(1660.5, 0, -1124.5),
	"brunhild": Vector3(1430.5, 0, 1958.5), "alban": Vector3(656.0, 0, 1956.0), "tamina": Vector3(1262.0, 0, 1930.5), "oswald": Vector3(1167.0, 0, 1935.0),
	"hartwig": Vector3(945.0, 0, 3903.5), "gudrun": Vector3(964.5, 0, 3893.0), "benno": Vector3(1396.5, 0, 3934.0), "walburga": Vector3(885.0, 0, 3564.5),
	"velten": Vector3(-458.0, 0, 2628.0), "bartolo": Vector3(-489.0, 0, 3062.0), "hedwig": Vector3(-838.0, 0, 3778.0), "runhild": Vector3(-178.0, 0, 3352.0),
	"leopold": Vector3(-1628.0, 0, -233.6), "erika": Vector3(-1866.0, 0, 190.0), "nadira": Vector3(-1640.0, 0, -108.0), "bruno": Vector3(-1754.0, 0, -686.0),
	"hauke": Vector3(-1894.0, 1.8, 2660.6), "jork": Vector3(-1792.5, 0, 2651.0), "wiebke": Vector3(-2115.5, 0, 2569.0), "gesa": Vector3(-2174.2, -2.86, 3097.0),
	"agnes": Vector3(-3419.0, 0, 750.5), "roderik": Vector3(-3080.0, 0, 929.0), "petra": Vector3(-3616.0, 0, 1012.0), "barbara": Vector3(-2836.0, 0, 744.0),
	"roswitha": Vector3(-474.0, 0, 1040.0), "eckhart": Vector3(-64.5, 0, 474.0), "alrune": Vector3(-125.0, 0, 1600.5), "ignaz": Vector3(-936.5, 0, 1299.5),
	"griselda": Vector3(1303.5, 0, 662.5), "valeska": Vector3(1305.0, 0, 664.5), "anselm": Vector3(1304.0, 0, 666.5),
}
const WORDS := {
	"baker": "오토를 기리는 꽃이다. 누군가 빵 한 조각을 곁에 두고 갔다.", "neighbor": "마르타를 기리는 꽃이다. 저녁마다 여기서 쉬곤 했다.", "innkeeper": "브루노를 기리는 꽃이다. 촛농이 아직 따뜻하다.",
	"helga": "헬가를 기리는 꽃이다. 가판은 조용하다.", "linet": "리네트를 기리는 꽃이다. 꽃을 묶은 끈의 매듭이 곱다.", "gunter": "군터를 기리는 꽃이다. 아무 말도 적혀 있지 않다.",
	"finn": "핀을 기리는 꽃이다. 가장 키가 작은 초가 끝까지 타고 있다.", "berta": "베르타 할머니를 기리는 꽃이다. 약초 냄새가 난다.", "lothar": "로타르를 기리는 꽃이다. 종탑 앞이 비어 있다.",
	"gerda": "게르다를 기리는 꽃이다. 장부에서 찢은 종이 한 장이 돌에 눌려 있다. 이름은 있고 줄은 없다.",
	"hagen": "하겐을 기리는 꽃이다. 새로 두드린 쇠꽃 한 송이가 섞여 있다.",
	"ida": "이다를 기리는 꽃이다. 짝이 맞는 작은 신발 한 켤레가 놓여 있다.",
	"valter": "발터를 기리는 꽃이다. 밀 이삭 한 줌이 묶여 있다.",
	"elsa": "엘자를 기리는 꽃이다. 누군가 숟가락을 하나 놓고 갔다.",
	"kaspar": "카스파를 기리는 꽃이다. 파란 천 조각이 리본처럼 묶여 있다.",
	"fritz": "프리츠를 기리는 꽃이다. 곁에 빈 의자가 하나 있던 자국이 남아 있다.",
	"hilda": "힐다를 기리는 꽃이다. 만지면 로즈마리 냄새가 난다.",
	"jan": "얀을 기리는 꽃이다. 꽃을 담은 나무 상자의 모서리가 빈틈없이 맞물려 있다.",
	"klara": "클라라를 기리는 꽃이다. 아이의 글씨로 노래 한 줄이 적혀 있다.",
	"greta": "그레타를 기리는 꽃이다. 이야기를 하고 간 사람이 많은지 풀이 눌려 있다.",
	"bea": "베아를 기리는 꽃이다. 동전이 든 작은 단지가 놓여 있다.",
	"sophie": "소피를 기리는 꽃이다. 꽃잎 대신 천으로 지은 꽃이 있다.",
	"luka": "루카를 기리는 꽃이다. 나무칼 한 자루가 꽂혀 있다.",
	"samir": "사미르를 기리는 꽃이다. 식은 차 한 잔이 놓여 있다.",
	"isolde": "이졸데를 기리는 꽃이다. 바람이 불면 끊어진 줄 하나가 울린다.",
	"konrad": "콘라트를 기리는 꽃이다. 꽃은 벽을 등지고 놓여 있다.",
	"rosa": "로자를 기리는 꽃이다. 엎어 놓은 잔이 여러 개 늘어서 있다.",
	"ambros": "암브로스를 기리는 꽃이다. 꽃마다 이름표가 매달려 있다.",
	"mila": "밀라를 기리는 꽃이다. 거리의 초란 초는 다 여기 모였다.",
	"egon": "에곤을 기리는 꽃이다. 주사위 두 개가 나란히 놓여 있다. 둘 다 여섯이다.",
	"oskar": "오스카를 기리는 꽃이다. 누군가 아주 무거운 돌을 옮겨다 놓았다. 꽃이 날아가지 않게.",
	"adelheid": "아델하이트를 기리는 꽃이다. 창고 열쇠 하나가 끈에 묶여 있다.",
	"lorenz": "로렌츠를 기리는 꽃이다. 밀짚모자가 비를 맞고 있다.",
	"gustav": "구스타프를 기리는 꽃이다. 새로 깎은 바큇살 하나가 꽂혀 있다.",
	"luise": "루이제를 기리는 꽃이다. 사과나무 가지에 꽃이 피어 있다.",
	"joachim": "요아힘을 기리는 꽃이다. 밀가루가 눈처럼 내려앉았다.",
	"viola": "비올라를 기리는 꽃이다. 양털 한 줌이 돌에 눌려 있다.",
	"dorothea": "도로테아를 기리는 꽃이다. 지나던 수레꾼들이 저마다 동전을 하나씩 두고 갔다.",
	"vinzenz": "빈첸츠를 기리는 꽃이다. 말이 뜯어 먹었는지 꽃이 몇 송이 없다.",
	"marco": "마르코를 기리는 꽃이다. 파란 유리구슬이 바다 쪽을 보고 놓여 있다.",
	"clemens": "클레멘스를 기리는 꽃이다. 조그만 종이 바람에 울린다.",
	"heinrich": "하인리히를 기리는 꽃이다. 낚싯바늘 없는 낚싯대가 세워져 있다.",
	"katharina": "카타리나를 기리는 꽃이다. 투구 하나가 관문 쪽을 보고 있다.",
	"emil": "에밀을 기리는 꽃이다. 부치지 못한 편지가 여러 통 묶여 있다.",
	"izrik": "이즈릭을 기리는 꽃이다. 지팡이가 불가에 기대어 있다. 아무도 치우지 않는다.",
	"pelka": "펠카를 기리는 꽃이다. 꽃이 아니라 약초다. 쓴 냄새가 난다.",
	"dorg": "도르그를 기리는 꽃이다. 곧게 깎은 돌 위에 놓여 있다.",
	"bernhard": "베른하르트를 기리는 꽃이다. 콩 한 알이 흰 천 위에 놓여 있다.",
	"mathilde": "마틸데를 기리는 꽃이다. 창가에 켜 두던 등불이 곁에 놓여 있다.",
	"ruben": "루벤을 기리는 꽃이다. 노 두 자루가 가지런히 놓여 있다.",
	"richard": "리하르트를 기리는 꽃이다. 땅이 붉게 젖어 있다. 포도주 냄새가 난다.",
	"johanna": "요한나를 기리는 꽃이다. 이 빠진 그릇에 빵 한 조각이 남겨져 있다. 아무도 먹지 않는다.",
	"wolfram": "볼프람을 기리는 꽃이다. 화덕의 불은 누가 이어받았는지 아직 타고 있다.",
	"odilia": "오딜리아를 기리는 꽃이다. 구름이 발밑까지 올라와 있다.",
	"brunhild": "브룬힐트를 기리는 꽃이다. 심지를 다듬던 가위가 함께 놓였다.",
	"alban": "알반을 기리는 꽃이다. 벌이 한 마리, 한참을 앉아 있다.",
	"tamina": "타미나를 기리는 꽃이다. 삼줄 한 토막을 매듭지어 묶었다.",
	"oswald": "오스발트를 기리는 꽃이다. 엎어 둔 잔이 하나 있다.",
	"hartwig": "하르트비히를 기리는 꽃이다. 녹슨 투구를 꽃병으로 썼다. 값은 적혀 있지 않다.",
	"benno": "벤노를 기리는 꽃이다. 비석에 이름이 또박또박 새겨져 있다. 여러 사람이 한 글자씩 새긴 글씨다.",
	"gudrun": "구드룬을 기리는 꽃이다. 꽃 사이에 새 보습 하나가 세워져 있다.",
	"roswitha": "로스비타를 기리는 꽃이다. 줄을 풀어 놓은 활 하나가 나무뿌리에 기대어 있다.",
	"eckhart": "에크하르트를 기리는 꽃이다. 도끼 한 자루가 그루터기에 박힌 채 그대로 있다.",
	"alrune": "알루네를 기리는 꽃이다. 밤이면 꽃 둘레에서 작은 버섯이 빛난다.",
	"leopold": "레오폴트를 기리는 꽃이다. 다리의 돌 하나가 새로 깎여 있고, 이름이 있다.",
	"erika": "에리카를 기리는 꽃이다. 그 둘레에 등불이 여럿인데, 모두 조금씩 찌그러졌다.",
	"nadira": "나디라를 기리는 꽃이다. 깨끗이 비운 그릇 하나가 놓여 있다.",
	"agnes": "아그네스를 기리는 꽃이다. 미로에서 꺾은 흰 장미다. 이번만은 아무도 나무라지 않았다.",
	"roderik": "로데리크를 기리는 꽃이다. 부러진 창 세 자루가 나란히 꽂혀 있다.",
	"hauke": "하우케를 기리는 꽃이다. 빈 배 한 척이 곁의 말뚝에 묶여 있다. 누가 매일 물을 퍼 준다.",
	"jork": "요르크를 기리는 꽃이다. 가장 오래된 장대 한 벌이 곁에 서 있다.",
	"wiebke": "비프케를 기리는 꽃이다. 작은 등불 하나가 낮에도 켜져 있다.",
	"gesa": "게자를 기리는 꽃이다. 꽃마다 이름표가 달려 있다. 반은 독이라고 적혀 있다.",
	"petra": "페트라를 기리는 꽃이다. 그 위를 매 한 마리가 오래 맴돈다.",
	"barbara": "바르바라를 기리는 꽃이다. 꽃보다 큰 호박 하나가 곁에 놓여 있다.",
	"bruno": "브루노를 기리는 꽃이다. 버들가지로 묶은 매듭이 아직 단단하다.",
	"velten": "벨텐을 기리는 꽃이다. 양들이 이 둘레의 풀만 먹지 않고 남겨 두었다.",
	"bartolo": "바르톨로를 기리는 꽃이다. 깃 하나가 바람에 날아가지 않게 돌로 눌러 두었다.",
	"hedwig": "헤트비히를 기리는 꽃이다. 파란 줄이 있는 수건이 곱게 개어져 있다.",
	"runhild": "룬힐트를 기리는 꽃이다. 이름을 적는 책이 펼쳐져 있고, 마지막 줄은 비어 있다.",
	"ignaz": "이그나츠를 기리는 꽃이다. 종에 매이지 않은 줄 한 가닥이 둥글게 감겨 있다.",
	"walburga": "발부르가를 기리는 꽃이다. 고친 자국이 있는 빗 하나가 놓여 있다.",
	"florian": "플로리안을 기리는 꽃이다. 산양 방울 하나가 바람에 울린다.",
	"griselda": "그리젤다를 기리는 꽃이다. 작은 가죽신 한 켤레가 나란히 놓여 있다.",
	"valeska": "발레스카를 기리는 꽃이다. 칼로 그은 금이 돌에 셋 있다.",
	"anselm": "안젤름을 기리는 꽃이다. 앉는 통나무 한쪽이 비어 있다. 아무도 거기 앉지 않는다.",
	"frida": "프리다를 기리는 꽃이다. 보랏빛 물이 든 목수건이 묶여 있다.",
	"irma": "이르마를 기리는 꽃이다. 심지도 않았는데 둘레에 흰 꽃이 돋았다.",
}
const WICKS := [Vector3(0.19, 0.139, -0.10), Vector3(0.245, 0.094, -0.03), Vector3(0.135, 0.069, -0.155)]
const LIT := 0.25                ## 이만큼 어두우면 초를 켠다

var _flames: Array[Node3D] = []
var _laid := {}


func _ready() -> void:
	Village.buried.connect(_lay_all)
	_lay_all.call_deferred()


func _process(_delta: float) -> void:
	for flame in _flames:
		flame.visible = Day.night > LIT


func _lay_all() -> void:
	await get_tree().physics_frame   # 땅이 놓인 다음에 높이를 잰다
	if not is_inside_tree():
		return
	for who: String in Village.graves:
		if not _laid.has(who):
			_lay(who)


func _lay(who: String) -> void:
	_laid[who] = true
	var at: Vector3 = PLACES[who]
	if SettlerErrand.is_settler(who) and at.y == 0.0:
		at = Wilds.on(at.x, at.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at + Vector3(0, -4, 0)))
	var gift: Node3D = load("res://people/models/memorial.glb").instantiate()
	add_child(gift)
	PersonLook.dress(gift, "memorial")
	gift.global_position = (hit.position if hit else at) + Vector3(0, 0.004, 0)
	gift.rotation.y = float(hash(who) % 628) / 100.0
	if hit:   # 돌바닥의 기울기를 따른다
		gift.global_basis = Basis(Quaternion(Vector3.UP, hit.normal)) * gift.global_basis
	var material := ShaderMaterial.new()
	material.shader = load("res://bakery/shaders/flame.gdshader")
	material.set_shader_parameter("speed", 0.8)
	material.set_shader_parameter("strength", 2.0)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	for wick: Vector3 in WICKS:
		var flame := MeshInstance3D.new()
		flame.mesh = quad
		flame.material_override = material
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = wick
		flame.scale = Vector3(0.020, 0.042, 0.020)
		gift.add_child(flame)
		_flames.append(flame)
	var glow := OmniLight3D.new()    # 촛불이 꽃과 돌바닥을 비춘다
	glow.position = Vector3(0.10, 0.24, -0.02)
	glow.light_color = Color(1.0, 0.60, 0.27)
	glow.light_energy = 0.55
	glow.omni_range = 1.9
	glow.omni_attenuation = 1.3
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 14.0
	glow.distance_fade_length = 4.0
	gift.add_child(glow)
	_flames.append(glow)
	for mesh: GeometryInstance3D in gift.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 26.0
	var spot := Spot.new(Vector3(0, 0.1, 0), 2.2, func() -> String: return "꽃 살펴보기")
	spot.used.connect(func() -> void: get_tree().call_group("notice", "tell", WORDS[who]))
	gift.add_child(spot)
