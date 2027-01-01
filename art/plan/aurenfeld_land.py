"""아우렌펠트 전체(319km2)의 지형. gv python aurenfeld_land.py shape | paint <그림>
나라의 경계와 바닷가는 world_plan.py(world.npz)를, 첫 출시 땅의 산과 강은 first_land.py를 그대로 이어받는다. 자리는 큰 도시에서 잰 km, 높이는 m.
산줄기, 강, 호수, 고장, 마을 터를 여기서 손으로 정하고, 물이 깎는 셈(carve.py)이 골짜기를 낸다."""
import os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + "/../wilds", HERE + "/../mountain"]; os.environ.setdefault("OUT_DIR", "/root/build"); os.environ.setdefault("NUMBA_NUM_THREADS", "4")
import first_land as F
from carve import carve_wide
from first_land import curve, np, nd, fbm, smooth, bell, far, river, full, Image, ImageDraw, ImageFont, OUT

X0, X1, Z0, Z1 = -13.6, 11.8, -9.8, 12.6                      # 그림의 네모(km)
SEA = -30.
U = lambda *l: [(a * 1000 - 10, b * 1000 - 148, *r) for a, b, *r in l]          # km에서 게임의 m로
def wind(l, amp, wave, seed, keep=()):
    """강을 굽이치게 한다. keep에 든 z의 사이(첫 출시 땅)는 그대로 둔다"""
    q = curve([p[:2] for p in l], 2.)[::20]; a = np.array(l, float); k = [int(np.argmin(np.hypot(*(q - p[:2]).T))) for p in a]; y = np.interp(np.arange(len(q)), k, a[:, 2]); t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; s = np.arange(len(q)) * 40.
    e = np.minimum(1, np.minimum(s, s[-1] - s) / wave); o = amp * e * np.clip(2.6 * fbm(s / wave + seed, s * 0 + seed * 1.7, 830 + seed, 2), -1.2, 1.2)
    for lo, hi in keep: o = o * smooth(0, 500, np.maximum(lo - q[:, 1], q[:, 1] - hi))
    q = q + np.stack([-t[:, 1], t[:, 0]], -1) * o[:, None]; return [(*p, v) for p, v in zip(q[::4], y[::4])]


# ---- 물길: 첫 출시 땅의 강을 위아래로 잇는다
BIG = U((-1.75, -10.6, 27), (-1.7, -9.3, 24.5), (-1.0, -8.2, 21.5), (-.1, -7.2, 18.5), (-.05, -6.3, 16), (-.6, -5.5, 13.5), (-1.4, -4.8, 11), (-2.2, -4.1, 9), (-2.55, -3.2, 7), (-2.45, -2.5, 5)) + F.BIG[:-1] + U((-4.6, 3.35, -16.6), (-5.0, 4.1, -18), (-5.9, 5.3, -20.5), (-6.6, 6.6, -23), (-7.4, 8, -25.5), (-8.4, 9.7, -28), (-11, 12, -30))
AUREN = F.AUREN2[-6:-1] + U((1.42, 4.9, -15.8), (1.5, 5.3, -16.6), (1.1, 6.2, -18.5), (1.3, 7, -20.4), (1.95, 8, -23.4), (2.25, 9, -26.4), (2.15, 10.0, -29.2), (2.1, 11.3, -30))
RIVERS = dict(caelum=(U((3.4, -4.1, 21), (2.6, -3.95, 19.4), (1, -4.25, 16), (-.6, -4.2, 13), (-1.75, -4.5, 10.3)), 20), willow=(U((-7.0, -3.05, 33), (-6.8, -1.9, 22), (-7.35, -.6, 14), (-6.6, .7, 6), (-7.0, 1.9, -2), (-6.1, 3.0, -10), (-5.35, 4.45, -18.6)), 13), moss=(U((-10.3, -4.4, 74), (-11.0, -3.0, 50), (-10.6, -1.4, 34), (-11.3, .2, 24), (-10.7, 1.7, 16), (-11.3, 3.2, 8), (-11.0, 4.9, 1), (-12.0, 7.4, -12), (-13.2, 10.4, -30)), 11),
              dawn=(U((9.0, 4.4, 120), (8.0, 5.2, 66), (6.9, 5.7, 40), (6.2, 6.6, 24), (5.2, 7.5, 6), (4.9, 8.6, -12), (4.1, 9.4, -24), (4.0, 10.6, -30)), 13), copper=(U((7.3, 1.2, 84), (6.1, 2.1, 52), (5.2, 2.7, 38), (4.3, 3.5, 24), (3.5, 4.7, 8), (2.4, 5.4, -8), (1.2, 6.05, -18)), 11), thorn=(U((-3.2, 5.9, 26), (-2.5, 7.1, 10), (-2.9, 8.5, -4), (-2.1, 9.8, -17), (-1.9, 11.0, -27), (-1.9, 12.2, -30)), 9),
              north=(U((-6.6, -8.0, 74), (-5.3, -7.1, 52), (-5.1, -5.8, 38), (-4.0, -4.9, 24), (-3.3, -3.9, 13), (-2.5, -3.35, 7.4)), 9))
BIG = wind(BIG, 210, 900, 1, [(-1810, 2830)]); AUREN = wind(AUREN, 190, 800, 2, [(0, 4222)]); RIVERS = {k: (wind(l, 170 if w > 11 else 130, 620 if w > 11 else 480, 3 + i), w) for i, (k, (l, w)) in enumerate(RIVERS.items())}
LAKES = [(-7.1, -3.45, .46, 33.), (-6.15, -4.15, .30, 38.), (-8.05, -4.05, .27, 42.), (-7.2, -4.75, .24, 45.), (-5.95, -3.0, .20, 34.), (-8.5, -3.1, .22, 46.), (-6.7, -5.5, .26, 52.), (7.35, 8.0, .40, 62.), (.75, -3.05, .27, 118.), (5.75, 9.35, .30, -28.6), (-10.0, 2.55, .22, 20.), (9.9, 6.0, .20, 210.)]
# ---- 산줄기: 자리, 폭(km), 세기
RIDGES = [([(-1.6, -2.15), (-.6, -2.35), (.6, -2.3), (1.9, -2.45), (3.2, -2.3), (4.8, -2.5), (6.6, -2.4), (8.6, -2.0)], .55, 2.6), ([(.2, -2.4), (.1, -3.3)], .3, 1.0), ([(1.6, -2.4), (1.7, -3.4)], .3, 1.1), ([(2.6, -2.2), (2.75, -1.0), (2.6, .1)], .38, 1.3),          # 설산과 그 갈래, 동쪽 관문의 산
          ([(8.6, 2.6), (9.2, 4.0), (9.75, 5.2), (9.5, 6.6), (10.1, 7.9), (9.9, 9.2), (10.7, 10.6)], .62, 2.7), ([(9.5, 6.6), (8.6, 6.8), (8.0, 7.3)], .34, 1.3), ([(9.2, 4.0), (8.2, 3.9), (7.3, 4.5)], .32, 1.1), ([(9.9, 9.2), (9.0, 9.0), (8.4, 9.7)], .3, 1.0), ([(9.75, 5.2), (10.8, 5.7)], .4, 1.2),          # 해 뜨는 산맥
          ([(-7.2, -9.0), (-8.2, -7.6), (-9.0, -6.2), (-10.2, -5.2), (-11.4, -3.6)], .6, 1.35), ([(-8.2, -7.6), (-7.0, -6.8)], .32, .8), ([(-10.2, -5.2), (-9.4, -4.2)], .32, .75),          # 실바렌 숲가의 등줄기
          ([(-6.0, -8.3), (-4.6, -7.4), (-3.4, -6.7), (-2.0, -6.6)], .5, .95), ([(-3.4, -6.7), (-3.2, -5.6)], .3, .6), ([(-2.0, -6.6), (-1.5, -5.7)], .26, .6),          # 선돌 고원과 국경의 언덕
          ([(-13.0, 3.6), (-11.8, 4.5), (-10.3, 4.1), (-8.9, 3.5), (-7.6, 4.3), (-6.9, 5.4)], .36, .8), ([(-8.9, 3.5), (-8.6, 2.3), (-9.0, 1.2)], .3, .6),          # 벨마레와의 경계
          ([(-4.4, 5.4), (-3.9, 6.6), (-3.7, 8.0), (-4.2, 9.4)], .45, .85), ([(-1.3, 5.2), (-.7, 6.6), (-.9, 8.0), (-.2, 9.3)], .42, .7), ([(-3.6, 11.3), (-2.4, 11.0), (-.9, 10.8), (.2, 10.75)], .22, 1.1),          # 돌담 언덕, 가시나무 숲, 갈매기 절벽
          ([(3.0, 1.2), (3.3, 2.6), (2.7, 3.8)], .34, .6), ([(3.4, 6.3), (3.2, 7.6), (3.5, 8.7)], .32, .65), ([(6.2, 1.0), (6.9, 2.2), (6.6, 3.4)], .4, .8), ([(-4.7, -2.7), (-4.4, -1.4), (-4.8, -.2)], .36, .55), ([(-8.6, -2.2), (-9.3, -.8)], .34, .45)]
PASSES = [(9.55, 5.5, .55), (10.4, 5.6, .45), (-9.0, 3.5, .35), (2.6, -.1, .3), (-9.1, -5.7, .35), (-1.2, -6.9, .4)]          # 고개: 산줄기가 낮아져 큰길이 넘는다
RING = (7.35, 8.0, .62)                                        # 별이 떨어진 자리의 둥근 둑
# ---- 고장: 이름, 씨앗, 풀빛, 나뭇빛, 숲의 짙기
G, DK = (178, 176, 112), (74, 102, 68)
FIRST = {"나루": ([(1.2, 2.1), (1.75, 2.15), (.45, 2.2), (1.0, 2.65), (1.1, 1.6), (.8, -.1), (.5, -.95), (1.65, -1.0), (.8, .8), (1.5, .85)], (178, 176, 112), DK, .5), "들": ([(.7, 3.45), (1.7, 3.55), (1.0, 4.05)], (172, 160, 120), DK, .4), "고목 숲": ([(-.52, .97), (-.9, 1.6), (-.15, 1.65)], (150, 160, 104), (46, 78, 62), 1.), "바람 언덕": ([(-.56, 2.71), (-.4, 3.55), (-.9, 3.95)], (182, 182, 112), DK, .38), "강가": ([(-1.56, -.1), (-1.5, .85), (-1.7, 1.65)], (196, 182, 112), DK, .42), "영주": ([(-3.3, .77), (-3.4, 1.65)], (190, 182, 110), DK, .35), "갈대밭": ([(-1.9, 2.7), (-2.1, 3.55)], (166, 170, 120), (92, 116, 78), .3),
         "붉은 고원": ([(-3.35, 3.45), (-3.0, 4.05)], (172, 114, 92), (112, 104, 70), .16), "단풍 산": ([(-3.05, -.9), (-3.5, -1.35), (-2.5, -1.35)], (182, 160, 104), (192, 94, 48), .85), "회색 산": ([(-.76, -1.03), (-1.1, -.55)], (170, 170, 122), DK, .5)}          # 첫 출시 땅 안의 고장(first_land.py)의 빛깔
LANDS = {**{k: ("첫 출시 땅", *v) for k, v in FIRST.items()},
         2: ("은빛 여울", [(-3.2, -3.2), (-2.0, -4.4)], (164, 178, 112), (92, 124, 72), .4), 3: ("선돌 고원", [(-4.7, -6.5), (-3.2, -6.2)], (176, 168, 126), (96, 110, 78), .18), 4: ("무쇠 언덕", [(-1.3, -6.1), (.1, -5.1)], (166, 156, 126), (82, 98, 72), .4), 5: ("설산 뒤편", [(.6, -3.2), (2.0, -3.4)], (164, 170, 138), (58, 84, 74), .6), 6: ("낙엽송 숲", [(-8.0, -6.7), (-9.3, -5.2)], (168, 168, 104), (170, 144, 58), .85), 7: ("일곱 호수", [(-7.0, -4.0), (-5.6, -4.6)], (150, 174, 110), (76, 116, 76), .45),
         8: ("서쪽 큰 들", [(-6.6, .1), (-5.4, 1.2), (-7.9, -.9)], (214, 188, 108), (98, 118, 66), .12), 9: ("이끼 샘 숲", [(-11.1, -1.6), (-10.4, -3.0)], (138, 160, 98), (52, 88, 60), .95), 10: ("해바라기 언덕", [(-10.3, 1.7), (-12.0, 1.4)], (222, 194, 88), (100, 118, 62), .16), 11: ("하얀 담 언덕", [(-8.7, 2.7), (-7.6, 3.4)], (194, 184, 128), (70, 98, 62), .28), 12: ("버들 강가", [(-5.5, 3.7), (-5.0, 5.2)], (158, 178, 108), (128, 148, 84), .42),
         13: ("돌담 언덕", [(-3.6, 7.0), (-3.4, 8.8)], (160, 180, 106), (82, 112, 70), .2), 14: ("가시나무 숲", [(-.8, 6.5), (-.6, 8.2)], (134, 140, 104), (58, 72, 60), 1.), 15: ("사과꽃 골짜기", [(1.9, 7.1), (2.6, 5.9)], (172, 184, 114), (206, 164, 160), .42), 16: ("강어귀", [(2.0, 9.5), (.9, 9.6)], (176, 180, 122), (96, 122, 78), .16), 17: ("갈매기 절벽", [(-2.5, 10.8), (-1.2, 10.6)], (170, 180, 118), (90, 116, 74), .1), 18: ("모래 언덕 바닷가", [(4.6, 9.3), (5.6, 9.9)], (222, 204, 156), (118, 128, 86), .14),
         19: ("솔숲 만", [(8.0, 10.8), (7.0, 10.6)], (186, 178, 122), (62, 100, 78), .75), 20: ("말 떼의 들", [(4.4, 1.7), (3.6, .6)], (196, 188, 110), (98, 118, 68), .1), 21: ("기둥 들판", [(4.4, 5.2), (3.2, 4.4)], (186, 176, 124), (100, 114, 74), .2), 22: ("구리 언덕", [(6.7, 2.3), (7.2, 3.4)], (190, 156, 108), (108, 112, 66), .3), 23: ("해 뜨는 산맥", [(9.4, 6.0), (8.6, 4.8)], (172, 164, 124), (66, 92, 70), .6), 24: ("별 떨어진 호수", [(7.2, 7.8), (6.2, 7.2)], (160, 172, 126), (80, 104, 96), .5), 25: ("마른 골짜기", [(9.6, 10.2), (10.6, 11.4)], (212, 166, 112), (126, 122, 74), .06)}
NAME_AT = {"나루": (-1.0, 1.75), 23: (9.3, 6.9), 5: (1.5, -3.55), 9: (-11.2, -2.5), 16: (.55, 9.35), 25: (9.7, 10.75), 4: (-.75, -5.35), 24: (6.75, 7.05), 13: (-3.5, 7.75), 8: (-7.0, -.75), 17: (-2.7, 10.35), 2: (-3.5, -2.55), 14: (-.7, 7.25), 21: (4.5, 5.75), 20: (4.6, .95), 7: (-7.0, -5.1), 22: (6.6, 3.0), 11: (-8.55, 2.1), 12: (-5.1, 5.7), 6: (-8.1, -5.9), 3: (-4.4, -7.05), 10: (-11.5, 1.0), 15: (2.7, 7.6), 18: (5.1, 8.75), 19: (8.2, 10.35)}
TOWNS = [(-3.1, -3.45, "여울목", 1), (-4.5, -6.35, "돌고리 마을", 1), (-1.35, -5.75, "국경 요새", 1), (-.55, -3.55, "얼음물 마을", 1), (-7.6, -6.5, "숯가마 마을", 1), (-6.65, -4.05, "물 위 마을", 1), (-6.75, .15, "서쪽 곡식 도시", 3), (-11.05, -1.75, "사냥꾼 마을", 1), (-10.35, 1.45, "해바라기 마을", 1), (-8.35, 2.75, "하얀 담 마을", 1), (-5.55, 3.75, "뗏목 마을", 1), (-3.3, 7.1, "돌담 마을", 1), (1.75, 7.2, "사과 마을", 1), (2.05, 9.7, "아우렌 항구", 3), (-1.75, 11.0, "갈매기 어촌", 1), (5.2, 9.05, "소금 마을", 1), (7.15, 11.1, "진주 마을", 1), (4.35, 1.75, "말 시장", 2), (4.2, 5.05, "발굴 야영지", 1), (6.35, 2.2, "구리 마을", 1), (7.75, 5.25, "고개 마을", 1), (6.55, 7.45, "별 보는 마을", 1), (9.2, 9.9, "대상 쉼터", 1)]
OLD = [(0, 0, "큰 도시", 3), (1.2, 2.09, "나루 읍", 1), (-1.55, -.09, "다리 도시", 2), (-3.29, .77, "영주의 성", 1), (-.51, .97, "나무 위 마을", 1), (-.55, 2.71, "양털 마을", 1), (-1.89, 2.71, "갈대 배 마을", 1), (-3.34, 3.45, "황야의 우물", 1), (-3.04, -.9, "단풍 마을", 1), (.866, -.152, "", 1), (1.02, 4.05, "쇠쟁기 마을", 1)]
SPOTS = [(-2.05, -4.75, "두 강의 탑"), (-3.0, -6.0, "거인의 의자"), (1.05, -3.2, "얼음 호수"), (-9.0, -5.7, "실바렌의 문"), (-8.05, -4.35, "가라앉은 종탑"), (-8.3, -1.0, "풍차 열둘"), (-11.9, 2.2, "해시계 언덕"), (-9.1, 3.45, "벨마레 관문"), (-6.0, 5.45, "강섬의 성"), (-4.1, 9.0, "양치기의 돌집"), (-.75, 6.35, "잠든 성"), (3.15, 10.0, "항구 등대"), (-3.2, 11.45, "난파선 바위"), (4.6, 9.95, "모래에 묻힌 배"), (3.55, 4.75, "옛 나라의 기둥"), (5.3, 3.2, "야생마의 물가"), (9.9, 7.3, "용의 등뼈"), (10.5, 11.2, "붉은 아치"), (-6.2, -8.1, "바람의 틈")]


def km(x, z): return (x + 10) / 1000, (z + 148) / 1000


def nations(x, z):
    """나라의 경계까지의 거리(km, 안쪽이 양수)와 바닷가까지의 거리(안쪽이 양수)"""
    w = np.load(f"{OUT}/world.npz", allow_pickle=True); k = float(w["KM"]); ax, ay = w["A"]; a, b = km(x, z); au = w["WHO"] == list(w["keys"]).index("aurenfeld"); sea = w["WHO"] < 0
    d = (nd.distance_transform_edt(au | sea) - nd.distance_transform_edt(~(au | sea))) * k; s = (nd.distance_transform_edt(~sea) - nd.distance_transform_edt(sea)) * k
    n = .16 * fbm(x * .0011, z * .0011, 801, 5); n2 = .13 * fbm(x * .0016, z * .0016, 802, 5); q = [(b + ay) / k, (a + ax) / k]; return nd.map_coordinates(nd.gaussian_filter(d, 1.5), q, order=1) + n, nd.map_coordinates(nd.gaussian_filter(s, 1.2), q, order=1) + n2


def made(x, z):
    """이미 지은 땅에서 그대로 두는 데(m 안쪽). 세상의 끝을 가리던 언덕 벽은 남쪽과 동쪽, 서쪽에서 헐어 낸다"""
    n = fbm(x * .003, z * .003, 978, 4) * 1.6; south, east = 4222 - 190 - 150 * n, 2144 - 170 - 150 * n
    return np.maximum.reduce([np.minimum.reduce([np.where((x < 62) & (z > -312) & (z < 118), x - 74, x - F.west(z) + 60 * smooth(-360, -312, z) * smooth(165, 118, z)), east - x, south - z, z + 1700 - 130 * n]), *(np.minimum(r + 26 * n - np.hypot(x - a, z - b), 90) for a, b, r in KEEP)]).clip(None, np.where((z > 30) & (z < 400) & (x < 400), np.maximum.reduce([x - 90 + 5 * n, (66 - z) * 8, z - 150 + 20 * n]), 999))          # 마을의 밭 너머는 옛 벌판이 땅 밑에 묻어 둔 구덩이라 나라의 땅으로 덮는다


KEEP = [(1932, 930, 130), (878, -1738, 80), (1953, -1449, 75), (1398, 3930, 65), (333, 3963, 65)]          # 벽 곁에 지어 둔 곳(동쪽 관문, 망루, 무덤들)은 둘레까지 그대로 둔다


def rise():
    """솟는 세기와 바닷가, 경계까지의 거리. 부드러운 것이라 64m 칸으로 재고 촘촘한 칸에서는 늘려 읽는다"""
    x, z = np.meshgrid(np.arange(X0 * 1000, X1 * 1000 + 65, 64.), np.arange(Z0 * 1000, Z1 * 1000 + 65, 64.)); a, b = km(x, z); base, n = F.uplift(x, z); nat, sea = nations(x, z)
    wa, wb = a + .17 * n + .55 * fbm(x * .0008, z * .0008, 851, 4), b + .17 * fbm(x * .0026, z * .0026, 953, 4) + .55 * fbm(x * .0008, z * .0008, 852, 4); rough = np.exp(2.1 * fbm(x * .0013, z * .0013, 811, 6)); add = np.zeros(x.shape)
    for l, r, h in RIDGES: add += h * bell(far(full([(p[0] * 1000, p[1] * 1000) for p in l]), wa * 1000, wb * 1000), r * 1000)
    out = np.minimum.reduce([smooth(-4.2, -3.7, wa), smooth(2.6, 2.1, wa), smooth(-1.9, -1.5, wb), smooth(4.7, 4.2, wb)]); add *= 1 - .85 * out                 # 첫 출시 땅의 배치는 그대로 둔다
    add += .8 * bell(np.maximum(nat, 0) * 1000, 420) * smooth(-.15, .3, fbm(x * .0007, z * .0007, 853, 3)) * (1 + .8 * n) * (nat < 1.2) * smooth(.4, 1.4, sea) + 1.0 * np.exp(-((np.hypot(wa - RING[0], wb - RING[1]) - RING[2]) / .13) ** 2)          # 나라의 경계는 낮은 등성이
    for p, q, r in PASSES: add *= 1 - .88 * bell(np.hypot(a - p, b - q), r)
    up = (base * .20 + .24 * (HILL * add + PEAK * add ** 2)) * rough
    for l, w in RIVERS.values(): up *= 1 - .75 * bell(river(l, x, z)[0], 200)
    up *= 1 - .85 * bell(np.minimum(river(BIG, x, z)[0], river(AUREN, x, z)[0]), 420); cliff = bell(far(full([(p[0] * 1000, p[1] * 1000) for p in RIDGES[17][0]]), x, z), 420); up *= 1 - .88 * smooth(.9, .1, sea) * (1 - cliff)          # 바닷가는 낮게, 절벽만 높게
    return dict(up=np.maximum(up, .0016), nat=nat, sea=sea)


HILL, PEAK = .20, .11
_rise = {}


def land(c):
    x, z = np.meshgrid(np.arange(X0 * 1000, X1 * 1000 + 1, c), np.arange(Z0 * 1000, Z1 * 1000 + 1, c)); a, b = km(x, z)
    if not _rise: _rise.update(rise())
    up, nat, sea = (nd.map_coordinates(_rise[k], [(z - z[0, 0]) / 64, (x - x[0, 0]) / 64], order=1) for k in ("up", "nat", "sea")); sea = sea + .035 * fbm(x * .006, z * .006, 803, 4); H = np.zeros(x.shape); fix = np.zeros(x.shape, np.uint8); m = sea < 0; H[m] = SEA; fix[m] = 1
    soft = np.ones(x.shape); rain = np.full(x.shape, c * c)          # 강의 자리는 땅이 무르고, 높이는 물이 정한다. 첫 출시 땅의 강만 높이까지 정해져 있다
    for l, w, src in [(BIG, 34, 4e8), (AUREN, 26, 0), (F.REED, 13, 0)] + [(l, w, dict(caelum=2e8).get(n, 1e7)) for n, (l, w) in RIVERS.items()]:
        q = curve([p[:2] for p in l], 2.); e = np.array(l, float); y = np.interp(np.arange(len(q)), [int(np.argmin(np.hypot(*(q - p[:2]).T))) for p in e], e[:, 2]); u, v = ((q[:, 0] - x[0, 0]) / c).round().astype(int), ((q[:, 1] - z[0, 0]) / c).round().astype(int); g = (u >= 0) & (v >= 0) & (u < x.shape[1]) & (v < x.shape[0]); q, u, v, y = q[g], u[g], v[g], y[g]; g = fix[v, u] == 0; q, u, v, y = q[g], u[g], v[g], y[g]; H[v, u] = y - 60; soft[v, u] = 6 if w > 20 and l is not RIVERS['caelum'][0] else 2.2; rain[v[0], u[0]] += src
        if l is BIG: g = (q[:, 1] > -1810) & (q[:, 1] < 2830)
        elif l is AUREN: g = q[:, 1] < 4240
        else: g = np.full(len(q), l is F.REED)
        H[v[g], u[g]] = y[g]; fix[v[g], u[g]] = 1
    for w_ in ((BIG, 2830, 5e8), (AUREN, 4240, 8e7)):          # 높이가 정해진 데에서 끊긴 물을 그 아래에서 다시 흘려보낸다
        p = next(p for p in w_[0] if p[1] > w_[1] + 60); rain[int((p[1] - z[0, 0]) / c), int((p[0] - x[0, 0]) / c)] += w_[2]
    lake = np.zeros(x.shape, np.uint8)
    for i, (p, q, r, y) in enumerate(LAKES): m = np.hypot(a - p, b - q) - r + .75 * r * fbm(x * .0016 / max(r, .22) * .5, z * .0016 / max(r, .22) * .5, 821, 3) < 0; lake[m & (fix == 0)] = i + 1
    up = np.where(lake > 0, .0004, up); soft[lake > 0] = 5
    m = F.mere(x, z) < 0; H[m] = F.MEREW; fix[m] = 1; k = made(x, z); q = old_h(x, z, 6); m = k > 0; H[m] = q[m]; fix[m] = 1; vd = np.hypot((x - 10) / 150, (z + 90) / 210); vill = (x <= 74) & (vd < .8); H[vill] = -4 * smooth(-60, -120, z[vill]); fix[vill] = 1
    return x, z, H, up, fix, k, q, sea, nat, soft * .0021, rain, lake


_old = {}
def old_h(x, z, s):
    if s not in _old: h = np.load(f"{OUT}/all_H.npy").astype(np.float32); _old[s] = nd.gaussian_filter(h, s) if s else h
    h = _old[s]; return nd.map_coordinates(h, [np.clip(z + 1810, 0, h.shape[0] - 1), np.clip(x - 64, 0, 2080)], order=1)


def shape():
    t0 = time.time(); H = None
    for c, steps, dt, soft in ((64., 170, 12., .02), (32., 45, 6., .02), (16., 12, 3., .03)):
        x, z, h, up, fix, k, q, sea, nat, kk, rain, lake = land(c); t1 = time.time(); h = h if H is None else np.where(fix > 0, h, nd.zoom(H, (x.shape[0] / H.shape[0], x.shape[1] / H.shape[1]), order=1)); H, area, rec = carve_wide(h, up, fix, kk, rain, steps, dt, c, soft, .95, 3); print(c, "가장 높은 데", H.max().round(), "준비", round(t1 - t0), "깎기", round(time.time() - t1), flush=True); t0 = time.time()
    for i in range(1, len(LAKES) + 1):                          # 호수의 물은 가장 큰 물이 빠져나가는 데의 높이까지 찬다
        m = np.flatnonzero(lake.ravel() == i); o = m[lake.ravel()[rec.ravel()[m]] != i]; e = o[np.argmax(area.ravel()[o])]; H.ravel()[m] = H.ravel()[e]; print("호수", i, H.ravel()[e].round(1), "물 모이는 넓이 km2", (area.ravel()[e] / 1e6).round(1))
    # 지은 땅의 가장자리 높이를 바깥으로 풀어 준다
    d, i = nd.distance_transform_edt(k <= 0, return_indices=True); e = nd.gaussian_filter(H[i[0], i[1]], 6); n = fbm(x * .003, z * .003, 841, 3); s = smooth(420 + 160 * n, 0, d * c) * (fix == 0) * (area < 7e5); H = np.where(k > 0, old_h(x, z, 3), H * (1 - s) + e * s); H = np.where((k > 0) | (sea < 0) | (fix > 0), H, np.where((lake > 0) | (area > 7e5), H, nd.gaussian_filter(H, .7)))
    np.savez(f"{OUT}/aurenfeld.npz", H=H.astype(np.float32), area=area.astype(np.float32), rec=rec.astype(np.int32), sea=sea.astype(np.float32), nat=nat.astype(np.float32), fix=fix, lake=lake, made=(k > 0), near=np.clip(k, -2000, 2000).astype(np.float32)); print(H.shape, "높이", np.percentile(H, [1, 10, 50, 90, 99]).round(), H.max().round())


def settle():
    """마을을 적어 둔 자리 둘레에서 가장 평평하고 물에 잠기지 않는 데로 옮긴다"""
    f = np.load(f"{OUT}/aurenfeld.npz"); H = f["H"]; t = nd.gaussian_filter(np.hypot(*np.gradient(H, 16)), 5); far_ = nd.distance_transform_edt(~((f["area"] > 3e6) | (f["lake"] > 0) | (f["sea"] < 0))) * 16; j, i = np.mgrid[:H.shape[0], :H.shape[1]]; gate = {"실바렌의 문", "벨마레 관문"}
    def one(p, r):
        d = np.hypot(i * .016 + X0 - p[0], j * .016 + Z0 - p[1]); c = np.where((d < r) & (f["nat"] > .12) & (f["sea"] > .06) & (far_ > (110 if len(p) > 3 else 40)), t + .10 * d / r + .08 * smooth(500, 1200, far_), 9); q = np.unravel_index(c.argmin(), c.shape); return (q[1] * .016 + X0, q[0] * .016 + Z0, *p[2:]) if c.min() < 9 else p
    TOWNS[:] = [one(p, 1.0) for p in TOWNS]; SPOTS[:] = [p if p[2] in ("가라앉은 종탑", "난파선 바위", "항구 등대", "모래에 묻힌 배", "용의 등뼈", "강섬의 성") else one(p, .5) for p in SPOTS]


def owners(x, z, H, wet):
    """고장의 경계. 강과 산줄기를 넘기 어렵게 해서 저절로 정해진다"""
    from skimage.graph import MCP_Geometric
    q = 5; h = nd.gaussian_filter(H, 3)[::q, ::q]; hard = 1 + 9 * smooth(8, 60, h - nd.gaussian_filter(h, 9)) + 12 * nd.maximum_filter(wet[::q, ::q], 3); hard = hard * np.exp(1.5 * fbm(x[::q, ::q] * .0018, z[::q, ::q] * .0018, 977, 4)); c = q * (x[0, 1] - x[0, 0]) / 1000
    P = lambda p: (int(np.clip((p[1] - Z0) / c, 0, h.shape[0] - 1)), int(np.clip((p[0] - X0) / c, 0, h.shape[1] - 1))); who = np.stack([MCP_Geometric(hard).find_costs([P(p) for p in v[1]])[0] * (.85 if isinstance(k, str) else 1) for k, v in LANDS.items()]).argmin(0)
    return np.stack([nd.zoom(nd.gaussian_filter((who == i).astype(np.float32), 1.2), (x.shape[0] / who.shape[0], x.shape[1] / who.shape[1]), order=1) for i in range(len(LANDS))])


def roads(H, wet, c, maxi=False):
    """마을을 잇는 큰길과 샛길. 비탈과 물을 피해 가장 쉬운 데로 난다"""
    from skimage.graph import route_through_array
    st = 4; g = st * c; h = nd.gaussian_filter(H, 2)[::st, ::st]; zz, xx = np.meshgrid(np.arange(h.shape[0]) * g, np.arange(h.shape[1]) * g, indexing="ij"); sl = np.hypot(*np.gradient(h, g)); cost = np.exp(1.7 * fbm(xx * .0028, zz * .0028, 963, 4)) * (1 + (sl * 14) ** 2) + 14 * nd.maximum_filter(wet[::st, ::st], 3)
    P = lambda p: (int(np.clip((p[1] - Z0) * 1000 / g, 0, h.shape[0] - 1)), int(np.clip((p[0] - X0) * 1000 / g, 0, h.shape[1] - 1))); T = {n: (a, b) for a, b, n, _ in TOWNS + OLD}; S = {n: (a, b) for a, b, n in SPOTS}
    big = [["큰 도시", "나무 위 마을", "양털 마을", (-.3, 4.2), (-.2, 5.6), "사과 마을", "아우렌 항구"], ["큰 도시", "다리 도시", (-3.3, -.3), "서쪽 곡식 도시", "해바라기 마을", (-13.4, 1.2)], ["다리 도시", (-1.9, -1.6), "여울목", (-2.6, -4.6), "국경 요새", (-1.2, -7.4)], ["여울목", "물 위 마을", "숯가마 마을", "실바렌의 문"], ["서쪽 곡식 도시", "하얀 담 마을", "벨마레 관문"], ["서쪽 곡식 도시", "뗏목 마을", (-4.4, 4.7), "돌담 마을", "갈매기 어촌", (.3, 10.4), "아우렌 항구"], ["나루 읍", (2.4, 1.9), "말 시장", "구리 마을", "고개 마을", (9.6, 5.5), (11.6, 5.6)], ["쇠쟁기 마을", (1.7, 5.6), "사과 마을"], ["아우렌 항구", "소금 마을", "진주 마을", "대상 쉼터", (11.6, 10.6)], [(2.06, -.137), (3.0, .7), "말 시장"], ["여울목", "돌고리 마을", (-5.6, -8.3)], ["서쪽 곡식 도시", "사냥꾼 마을"]]
    small = [["말 시장", "발굴 야영지", (3.0, 6.2), "사과 마을"], ["고개 마을", "별 보는 마을", "소금 마을"], ["여울목", "얼음물 마을", "얼음 호수"], ["돌담 마을", "양치기의 돌집"], ["사과 마을", "잠든 성", "돌담 마을"], ["사냥꾼 마을", (-9.6, -3.4), "물 위 마을"], ["서쪽 곡식 도시", "풍차 열둘"], ["해바라기 마을", "해시계 언덕"], ["뗏목 마을", "강섬의 성"], ["아우렌 항구", "항구 등대"], ["소금 마을", "모래에 묻힌 배"], ["대상 쉼터", "붉은 아치"], ["고개 마을", "용의 등뼈"], ["말 시장", "야생마의 물가", "발굴 야영지"], ["돌고리 마을", "거인의 의자"], ["발굴 야영지", "옛 나라의 기둥"], ["국경 요새", "두 강의 탑"], ["물 위 마을", "가라앉은 종탑"], ["돌고리 마을", "바람의 틈"], ["단풍 마을", "여울목"], ["황야의 우물", "뗏목 마을"], ["쇠쟁기 마을", "발굴 야영지"], ["갈매기 어촌", "난파선 바위"]]; out = []
    for wide, group in ((1, big), (0, small)):
        for r in group:
            p = [T.get(n) or S[n] if isinstance(n, str) else n for n in r]; one = []
            for a, e in zip(p, p[1:]): q = np.array(route_through_array(cost, P(a), P(e), fully_connected=True, geometric=True)[0]); cost[q[:, 0], q[:, 1]] *= .45; one.append(q)
            q = np.concatenate(one).astype(float); q = nd.gaussian_filter1d(q, 2.4, axis=0, mode="nearest"); y = nd.map_coordinates(h, q.T, order=1); st_ = np.hypot(*np.diff(q, axis=0).T) * g; k = np.abs(np.diff(y)) / np.maximum(st_, 1); out.append((wide, np.stack([X0 + q[:, 1] * g / 1000, Z0 + q[:, 0] * g / 1000], -1), r, float(np.percentile(k, 98)), st_.sum() / 1000))
    return out


def read(S):
    """shape의 결과를 S m 칸으로 늘려 읽는다"""
    f = np.load(f"{OUT}/aurenfeld.npz"); f = {k: f[k] for k in f.files}; x, z = np.meshgrid(np.arange(X0 * 1000, X1 * 1000 + 1, S), np.arange(Z0 * 1000, Z1 * 1000 + 1, S)); at = [(z - Z0 * 1000) / 16, (x - X0 * 1000) / 16]; g = lambda k, o=1: nd.map_coordinates(f[k].astype(np.float32), at, order=o, mode="nearest"); H = g("H", 3); return f, x, z, H, g


def paint(to, S="12"):
    settle(); S = float(S); f, x, z, H, g = read(S); a, b = km(x, z); sea = g("sea"); nat = g("nat"); made_ = g("made") > .5; lake = g("lake", 0) > 0; H = H + np.where(made_, 0, 2.2 * fbm(x * .011, z * .011, 901, 4) + 26 * smooth(-1100, -60, g("near")) * np.maximum(0, fbm(x * .0075, z * .0075, 902, 5))) * (sea > 0) * ~lake; W = H.shape
    # 물: 넓게 모인 물일수록 넓은 강
    N = f["area"].shape; ar = f["area"].ravel(); rec = f["rec"].ravel(); im = Image.new("L", (W[1], W[0])); d = ImageDraw.Draw(im); q = lambda i: ((i % N[1]) * 16 / S, (i // N[1]) * 16 / S)
    for i in np.flatnonzero((ar > 7e5) & (rec != np.arange(ar.size)) & (f["fix"].ravel() == 0)): d.line([q(i), q(rec[i])], fill=255, width=int(np.clip((ar[i] / 1e6) ** .42 * 9 / S, 1, 66 / S)))
    for l, w in ((BIG, 32), (AUREN, 24), (F.REED, 13)): d.line([((p[0] - X0 * 1000) / S, (p[1] - Z0 * 1000) / S) for p in curve([p[:2] for p in l], 2.)[::6] if l is not AUREN or p[1] > 4000], fill=255, width=max(2, int(w * 2 / S)), joint="curve")
    lv = np.load(f"{OUT}/war.npz")["level"] if 0 else None; wet = (np.asarray(Image.fromarray(nd.gaussian_filter(np.asarray(im).astype(np.float32), .6).astype(np.uint8))) > 110) & ~made_ | lake | (sea < 0) | (F.mere(x, z) < 0)
    mirror = lambda v, n: np.clip(np.where(v < 0, -v, np.where(v > n, 2 * n - v, v)), 0, n); fold = [mirror(z + 1810, 6032), mirror(x - 64, 2080)]; cov = np.asarray(Image.open(HERE + "/../../game/wilds/textures/cover.png")); water = built_water(x, z, made_); wet |= water; own = owners(x, z, H, wet); kn = list(LANDS); own = own / own.sum(0); tight = own; own = np.stack([np.asarray(Image.fromarray(nd.gaussian_filter(o[::6, ::6], 5)).resize((W[1], W[0]), Image.BICUBIC)) for o in own]); own = np.clip(own * np.exp(3.2 * np.stack([fbm(x[::4, ::4] * .0035, z[::4, ::4] * .0035, 1000 + i, 4).repeat(4, 0)[:W[0]].repeat(4, 1)[:, :W[1]] for i in range(len(own))])), 0, 9); own /= own.sum(0)
    f1, f2 = fbm(x * .0022, z * .0022, 956, 5), fbm(x * .02, z * .02, 957, 3); gz, gx = np.gradient(nd.gaussian_filter(H, .8), S); tilt = np.hypot(gx, gz); mix = lambda c, t, k: c * (1 - np.clip(k, 0, 1)[..., None]) + np.array(t, float) * np.clip(k, 0, 1)[..., None]; blend = lambda i: np.tensordot(own.transpose(1, 2, 0), np.array([v[i] for v in LANDS.values()], float), 1)
    grass, tree, dense = blend(2), blend(3), blend(4); c = grass * (1 + .10 * f1 + .05 * f2)[..., None]
    crop = np.clip(own[kn.index(8)] + .8 * own[kn.index(10)] + .3 * own[kn.index(12)] + .35 * own[kn.index(15)], 0, 1) * smooth(-.05, .12, fbm(x * .004, z * .004, 958, 3)) * smooth(.16, .07, tilt); c = mix(c, [226, 196, 104], crop * .55); c = mix(c, [240, 178, 64], own[kn.index(10)] * smooth(.05, .2, fbm(x * .005, z * .005, 959, 3)) * smooth(.2, .1, tilt) * .7)
    c = mix(c, [150, 140, 122], smooth(.42, .75, tilt)); c = mix(c, [152, 144, 134], smooth(210, 330, H + 40 * f1)); c = mix(c, [238, 241, 246], smooth(330, 420, H + 60 * f1) * smooth(1.7, .9, tilt) * np.where((a > 6) & (b > 1), smooth(150, 260, H - 330 + 40 * f1), 1)); c = mix(c, [236, 222, 178], smooth(.09, .02, sea) * (sea > 0) * smooth(.35, .15, tilt)); c = mix(c, [232, 228, 214], smooth(.3, .5, tilt) * smooth(.45, .2, sea) * own[kn.index(17)])
    tone = np.where(made_, nd.map_coordinates(np.asarray(Image.open(HERE + "/../../game/wilds/textures/sunny.png"))[..., 2].astype(np.float32) / 255, fold, order=1), .5); c = mix(c, [164, 128, 176], smooth(.47, .2, tone) * 1.1); c = mix(c, [240, 236, 224], smooth(.56, .8, tone) * smooth(.16, .4, tilt) * 1.3)
    wood = smooth(-.10, .10, f1 + .30 * f2 + .75 * (dense - .5)) * smooth(.95, .6, tilt) * smooth(330, 230, H + 30 * f1) * smooth(.05, .16, sea) * (1 - crop); T_ = TOWNS + OLD
    for p in T_: wood = wood * smooth(.12, .26, np.hypot(a - p[0], b - p[1]))
    m_ = smooth(-420, 20, g("near") + 160 * f1); wood = wood * (1 - m_) + m_ * 1.1 * nd.map_coordinates(nd.gaussian_filter(cov[..., 0].astype(np.float32), 3) / 255, fold, order=1); wood = nd.gaussian_filter(wood, .5); R = np.random.default_rng(2); tr = (wood > R.random(W) * .5 + .25) & ~wet; sp = nd.gaussian_filter(R.random(W), .7); sp = (sp - sp.mean()) / sp.std()
    apple = own[kn.index(15)][..., None]; dots = np.where(R.random(W)[..., None] < .4 * apple, np.array([226, 178, 178.]), np.array([104, 132, 76.])); tree = tree * (1 - apple) + dots * apple; c = np.where(tr[..., None], tree * (1 + .20 * sp[..., None]), c)
    li = np.array([-.6, .72, -.55]); li /= np.linalg.norm(li); n = np.stack([-gx * 1.5, np.ones(W), -gz * 1.5], -1); n /= np.linalg.norm(n, axis=-1)[..., None]; sh = .44 + .86 * np.clip(n @ li, 0, 1) + np.clip((H - nd.gaussian_filter(H, 10)) * .006, -.12, .10); c = c * sh[..., None]; deep = smooth(0, -1.6, sea)[..., None]; c = np.where(wet[..., None], np.array([96, 146, 166.]), c); c = np.where((sea < 0)[..., None], np.array([124, 172, 184.]) * (1 - deep) + np.array([74, 124, 150.]) * deep, c); c = np.where((nd.binary_dilation(wet) & ~wet)[..., None], c * .72, c)
    np.savez(f"{OUT}/aurenfeld_view.npz", c=np.clip(c, 0, 255).astype(np.uint8), H=np.where(tr, H + 13, np.where(sea < 0, SEA, H)).astype(np.float32))          # view가 읽는 그림
    away = smooth(.02, -.10, nat) * (sea > 0); c = c * (1 - .5 * away[..., None]) + np.array([196, 188, 174.]) * .5 * away[..., None]; line = np.exp(-(nat / .035) ** 2) * (sea > .02); c = c * (1 - .8 * line[..., None]) + np.array([128, 34, 26.]) * .8 * line[..., None]
    top = np.sort(tight, 0); e = np.clip(1 - (top[-1] - top[-2]) * 1.7, 0, 1) ** 2 * .42 * (nat > .1) * ~nd.binary_dilation(wet, iterations=2); c = c * (1 - e[..., None]) + np.array([112, 36, 26.]) * e[..., None]; K = 2200 / W[1]; im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((2200, int(W[0] * K)), Image.LANCZOS); d = ImageDraw.Draw(im, "RGBA"); Q = lambda p: ((p[0] - X0) * 1000 / S * K, (p[1] - Z0) * 1000 / S * K)
    rd = roads(H, wet, S); inside = nat > 0; print("고장 km2", {LANDS[k][0]: round(float(((tight.argmax(0) == i) & inside & (sea > 0)).sum() * S * S / 1e6), 1) for i, k in enumerate(kn)})
    for wide, p, r, k, n_ in sorted(rd, key=lambda q: q[0]): l = [Q(v) for v in p]; w = 5 if wide else 3; d.line(l, fill=(90, 52, 30, 255), width=w + 3, joint="curve"); d.line(l, fill=(232, 194, 136, 255), width=w, joint="curve"); print("길", r[0], "~", r[-1], f"{n_:.1f}km 비탈 {k:.2f}")
    font = lambda s: ImageFont.truetype(HERE + "/../../game/notebook/NanumPenScript-Regular.ttf", s); G_ = np.random.default_rng(4)
    placed = []; dots = [Q(p) for p in T_ + SPOTS]
    def tag(p, s, size, fill, tries, own_dot=None):
        """겹치지 않는 첫 자리에 이름표를 단다"""
        u0, v0 = Q(p); best = None
        for du, dv in tries:
            o = d.textbbox((u0 + du, v0 + dv), s, font=font(size), anchor="mm"); mu = max(0, 12 - o[0]) - max(0, o[2] - im.width + 12); mv = max(0, 12 - o[1]) - max(0, o[3] - im.height + 12); o = (o[0] + mu - 7, o[1] + mv - 3, o[2] + mu + 7, o[3] + mv + 3)
            bad = sum(max(0, min(o[2], q[2]) - max(o[0], q[0])) * max(0, min(o[3], q[3]) - max(o[1], q[1])) for q in placed) + 700 * sum(o[0] - 6 < q[0] < o[2] + 6 and o[1] - 6 < q[1] < o[3] + 10 for q in dots)
            if best is None or bad < best[0]: best = (bad, o, (u0 + du + mu, v0 + dv + mv))
            if bad == 0: break
        o, at = best[1:]; placed.append(o); d.rounded_rectangle(o, 7, fill=fill, outline=(110, 60, 30, 255), width=2); d.text(at, s, font=font(size), anchor="mm", fill=(70, 30, 15)); return at
    for p in T_:
        for _ in range((6, 6, 14, 24)[p[3]]): u, v = Q((p[0] + G_.normal(0, .06 * p[3] ** .5), p[1] + G_.normal(0, .045 * p[3] ** .5))); d.polygon([(u - 5, v), (u - 5, v - 5), (u, v - 10), (u + 5, v - 5), (u + 5, v)], fill=(176, 84, 56, 255), outline=(60, 35, 20, 255))
    for p in SPOTS: u, v = Q(p); d.ellipse((u - 5, v - 5, u + 5, v + 5), fill=(170, 40, 30, 255), outline=(255, 240, 210, 255), width=2)
    side = lambda h, w: [(0, h), (0, -h), (w, 0), (-w, 0), (w, h), (-w, h), (w, -h), (-w, -h), (0, 1.8 * h), (0, -1.8 * h)]
    for p in TOWNS + [o for o in OLD if o[3] > 1]: tag(p, p[2], 34 if p[3] > 2 else 28, (255, 226, 190, 236), side(28, 90))
    for s, p in (("카르둔", (5.6, -7.2)), ("실바렌", (-11.6, -7.6)), ("벨마레", (-8.6, 7.2)), ("아즈하란", (11.1, 8.0)), ("남쪽 바다", (4.2, 11.9))): tag(p, s, 52, (232, 226, 226, 210), [(0, 0)])
    num = 0
    for i, v in LANDS.items():
        if isinstance(i, str) and i != "나루": continue
        num += 1; p = NAME_AT.get(i, v[1][0]); r = [(q * np.cos(t), q * np.sin(t)) for q in (0, 40, 80, 120, 170) for t in np.arange(0, 6.2, .5)]; u, w = tag(p, f"{num}  {v[0]}", 34, (120, 24, 18, 235), r); o = placed[-1]; d.text((u, w), f"{num}  {v[0]}", font=font(34), anchor="mm", fill=(255, 244, 220))
    for p in SPOTS: tag(p, p[2], 22, (250, 240, 212, 226), side(20, 62))
    k = 1000 / S * K; X_, Y_ = 40, im.height - 40; d.rounded_rectangle((X_ - 18, Y_ - 52, X_ + 5 * k + 18, Y_ + 18), 10, fill=(250, 240, 212, 230)); d.line((X_, Y_, X_ + 5 * k, Y_), fill=(60, 30, 15), width=6); d.text((X_ + 2.5 * k, Y_ - 28), "5km", font=font(40), anchor="mm", fill=(60, 30, 15)); im.save(to, quality=88); print(im.size)


def built_water(x, z, m):
    """이미 지은 땅의 강과 호수"""
    import json
    P = json.load(open(HERE + "/../../game/wilds/plan.json")); from scipy.spatial import cKDTree; o = np.zeros(x.shape, bool); q = np.stack([x[m], z[m]], -1); w = np.zeros(len(q), bool)
    for half, l in P["waters"].values(): p = np.array(l).reshape(-1, 3); w |= cKDTree(p[:, [0, 2]]).query(q, distance_upper_bound=max(half, 7))[0] < max(half, 7)
    for k in ("lake", "marsh", "tarn", "mere"): v = P[k]; w |= (np.hypot(q[:, 0] - v[0], q[:, 1] - v[1]) < v[2]) & (old_h(q[:, 0], q[:, 1], 0) < v[3])
    o[m] = w; return o


def check():
    """물이 거꾸로 흐르지 않는지, 마을 터가 물에 잠기거나 비탈에 걸리지 않는지"""
    settle(); f = np.load(f"{OUT}/aurenfeld.npz"); H, rec, area, fix = (f[k] for k in ("H", "rec", "area", "fix")); h, r = H.ravel(), rec.ravel(); big = (area.ravel() > 7e5) & (fix.ravel() == 0) & ~f["made"].ravel(); up = h[r] - h; print("물길", big.sum(), "거꾸로 오르는 칸", (big & (up > .3)).sum(), "가장 많이", up[big].max().round(2)); gz, gx = np.gradient(H, 16); t = np.hypot(gx, gz); lake = nd.distance_transform_edt(~((area > 3e6) | (f["lake"] > 0) | (f["sea"] < 0))) * 16
    land_ = (f["nat"] > 0) & (f["sea"] > 0); print("비탈: 평평(0.1 아래) %.0f%%, 언덕(0.1~0.3) %.0f%%, 산(0.3 위) %.0f%%" % tuple(100 * v for v in ((t[land_] < .1).mean(), ((t[land_] >= .1) & (t[land_] < .3)).mean(), (t[land_] >= .3).mean())), "넓이", (land_.sum() * 256 / 1e6).round(), "가장 높은 데", H[land_].max().round())
    for p in TOWNS: j, i = int((p[1] - Z0) * 1000 / 16), int((p[0] - X0) * 1000 / 16); w = np.s_[j - 9:j + 10, i - 9:i + 10]; print(p[2], "높이", H[j, i].round(1), "둘레 비탈", np.percentile(t[w], 80).round(2), "물까지", int(lake[j, i]), "m", "" if np.percentile(t[w], 80) < .16 and lake[j, i] > 60 and land_[j, i] else "  <<<")


VIEWS = {"south": ((3.4, 14.6, 2300), (-1.2, 3.0), 50), "east": ((4.6, 9.4, 900), (9.6, 5.6), 58), "west": ((-3.6, -8.4, 1500), (-8.6, -1.6), 58), "river": ((-7.6, 6.6, 1100), (-2.4, -2.2), 55)}


def view(to, *names):
    """하늘에서 비스듬히 본 그림"""
    from numba import njit, prange
    @njit(parallel=True)
    def march(H, C, S, ex, ey, ez, f, r, u, w, h, tan, out):
        n, m = H.shape
        for j in prange(h):
            for i in range(w):
                a, b = (2 * (i + .5) / w - 1) * tan, (1 - 2 * (j + .5) / h) * tan * h / w; dx, dy, dz = f[0] + a * r[0] + b * u[0], f[1] + a * r[1] + b * u[1], f[2] + a * r[2] + b * u[2]; l = (dx * dx + dy * dy + dz * dz) ** .5; dx /= l; dy /= l; dz /= l; t = 20.; hit = False; back = 0.
                while t < 42000:
                    x, y, z = ex + dx * t, ey + dy * t, ez + dz * t; q, p = x / S, z / S
                    if y > 900 and dy > 0: break
                    if 0 <= q < m - 1 and 0 <= p < n - 1:
                        c0, r0 = int(q), int(p); v, k = q - c0, p - r0; g = (H[r0, c0] * (1 - v) + H[r0, c0 + 1] * v) * (1 - k) + (H[r0 + 1, c0] * (1 - v) + H[r0 + 1, c0 + 1] * v) * k
                        if y < g:
                            if back < 1.5: hit = True; break
                            t -= back; back *= .5; t += back; continue
                        back = max(2.5, min((y - g) * .45, 160.)); t += back
                    elif y < (20. if p < n - 1 else SEA): hit = True; break
                    else: back = 40.; t += 40
                    if t > 41900: break
                sky = min(1., max(0., dy * 2.6)); s0, s1, s2 = 206 - 92 * sky, 220 - 66 * sky, 232 - 26 * sky
                if hit:
                    if 0 <= q < m - 1 and 0 <= p < n - 1:
                        c0, r0 = int(q), int(p); v, k = q - c0, p - r0; o0, o1, o2 = [((C[r0, c0, e] * (1 - v) + C[r0, c0 + 1, e] * v) * (1 - k) + (C[r0 + 1, c0, e] * (1 - v) + C[r0 + 1, c0 + 1, e] * v) * k) for e in range(3)]
                    elif p < n - 1: o0, o1, o2 = 150., 164., 138.          # 지도 밖의 이웃 나라
                    else: o0, o1, o2 = 78., 128., 152.
                    fog = 1 - np.exp(-(t / 21000.) ** 1.5); s0, s1, s2 = o0 * (1 - fog) + s0 * fog, o1 * (1 - fog) + s1 * fog, o2 * (1 - fog) + s2 * fog
                out[j, i, 0], out[j, i, 1], out[j, i, 2] = s0, s1, s2
    f = np.load(f"{OUT}/aurenfeld_view.npz"); C = f["c"].astype(np.float32); H = f["H"]; S = 12.
    for n in names or VIEWS:
        e, at, fov = VIEWS[n]; E = np.array([(e[0] - X0) * 1000, e[2], (e[1] - Z0) * 1000.]); A = np.array([(at[0] - X0) * 1000, 0, (at[1] - Z0) * 1000.]); d = A - E; d /= np.linalg.norm(d); r = np.cross(d, [0, 1., 0]); r /= np.linalg.norm(r); u = np.cross(r, d); w, h = 3200, 1800; o = np.zeros((h, w, 3), np.float32); march(H, C, S, *E, d, r, u, w, h, np.tan(np.radians(fov / 2)), o); Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).resize((1600, 900), Image.LANCZOS).save(f"{to}/{n}.jpg", quality=90)


if __name__ == "__main__": globals()[sys.argv[1]](*sys.argv[2:])
