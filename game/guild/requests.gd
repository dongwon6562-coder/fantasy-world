extends Node
## 모험가 길드의 의뢰. 날마다 게시판의 종이가 바뀌고, 해낼수록 등급이 오른다.
## 한 번에 두 장까지 맡는다. 맡긴 사람이 죽거나 크게 다치면 그 의뢰는 거둔다.

signal changed

## kind: bring 재료를 가져다준다, hunt 짐승을 물리친다, parcel 꾸러미를 전한다, seek 잃어버린 것을 찾는다
## days: 맡은 날을 넣어 며칠 안에. pay: 품삯, fame: 등급에 쌓이는 이름값, rank: 이 등급부터
const ALL := {
	"berry": {kind = "bring", who = "klara", item = "berry", many = 5, days = 2, pay = 5, fame = 1, rank = 0, title = "산딸기 다섯 알", text = "로티의 생일입니다. 잼을 넣은 빵을 해 주기로 했는데 숲에 갈 짬이 없어요. 산딸기 다섯 알을 부탁합니다."},
	"bolete": {kind = "bring", who = "elsa", item = "bolete", many = 3, days = 3, pay = 6, fame = 1, rank = 0, title = "갈색 버섯 셋", text = "밭일하는 사람 넷이 먹을 스튜에 넣을 겁니다. 붉은 버섯은 안 됩니다. 정말 안 됩니다."},
	"trout": {kind = "bring", who = "fritz", item = "trout", many = 2, days = 3, pay = 8, fame = 2, rank = 0, title = "송어 두 마리", text = "젊을 때는 하루에 열 마리도 잡았네. 이제는 무릎이 말을 안 들어. 힐다에게는 내가 잡았다고 할 테니 그리 알게."},
	"thyme": {kind = "bring", who = "hilda", item = "thyme", many = 4, days = 2, pay = 5, fame = 1, rank = 0, title = "향초 네 줄기", text = "영감 기침이 길어지네요. 숲 가장자리에 나는 향초면 됩니다. 물 뚝뚝 떨어지는 건 말고요."},
	"venison": {kind = "bring", who = "gerda", item = "venison", many = 3, days = 4, pay = 14, fame = 3, rank = 0, title = "길드의 저녁상", text = "신참들이 순무만 먹고는 못 싸우겠다고 투덜댑니다. 숲의 사슴고기 세 덩이. 풀밭에서 사과 받아먹는 세 마리는 건드리지 말 것."},
	"parcel_forge": {kind = "parcel", who = "gunter", to = "hagen", days = 1, pay = 3, fame = 1, rank = 0, title = "대장간에 갈 꾸러미", text = "하겐이 부탁한 쇠 집게요. 무거우니 떨어뜨리지 마시오. 발등에는 더더욱."},
	"parcel_cloth": {kind = "parcel", who = "linet", to = "sophie", days = 1, pay = 3, fame = 1, rank = 0, title = "재봉사에게 갈 천", text = "소피가 기다리는 파란 천이에요. 비 맞히지 말아 주세요. 물이 빠져요."},
	"parcel_song": {kind = "parcel", who = "isolde", to = "luka", days = 1, pay = 4, fame = 1, rank = 0, title = "펴 보지 말 것", text = "루카에게 전해 주세요. 무엇인지 묻지 말고, 펴 보지도 말고, 웃지도 말고."},
	"seek_ring": {kind = "seek", who = "ida", days = 3, pay = 7, fame = 2, rank = 0, title = "개울가의 반지", text = "다리 옆 개울가에서 빨래하다가 반지를 빠뜨렸어요. 이쪽 물가의 돌 틈일 거예요. 남편은 아직 몰라요."},
	"seek_axe": {kind = "seek", who = "jan", days = 3, pay = 7, fame = 2, rank = 0, title = "숲에 두고 온 손도끼", text = "늑대 소리에 놀라 도끼를 두고 뛰었소. 숲길에서 개울이 보이기 전, 왼쪽이오. 어디 가서 말하지는 마시오."},
	"wolf": {kind = "hunt", who = "lothar", beast = "wolf", many = 1, days = 3, pay = 10, fame = 3, rank = 0, title = "밤의 늑대", text = "밤마다 들판에서 내려온다. 쫓아내기만 해도 된다. 혼자서 잡겠다고 나서지는 말 것."},
	"goblin_few": {kind = "hunt", who = "valter", beast = "goblin", many = 3, days = 3, pay = 14, fame = 4, rank = 1, title = "밭을 뒤지는 것들", text = "자고 일어나면 순무가 없소. 발자국이 애들 것만 한데, 발톱이 있소."},
	"goblin_camp": {kind = "hunt", who = "lothar", beast = "goblin", many = 6, days = 4, pay = 26, fame = 6, rank = 2, title = "숲속의 천막", text = "우르가쉬에서 쫓겨난 고블린들이 숲에 자리를 잡았다. 황제가 있을 때는 없던 일이다. 소굴이 되기 전에 몰아내야 한다. 여럿이 한꺼번에 덤비니 등을 보이지 말 것."},
	"rockback": {kind = "hunt", who = "berta", beast = "rockback", many = 1, days = 5, pay = 24, fame = 6, rank = 2, title = "눈 없는 것", text = "유적 아래에서 돌 구르는 소리가 난다더구나. 눈이 없으니 네가 조용하면 그것도 모른단다."},
	"warden": {kind = "hunt", who = "berta", beast = "warden", many = 1, days = 9, pay = 60, fame = 14, rank = 2, title = "돌문 아래", text = "유적의 돌문 뒤로 계단이 더 있다더구나. 거기 선 갑옷은 비어 있는데도 걷는단다. 지킬 사람이 다 떠난 줄도 모르고. 가려거든 기둥 많은 데서 싸우고, 가슴을 보거라."},
	"troll": {kind = "hunt", who = "konrad", beast = "troll", many = 1, days = 6, pay = 45, fame = 10, rank = 3, title = "산길을 막은 것", text = "수레를 버리고 나만 살아 왔소. 키가 집 처마만 했소. 돈은 있는 대로 드리리다."},
	"wyvern": {kind = "hunt", who = "valter", beast = "wyvern", many = 1, days = 9, pay = 90, fame = 18, rank = 2, title = "산꼭대기의 그림자", text = "산막에 염소를 올려 보내던 때가 있었네. 비룡이 온 뒤로는 염소도 사람도 안 올라가. 날 때는 칼이 안 닿으니, 내려올 때를 기다리게."},
	"gaunt": {kind = "hunt", who = "lothar", beast = "gaunt", many = 3, days = 6, pay = 36, fame = 8, rank = 2, title = "얼음 속의 울음", text = "산길 벼랑 곁의 얼음 굴에서 밤마다 찢어지는 소리가 난다. 눈은 없는데 귀가 밝다더군. 발소리를 죽이고, 하나씩 떼어 놓을 것."},
	"seek_silk": {kind = "seek", who = "linet", days = 6, pay = 20, fame = 5, rank = 1, title = "빼앗긴 푸른 비단", text = "도시에서 오던 비단 한 필을 산길에서 빼앗겼어요. 서쪽 숲에 통나무 울타리가 있대요. 싸우지 않아도 돼요. 뒤쪽 말뚝이 부러진 데로 몰래 들어가면 어떨까요?"},
	"bandit_den": {kind = "hunt", who = "lothar", beast = "bandit", many = 8, days = 8, pay = 80, fame = 16, rank = 2, title = "서쪽 숲의 산적", text = "산길에서 수레 셋이 털렸다. 여덟 명이고, 두목은 황제의 군대에 있던 자다. 섬길 사람을 잃고 칼만 남은 거지. 망루의 궁수를 조심할 것. 손을 드는 자는 베지 않아도 된다."},
	"tusker": {kind = "hunt", who = "jan", beast = "tusker", many = 1, days = 10, pay = 120, fame = 20, rank = 2, title = "걸어 다니는 언덕", text = "숲에서 내 허벅지만 한 나무가 뿌리째 누웠소. 도끼 자국이 없소. 등에 이끼가 앉은 멧돼지인데, 처음에는 언덕인 줄 알았소. 할아버지가 말하던 이끼엄니가 분명하오. 발자국을 따라가되, 다리를 먼저 노리시오."},
	"wild_farm": {kind = "hunt", who = "valter", beast = "wild_farm", many = 6, days = 8, pay = 64, fame = 12, rank = 2, title = "불탄 농가의 연기", text = "동쪽 고개 너머에 사촌네 농가가 있었소. 다들 도망쳐 나왔는데, 거기서 다시 연기가 오른다오. 고블린 다섯에 돌트롤까지 한 놈. 숲의 것들보다 잘 먹고 큰 놈들이오."},
	"wild_watch": {kind = "hunt", who = "lothar", beast = "wild_watch", many = 5, days = 8, pay = 76, fame = 14, rank = 2, title = "망루에 켜진 불", text = "벌판 끝의 무너진 망루에 밤마다 불이 켜진다. 공작의 군대를 버리고 달아난 자들이다. 산적보다 손이 맵다. 활잡이부터 잡을 것."},
	"wild_battle": {kind = "hunt", who = "fritz", beast = "wild_battle", many = 4, days = 8, pay = 84, fame = 16, rank = 2, title = "잠들지 못한 이들", text = "황제가 오기 전, 일곱 나라가 해마다 싸우던 벌판일세. 밤이면 갑옷이 걸어 다닌다네. 내 할아버지의 형님도 거기서 돌아오지 못했어. 이제 그만 쉬게 해 주게. 낮에 가면 녹슨 칼뿐일세."},
	"wild_grove": {kind = "hunt", who = "berta", beast = "wild_grove", many = 2, days = 9, pay = 96, fame = 18, rank = 3, title = "깊은 숲의 두 그림자", text = "동쪽의 깊은 숲에 천 년 묵은 나무가 있단다. 약이 되는 이끼가 거기만 나는데, 돌트롤 둘이 나무를 차지했구나. 하나씩 떼어 놓지 못하면 가지 말거라."},
	"wild_cave": {kind = "hunt", who = "gerda", beast = "wild_cave", many = 1, days = 12, pay = 170, fame = 26, rank = 3, title = "굴의 주인", text = "깊은 숲 끝의 바위굴. 길드가 세 번 사람을 보냈고, 두 번은 아무도 돌아오지 않았습니다. 돌트롤인데 보통 놈의 세 배는 버팁니다. 내리찍은 다음에만 다가가세요. 은패가 아니면 이 종이를 떼지 마십시오."},
	"wild_orchard": {kind = "hunt", who = "valter", beast = "wild_orchard", many = 5, days = 8, pay = 58, fame = 11, rank = 1, title = "과수원의 도둑", text = "성문을 나가 왕의 길로 한참 가면 밀밭 마을이 있소. 그 북쪽 과수원에 고블린 다섯이 눌러앉았다오. 사과만 먹으면 말을 안 하겠는데, 가지까지 꺾어 불을 땐다는구려."},
	"wild_road": {kind = "hunt", who = "lothar", beast = "wild_road", many = 6, days = 9, pay = 105, fame = 18, rank = 2, title = "다리 건너의 통행세", text = "아우렌 다리를 건너면 북쪽 풀밭에 여섯 놈이 숨어 있다. 지나는 수레마다 통행세를 걷는다더군. 왕의 이름을 대면서. 활잡이가 둘이니 트인 데서 서 있지 말 것."},
	"wild_abbey": {kind = "hunt", who = "berta", beast = "wild_abbey", many = 5, days = 9, pay = 118, fame = 20, rank = 3, title = "수도원의 밤 기도", text = "강 건너 허물어진 수도원에서 밤마다 발소리가 난단다. 수도원을 지키던 이들의 갑옷이야. 지킬 사람이 없는데도 자리를 못 떠나는구나. 밤에만 걷고, 좁은 문에서는 하나씩 온단다."},
	"toad": {kind = "hunt", who = "gerda", beast = "toad", many = 1, days = 12, pay = 170, fame = 28, rank = 3, title = "움직이는 갈대섬", text = "안개 늪에 간 갈대꾼 셋이 돌아오지 않았습니다. 살아 온 하나는 갈대섬이 눈을 떴다고만 합니다. 물이 깊은 웅덩이 곁을 조심하세요. 혀에 감기면 끌려가기 전에 베어야 합니다."},
	"wild_quarry": {kind = "hunt", who = "gerda", beast = "wild_quarry", many = 3, days = 10, pay = 150, fame = 24, rank = 3, title = "채석장의 새 주인", text = "성벽의 돌을 떠내던 채석장입니다. 돌트롤 셋이 들어앉은 뒤로 석공이 하나도 안 갑니다. 셋을 한꺼번에 깨우면 길드도 도울 수 없습니다. 멀리서 하나씩 불러내세요."},
	"wild_lookout": {kind = "hunt", who = "lothar", beast = "wild_lookout", many = 7, days = 11, pay = 128, fame = 21, rank = 2, title = "고갯길의 망대", text = "호숫가 마을에서 남쪽으로, 벨마레로 넘어가는 고개를 산적 일곱이 잡고 있다. 높은 망대에서 길을 다 내려다보니 낮에는 숨을 데가 없다. 활잡이 둘을 먼저 떼어 놓을 것."},
	"wild_grotto": {kind = "hunt", who = "berta", beast = "wild_grotto", many = 6, days = 10, pay = 104, fame = 18, rank = 2, title = "물에 잠긴 굴", text = "거울 호수 서쪽 골짜기에 물에 잠긴 굴이 있단다. 고블린들이 들어앉아서 호숫가 사람들의 물고기를 다 훔쳐 가는구나. 굴 안의 섬에는 돌트롤도 하나 있단다. 물속에서는 발이 느려지니 조심하거라."},
	"wild_tomb": {kind = "hunt", who = "gerda", beast = "wild_tomb", many = 6, days = 12, pay = 155, fame = 25, rank = 3, title = "잠들지 못한 문지기", text = "포도 언덕 동쪽 숲의 옛 무덤에서 밤마다 쇳소리가 납니다. 왕을 지키던 갑옷 여섯이 아직 서 있습니다. 통로가 좁으니 그 안에서 싸우면 하나씩 상대할 수 있습니다. 둥근 방에서는 둘러싸입니다."},
	"wild_riverfort": {kind = "hunt", who = "berta", beast = "wild_riverfort", many = 7, days = 14, pay = 178, fame = 27, rank = 3, title = "강 속의 요새", text = "나루 읍에서 강을 따라 남쪽으로 내려가면 물 한가운데에 요새가 있단다. 삼백 년 전에 물길을 지키던 이들이 아직 밤마다 성문을 여닫는구나. 갑옷 일곱이야. 다리가 좁으니 거기서 하나씩 불러내거라."},
	"wild_ogre": {kind = "hunt", who = "gerda", beast = "wild_ogre", many = 2, days = 14, pay = 240, fame = 34, rank = 3, title = "채석장의 밥상", text = "옛 전쟁의 들 동남쪽 채석장에 오우거 둘이 삽니다. 싸움터의 방패를 배에 두르고 있어 배를 치면 칼만 상합니다. 다리를 치면 무릎을 꿇습니다. 그때 머리가 손에 닿습니다. 멀리 서 있으면 바위가 날아옵니다."},
	"wild_engine": {kind = "hunt", who = "lothar", beast = "wild_engine", many = 5, days = 12, pay = 190, fame = 28, rank = 3, title = "투석기를 지키는 이들", text = "대성채 서쪽, 부서진 투석기 둘레에 묻힌 병사 다섯이 밤마다 선다. 나팔 부는 놈부터 눕혀라. 그놈이 살아 있으면 눕힌 놈이 다시 일어난다."},
	"wild_wreck": {kind = "hunt", who = "lothar", beast = "wild_wreck", many = 7, days = 12, pay = 150, fame = 24, rank = 2, title = "하얀 절벽의 밀수꾼", text = "나루 읍 남쪽, 절벽이 끝나는 물가에 밀수꾼 일곱이 모여 있다. 부서진 배 둘레에 짐을 숨기고 밤에만 옮긴다. 물세를 안 낸 술과 칼이다. 활잡이 둘이 양쪽 끝을 본다."},
	"wild_silver": {kind = "hunt", who = "hagen", beast = "wild_silver", many = 7, days = 12, pay = 165, fame = 26, rank = 3, title = "꺼진 은광의 등불", text = "북쪽 광산 마을에서 쇠를 받아 쓴다. 그 건너 은광에 고블린이 들어앉아 등기름을 훔쳐 간다더군. 맨 안쪽에는 돌트롤도 있다. 갱도가 좁으니 하나씩 상대할 것."},
	"wild_fort": {kind = "hunt", who = "lothar", beast = "wild_fort", many = 8, days = 12, pay = 190, fame = 30, rank = 3, title = "산마루의 깃발", text = "카르둔을 막으려고 쌓은 산성에 산적 여덟이 들어앉았다. 북쪽에서 오는 쇠 수레를 세 번 털었다. 두목은 큰 칼을 쓴다. 정문으로만 들어가라는 법은 없다. 무너진 벽을 찾아라."},
	"wild_den": {kind = "hunt", who = "gerda", beast = "wild_den", many = 6, days = 10, pay = 140, fame = 24, rank = 2, title = "늑대 골짜기", text = "구름 목장의 산양이 이번 달에만 일곱 마리 사라졌습니다. 바위 셋이 기댄 굴에 산늑대 여섯. 한 마리가 눈을 끄는 사이에 옆에서 뭅니다. 우두머리를 먼저 쓰러뜨리면 나머지는 흩어집니다."},
	"wild_web": {kind = "hunt", who = "gerda", beast = "wild_web", many = 6, days = 10, pay = 92, fame = 16, rank = 1, title = "거미 골짜기의 줄", text = "고목 숲 북쪽, 바위 사이마다 돛만 한 거미줄이 걸렸습니다. 여섯 마리입니다. 땅만 보고 걷지 마세요. 줄에 매달려 기다립니다. 몸을 낮추면 곧 뛰니 옆으로 비키세요."},
	"wild_bear": {kind = "hunt", who = "jan", beast = "wild_bear", many = 1, days = 10, pay = 96, fame = 17, rank = 2, title = "벌목꾼의 도시락", text = "고목 숲 서쪽 굴에 검은 곰이 사는데, 벌목장까지 내려와 도시락을 털어 간다오. 사람만 한 게 아니라 문짝만 하오. 일어서서 으르렁거리면 겁을 주는 거요. 그때 물러나면 살려 줍디다. 잡을 거면 큰 나무 앞에 서시오."},
	"wild_rot": {kind = "hunt", who = "berta", beast = "wild_rot", many = 5, days = 12, pay = 160, fame = 25, rank = 3, title = "걸어 다니는 그루터기", text = "고목 숲 남쪽에 검게 썩은 데가 있단다. 거기 그루터기 다섯은 밤마다 자리가 바뀌어. 가까이 가면 일어나 팔을 휘두른다는구나. 팔이 땅에 박혔을 때를 노리렴. 마른나무는 불을 무서워하지."},
	"wild_mother": {kind = "hunt", who = "gerda", beast = "wild_mother", many = 1, days = 14, pay = 260, fame = 36, rank = 3, title = "나무 꼭대기의 어미", text = "고목 숲 한가운데의 어미 나무는 속이 비었습니다. 나선 길 끝의 방에 마차만 한 거미가 삽니다. 천장으로 올라가면 바닥의 그림자를 보세요. 떨어진 뒤에는 뒤로 돌아가 배를 치세요. 혼자 올라간 사람은 아무도 내려오지 않았습니다."},
	"bladebird": {kind = "hunt", who = "gerda", beast = "bladebird", many = 6, days = 12, pay = 118, fame = 19, rank = 2, title = "풀숲의 칼날", text = "바람 언덕의 목동들이 다리를 베여 옵니다. 날개깃이 쇠처럼 굳은 새입니다. 여섯 마리만 줄여 주세요. 깃 부딪치는 소리가 나면 먼저 겁을 주는 겁니다. 고개를 숙이면 그때부터는 겁이 아니라 칼입니다."},
	"wild_griffin": {kind = "hunt", who = "lothar", beast = "wild_griffin", many = 1, days = 14, pay = 210, fame = 31, rank = 3, title = "둥지의 주인", text = "바람 언덕의 그리핀이 이번 달에만 양 열한 마리를 채 갔네. 둥지는 벼랑 꼭대기야. 날개를 접거든 방패를 들게. 쳐 내면 땅에 구르지. 둥지 밖까지 쫓아오지는 않으니, 안 되겠거든 내려오게. 부끄러운 일이 아니야."},
	"dragonfly": {kind = "hunt", who = "gerda", beast = "dragonfly", many = 4, days = 12, pay = 92, fame = 15, rank = 2, title = "못 위의 날갯소리", text = "안개 갈대밭의 갈대꾼들이 동쪽 못에 배를 못 띄운답니다. 잠자리 때문이라고 합니다. 저도 잠자리가 무서우냐고 물었는데, 개만 하답니다. 네 마리만 줄여 주세요. 날아드는 순간을 맞받아치면 물에 떨어진다고 합니다."},
	"mudman": {kind = "hunt", who = "lothar", beast = "mudman", many = 3, days = 14, pay = 222, fame = 31, rank = 3, title = "들어간 발자국", text = "갈대밭 한가운데에 발자국이 들어가기만 하고 나오지 않는 진흙밭이 있네. 진흙이 일어나 걷는다더군. 셋만 도로 눕혀 주게. 칼은 그냥 지나가니 불을 꼭 챙기게. 구우면 벽돌이 된다네. 벽돌은 깰 수 있지."},
	"hydra": {kind = "hunt", who = "gerda", beast = "hydra", many = 1, days = 20, pay = 430, fame = 51, rank = 3, title = "머리가 셋", text = "안개 갈대밭 남쪽 웅덩이에 머리 셋 달린 물뱀이 있답니다. 머리 하나를 눕히면 남은 둘이 시간을 벌고, 그사이에 누운 머리가 다시 깬다고 합니다. 불로 마무리하면 깨지 못한답니다. 돌아온 분이 한 분뿐이라 더는 모릅니다."},
	"scarecrow": {kind = "hunt", who = "gerda", beast = "scarecrow", many = 4, days = 12, pay = 104, fame = 17, rank = 2, title = "허수아비가 너무 많다", text = "서쪽 영주의 땅 호박밭에서 온 의뢰입니다. 밤에 허수아비가 걸어 다닌답니다. 웃지 마세요. 저도 처음에는 웃었습니다. 보고 있으면 움직이지 않는다니 눈을 떼지 마시고, 불을 챙기세요. 호박은 태우지 말아 주세요."},
	"cockatrice": {kind = "hunt", who = "lothar", beast = "cockatrice", many = 2, days = 14, pay = 178, fame = 26, rank = 2, title = "깎지 않은 석상", text = "들장미 골짜기에 석상이 하나 늘었네. 지난주에 꽃을 꺾으러 간 젊은이와 꼭 닮았더군. 두 마리만 잡아 주게. 눈이 타오르거든 절대로 마주 보지 말고 방패를 들게. 궁금해도 보지 말라는 말일세."},
	"stoneknight": {kind = "hunt", who = "gerda", beast = "stoneknight", many = 2, days = 14, pay = 236, fame = 33, rank = 3, title = "셀 때마다 다른 수", text = "영주의 서기가 뜰의 석상을 세러 갔다가 스무 번을 셌답니다. 스무 번 다 달랐고요. 둘만 부수면 나머지는 얌전해질 거라고 합니다. 칼날이 상하니 숫돌을 챙기시고, 돌칼이 바닥에 박힐 때를 기다리세요."},
	"blackrider": {kind = "hunt", who = "gerda", beast = "blackrider", many = 1, days = 20, pay = 440, fame = 52, rank = 3, title = "꺼지지 않는 불", text = "산꼭대기 옛 성에서 밤마다 말발굽 소리가 난답니다. 성에는 백 년째 아무도 살지 않습니다. 영주께서 직접 도장을 찍은 종이입니다. 지하의 방을 지나 마당으로 올라가야 하고, 말을 벽으로 끌어들이라고 적혀 있네요. 누가 적었는지는 안 적혀 있습니다."},
	"drowned": {kind = "hunt", who = "gerda", beast = "drowned", many = 5, days = 12, pay = 112, fame = 18, rank = 2, title = "젖은 발자국", text = "다리 도시에서 온 의뢰입니다. 밤마다 강가에서 젖은 발자국이 올라온답니다. 아침이면 발자국이 도로 물로 들어가 있고요. 다섯만 다시 눕혀 주세요. 빛을 싫어하니 등불이나 빛 마법을 챙기세요. 불은 잘 붙지 않습니다."},
	"croc": {kind = "hunt", who = "lothar", beast = "croc", many = 2, days = 12, pay = 150, fame = 23, rank = 2, title = "통나무가 아니었다", text = "거북 여울에서 뗏목꾼이 통나무를 밟았는데 통나무가 물었다더군. 웃을 일이 아니야. 두 마리만 잡아 주게. 물속에서 싸울 생각은 말고, 뭍으로 불러내게. 물면 구른다는 것만 기억하면 되네."},
	"rockcrab": {kind = "hunt", who = "gerda", beast = "rockcrab", many = 1, days = 14, pay = 196, fame = 28, rank = 3, title = "걸어 다니는 바위", text = "측량사가 강가의 바위를 지도에 그렸는데, 이튿날 바위가 없어졌답니다. 그다음 날에는 측량사의 말이 없어졌고요. 앞에서 치면 칼만 상합니다. 집게가 땅에 박힐 때를 기다리세요."},
	"riverserpent": {kind = "hunt", who = "gerda", beast = "riverserpent", many = 1, days = 20, pay = 450, fame = 54, rank = 3, title = "소용돌이의 주인", text = "소용돌이 못에서 올해만 배 네 척이 사라졌습니다. 다리 도시의 상인들이 돈을 모았습니다. 못에는 나루에 묶인 배로 들어가야 하고, 안에는 설 만한 바위가 몇 있습니다. 활을 꼭 가져가세요. 헤엄을 칠 줄 아는지도 생각해 보시고요."},
	"hillgiant": {kind = "hunt", who = "gerda", beast = "hillgiant", many = 1, days = 16, pay = 290, fame = 38, rank = 3, title = "걸어 다니는 언덕", text = "바람 언덕의 풍차가 찢긴 것은 바람 때문이 아닙니다. 사람 네 길이 되는 거인이 둘 있습니다. 통나무를 피해 발밑으로 들어가 다리를 치세요. 무릎이 꺾이면 머리가 내려옵니다. 평평한 데서 싸우고, 혼자라면 한 번 더 생각하세요."},
	"barrowgiant": {kind = "hunt", who = "gerda", beast = "barrowgiant", many = 1, days = 20, pay = 420, fame = 50, rank = 3, title = "무덤에서 들리는 숨소리", text = "바람 언덕의 거인 무덤에서 밤마다 숨소리가 난답니다. 죽은 거인이 숨을 쉴 리 없지요. 그래서 이 의뢰를 씁니다. 안에는 푸른 불이 켜져 있고 널 위에 뼈가 누워 있습니다. 눕혀 주세요. 이번에는 아주요. 길드에서 가장 비싼 종이입니다."},
	"creeper": {kind = "hunt", who = "konrad", beast = "creeper", many = 1, days = 9, pay = 110, fame = 20, rank = 2, title = "호수 밑의 그림자", text = "얼음 굴 끝에 언 호수가 있소. 같이 들어간 셋 중에 나만 나왔소. 얼음 밑에 사는 것이오. 불을 넉넉히 챙기고, 발밑이 빛나거든 뛰시오."},
}
const RANKS := [["나무패", 0], ["구리패", 6], ["쇠패", 20], ["은패", 45]]       ## 이름, 그때까지 쌓인 이름값
const EDGES := [1.0, 1.15, 1.35, 1.6]     ## 등급마다 칼이 베는 힘. 길드가 칼을 갈아 준다
const ON_BOARD := 4
const MOST := 2

var joined := false              ## 길드에 이름을 올렸다
## 칼과 방패를 가졌다
var armed: bool:
	get:
		return joined
var fame := 0
var done := {}                   ## 의뢰: 해낸 횟수
var taken := {}                  ## 맡은 의뢰: {since 맡은 날, got 해낸 만큼, ready 받으러 갈 수 있다}
var _owed := {}                  # 의뢰를 해 준 사람 가운데 아직 고맙다고 하지 않은 사람
var _tried := {}                 # 의뢰: 마지막으로 끝난 날. 며칠은 다시 붙지 않는다


func _ready() -> void:
	Memory.keep(self, "requests")
	Bag.changed.connect(_count_bag)


func remember() -> Dictionary:
	return {joined = joined, fame = fame, done = done.duplicate(), taken = taken.duplicate(true), tried = _tried.duplicate(), owed = _owed.duplicate()}


func recall(kept: Dictionary) -> void:
	joined = kept.get("joined", false)
	fame = int(kept.get("fame", 0))
	done = kept.get("done", {}).duplicate()
	_tried = kept.get("tried", {}).duplicate()
	_owed = kept.get("owed", {}).duplicate()
	taken = {}
	for name: String in kept.get("taken", {}):
		if ALL.has(name):
			var one: Dictionary = kept.taken[name]
			taken[name] = {since = int(one.since), got = int(one.got), ready = one.ready}
	changed.emit()


func rank() -> int:
	return RANKS.filter(func(step: Array) -> bool: return fame >= step[1]).size() - 1


func rank_name() -> String:
	return RANKS[rank()][0]


func edge() -> float:
	return EDGES[rank()]


## 다음 등급까지 남은 이름값. 가장 높으면 0
func to_next() -> int:
	return RANKS[rank() + 1][1] - fame if rank() + 1 < RANKS.size() else 0


## 오늘 게시판에 붙은 의뢰. 같은 날에는 늘 같다
func board() -> Array:
	var able := ALL.keys().filter(func(name: String) -> bool:
		return not taken.has(name) and ALL[name].rank <= rank() and _is_well(ALL[name].who) and _can_be(name) and Day.count - int(_tried.get(name, -99)) > 3)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("board %d" % Day.count)
	var order := {}
	for name: String in ALL:           # 붙을 수 없는 것까지 모두 굴려야, 하나를 떼어도 나머지가 그대로다
		order[name] = dice.randf() - 0.12 * ALL[name].rank
	able.sort_custom(func(a: String, b: String) -> bool: return order[a] < order[b])
	return able.slice(0, ON_BOARD - taken.size())


## 돌지기는 하나뿐이고, 푸른 돌이 있어야 만나러 갈 수 있다. 비룡은 살아 있을 때만 잡아 달라고 한다
func _can_be(name: String) -> bool:
	if name == "wyvern":
		return is_instance_valid(Wyvern.here) and Wyvern.here.slain < 0
	if name == "wild_orchard" and Settlers.orchard >= 0:
		return false
	if name in ["wild_web", "wild_bear", "wild_rot", "wild_mother"]:
		return is_instance_valid(WoodFoes.here) and WoodFoes.here.is_back(name.trim_prefix("wild_"))
	if name in ["drowned", "croc", "rockcrab", "riverserpent"]:
		return is_instance_valid(RiverFoes.river) and {"drowned": ["bank", "bank2", "ship"], "croc": ["croc", "croc2", "croc3"], "rockcrab": ["crab", "crab2", "crab3"], "riverserpent": ["serpent"]}[name].any(func(band: String) -> bool: return RiverFoes.river.is_back(band))
	if name in ["dragonfly", "mudman", "hydra"]:
		return is_instance_valid(FenFoes.fen) and {"dragonfly": ["fly", "fly2"], "mudman": ["mud"], "hydra": ["snake"]}[name].any(func(band: String) -> bool: return FenFoes.fen.is_back(band))
	if name in ["scarecrow", "cockatrice", "stoneknight", "blackrider"]:
		return is_instance_valid(LordFoes.lord) and {"scarecrow": ["field"], "cockatrice": ["rose"], "stoneknight": ["knights"], "blackrider": ["rider"]}[name].any(func(band: String) -> bool: return LordFoes.lord.is_back(band))
	if name in ["bladebird", "wild_griffin", "hillgiant", "barrowgiant"]:
		return is_instance_valid(WindFoes.wind) and {"bladebird": ["blade", "blade2", "blade3"], "wild_griffin": ["griffin"], "hillgiant": ["hill", "hill2"], "barrowgiant": ["barrow"]}[name].any(func(band: String) -> bool: return WindFoes.wind.is_back(band))
	if name == "toad":
		return is_instance_valid(Toad.here) and Toad.here.is_back()
	if name == "tusker":
		return is_instance_valid(Tusker.here) and Tusker.here.is_back()
	if name == "creeper":
		return not is_instance_valid(IceCave.here) or IceCave.here.life.beaten < 0
	if ALL[name].kind == "bring" and Gather.YIELD.has(ALL[name].item):        # 제철이 아닌 것은 구해 오라고 하지 않는다
		return Gather.YIELD[ALL[name].item][Season.now()] >= 0.5 and Gather.YIELD[ALL[name].item][Season.on(Day.count + ALL[name].days)] >= 0.5
	return name != "warden" or Magic.stone and is_instance_valid(Deep.here) and not Deep.here.fallen


## 이름을 올리고 칼과 방패를 받는다
func join() -> void:
	joined = true
	_tell("칼과 방패를 받았다. 이제 나무패를 단 모험가다.")
	changed.emit()


func tell_rank() -> void:
	_tell("%s를 받았다. 칼이 전보다 잘 든다." % rank_name())


## 길드에 알리기만 하면 되는 의뢰
func ready_ones() -> Array:
	return taken.keys().filter(func(name: String) -> bool: return taken[name].ready)


## "3 가운데 1 · 이틀 남음"처럼 읽는 형편
func progress(name: String) -> String:
	if taken[name].ready:
		return "해냈다. 길드에 알리자"
	var many: int = ALL[name].get("many", 1)
	var days := left(name)
	return ("%d 가운데 %d · " % [many, taken[name].got] if many > 1 else "") + ("오늘까지" if days <= 1 else "%d일 남음" % days)


## 이 사람에게 전할 꾸러미가 있는가
func has_parcel_for(who: String) -> bool:
	return taken.keys().any(func(name: String) -> bool: return ALL[name].get("to", "") == who and not taken[name].ready)


## 이 사람이 고맙다고 할 일이 있으면 참. 한 번만 말한다
func is_owed_thanks(who: String) -> bool:
	return _owed.erase(who)


func can_take() -> bool:
	return joined and taken.size() < MOST


func take(name: String) -> void:
	if not can_take() or taken.has(name):
		return
	taken[name] = {since = Day.count, got = 0, ready = false}
	_count_bag()
	changed.emit()


func give_up(name: String) -> void:
	_close(name)


func left(name: String) -> int:
	return taken[name].since + ALL[name].days - Day.count


## 짐승을 물리쳤을 때, 물건을 찾거나 전했을 때 부른다
func count_deed(kind: String, what: String) -> void:
	if kind == "hunt":
		Deeds.hunted(what)
	if kind == "hunt" and not what.begins_with("wild_"):       # 벌판의 무리는 자리의 이름으로도 한 번 더 센다
		Gear.feast()
	for name: String in taken:
		var one: Dictionary = ALL[name]
		if one.kind != kind or taken[name].ready or what != {"hunt": one.get("beast", ""), "parcel": one.get("to", ""), "seek": name}.get(kind, ""):
			continue
		taken[name].got += 1
		if taken[name].got >= one.get("many", 1):
			taken[name].ready = true
			_tell("의뢰를 해냈다: %s. 길드에 알리자." % one.title)
		changed.emit()


## 가져갈 재료가 가방에 다 찼는지 센다. 다시 줄면 되돌린다
func _count_bag() -> void:
	for name: String in taken:
		var one: Dictionary = ALL[name]
		if one.kind != "bring":
			continue
		var was: bool = taken[name].ready
		taken[name].got = mini(Bag.count(one.item), one.many)
		taken[name].ready = taken[name].got >= one.many
		if taken[name].ready and not was:
			_tell("%s 모두 모았다. 길드에 가져가자." % Bag.with_object(one.item))
	changed.emit()


## 길드에 알리고 품삯을 받는다. 등급이 올랐으면 참
func report(name: String) -> bool:
	if not taken.get(name, {}).get("ready", false):
		return false
	var one: Dictionary = ALL[name]
	var before := rank()
	_close(name)                  # 재료를 꺼내기 전에 지워야 다시 세지 않는다
	if one.kind == "bring":
		for i in int(one.many):
			Bag.take(one.item)
	done[name] = int(done.get(name, 0)) + 1
	fame += one.fame
	Purse.gain(one.pay + Flags.bounty())
	var all := 0
	for each: String in done:
		all += done[each]
	if all >= 10:
		Deeds.add("work10")
	if all >= 25:
		Deeds.add("work25")
	Bonds.add(one.who, "work")
	_owed[one.who] = true
	changed.emit()
	return rank() > before


func _close(name: String) -> void:
	taken.erase(name)
	_tried[name] = Day.count
	changed.emit()


func _process(_delta: float) -> void:
	for name: String in taken.keys():
		if not _is_well(ALL[name].who):
			_close(name)
			_tell("의뢰를 맡긴 사람에게 일이 생겼다. 의뢰가 거두어졌다.")
		elif left(name) < 0 and not taken[name].ready:
			_close(name)
			fame = maxi(fame - 1, RANKS[rank()][1])       # 이름값은 깎여도 등급은 그대로다
			_tell("기한을 넘겼다: %s." % ALL[name].title)


func _is_well(who: String) -> bool:
	return Village.is_alive(who)


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)
