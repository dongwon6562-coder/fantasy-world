"""서쪽 영주의 땅에 사는 이름 있는 사람 넷의 모습, 말, 하루(0.1.74). `python3 folk.py look`은 모습만, `python3 folk.py`는 말과 하루를 적는다. 쓰는 법은 ../whitefolk/folk.py와 같다.
영주 아그네스의 털 깃과 금실 띠는 ../castle/court_dress.py, 기사 로데리크의 어깨 갑옷은 ../castle/plates.py가 만든다."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
IN = os.path.join(HERE, "../roadinn")
src = open(os.path.join(IN, "folk_look.py")).read().split("put('adelheid'")[0].replace("__file__", repr(os.path.join(IN, "folk_look.py")))
exec(src)
if sys.argv[1:] == ["look"]:
    BRO = lambda t, g: ["brocade", dict(tint=list(t), gilt=list(g))]; GIRD = ["leather", dict(tint=[.62, .42, .13], stain=[.08, .05, .02], stain_amount=.3, tiling=12.0, rough=.3, sheen=.05)]
    ST = lambda d, **k: ["steel", dict(dict(tint=[.40, .405, .425], stain=[.20, .18, .16], stain_amount=.03, tiling=.9, depth=.06, dull=d), **k)]
    put('agnes','서쪽의 영주 아그네스','woman','woman',{28:.50,18:.44},[-.35,.95,.75],5001,.45,'woman_middle',.7,[.90,.82,.755],[.45,.35,.45,.45],[.97,.83,.76],'crown','none',.34,[1.05,1.0,-.1],'gown skirt sash shoes',N,'green',('F5',.90,.95),DK,
        dict(gown=BRO((.016,.050,.030),(.20,.135,.045)),skirt=BRO((.016,.050,.030),(.20,.135,.045)),leather__belt=GIRD,leather__shoes=LE(.030,.022,.018),chemise=L(.78,.76,.72,s=.03)),dict(nose_long=1,cheek_wide=1.5,jaw_wide=.5,brow_low=.6,hollow=1.2),['cloth__waistapron'],moles=1,tired=.1)
    put('roderik','시합의 기사 로데리크','man','man',{20:.50,7:.42},[.75,-1.3,1.05],5002,1.1,'man_young',.9,[.94,.86,.79],[.2,.1,.25,.1],[.99,.86,.77],'back','stubble',.0,[1.1,1.15,.15],'trousers shirt tunic cuirass shoes',{**M,"SLEEVES":"long","FLUTE":".0065"},'blue',('M5',1.0,1.0),BL,
        dict(shirt=["mail",dict(tint=[.27,.27,.275],tiling=3.5,gaps=1.0,depth=1.3,stain_amount=.05)],tunic=W(.26,.018,.016,s=.1,sh=.6),trousers=W(.05,.047,.045,s=.3),leather__belt=LE(.09,.05,.028),leather__shoes=LE(.05,.033,.023),steel__cuirass=ST(-.32),steel__buckle=ST(-.1,tint=[.75,.52,.20])),dict(jaw_wide=1.5,nose_long=.5,cheek_wide=.5),moles=1)
    put('petra','매잡이 페트라','woman','woman',{23:.50,5:.44},[-.55,1.0,.6],5003,.7,'woman_young',1.1,[.82,.715,.62],[.1,.15,.15,.05],[.92,.76,.65],'braid','none',.0,[1.05,1.15,.1],'trousers shirt vest sash satchel shoes',{**M,"TIP":".36"},'brown',('F1',.98,1.0),RD,
        dict(shirt=L(.52,.46,.35,s=.4),vest=LE(.12,.066,.032),trousers=W(.06,.075,.05,s=.45),leather__belt=LE(.10,.055,.03),leather__satchelstrap=LE(.14,.075,.035),leather__shoes=LE(.06,.038,.024)),dict(eye_big=1,nose_long=.8,jaw_wide=-.5,lips_full=1),freckles=1.1)
    put('barbara','호박밭의 바르바라','woman','old',{4:.50,21:.42},[1.0,1.15,-.55],5004,1.25,'woman_old',1.5,[.87,.775,.70],[1.0,.7,1.0,1.0],[.94,.77,.68],'veiled','none',1.0,[1.1,1.1,.4],'gown skirt shawl veil pouch shoes',N,'grey',('F5',1.06,.93),GY,
        dict(veil=L(.66,.33,.12,s=.3),gown=W(.075,.06,.085,s=.45),skirt=W(.10,.065,.05,s=.6),shawl=W(.26,.085,.03,s=.45),waistapron=L(.60,.54,.43,s=.55),leather__shoes=LE(.06,.04,.028)),dict(nose_wide=1.5,nose_out=1,cheek_wide=2,mouth_wide=1.5),spots=40,moles=4)
    sys.exit()
