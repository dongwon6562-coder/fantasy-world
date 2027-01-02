class_name Landmarks
extends RefCounted
## 지도에 적힌 곳과, 길을 물을 수 있는 모든 것의 자리.
## 목적지는 글 하나로 적는다: "place forge" 곳, "who jan" 사람, "beast dog" 동물, "grow berry" 가장 가까이 난 것, "site camp" 몬스터의 자리, "herd" 사슴의 발자국.

const NOWHERE := Vector3.INF
## 이름, 자리, 한마디, 지도에 보이기 시작하는 크기(작을수록 멀리서도 보인다)
const PLACES := {
	"bakery": ["빵집", Vector3(-1.15, 0, -9.5), "오토의 빵집. 아침마다 빵 굽는 냄새가 난다.", 0.0],
	"inn": ["여관", Vector3(-1.95, -1.2, -32.9), "브루노의 여관. 2층에 내 방이 있고, 저녁이면 사람들이 모인다.", 0.0],
	"gate": ["아벤탈 문", Vector3(-4.3, -1.9, -39.0), "여기부터 마을 밖이다. 밤에는 늑대가 내려온다.", 0.22],
	"well": ["우물", Vector3(2.7, 0, 19.6), "광장 한가운데. 동전을 던지는 사람도 있다.", 0.22],
	"guild": ["모험가 길드", Vector3(3.6, 0, 30.6), "게시판에 의뢰가 붙는다. 날마다 바뀐다.", 0.0],
	"greens": ["채소 가게", Vector3(-5.0, 0, 21.3), "헬가의 가판대. 양파, 당근, 순무.", 0.24],
	"fruit": ["과일 가판대", Vector3(4.9, 0, 12.6), "사과를 쌓아 둔 가판대.", 0.30],
	"cloth": ["천 가게", Vector3(5.7, 0, 17.4), "리네트의 가판대. 깔개와 담요도 판다.", 0.24],
	"pots": ["그릇 가게", Vector3(5.3, 0, 24.4), "군터의 가판대. 그릇과 등잔, 옛날 물건도 사 준다.", 0.24],
	"tower": ["종탑", Vector3(-4.3, 0, 27.8), "경비병 로타르가 있는 곳. 나쁜 짓을 하면 여기 갇힌다.", 0.24],
	"herbs": ["약초 할머니 집", Vector3(-10.0, 0, 16.8), "베르타 할머니의 집. 말린 풀 냄새가 난다.", 0.30],
	"old": ["노부부의 집", Vector3(22.9, 0, 20.4), "프리츠 할아버지와 힐다 할머니가 산다.", 0.30],
	"wood": ["목수의 집", Vector3(25.6, 0, 24.4), "얀, 클라라, 로티가 산다.", 0.30],
	"forge": ["대장간", Vector3(42.4, 0, 22.6), "하겐의 대장간. 낮에는 망치 소리가 멀리까지 들린다.", 0.0],
	"smiths": ["대장장이의 집", Vector3(34.8, 0, 21.9), "하겐과 이다, 니코와 미나가 산다.", 0.36],
	"wash": ["빨래터", Vector3(35.3, 0, 28.3), "그레타가 있는 곳. 소문도 여기서 돈다.", 0.24],
	"tailor": ["재봉사의 집", Vector3(44.7, 0, 28.6), "소피와 루카 남매가 산다.", 0.34],
	"farm": ["농가", Vector3(50.6, 0, 23.2), "발터네 집. 뒷마당에 닭이 있다.", 0.0],
	"field": ["배추밭", Vector3(55.6, 0, 33.6), "발터네 밭. 해가 나면 다들 여기서 일한다.", 0.22],
	"pasture": ["풀밭", Vector3(57.4, 0, 14.6), "말 하누스가 풀을 뜯는다.", 0.26],
	"plot": ["빈터", Vector3(13.2, -2.9, -61.6), "볕이 잘 드는 빈터. 집 한 채 지을 만하다.", 0.0],
	"meadow": ["숲속 풀밭", Vector3(-8.0, -3.4, -79.0), "사슴이 풀을 뜯는 곳. 뛰면 달아난다.", 0.22],
	"pool": ["낚시터", Vector3(-17.6, -4.9, -96.2), "물이 깊고 느리다. 송어가 산다.", 0.0],
	"bridge": ["나무다리", Vector3(12.6, -4.8, -95.0), "개울을 건너는 다리.", 0.22],
	"ruin": ["옛 유적", Vector3(-25.6, -3.0, -120.6), "숲 너머의 무너진 돌집. 아래로 내려가는 계단이 있다.", 0.0],
	"citygate": ["아우렌부르크", Vector3(-11.2, -4.3, -158.0), "아우렌펠트의 수도. 숲 북쪽 끝에서 돌다리를 건넌다.", 0.0],
	"market": ["큰 시장", Vector3(-13.5, -1.0, -215.6), "과일, 천, 그릇, 놋그릇. 숲에서 난 것도 값을 잘 쳐준다.", 0.0],
	"cityinn": ["도시 주점", Vector3(-31.7, -1.0, -237.0), "로자의 주점. 맥주와 따뜻한 저녁이 있고, 위층에서 묵을 수 있다.", 0.22],
	"apothecary": ["약방", Vector3(8.0, -1.0, -222.9), "암브로스의 약방. 상처를 고쳐 주고, 숲에서 딴 것을 산다.", 0.22],
	"candles": ["초 가게", Vector3(-13.1, -1.3, -204.2), "밀라의 가게. 초와 등불을 판다.", 0.22],
	"castle": ["성 앞마당", Vector3(-17.0, 2.8, -247.0), "어린 왕의 성. 해가 지기 전에 성문을 두드리면 들여보내 준다. 계단에 서면 도시가 내려다보인다.", 0.22],
	"hollow": ["안개 낀 숲", Vector3(9.6, -5.8, -108.4), "안개가 걷히지 않는 숲. 나무마다 소용돌이가 새겨져 있다.", 0.0],
	"camp": ["고블린의 천막", Vector3(-12.6, -3.6, -121.8), "여럿이 모여 산다. 조심해서 다가가자.", 0.0],
	"den": ["산적 소굴", Vector3(-27.0, -4.0, -77.3), "뾰족한 통나무로 둘러싼 자리. 망루에서 누가 내려다본다. 뒤쪽에 말뚝이 부러진 틈이 있다.", 0.0],
	"foot": ["산기슭", Vector3(-60.0, 0.2, -54.0), "바람 부는 산으로 오르는 길이 여기서 시작된다.", 0.0],
	"hut": ["목동의 산막", Vector3(-150.6, 51.0, -56.0), "비어 있는 산막. 짚 침대와 화덕이 있어 쉬어 갈 수 있다.", 0.0],
	"icecave": ["얼음 동굴", Vector3(-205.0, 76.0, -116.0), "폭포가 통째로 언 굴. 안은 한여름에도 겨울이다. 눈 없는 짐승이 산다.", 0.0],
	"rope": ["흔들다리", Vector3(-171.0, 66.0, -80.0), "골짜기 위에 걸린 줄다리. 큰 바람이 불면 멈춰 서자.", 0.22],
	"nest": ["비룡의 둥지", Vector3(-214.5, 113.0, -55.5), "비룡이 사는 너른 바위. 숨을 만한 데가 없다.", 0.0],
	"pass": ["동쪽 고개", Vector3(165.0, 22.0, 26.0), "돌무더기가 선 고개. 여기서 벌판이 한눈에 들어온다.", 0.0],
	"burnt": ["불탄 농가", Vector3(220.0, 11.0, 104.0), "지붕이 내려앉은 농가. 떠난 지 오래인데 연기가 오를 때가 있다.", 0.0],
	"battle": ["옛 싸움터", Vector3(327.0, 7.5, 100.0), "녹슨 칼과 창이 풀숲에 꽂혀 있다. 밤에는 갑옷이 걸어 다닌다.", 0.0],
	"stones": ["선돌 언덕", Vector3(273.0, 22.5, 160.5), "아홉 개의 돌이 둘러선 언덕. 누가 세웠는지 아무도 모른다.", 0.0],
	"lake": ["동쪽 호수", Vector3(384.0, 4.5, 108.0), "강이 흘러드는 넓은 호수. 가슴 깊이까지만 들어갈 수 있다.", 0.0],
	"stonebridge": ["강 위의 돌다리", Vector3(398.0, 5.6, 12.0), "무지개처럼 굽은 옛 다리.", 0.0],
	"watch": ["무너진 망루", Vector3(515.0, 31.0, 56.0), "벌판 끝 언덕의 망루. 벽을 따라 도는 계단이 아직 성하다.", 0.0],
	"grove": ["천 년 나무", Vector3(299.0, 22.3, -120.0), "깊은 숲 한가운데의 빈터. 가장 큰 나무가 여기 있다.", 0.0],
	"wildcave": ["바위굴", Vector3(478.0, 28.5, -159.0), "깊은 숲 끝의 굴. 입구에 큰 뼈가 흩어져 있다.", 0.0],
	"kornau": ["밀밭 마을", Vector3(856.0, 11.7, -300.0), "밀밭 한가운데의 작은 마을. 왕의 길과 밀밭길이 여기서 만난다.", 0.0],
	"windmill": ["풍차 언덕", Vector3(746.0, 23.5, -426.0), "마을의 밀을 빻는 풍차. 바람이 그치는 날이 드물다.", 0.0],
	"shepherd": ["양치기의 오두막", Vector3(640.0, 38.1, -556.0), "북쪽 언덕 위의 외딴 오두막과 돌로 두른 양 우리.", 0.0],
	"orchard": ["과수원", Vector3(928.0, 13.5, -478.0), "줄 맞춰 심은 나무들. 마을 사람들이 함께 가꾼다.", 0.0],
	"aurenbridge": ["아우렌 다리", Vector3(1218.0, 6.9, -254.0), "세 개의 무지개로 큰 강을 건너는 돌다리. 왕의 길에서 가장 오래된 다리다.", 0.0],
	"fisher": ["낚시꾼의 집", Vector3(1076.0, 9.1, 170.0), "강가의 작은 집과 나루. 배 한 척이 매여 있다.", 0.0],
	"wayinn": ["길가 여관", Vector3(1482.0, 11.6, -205.0), "동쪽으로 가는 짐수레가 쉬어 가는 여관. 도로테아의 저녁과 방이 있고, 난롯가에는 늘 길 위의 이야기가 있다.", 0.0],
	"abbey": ["허물어진 수도원", Vector3(1597.0, 27.1, 62.0), "지붕이 사라진 회당과 종탑. 풀 사이에 바닥돌이 남아 있다.", 0.0],
	"quarry": ["버려진 채석장", Vector3(1510.0, 45.0, -551.0), "성벽의 돌을 떠내던 곳. 나무 기중기가 아직 서 있다.", 0.0],
	"marsh": ["안개 늪", Vector3(1722.0, 8.3, 126.0), "키 큰 갈대가 우거진 늪. 물이 깊은 데가 어디인지 겉으로는 모른다.", 0.0],
	"eastgate": ["동쪽 관문", Vector3(2050.0, 32.0, -284.0), "아우렌펠트가 끝나는 곳. 황제가 죽은 뒤로 문이 열린 적이 없다.", 0.0],
	"envoycamp": ["강가의 천막터", Vector3(1213.0, 6.4, -322.0), "아우렌 다리에서 북쪽으로 조금 올라간 물가. 불가에 둘러앉기 좋은 자리다.", 0.0],
	"burntrick": ["불탄 짚가리", Vector3(805.0, 11.5, -302.6), "밀밭 마을의 서쪽 끝. 까맣게 탄 자리가 남았다.", 0.22],
	"lakeside": ["호숫가 마을", Vector3(786.0, 0.8, 640.0), "거울 호수의 서쪽 물가에 붙은 마을. 그물과 생선 굽는 연기, 마틸데의 그물 주막이 있다.", 0.0],
	"vinehill": ["포도 언덕 마을", Vector3(1520.0, 36.5, 706.0), "비탈마다 포도가 줄지어 선 마을. 언덕 밑의 저장고에는 큰 통 여덟이 누워 있다.", 0.0],
	"flooded": ["물에 잠긴 동굴", Vector3(330.0, 36.6, 957.0), "서쪽 골짜기의 굴. 안쪽은 물이 차 있고, 뚫린 지붕으로 빛이 떨어진다.", 0.0],
	"barrow": ["옛 무덤 굴", Vector3(1930.0, 39.0, 943.0), "동쪽 숲의 둥근 언덕. 돌문 너머에 이름 모를 왕이 누워 있다.", 0.0],
	"deerwood": ["사슴 숲", Vector3(392.0, 22.3, 560.0), "너도밤나무가 하늘을 가린 숲. 새벽마다 사슴이 풀을 뜯으러 나온다.", 0.0],
	"boarvale": ["멧돼지 골짜기", Vector3(1836.0, 12.7, 560.0), "진흙과 도토리가 많은 골짜기. 멧돼지는 놀라면 달아나고, 몰리면 들이받는다.", 0.0],
	"islechapel": ["섬의 예배당", Vector3(1002.0, 0.3, 622.0), "호수 한가운데의 작은 섬. 종탑은 있는데 종이 없다.", 0.0],
	"kilns": ["숯 굽는 집", Vector3(560.0, 12.4, 800.0), "숯가마의 연기가 며칠이고 숲 위에 걸려 있다.", 0.0],
	"watermill": ["물레방앗간", Vector3(1006.0, -2.2, 893.0), "개울의 힘으로 두 마을의 밀을 빻는다. 물레는 밤에도 쉬지 않는다.", 0.0],
	"hotspring": ["더운 샘", Vector3(1720.0, 36.4, 1130.0), "바위틈에서 더운 물이 솟는 곳. 몸을 담그면 상처가 빨리 아문다.", 0.0],
	"lookout": ["산적의 망대", Vector3(1306.0, 48.6, 1122.0), "고갯길을 내려다보는 나무 망대. 불빛이 보이면 돌아가는 것이 좋다.", 0.0],
	"southpass": ["벨마레로 가는 고개", Vector3(800.0, 17.0, 1280.0), "돌무더기 너머로 길이 이어진다. 바람에 처음으로 소금 냄새가 섞인다.", 0.0],
	"minetown": ["광산 마을", Vector3(487.0, 55.1, -1146.0), "높은 도르래와 꺼지지 않는 화덕의 마을. 이 나라의 무쇠는 거의 다 여기서 난다. 요한나의 밥집에는 늘 냄비가 끓는다.", 0.0],
	"cloudfarm": ["구름 목장", Vector3(1642.0, 89.9, -1160.0), "구름보다 높은 풀밭의 통나무집들. 오딜리아가 산양 젖으로 치즈를 굽는다.", 0.0],
	"bigfalls": ["큰 폭포", Vector3(1262.0, 10.8, -990.0), "하늘 호수의 물이 협곡으로 곧장 떨어진다. 가까이 가면 말소리가 들리지 않는다.", 0.0],
	"skylake": ["하늘 호수", Vector3(1118.0, 43.7, -1196.0), "산꼭대기 사이에 고인 푸른 호수. 바람이 없는 날에는 산이 거꾸로 하나 더 있다.", 0.0],
	"silvermine": ["버려진 은광", Vector3(297.0, 64.7, -1329.0), "십 년 전에 닫은 광산. 문은 없는데 안쪽에서 불빛이 샌다.", 0.0],
	"ruinfort": ["무너진 산성", Vector3(818.0, 101.5, -1318.0), "카르둔을 막으려고 쌓은 성. 화친한 뒤로 버려졌는데, 요즘 다시 연기가 오른다.", 0.0],
	"henge": ["선돌 언덕", Vector3(1953.0, 105.5, -1440.0), "누가 세웠는지 아무도 모르는 돌들. 해가 지면 옛 글자가 희미하게 빛난다.", 0.0],
	"wolfden": ["늑대 골짜기", Vector3(985.0, 54.4, -932.0), "바위 셋이 기댄 굴. 뼈가 흩어져 있다.", 0.0],
	"ibexrock": ["산양 바위", Vector3(1560.0, 90.6, -1530.0), "뿔이 긴 야생 산양들이 벼랑에 붙어 사는 곳.", 0.0],
	"lonetower": ["외딴 탑", Vector3(641.0, 125.7, -1561.0), "혼자 선 높은 탑. 문은 안에서 잠겼는데 맑은 밤이면 꼭대기에 불이 켜진다.", 0.0],
	"swaybridge": ["흔들다리", Vector3(1258.0, 41.1, -950.0), "협곡을 건너는 밧줄 다리. 한가운데에서는 발밑으로 강이 보인다.", 0.0],
	"kpass": ["카르둔으로 가는 고개", Vector3(878.0, 73.4, -1728.0), "눈 속의 돌무더기. 황제가 죽은 뒤로 저쪽에서 막았다.", 0.0],
	"naru": ["나루 읍", Vector3(1236.0, -3.0, 1946.0), "큰 강에서 가장 오래된 나루. 돌부두에 강배가 줄지어 서고, 여관 세 돛의 간판이 물에 비친다.", 0.0],
	"lighthouse": ["하얀 절벽 등대", Vector3(1447.0, 47.2, 1952.0), "강을 오르내리는 배가 밤마다 찾는 불. 등대지기 브룬힐트가 서른 해째 지킨다.", 0.0],
	"landing": ["동쪽 나루", Vector3(1316.0, -4.9, 1938.0), "줄을 당겨 강을 건너는 나룻배. 하얀 절벽으로 오르는 길이 여기서 시작된다.", 0.0],
	"whitearch": ["하얀 바위 문", Vector3(1296.0, 0.2, 2190.0), "강물이 뚫어 놓은 하얀 무지개. 해가 낮을 때는 안쪽이 분홍빛이 된다.", 0.0],
	"wreck": ["부서진 배", Vector3(1096.0, -6.2, 2284.0), "절벽 끝의 물가에 올라앉은 배. 밤에 등불이 보이면 지나가는 것이 좋다.", 0.0],
	"riverfort": ["강 속의 요새", Vector3(900.0, -3.2, 2447.0), "물 한가운데의 무너진 요새. 삼백 년 전에는 여기를 지나야 바다로 갔다.", 0.0],
	"heathtop": ["꽃 언덕", Vector3(430.0, 91.8, 2084.0), "보랏빛 꽃이 덮은 언덕. 꼭대기에 누가 매어 둔 그네가 있다.", 0.0],
	"beeyard": ["벌치기의 집", Vector3(640.0, 64.2, 1950.0), "짚으로 엮은 벌통이 줄지어 선 집. 알반의 꿀에서는 꽃 언덕 냄새가 난다.", 0.0],
	"mossring": ["이끼 돌문", Vector3(250.0, 64.7, 1611.0), "늙은 숲이 감싼 돌문. 어디로 가는 문인지는 이끼만 안다.", 0.0],
	"chalkdragon": ["하얀 용의 언덕", Vector3(1700.0, 98.5, 1812.0), "언덕에 새긴 하얀 용. 멀리서 보아야 용으로 보인다.", 0.0],
	"limepit": ["석회 굽는 골짜기", Vector3(1640.0, 57.0, 2438.0), "하얀 돌을 구워 성벽의 회를 만드는 곳. 가마는 며칠이고 식지 않는다.", 0.0],
	"threadfall": ["실폭포", Vector3(1322.0, 4.4, 1734.0), "절벽 가운데의 구멍에서 솟아 실처럼 떨어지는 물.", 0.0],
	"irontown": ["쇠쟁기 마을", Vector3(960.0, -4.3, 3905.0), "옛 방패로 벽을 바른 마을. 밭을 갈면 쟁기 끝에 투구가 걸린다.", 0.0],
	"warfield": ["창이 꽂힌 들", Vector3(560.0, 3.0, 3428.0), "창 천이백 자루가 마흔 해째 서 있는 들. 한가운데에 맹세의 돌이 있다.", 0.0],
	"warkeep": ["무너진 대성채", Vector3(1740.0, 50.7, 3386.0), "세 번 빼앗기고 네 번 되찾은 성. 성문 한 짝이 보이지 않는다.", 0.0],
	"soldierbridge": ["병사들의 다리", Vector3(1236.0, -5.7, 3322.0), "끊긴 돌다리를 병사들이 나무로 이어 놓았다. 어느 편 병사였는지는 적혀 있지 않다.", 0.0],
	"bluecamp": ["푸른 깃발 진지", Vector3(266.0, 19.5, 3300.0), "아우렌펠트 병사들이 묵던 자리. 천막의 줄이 아직 팽팽하다.", 0.0],
	"blackcamp": ["검은 깃발 진지", Vector3(890.0, 2.3, 3558.0), "카르둔 병사들이 묵던 자리. 식은 모닥불에 그릇 여덟이 걸려 있다.", 0.0],
	"engines": ["부서진 투석기", Vector3(1478.0, 4.5, 3498.0), "대성채를 두드리던 나무 거인들. 팔이 꺾인 채 하늘을 가리킨다.", 0.0],
	"minemouth": ["성 밑의 땅굴", Vector3(1580.0, 18.9, 3398.0), "성벽을 무너뜨리려고 판 굴. 받침목 하나를 아무도 불태우지 않았다.", 0.0],
	"nameless": ["이름 없는 무덤", Vector3(1396.0, 20.9, 3932.0), "누구인지 모르는 이들을 묻은 언덕. 한 사람이 이름을 찾아 적고 있다.", 0.0],
	"ogrepit": ["오우거의 채석장", Vector3(1872.0, 56.2, 3850.0), "갈비뼈로 울타리를 친 채석장. 연기가 오르면 배가 고픈 것이다.", 0.0],
	"crowtree": ["까마귀 나무", Vector3(978.0, 4.6, 3222.0), "까마귀 열여섯이 사는 죽은 나무. 들에서 무슨 일이 있으면 먼저 안다.", 0.0],
	"lostvillage": ["버려진 마을", Vector3(1519.0, 27.1, 3018.0), "하룻밤에 떠난 마을. 우물의 두레박이 아직 젖어 있다.", 0.0],
	"coldbeacon": ["꺼진 봉화대", Vector3(338.0, 56.6, 3966.0), "전쟁을 알리던 불. 끝났다는 불은 올리지 못했다.", 0.0],
	"poppyhill": ["붉은 꽃 언덕", Vector3(636.0, 13.5, 3792.0), "붉은 꽃이 덮은 언덕. 꽃밭 가운데에 칼 하나가 서 있다.", 0.0],
	"hightown": ["높은가지 마을", Vector3(-455.0, 40.0, 1052.0), "나무 아홉 그루에 나뉘어 사는 마을. 못 하나 없이 밧줄로만 엮었다.", 0.0],
	"mothertree": ["어미 나무", Vector3(-138.0, 37.8, 1302.0), "숲보다 더 높은 나무. 속이 비어 안으로 올라갈 수 있다. 꼭대기에 무언가 산다.", 0.0],
	"drowned": ["잠긴 마을", Vector3(-930.0, 13.7, 1300.0), "쉰 해 전에 물에 잠긴 마을. 바람이 세게 불면 물속에서 종이 운다.", 0.0],
	"witchhut": ["마녀의 오두막", Vector3(-127.0, 44.1, 1607.0), "나무뿌리가 떠받친 집. 솥은 하루도 식은 적이 없다.", 0.0],
	"loggers": ["벌목장", Vector3(-64.0, 50.9, 472.0), "스무 명이 둘러앉는 그루터기가 있는 일터. 큰 나무는 더 베지 않는다.", 0.0],
	"fallen": ["쓰러진 거목", Vector3(-545.0, 16.2, 1330.0), "언제 쓰러졌는지 아무도 모르는 나무. 등 위로 길이 나 있다.", 0.0],
	"spidervale": ["거미 골짜기", Vector3(-636.0, 14.4, 480.0), "바위 사이마다 돛만 한 거미줄이 걸렸다. 위를 보며 걸을 것.", 0.0],
	"glowwood": ["빛나는 버섯 숲", Vector3(-1150.0, 20.1, 1010.0), "밤이면 푸르게 빛나는 버섯들. 땅 밑에서는 모두 한 몸이라고 한다.", 0.0],
	"stagglade": ["하얀 사슴의 빈터", Vector3(-1190.0, 69.7, 610.0), "새벽이면 하얀 사슴이 물을 마시러 온다는 빈터.", 0.0],
	"stoneface": ["돌 얼굴", Vector3(-826.0, 78.1, 868.0), "이끼 덮인 커다란 얼굴. 숲이 자기보다 어리다는 듯이 내려다본다.", 0.0],
	"treewatch": ["숲지기의 망대", Vector3(-392.0, 117.2, 776.0), "숲 전체가 내려다보이는 망대. 숲지기들이 대대로 불을 살폈다.", 0.0],
	"blackrot": ["검게 썩은 숲", Vector3(-340.0, 20.1, 1816.0), "나무가 검게 썩어 가는 데. 그루터기가 어제와 다른 자리에 있다.", 0.0],
	"fireflies": ["반딧불 웅덩이", Vector3(-1010.0, 8.8, 1800.0), "여름밤이면 반딧불이 별처럼 내려앉는 웅덩이.", 0.0],
	"bearden": ["곰의 굴", Vector3(-960.0, 19.6, 304.0), "뼈가 흩어진 굴. 주인은 먼저 일어서서 경고한다.", 0.0],
	"bridgetown": ["다리 도시", Vector3(-1585.0, 0.1, -215.0), "배와 수레가 함께 모이는 도시. 물 냄새와 빵 냄새가 섞여 있다.", 0.0],
	"housebridge": ["집이 늘어선 큰 다리", Vector3(-1702.0, 1.6, -236.0), "다리 위에 집이 있고, 집 위에 또 집이 있다. 밑으로는 배가 지나간다.", 0.0],
	"floatmarket": ["물 위의 시장", Vector3(-1690.0, -3.0, -101.0), "배에서 배로 걸어 다니며 물건을 사는 시장.", 0.0],
	"cistern": ["도시 밑의 물길", Vector3(-1585.0, 0.9, -330.0), "기둥 서른둘이 물에 잠긴 옛 저장고. 안쪽에서 물을 토하는 얼굴이 있다.", 0.0],
	"sevenmills": ["물레방아 일곱", Vector3(-1385.0, -2.0, -345.0), "물 한 줄기가 방아 일곱을 차례로 돌린다.", 0.0],
	"rafters": ["뗏목꾼의 나루", Vector3(-1745.0, -0.4, -690.0), "위쪽 숲에서 내려온 통나무가 모이는 나루.", 0.0],
	"twinisle": ["두 물길의 섬", Vector3(-1985.0, 0.9, -1440.0), "강이 둘로 갈라졌다가 다시 만난다. 섬은 그 사이에 있다.", 0.0],
	"turtles": ["거북 여울", Vector3(-1947.0, -0.5, -880.0), "등껍질이 바위만 한 거북들이 볕을 쬔다.", 0.0],
	"thieves": ["도적의 숨은 나루", Vector3(-1852.0, -0.8, -520.0), "지도에 없는 나루. 모닥불은 아직 식지 않았다.", 0.0],
	"lampbank": ["등불 띄우는 강가", Vector3(-1868.0, -3.4, 196.0), "돌아오지 않은 사람마다 등불 하나를 띄운다.", 0.0],
	"yellowfield": ["노란 꽃밭", Vector3(-2290.0, 37.5, -130.0), "바람이 불면 강물처럼 흐르는 노란 들.", 0.0],
	"oldduct": ["무너진 물길다리", Vector3(-1873.0, 4.5, 475.0), "산의 물을 나르던 다리. 가운데가 강으로 내려앉았다.", 0.0],
	"willows": ["버들 물굽이", Vector3(-2200.0, -3.9, 300.0), "버들가지가 물에 닿는 조용한 굽이.", 0.0],
	"sunkship": ["가라앉은 배", Vector3(-2242.0, -5.9, 690.0), "돛대 끝만 물 위에 나온 배. 밤에는 가까이 가지 않는다.", 0.0],
	"whirlpool": ["소용돌이 못", Vector3(-2440.0, -7.2, 985.0), "물이 언제나 한쪽으로 도는 못. 가운데는 바닥이 보이지 않는다.", 0.0],
	"woolvillage": ["양털 마을", Vector3(-545.0, 90.4, 2625.0), "층층이 쌓은 밭둑 위의 마을. 어디서나 물레 도는 소리가 난다.", 0.0],
	"griffinnest": ["그리핀 둥지", Vector3(-748.0, 156.7, 2612.0), "통나무로 엮은 둥지. 아래에서 올려다보기만 하는 편이 좋다.", 0.0],
	"windgate": ["바람의 문", Vector3(-452.0, 122.8, 2288.0), "바위 사이로 언제나 바람이 드나드는 문. 종 여럿이 저마다 다른 소리를 낸다.", 0.0],
	"singstones": ["노래하는 돌", Vector3(-625.0, 108.3, 2810.0), "구멍 난 돌들. 바람이 불면 낮은 소리로 함께 운다.", 0.0],
	"wingcliff": ["날개 벼랑", Vector3(-500.0, 110.9, 3076.0), "날개를 메고 뛰어내리는 벼랑. 아래의 풀밭까지 바람이 받쳐 준다.", 0.0],
	"gianttomb": ["거인의 무덤", Vector3(-190.0, 49.8, 3350.0), "배를 엎어 놓은 것 같은 긴 봉분. 문이 사람의 것보다 네 배 높다.", 0.0],
	"steamvale": ["김 나는 골짜기", Vector3(-855.0, 7.8, 3852.0), "땅에서 더운물이 솟는 골짜기. 눈이 와도 여기는 쌓이지 않는다.", 0.0],
	"tornmill": ["찢긴 풍차", Vector3(-235.0, 26.7, 2690.0), "날개가 뜯겨 나간 풍차. 벽에 커다란 손자국이 남아 있다.", 0.0],
	"giantsteps": ["거인의 발자국", Vector3(-1180.0, 45.9, 3310.0), "물이 고인 발자국들. 한 걸음이 사람의 여덟 걸음이다.", 0.0],
	"highpasture": ["여름 목장", Vector3(-1340.0, 25.7, 2560.0), "여름이면 양 떼가 올라오는 높은 풀밭.", 0.0],
	"kitehill": ["연 날리는 언덕", Vector3(-300.0, 55.2, 2975.0), "하늘에 연이 떠 있으면 바람이 좋은 날이다.", 0.0],
	"giantkitchen": ["거인의 부엌", Vector3(-590.0, 17.2, 3560.0), "집만 한 솥이 걸린 자리. 재가 따뜻하면 돌아서는 것이 좋다.", 0.0],
	"stillwood": ["바람 없는 숲", Vector3(-1080.0, 41.6, 3030.0), "언덕에서 여기만 바람이 멎는다. 까닭은 아무도 모른다.", 0.0],
	"echocave": ["메아리 동굴", Vector3(-961.0, 88.0, 2418.0), "한 번 부르면 네 번 대답하는 굴.", 0.0],
	"lordcastle": ["영주의 성", Vector3(-3384.0, 33.8, 745.0), "언덕 위의 열두 탑. 깃발이 오르면 영주가 안에 있다는 뜻이다.", 0.0],
	"lordtown": ["성 아래 마을", Vector3(-3262.0, 7.4, 697.0), "성을 올려다보며 사는 마을. 장날이면 광장에 발 디딜 데가 없다.", 0.0],
	"joust": ["마상 시합장", Vector3(-3070.0, 2.1, 925.0), "나무 울타리를 사이에 두고 말 두 마리가 마주 달리는 곳.", 0.0],
	"maze": ["미로 정원", Vector3(-3245.0, 12.4, 1020.0), "영주의 할머니가 심은 울타리. 가운데까지 가 본 사람은 말수가 는다.", 0.0],
	"hawktower": ["매사냥 탑", Vector3(-3632.0, 39.5, 994.0), "바람이 잘 드는 탑. 꼭대기의 횃대에 매가 앉아 있다.", 0.0],
	"lordlodge": ["사슴 사냥터", Vector3(-3367.0, 9.8, 53.0), "뿔을 매단 문을 지나면 영주의 사냥 오두막이 나온다.", 0.0],
	"rosevale": ["들장미 골짜기", Vector3(-2818.0, 21.7, -30.0), "장미가 돌 문을 삼켰다. 석상들의 표정이 너무 생생하다.", 0.0],
	"swanpond": ["백조의 연못", Vector3(-3152.0, -5.4, 1387.0), "버드나무가 물에 머리를 감는다. 백조는 언제나 다섯이다.", 0.0],
	"oldcastle": ["산꼭대기의 옛 성", Vector3(-3750.0, 87.6, 1420.0), "산허리의 문은 지하로 이어지고, 지하는 마당으로 오른다. 비가 와도 불이 꺼지지 않는다.", 0.0],
	"knightyard": ["돌 기사들의 뜰", Vector3(-3745.0, 23.8, 436.0), "받침마다 기사가 서 있다. 석상은 세지 않는 것이 좋다.", 0.0],
	"starpit": ["별똥별 구덩이", Vector3(-4035.0, 18.9, 272.0), "하늘에서 떨어진 것이 아직 빛난다. 밤에는 멀리서도 보인다.", 0.0],
	"pumpkinfield": ["허수아비 호박밭", Vector3(-2848.0, -1.5, 745.0), "수레바퀴만 한 호박이 익는 밭. 해가 지면 허수아비를 등지지 말 것.", 0.0],
	"lordbees": ["벌치기의 언덕", Vector3(-3440.0, -1.4, 1596.0), "언덕이 통째로 윙윙거린다. 꿀에서 들장미 맛이 난다.", 0.0],
	"crowtower": ["까마귀 탑", Vector3(-3828.0, 22.3, -320.0), "반쯤 무너진 탑. 마른 나무에 까마귀가 열매처럼 앉았다.", 0.0],
	"ropevale": ["줄다리 골짜기", Vector3(-3648.0, 61.9, 1214.0), "골짜기를 건너는 줄다리 하나. 한 사람씩 건너라고 적혀 있다.", 0.0],
	"reedvillage": ["갈대 배 마을", Vector3(-1895.0, 1.9, 2655.0), "갈대로 엮은 섬 위의 마을. 걸으면 발밑이 조금 꺼졌다가 돌아온다.", 0.0],
	"lanternroad": ["등불 길", Vector3(-2150.0, 0.9, 2740.0), "밤마다 사람이 불을 켜야 하는 길. 켜 둔 만큼만 안개가 걷힌다.", 0.0],
	"mistisle": ["안개섬", Vector3(-2345.0, 0.8, 3005.0), "늘 안개에 반쯤 잠긴 섬. 고리처럼 선 돌은 누가 세웠는지 모른다.", 0.0],
	"leanbell": ["기운 종탑", Vector3(-2637.0, -2.2, 2950.0), "마을은 가라앉고 종탑만 남았다. 바람이 없는 밤에도 가끔 종이 운다.", 0.0],
	"lotuslake": ["연꽃 호수", Vector3(-1530.0, 4.8, 2050.0), "잎 하나에 아이가 앉을 만하다. 꽃은 아침에만 벌어진다.", 0.0],
	"beaverdam": ["비버의 둑", Vector3(-1552.0, 5.2, 1914.0), "비버가 막아 만든 못. 갉아 넘긴 나무가 아직 하얗다.", 0.0],
	"herontrees": ["백로의 나무들", Vector3(-2070.0, 1.7, 2330.0), "해가 질 무렵이면 나무마다 흰 새가 내려앉는다.", 0.0],
	"eelshoal": ["장어 잡는 여울", Vector3(-1716.0, 3.0, 2272.0), "갈대발로 물길을 좁혀 놓은 데. 밤에 통발을 건다.", 0.0],
	"flypond": ["큰잠자리 못", Vector3(-1755.0, -1.3, 2945.0), "물이 유리 같다. 낮게 깔리는 날갯소리가 들리면 물러나는 것이 좋다.", 0.0],
	"peatfield": ["이탄 캐는 밭", Vector3(-2330.0, 8.5, 2500.0), "검은 흙을 벽돌처럼 떠서 말린다. 겨울이면 집집이 이것을 땐다.", 0.0],
	"threepumps": ["물 푸는 풍차", Vector3(-2826.0, -3.4, 2574.0), "풍차 셋이 밤낮으로 늪의 물을 퍼낸다. 하나라도 서면 밭이 잠긴다.", 0.0],
	"fenwrecks": ["배들의 무덤", Vector3(-2890.0, -3.4, 2745.0), "물길이 바뀌던 해에 갇힌 배들. 돛대만 줄지어 서 있다.", 0.0],
	"sinkmud": ["꺼지는 진흙밭", Vector3(-2590.0, -3.4, 2720.0), "발자국이 들어가기만 하고 나오지 않는다.", 0.0],
	"herbhouse": ["물 위의 약초집", Vector3(-2178.0, -3.4, 3100.0), "기둥 위의 작은 집. 처마마다 마른 풀이 매달려 있다.", 0.0],
	"snakepool": ["머리 셋의 웅덩이", Vector3(-2500.0, -3.4, 3215.0), "물풀이 융단처럼 덮였다. 가끔 세 군데에서 한꺼번에 거품이 인다.", 0.0],
	"top": ["산꼭대기", Vector3(-237.0, 136.1, -66.0), "마을과 숲과 도시가 모두 내려다보인다.", 0.0],
}
const FOUND := ["ruin", "camp", "den", "hollow", "hut", "rope", "nest", "top", "burnt", "battle", "stones", "lake", "stonebridge", "watch", "grove", "wildcave", "kornau", "windmill", "shepherd", "orchard", "aurenbridge", "fisher", "wayinn", "abbey", "quarry", "marsh", "eastgate", "envoycamp", "burntrick", "lakeside", "vinehill", "flooded", "barrow", "deerwood", "boarvale", "islechapel", "kilns", "watermill", "hotspring", "lookout", "southpass", "minetown", "cloudfarm", "bigfalls", "skylake", "silvermine", "ruinfort", "henge", "wolfden", "ibexrock", "lonetower", "swaybridge", "kpass", "naru", "lighthouse", "landing", "whitearch", "wreck", "riverfort", "heathtop", "beeyard", "mossring", "chalkdragon", "limepit", "threadfall", "irontown", "warfield", "warkeep", "soldierbridge", "bluecamp", "blackcamp", "engines", "minemouth", "nameless", "ogrepit", "crowtree", "lostvillage", "coldbeacon", "poppyhill", "hightown", "mothertree", "drowned", "witchhut", "loggers", "fallen", "spidervale", "glowwood", "stagglade", "stoneface", "treewatch", "blackrot", "fireflies", "bearden", "woolvillage", "griffinnest", "windgate", "singstones", "wingcliff", "gianttomb", "steamvale", "tornmill", "giantsteps", "highpasture", "kitehill", "giantkitchen", "stillwood", "echocave", "bridgetown", "housebridge", "floatmarket", "cistern", "sevenmills", "rafters", "twinisle", "turtles", "thieves", "lampbank", "yellowfield", "oldduct", "willows", "sunkship", "whirlpool", "lordcastle", "lordtown", "joust", "maze", "hawktower", "lordlodge", "rosevale", "swanpond", "oldcastle", "knightyard", "starpit", "pumpkinfield", "lordbees", "crowtower", "ropevale", "reedvillage", "lanternroad", "mistisle", "leanbell", "lotuslake", "beaverdam", "herontrees", "eelshoal", "flypond", "peatfield", "threepumps", "fenwrecks", "sinkmud", "herbhouse", "snakepool"]          ## 가 보아야 지도에 적히는 곳
const NEAR := 9.0


static func _has_home() -> bool:
	return House.standing() and House.mine.is_finished()


static func _is_clear() -> bool:
	return Hollow.is_built() and Hollow.here.opened


static func place_name(key: String) -> String:
	return "내 집" if key == "plot" and _has_home() else "이르마의 고목 집" if key == "hollow" and _is_clear() else PLACES[key][0]


static func about(key: String) -> String:
	return "내 손으로 지은 집." if key == "plot" and _has_home() else "숲의 마법사가 숨어 사는 집. 길에서 표식을 따라 안쪽으로 들어간다." if key == "hollow" and _is_clear() else PLACES[key][2]


## 그 자리에서 가장 가까운 곳의 이름. 가까운 곳이 없으면 넓은 이름
static func near(at: Vector3) -> String:
	if Place.is_indoors(at):
		return Place.describe(at)
	var best := ""
	var least := NEAR
	for key: String in PLACES:
		var away := Vector2(at.x - PLACES[key][1].x, at.z - PLACES[key][1].z).length()
		if away < least and key not in FOUND:
			best = place_name(key)
			least = away
	return best + " 근처" if best else Place.describe(at)


## 목적지의 지금 자리. 갈 수 없으면 NOWHERE
static func find(goal: String, from: Node3D) -> Vector3:
	var name := goal.get_slice(" ", 1)
	var tree := from.get_tree()
	match goal.get_slice(" ", 0):
		"place":
			return PLACES[name][1] if PLACES.has(name) else NOWHERE
		"who":
			var talk := talk_of(name, tree)
			if SettlerErrand.is_settler(name) and Village.is_alive(name) and not (talk != null and talk.owner.visible and Indoors.of(talk.owner.global_position) == ""):      # 넓은 땅의 사람은 사는 곳으로 찾아간다
				return RoadCamps.place(RoadCamps.camp_of(name)).origin if RoadCamps.ORDER.has(name) else PLACES[SettlerErrand.LIVES[name]][1]
			if CitizenErrand.is_citizen(name) and Village.is_alive(name) and not (talk != null and talk.owner.visible):      # 도시 사람은 멀리 있거나 쉬는 동안에는 가게 앞으로 찾아간다
				return PLACES[{"ambros": "apothecary", "mila": "candles"}.get(name, "cityinn")][1]
			return talk.get_parent().global_position if talk != null and Village.is_alive(name) else NOWHERE
		"beast":
			var animals: Animals = tree.get_first_node_in_group("animals")
			return animals.where_is(name) if animals != null else NOWHERE
		"grow":
			var gather: Gather = tree.get_first_node_in_group("gather")
			return gather.nearest(name, from.global_position) if gather != null else NOWHERE
		"herd":                 # 발자국이 있는 데까지만 데려다준다. 그다음은 눈으로 따라간다
			var print_at := Herd.here.tracks.nearest(from.global_position) if Herd.here != null else Vector3.INF
			return print_at if print_at.is_finite() else Herd.SPOTS[6]
		"trail":                # 살펴볼 흔적에서 흔적으로 이끈다. 다 보았으면 진흙탕까지
			return Tusker.here.lead() if is_instance_valid(Tusker.here) else NOWHERE
		"site":
			return Lairs.SITES[name].at
	return NOWHERE


static func talk_of(who: String, tree: SceneTree) -> PersonTalk:
	for node in tree.get_nodes_in_group(who):
		if node is PersonTalk:
			return node
	return null


## 화면에 적을 목적지의 이름
static func title(goal: String) -> String:
	var name := goal.get_slice(" ", 1)
	match goal.get_slice(" ", 0):
		"place": return place_name(name) if PLACES.has(name) else ""
		"who": return PersonHarm.PEOPLE.get(name, "")
		"beast": return Animals.NAMES.get(name, "")
		"grow": return Bag.name_of(name)
		"herd": return "사슴 발자국"
		"trail": return "이끼엄니의 흔적"
		"site": return {"meadow": "숲속 풀밭", "camp": "숲속의 천막", "road": "산길"}.get(name, "")
	return ""
