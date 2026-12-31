"""길 위에서 만나는 이름 있는 사람 셋의 모습, 말, 하루. `python3 folk.py look`은 모습만, `python3 folk.py`는 말과 하루를 적는다. 쓰는 법은 ../southrooms/folk.py와 같다."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
IN = os.path.join(HERE, "../roadinn")
src = open(os.path.join(IN, "folk_look.py")).read().split("put('adelheid'")[0].replace("__file__", repr(os.path.join(IN, "folk_look.py")))
exec(src)
if sys.argv[1:] == ["look"]:
    put('griselda','떠돌이 장수 그리젤다','woman','woman',{30:.52,27:.44},[.45,1.1,.05],4401,1.15,'woman_middle',1.55,[.80,.69,.59],[.5,.25,.8,.6],[.90,.73,.62],'veiled','none',.3,[1.05,1.1,.45],'gown skirt veil satchel pouch shoes',N,'green',('F3',.94,1.06),BR,
        dict(gown=W(.055,.105,.105,s=.5),skirt=W(.115,.075,.045,s=.6),veil=W(.30,.085,.05,s=.4),waistapron=L(.45,.38,.28,s=.6),leather__satchelstrap=LE(.15,.08,.04)),dict(cheek_wide=2,mouth_wide=2.5,lips_full=1,eye_big=1.2,nose_wide=1),freckles=.7,moles=3)
    put('valeska','떠돌이 검객 발레스카','woman','woman',{13:.46,20:.32,8:.22},[-.7,.95,.6],4402,.55,'woman_middle',.85,[.86,.765,.68],[.2,.3,.25,.2],[.95,.80,.70],'braid','none',.06,[1.0,1.08,.25],'trousers shirt tunic sash pouch shoes',{**M,"SLEEVES":"long","TUNIC":".03"},'grey',('F2',.93,.97),BK,
        dict(shirt=W(.12,.028,.032,s=.45),tunic=W(.12,.028,.032,s=.45),trousers=W(.045,.042,.045,s=.5),leather__belt=LE(.05,.03,.02),leather__shoes=LE(.035,.025,.02)),dict(cheek_wide=1.5,lips_full=1,eye_big=1,chin_out=.5,brow_low=.5),moles=1,tired=.15)
    put('anselm','이야기꾼 안젤름','man','old',{14:.50,7:.46},[-.45,-.9,-.3],4403,.95,'man_old',1.2,[.86,.755,.665],[.95,.35,1.0,.85],[.94,.78,.68],'capped','full',1.0,[1.4,1.6,.4],'trousers shirt tunic sash hood satchel shoes hat',{**M,"HAT":"felt"},'blue',('M5',.86,.88),GY,
        dict(shirt=L(.52,.45,.34,s=.5),tunic=W(.085,.075,.11,s=.5),trousers=W(.07,.055,.045,s=.55),hood=W(.19,.12,.055,s=.5),hat=W(.05,.043,.04,s=.5),leather__satchelstrap=LE(.12,.065,.035)),dict(nose_long=1.5,nose_wide=1,cheek_wide=1,hollow=1),spots=22,moles=2)
    sys.exit()
W, H, O, D, SE = {}, {}, {}, {}, {}
W['griselda'] = dict(
 hello=["어이, 거기 젊은 다리! 잠깐 쉬었다 가. 보는 건 공짜야.","그리젤다. 집은 이 등짐이고, 가게는 이 깔개고. 이사하는 데 숨 열 번이면 돼."],
 again=["또 만났네! 길이 좁은 건지, 우리가 부지런한 건지."], morning=["아침 첫 손님은 깎아 주는 법인데, 나는 그런 법 몰라."],
 late=["밤길에 불빛 보고 왔지? 다들 그래. 앉아. 불은 돈 안 받아."],
 close=["어머, 물건 밟겠다! 내 전 재산이야!"], bye=["살펴 가! 무거운 건 나한테 팔고 가고!"], goodnight=["짐은 베고 자. 그래야 아침에도 있어."],
 shop=["자, 골라 봐. 왕도 나한테서 냄비를 샀어. 진짜야. 돈도 냈고."], sold=["좋은 눈이네! 나는 아까워서 못 쓰던 건데."], broke=["동전이 모자라네. 외상? 내일은 내가 여기 없는데?"],
 trophies=["어디, 꺼내 봐. 징그러운 게 비싸. 도시 사람들은 이빨 하나에도 이야기를 사거든."], trophies_done=["아이고, 이걸 맨손으로 뽑았어? 자, 세어 봐. 나 셈은 정직해."],
 road=["하루는 왕의 길, 하루는 호숫가, 하루는 광산 쪽. 나흘째에는 포도 언덕 들판에서 다 같이 만나. 이십 년을 그렇게 돌았어.","길은 안 변해. 사람이 변하지. 요새는 수레보다 산적이 먼저 인사를 하더라고."],
 pack=["이거? 사람 하나 무게야. 처음엔 내가 졌고, 이제는 얘가 나를 받쳐 줘.","맨 밑 상자는 안 팔아. 열어 달라고도 하지 말고. 거기 든 건 값이 없거든."],
 places=["걷다 보면 별게 다 있어. 왕의 길 밀밭에 누워 있는 돌 얼굴 봤어? 코가 나만 해. 손바닥에 동전도 있고.","언덕길 숲에는 버섯이 동그랗게 난 데가 있는데, 나는 거기서 낮잠을 잤다가 이틀을 잃어버렸어. 웃지 마. 진짜야."],
 light=["손에서 빛이! 너 그거 팔 생각 없어? 없겠지. 그래도 물어는 봐야지."], fire=["불은 저 돌 안에다! 내 담요는 밖에다!"], fire_close=["얘! 천에 불똥 튀어!"],
 ice=["여름에 그걸로 물고기를 싸면 두 배는 받겠다."], healed=["아이고, 어깨가! 이십 년 묵은 어깨가!"], wind=["내 모자! 내 천! 내 장사!"],
 hurt=["어디 봐. 앉아. 천은 하나 공짜로 줄게. 하나만이야."], rain=["비 오는 날 장사가 제일 잘돼. 다들 여기 천막 밑으로 뛰어들거든."],
 friend=["네 자리는 비워 뒀어. 깔개 이쪽 모서리. 거기 앉는 사람은 손님 아니야."], gift=["나한테 그냥 준다고? 파는 게 아니고? 나 이런 거 어떻게 하는지 모르는데."],
 story=["밑의 상자 말이야. 아이 신발이 들었어. 한 켤레. 내가 만든 거야. 신발 가게를 했었거든. 북쪽 문 가까운 데서.","문이 닫히던 겨울에 우리 딸이 저쪽에 있었어. 아홉 살이었으니까, 지금은 그 신발이 안 맞겠지. 그래도 길을 돌다 보면 누가 들은 말이라도 있을까 해서."])
W['valeska'] = dict(
 hello=["거기까지. 허리에 찬 게 장식인지 아닌지부터 보자.","발레스카. 이긴 사람 이름만 외워. 그러니까 네 이름은 아직 묻지 않을게."],
 again=["왔네. 발소리가 조금 가벼워졌어."], morning=["아침에 천 번 휘둘러. 오백 번까지는 팔이 하는 거고, 그다음부터가 연습이야."],
 late=["밤에는 안 싸워. 불빛에 속는 건 너만이 아니거든."],
 close=["한 걸음 뒤로. 칼을 뽑을 거리는 늘 남겨 둬."], bye=["어깨에 힘 빼고 걸어."], goodnight=["칼은 오른손 닿는 데에 두고 자."],
 duel_ask=["좋아. 먼저 셋을 맞히는 쪽이 이겨. 죽이지는 않아. 아프기는 할 거야."], duel_no_blade=["맨손으로? 칼부터 구해 와. 창이든 도끼든 상관없어."], duel_hurt=["그 몸으로는 안 해. 나으면 와. 핑계 대는 거 싫어하니까, 이기고도 찜찜해."],
 duel_done=["오늘은 끝났어. 같은 칼은 하루에 한 번만 봐. 그래야 생각을 하지."], duel_start=["와."],
 duel_win0=["하. 처음인데. 어깨가 열리는 걸 본 거야? 좋아. 네 이름, 물어볼게."], duel_win1=["두 번째는 운이 아니지. 네 칼 줘 봐. 날을 이렇게 세워 두면 덜 튕겨."], duel_win2=["졌어. 숨기던 것까지 다 썼는데. 이제는 내가 배우러 와야겠네."],
 duel_lose=["셋. 끝. 오른발이 먼저 나가면 다음이 보여. 고쳐 와."], duel_end=["그만. 거기까지."],
 travel=["칼을 배우러 다녀. 일곱 나라에 일곱 가지 칼이 있어. 지금까지 넷을 봤고.","아우렌펠트의 칼은 솔직해. 맞는 것까지 솔직하지. 카르둔의 칼은 무겁고, 벨마레의 칼은 웃으면서 들어와."],
 camp=["높은 길 옆에 식은 모닥불이 있어. 화살이 셋 박혀 있고. 다툰 자리야. 넷이 숲으로 뛰었고 돌아온 발은 없어.","누가 이겼는지는 몰라. 그런 데가 제일 싫어. 끝이 안 적힌 싸움."],
 grave=["호수로 가는 길 옆에 칼이 꽂힌 무덤이 있어. 이름은 없고 투구만 있지. 갈 때마다 꽃이 새것이야.","나는 거기서 칼을 뽑아 본 적이 없어. 예의 같은 게 아니라, 그 사람이 뽑지 말라고 할 것 같아서."],
 light=["눈부셔. 싸울 때 그거 쓰면 나는 졌다고 안 해."], fire=["불이라. 거리 재기가 까다롭네. 재밌겠다."], fire_close=["비켰어. 다음에는 안 비키고 벤다."],
 ice=["발밑을 얼리는 건 치사한데, 나라면 매번 쓰겠다."], healed=["베인 자리가 없어졌네. 흉터는 남겨 줘. 이름을 외우는 방법이야."], wind=["바람도 결이 있어. 방금 건 왼쪽이 비었어."],
 hurt=["피부터 막아. 이긴 싸움에서 죽는 사람이 제일 많아."], rain=["비 오는 날은 땅이 먼저 배신해. 그래서 연습하기 좋아."],
 friend=["앉아. 네 앞에서는 칼을 풀어 놔도 되겠더라. 자랑스러워해도 돼. 몇 명 없거든."], gift=["나 줘? 음. 갚을 게 칼밖에 없는데. 알았어. 언젠가."],
 story=["스승이 있었어. 이긴 다음에는 꼭 상대를 일으켜 세우라고 했지. 나는 한 번 안 그랬어. 이긴 게 너무 좋아서.","그 사람은 그날 밤 칼을 묻고 마을을 떠났어. 이름도 바꿨대. 그 뒤로는 셋을 세면 멈춰. 이긴 걸 아는 데에는 셋이면 충분하거든."])
W['anselm'] = dict(
 hello=["허허, 발소리가 젊구먼. 앉게. 늙은이 옆자리는 늘 비어 있네.","안젤름일세. 이야기를 팔러 다니지. 값은 들어 주는 것이고."],
 again=["또 자네군. 지난번 이야기는 어디까지 했더라. 아니, 말하지 말게. 다른 걸 하지."], morning=["아침에는 이야기가 안 나와. 이야기도 어둠을 타야 날거든."],
 late=["불이 알맞게 탔네. 이야기 하나 하기 딱 좋은 불이야."],
 close=["허허, 귀는 먹지 않았네. 거기서도 들려."], bye=["가다가 이야깃거리를 만나면 주워 오게."], goodnight=["이야기의 끝은 꿈에서 듣게나."],
 tale_day=["해가 있을 때는 목을 아껴야지. 저녁에 불가로 오게. 불이 있어야 그림자도 한몫을 하네."], tale_tired=["오늘은 여기까지. 하룻밤에 둘을 들으면 둘 다 잊는 법일세."],
 tale0=["옛날에 일곱 왕이 큰 돌 사람을 세웠다네. 서로 싸우지 않겠다는 약속의 얼굴이었지. 눈이 하도 높아서 새들도 그 위로는 날지 않았어.","황제가 돌아가신 해 겨울에, 아무도 밀지 않았는데 그 돌이 누웠네. 밤새 눈이 왔는데 넘어진 자리에만 눈이 없었다지.","지금도 밀밭에 누워 있어. 왕의 길에서 남쪽을 보면 코가 보일 걸세. 손바닥에 동전을 놓는 사람은 아직 약속을 믿는 사람이고."],
 tale1=["포도밭 할아범이 젊었을 때 일이야. 하늘에서 푸른 것이 떨어졌네. 소리는 없었어. 다만 온 마을의 개가 한꺼번에 입을 다물었지.","아침에 가 보니 들판이 그릇처럼 파였고 가운데에 돌이 박혀 있더래. 뜨겁지 않고 차가웠다는구먼. 손을 댄 사람은 그날 밤 모두 같은 꿈을 꾸었네. 무슨 꿈이었는지는 아무도 말을 안 해.","그 돌은 밤이면 아직 빛나. 호수에서 포도 언덕으로 가는 길, 북쪽 들판에 있네."],
 tale2=["북쪽 숲에 갈비뼈로 된 집이 있어. 들보 하나하나가 갈비지. 산만 한 짐승이 누웠던 자리야.","사람들은 용이라고 하지만, 용은 뼈를 남기지 않네. 저것은 용이 무서워하던 것이야. 그걸 창 하나로 잡은 사람이 있었어. 누군지 아나? 광부의 막내딸이었네.","광산으로 올라가는 길에서 바람이 노래하거든 서쪽을 보게. 뼈가 부르는 걸세. 갈비 안쪽에 부러진 창끝이 아직 있어."],
 tale3=["궁에서 도망친 시종이 하나 있었네. 이름은 말하지 않겠네. 그 사람이 싫어할 테니까.","고개 밑 바위틈에 들어가서 예순 해를 살겠다고 했어. 벽에 금을 하나씩 그으면서. 나는 젊을 때 거기서 하룻밤을 잤네. 그 사람이 잠결에 자꾸 찻잔 이야기를 하더군.","지금은 비었을 거야. 책은 있을 걸세. 고갯길 올라가다 큰 돌이 지붕처럼 얹힌 데를 찾게. 읽거든, 소리 내어 읽지는 말고."],
 tale4=["호수 밑에 사람이 산다는 말을 믿나? 어부들은 웃지. 그런데 웃는 어부들도 밤에는 가운데로 안 나가네.","어느 날 배가 하나 뭍으로 올라왔어. 노 젓는 사람도 없이, 물에서 스무 걸음이나 떨어진 풀밭까지. 뱃전에는 손톱자국이 넷 나 있었지. 끌고 온 게 아니야. 밀어 준 거지. 안에 있던 아이는 살아 있었거든.","그 아이가 누구냐고? 허허. 수영을 못하는 이야기꾼이 되었다네."],
 tale5=["늪가에 마른 우물이 있네. 물이 없는데도 두레박은 젖어서 올라왔대. 마을에서 우물을 버린 까닭이지.","나는 거기에 동전을 하나 던졌어. 소원은 이야기가 떨어지지 않게 해 달라는 거였네. 바닥에 닿는 소리가 나지 않더군. 지금도 가끔 귀를 기울여. 아직 떨어지는 중인가 하고.","그러니 자네도 하나 던져 보게. 대신 무엇을 빌었는지는 나한테도 말하지 말게. 이야기꾼은 입이 싸거든."],
 tale_all=["이제 자네한테 들려줄 게 없네. 여섯을 다 들은 사람은 자네가 셋째야. 이제부터는 자네 이야기를 내가 하고 다니지. 괜찮겠나?"],
 trade=["이야기꾼은 이야기를 팔아 살지. 그런데 요새는 다들 하나만 물어. 황제가 정말 병으로 갔느냐고. 그건 팔지 않네. 나도 모르니까.","아는 척하는 이야기꾼은 많아. 그런 사람 옆에는 앉지 말게. 모르는 걸 모른다고 하는 것도 재주일세."],
 light=["손끝에서 달이 떴군. 이건 이야기에 넣어야겠어."], fire=["불을 부를 줄 아는 손이라. 부싯돌 장수가 울겠네."], fire_close=["수염! 이 수염이 마흔 해일세!"],
 ice=["허허, 여름에 겨울을 꺼내는구먼."], healed=["눈이. 아니, 글씨가 보이네. 저기 저 나무에 새긴 글씨가."], wind=["바람이 이야기를 채 가는군. 어디서 들려주려나."],
 hurt=["피를 흘리며 온 영웅은 이야기에서나 멋있지. 앉게, 어서."], rain=["비는 좋은 손님이야. 끝까지 듣고 가거든."],
 friend=["자네가 오면 이야기가 절로 나와. 듣는 귀가 반을 하는 걸세."], gift=["이 늙은이한테? 이건 값을 못 매기겠는걸. 이야기로도 못 갚아."],
 story=["나는 글을 못 읽네. 놀랐나? 평생 아무한테도 말을 안 했어. 들은 것을 다 외운 거야. 잊을까 봐 날마다 하나씩 소리 내어 했지. 그게 일이 됐고.","요새는 가끔 가운데가 비어. 그럼 지어내네. 그러니 자네가 들은 것 가운데 하나쯤은 내가 만든 걸지도 몰라. 어느 것인지는, 허허, 나도 몰라."])
def h(who, **k): H[who] = {a: [b] for a, b in k.items()}
h('griselda',pain="아얏! 이 손님이!",beg="상자. 밑의 상자만은.",saved="아이고. 나 아직 외상값 안 받았는데 갈 뻔했네.",witness="사람 살려! 그만둬!",murder="어떡해. 숨을 안 쉬어. 얘, 눈 좀 떠 봐.",fear="가까이 오지 마. 다 가져가. 그냥 가.",victim="여기 봐. 흉이 졌어. 네가 준 건 값도 못 받아.",sorry="미안하다는 말은 무게가 없어. 내 짐 하루 져 봐. 그럼 들어 줄게.",unforgiven="아직이야. 이건 안 깎아 줘.",wounded="등짐이 한쪽으로 기우네. 괜찮아. 길도 기울었는데 뭘.",hero="네가 사람을 살렸다며! 오늘은 아무거나 하나. 아니, 하나 깎아 줄게.",mourn_other="오늘은 깔개를 반만 폈어. 나머지 반은 그 사람 자리야.")
h('valeska',pain="큭. 셋을 안 셌는데.",beg="칼을. 손에 쥐여 줘.",saved="갚을 게 생겼네. 나 그런 거 잘 안 잊어.",witness="칼 내려. 지금.",murder="이건 싸움이 아니었어.",fear="뽑지 않는 게 좋을 거야. 이번엔 셋에서 안 멈춰.",victim="여기 이 흉터는 이름을 안 외워. 부끄러운 이름이라서.",sorry="무릎 꿇지 마. 그런 거 싫어해. 다음에 누가 쓰러지면 일으켜 세워. 그러면 돼.",unforgiven="아직 네 앞에서 등을 못 돌리겠어.",wounded="왼손으로도 휘둘러. 원래 그러려고 배운 거니까.",hero="쓰러진 사람을 일으켰다며. 그게 이기는 거야.",mourn_other="칼을 하루 안 뽑았어. 그 사람 몫으로.")
h('anselm',pain="아이고!",beg="아직. 끝을 안 했는데.",saved="허허. 내 이야기가 여기서 끝나는 줄 알았지.",witness="멈추게! 멈춰!",murder="이런 끝은. 이런 끝은 아무도 듣고 싶지 않네.",fear="가게. 자네 이야기는 하지 않겠네.",victim="자네가 나오는 이야기를 하나 만들었네. 무서운 이야기야.",sorry="용서하는 이야기는 길어. 앉아서 처음부터 끝까지 듣겠나?",unforgiven="아직 그 이야기는 가운데쯤일세.",wounded="허허, 팔이 아프니 손짓을 못 하겠네. 이야기가 반토막이야.",hero="들었네! 벌써 세 마을에서 자네 이야기를 했어. 조금 보탰네.",mourn_other="오늘은 그 사람 이야기를 하겠네. 짧지만, 좋은 이야기야.")
def o_(who, **k): O[who] = {a: b if isinstance(b, list) else [b] for a, b in k.items()}
o_('griselda', emperor_rumors=["그해 겨울에 수도에서 검은 천을 찾는 사람이 왔어. 황제가 돌아가셨다는 소식이 나기 사흘 전에.","장사꾼은 날짜를 틀리지 않아. 장부에 적거든. 사흘 전이야. 누가 미리 알고 있었던 거지."])
def d(who, **k): D[who] = {a: [b] for a, b in k.items()}
d('griselda',brave="그 큰 걸 네가 잡았다며? 이빨 남았어? 나한테 먼저 보여 줘야지!",dark="길에서는 이름이 발보다 빨라. 네 이름도 왔더라. 안 좋은 쪽으로.",warm="여관마다 네 이야기야. 네 덕에 나도 아는 사람이라고 밥을 얻어먹었어.")
d('valeska',brave="들었어. 이제는 내가 먼저 청할 차례인가.",dark="칼은 잘 쓰는데 쓰는 데를 잘못 골랐다던데.",warm="사람들이 네 이름을 말할 때 어깨에 힘이 빠지더라. 그거 어려운 거야.")
d('anselm',brave="자네가 잡은 그것 말일세. 이야기에서는 머리를 셋으로 늘렸네. 괜찮지?",dark="자네 이야기를 해 달라는 사람이 있었네. 나는 안 한다고 했어.",warm="자네 이야기를 하면 아이들이 끝까지 안 자. 그게 제일 좋은 이야기지.")
def se(who, **k): SE[who] = {a: [b] for a, b in k.items()}
se('griselda',autumn="가을에는 장갑이 팔려. 다들 작년에 한 짝을 잃어버렸거든.",snow="눈길에서는 발자국이 간판이야. 내 발자국이 제일 깊어.",cold="담요 필요하지? 아니, 파는 거야. 내 건 안 줘.",spring="겨우내 못 만난 얼굴들을 다시 만나는 철이야. 안 나온 얼굴도 있고.")
se('valeska',autumn="낙엽이 떨어지기 전에 세 번 베. 올해는 네 번이 됐어.",snow="눈 위에서는 발이 거짓말을 못 해. 네 버릇도 다 적혀 있어.",cold="추우면 칼집이 얼어붙어. 가끔 뽑아 줘야 해.",spring="겨울을 난 풀은 질겨. 베 보면 알아.")
se('anselm',autumn="밤이 길어지는군. 이야기꾼한테는 풍년이지.",snow="눈 오는 밤에는 다들 조금 더 가까이 앉아. 그게 좋아.",cold="불에 더 다가앉게. 늙은이의 충고는 그것뿐일세.",spring="겨울을 넘긴 이야기는 싹이 난다네. 해마다 조금씩 달라져.")

CAMP = {n[-1]: (x, z, yaw) for n, x, z, yaw, _ in json.load(open(os.path.join(HERE, "camps.json")))}
import math
def at(camp, x, z):
    X, Z, y = CAMP[camp]; return [round(X + x * math.cos(y) + z * math.sin(y), 2), round(Z - x * math.sin(y) + z * math.cos(y), 2)]
LIGHT = ["dawn", "morning", "day", "dusk"]; DARK = ["nightfall", "night"]
def turns(order, by_day, by_night):
    """나흘에 한 바퀴. 하루마다 다른 쉼터에 있고, 넷째 날에는 셋이 모두 포도 언덕 들판(d)에 모인다"""
    out = []
    for n, camp in enumerate(order):
        for (x, z), (lx, lz), stay, do, more in by_day: out.append(dict(when=LIGHT, at=at(camp, x, z), look=at(camp, lx, lz), stay=stay, do=do.split(), wet=True, only=f"turn_{n}", **more))
        x, z, lx, lz, sx, sz = by_night; out.append(dict(when=DARK, at=at(camp, x, z), look=at(camp, lx, lz), stay=[150, 240], do=["nod", "loosen"], wet=True, only=f"turn_{n}", seat=at(camp, sx, sz), sit=.42, post=True))
    return out
ORDER = dict(griselda="abcd", valeska="bcad", anselm="cabd")
DAY = dict(
 griselda=turns("abcd", [((3.5, 1.75), (3.5, 6), [90, 150], "nod wipe", dict(post=True)), ((2.35, 2.2), (3.3, 2.6), [30, 50], "wipe nod", dict(post=True))], (1.34, .15, 0, .1, 1.72, .15)),
 valeska=turns("bcad", [((-4.6, -1.2), (-9, 1), [60, 110], "loosen nod", dict(post=True)), ((-2.6, 3.4), (-1, 9), [40, 70], "loosen nod", dict(post=True))], (-1.34, .05, 0, .1, -1.72, .05)),
 anselm=turns("cabd", [((0, -1.34), (0, 6), [150, 240], "nod laugh", dict(post=True, seat=None))], (0, -1.34, 0, 6, 0, -1.72)))
for n, one in enumerate(p for p in DAY["anselm"] if p["when"] is LIGHT): one.update(seat=at("cabd"[n], 0, -1.72), sit=.42)
T = dict(griselda=[("road","늘 이렇게 걸어 다녀요?"),("pack","짐이 정말 크네요."),("places","길에서 신기한 것도 봤어요?")],
 valeska=[("travel","왜 떠돌아다녀요?"),("camp","길에서 이상한 것 못 봤어요?"),("grave","무덤에도 가 봤어요?")],
 anselm=[("trade","이야기를 팔아요?")])
BYE = dict(griselda="또 봐요!", valeska="다음에 봐요.", anselm="잘 들었어요. 또 올게요.")
MOOD = eval("{" + open(os.path.join(IN, "folk_day.py")).read().split("MOOD={")[1].split("}\n")[0] + "}")
MOOD.update(road=["explain",.6],pack=["explain",.4],places=["whisper",.5],shop=["explain",.8],trophies=["explain",.7],trophies_done=["nod",.8],travel=["explain",.1],camp=["explain",-.2],grave=["explain",-.1],trade=["explain",.4],
 duel_ask=["nod",.4],duel_no_blade=["shrug",0],duel_hurt=["nod",-.2],duel_done=["nod",0],duel_start=["",.1],duel_win0=["laugh",.9],duel_win1=["nod",.6],duel_win2=["nod",.8],duel_lose=["explain",.3],duel_end=["nod",0],
 tale_day=["nod",.4],tale_tired=["laugh",.6],tale0=["explain",.3],tale1=["whisper",.3],tale2=["explain",.4],tale3=["whisper",-.1],tale4=["whisper",.4],tale5=["explain",.3],tale_all=["laugh",.8])
SPEED = dict(anselm=.72, griselda=.95, valeska=1.1)
G = os.path.join(HERE, "../../game/people/")
for w in DAY:
    p = G + f'residents/{w}.json'; o = json.load(open(p))
    o.update(errand='settler', talk='settler', speed=SPEED[w], day=DAY[w], home=dict(house="", at=at(ORDER[w][0], 0, -3.4)), topics=[list(t) for t in T[w]] + [["bye", BYE[w]]], lines=W[w], moods={k: MOOD.get(k, ["explain", .3]) for k in W[w]}, chats=[])
    json.dump(o, open(p, 'w'), ensure_ascii=False, indent='\t')
    for sub, src_ in (('', W), ('harm/', H), ('lore/', O), ('deeds/', D), ('season/', SE)):
        if w in src_:
            q = G + f'talk/{sub}{w}'; os.makedirs(q, exist_ok=True); json.dump(src_[w], open(f'{q}/{w}.json', 'w'), ensure_ascii=False, indent='\t')
