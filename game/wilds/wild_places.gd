class_name WildPlaces
extends Node3D
## 넓은 땅의 새 장소들: 밀밭 마을, 풍차, 큰 돌다리, 길가 여관, 수도원 터, 채석장, 동쪽 관문. 모형은 art/wilds/places.py가 만든다.
## 장소마다 다가가면 세우고 멀어지면 치운다.

const PLAIN_SHADE := ["quaywalls", "islekeep", "spanarch", "marketfloat"]          ## 가까이서도 멀리서 볼 모형으로 그림자를 드리우는 것
const MODEL := "res://wilds/models/places.glb"
const SOUTH := "res://wilds/models/south.glb"        ## 남쪽 땅의 것(art/wilds/south_places.py)
const NORTH := "res://wilds/models/north.glb"        ## 북쪽 산지의 것(art/wilds/north_places.py)
const WHITE := "res://wilds/models/white.glb"        ## 하얀 절벽과 나루의 것(art/wilds/white_places.py)
const WAR := "res://wilds/models/war.glb"            ## 옛 전쟁의 들의 것(art/wilds/war_places.py)
const WOOD := "res://wilds/models/wood.glb"          ## 고목 숲의 것(art/wilds/wood_places.py)
const RIVERSIDE := "res://wilds/models/river.glb"     ## 큰 강과 다리 도시의 것(art/wilds/river_places.py)
const REED := "res://wilds/models/reed.glb"          ## 안개 갈대밭의 것(art/wilds/reed_places.py)
const LORD := "res://wilds/models/lord.glb"          ## 서쪽 영주의 땅의 것(art/wilds/lord_places.py)
const WIND := "res://wilds/models/wind.glb"          ## 바람 언덕의 것(art/wilds/wind_places.py)
const HIDDEN := "res://roads/models/hidden.glb"    ## 길가에 숨은 곳(art/roads/places.py)
const KORNAU := Vector2(856, -300)
const MILL := Vector2(746, -434)
const SHEPHERD := Vector2(642, -560)
const ORCHARD := Vector2(924, -500)
const FISHER := Vector2(1074, 176)
const INN := Vector2(1484, -222)
const ABBEY := Vector2(1606, 78)
const QUARRY := Vector2(1500, -560)
const MARSH := Vector2(1720, 176)
const GATE := Vector2(2068, -284.5)
const SPOTS := [["갈대 배 마을", Vector2(-1895, 2655), 78.0], ["안개섬", Vector2(-2345, 3005), 62.0], ["기운 종탑", Vector2(-2637, 2950), 34.0], ["연꽃 호수", Vector2(-1530, 2050), 92.0], ["비버의 둑", Vector2(-1552, 1914), 40.0], ["백로의 나무들", Vector2(-2070, 2330), 62.0], ["장어 잡는 여울", Vector2(-1716, 2272), 34.0], ["큰잠자리 못", Vector2(-1735, 2950), 84.0], ["이탄 캐는 밭", Vector2(-2330, 2500), 62.0], ["물 푸는 풍차", Vector2(-2830, 2572), 52.0], ["배들의 무덤", Vector2(-2890, 2745), 66.0], ["꺼지는 진흙밭", Vector2(-2590, 2720), 58.0], ["물 위의 약초집", Vector2(-2178, 3100), 30.0], ["머리 셋의 웅덩이", Vector2(-2500, 3225), 62.0], ["등불 길", Vector2(-2140, 2740), 60.0], ["영주의 성", Vector2(-3440, 745), 74.0], ["성 아래 마을", Vector2(-3262, 690), 92.0], ["마상 시합장", Vector2(-3070, 905), 80.0], ["미로 정원", Vector2(-3245, 985), 52.0], ["매사냥 탑", Vector2(-3640, 985), 40.0], ["사슴 사냥터", Vector2(-3370, 40), 60.0], ["들장미 골짜기", Vector2(-2815, -40), 70.0], ["백조의 연못", Vector2(-3085, 1385), 95.0], ["산꼭대기의 옛 성", Vector2(-3835, 1420), 96.0], ["돌 기사들의 뜰", Vector2(-3745, 455), 52.0], ["별똥별 구덩이", Vector2(-4035, 250), 60.0], ["허수아비 호박밭", Vector2(-2850, 775), 66.0], ["벌치기의 언덕", Vector2(-3440, 1600), 46.0], ["까마귀 탑", Vector2(-3835, -330), 40.0], ["줄다리 골짜기", Vector2(-3668, 1262), 56.0], ["물 위의 시장", Vector2(-1690, -101), 34.0], ["도시 밑의 물길", Vector2(-1552, -330), 46.0], ["집이 늘어선 다리", Vector2(-1702, -236), 78.0], ["다리 도시", Vector2(-1640, -190), 190.0], ["일곱 물레방아", Vector2(-1385, -345), 92.0], ["뗏목꾼의 나루", Vector2(-1750, -690), 46.0], ["두 물길의 섬", Vector2(-1985, -1440), 70.0], ["거북 여울", Vector2(-1947, -880), 60.0], ["도적의 숨은 나루", Vector2(-1852, -520), 38.0], ["등불 띄우는 강가", Vector2(-1870, 196), 50.0], ["노란 꽃밭", Vector2(-2290, -130), 110.0], ["무너진 물길다리", Vector2(-1873, 475), 175.0], ["버들 물굽이", Vector2(-2160, 300), 90.0], ["가라앉은 배", Vector2(-2240, 690), 48.0], ["소용돌이 못", Vector2(-2440, 985), 90.0], ["양털 마을", Vector2(-535, 2630), 84.0], ["그리핀 둥지", Vector2(-758, 2598), 34.0], ["바람의 문", Vector2(-452, 2290), 34.0], ["노래하는 돌", Vector2(-625, 2810), 30.0], ["날개 벼랑", Vector2(-500, 3072), 44.0], ["거인의 무덤", Vector2(-250, 3350), 78.0], ["김 나는 골짜기", Vector2(-855, 3845), 84.0], ["찢긴 풍차", Vector2(-235, 2690), 28.0], ["거인의 발자국", Vector2(-1180, 3310), 190.0], ["여름 목장", Vector2(-1340, 2558), 50.0], ["연 날리는 언덕", Vector2(-300, 2975), 40.0], ["거인의 부엌", Vector2(-590, 3560), 36.0], ["바람 없는 숲", Vector2(-1080, 3030), 60.0], ["메아리 동굴", Vector2(-965, 2414), 24.0],
	["높은가지 마을", Vector2(-470, 1036), 72.0], ["어미 나무", Vector2(-150, 1290), 34.0], ["잠긴 마을", Vector2(-930, 1440), 64.0], ["마녀의 오두막", Vector2(-120, 1610), 22.0], ["벌목장", Vector2(-70, 470), 48.0], ["쓰러진 거목", Vector2(-545, 1330), 26.0], ["거미 골짜기", Vector2(-634, 480), 40.0], ["빛나는 버섯 숲", Vector2(-1150, 1010), 42.0], ["하얀 사슴의 빈터", Vector2(-1190, 610), 26.0], ["돌 얼굴", Vector2(-826, 866), 22.0], ["숲지기의 망대", Vector2(-390, 770), 16.0], ["검게 썩은 숲", Vector2(-340, 1810), 46.0], ["반딧불 웅덩이", Vector2(-1010, 1800), 26.0], ["곰의 굴", Vector2(-960, 300), 16.0], ["쇠쟁기 마을", Vector2(960, 3905), 84.0], ["무너진 대성채", Vector2(1690, 3370), 62.0], ["병사들의 다리", Vector2(1270, 3318), 34.0], ["맹세의 돌", Vector2(560, 3420), 16.0], ["푸른 깃발 진지", Vector2(262, 3300), 36.0], ["검은 깃발 진지", Vector2(890, 3560), 34.0], ["부서진 투석기", Vector2(1478, 3500), 40.0], ["성 밑의 땅굴", Vector2(1586, 3398), 16.0], ["이름 없는 무덤", Vector2(1400, 3930), 30.0], ["오우거의 채석장", Vector2(1880, 3850), 36.0], ["까마귀 나무", Vector2(985, 3215), 22.0], ["버려진 마을", Vector2(1520, 3015), 44.0], ["꺼진 봉화대", Vector2(330, 3965), 20.0],
	["나루 읍", Vector2(1192, 1945), 110.0], ["하얀 절벽 등대", Vector2(1446, 1952), 34.0], ["석회 굽는 골짜기", Vector2(1530, 2215), 34.0], ["벌치기의 집", Vector2(640, 1950), 34.0], ["꽃 언덕의 그네", Vector2(430, 2080), 22.0], ["강 속의 요새", Vector2(911, 2447), 46.0], ["늙은 숲의 돌문", Vector2(250, 1610), 22.0],
	["광산 마을", Vector2(490, -1150), 70.0], ["구름 목장", Vector2(1645, -1150), 74.0], ["흔들다리", Vector2(1284, -950), 30.0], ["버려진 은광", Vector2(296, -1334), 24.0], ["무너진 산성", Vector2(845, -1322), 34.0], ["선돌 언덕", Vector2(1953, -1447), 24.0],
	["외딴 탑", Vector2(641, -1568), 20.0], ["늑대굴", Vector2(986, -921), 18.0], ["산양 바위", Vector2(1560, -1530), 24.0], ["카르둔으로 가는 고개", Vector2(878, -1738), 28.0],
	["밀밭 마을", KORNAU, 70.0], ["풍차 언덕", MILL, 26.0], ["양치기의 오두막", SHEPHERD, 22.0], ["과수원", ORCHARD, 42.0], ["낚시꾼의 집", FISHER, 20.0], ["길가 여관", INN, 30.0],
	["호숫가 마을", Vector2(786, 640), 66.0], ["포도 언덕 마을", Vector2(1520, 706), 74.0], ["섬의 예배당", Vector2(1002, 622), 30.0], ["물레방앗간", Vector2(1004, 900), 24.0], ["숯 굽는 집", Vector2(560, 802), 22.0], ["산적의 망대", Vector2(1306, 1122), 20.0],
	["옛 무덤", Vector2(1932, 941), 20.0], ["물에 잠긴 동굴", Vector2(330, 958), 18.0], ["더운 샘", Vector2(1722, 1137), 18.0], ["벨마레로 가는 고개", Vector2(800, 1280), 30.0], ["호수의 다리", Vector2(936, 796), 28.0],
	["허물어진 수도원", ABBEY, 36.0], ["버려진 채석장", QUARRY, 34.0], ["안개 늪", MARSH, 84.0], ["동쪽 관문", GATE, 34.0], ["아우렌 다리", Vector2(1243, -254), 28.0], ["왕의 다리", Vector2(386, -311), 14.0]]
const LOOKS := {
	"plaster": ["res://alley/textures/plaster", {tint = Color(0.98, 0.87, 0.69), saturation = 0.8, moss = 0.05, grime = 1.0}],
	"white": ["res://alley/textures/plaster", {tint = Color(1.08, 1.02, 0.90), saturation = 0.6, moss = 0.10, grime = 0.8}],
	"timber": ["res://alley/textures/timber", {tint = Color(0.62, 0.47, 0.35), saturation = 0.7, grime = 0.4}],
	"plank": ["res://alley/textures/plank", {tint = Color(0.80, 0.68, 0.54), saturation = 0.55, grime = 0.6}],
	"painted": ["res://alley/textures/plank", {tint = Color(0.40, 0.56, 0.52), saturation = 0.35}],
	"straw": ["res://lower/textures/straw", {tint = Color(0.52, 0.44, 0.32), saturation = 0.5, moss = 0.55, reed = 1.0}],
	"tile": ["res://alley/textures/clay", {tint = Color(0.72, 0.50, 0.40), saturation = 0.75, moss = 0.35, age = 0.8}],
	"wall": ["res://alley/textures/stone", {tint = Color(1.12, 1.04, 0.92), saturation = 0.7, moss = 0.40, age = 1.0}],
	"rock": ["res://alley/textures/rock", {tint = Color(0.92, 0.86, 0.76), saturation = 0.6, moss = 0.35, age = 0.7}],
	"leather": ["res://alley/textures/plaster", {tint = Color(0.30, 0.16, 0.085), saturation = 0.9, roughness_scale = 0.6}],
	"canvas": ["res://inn/textures/linen", {tint = Color(0.86, 0.79, 0.66)}],
	"grape": ["res://alley/textures/plaster", {tint = Color(0.17, 0.055, 0.20), saturation = 1.2, roughness_scale = 0.45}],
	"gold": ["res://alley/textures/rock", {tint = Color(1.5, 0.98, 0.32), metal = 0.7, roughness_scale = 0.5, saturation = 0.2}],
	"chalet": ["res://alley/textures/timber", {tint = Color(1.02, 0.66, 0.40), saturation = 0.75, grime = 0.35}],
	"bluetile": ["res://alley/textures/clay", {tint = Color(0.17, 0.27, 0.36), saturation = 0.12, moss = 0.12, age = 0.5}],
	"slate": ["res://alley/textures/rock", {tint = Color(0.36, 0.40, 0.47), saturation = 0.3, moss = 0.12, age = 0.6}],
	"rope": ["res://inn/textures/linen", {tint = Color(0.50, 0.40, 0.27)}],
	"rug": ["res://inn/textures/linen", {tint = Color(0.46, 0.10, 0.075), saturation = 1.0}],
	"clay": ["res://alley/textures/plaster", {tint = Color(0.52, 0.24, 0.13), saturation = 0.9, roughness_scale = 0.6}],
	"cap": ["res://alley/textures/plaster", {tint = Color(0.42, 0.10, 0.045), saturation = 0.95, roughness_scale = 0.6}],
	"cheese": ["res://alley/textures/plaster", {tint = Color(1.05, 0.74, 0.30), saturation = 0.9, roughness_scale = 0.7}],
	"flower": ["res://alley/textures/plaster", {tint = Color(0.72, 0.09, 0.08), saturation = 1.0}],
	"leafy": ["res://alley/textures/plaster", {tint = Color(0.17, 0.27, 0.07), saturation = 1.0, moss = 0.6}],
	"ochre": ["res://alley/textures/plaster", {tint = Color(1.02, 0.76, 0.46), saturation = 0.85, moss = 0.06, grime = 0.9}],
	"rose": ["res://alley/textures/plaster", {tint = Color(0.98, 0.66, 0.54), saturation = 0.75, moss = 0.06, grime = 0.9}],
	"sage": ["res://alley/textures/plaster", {tint = Color(0.76, 0.84, 0.68), saturation = 0.7, moss = 0.10, grime = 0.9}],
	"mossy": ["res://alley/textures/rock", {tint = Color(0.62, 0.62, 0.50), saturation = 0.6, moss = 0.95, age = 0.8}],
	"chalk": ["res://alley/textures/rock", {tint = Color(1.75, 1.70, 1.58), saturation = 0.15, moss = 0.10, age = 0.2}],
	"whitewash": ["res://alley/textures/stone", {tint = Color(1.62, 1.58, 1.48), saturation = 0.2, moss = 0.12, age = 0.6}],
	"bloom": ["res://alley/textures/plaster", {tint = Color(0.38, 0.17, 0.48), saturation = 1.0}],
	"shingle": ["res://alley/textures/timber", {tint = Color(0.66, 0.60, 0.53), saturation = 0.35, moss = 0.25, grime = 0.4}],
	"oldwall": ["res://alley/textures/stone", {tint = Color(0.74, 0.71, 0.66), saturation = 0.45, moss = 0.62, age = 1.0}],
	"oldrock": ["res://alley/textures/rock", {tint = Color(0.66, 0.63, 0.58), saturation = 0.45, moss = 0.55, age = 0.9}],
	"feather": ["res://alley/textures/plaster", {tint = Color(0.020, 0.021, 0.026), saturation = 0.3, roughness_scale = 0.55}],
	"cliff": ["res://mountain/textures/cliff", {tint = Color(0.95, 0.93, 0.90), saturation = 0.6, moss = 0.25, age = 0.4}],
	"azure": ["res://inn/textures/linen", {tint = Color(0.095, 0.165, 0.34), saturation = 0.9}],
	"sable": ["res://inn/textures/linen", {tint = Color(0.075, 0.068, 0.072), saturation = 0.5}],
	"deadwood": ["res://alley/textures/timber", {tint = Color(0.78, 0.74, 0.70), saturation = 0.15, moss = 0.05}],
	"oldbark": ["res://wilds/textures/oak", {tint = Color(1.15, 1.02, 0.86), saturation = 0.75, moss = 0.45}],
	"mossbark": ["res://wilds/textures/oak", {tint = Color(0.92, 0.84, 0.70), saturation = 0.7, moss = 0.85}],
	"heartwood": ["res://alley/textures/timber", {tint = Color(0.86, 0.58, 0.36), saturation = 0.7, moss = 0.10}],
	"litter": ["res://forest/textures/litter", {tint = Color(0.56, 0.46, 0.34), saturation = 0.6, moss = 0.35}],
	"mushcap": ["res://alley/textures/plaster", {tint = Color(0.20, 0.33, 0.34), saturation = 0.6, roughness_scale = 0.6}],
	"mushstem": ["res://alley/textures/plaster", {tint = Color(0.72, 0.72, 0.62), saturation = 0.4}],
	"silk": ["res://inn/textures/linen", {tint = Color(0.86, 0.86, 0.80), saturation = 0.1}],
	"rotwood": ["res://wilds/textures/oak", {tint = Color(0.20, 0.17, 0.18), saturation = 0.3, roughness_scale = 0.7}],
	"ooze": ["res://alley/textures/plaster", {tint = Color(0.018, 0.015, 0.022), saturation = 0.3, roughness_scale = 0.12}],
	"brew": ["res://alley/textures/plaster", {tint = Color(0.16, 0.34, 0.06), saturation = 0.9, roughness_scale = 0.2}],
	"mossshingle": ["res://alley/textures/timber", {tint = Color(0.52, 0.50, 0.44), saturation = 0.35, moss = 0.75, grime = 0.3}],
	"bronze": ["res://alley/textures/rock", {tint = Color(0.44, 0.36, 0.20), metal = 0.6, roughness_scale = 0.6, saturation = 0.4, moss = 0.2}],
	"petal": ["res://alley/textures/plaster", {tint = Color(0.94, 0.93, 0.90), saturation = 0.1}],
	"gold_f": ["res://alley/textures/plaster", {tint = Color(0.92, 0.66, 0.12), saturation = 0.9}],
	"wool_red": ["res://inn/textures/linen", {tint = Color(0.42, 0.075, 0.055), saturation = 0.9, sway = 1.0}],
	"wool_blue": ["res://inn/textures/linen", {tint = Color(0.075, 0.17, 0.33), saturation = 0.9, sway = 1.0}],
	"wool_gold": ["res://inn/textures/linen", {tint = Color(0.72, 0.43, 0.08), saturation = 1.0, sway = 1.0}],
	"wool_green": ["res://inn/textures/linen", {tint = Color(0.13, 0.24, 0.10), saturation = 0.9, sway = 1.0}],
	"wool_white": ["res://inn/textures/linen", {tint = Color(0.60, 0.57, 0.50), saturation = 0.5, sway = 1.0}],
	"wool_plum": ["res://inn/textures/linen", {tint = Color(0.24, 0.08, 0.20), saturation = 0.9, sway = 1.0}],
	"sod": ["res://mountain/textures/turf", {tint = Color(0.50, 0.58, 0.24), saturation = 1.0, age = 0.4, moss = 0.4}],
	"roofturf": ["res://mountain/textures/turf", {tint = Color(0.23, 0.30, 0.045), saturation = 1.0, age = 0.0, moss = 0.0}],          # 저장고의 지붕이 된 언덕
	"roofgrass": ["res://mountain/textures/turf", {tint = Color(0.37, 0.40, 0.085), saturation = 1.0, age = 0.0, moss = 0.0}],
	"turf": ["res://mountain/textures/turf", {tint = Color(0.86, 0.80, 0.38), saturation = 0.9, age = 0.5, moss = 0.3}],
	"hay": ["res://alley/textures/plaster", {tint = Color(0.46, 0.44, 0.17), saturation = 1.0, sway = 1.0}],
	"songstone": ["res://alley/textures/rock", {tint = Color(1.05, 0.98, 0.86), saturation = 0.55, moss = 0.45, age = 0.9}],
	"travertine": ["res://alley/textures/rock", {tint = Color(1.02, 0.93, 0.77), saturation = 0.4, moss = 0.05, age = 0.5}],
	"egg": ["res://alley/textures/plaster", {tint = Color(0.92, 0.80, 0.58), saturation = 0.8, roughness_scale = 0.5, age = 0.95}],
	"quill": ["res://alley/textures/plaster", {tint = Color(0.24, 0.15, 0.085), saturation = 0.9, roughness_scale = 0.6}],
	"hide": ["res://alley/textures/plaster", {tint = Color(0.50, 0.36, 0.22), saturation = 0.9, age = 0.9}],
	"stew": ["res://alley/textures/plaster", {tint = Color(0.20, 0.085, 0.03), saturation = 0.9, roughness_scale = 0.25}],
	"turnip": ["res://alley/textures/plaster", {tint = Color(0.80, 0.66, 0.62), saturation = 0.6}],
	"door_red": ["res://alley/textures/plank", {tint = Color(0.44, 0.12, 0.08), saturation = 0.5, grime = 0.4}],
	"dye_red": ["res://alley/textures/plaster", {tint = Color(0.30, 0.03, 0.03), saturation = 0.9, roughness_scale = 0.12}],
	"dye_blue": ["res://alley/textures/plaster", {tint = Color(0.03, 0.07, 0.20), saturation = 0.9, roughness_scale = 0.12}],
	"dye_gold": ["res://alley/textures/plaster", {tint = Color(0.55, 0.30, 0.03), saturation = 0.9, roughness_scale = 0.12}],
	"dye_green": ["res://alley/textures/plaster", {tint = Color(0.05, 0.14, 0.05), saturation = 0.9, roughness_scale = 0.12}],
	"dye_plum": ["res://alley/textures/plaster", {tint = Color(0.14, 0.03, 0.12), saturation = 0.9, roughness_scale = 0.12}],
	"hedgewall": ["res://wilds/textures/hedge", {tint = Color(1.25, 1.25, 1.1)}],
	"moss": ["res://alley/textures/rock", {tint = Color(0.34, 0.40, 0.20), saturation = 0.8, moss = 0.8}],
	"reed": ["res://lower/textures/straw", {tint = Color(0.84, 0.70, 0.44), saturation = 0.75, moss = 0.05, age = 0.5}],
	"peat": ["res://alley/textures/plaster", {tint = Color(0.085, 0.058, 0.038), saturation = 0.8, moss = 0.12, age = 0.9, roughness_scale = 1.1, gloss = 0.25}],
	"mudwet": ["res://alley/textures/plaster", {tint = Color(0.050, 0.036, 0.024), saturation = 0.8, roughness_scale = 0.4, gloss = 0.30}],
	"lilypad": ["res://alley/textures/plaster", {tint = Color(0.16, 0.30, 0.08), saturation = 1.0, roughness_scale = 0.42}],
	"lotuspetal": ["res://alley/textures/plaster", {tint = Color(1.05, 0.52, 0.66), saturation = 0.9, roughness_scale = 0.6}],
	"husk": ["res://alley/textures/plaster", {tint = Color(0.62, 0.44, 0.22), saturation = 0.9, roughness_scale = 0.45}],
	"swandown": ["res://alley/textures/plaster", {tint = Color(1.45, 1.43, 1.38), saturation = 0.05, roughness_scale = 0.9}],
	"swanbill": ["res://alley/textures/plaster", {tint = Color(0.72, 0.20, 0.03), saturation = 1.0, roughness_scale = 0.5}],
	"rosebloom": ["res://alley/textures/plaster", {tint = Color(0.62, 0.06, 0.16), saturation = 1.0}],
	"pumpkin": ["res://alley/textures/plaster", {tint = Color(0.66, 0.21, 0.025), saturation = 1.0, roughness_scale = 0.5}],
	"starstone": ["res://alley/textures/rock", {tint = Color(0.085, 0.09, 0.12), metal = 0.35, roughness_scale = 0.45, saturation = 0.3}],
	"painted_w": ["res://alley/textures/plank", {tint = Color(1.15, 1.06, 0.90), saturation = 0.3, grime = 0.5}],
	"iron": ["res://alley/textures/rock", {tint = Color(0.15, 0.14, 0.135), metal = 0.5, roughness_scale = 0.75, saturation = 0.15}],
}
const SMALL := ["pane", "iron", "gold", "logend", "bark", "dark", "sack", "painted", "flower", "leafy", "cheese", "rug", "clay"]      ## 멀리서는 보이지 않는 것
const NEAR := 620.0              ## 이 안에 들면 세운다
const RIVER := -0.84             ## 낚시꾼의 집 앞을 흐르는 물의 높이
const SAIL_AT := Vector3(0, 10.1, 3.25)
const WHEEL_AT := Vector3(4.55, 0.35, 0)
const PUFFS := {"ironforge": Vector3(-2.9, 8.6, -2.4), "scraphouse": Vector3(2.4, 7.0, -0.5), "smelter": Vector3(0, 8.0, 0), "kiln": Vector3(0, 2.3, 0), "smokehouse": Vector3(0, 4.0, 0), "spring": Vector3(0, 0.2, 0), "limekiln": Vector3(0, 6.6, 0), "shipinn": Vector3(6.0, 12.9, -0.7), "townhigh": Vector3(-2.4, 15.0, 0.5), "beehouse": Vector3(-2.0, 7.4, -0.5)}      ## 연기나 김이 오르는 자리

## 조각을 놓는 자리: [조각, 자리, 앞이 바라보는 쪽(0은 남쪽), 크기, 높이]
static var LAID := {
	"kornau": [KORNAU, [["farmhouse", Vector2(809, -327), -0.10], ["cottage", Vector2(832, -322), -0.12], ["longhouse", Vector2(884, -317), -0.18], ["barn", Vector2(906, -330), 1.35], ["cottage", Vector2(924, -302), -0.2],
		["cottage", Vector2(813, -288), 3.02], ["store", Vector2(830, -279), 2.9], ["longhouse", Vector2(893, -272), 2.95], ["farmhouse", Vector2(872, -254), -1.35], ["barn", Vector2(826, -254), 1.75], ["cottage", Vector2(869, -231), -1.40],
		["store", Vector2(913, -279), 3.0], ["store", Vector2(789, -329), 0.1],
		["trough", Vector2(864.5, -308.5), 0.3], ["wagon", Vector2(838, -293), 0.35], ["wagon", Vector2(893, -328), 1.9], ["shrine", Vector2(849.5, -291.5), 0.8],
		["cottage", Vector2(841, -240), 1.62], ["cottage", Vector2(858, -326), -0.05], ["cottage", Vector2(942, -284), 2.95], ["farmhouse", Vector2(787, -289), 3.0],
		["well", Vector2(853, -309.5), 0.4], ["cart", Vector2(899, -262), 1.1], ["cart", Vector2(817, -315), 2.4]]],
	"mill": [MILL, [["mill", MILL, 0.45], ["store", Vector2(757, -441), 0.6], ["wagon", Vector2(752, -426), 1.2]]],
	"span": [Vector2(1243, -254), [["span", Vector2(1243, -254), 0.0]]],
	"small_bridge": [Vector2(386, -311), [["arch", Vector2(386, -311), 0.0]]],
	"inn": [INN, [["inn", Vector2(1482, -221), 0.0], ["stable", Vector2(1503, -219), -0.35], ["trough", Vector2(1494, -211), 0.1], ["wagon", Vector2(1465, -214), 0.5], ["store", Vector2(1467, -230), 0.4]]],
	"abbey": [ABBEY, [["nave", Vector2(1606, 80), -0.25], ["belfry", Vector2(1590.5, 90), -0.25], ["cloister", Vector2(1606, 98), -0.25], ["cloister", Vector2(1615.5, 93), 1.32]]],
	"quarry": [QUARRY, [["crane", Vector2(1509, -556), 2.3], ["blocks", Vector2(1503, -562), 0.4], ["blocks", Vector2(1514, -549), 1.6], ["cart", Vector2(1508, -547), 0.4], ["hut", Vector2(1519, -541), 0.9]]],
	"shepherd": [SHEPHERD, [["hut", Vector2(640, -563), 0.5], ["fold", Vector2(652, -570), 0.6]]],
	"fisher": [FISHER, [["cabin", Vector2(1072, 172), 0.5], ["jetty", Vector2(1074.5, 211.5), 1.30], ["boat", Vector2(1087.5, 212.8), 1.45]]],
	"gate": [GATE, [["gate", GATE, 0.0], ["wagon", Vector2(2046, -290), 0.1], ["milestone", Vector2(2050, -280.5), 0.0]]],
	"fields": [Vector2(960, -100), [["scarecrow", Vector2(792, -120), 0.6], ["scarecrow", Vector2(905, -190), 2.2], ["scarecrow", Vector2(985, -330), 1.0], ["scarecrow", Vector2(940, 20), 0.2], ["scarecrow", Vector2(1010, -170), 3.0], ["scarecrow", Vector2(720, 60), 1.4]]],
}
const LITE := 66.0          ## 이보다 먼 집은 면 몇 장짜리로 한꺼번에 그린다(MultiMesh)
const SWAP := 27.0          ## 이보다 멀면 단순한 모형으로 바꾼다(모형의 반지름을 더한다)
const FAR := {"reedhall": 1500.0, "fenplaza": 700.0, "fenpump": 1400.0, "pumpsails": 1400.0, "pumpwheel": 300.0, "leanbell": 2200.0, "mistring": 900.0, "snakeden": 700.0, "lotusbed": 320.0, "lotusbed_b": 300.0, "fenlamp": 420.0, "heronry_a": 800.0, "heronry_b": 800.0, "heronry_c": 800.0, "crookwillow": 800.0, "reedhouse_a": 900.0, "reedhouse_b": 900.0, "reedhouse_c": 900.0, "herbhut": 700.0, "mudpool": 420.0, "mudpool_b": 380.0, "egretstand": 260.0, "beaverdam": 500.0, "scorch": 420.0, "knightyard": 620.0, "tentstripe_b": 700.0, "tentstripe_c": 700.0, "castleyard": 420.0, "swan": 260.0, "falcon": 90.0, "castlewall": 2600.0, "castlegate": 2600.0, "castlehall": 3200.0, "castlechapel": 2200.0, "maze": 900.0, "hawktower": 1500.0, "mews": 420.0, "tiltyard": 620.0, "grandstand": 900.0, "tentstripe": 700.0, "crowtower": 1300.0, "ropespan": 1100.0, "oldhall": 1500.0, "oldyard": 2600.0, "lordpave": 420.0, "swanhouse": 620.0, "starstone": 620.0, "antlerpost": 320.0, "skeprow": 320.0, "rosegate": 420.0, "rosebush": 260.0, "rosebush_b": 260.0, "pumpkins": 260.0, "pumpkins_b": 260.0, "scareking": 320.0, "knight_a": 320.0, "knight_b": 320.0, "knight_c": 320.0, "knight_d": 320.0, "plinth": 220.0, "marketboat_a": 320.0, "marketboat_b": 320.0, "marketboat_c": 320.0, "marketfloat": 320.0, "cistern": 420.0, "turtles": 320.0, "lampracks": 220.0, "oldduct": 2200.0, "bigwillow": 420.0, "lograft": 320.0, "poolrocks": 900.0, "deadship": 700.0, "bigspan": 900.0, "islekeep": 1600.0, "quaywalls": 700.0, "townpave": 420.0, "canalspan": 320.0, "cliffwing": 2600.0, "cliffnest": 2600.0, "cliffgate": 2600.0, "windarch": 2600.0, "gianttomb": 1500.0, "giantribs": 1500.0, "terracewalls": 900.0, "griffinnest": 1100.0, "woolhouse": 900.0, "woolhouse_b": 900.0, "woolhigh": 1000.0, "weavehall": 1100.0, "dyerack": 420.0, "dyevats": 160.0, "shearbench": 160.0, "windmast": 420.0, "singstone_a": 700.0, "singstone_b": 700.0, "singstone_c": 700.0, "springrims": 420.0, "bathhouse": 620.0, "wingdeck": 420.0, "giantkitchen": 700.0, "stillbells": 320.0, "echocave": 700.0, "tornmill": 1500.0, "tornsails": 1500.0, "millruin": 200.0, "kitepost": 200.0, "kite_a": 900.0, "kite_b": 900.0, "kite_c": 900.0, "giantbier": 140.0, "pinwheel": 160.0, "motherwood": 2600.0, "motherin": 120.0, "fallen": 420.0, "webgate_a": 260.0, "webgate_b": 260.0, "cocoons": 90.0, "shroom_a": 260.0, "shroom_b": 170.0, "shroom_c": 70.0, "stoneface": 700.0, "treewatch": 1600.0, "witchhut": 380.0, "cauldron": 90.0, "logpile": 300.0, "sawpit": 420.0, "giantstump": 200.0, "loghaul": 220.0, "rottree": 420.0, "rotpool": 120.0, "drownhouse": 700.0, "drownbell": 1500.0, "bloomring": 130.0, "bearbones": 90.0, "mother": 2600.0, "drowned": 1500.0, "highdecks": 620.0, "highbridges": 420.0, "ringhouse": 620.0, "ringhouse_b": 620.0, "ringhouse_c": 620.0, "highhall": 700.0, "keepnorth": 1500.0, "keepwest": 1500.0, "keepsouth": 1500.0, "keepeast": 1300.0, "keepgate": 1500.0, "keepdonjon": 2200.0, "keepchapel": 700.0, "keepyard": 420.0, "soldierbridge": 900.0, "pavilion": 520.0, "warbanner": 420.0, "stakes": 300.0, "mantlet": 260.0, "ballista": 320.0, "trebuchet": 900.0, "shotpile": 220.0, "siegetower": 1200.0, "weaponrack": 140.0, "coldfire": 140.0, "warmine": 380.0, "scraphouse": 560.0, "scraphigh": 620.0, "ironforge": 620.0, "scrapheap": 300.0, "spearfence": 280.0, "swordcairn": 420.0, "oathstone": 420.0, "lonesword": 320.0, "graves": 320.0, "ribs": 240.0, "ogreden": 560.0, "ogrefire": 300.0, "crowtree": 900.0, "shell": 560.0, "coldbeacon": 1100.0, "pave": 420.0, "square": 420.0, "crates": 130.0, "lamp": 220.0, "laundry": 150.0, "stall": 260.0, "townhouse": 620.0, "townhigh": 760.0, "shipinn": 760.0, "netloft": 560.0, "warehouse": 700.0, "customs": 1100.0, "quay": 620.0, "harbourcrane": 760.0, "halls": 560.0, "slipway": 420.0, "riverboat": 420.0, "ferryboat": 260.0, "beacon": 1800.0, "beehouse": 520.0, "hives": 150.0, "swingtree": 260.0, "riverfort": 1100.0, "oldspan": 700.0, "mossring": 300.0, "whitearch": 1100.0, "stack": 1100.0, "limekiln": 520.0, "colossus": 700.0, "greatribs": 560.0, "hunterstand": 420.0, "hermitage": 420.0, "starfall": 320.0, "brokenwain": 320.0, "wreck": 320.0, "hollowlog": 220.0, "coldcamp": 200.0, "waycamp": 260.0, "barrowsword": 180.0, "drywell": 180.0, "fairyring": 120.0, "minehigh": 620.0, "minehouse": 560.0, "smelter": 620.0, "headframe": 620.0, "orecart": 130.0, "adit": 380.0, "chalethigh": 620.0, "chalet": 560.0, "cheesehut": 420.0, "sway": 620.0, "fort": 900.0, "keep": 1100.0, "henge": 560.0, "spire": 1500.0, "den": 300.0, "chapel": 1300.0, "lookout": 900.0, "press": 700.0, "stonehigh": 620.0, "stonehouse": 560.0, "lakehigh": 620.0, "lakehouse": 560.0, "watermill": 620.0, "waterwheel": 420.0, "boathouse": 420.0, "smokehouse": 380.0, "kiln": 300.0, "barrow": 300.0, "cave": 300.0, "border": 200.0, "passcairn": 260.0, "netrack": 170.0, "spring": 200.0, "tent": 200.0, "mill": 2200.0, "sails": 1600.0, "gate": 1500.0, "belfry": 1300.0, "nave": 900.0, "span": 800.0, "inn": 700.0, "barn": 600.0, "farmhouse": 560.0, "longhouse": 560.0, "cottage": 520.0, "store": 420.0, "arch": 420.0, "stable": 380.0, "cabin": 360.0, "cloister": 360.0, "crane": 260.0, "fold": 260.0, "hut": 320.0, "wagon": 150.0, "scarecrow": 190.0, "boat": 160.0, "jetty": 260.0, "blocks": 180.0}

static var pieces := {}          ## 조각: {재질: 모형}
static var solids := {}
static var _looks := {}
static var _soft: Texture2D      ## 연기 한 덩이의 그림

var _set := {}                   # 세운 장소
var _sails: Node3D
var _wheels: Array[Node3D] = []
var _fans: Array[Node3D] = []
var _puffs: Array[CPUParticles3D] = []       # 숯가마와 생선 굽는 집의 연기, 더운 샘의 김
var _spin := 0.6
var _look_wait := 0.0


func _init() -> void:
	for name: String in Wilds.here.plan.laid:      # 남쪽의 장소는 plan.json에 적혀 있다
		var from: Array = Wilds.here.plan.laid[name]
		var some := []
		for one: Array in from[1]:
			some.append([one[0], Vector2(one[1], one[2]), one[3]] + one.slice(4))
		LAID[name] = [Vector2(from[0][0], from[0][1]), some]
	for one: Array in NorthLand.CARTS:
		LAID[one[1]][1].append(["wagon", one[0], 0.6])
	LAID["lake_bridge"] = [Vector2(936, 796), [["span", Vector2(936, 796), 0.0]]]


static func gather() -> void:
	if not pieces.is_empty():
		return
	for file: String in [MODEL, SOUTH, NORTH, WHITE, WAR, WOOD, WIND, RIVERSIDE, LORD, REED, HIDDEN, WildThings.MODEL, MountainThings.MODEL]:
		var all: Node = load(file).instantiate()
		for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			var name := String(node.name).split("__")
			if name[1] != "solid":
				pieces.get_or_add(name[0], {})[name[1]] = node.mesh
			elif not solids.has(name[0]):
				var shape: ConcavePolygonShape3D = node.mesh.create_trimesh_shape()
				shape.backface_collision = true
				solids[name[0]] = shape
		all.free()
	pieces["tornmill"] = pieces.mill          # 찢긴 풍차는 몸은 같고 날개만 다르다
	solids["tornmill"] = solids.mill
	for name: String in pieces.keys():
		if name.begins_with("mill~"):
			pieces["tornmill" + name.trim_prefix("mill")] = pieces[name]


static func look(stuff: String) -> Material:
	if _looks.has(stuff):
		return _looks[stuff]
	var made: ShaderMaterial
	if stuff == "pool":
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/lake.gdshader")
	elif stuff == "bigleaf":          # 어미 나무의 잎. 숲의 나무와 같은 잎이다
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/leaf.gdshader")
		made.set_shader_parameter("albedo_tex", load(Wilds.FOLDER + "textures/canopy.webp"))
		made.set_shader_parameter("twig_tex", load("res://weather/textures/twigs.webp"))
		made.set_shader_parameter("detail_tex", load(Wilds.FOLDER + "textures/canopy_n.webp"))
		made.set_shader_parameter("tint", Vector3(1.10, 1.0, 0.86))
		made.set_shader_parameter("ambient", 2.7)
	elif stuff == "willow":          # 물가로 늘어진 버들잎
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/leaf.gdshader")
		made.set_shader_parameter("albedo_tex", load(Wilds.FOLDER + "textures/willow.webp"))
		made.set_shader_parameter("twig_tex", load("res://weather/textures/twigs.webp"))
		made.set_shader_parameter("tint", Vector3(0.92, 0.88, 0.80))
		made.set_shader_parameter("ambient", 1.25)
		made.set_shader_parameter("translucency", 0.35)
		made.set_shader_parameter("sway", 0.16)
		made.set_shader_parameter("card_fade", 0.10)
	elif stuff == "hedge":          # 네모지게 다듬은 산울타리와 들장미의 잎. 겨울에도 지지 않는다
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/leaf.gdshader")
		made.set_shader_parameter("albedo_tex", load(Wilds.FOLDER + "textures/canopy.webp"))
		made.set_shader_parameter("twig_tex", load("res://weather/textures/twigs.webp"))
		made.set_shader_parameter("detail_tex", load(Wilds.FOLDER + "textures/canopy_n.webp"))
		made.set_shader_parameter("tint", Vector3(0.64, 0.66, 0.52))
		made.set_shader_parameter("ambient", 1.6)
		made.set_shader_parameter("falls", 0.0)
		made.set_shader_parameter("sway", 0.02)
		made.set_shader_parameter("card_fade", 0.10)
	elif stuff in ["glowpaper", "stillwater"]:          # 종이 등불, 땅 밑의 고인 물
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/%s.gdshader" % stuff)
	elif stuff == "web":
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/web.gdshader")
		made.set_shader_parameter("albedo_tex", load(Wilds.FOLDER + "textures/web.webp"))
	elif stuff in ["pane", "flag"]:
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/%s.gdshader" % {"pane": "pane", "flag": "cloth"}[stuff])
		if stuff == "flag":
			made.set_shader_parameter("weave", load("res://inn/textures/linen.webp"))
	elif stuff in ["ember", "rune", "glint"]:          # 스스로 빛나는 것: 화덕의 불, 선돌의 옛 글자
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/glow.gdshader")
		made.set_shader_parameter("hot", 1.0 if stuff == "ember" else 0.0)
		made.set_shader_parameter("dawn", 0.42 if stuff == "glint" else 0.05)
	elif LOOKS.has(stuff):
		made = ShaderMaterial.new()
		made.shader = load(Wilds.FOLDER + "shaders/places.gdshader")
		made.set_shader_parameter("albedo_tex", load(LOOKS[stuff][0] + ".webp"))
		made.set_shader_parameter("detail_tex", load(LOOKS[stuff][0] + "_n.webp"))
		for key: String in LOOKS[stuff][1]:
			var value: Variant = LOOKS[stuff][1][key]
			made.set_shader_parameter(key, Vector3(value.r, value.g, value.b) if value is Color else value)
	else:
		var from: Dictionary = WildThings.LOOKS if WildThings.LOOKS.has(stuff) else MountainThings.LOOKS
		made = HouseModel.material(("wild_" if WildThings.LOOKS.has(stuff) else "mountain_") + stuff, from[stuff][0], from[stuff][1])
	_looks[stuff] = made
	return made


## 장소 하나를 세운다
func _raise(name: String) -> void:
	gather()
	var root := Node3D.new()
	root.name = name.capitalize()
	var body := StaticBody3D.new()
	root.add_child(body)
	for one: Array in LAID[name][1]:
		var spot: Vector2 = one[1]
		var at := Transform3D(Basis(Vector3.UP, one[2]), Wilds.on(spot.x, spot.y))
		if one[0] in ["span", "arch", "sway"]:
			at = _bridge(one[0], spot)
		elif one.size() > 4:                 # 높이를 정해 둔 것(하얀 절벽과 나루의 부두, 배, 요새)
			at.origin.y = one[4]
		elif one.size() > 3:                 # 물가의 것은 물에서 높이를 잰다
			at.origin.y = Wilds.here.plan.mere[3] + {"boat": -0.12, "jetty": 0.0}.get(one[0], 0.0)
		elif one[0] == "jetty":
			at.origin.y = RIVER
		elif one[0] == "boat":
			at.origin.y = RIVER - 0.12
		root.add_child(_piece(one[0], at, body))
		if one[0] == "mill":
			_sails = _piece("sails", at * Transform3D(Basis(), SAIL_AT), body)
			root.add_child(_sails)
		if one[0] == "watermill":
			var wheel := _piece("waterwheel", at * Transform3D(Basis(), WHEEL_AT), body)
			root.add_child(wheel)
			_wheels.append(wheel)
		if one[0] == "fenpump":          # 물 푸는 풍차: 날개와, 물을 퍼 올리는 바퀴
			var fan := _piece("pumpsails", at * Transform3D(Basis(Vector3.BACK, at.origin.x), Vector3(0, 7.3, 2.85)), body)
			var scoop := _piece("pumpwheel", at * Transform3D(Basis(), Vector3(-3.05, 1.35, 0)), body)
			root.add_child(fan)
			root.add_child(scoop)
			_fans.append(fan)
			_wheels.append(scoop)
		if PUFFS.has(one[0]):
			var puff := _puff(one[0] == "spring")
			puff.position = at * (PUFFS[one[0]] as Vector3)
			root.add_child(puff)
			puff.set_meta("color", puff.color)
			_puffs.append(puff)
	_crowd(root, LAID[name][1])
	add_child(root)
	_set[name] = root


## 다리는 길의 방향과 높이에 맞춘다
static func _bridge(piece: String, spot: Vector2) -> Transform3D:
	if piece == "sway":          # 흔들다리는 동서로 곧고, 양 끝의 바닥은 길과 같다(north.py의 DECK)
		return Transform3D(Basis(), Wilds.on(spot.x - 23.6, spot.y) * Vector3(0, 1, 0) + Vector3(spot.x, 0.02, spot.y))
	var line: Array = Wilds.here.plan.ways[&"silver" if spot.y < -900.0 else &"lakeroad" if spot.y > 300.0 else &"king"]
	var best := 0
	for i in range(0, line.size(), 3):
		if Vector2(line[i] - spot.x, line[i + 2] - spot.y).length() < Vector2(line[best] - spot.x, line[best + 2] - spot.y).length():
			best = i
	var way := Vector2(line[best + 9] - line[best - 9], line[best + 11] - line[best - 7])
	return Transform3D(Basis(Vector3.UP, -way.angle()), Vector3(line[best], line[best + 1] + 0.02, line[best + 2]))


## 숯가마와 생선 굽는 집의 연기, 더운 샘의 김
static func _puff(steam: bool) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.amount = 16
	puff.lifetime = 5.0 if steam else 9.0
	puff.preprocess = 9.0
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 2.4 if steam else 0.25
	puff.direction = Vector3(0.25, 1, 0.1)
	puff.spread = 12.0
	puff.gravity = Vector3(0.10, 0.05, 0.03)
	puff.initial_velocity_min = 0.25 if steam else 0.6
	puff.initial_velocity_max = 0.5 if steam else 0.9
	puff.scale_amount_min = 1.4
	puff.scale_amount_max = 2.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.6))
	puff.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.2, 1.0]
	fade.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 0.20 if steam else 0.30), Color(1, 1, 1, 0)]
	puff.color_ramp = fade
	puff.color = Color(0.92, 0.95, 0.97) if steam else Color(0.50, 0.50, 0.52)
	var card := QuadMesh.new()
	card.size = Vector2(1.5, 1.5)
	var look_ := StandardMaterial3D.new()
	look_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look_.vertex_color_use_as_albedo = true
	look_.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if _soft == null:
		_soft = EnvoyLand._puff()
	look_.albedo_texture = _soft
	card.material = look_
	puff.mesh = card
	puff.visibility_range_end = 260.0
	return puff


## 이 장소의 집을 조각과 재질마다 모아 한 번에 그린다. 아주 단순한 모형이라 가까운 집의 속에 숨는다
func _crowd(root: Node3D, laid: Array) -> void:
	var some := {}
	for one: Array in laid:
		var piece: String = one[0].get_slice(":", 0)
		if not pieces.has(piece + "~lite"):
			continue
		var at := Transform3D(Basis(Vector3.UP, one[2]).scaled(Vector3(0.985, 0.985, 0.985)), Wilds.on(one[1].x, one[1].y))
		if one.size() > 4:
			at.origin.y = one[4]
		for stuff: String in pieces[piece + "~lite"]:
			var paint: String = one[0].get_slice(":", 1) if ":" in one[0] and stuff in ["white", "plaster"] else stuff
			some.get_or_add([piece, stuff, paint], []).append(at)
	for key: Array in some:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = pieces[key[0] + "~lite"][key[1]]
		many.instance_count = some[key].size()
		for i in some[key].size():
			many.set_instance_transform(i, some[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = look(key[2])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 900.0
		root.add_child(node)


static func _piece(piece: String, at: Transform3D, body: StaticBody3D) -> Node3D:
	var root := Node3D.new()
	root.transform = at
	var tint := piece.get_slice(":", 1) if ":" in piece else ""          # "townhouse:rose"는 같은 집을 다른 빛깔로 칠한 것
	piece = piece.get_slice(":", 0)
	var upto: float = FAR.get(piece, 110.0)
	if pieces.has(piece + "~lite"):          # 더 멀어지면 _crowd가 한꺼번에 그린다
		upto = LITE
	for far: bool in ([false, true] if pieces.has(piece + "~far") else [false]):          # 멀리서는 모서리와 기왓골을 접은 모형으로 바꾼다(white_places.py의 afar)
		var parts: Dictionary = pieces[piece + "~far"] if far else pieces[piece]
		for name_: String in parts:
			var stuff := name_.get_slice("~", 0)          # "rock~13"은 긴 것을 토막 낸 것
			var node := MeshInstance3D.new()
			node.mesh = parts[name_]
			node.material_override = look(tint if tint and stuff in ["white", "plaster", "canvas"] else stuff)
			node.visibility_range_end = minf(upto, 130.0) if stuff in SMALL and stuff != "pane" else upto
			if pieces.has(piece + "~far"):
				var box: AABB = node.mesh.get_aabb()
				var turn_ := SWAP + 0.5 * maxf(box.size.x, box.size.z) if not pieces.has(piece + "~lite") else 25.0
				if far:
					node.visibility_range_begin = turn_
					if stuff in ["iron", "rope", "logend", "bark", "flower", "leafy", "bloom", "dark"] and piece not in ["harbourcrane", "quay"]:
						node.visibility_range_end = turn_ + 55.0
				else:
					node.visibility_range_end = turn_
			if stuff in ["pane", "gold", "iron", "logend", "dark", "ground", "sack", "web", "glint", "petal", "gold_f", "glowpaper", "stillwater"] or piece == "motherin":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif piece in PLAIN_SHADE or pieces.has(piece + "~lite"):          # 가까운 집의 그림자는 접은 모형으로 드리운다(삼각형이 다섯 배 적다)
				if far:
					var shade := MeshInstance3D.new()
					shade.mesh = node.mesh
					shade.material_override = node.material_override
					shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					shade.visibility_range_end = node.visibility_range_begin
					root.add_child(shade)
				else:
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(node)
	if solids.has(piece):
		var shape := CollisionShape3D.new()
		shape.shape = solids[piece]
		shape.transform = at
		body.add_child(shape)
	return root


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	if is_instance_valid(_sails):
		_spin = move_toward(_spin, 0.55 + 0.5 * Weather.rain, delta * 0.1)
		_sails.rotate_object_local(Vector3.BACK, -_spin * delta)
	for wheel in _wheels:
		if is_instance_valid(wheel):
			wheel.rotate_object_local(Vector3.RIGHT, delta * 0.42)
	for fan in _fans:
		if is_instance_valid(fan):
			fan.rotate_object_local(Vector3.BACK, -delta * (0.62 + 0.5 * Weather.rain))
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.4
	_wheels = _wheels.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	_fans = _fans.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	_puffs = _puffs.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	for puff in _puffs:              # 밤에는 연기도 어둡다
		var plain: Color = puff.get_meta("color")
		puff.color = plain * Color(1, 1, 1) * lerpf(1.0, 0.10, Day.night)
		puff.color.a = 1.0
	var flat := Vector2(camera.global_position.x, camera.global_position.z)
	var names := LAID.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return flat.distance_squared_to(LAID[a][0]) < flat.distance_squared_to(LAID[b][0]))
	for name: String in names:
		var away := flat.distance_to(LAID[name][0])
		var reach: float = maxf(NEAR, FAR.get(name, 0.0))
		if away < reach and not _set.has(name):
			_raise(name)
			_look_wait = 0.0
			return
		if away > reach + 120.0 and _set.has(name):
			_set[name].queue_free()
			_set.erase(name)
