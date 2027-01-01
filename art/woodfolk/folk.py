"""고목 숲에 사는 이름 있는 사람 넷의 모습, 말, 하루(0.1.67). `python3 folk.py look`은 모습만, `python3 folk.py`는 말과 하루를 적는다. 쓰는 법은 ../whitefolk/folk.py와 같다."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
IN = os.path.join(HERE, "../roadinn")
src = open(os.path.join(IN, "folk_look.py")).read().split("put('adelheid'")[0].replace("__file__", repr(os.path.join(IN, "folk_look.py")))
exec(src)
if sys.argv[1:] == ["look"]:
    LS = {**M, "SLEEVES": "long"}
    put('roswitha','숲지기 로스비타','woman','woman',{30:.50,22:.42},[-.55,1.15,.3],4701,.8,'woman_middle',.95,[.83,.72,.62],[.15,.15,.2,.15],[.95,.76,.65],'braid','none',.12,[.75,1.0,.6],'trousers shirt vest sash hood satchel shoes',LS,'green',('F3',.94,1.0),BR,
        dict(shirt=L(.34,.33,.22,s=.55),vest=LE(.13,.075,.04),trousers=W(.075,.065,.045,s=.55),hood=W(.045,.075,.042,s=.4),leather__belt=LE(.10,.055,.03),leather__satchelstrap=LE(.15,.085,.045),leather__shoes=LE(.07,.045,.028)),dict(jaw_wide=-2.5,eye_big=2.5,lips_full=3,nose_long=-.5),freckles=.9,moles=2,tired=.2)
    put('eckhart','벌목장 우두머리 에크하르트','man','man',{20:.50,15:.42},[1.45,-1.15,.55],4702,.9,'man_middle',1.5,[.82,.70,.60],[.65,.45,.7,.6],[.95,.75,.63],'short','full',.32,[1.5,1.5,-.1],'trousers shirt vest sash shoes',M,'blue',('M1',.84,.94),RD,
        dict(shirt=W(.20,.05,.035,s=.5),vest=LE(.15,.09,.05),trousers=W(.085,.075,.055,s=.6),leather__belt=LE(.10,.055,.03),leather__shoes=LE(.06,.04,.025)),dict(nose_wide=2,nose_hump=1.5,cheek_wide=2,jaw_wide=2,brow_low=.5),freckles=.5,spots=10,moles=2,tired=.25)
    put('alrune','숲의 마녀 알루네','woman','woman',{17:.50,31:.42},[-1.3,1.1,-.5],4703,.7,'woman_middle',.55,[.94,.87,.81],[.1,.15,.15,.1],[1.0,.88,.82],'mane','none',.34,[.7,1.0,.8],'gown skirt sash pouch shoes',N,'grey',('F5',.97,.84),BK,
        dict(gown=W(.060,.026,.052,s=.3),skirt=W(.030,.026,.034,s=.5),leather__shoes=LE(.05,.035,.025)),dict(jaw_wide=-2.5,eye_big=2.5,lips_full=3,nose_long=-.5),['cloth__waistapron'],tired=.45,moles=2)
    put('ignaz','잠긴 마을의 종지기 이그나츠','man','old',{10:.50,19:.42},[-.75,-.9,-.5],4704,.55,'man_old',.85,[.84,.75,.67],[1.0,.6,.95,1.0],[.94,.79,.69],'back','whiskers',.97,[1.6,1.6,.3],'trousers shirt tunic sash pouch shoes',{**LS,"TUNIC":".10"},'blue',('M5',.86,.86),GY,
        dict(shirt=W(.05,.062,.085,s=.55),tunic=W(.05,.062,.085,s=.55),trousers=W(.07,.062,.05,s=.6),leather__belt=LE(.10,.06,.035),leather__shoes=LE(.05,.038,.028)),dict(nose_long=2.5,nose_wide=1,hollow=3,chin_out=1.5),spots=40,moles=4,tired=.65)
    sys.exit()
