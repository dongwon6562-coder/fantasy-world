class_name Notes
extends RefCounted
## 수첩에 적을 것을 세상에서 모은다: 맡은 약속, 해 볼 만한 일, 배운 것.
## 한 가지는 {key, title, from, text, goal(길 안내의 목적지), ready(받으러 가거나 갚으러 갈 수 있다)}이다.

const HUNTS := {"wolf": "place gate", "goblin_few": "site meadow", "goblin_camp": "site camp", "rockback": "place ruin", "troll": "site road", "warden": "place ruin", "wyvern": "place nest", "gaunt": "place icecave", "creeper": "place icecave", "tusker": "trail tusker", "bandit_den": "place den", "wild_farm": "place burnt", "wild_watch": "place watch", "wild_battle": "place battle", "wild_grove": "place grove", "wild_cave": "place wildcave", "wild_orchard": "place orchard", "wild_road": "place aurenbridge", "wild_abbey": "place abbey", "wild_quarry": "place quarry", "wild_lookout": "place lookout", "wild_grotto": "place flooded", "wild_tomb": "place barrow", "toad": "place marsh", "wild_silver": "place silvermine", "wild_fort": "place ruinfort", "wild_den": "place wolfden", "wild_riverfort": "place riverfort", "wild_wreck": "place wreck", "wild_ogre": "place ogrepit", "wild_engine": "place engines", "wild_web": "place spidervale", "wild_bear": "place bearden", "wild_rot": "place blackrot", "wild_mother": "place mothertree", "bladebird": "place giantsteps", "wild_griffin": "place griffinnest", "hillgiant": "place giantkitchen", "barrowgiant": "place gianttomb", "drowned": "place lampbank", "croc": "place turtles", "rockcrab": "place thieves", "riverserpent": "place whirlpool", "scarecrow": "place pumpkinfield", "cockatrice": "place rosevale", "stoneknight": "place knightyard", "blackrider": "place oldcastle", "dragonfly": "place flypond", "mudman": "place sinkmud", "hydra": "place snakepool"}
const SEEKS := {"seek_ring": "place bridge", "seek_axe": "place pool", "seek_silk": "place den"}
const IDEAS := 3                 ## 해 볼 만한 일은 이만큼만 적는다
const FONDEST := 4

## 배우는 것: 이름, 알고 난 뒤의 글, 아직 모를 때의 글, 배우러 갈 곳
const LESSONS := {
	"stilts": ["장대 다리", "살살 밀면 저절로 바로 선다. 빨리 걸을수록 좌우로 기우니 반대쪽으로 막대를 민다. 깊은 물과 꺼지는 진흙을 걸어서 건넌다.", "갈대 배 마을의 요르크가 장대 다리를 빌려준다고 한다."],
	"crypt": ["종탑 아래의 예배당", "진흙 사람은 칼이 잘 먹히지 않는다. 떨어진 종을 울리면 물기가 빠져 굳는다. 다시 울리려면 숨을 좀 돌려야 한다. 불로 구워도 된다.", "안개 갈대밭의 기운 종탑 안에 아래로 내려가는 층계가 있다고 한다."],
	"glide": ["천 날개로 날기", "높은 데서 발밑이 비면 날개를 편다. 몸을 숙이면 빨라지고 젖히면 느려진다. 너무 느리면 떨어진다. 발이 닿기 전에 젖혀 속도를 죽인다.", "날개 벼랑에 사람이 메고 나는 날개를 만드는 사람이 있다고 한다.", "who bartolo"],
	"row": ["배 젓기와 헤엄치기", "배에 올라 밀면 노를 젓는다. 물가로 붙으면 물살이 약해 거슬러 오르기 쉽다. 깊은 데서 배가 없으면 헤엄친다. 헤엄치면 숨이 차고 물살에 밀리니 오래 있지 않는다.", "물 위의 시장에서는 배로 짐을 날라 줄 사람을 늘 찾는다고 한다.", "who nadira"],
	"lamp": ["등불 띄우기", "해가 진 뒤 에리카에게 종이 등불을 받아 물가에 내려놓는다. 하루에 하나. 등불을 띄운 밤에는 강가로 아무도 올라오지 않는다.", "다리 도시 아래 강가에서는 해가 지면 등불을 띄운다고 한다.", "who erika"],
	"herd": ["양 몰기", "양 뒤에서 천천히 걸으면 한데 뭉쳐 걸어간다. 뛰면 사방으로 흩어진다. 우리의 어귀가 보이면 그쪽으로 밀어 준다. 해가 지면 스스로 돌아간다.", "양털 마을의 양치기는 저녁마다 양을 우리로 몬다고 한다.", "who velten"],
	"cook": ["요리", "여관 화덕에서 재료를 썰어 솥에 넣고, 저으면서 끓인다. 버섯과 향초를 함께 넣으면 맛이 깊다. 붉은 버섯은 넣지 말 것.", "여관의 화덕과 솥을 써도 된다고 한다.", "place inn"],
	"bake": ["빵 굽기", "반죽을 화덕에 넣고 노릇해지면 꺼낸다. 하루에 네 개를 잘 구우면 오토가 품삯을 준다.", "빵집은 늘 일손이 모자라 보인다. 오토에게 물어보자.", "who baker"],
	"carry": ["짐 나르기", "짐을 들면 뛰지 말 것. 성하게 옮길수록 품삯이 많다. 하루에 세 번까지.", "심부름꾼 핀이 혼자 짐을 다 나른다. 도우면 품삯이 있을 것 같다.", "who finn"],
	"gather": ["버섯과 산딸기", "비가 온 뒤에 버섯이 많이 난다. 향초는 물가에 난다. 딴 자리에는 이틀 뒤에 다시 난다.", "숲에는 따 먹을 것이 많다고 한다.", "grow berry"],
	"fish": ["낚시", "찌가 쑥 들어가면 당긴다. 달아날 때는 손을 놓고, 지치면 감는다.", "개울 한쪽에 낚싯대가 세워져 있다고 한다.", "place pool"],
	"hunt": ["활과 사냥", "바람을 얼굴에 맞으며 몸을 숙이고 천천히 다가간다. 고개를 들면 멈춘다. 가슴 앞쪽을 맞히면 멀리 못 간다. 멀수록 조금 위를 겨눈다. 풀밭의 세 마리는 사람을 믿으니 쏘지 않는다.", "여관에 묵는 음유시인 이졸데는 길에서 활로 사냥을 했다고 한다.", "who isolde"],
	"track": ["발자국 읽기", "뾰족한 쪽이 간 쪽이다. 가장자리가 또렷하면 얼마 안 된 것이다. 핏자국은 마르기 전에 따라간다. 비가 오면 다 씻긴다.", "숲 바닥에 갈라진 발굽 자국이 찍혀 있을 때가 있다.", "herd"],
	"sword": ["칼싸움", "맞기 바로 앞에 막으면 상대가 비틀거린다. 베기를 누르고 있다가 놓으면 힘껏 벤다. 숨이 차면 손이 느려진다. 머리를 치면 깊고, 다리를 치면 절뚝거린다. 비틀거리는 상대에게 마무리가 뜨면 끝낼 수 있다.", "모험가 길드에 이름을 올리면 칼과 방패를 준다고 한다.", "place guild"],
	"ward": ["막는 상대 무너뜨리기", "가볍게 이어 치면 무기를 세워 막고 곧바로 되친다. 힘껏 치거나 기술을 쓰면 막은 것이 무너져 오래 비틀거린다. 옆과 등은 막지 못한다. 치켜들었다가 거두는 놈도 있으니 너무 일찍 막지 말자.", "잘 싸우는 놈들은 내 칼을 막기도 한다고 한다.", ""],
	"menace": ["붉게 번쩍이는 공격", "막아도 막히지 않는다. 막으면 숨이 모두 빠진다. 옆으로 비키면 큰 틈이 생긴다. 화면 가장자리의 빛은 보이지 않는 쪽에서 덤빈다는 뜻이다.", "큰 놈들이 온몸으로 치는 것은 방패로도 못 막는다고 한다.", ""],
	"grow": ["장비 키우기", "하겐의 대장간에서 키우기를 누르면 가진 장비를 다섯 번까지 더 좋게 할 수 있다. 푸른 쇠가 갈수록 많이 든다.", "하겐은 만들어 준 것을 다시 손봐서 더 좋게 만들기도 한다고 한다.", "who hagen"],
	"forge": ["쇠 벼리기", "쇠는 노랗게 달아올랐을 때 꺼내서 두꺼운 데를 고르게 친다. 식은 쇠나 이미 얇은 데를 치면 솜씨가 떨어진다. 무뎌진 것은 하겐이 고쳐 준다.", "고블린이 떨어뜨린 쇠붙이를 하겐에게 가져가면 무언가 만들 수 있을 것 같다.", "who hagen"],
	"deep": ["돌문 아래의 갑옷", "큰 칼을 내려찍으면 칼끝이 바닥에 박힌다. 그때 가슴의 푸른 돌을 친다. 바닥을 타고 오는 푸른 물결은 기둥이 막아 준다.", "유적에서 푸른 돌이 놓여 있던 방에 닫힌 돌문이 있다. 가운데에 둥근 홈이 있었다.", "place ruin"],
	"beast": ["동물 사귀기", "먹이를 주고 쓰다듬으면 정이 든다. 곁에서 뛰거나 칼을 휘두르면 싫어한다.", "농가의 닭과 말, 광장의 고양이. 먹을 것을 들고 다가가 보자.", "place farm"],
	"ride": ["말 타기", "막대를 끝까지 밀면 빠르게 걷고, 박차를 넣으면 달린다. 달리다가 낮은 울타리를 만나면 뛰어넘는다. 멀리 두고 왔으면 휘파람을 불자. 기둥에 매어 두면 밤에도 돌아가지 않는다.", "농가 풀밭에 하누스라는 말이 있다. 친해지거나 발터에게 물어보면 태워 줄지도 모른다.", "beast horse"],
	"tavern": ["주점의 밤", "저녁이면 여관에 사람들이 모인다. 맥주 한 잔을 사서 긴 탁자에 앉으면 건배할 수 있다.", "저녁이면 여관에서 노랫소리가 난다.", "place inn"],
	"room": ["방 꾸미기", "리네트와 군터에게 산 것을 내 방에 놓는다. 가구도 옮길 수 있다.", "방이 조금 허전하다. 천 가게와 그릇 가게를 둘러보자.", "place cloth"],
	"city": ["아우렌부르크", "숲 북쪽 끝에서 돌다리를 건너면 성문이다. 송어와 버섯은 여기서 더 비싸게 팔린다. 칼은 칼집에 넣어 두자.", "숲 너머로 성의 탑이 보인다. 그 아래에 큰 도시가 있다고 한다.", "place citygate"],
	"citydoor": ["도시의 가게들", "주점에서는 저녁을 먹고 하룻밤 묵을 수 있다. 다친 데는 약방에서 고치고, 초 가게의 상자를 날라 주면 심부름값을 받는다. 저마다 사는 사람의 하루가 있어, 밤이면 다들 주점에 모인다.", "시장 옆에 불을 켠 주점이 있다. 도시 사람들은 저녁이면 거기 모인다고 한다.", "place cityinn"],
	"mountain": ["바람 부는 산", "큰 바람 앞에는 휘파람 같은 소리가 난다. 멈춰 서거나 바위 뒤에 붙으면 밀리지 않는다. 비룡은 덮치기 전에 운다. 그때 옆으로 비키거나 방패로 막자.", "마을 서쪽에 바람 부는 산이 있다. 꼭대기에는 무언가 큰 것이 돌고 있다.", "place foot"],
	"icecave": ["얼음 동굴", "서리귀는 눈이 없다. 몸을 숙이고 천천히 걸으면 듣지 못한다. 고드름이 깨지는 소리에는 귀가 먹어 비틀거린다. 여름에도 몸이 어니 겉옷을 챙기자.", "산길의 벼랑턱 곁에 얼음이 흘러내린 굴이 있다고 한다.", "place icecave"],
	"creeper": ["서리지네", "등껍질은 칼을 튕긴다. 불로 달군 자리와, 일어섰을 때의 배를 노린다. 달려들 때 기둥 앞에 섰다가 비키면 제 머리를 박는다. 발밑이 푸르게 빛나면 곧 솟구친다.", "얼음 동굴 끝에 언 호수가 있다. 얼음 밑으로 무언가 지나다닌다.", "place icecave"],
	"tusker": ["이끼엄니", "몸통의 털가죽은 칼이 잘 들지 않는다. 다리를 거듭 치면 주저앉는다. 그때 등에 올라 오래전에 박힌 창을 밀어 넣는다. 몸을 털면 막기를 눌러 붙잡는다. 달려들 때 굵은 나무 앞에 섰다가 비키면 제 머리를 박는다. 엄니는 부러진다.", "숲의 나무가 뿌리째 넘어져 있다는 이야기를 얀이 하고 다닌다.", "who jan"],
	"toad": ["갈대등", "웅덩이에 가라앉아 갈대섬인 척한다. 거품이 이는 섬을 먼저 치면 놀라 비틀거린다. 뛰어 내려찍으면 비켜서서 진흙에 박힌 사이에 친다. 혀에 감기면 혀를 벤다. 목이 부풀면 목을 찌르거나 불을 붙인다. 피를 흘리면 다른 웅덩이로 달아난다.", "강 건너 안개 늪에서는 갈대섬이 움직인다고 한다.", "place marsh"],
	"bandit": ["산적과 싸우기", "방패는 가벼운 베기를 막아 낸다. 힘껏 베면 벌어지고, 등 뒤와 불은 막지 못한다. 창잡이에게는 바짝 붙는다. 활잡이는 나무 뒤에 숨어 다가간다. 다친 산적은 무기를 버리고 빌기도 한다. 살려 줄지는 내가 정한다.", "숲 서쪽에 통나무 울타리를 두른 산적 소굴이 있다고 한다. 두목은 덩치가 아주 크다는 소문이다.", "place den"],
	"hollow": ["숲의 마법사", "이르마에게 얼음과 치유를 배웠다. 얼음은 물을 얼려 길을 내고, 얼어붙은 몬스터는 세게 치면 깨진다. 치유는 배가 고파지지만 다친 사람과 시든 풀을 살린다.", "숲 동쪽 깊은 데에 안개가 걷히지 않는 곳이 있다고 한다.", "place hollow"],
	"company": ["길동무", "함께 가자고 하면 숲과 산, 유적까지 따라나선다. 말을 걸어 기다리게 하거나 불을 피우고 쉴 수 있다. 크게 다치면 물러나니 쉬게 해 주자. 쓰러지면 얼른 묶어 주어야 한다.", "정이 든 사람에게 같이 가자고 해 보자. 콘라트, 루카, 이졸데는 싸울 줄 아는 것 같다.", "who konrad"],
	"camp": ["모닥불", "불가에 앉으면 상처가 빨리 아물고, 길동무가 불을 지키는 동안 아침까지 잘 수 있다. 비가 오면 불을 피울 수 없다. 이야기는 쉴 때마다 조금씩 더 들려준다.", "길동무와 숲이나 산에 나가면 불을 피우고 쉬었다 갈 수 있다.", "who konrad"],
	"woodspider": ["숲거미", "머리 위 거미줄에 매달려 기다리다 떨어져 덮친다. 위를 보고 걷는다. 몸을 낮추면 곧 뛰어오른다는 뜻이다. 옆으로 비키고 등을 친다. 불을 무서워한다.", "고목 숲 북쪽 골짜기에는 낮에도 안 보이는 거미줄이 있다고 한다.", "place spidervale"],
	"woodbear": ["검은 멧곰", "먼저 일어서서 경고한다. 그때 천천히 물러나면 따라오지 않는다. 달려들 때 옆으로 비키면 지나쳐 가서 돌아서는 데 오래 걸린다. 앞발을 들면 뒤로 물러선다.", "고목 숲의 서북쪽 굴에 검은 곰이 산다고 한다.", "place bearden"],
	"stump": ["걷는 그루터기", "잠들어 있으면 그루터기와 구별이 안 된다. 통나무 같은 팔을 내려찍으면 땅에 박힌다. 그때 친다. 땅이 갈라지면 뿌리가 솟으니 자리를 옮긴다. 속이 썩어서 불에 잘 탄다.", "고목 숲 남쪽에서는 그루터기가 걸어 다닌다고 한다.", "place blackrot"],
	"spidermother": ["거미 어미", "앞다리를 들면 찌르고, 배를 세우면 거미줄을 쏜다. 거미줄에 걸리면 느려지니 칼을 휘둘러 끊는다. 천장으로 올라가면 그림자를 보고 비킨다. 떨어져 바닥을 친 다음이 칠 때다.", "어미 나무의 꼭대기에 숲거미의 어미가 산다고 한다.", "place mothertree"],
	"bladebird": ["칼깃새", "쇠 깃을 부딪치는 소리는 물러나라는 뜻이다. 물러나면 쫓아오지 않는다. 고개를 숙이면 곧장 내달려 베고 지나간다. 옆으로 비키고 등을 치거나, 방패로 깃을 받아 넘어뜨린다. 날개가 커서 바람에 쉽게 뒤집힌다.", "바람 언덕의 키 큰 풀 속에는 날개가 칼날 같은 새가 떼로 산다고 한다.", "place giantsteps"],
	"dragonfly": ["큰잠자리", "제 못을 지킨다. 날갯소리가 높아지고 꼬리를 말면 곧장 날아든다. 옆으로 비키거나 날아드는 순간을 맞받아 베면 떨어져 버둥거린다. 바람과 불에 약하다. 못에서 멀어지면 쫓지 않는다.", "안개 갈대밭 동쪽의 못에는 개만 한 잠자리가 산다고 한다.", "place flypond"],
	"wisp": ["도깨비불", "밤의 늪에서 등불처럼 손짓한다. 따라가면 길을 잃는다. 건드리면 붉게 타올라 부딪쳐 온다. 사람이 켠 등불 곁에는 오지 못하니 등불 길의 불을 켜 두면 된다. 바람과 빛 마법에 약하고, 불은 오히려 삼킨다.", "안개 갈대밭에서 밤에 불빛을 보거든 먼저 그것이 깜박이는지 보라고 한다. 사람의 등불은 깜박이지 않는다.", "place lanternroad"],
	"mudman": ["진흙 사람", "진흙 속에서 솟아오른다. 몸이 물러 칼이 지나간다. 불로 구우면 굳어서 칼이 먹힌다. 멀리서는 진흙을 던져 걸음을 묶고, 땅속으로 꺼지면 거품이 이는 데서 솟는다. 두 팔을 뻗고 덤비면 막지 말고 비킨다.", "꺼지는 진흙밭에는 발자국이 들어가기만 하고 나오지 않는다고 한다.", "place sinkmud"],
	"hydra": ["머리 셋 달린 물뱀", "가운데 머리는 내리찍고, 넓적한 머리는 독침을 뱉고, 흰 머리는 찬 안개를 내쉰다. 내리찍은 머리가 바닥에 놓일 때 벤다. 늘어진 머리는 죽은 것이 아니라 한참 뒤에 다시 깬다. 불로 마무리하면 깨지 못한다. 웅덩이에서 멀어지면 쫓지 않는다.", "안개 갈대밭 남쪽 웅덩이의 뱀은 머리가 몇인지 본 사람마다 말이 다르다.", "place snakepool"],
	"scarecrow": ["호박밭의 허수아비", "밤이면 장대에서 내려온다. 보고 있으면 움직이지 않고, 눈을 떼면 그 사이에 다가온다. 여럿이면 다 볼 수 없으니 울타리나 헛간을 등지고 선다. 짚이라 불 한 번에 활활 탄다.", "호박밭 집의 할머니는 허수아비를 다섯 세웠다고 한다. 밤에 세어 보면 여섯일 때가 있단다.", "place pumpkinfield"],
	"cockatrice": ["돌닭", "목을 부풀리면 물러나라는 뜻이다. 눈이 타오를 때 마주 보면 몸이 굳는다. 고개를 돌리거나 방패를 들면 괜찮다. 등불이나 빛 마법을 눈에 비추면 제 눈이 먼다. 내달린 다음 돌아설 때가 빈틈이다.", "들장미 골짜기의 석상은 깎은 사람이 없다고 한다. 표정이 너무 생생해서 아무도 오래 보지 않는다.", "place rosevale"],
	"stoneknight": ["돌 기사", "석상들 사이에 섞여 서 있다가 앞을 지나가면 깨어난다. 몸이 돌이라 칼이 튕긴다. 크게 내리찍은 칼이 바닥에 박히면 그때 친다. 바람으로 밀쳐도 비틀거린다. 걸음이 느리니 둘이 깨면 달아나도 된다.", "돌 기사들의 뜰에서는 석상을 세지 말라고 한다. 셀 때마다 수가 다르다.", "place knightyard"],
	"blackrider": ["검은 기수", "옛 성의 마당에 들어서면 말을 타고 달려든다. 벽을 등지고 서 있다가 비키면 말이 벽을 들이받는다. 달린 자리에는 불이 남는다. 말이 쓰러지면 걸어서 싸운다. 칼날이 달아오르면 불길이 곧게 뻗으니 옆으로 비킨다. 불 마법은 거의 듣지 않는다.", "산꼭대기 옛 성의 마당에서는 비가 와도 불이 꺼지지 않는다고 한다.", "place oldcastle"],
	"drowned": ["물에 빠져 죽은 이들", "밤이면 강물에서 걸어 나온다. 걸음은 느리지만 팔을 뻗고 덤비면 붙잡힌다. 붙잡히면 칼을 휘두르거나 방패로 밀친다. 빛을 비추면 얼굴을 가리고 물러난다. 젖어 있어 불은 잘 붙지 않는다.", "등불 강가에서는 해가 지면 물가에 등을 지고 서지 말라고 한다.", "place lampbank"],
	"croc": ["강악어", "물낯에 눈 둘이 떠 있으면 통나무가 아니다. 입을 다물고 등을 낮추면 곧 뛰쳐나온다. 옆으로 비키면 헛물고 비틀거린다. 물면 몸을 굴리니 그 전에 빠진다. 뒤에 서면 꼬리가 온다. 물에서 멀리 떨어지면 쫓지 않는다.", "여울의 거북들이 한꺼번에 물로 뛰어들 때는 까닭이 있다.", "place turtles"],
	"rockcrab": ["바위집게", "물가의 이끼 낀 바위가 어제와 다른 자리에 있으면 돌아간다. 앞에서는 칼이 껍질에 튄다. 집게를 높이 들었다 내리찍으면 땅에 박힌다. 그때 친다. 아니면 옆과 뒤로 돈다.", "도적의 나루 아래쪽 물가에는 밤새 걸어 다니는 바위가 있다고 한다.", "place thieves"],
	"riverserpent": ["강의 큰 뱀", "배로 들어가면 밑에서 들이받는다. 물결이 모이는 곳에서 비킨다. 배 위에서 일어서거나 넓적한 바위에 올라 싸운다. 목을 뒤로 젖히면 머리로 내리찍고, 비키면 머리가 물낯에 놓인다. 목을 옆으로 낮추면 몸을 낮춘다. 목이 높을 때는 활과 마법만 닿는다.", "소용돌이 못에는 배를 띄우지 않는다. 뱃사람들은 까닭을 말하지 않고 강에 빵만 던진다.", "place whirlpool"],
	"griffin": ["그리핀", "둥지에 다가가지 않으면 덤비지 않는다. 날개를 접으면 내리꽂는다는 뜻이다. 방패로 쳐 내거나 바람을 맞히면 바닥에 처박힌다. 두 번 내리꽂은 다음에는 내려앉는다. 앞발이 들리면 물러서고, 몸을 낮추면 옆으로 비킨다.", "날개 벼랑 위쪽 바위 꼭대기에 커다란 둥지가 있다고 한다.", "place griffinnest"],
	"hillgiant": ["언덕 거인", "통나무는 한 걸음 떨어진 데를 내리친다. 발밑이 오히려 낫지만 오래 있으면 밟힌다. 발을 들면 빠져나온다. 다리를 거듭 치면 무릎이 꺾여 머리가 내려온다. 멀리 달아나면 바위가 날아온다. 웅크리고 지나가면 발밑의 사람을 잘 못 본다.", "언덕 너머에서 저녁마다 연기가 오른다. 솥이 집만 하다는 이야기가 있다.", "place giantkitchen"],
	"barrowgiant": ["무덤의 거인", "널방에 들어서면 깨어난다. 망치를 머리 위로 들면 땅이 갈라져 온다. 줄에서 옆으로 비킨다. 기둥돌은 갈라지는 땅을 막아 준다. 다리를 거듭 치면 무릎을 꿇는다. 절반쯤 다치면 불이 세어져 쉬지 않고 휘두른다.", "바람 언덕에 배를 엎어 놓은 것 같은 긴 봉분이 있다. 문은 열려 있다.", "place gianttomb"],
	"wilds": ["동쪽 벌판", "큰길을 따라가면 돌다리와 무너진 망루가 나온다. 북쪽은 깊은 숲이다. 여기 사는 것들은 마을 숲의 것보다 훨씬 세니, 좋은 갑옷과 숨이 찰 때 물러설 자리를 먼저 챙기자. 옛 싸움터에는 밤에만 나타나는 것이 있다.", "아랫마을 배추밭 옆으로 난 길이 동쪽 고개를 넘는다. 너머에는 아주 넓은 벌판이 있다고 한다.", "place pass"],
	"relic": ["유물", "지니고만 있어도 힘이 붙는 오래된 물건. 가방의 장비 보기에서 하나를 골라 지닌다. 반지, 목걸이, 인장, 돌, 벌판에 넷이 있고, 하나는 늪의 무언가가 삼켰다고 한다.", "동쪽 벌판과 깊은 숲의 오래된 자리에는 보물 궤짝이 숨어 있다고 한다. 그 앞은 센 것들이 지킨다.", "place watch"],
	"build": ["집 짓기", "주춧돌, 마루, 기둥, 벽, 지붕, 침대 차례로 짓는다. 통나무는 숲에서 벤다.", "숲 어귀에 볕 좋은 빈터가 있다. 경비병 로타르가 맡아 둔 땅이다.", "place plot"],
}

var tree: SceneTree
var player: Node3D
var learned := {}                ## 배운 것


func _init(from: SceneTree) -> void:
	tree = from


func _first(group: String) -> Node:
	return tree.get_first_node_in_group(group)


# ---------------------------------------------------------------- 약속

## 끝낼 수 있는 것이 먼저 온다
func promises() -> Array:
	var out := []
	for name: String in Requests.taken:
		out.append(_request(name))
	for who: String in ["innkeeper", "baker"]:
		var talk := Landmarks.talk_of(who, tree)
		if talk != null and Village.is_alive(who):
			out.append_array(talk.call("promises"))
	var mila := CitizenTalk.one("mila")
	if mila != null and mila.box and Village.is_alive(mila.box):
		out.append({key = "candlebox", title = "초 상자 전하기", from = "밀라의 부탁", text = "%s에게 가져다주면 심부름값으로 동전 %s 닢을 받는다." % ["주점의 로자" if mila.box == "rosa" else "약방의 암브로스", Purse.words(CitizenTalk.ERRAND)], goal = "who " + mila.box, ready = false})
	out.append_array(Throne.promises())
	out.append_array(Envoys.promises())
	out.append_array(Settlers.promises())
	if is_instance_valid(OldWar.here):
		out.append_array(OldWar.here.promises())
	out.append_array(Flags.promises())
	if HiddenPlaces.here != null:
		out.append_array(HiddenPlaces.here.promises())
	out.append_array(Hearts.promises())
	var porter := _first("porter")
	if porter != null:
		out.append_array(porter.promises())
	var house: House = _first("house")
	if house != null and house.todo():
		out.append({key = "house", title = "집 짓기", from = "나와의 약속", text = house.todo(), goal = "place plot", ready = false})
	if Company.here != null and Company.here.friend != null and Company.here.friend.waiting:
		out.append({key = "company", title = "기다리는 길동무", from = PersonHarm.name_of(Company.here.who), text = "내가 돌아올 때까지 그 자리에서 기다리고 있다. 다시 같이 가자고 말하자.", goal = "who " + Company.here.who, ready = false})
	out.append_array(_events())
	var early := out.filter(func(one: Dictionary) -> bool: return one.ready)
	return early + out.filter(func(one: Dictionary) -> bool: return not one.ready)


## 다가오거나 벌어지고 있는 큰 사건
func _events() -> Array:
	var flood: Flood = _first("flood")
	if flood != null and Happenings.is_on("flood"):
		return flood.promises()
	if Happenings.is_on("raid"):
		return [{key = "raid", title = "고블린을 막자", from = "종이 울린다", text = "고블린이 가판의 물건을 노린다. 짐을 진 놈을 때리면 떨어뜨린다.", goal = "place well", ready = false}]
	if Happenings.stage == "over":
		return []
	if Happenings.is_today("feast"):
		return [{key = "feast", title = "등불 축제", from = "마을 사람들", text = "해가 지면 광장에 모두 모인다. 춤추고, 사과를 던지고, 밤이 깊으면 하늘등을 띄운다.", goal = "place well", ready = false}]
	if Happenings.is_tomorrow("feast"):
		return [{key = "feast", title = "내일은 등불 축제", from = "마을 사람들", text = "내일 해 질 녘에 광장에서 열린다.", goal = "place well", ready = false}]
	if Happenings.is_today("raid"):
		return [{key = "raid", title = "오늘 밤을 조심하자", from = "마을의 소문", text = "고블린이 마을 가까이까지 왔다고 한다. 칼을 챙겨 두자. 밤에 종이 울리면 광장으로 가자.", goal = "place well", ready = false}]
	if Happenings.is_tomorrow("flood") or Happenings.is_today("flood"):
		return [{key = "flood", title = "큰비가 온다", from = "마을의 소문", text = "개울이 넘치면 아랫마을의 농부네 집이 가장 먼저 잠긴다. 낮이 되면 가 보자.", goal = "place farm", ready = false}]
	return []


func _request(name: String) -> Dictionary:
	var one: Dictionary = Requests.ALL[name]
	var ready: bool = Requests.taken[name].ready
	var goal := "who gerda"
	var text: String = one.text
	if ready:
		text = "해냈다. 길드의 게르다에게 알리면 동전 %s 닢을 받는다." % Purse.words(one.pay)
	else:
		match one.kind:
			"bring": goal = "place pool" if one.item == "trout" else "herd" if one.item == "venison" else "grow " + one.item
			"parcel": goal = "who " + one.to
			"seek": goal = SEEKS[name]
			"hunt": goal = HUNTS[name]
	return {key = name, title = one.title, from = "%s의 의뢰 · 품삯 %s 닢" % [PersonHarm.PEOPLE[one.who], Purse.words(one.pay)], text = text, goal = goal, ready = ready, terms = "" if ready else Requests.progress(name)}


# ---------------------------------------------------------------- 해 볼 만한 일

func ideas() -> Array:
	var out := []
	var late: bool = Day.night > 0.4
	if player.hunger.full < player.hunger.HUNGRY:
		_add(out, "eat", "배를 채우자", "배가 고프면 힘이 빠지고 상처도 더디 낫는다. 빵은 한 닢이고, 재료가 있으면 여관에서 끓여 먹을 수 있다.", "place inn" if late else "place bakery")
	if player.warmth.warm < Warmth.COOL and Season.cold() > 0.0:
		_add(out, "warm", "몸을 녹이자", "몸이 식으면 걸음이 굼떠지고 상처가 생긴다. 집 안이나 불가에 있으면 금세 돌아온다.", "place inn" if late else "place bakery")
	elif Season.is_winter() and not Gear.worn.cloak:
		_add(out, "cloak", "겨울 겉옷 구하기", "맨몸으로는 밖에 오래 못 있는다. 천을 파는 리네트에게 두꺼운 양모 망토가 있고, 사슴 가죽 석 장이면 소피가 털외투를 지어 준다.", "who linet")
	if player.wounds.health < 0.6:
		_add(out, "rest", "쉬어야겠다", "다친 데가 욱신거린다. 침대에서 자고 나면 낫는다.", "place inn")
	if Day.part == 2:
		_add(out, "bed", "내 방에서 자기", "밤이 깊었다. 여관 위층에 브루노가 내준 방이 있다. 방값은 나중에 치러도 된다.", "place inn")
	if Finds.count("coin") > 0 and not late:
		_add(out, "coin", "옛 은화 보여 주기", "유적에서 찾은 은화다. 옛날 물건을 볼 줄 아는 군터에게 보여 주자.", "who gunter")
	if Finds.count("tablet") > 0 and "tablet" not in Finds.shown:
		_add(out, "tablet", "새김돌 보여 주기", "글자 같은 것이 새겨진 돌이다. 베르타 할머니라면 알지도 모른다.", "who berta")
	if Magic.stone and is_instance_valid(Deep.here) and not Deep.here.fallen and Requests.joined and player.wounds.health > 0.8:
		_add(out, "learn_deep", LESSONS.deep[0] if Deep.here.opened else "닫힌 돌문 열어 보기", LESSONS.deep[2] if not Deep.here.opened else "돌문 아래에 빈 갑옷들이 서 있다. 푸르게 빛나는 돌이 돋은 홀까지 내려가 보자. 빛 마법과 튼튼한 방패가 있어야 한다.", "place ruin")
	_seek_teacher(out)
	if late:
		if not learned.has("tavern") or Day.count % 2 == 0:
			_add(out, "tavern", "여관의 저녁", "일을 마친 사람들이 여관에 모인다. 노래하는 날도 있다.", "place inn")
	if met().size() < 3:
		_add(out, "hello", "마을 사람들과 인사하기", "아직 아는 얼굴이 별로 없다. 날마다 말을 걸다 보면 친해질 것이다.", "who neighbor" if "neighbor" not in met() else "who helga")
	if not Requests.joined:
		_add(out, "guild", "모험가 길드 찾아가기", "광장 안쪽의 큰 집이다. 이름을 올리면 칼과 방패를 주고, 의뢰를 맡을 수 있다고 한다.", "place guild")
	elif Requests.can_take() and Requests.taken.is_empty() and not Requests.board().is_empty():
		var title: String = Requests.ALL[Requests.board()[0]].title
		_add(out, "board", "새 의뢰 보러 가기", "오늘 게시판에 \"%s\"라고 적힌 종이가 붙었다." % title, "place guild")
	if Requests.armed and not late and not Village.is_shunned_by("hagen"):
		if Gear.is_weary():
			_add(out, "mend", "장비 고치기", "쓰던 것이 많이 상했다. 하겐에게 맡기면 동전 %s 닢이면 된다." % Purse.words(Gear.mending()), "who hagen")
		elif Gear.next_make():
			_add(out, "forge", "%s 벼리기" % Gear.KINDS[Gear.next_make()].name, "재료와 품삯이 다 모였다. 하겐의 대장간에서 두드려 만들자.", "who hagen")
		elif not learned.has("forge") and Gear.has_stuff():
			_add(out, "learn_forge", LESSONS.forge[0], LESSONS.forge[2], "who hagen")
	var innkeeper := Landmarks.talk_of("innkeeper", tree)
	if innkeeper != null and Village.is_alive("innkeeper") and innkeeper.quest == "":
		_add(out, "ask_inn", "브루노와 이야기하기", "여관에 손님이 없다. 무슨 걱정이 있는 얼굴이다.", "who innkeeper")
	var house: House = _first("house")
	if house != null and not house.is_mine():
		if not House.seen:
			_add(out, "plot", "숲 어귀 둘러보기", "숲길 옆에 볕 좋은 빈터가 있다고 한다.", "place plot")
		elif Purse.has(House.PRICE):
			_add(out, "plot", "빈터 사기", "동전 %d닢이 모였다. 로타르에게 땅값을 치르면 내 터가 된다." % House.PRICE, "who lothar")
	if not late:
		var animals: Animals = _first("animals")
		if animals != null and animals.egg_day != Day.count and animals.sprinkled != Day.count:
			_add(out, "hens", "닭 모이 주기", "모이를 뿌려 주면 다음 날 달걀을 하나 더 낳는다.", "place farm")
		var porter := _first("porter")
		if porter != null and porter.job() == "" and porter.has_more():
			_add(out, "porter", "핀의 짐 나르기", "짐을 날라 주면 품삯을 받는다. 오늘은 아직 짐이 남았다.", "who finn")
		for key: String in ["gather", "fish", "carry", "bake", "beast"]:
			if not learned.has(key) and out.size() < 8:
				_add(out, "learn_" + key, LESSONS[key][0], LESSONS[key][2], LESSONS[key][3])
		if not learned.has("ride") and learned.has("beast") and Village.is_alive("valter"):
			_add(out, "learn_ride", "말 타 보기", LESSONS.ride[2], LESSONS.ride[3])
		if Gear.owned.has("ash"):
			if not learned.has("track"):
				_add(out, "learn_track", LESSONS.track[0], LESSONS.track[2], LESSONS.track[3])
		elif learned.has("gather") and Village.is_alive("isolde"):
			_add(out, "learn_hunt", "활 배우기", LESSONS.hunt[2], LESSONS.hunt[3])
		if not learned.has("city") and not City.here.law.is_barred():
			_add(out, "learn_city", "아우렌부르크에 가 보기", LESSONS.city[2], "place citygate")
		elif not learned.has("citydoor") and not City.here.law.is_barred():
			_add(out, "learn_citydoor", "도시의 주점에 들르기", LESSONS.citydoor[2], "place cityinn")
		elif not learned.has("mountain"):
			_add(out, "learn_mountain", "산에 올라 보기", LESSONS.mountain[2], "place foot")
		elif not learned.has("wilds"):
			_add(out, "learn_wilds", "동쪽 고개 넘어 보기", LESSONS.wilds[2], LESSONS.wilds[3])
		elif not learned.has("icecave"):
			_add(out, "learn_icecave", "얼음 동굴 찾아가기", LESSONS.icecave[2], LESSONS.icecave[3])
		elif not learned.has("creeper"):
			_add(out, "learn_creeper", "언 호수의 그림자", LESSONS.creeper[2], LESSONS.creeper[3])
		elif not learned.has("bandit"):
			_add(out, "learn_bandit", "서쪽 숲의 울타리", LESSONS.bandit[2], LESSONS.bandit[3])
		elif not learned.has("relic") and Requests.rank() >= 2:
			_add(out, "learn_relic", "벌판의 보물 찾기", LESSONS.relic[2], LESSONS.relic[3])
		elif not City.here.law.is_barred() and (Bag.count("trout") > 1 or Bag.count("chanterelle") > 2):
			_add(out, "sell_city", "큰 시장에서 팔기", "숲에서 얻은 것이 모였다. 아우렌부르크에서는 값을 더 쳐준다고 한다.", "place market")
		if "jan" in Ties.heard or "valter" in Ties.heard:
			if Ties.quarrel != "peace":
				_add(out, "fence", "얀과 발터의 다툼", "경계 때문에 둘이 말도 안 한다. 오래 산 사람에게 옛날 일을 물어보자.", "who jan" if "stone" in Ties.heard else "who fritz")
	if not learned.has("company"):
		for who: String in Companion.MAKE:
			if Company.can_ask(who) and Village.is_alive(who):
				_add(out, "learn_company", "%s 함께 길 나서기" % PersonHarm.with(PersonHarm.name_of(who), "과", "와"), "이제 친구가 되었다. 같이 가자고 하면 따라나설지도 모른다.", "who " + who)
				break
	var troubled := Hearts.troubled()
	if troubled:
		_add(out, "heart", "%s 살펴보기" % PersonHarm.with(PersonHarm.name_of(troubled), "을", "를"), "요즘 무슨 걱정이 있는 얼굴이다. 나에게라면 털어놓을지도 모른다.", "who " + troubled)
	var friend := _fond_one()
	if friend:
		_add(out, "gift", "%s에게 선물하기" % PersonHarm.PEOPLE[friend], "좋아하는 것을 마침 가지고 있다.", "who " + friend)
	# 급한 것은 늘 적고, 나머지는 날마다 돌려 적는다
	var urgent := out.filter(func(one: Dictionary) -> bool: return one.key in ["eat", "rest", "bed", "coin", "tablet", "hello", "hollow"])
	var rest := out.filter(func(one: Dictionary) -> bool: return one not in urgent)
	for i in mini(Day.count % maxi(rest.size(), 1), maxi(rest.size() - IDEAS, 0)):
		rest.append(rest.pop_front())
	return (urgent + rest).slice(0, IDEAS)


## 숲의 마법사를 찾아가 배우는 일
func _seek_teacher(out: Array) -> void:
	if not Hollow.is_built():
		return
	var hollow := Hollow.here
	if not hollow.opened:
		if hollow.awake_count() > 0:
			_add(out, "hollow", "남은 표식 깨우기", "나무에 새겨진 소용돌이가 빛을 머금었다. 둘레의 전나무에 같은 것이 더 있을 것이다. 빛을 켜고 가까이 가 보자.", "place hollow")
		elif hollow.asked or hollow.met:
			_add(out, "hollow", "안개 속의 옛 동무 찾기", "숲 동쪽 깊은 데, 안개가 걷히지 않는 곳. 나무에 새긴 소용돌이에 빛을 가까이 대 보라고 했다." if hollow.asked else "안개 속에서 길을 잃었다. 베르타 할머니라면 이 숲을 알지도 모른다.", "place hollow" if hollow.asked else "who berta")
		elif Magic.used.light > 2:
			_add(out, "ask_light", "베르타에게 빛 이야기 듣기", "베르타 할머니는 내 빛을 보고도 놀라지 않았다. 전에도 본 적이 있는 것 같다.", "who berta")
		return
	match hollow.lesson:
		0: _add(out, "hollow", "안개가 걷힌 숲으로", "표식이 모두 깨어났다. 숲 안쪽에 누가 살고 있을까.", "who irma")
		1:
			if hollow.flower:
				_add(out, "hollow", "흰 꽃을 이르마에게", "꽃을 꺾었다. 이르마에게 보여 주자.", "who irma")
			else:
				_add(out, "hollow", "연못의 섬까지 건너기", "물을 얼려 길을 내고, 섬에 핀 흰 꽃을 꺾어 오라고 했다. 발 디딜 만큼씩 앞을 얼리자.", "who irma")
		2:
			if Day.count > hollow.lesson_day:
				_add(out, "hollow", "두 번째 마법 배우기", "하룻밤이 지났다. 이르마가 다른 마법도 가르쳐 준다고 했다.", "who irma")
		3: _add(out, "hollow", "시든 꽃밭 살리기", "이르마의 꽃밭 둘에 치유 마법을 나누어 주자. 배를 채우고 가는 게 좋겠다.", "who irma")
	match hollow.tea:
		1: _add(out, "tea", "베르타에게 안부 전하기", "이르마가 살아 있다는 것을 알려 주자.", "who berta")
		2: _add(out, "tea", "향초차 전해 주기", "베르타가 말린 향초차다. 숲의 이르마에게 가져다주자.", "who irma")
		3: _add(out, "tea", "베르타에게 답 전하기", "이르마가 찾아오겠다고 했다. 베르타가 기다릴 것이다.", "who berta")


func _add(out: Array, key: String, title: String, text: String, goal: String) -> void:
	if goal.begins_with("who ") and not Village.is_alive(goal.get_slice(" ", 1)):
		return
	out.append({key = key, title = title, from = "해 볼 만한 일", text = text, goal = goal, ready = false})


## 좋아하는 것을 내가 이미 알고, 지금 가방에 있는 사람
func _fond_one() -> String:
	for who: String in Bonds.liked:
		if Village.is_alive(who) and not Bonds.has_done(who, "gift"):
			for item: String in Bonds.liked[who]:
				if Bag.ITEMS.has(item) and Bag.count(item) > 0:
					return who
	return ""


# ---------------------------------------------------------------- 사람

func met() -> Array:
	return PersonHarm.PEOPLE.keys().filter(func(who: String) -> bool:
		var talk := Landmarks.talk_of(who, tree)
		return talk != null and talk.has_met())


static func title_of(who: String) -> String:
	return {"baker": "빵집 주인", "neighbor": "이웃", "innkeeper": "여관 주인"}.get(who, "") if not Resident.is_known(who) else (Resident.spec(who).title as String).trim_suffix(PersonHarm.PEOPLE[who].get_slice(" ", 0)).strip_edges()


## 정을 다섯 잎으로
static func leaves(points: float, friend := Bonds.FRIEND) -> int:
	return clampi(floori(points / friend * 3.0 + 0.001), 0, 3) + int(points >= friend * 1.8) + int(points >= friend * 3.0)


static func bond_words(points: float) -> String:
	return "나를 피한다" if points <= -6.0 else "나를 좋게 보지 않는다" if points < -0.9 else ["얼굴만 아는 사이", "인사하는 사이", "말이 통하는 사이", "친구", "가까운 친구", "둘도 없는 친구"][leaves(points)]


# ---------------------------------------------------------------- 배운 것

func knows(key: String) -> bool:
	return learned.has(key) or key == "sword" and Requests.joined or key == "build" and (_first("house") as House).is_mine()
