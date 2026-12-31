"""옛 전쟁의 들에 사람이 지은 것과 버리고 간 것의 자리. 모형은 war_places.py. [조각, x, z, 앞이 바라보는 쪽(0은 남쪽, pi/2는 동쪽)]. 높이를 정해 두는 것은 뒤에 1과 높이를 적는다"""
N, S, E_, W = 3.1416, 0., 1.5708, -1.5708
KX, KZ = 1690, 3370                      # 대성채의 가운데. 성의 조각은 모두 여기를 원점으로 짓는다
DECK = -10.75 + 4.6
LAID = {
    "irontown": [[960, 3905], [
        ["scraphouse", 938, 3886, .15], ["scraphouse", 984, 3884, -.25], ["ironforge", 958, 3880, .0], ["scraphigh", 1002, 3902, -1.4], ["scraphouse", 996, 3926, -2.0], ["scraphigh", 972, 3936, 2.95], ["scraphouse", 945, 3936, 3.05], ["scraphouse", 922, 3922, 2.2], ["cottage", 914, 3900, 1.5], ["cottage", 1012, 3880, -.9],
        ["barn", 902, 3942, 2.4], ["store", 1016, 3921, -1.6], ["scrapheap", 976, 3896, .4], ["scrapheap", 931, 3904, 2.1], ["scrapheap", 1008, 3946, 1.2], ["swordcairn", 960, 3910, 0.], ["well", 946, 3912, .4], ["wagon", 968, 3890, 1.9], ["cart", 948, 3925, .4], ["wagon", 929, 3932, .9], ["barrels", 965, 3884.5, .3], ["barrels", 1001, 3893, 1.2],
        ["trough", 951, 3893, .2], ["spearfence", 925, 3879, .2], ["spearfence", 919, 3880.5, .28], ["spearfence", 1008, 3868, -.5], ["spearfence", 1013, 3870.6, -.45], ["spearfence", 987, 3949, .1], ["spearfence", 993, 3948.4, .1], ["spearfence", 958, 3951, -.05], ["spearfence", 952, 3950.6, -.1], ["spearfence", 893, 3916, 1.5], ["spearfence", 893.4, 3910, 1.5],
        ["laundry", 990, 3914, .8], ["crates", 975, 3884, .5], ["crates", 962, 3928, 1.8], ["shrine", 953, 3868, .3]]],
    "irondock": [[1040, 3925], [["hut", 1030, 3918, -1.0]]],
    "soldierbridge": [[1270, 3318], [["soldierbridge", 1270, 3318, 0., 1, DECK + .02]]],
    "bridgewest": [[1224, 3324], [["stakes", 1226, 3329, 1.7], ["mantlet", 1218, 3310, -1.2], ["mantlet", 1214, 3328, -1.7], ["cart", 1206, 3308, .7]]],
    "bridgeeast": [[1316, 3324], [["stakes", 1318, 3328, 1.5], ["stakes", 1322, 3308, 1.3], ["mantlet", 1330, 3330, 1.4]]],
    "warkeep": [[KX, KZ], [[k, KX, KZ, 0.] for k in ("keepnorth", "keepwest", "keepsouth", "keepeast", "keepgate", "keepdonjon", "keepchapel", "keepyard")] + [["cart", 1722, 3392, .8], ["warbanner:azure", 1716, 3352, 1.2], ["warbanner:sable", 1712, 3404, 2.4], ["mantlet", 1719, 3380, 1.5], ["mantlet", 1716, 3370, 1.2], ["stakes", 1706, 3398, 2.2], ["weaponrack", 1682, 3360, 1.6], ["coldfire", 1694, 3398, 0.], ["wagon", 1668, 3406, .4], ["barrels", 1682, 3350, .5]]],
    "bluecamp": [[262, 3300], [["pavilion:azure", 258, 3294, 1.2], ["tent:azure", 272, 3286, .5], ["tent:azure", 246, 3308, 1.8], ["tent:azure", 262, 3316, 2.6], ["tent:azure", 280, 3300, -.3], ["warbanner:azure", 270, 3302, 1.5], ["warbanner:azure", 266, 3282, 1.4], ["coldfire", 266, 3303, 0.], ["weaponrack", 274, 3310, .8], ["cart", 247, 3290, 1.1], ["barrels", 252, 3302, .4], ["stakes", 294, 3292, 1.4], ["stakes", 296, 3310, 1.7]]],
    "blackcamp": [[890, 3560], [["pavilion:sable", 896, 3566, -1.3], ["tent:sable", 884, 3548, .3], ["tent:sable", 902, 3550, -.7], ["tent:sable", 882, 3574, 2.8], ["tent:sable", 906, 3580, 2.1], ["warbanner:sable", 888, 3562, -1.5], ["warbanner:sable", 898, 3544, -1.4], ["coldfire", 889, 3559, 0.], ["weaponrack", 880, 3562, 1.2], ["wagon", 910, 3566, .3], ["barrels", 893, 3574, 1.4], ["stakes", 862, 3548, 1.6], ["stakes", 860, 3572, 1.5]]],
    "blueline": [[366, 3380], [["warbanner:azure", 376, 3300, 1.4], ["warbanner:azure", 390, 3470, 1.7], ["ballista", 322, 3356, 1.5], ["ballista", 330, 3448, 1.6], ["mantlet", 398, 3340, 1.5], ["mantlet", 402, 3438, 1.7], ["stakes", 402, 3300, 1.5], ["stakes", 408, 3376, 1.6], ["stakes", 402, 3484, 1.4]]],
    "blackline": [[776, 3520], [["warbanner:sable", 786, 3462, -1.4], ["warbanner:sable", 792, 3600, -1.6], ["ballista", 832, 3500, -1.5], ["mantlet", 752, 3470, -1.5], ["mantlet", 748, 3548, -1.6], ["stakes", 746, 3440, 1.6], ["stakes", 742, 3510, 1.5], ["stakes", 752, 3580, 1.7]]],
    "warfield": [[560, 3420], [["oathstone", 560, 3420, 0.], ["siegetower", 662, 3486, .5], ["trebuchet", 690, 3352, 1.2], ["cart", 520, 3462, 1.9], ["mantlet", 480, 3404, 1.4], ["mantlet", 646, 3400, -1.3], ["cart", 604, 3366, .3]]],
    "engines": [[1478, 3500], [["trebuchet", 1468, 3512, 1.9], ["trebuchet", 1452, 3484, 1.4], ["siegetower", 1540, 3462, 1.3], ["ballista", 1488, 3516, 1.7], ["ballista", 1476, 3476, 1.5], ["shotpile", 1458, 3502, .4], ["shotpile", 1444, 3498, 1.4], ["mantlet", 1504, 3484, 1.8], ["mantlet", 1508, 3508, 1.4], ["coldfire", 1470, 3496, 0.], ["wagon", 1450, 3514, .5]]],
    "minemouth": [[1586, 3398], [["warmine", 1589, 3397, -1.35], ["barrels", 1580, 3403.5, .4], ["orecart", 1577, 3393, 1.0]]],
    "poppyhill": [[640, 3790], [["lonesword", 640, 3790, .4]]],
    "nameless": [[1400, 3930], [["chapel", 1408, 3936, -2.2], ["graves", 1388, 3922, .15], ["graves", 1386, 3938, .05], ["graves", 1396, 3952, -.1], ["graves", 1406, 3914, .3], ["well", 1414, 3924, .3], ["shrine", 1395, 3930, -.5]]],
    "ogrepit": [[1880, 3850], [["ogreden", 1890, 3858, -2.2], ["ogrefire", 1874, 3846, 0.], ["crane", 1900, 3836, 2.0], ["blocks", 1886, 3834, .4], ["blocks", 1866, 3860, 1.6], ["ribs", 1864, 3842, .8], ["cart", 1880, 3868, .4]]],
    "crowtree": [[985, 3215], [["crowtree", 985, 3212, .5], ["ribs", 992, 3206, 2.0]]],
    "lostvillage": [[1520, 3015], [["shell:a", 1504, 3004, .3], ["shell", 1528, 2996, -.4], ["shell", 1548, 3016, -1.3], ["shell", 1536, 3038, 2.7], ["shell", 1508, 3036, 2.2], ["farm", 1490, 3022, 1.4], ["well", 1522, 3018, .3], ["cart", 1514, 3014, .9], ["fence", 1498, 3016, .4], ["fence", 1544, 3030, 1.4]]],
    "coldbeacon": [[330, 3965], [["coldbeacon", 330, 3965, 1.2]]],
}
for q in LAID["irontown"][1]:
    if q[0] not in ("shrine",): q[1], q[2] = round(960 + (q[1] - 960) * .76, 1), round(3908 + (q[2] - 3908) * .76, 1)
LAID["irontown"][1] += [["scraphigh", 936, 3868, .3], ["scraphouse", 984, 3860, -.2], ["cottage", 1012, 3916, -1.7], ["scraphouse", 910, 3930, 1.9], ["store", 962, 3950, 3.0], ["fence", 948, 3862, .1], ["scrapheap", 952, 3878, 1.0], ["stakes", 1000, 3858, .3], ["stall", 951, 3901, .5], ["stall", 968, 3921, 3.5], ["stall", 972, 3903, -1.2], ["crates", 953, 3917, .4], ["wagon", 981, 3910, 1.3], ["weaponrack", 947, 3908, 1.4], ["scrapheap", 966, 3892, .7]]
FRONT = {"scraphouse": 3.8, "scraphigh": 4.2, "cottage": 3.6, "barn": 5, "ironforge": 4.2}
HOMES_ = [(x, z, yaw, FRONT[k.split(":")[0]], {"barn": 10, "ironforge": 10}.get(k.split(":")[0], 7)) for _, q in LAID.values() for k, x, z, yaw, *_y in q if k.split(":")[0] in FRONT]
# 텃밭: (가운데, 반폭, 반길이, 도는 각), 그늘 나무, 건초
PENS = [(918, 3880, 5, 6, .1), (1010, 3876, 6, 5, -.3), (1012, 3898, 5, 5, .1), (984, 3950, 7, 5, .05), (938, 3952, 7, 5, -.05), (900, 3908, 5, 6, .1)]
SHADE_ = [(922, 3896, .9), (970, 3870, .8), (1006, 3936, .95), (925, 3942, .8), (900, 3888, .9), (974, 3938, .7), (1420, 3934, .9), (1378, 3946, .8)]
RICKS = [(903, 3942, 1.), (898, 3950, .9), (894, 3936, 1.1)]
