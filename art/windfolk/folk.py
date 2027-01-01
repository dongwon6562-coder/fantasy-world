"""바람 언덕에 사는 이름 있는 사람 넷의 모습, 말, 하루(0.1.68). `python3 folk.py look`은 모습만, `python3 folk.py`는 말과 하루를 적는다. 쓰는 법은 ../whitefolk/folk.py와 같다."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
IN = os.path.join(HERE, "../roadinn")
src = open(os.path.join(IN, "folk_look.py")).read().split("put('adelheid'")[0].replace("__file__", repr(os.path.join(IN, "folk_look.py")))
exec(src)
if sys.argv[1:] == ["look"]:
    LS = {**M, "SLEEVES": "long"}
    put('velten','양털 마을의 양치기 벨텐','man','man',{5:.48,18:.44},[-.5,-1.05,.85],4801,1.1,'man_young',1.3,[.86,.755,.655],[.1,.1,.2,.1],[.98,.80,.68],'capped','stubble',.02,[1.0,1.05,.35],'trousers shirt vest sash satchel shoes hat',{**LS,"HAT":"felt"},'green',('M1',1.02,1.03),RD,
        dict(shirt=L(.60,.55,.44,s=.5),vest=W(.46,.42,.34,s=.5),trousers=W(.085,.075,.055,s=.6),hat=W(.10,.075,.05,s=.5),leather__belt=LE(.12,.07,.035),leather__satchelstrap=LE(.15,.085,.045),leather__shoes=LE(.07,.045,.028)),dict(nose_long=1,jaw_wide=1,eye_big=1,mouth_wide=1),freckles=1.1,moles=2,shadow=.35)
    put('bartolo','날개 만드는 장인 바르톨로','man','man',{26:.50,3:.42},[-.95,-1.1,-.2],4802,1.05,'man_middle',.95,[.85,.745,.65],[.7,.55,.6,.8],[.96,.78,.67],'mane','whiskers',.58,[1.5,1.4,.55],'trousers shirt apron sash shoes',LS,'brown',('M5',.98,1.06),DK,
        dict(shirt=L(.66,.58,.44,s=.35),trousers=W(.12,.05,.04,s=.5),apron=LE(.20,.115,.06),leather__belt=LE(.12,.065,.03),leather__shoes=LE(.06,.04,.025)),dict(nose_long=3,nose_hump=1.5,hollow=2.5,brow_out=1),spots=10,moles=2,tired=.4)
    put('hedwig','온천지기 헤트비히','woman','woman',{30:.50,7:.42},[1.15,1.2,.1],4803,1.0,'woman_middle',1.25,[.93,.845,.785],[.45,.25,.6,.5],[1.0,.84,.77],'bun','none',.30,[.9,1.0,.2],'gown skirt pouch shoes',N,'blue',('F4',.97,.97),BL,
        dict(gown=L(.44,.52,.50,s=.3),skirt=W(.10,.15,.155,s=.4),waistapron=L(.68,.63,.53,s=.3),leather__shoes=LE(.07,.048,.03)),dict(jaw_wide=-1,eye_big=1.5,lips_full=2,cheek_wide=1.5,nose_up=.5),freckles=.4,moles=3,tired=.15)
    put('runhild','무덤 지키는 룬힐트','woman','woman',{28:.48,20:.40},[-.6,1.1,1.0],4804,.5,'woman_middle',.95,[.87,.785,.71],[.3,.35,.4,.35],[.97,.82,.74],'braid','none',.22,[.7,.95,.5],'gown skirt hood sash pouch shoes',{"NECK":".066"},'grey',('F2',.91,.90),BK,
        dict(gown=W(.060,.072,.082,s=.4),skirt=W(.052,.058,.066,s=.55),hood=W(.10,.095,.085,s=.4),leather__belt=LE(.10,.065,.04),leather__shoes=LE(.05,.037,.028)),dict(jaw_wide=-1.5,eye_big=2,lips_full=2,nose_long=.5),['cloth__waistapron'],moles=1,tired=.35)
    sys.exit()
