"""말하는 고블린 셋과 오르덴하임의 기사 사신. 생김새와 옷을 game/people/residents/<이름>.json에 적는다.

/root/gv/bin/python art/envoys/envoy_look.py   그다음 art/people/resident.py <이름> body skin cloth hair
고블린의 머리 살갗은 envoy_skin.py가 다시 칠하고, 몸의 비율은 art/people/goblin.py의 KINDS가 정한다.
"""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../roadinn/folk_look.py"), encoding="utf-8").read()
__file__ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "x"); exec(src[:src.index("put('adelheid'")])      # 도우미만 빌린다
F = ["leather__shoes", "lash__l", "lash__r"]; GOB = dict(pale=.82, limbs="goblin", glow=.10)
MOSS = [[.030, .032, .020], [.085, .088, .050], [.22, .22, .17]]; WHITE = [[.20, .19, .165], [.42, .40, .36], [.66, .64, .59]]
T = [.25, .33, .135]
put('izrik', '우르가쉬의 사신 이즈릭', 'man', 'old', {3: .55, 0: .5}, [-.7, -1.0, -.6], 5101, .45, 'man_old', .3, T, [1, 1, 1, 1], T, 'back', 'full', 1.0, [1.5, 1.7, -.1],
    'gown skirt sash pouch', {**M, "BELL": ".045", "POUCH": "-.9"}, 'dimgold', ('M5', .80, .86), WHITE,
    dict(gown=W(.105, .030, .024, s=.35, sh=.5), skirt=W(.105, .030, .024, s=.5, sh=.5), leather__belt=LE(.10, .055, .03)), {}, F + ["cloth__waistapron", "hair__head"], 'goblin_old', **GOB)
put('pelka', '고블린 약초꾼 펠카', 'woman', 'woman', {15: .6, 24: .4}, [-.4, .7, -.1], 5102, .95, 'woman_middle', .3, T, [.1, .1, .15, .1], T, 'braid', 'none', 0, [1.0, 1.0, .2],
    'gown skirt shawl satchel pouch', M, 'amber', ('F3', 1.20, 1.10), MOSS,
    dict(gown=W(.17, .115, .035, s=.5), skirt=W(.062, .080, .048, s=.6), shawl=W(.150, .052, .032, s=.55)), {}, ["leather__shoes", "cloth__waistapron", "lash__l", "lash__r"], 'goblin_trader', **GOB)
put('dorg', '고블린 석수 도르그', 'man', 'man', {8: .6, 17: .4}, [1.4, -1.2, .6], 5103, .35, 'man_middle', .3, T, [.5, .5, .4, .4], T, 'short', 'none', 0, [1.6, 1.6, -.4],
    'trousers shirt apron', M, 'amber', ('M4', .74, .84), MOSS,
    dict(shirt=L(.27, .235, .175, s=.95), trousers=W(.070, .058, .045, s=.7), apron=LE(.115, .066, .036)), {}, F + ["hair__head"], 'goblin_mason', **GOB)
put('bernhard', '오르덴하임의 기사 베른하르트', 'man', 'man', {26: .93, 7: .1}, [.25, -1.0, .4], 5104, .2, 'man_middle', .95, [.86, .765, .68], [.55, .5, .45, .45], [.97, .80, .69], 'back', 'full', .72, [1.25, 1.2, -.35],
    'trousers shirt tunic sash shoes', {"NECK": ".066", "SLEEVES": "long", "TUNIC": ".02"}, 'grey', ('M2', .90, .93), BK,
    dict(shirt=W(.62, .59, .53, s=.25, sh=.5), trousers=W(.045, .045, .05, s=.3), tunic=W(.62, .59, .53, s=.3, sh=.5),
         leather__shoes=LE(.028, .020, .016), leather__belt=LE(.035, .022, .016), steel__buckle=["steel", dict(tint=[.42, .425, .44], stain_amount=.05)]),
    dict(jaw_wide=2, brow_low=1.5, nose_hump=1.5, hollow=2, cheek_wide=1), [], tired=.4, moles=1)
p = G + 'bernhard.json'; d = json.load(open(p)); d['make']['tall'] = 1.075; d['sword'] = True; json.dump(d, open(p, 'w'), ensure_ascii=False, indent='\t')      # 서약의 왕이 보낸 사람은 문틀에 머리가 닿는다
