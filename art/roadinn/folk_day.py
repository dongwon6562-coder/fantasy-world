import json,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_words import W,H,O,D,SE
W['lorenz']['hello'][1]="로렌츠예요. 저기 뛰어다니는 애는 내 딸이고요. 이름이 '아니'예요. 정말 이름이 그래요."
D['lorenz']['sacks_king']=["왕의 봉인이래요! 아니가 붉은 밀랍을 사탕인 줄 알고 핥을 뻔했어요."]
D['emil']['brave']=["그거 진짜 잡으셨어요? 여기 방패에 이름 하나만 써 주세요!"]
W['dorothea']['story'][0]="이 집은 내가 내기에서 땄어요. 정말이에요. 그 사람은 지금 우리 단골이고요."
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/people/')
ALL=["dusk","nightfall","night","dawn","morning","day"]; M=["morning"]; DD=["day"]; MD=["morning","day"]; DU=["dusk"]; EV=["dusk","nightfall","night"]
def s(when,at,look,stay,do,**k): return dict(when=when,at=at,look=look,stay=stay,do=do.split(),**k)
DAY=dict(
 adelheid=[s(M,[850.9,-290.0],[849.5,-291.5],[50,80],"nod",),s(DD,[832.2,-284.0],[830,-279],[50,90],"explain nod"),s(DD,[851.0,-311.2],[853,-309.5],[40,70],"nod loosen",),s(DU,[861,-303],[840,-300],[90,160],"loosen nod")],
 lorenz=[s(MD,[937.2,-298.0],[944,-297.5],[70,110],"scythe",only="summer"),s(MD,[932.0,-300.0],[925,-299],[18,30],"loosen",only="summer"),s(MD,[890.6,-324.6],[893,-328],[70,110],"hammer",only="winter"),s(DU,[855.6,-307.4],[853,-309.5],[90,150],"nod explain")],
 anni=[s(MD+DU,p,q,[4,11],"nod loosen") for p,q in (([868,-300],[880,-302]),([847.5,-287.5],[849.5,-291.5]),([861,-315],[853,-309]),([881,-290],[870,-300]),([929.5,-298],[937,-298]),([839,-298.5],[838,-293]))],
 gustav=[s(MD,[835.6,-291.6],[838,-293],[80,130],"hammer",post=True),s(MD,[840.6,-296.2],[838,-293],[25,40],"loosen nod",post=True),s(DU,[835.6,-291.6],[838,-293],[80,130],"loosen nod",post=True)],
 luise=[s(M+DU,[859.0,-335.0],[900,-470],[60,100],"loosen",only="no_orchard"),s(DD,[857.6,-312.4],[853,-309.5],[60,100],"nod loosen",only="no_orchard"),s(DD,[868,-296],[880,-290],[40,60],"nod loosen",only="no_orchard"),s(MD,[926,-488],[930,-494],[60,100],"look loosen nod",only="orchard"),s(MD+DU,[918,-483],[916,-490],[60,100],"loosen nod",only="orchard")],
 joachim=[s(MD+DU,[747.6,-426.6],[762,-400],[60,100],"loosen nod",post=True),s(MD,[755.0,-436.4],[757,-441],[50,80],"nod loosen")],
 viola=[s(MD,[650.0,-561.0],[652,-570],[60,100],"nod loosen"),s(MD+DU,[646.0,-553.5],[700,-440],[60,100],"loosen nod"),s(["nightfall","night","dawn"],[647.5,-557.0],[720,-520],[90,160],"loosen",wet=True)],
 heinrich=[s(["dawn"]+MD+DU,[1084.6,214.3],[1094,217],[120,200],"loosen rod",y=-.27,way=[[1074.6,211.5]],wet=True),s(DD+["nightfall"],[1075.6,178.4],[1078,195],[60,100],"loosen nod")],
 dorothea=[s(ALL,[.65,6.45],[.65,4.0],[90,150],"nod wipe",inn=True,post=True),s(ALL,[.55,2.95],[2.2,1.5],[30,50],"wipe nod",inn=True,post=True),s(EV,[-5.35,4.75],[-6.4,3.65],[25,40],"loosen nod",inn=True,post=True)],
 vinzenz=[s(["dawn"]+MD,[1500.4,-211.6],[1503,-219],[70,110],"loosen nod",post=True),s(MD+DU,[1495.9,-209.7],[1494,-211],[40,60],"nod loosen",post=True),s(["nightfall","night"],[-4.4,4.98],[-4.4,6.3],[150,240],"nod loosen",inn=True,seat=[-4.4,5.26],sit=.435,table=.755,post=True)],
 marco=[s(MD,[1468.0,-210.8],[1476,-207],[120,200],"loosen nod explain",post=True),s(MD+EV+["dawn"],[2.62,5.9],[0,4.2],[120,200],"loosen nod explain",inn=True,post=True)],
 clemens=[s(MD,[1597.0,63.0],[1604,76],[100,160],"nod loosen"),s(["dawn"]+EV,[-4.75,2.78],[-4.75,5.2],[200,300],"nod loosen",inn=True,seat=[-4.75,2.24],sit=.43)],
 katharina=[s(ALL,[2057.0,-287.6],[2040,-286],[100,160],"loosen nod",wet=True),s(ALL,[2054.0,-280.2],[2064,-284],[40,60],"loosen nod",wet=True)],
 emil=[s(ALL,[2058.6,-281.4],[2040,-283],[120,200],"loosen nod",wet=True)])
HOME=dict(adelheid=[882.4,-311.3],lorenz=[923,-296.8],anni=[923,-296.8],gustav=[813.6,-292.6],luise=[857.7,-320.6],joachim=[748.4,-428.4],viola=[642.2,-558.6],dorothea=[1481.6,-215.8],vinzenz=[1481.6,-215.8],marco=[1481.6,-215.8],clemens=[1481.6,-215.8],heinrich=[1074.2,176.2],katharina=[2060,-290],emil=[2060,-290])
T=dict(adelheid=[("village","이 마을은 어떤 곳이에요?"),("granary","창고에 밀이 모자란다던데요?")],lorenz=[("wheat","밀을 직접 베세요?"),("anni","아니는 몇 살이에요?"),("nightcart","밤에 수레 소리가 난다던데요?")],
 anni=[("scare","저 허수아비는 누구야?"),("papa","아빠는 뭐 하셔?")],gustav=[("wheel","바퀴를 고치세요?"),("nightcart","밤에도 수레가 다녀요?")],luise=[("lost","과수원에 무슨 일이 있었어요?")],
 joachim=[("mill","풍차는 오래됐어요?"),("granary","올해는 몇 자루나 나왔어요?")],viola=[("sheep","양이 몇 마리예요?"),("alone","여기 혼자 살아요?")],
 dorothea=[("road","요즘도 손님이 많아요?"),("marco","저 상인은 누구예요?")],vinzenz=[("horse","말을 잘 아시네요."),("stable","마구간이 비어 있네요.")],marco=[("gate","왜 고향에 못 가세요?"),("sea","바다는 어떤 곳이에요?")],
 clemens=[("abbey","수도원은 왜 무너졌어요?"),("monk","혼자 남으신 거예요?")],heinrich=[("river","이 강은 어디서 와요?"),("trick","송어 잘 낚는 법이 있어요?")],katharina=[("gate","관문은 언제 열려요?"),("beyond","문 너머에는 뭐가 있어요?")],emil=[("post","문지기는 할 만해요?"),("home","집이 어디예요?")])
BYE=dict(anni="잘 있어!")
MOOD={"hello":["greet",.6],"again":["nod",.5],"morning":["greet",.6],"late":["explain",.1],"close":["startle",.1],"bye":["nod",.5],"goodnight":["nod",.4],"light":["startle",.5],"fire":["startle",-.3],"fire_close":["startle",-.6],"ice":["startle",.1],"healed":["greet",.9],"wind":["startle",.1],"hurt":["startle",-.4],"rain":["explain",.2],"friend":["greet",.9],"gift":["laugh",.9],"story":["explain",.2],
 "granary":["whisper",-.1],"nightcart":["whisper",0],"sacks":["explain",-.35],"sacks_quiet":["nod",-.2],"sacks_king":["nod",.3],"sacks_tell":["startle",-.4],"lost":["explain",-.3],"back":["explain",.7],"apple":["offer",.7],"apple_gift":["offer",.9],"ale":["offer",.8],"meal":["offer",.8],"fish":["nod",.4],"broke":["explain",.2],"cart":["nod",.4],"cart_go":["nod",.6],"scares_all":["laugh",.9],"letter":["whisper",.5],"letter_got":["explain",.6],"letter_back":["laugh",1.0],"room_up":["greet",.8],"sold":["laugh",.8],"shop":["offer",.8],"trophies":["offer",.8],"beyond":["explain",-.2],"abbey":["explain",-.1]}
SAD={'clemens':-.1,'katharina':-.2,'heinrich':-.1,'vinzenz':-.05}
SPEED=dict(anni=1.5,clemens=.72,heinrich=.8,gustav=.85,adelheid=.9)
for w in DAY:
    p=G+f'residents/{w}.json'; o=json.load(open(p))
    o.update(errand='settler',talk='settler',speed=SPEED.get(w,1.0),day=DAY[w],home=dict(house="",at=HOME[w]),topics=[list(t) for t in T[w]]+[["bye",BYE.get(w,"또 올게요.")]],lines=W[w],
      moods={k:[MOOD.get(k,["explain",.3])[0],round(MOOD.get(k,["explain",.3])[1]+SAD.get(w,0),2)] for k in W[w]},chats=[])
    json.dump(o,open(p,'w'),ensure_ascii=False,indent='\t')
    for sub,src in (('',W),('harm/',H),('lore/',O),('deeds/',D),('season/',SE)):
        if w in src:
            d=G+f'talk/{sub}{w}'; os.makedirs(d,exist_ok=True); json.dump(src[w],open(f'{d}/{w}.json','w'),ensure_ascii=False,indent='\t')
            m=f'{d}/{w}_mouth.json'
            if not os.path.exists(m) and '--stub' in sys.argv: json.dump({},open(m,'w'))
