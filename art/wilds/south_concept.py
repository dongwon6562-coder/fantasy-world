import sys, numpy as np
sys.path[:0]=['/home/user/fantasy-world/art/wilds','/home/user/fantasy-world/art/mountain']
import os; os.environ.setdefault('OUT_DIR','/root/build/wilds')
from region import *
from scipy import ndimage as nd
from PIL import Image, ImageDraw, ImageFont
b=np.load('/root/build/wilds/broad.npz'); S=2
Ht=b['H'][::S,::S]; lt=b['level'][::S,::S]; nt=b['near'][::S,::S]
gx=BX+np.arange(0,2081,S); zs=np.arange(270+S,1311,S); x,z=np.meshgrid(gx,zs.astype(float))
RIV=[(1180,250),(1176,300),(1158,370),(1110,440),(1050,500),(1000,560)]
OUTF=[(985,740),(972,800),(1000,870),(1036,940),(1010,1020),(950,1090),(930,1180),(952,1250),(940,1330)]
LAKE=(985,630)
ROADS=[[(1080,168),(1010,260),(900,330),(800,420),(745,520),(730,610),(742,700),(800,780),(880,822),(975,838),(1080,850),(1200,830),(1330,780),(1440,740),(1540,700)],
 [(1602,66),(1620,170),(1590,290),(1610,400),(1590,520),(1560,620),(1540,700)],
 [(880,822),(850,900),(860,1000),(820,1090),(800,1190),(815,1320)]]
PATHS=[[(730,610),(640,650),(560,700),(500,760)],[(500,760),(440,840),(420,930),(400,985)],[(800,420),(660,430),(540,470),(420,520)],[(1540,700),(1640,770),(1720,860),(1770,960),(1760,1080)],[(1590,520),(1700,500),(1810,520)],[(860,1000),(1010,1130),(1180,1160),(1290,1120)],[(1770,960),(1860,980),(1930,990)]]
n1,n2,n3=fbm(x*.006,z*.006,701,4),fbm(x*.02,z*.02,702,3),fbm(x*.06,z*.06,703,2)
H=5+7*n1+3*n2+.5*n3
wine=smooth(1240,1500,x+60*n1)*smooth(300,460,z)
H+=wine*(15+13*n1+5*n2)
H+=smooth(560,240,x+70*n1)*(20+22*np.clip(1-abs(fbm(x*.01,z*.01,704,4))*2.2,0,1))
H+=smooth(980,1240,z+60*n1+30*np.sin(x*.01))*(12+26*np.clip(1-abs(fbm(x*.009,z*.009,705,4))*2.1,0,1))
H+=smooth(1900,2120,x+40*n1)*(38+46*np.clip(1-abs(fbm(x*.011,z*.011,708,5))*2,0,1))
def dist(l):
    while len(l)<4:
        l=[q for a,b_ in zip(l,l[1:]) for q in (a,((a[0]+b_[0])/2+5,(a[1]+b_[1])/2+4))]+[l[-1]]
    return seg(l,x,z)[0]
lev=np.full(x.shape,np.nan)
dl=np.hypot((x-LAKE[0])/1.35,z-LAKE[1])+34*fbm(x*.012,z*.012,706,3)
isl=np.hypot(x-1030,z-600)
for l,h in ((RIV,8),(OUTF,8)):
    d=dist(l); H=np.minimum(H,-2.5+.10*np.maximum(d-h,0)+.0022*np.maximum(d-h,0)**2); lev=np.where(d<h+1,-1.5,lev)
H=np.minimum(H,-8+.09*np.maximum(dl-120,0)*1.0+smooth(120,160,dl)*7.5+.0012*np.maximum(dl-160,0)**2)
lev=np.where(dl<152,-1.6,lev); H=np.where(isl<26,1.5,H); lev=np.where(isl<24,np.nan,lev)
w=smooth(0,90,z-270); H=H*w+(Ht[-1][None]*(1-w))
near=np.minimum.reduce([dist(l)-1.6 for l in ROADS]+[dist(l)-.2 for l in PATHS])
wood=np.clip(np.maximum.reduce([smooth(600,470,x+70*n1),smooth(.12,.3,fbm(x*.011,z*.011,709,3))*(1-smooth(80,10,abs(x-1560))),smooth(1060,1190,z+70*n1)*.95,smooth(1780,1880,x+50*n1)]),0,1)*smooth(150,190,dl)*smooth(5,12,near)
for p,r in (((735,640),85),((1545,700),90)): wood*=smooth(r,r+20,np.hypot(x-p[0],z-p[1]))
vine=(wine>.6)*(x<1790)*(z<980)*(z>430)*(n2>-.12)*(wood<.3)
fieldS=(x>600)*(x<1230)*(z<560)*(z>280)*(wood<.3)*(dl>190)+((x>560)*(x<1300)*(z>860)*(z<1040)*(wood<.3))
xt,zt=np.meshgrid(gx,np.arange(BZ,271,S).astype(float)); o=old_share(xt,zt)
wt=groves(xt,zt)*open_(xt,zt)*(1-(o>.5))+woods(xt,zt)*(o>.5); ft=(tilled(xt,zt)>.5)
H=np.concatenate([Ht,H]); L=np.concatenate([lt,lev]); N=np.concatenate([nt,near]); W=np.concatenate([wt,wood]); F=np.concatenate([ft,fieldS>0]); V=np.concatenate([np.zeros_like(ft),vine>0])
X,Z=np.concatenate([xt,x]),np.concatenate([zt,z])
g=np.gradient(nd.gaussian_filter(H,1.2),S); sh=np.clip(1-(g[0]+g[1])*.95,.45,1.35)[...,None]
paper=1+.05*fbm(X*.02,Z*.02,800,4)[...,None]
c=np.ones(H.shape+(3,))*[214,200,150]
cell=np.floor(X*.011+.6*np.sin(Z*.006))*7+np.floor(Z*.013+.5*np.sin(X*.007))*13
t=(np.sin(cell*12.9)*43758)%1
c=np.where(F[...,None],np.stack([222-20*t,196-10*t,116+30*t],-1),c)
c=np.where(V[...,None],np.where(((Z+.35*X)%12<5)[...,None],[126,120,66],[196,170,116]),c)
c=np.where((W>.4)[...,None],np.array([112,126,78])*(.85+.3*np.random.default_rng(1).random(H.shape))[...,None],c)
c=np.where((np.hypot(*g)>.7)[...,None],[170,156,134],c)
wat=~np.isnan(L)&(H<np.nan_to_num(L)); wat=nd.binary_closing(wat,iterations=2); c=c*sh*paper
c=np.where(wat[...,None],[112,150,164],c); c=np.where((nd.binary_dilation(wat,iterations=2)&~wat)[...,None],[70,84,88],c)
c=np.where((N<2.6)[...,None],[150,96,54],c)
im=Image.fromarray(np.clip(c,0,255).astype(np.uint8)).resize((1664,1664),Image.LANCZOS); K=1664/2080
d=ImageDraw.Draw(im,'RGBA'); import glob
fp='/home/user/fantasy-world/game/notebook/NanumPenScript-Regular.ttf'; f=lambda s:ImageFont.truetype(fp,s)
P=lambda a,b:((a-BX)*K,(b-BZ)*K)
def house(a,b,r=0):
    u,v=P(a,b); d.polygon([(u-8,v),(u-8,v-7),(u,v-14),(u+8,v-7),(u+8,v)],fill=(188,92,62,255),outline=(60,35,20,255))
g_=np.random.default_rng(4)
for p in (KORNAU,(700,640),(1545,690)):
    for k in range(13): house(p[0]+g_.uniform(-62,62),p[1]+g_.uniform(-46,46))
def tag(a,b,s,size=38,new=True,dx=0,dy=0):
    u,v=P(a,b); u+=dx; v+=dy; bb=d.textbbox((u,v),s,font=f(size),anchor='mm'); d.rounded_rectangle((bb[0]-10,bb[1]-5,bb[2]+10,bb[3]+5),9,fill=(250,240,212,235) if new else (232,220,190,190),outline=(120,60,30,255) if new else (120,100,70,150),width=2); d.text((u,v),s,font=f(size),anchor='mm',fill=(70,30,15) if new else (90,75,55))
def dot(a,b): u,v=P(a,b); d.ellipse((u-8,v-8,u+8,v+8),fill=(170,40,30,255),outline=(255,240,210,255),width=2)
for a,b_,s in ((856,-370,'밀밭 마을'),(1243,-300,'아우렌 다리'),(1484,-262,'길가 여관'),(1990,-330,'동쪽 관문'),(1620,50,'수도원'),(1730,215,'안개 늪'),(330,-20,'처음 벌판')): tag(a,b_,s,30,False)
u,v=P(BX,270)
for q in range(0,1664,26): d.line((q,v,q+14,v),fill=(150,40,30,230),width=4)
for a,b_,s in ((690,565,'1 호숫가 마을'),(1545,615,'2 포도 언덕 마을'),(400,1025,'3 물에 잠긴 동굴'),(1925,1030,'4 옛 무덤 굴'),(330,560,'5 사슴 숲'),(1850,470,'6 멧돼지 골짜기'),(1060,655,'7 섬의 예배당'),(470,730,'8 숯 굽는 집'),(1130,895,'9 물레방앗간'),(1750,1125,'10 더운 샘'),(1300,1165,'11 산적의 망대'),(830,1270,'12 벨마레로 가는 고개')): tag(a,b_,s,36)
for a,b_ in ((400,985),(1930,990),(1030,600),(500,765),(1012,870),(1760,1080),(1290,1120),(815,1300),(1810,520)): dot(a,b_)
tag(480,235,'여기까지가 지금 땅',30,False); tag(480,310,'여기부터 새 땅',36)
im.save('/mnt/project-files/south/map.jpg',quality=90); print('ok')
