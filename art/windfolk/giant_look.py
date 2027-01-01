"""언덕 거인의 몸이 될 사람(키 1.8m로 만들고 게임에서 네 배로 키운다). `python3 giant_look.py` 다음에 dress.sh, person.sh. 몸에 걸친 것은 giant_wear.py."""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); IN = os.path.join(HERE, "../roadinn")
exec(open(os.path.join(IN, "folk_look.py")).read().split("put('adelheid'")[0].replace("__file__", repr(os.path.join(IN, "folk_look.py"))))
put('hillgiant','언덕 거인','man','man',{18:.50,20:.42},[1.75,-1.25,.9],5201,.25,'man_middle',1.6,[.74,.63,.52],[.95,.9,.9,.8],[.84,.68,.55],'long','full',.30,[1.9,1.9,-.6],'trousers shirt vest',{**M,"SLEEVES":"short"},'grey',('M1',.7,.8),BR,
    dict(shirt=L(.36,.30,.20,s=.7),vest=LE(.17,.115,.07),trousers=W(.12,.095,.065,s=.7)),dict(nose_wide=4,nose_out=2,brow_out=3,brow_low=2,cheek_wide=3,jaw_wide=3,chin_out=2,eye_big=-2),spots=40,moles=5,tired=.5)
