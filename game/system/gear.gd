extends Node
## 몬스터에게서 얻은 재료와, 대장장이 하겐이 벼려 주는 장비. 무엇을 가졌고 무엇을 들고 입었는지, 얼마나 무뎌졌는지 기억한다.
## 싸움의 숫자는 blade.gd와 wounds.gd가 여기서 물어 간다. 돌비늘은 유적의 물건이라 Finds가 센다.

signal changed

## 재료: [이름, 팔 때 하나의 값]
const STUFF := {"scrap": ["고철", 0.5], "leather": ["가죽 조각", 1.0], "fang": ["늑대 송곳니", 2.0], "scale": ["돌비늘", 4.0], "hide": ["트롤 가죽", 9.0], "charm": ["고블린 목걸이", 3.0], "blue": ["푸른 쇠", 12.0], "drake": ["비룡 비늘", 11.0], "talon": ["비룡 송곳니", 16.0], "pelt": ["사슴 가죽", 4.0], "antler": ["사슴 뿔", 5.0], "ivory": ["이끼엄니의 엄니", 18.0], "bristle": ["이끼엄니 가죽", 7.0], "claw": ["서리귀 발톱", 3.0], "rime": ["서리 껍질", 13.0], "hook": ["서리지네의 독턱", 30.0], "toadskin": ["갈대등 가죽", 9.0], "boarhide": ["멧돼지 가죽", 5.0], "wolfpelt": ["산늑대 가죽", 7.0], "ibexhorn": ["산양 뿔", 8.0], "silk": ["거미줄 타래", 4.0], "bearskin": ["검은 곰 가죽", 10.0], "livewood": ["산 나무심", 9.0], "bladefeather": ["칼깃", 5.0], "griffinfeather": ["그리핀 깃", 12.0], "giantbone": ["거인의 뼈", 14.0], "crocskin": ["강악어 가죽", 11.0], "crabshell": ["바위집게 껍질", 12.0], "serpentscale": ["큰 뱀의 비늘", 15.0], "glasswing": ["큰잠자리 날개", 4.0]}
const SLOTS := {"sword": "무기", "shield": "방패", "armor": "갑옷", "bow": "활", "shoes": "신", "cloak": "겉옷", "relic": "유물"}
## power 베는 힘, quick 휘두르는 빠르기, reach 더 닿는 거리, tire 숨이 차는 정도, stop 방패가 받아 내는 힘, ward 덜 다치는 만큼, pace 걸음, long 칼의 길이,
## fast 화살의 빠르기, ease 당기는 빠르기, hush 발소리가 줄어드는 만큼, warm 추위를 막는 만큼, chill 벤 쪽이나 막은 쪽에 스미는 냉기, way 무기를 다루는 손놀림(handling.gd). 유물은 하나만 지닌다: brace 막을 때 덜 밀리는 만큼, wind 숨이 돌아오는 빠르기, feast 하나 물리칠 때마다 낫는 만큼, might 벤 힘. by가 있는 것은 하겐이 아니라 그 사람이 만들어 준다
const KINDS := {
	"sword": {slot = "sword", name = "길드의 칼", text = "길드에서 받은 칼. 어디 하나 모난 데가 없다."},
	"long": {slot = "sword", name = "장검", long = 0.94, power = 1.22, reach = 0.18, needs = {"scrap": 6}, price = 8, text = "길고 곧은 양날. 한 걸음 밖에서 먼저 닿는다."},
	"fang": {slot = "sword", name = "송곳니 칼", power = 1.02, quick = 1.26, tire = 0.68, needs = {"scrap": 4, "fang": 3}, price = 10, text = "가볍게 휜 외날. 숨이 차기 전에 몇 번이고 벨 수 있다."},
	"scale": {slot = "sword", name = "돌비늘 칼", long = 0.90, power = 1.62, quick = 0.84, tire = 1.30, reach = 0.08, needs = {"scrap": 8, "scale": 3, "hide": 1}, price = 20, text = "넓고 무거운 검은 쇠에 돌비늘을 물렸다. 느린 만큼 깊이 벤다."},
	"blue": {slot = "sword", name = "푸른 쇠 칼", long = 0.94, power = 1.92, quick = 1.04, tire = 0.92, reach = 0.20, needs = {"blue": 6, "scrap": 6, "leather": 2}, price = 34, text = "어둠 속에서 날을 따라 푸른 빛이 흐른다. 돌을 쳐도 이가 나가지 않는다."},
	"talon": {slot = "sword", name = "비룡 송곳니 칼", long = 0.89, power = 2.12, quick = 1.14, tire = 0.82, reach = 0.14, needs = {"talon": 2, "drake": 2, "blue": 2}, price = 42, text = "송곳니를 통째로 갈아 쇠를 물렸다. 휘두르면 바람 우는 소리가 난다."},
	"rime": {slot = "sword", name = "서리 칼", long = 0.89, power = 2.02, quick = 1.08, tire = 0.88, reach = 0.14, chill = 0.28, needs = {"hook": 1, "rime": 2, "claw": 2}, price = 46, text = "서리지네의 독턱을 물린 검은 칼. 벨 때마다 냉기가 스며, 몇 번 이어 베면 얼어붙는다."},
	"spear": {slot = "sword", way = "spear", name = "물푸레 창", long = 1.37, power = 1.05, needs = {"scrap": 5, "leather": 2}, price = 8, text = "두 손으로 쥐는 긴 창. 상대가 닿기 전에 먼저 닿고, 겹쳐 선 것을 함께 꿴다."},
	"lance": {slot = "sword", way = "spear", name = "비룡 발톱 창", long = 1.43, power = 1.85, quick = 1.06, tire = 0.90, reach = 0.10, needs = {"talon": 1, "drake": 2, "scrap": 4}, price = 36, text = "비룡의 발톱을 날로 세우고 자루에 비늘 가죽을 감았다. 두꺼운 살도 끝까지 들어간다."},
	"serpent": {slot = "sword", way = "spear", name = "큰 뱀 송곳니 창", long = 1.46, power = 2.28, quick = 1.04, tire = 0.92, reach = 0.14, needs = {"serpentscale": 4, "blue": 2, "scrap": 6}, price = 64, text = "어른 팔뚝만 한 송곳니를 자루에 박고 비늘 가죽으로 감았다. 물에 담그면 날 끝이 가늘게 떤다."},
	"great": {slot = "sword", way = "great", name = "양손검", long = 1.25, power = 1.0, tire = 0.82, needs = {"scrap": 14, "leather": 2}, price = 16, text = "두 손으로 휘두르는 크고 무거운 칼. 느리지만 앞에 선 모두를 한꺼번에 벤다."},
	"tomb": {slot = "sword", way = "great", name = "푸른 쇠 대검", long = 1.20, power = 1.62, quick = 0.96, tire = 0.92, reach = 0.08, needs = {"blue": 8, "scrap": 10, "hide": 1}, price = 44, text = "유적의 푸른 쇠를 검은 쇠로 싸서 벼렸다. 새긴 글자는 하겐도 읽지 못한다."},
	"ivory": {slot = "sword", way = "great", name = "엄니 대검", long = 1.24, power = 2.02, quick = 0.94, tire = 0.98, reach = 0.12, needs = {"ivory": 2, "bristle": 1, "scrap": 8}, price = 58, text = "숲의 언덕 같던 짐승의 엄니를 통째로 갈고 배에 쇠날을 물렸다. 휘두르면 숲이 우는 소리가 난다."},
	"titan": {slot = "sword", way = "great", name = "거인 뼈 대검", long = 1.26, power = 2.34, quick = 0.90, tire = 1.06, reach = 0.14, needs = {"giantbone": 3, "hide": 2, "scrap": 12}, price = 66, text = "거인의 팔뼈를 갈라 날로 세우고 쇠 이빨을 박았다. 하겐이 모루 둘을 이어 붙이고서야 벼릴 수 있었다."},
	"dirk": {slot = "sword", way = "knife", name = "짝단검", long = 0.35, power = 1.05, tire = 0.80, needs = {"scrap": 4, "fang": 2}, price = 9, text = "두 손에 하나씩 쥐는 짧은 칼. 가볍고 빠르다. 상대의 옆이나 뒤에서 찌르면 깊다."},
	"sliver": {slot = "sword", way = "knife", name = "서리 발톱", long = 0.36, power = 1.70, quick = 1.08, tire = 0.76, chill = 0.13, needs = {"claw": 6, "rime": 1, "blue": 1}, price = 32, text = "서리귀의 발톱을 갈아 끼운 한 쌍. 스칠 때마다 냉기가 스민다."},
	"plumes": {slot = "sword", way = "knife", name = "칼깃 짝단검", long = 0.37, power = 1.44, quick = 1.16, tire = 0.70, needs = {"bladefeather": 6, "leather": 2, "scrap": 3}, price = 24, text = "칼깃새의 깃 두 장에 자루를 달았다. 쥐고 있으면 손이 비어 있는 것 같다."},
	"shield": {slot = "shield", name = "길드의 방패", text = "널빤지에 쇠테를 두른 둥근 방패."},
	"kite": {slot = "shield", name = "강철 방패", stop = 1.45, needs = {"scrap": 8, "leather": 1}, price = 12, text = "쇠를 얇게 펴서 만든 방패. 받아도 숨이 덜 찬다."},
	"hide": {slot = "shield", name = "트롤 가죽 방패", stop = 1.75, spikes = true, needs = {"hide": 2, "scrap": 4}, price = 16, text = "질긴 가죽이 매를 삼킨다. 덤벼든 쪽이 뿔에 찔린다."},
	"drake": {slot = "shield", name = "비룡 비늘 방패", stop = 2.15, needs = {"drake": 4, "scrap": 6, "leather": 2}, price = 28, text = "비늘을 기와처럼 겹쳤다. 내리꽂는 발톱도 미끄러진다."},
	"shell": {slot = "shield", name = "서리 껍질 방패", stop = 2.05, chill = 0.40, needs = {"rime": 3, "claw": 4, "scrap": 6}, price = 30, text = "등껍질 다섯 장을 겹쳤다. 방패를 친 쪽의 손발이 먼저 언다."},
	"crab": {slot = "shield", name = "바위 껍질 방패", stop = 2.35, needs = {"crabshell": 3, "leather": 2, "scrap": 6}, price = 34, text = "바위집게의 등껍질에 손잡이를 달았다. 이끼는 아무리 닦아도 이튿날이면 다시 돋는다."},
	"leather": {slot = "armor", name = "가죽 갑옷", ward = 0.20, needs = {"leather": 5, "scrap": 2}, price = 10, text = "기름 먹인 가죽을 겹쳐 꿰맸다. 가벼워서 비키는 데 걸리지 않는다."},
	"mail": {slot = "armor", name = "사슬 갑옷", ward = 0.38, pace = 0.95, needs = {"scrap": 12, "leather": 3}, price = 22, text = "쇠고리 수천 개를 엮었다. 잘 막아 주지만 조금 무겁다."},
	"bristle": {slot = "armor", name = "이끼엄니 갑옷", ward = 0.46, pace = 0.97, needs = {"bristle": 4, "leather": 3, "scrap": 6}, price = 40, text = "털이 붙은 채 말린 가죽을 세 겹으로 겹쳤다. 비에 젖으면 숲 냄새가 난다."},
	"mire": {slot = "armor", name = "갈대등 갑옷", ward = 0.42, needs = {"toadskin": 4, "leather": 2, "scrap": 6}, price = 38, text = "돌기가 돋은 두꺼운 가죽. 젖어도 무거워지지 않고, 걸음이 조금도 느려지지 않는다."},
	"bear": {slot = "armor", name = "검은 곰 갑옷", ward = 0.36, needs = {"bearskin": 2, "silk": 3, "scrap": 4}, price = 26, text = "곰 가죽을 거미줄로 누벼 지었다. 사슬만큼 막아 주면서도 걸음이 느려지지 않는다."},
	"croc": {slot = "armor", name = "강악어 갑옷", ward = 0.44, needs = {"crocskin": 4, "leather": 2, "scrap": 6}, price = 42, text = "등가죽의 돌기를 그대로 살려 가슴에 댔다. 물이 스미지 않고, 걸음이 느려지지 않는다."},
	"ash": {slot = "bow", name = "물푸레나무 활", text = "이졸데가 길에서 쓰던 활. 손때가 묻어 손잡이가 반들반들하다."},
	"horn": {slot = "bow", name = "뿔활", power = 1.35, fast = 1.16, ease = 0.88, by = "isolde", needs = {"antler": 1, "pelt": 1}, price = 8, text = "나무에 사슴뿔을 덧대 다시 휘었다. 당기기는 뻑뻑해도 화살이 곧게 멀리 간다."},
	"silk": {slot = "bow", name = "거미줄 활", power = 1.52, fast = 1.28, ease = 0.96, by = "roswitha", needs = {"livewood": 2, "silk": 5}, price = 20, text = "베어도 죽지 않는 나무심에 거미줄을 꼬아 걸었다. 놓는 소리가 거의 나지 않는다."},
	"soft": {slot = "shoes", name = "사슴 가죽 신", hush = 0.45, by = "sophie", needs = {"pelt": 2}, price = 5, text = "소피가 바닥까지 가죽으로 꿰맨 신. 마른 잎을 밟아도 소리가 작다."},
	"ring": {slot = "relic", name = "파수꾼의 반지", brace = 0.42, boon = "막을 때 숨이 훨씬 덜 찬다.", text = "무너진 망루를 끝까지 지킨 사람의 것. 안쪽에 '비켜서지 않는다'고 새겨져 있다."},
	"plume": {slot = "relic", name = "바람 깃털 목걸이", wind = 1.45, pace = 1.06, boon = "숨이 빨리 돌아오고 걸음이 가볍다.", text = "바람이 없는 날에도 깃이 흔들린다. 숲의 제단에 누가 언제 걸어 두었는지는 아무도 모른다."},
	"seal": {slot = "relic", name = "이름 없는 왕의 인장", feast = 0.14, boon = "하나를 물리칠 때마다 상처가 조금 낫는다.", text = "왕관 아래의 이름은 누가 칼로 긁어 지웠다. 쥐고 있으면 멀리서 북소리가 들리는 것 같다."},
	"core": {slot = "relic", name = "산의 심장", might = 1.22, tire = 1.14, boon = "베는 힘이 크게 세진다. 대신 숨이 조금 빨리 찬다.", text = "굴의 주인이 품고 자던 돌. 틈새의 빛이 사람의 맥박보다 느리게 뛴다."},
	"vow": {slot = "relic", name = "맹세의 못", brace = 0.26, feast = 0.08, wind = 1.18, boon = "막을 때 덜 지치고, 숨이 빨리 돌아오고, 하나를 물리칠 때마다 상처가 조금 낫는다.", text = "맹세의 깃발을 깃대에 박았던 못. 푸른 실과 검은 실이 아직 한 가닥씩 감겨 있다."},
	"bell": {slot = "relic", name = "늪지기의 방울", wade = 1.0, might = 1.08, boon = "물속에서도 땅처럼 걷고, 베는 힘이 조금 세진다.", text = "갈대등이 삼킨 늪지기의 것. 물에 잠겨도 소리가 먹먹해지지 않는다. 안쪽에 돌아오는 길이 작게 새겨져 있다."},
	"tear": {slot = "relic", name = "어미 나무의 눈물", wind = 1.26, feast = 0.06, boon = "숨이 빨리 돌아오고, 하나를 물리칠 때마다 상처가 조금 낫는다.", text = "거미 어미가 품고 있던 호박. 천 년 전의 꽃잎 하나가 안에 갇혀 있다. 나무가 아직 꽃을 피우던 때의 것이다."},
	"armring": {slot = "relic", name = "거인의 고리", might = 1.16, brace = 0.20, boon = "베는 힘이 세지고, 막을 때 숨이 덜 찬다.", text = "무덤의 거인이 팔에 끼고 있던 청동 고리. 사람에게는 허리띠만 해서 어깨에 비스듬히 멘다. 새긴 이름은 거인의 글자라 아무도 읽지 못한다."},
	"riverheart": {slot = "relic", name = "강의 심장", swim = 1.0, wind = 1.15, boon = "헤엄쳐도 지치지 않고 물살에 밀리지 않는다.", text = "강의 큰 뱀이 삼키고 있던 둥근 돌. 귀에 대면 물 흐르는 소리가 난다. 뱀이 먼저 살았는지 돌이 먼저 있었는지는 강만 안다."},
	"wool": {slot = "cloak", name = "양모 망토", warm = 0.62, by = "linet", price = 7, text = "두 번 두드려 짠 두꺼운 양모. 눈이 와도 겉에서만 녹는다."},
	"wolfcloak": {slot = "cloak", name = "늑대털 외투", warm = 0.94, by = "sophie", needs = {"wolfpelt": 3, "ibexhorn": 1}, price = 14, text = "산늑대 세 마리의 등가죽. 산양 뿔을 깎아 단추를 달았다. 눈 덮인 고개에서도 춥지 않다."},
	"griffincloak": {slot = "cloak", name = "그리핀 깃 망토", warm = 0.90, loft = 0.80, by = "bartolo", needs = {"griffinfeather": 5, "pelt": 1}, price = 22, text = "큰 깃을 기와처럼 겹쳐 꿰맸다. 바람을 머금어, 날개를 펴고 날 때 덜 가라앉는다."},
	"fur": {slot = "cloak", name = "사슴털 외투", warm = 0.85, by = "sophie", needs = {"pelt": 3}, price = 6, text = "털을 안쪽으로 넣어 지은 외투. 눈보라 속에서도 등이 따뜻하다."},
}
const UP := 5                    ## 하겐이 키워 주는 것은 다섯 번까지
const UP_MIGHT := 0.05           ## 한 번 키울 때마다 좋아지는 만큼
## 키우는 데 드는 것: [{재료}, 동전]
const UP_COST := [[{"scrap": 4, "leather": 1}, 10], [{"scrap": 6, "leather": 2, "blue": 1}, 20], [{"scrap": 8, "leather": 2, "blue": 2}, 35], [{"scrap": 10, "leather": 3, "blue": 3}, 55], [{"scrap": 12, "leather": 4, "blue": 5}, 80]]
const UP_WORDS := ["손잡이를 내 손에 맞게 다시 감았다.", "날과 이음매를 다시 잡았다.", "푸른 쇠를 한 겹 입혔다.", "무게가 사라진 것처럼 손에 붙는다.", "더 손댈 데가 없다. 하겐이 밑동에 제 표를 새겼다."]
## 갑옷마다 소매에 입힐 재질
const SLEEVES := {
	"croc": {"leather__plate": "leather__croc", "leather__bracer": "leather__croc"}, "mire": {"leather__plate": "leather__mire", "leather__bracer": "leather__mire"},
	"bristle": {"leather__plate": "cloth__bristle"}, "bear": {"leather__plate": "cloth__bear"},
}
const FINE := ["쓸 만한", "잘 벼린", "빼어난"]     ## 벼린 솜씨
const BETTER := 0.06             ## 솜씨가 한 단계 좋을 때마다 좋아지는 만큼
const DULL := 0.24               ## 다 무뎌졌을 때 떨어지는 만큼
const WEARY := 0.62              ## 이보다 무뎌지면 알려 준다
const WORN_OUT := {"sword": "칼날이 무뎌졌다. 하겐에게 맡기면 갈아 줄 것이다.", "shield": "방패가 덜컹거린다. 하겐에게 손봐 달라고 하자.", "armor": "갑옷이 여기저기 뜯어졌다. 하겐이 고칠 수 있을 것이다.", "bow": "시위가 해졌다. 하겐에게 맡기면 새로 걸어 줄 것이다."}
const QUIVER := 20               ## 화살통에 들어가는 화살

var stuff := {}                  ## 재료 이름: 개수
var owned := {}                  ## 장비 이름: {fine 솜씨 0~2, wear 무뎌진 정도 0~1}
var making := ""                 ## 대장간에서 두드리는 중인 것. 이때 저장했다가 불러오면 낸 것을 돌려받는다
var _arms: Array = []            # 갑옷을 따라 입는 팔: [약한 참조, 자세]
var worn := {}                   ## 자리: 장비 이름
var arrows := 0                  ## 화살통에 든 화살


func _ready() -> void:
	recall({})
	changed.connect(_dress_arms)
	Memory.keep(self, "gear")


func remember() -> Dictionary:
	return {stuff = stuff.duplicate(), owned = owned.duplicate(true), worn = worn.duplicate(), making = making, arrows = arrows}


func recall(kept: Dictionary) -> void:
	stuff = {}
	owned = {"sword": {fine = 0, wear = 0.0}, "shield": {fine = 0, wear = 0.0}}
	worn = {"sword": "sword", "shield": "shield", "armor": "", "bow": "", "shoes": "", "cloak": "", "relic": ""}
	arrows = clampi(int(kept.get("arrows", 0)), 0, QUIVER)
	for item: String in kept.get("stuff", {}):
		if STUFF.has(item):
			stuff[item] = int(kept.stuff[item])
	for item: String in kept.get("owned", {}):
		if KINDS.has(item):
			owned[item] = {fine = clampi(int(kept.owned[item].get("fine", 0)), 0, 2), wear = clampf(float(kept.owned[item].get("wear", 0.0)), 0.0, 1.0), up = clampi(int(kept.owned[item].get("up", 0)), 0, UP)}
	for slot: String in kept.get("worn", {}):
		if SLOTS.has(slot) and owned.has(kept.worn[slot]) and KINDS[kept.worn[slot]].slot == slot:
			worn[slot] = String(kept.worn[slot])
	making = ""
	changed.emit()
	if KINDS.get(kept.get("making", ""), {}).has("needs"):
		_give_back.call_deferred(kept.making)


## 다 만들지 못한 것의 재료와 품삯
func _give_back(what: String) -> void:
	for item: String in KINDS[what].needs:
		put(item, KINDS[what].needs[item])
	Purse.coins += KINDS[what].price


func count(item: String) -> int:
	return Finds.count("scale") if item == "scale" else stuff.get(item, 0)


func put(item: String, amount := 1) -> void:
	if item == "scale":
		Finds.put("scale", amount)
	else:
		stuff[item] = count(item) + amount
	changed.emit()


func take(item: String, amount := 1) -> bool:
	if count(item) < amount:
		return false
	if item == "scale":
		Finds.put("scale", -amount)
	else:
		stuff[item] -= amount
	changed.emit()
	return true


## 재료를 주웠다. 무엇을 몇 개 얻었는지 알린다
func gain(found: Dictionary, words := "") -> void:
	var names := []
	for item: String in found:
		if found[item] > 0:
			put(item, found[item])
			names.append("%s %d" % [STUFF[item][0], found[item]])
	if names:
		get_tree().call_group("notice", "tell", "%s%s개를 챙겼다." % [words, "개, ".join(names)])


## 하나를 물리쳤다. 왕의 인장을 지녔으면 상처가 아문다
func feast() -> void:
	var much := worth("relic", "feast", 0.0)
	if much > 0.0:
		var wounds: Node = get_tree().get_first_node_in_group("player").wounds
		if not wounds.fallen and wounds.health < 1.0:
			wounds.health = minf(wounds.health + much, 1.0)


## 화살을 화살통에 넣는다. 다 들어가지 않으면 남는다
func add_arrows(many: int) -> void:
	arrows = clampi(arrows + many, 0, QUIVER)
	changed.emit()


func has_stuff() -> bool:
	return STUFF.keys().any(func(item: String) -> bool: return item != "scale" and count(item) > 0)


## 가방에 적을 글
func words() -> String:
	return ", ".join(STUFF.keys().filter(func(item: String) -> bool: return item != "scale" and count(item) > 0).map(func(item: String) -> String: return "%s %d" % [STUFF[item][0], count(item)]))


## 만들 수 있는가. 모자란 것들의 이름을 돌려준다
func lacks(what: String) -> Array[String]:
	var out: Array[String] = []
	for item: String in KINDS[what].needs:
		if count(item) < KINDS[what].needs[item]:
			out.append(STUFF[item][0])
	if not Purse.has(KINDS[what].price):
		out.append("동전")
	return out


## 재료와 품삯을 낸다
func spend(what: String) -> bool:
	if lacks(what) or not Purse.pay(KINDS[what].price):
		return false
	for item: String in KINDS[what].needs:
		take(item, KINDS[what].needs[item])
	return true


## 새로 벼려 낸 것을 받아 바로 갖춘다. 이미 있으면 더 나은 솜씨로 바뀐다
func receive(what: String, fine: int) -> void:
	owned[what] = {fine = maxi(fine, owned.get(what, {fine = 0}).fine), wear = 0.0, up = up_of(what)}
	worn[KINDS[what].slot] = what
	changed.emit()


func wear(what: String) -> void:
	if owned.has(what):
		worn[KINDS[what].slot] = what
		changed.emit()


func take_off(slot: String) -> void:
	worn[slot] = ""
	changed.emit()


## "잘 벼린 장검"처럼 솜씨까지 붙인 이름
func title(what: String) -> String:
	var plain: String = KINDS[what].name if not KINDS[what].has("needs") or KINDS[what].has("by") else "%s %s" % [FINE[owned[what].fine], KINDS[what].name]
	return plain if up_of(what) < 1 else "%s +%d" % [plain, up_of(what)]


## 그 재료를 모두 팔 때 받는 동전
func price_of(item: String) -> int:
	return floori(count(item) * STUFF[item][1])


## 모두 판다. 값을 못 채우는 나머지는 남긴다
func sell(item: String) -> void:
	var price := price_of(item)
	if price > 0 and take(item, ceili(price / STUFF[item][1])):
		Purse.gain(price)


## 지금 갖춘 것이 그 일을 얼마나 잘하는가. 무뎌지면 떨어지고 솜씨가 좋으면 오른다
func worth(slot: String, what: String, plain := 1.0) -> float:
	return plain if worn[slot] == "" else worth_of(worn[slot], what, plain)


# ---------------------------------------------------------------- 키우기
func up_of(what: String) -> int:
	return int(owned.get(what, {}).get("up", 0))


## 키워서 나아지는 것이 있는가
func can_grow(what: String) -> bool:
	return KINDS[what].slot in ["sword", "shield", "armor", "bow"]


## 더 키우는 데 모자란 것들의 이름. 다 키웠으면 빈 배열이 아니라 그 말
func lacks_up(what: String) -> Array[String]:
	var out: Array[String] = []
	if up_of(what) >= UP:
		return out
	var cost: Array = UP_COST[up_of(what)]
	for item: String in cost[0]:
		if count(item) < cost[0][item]:
			out.append(STUFF[item][0])
	if not Purse.has(cost[1]):
		out.append("동전")
	return out


func grow(what: String) -> bool:
	if not owned.has(what) or up_of(what) >= UP or lacks_up(what) or not Purse.pay(UP_COST[up_of(what)][1]):
		return false
	for item: String in UP_COST[up_of(what)][0]:
		take(item, UP_COST[up_of(what)][0][item])
	owned[what]["up"] = up_of(what) + 1
	owned[what].wear = 0.0
	changed.emit()
	return true


## 그 장비의 값. 아직 없는 것은 쓸 만하게 벼렸을 때로 셈한다
func worth_of(item: String, what: String, plain := 1.0) -> float:
	var value := float(KINDS[item].get(what, plain))
	var mine: Dictionary = owned.get(item, {fine = 0, wear = 0.0})
	if what in ["power", "stop", "ward"]:
		value *= (1.0 + BETTER * mine.fine) * (1.0 + UP_MIGHT * up_of(item) * (0.5 if what == "ward" else 1.0)) * (1.0 - DULL * smoothstep(0.35, 1.0, mine.wear))
	return value


## 쓰는 만큼 닳는다
func rub(slot: String, much: float) -> void:
	var item: String = worn[slot]
	if item == "":
		return
	var before: float = owned[item].wear
	owned[item].wear = minf(before + much, 1.0)
	if before < WEARY and owned[item].wear >= WEARY:
		get_tree().call_group("notice", "tell", WORN_OUT[slot])


## 많이 상한 것을 쓰고 있는가
func is_weary() -> bool:
	return worn.values().any(func(item: String) -> bool: return item != "" and owned[item].wear >= WEARY)


## 지금 만들 수 있는데 아직 없는 것. 없으면 빈 글
func next_make() -> String:
	for item: String in KINDS:
		if KINDS[item].has("needs") and not KINDS[item].has("by") and not owned.has(item) and lacks(item).is_empty():
			return item
	return ""


## 모두 손보는 데 드는 동전. 멀쩡하면 0
func mending() -> int:
	var much := 0.0
	for item: String in owned:
		much += owned[item].wear if owned[item].wear > 0.08 else 0.0
	return ceili(much * 3.0)


func mend() -> void:
	for item: String in owned:
		owned[item].wear = 0.0
	changed.emit()


## 갖춘 갑옷에 맞춰 팔을 입힌다. pose는 팔 모형의 자세: cup, grip, claw, hold, draw
func dress_arm(arm: Node3D, pose: String) -> void:
	for old in arm.get_children():
		if old.has_meta("gear"):
			arm.remove_child(old)
			old.queue_free()
	var armor: String = worn.armor
	var sleeve := arm.find_child("cloth__sleeve", true, false) as Node3D
	if sleeve != null:
		sleeve.visible = armor == ""
	if armor == "":
		return
	var all: Node = load("res://people/models/arm_gear.glb").instantiate()
	var like := "mail" if armor == "mail" else "leather"      # 소매의 모형은 둘뿐이다. 나머지는 재질만 바꿔 입는다
	var suit: Node3D = all.get_node("%s_%s" % [pose, like])
	suit.owner = null
	all.remove_child(suit)
	all.free()
	suit.set_meta("gear", true)
	var layers: int = (arm.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).layers
	for part: MeshInstance3D in suit.find_children("*", "MeshInstance3D", true, false):
		part.owner = null
		part.name = String(part.name).trim_prefix("%s_%s__" % [pose, like])
		part.name = SLEEVES.get(armor, {}).get(String(part.name), String(part.name))
		part.layers = layers
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm.add_child(suit)
	PersonLook.dress(suit)


## 팔 모형을 입히고, 갑옷을 갈아입을 때마다 다시 입힌다
func keep_dressed(arm: Node3D, pose: String) -> void:
	_arms.append([weakref(arm), pose])
	arm.set_meta("armor", worn.armor)
	dress_arm(arm, pose)


## 그사이 사라진 팔은 잊고, 남은 팔만 갈아입힌다
func _dress_arms() -> void:
	_arms = _arms.filter(func(one: Array) -> bool: return one[0].get_ref() != null)
	for one: Array in _arms:
		var arm: Node3D = one[0].get_ref()
		if arm.get_meta("armor") != worn.armor:
			arm.set_meta("armor", worn.armor)
			dress_arm(arm, one[1])
