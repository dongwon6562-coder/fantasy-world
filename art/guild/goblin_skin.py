# 고블린의 머리 살갗: 얼룩과 붉은 코, 귀 끝, 눈가의 그늘
import numpy as np, cv2; from PIL import Image
a=np.asarray(Image.open('/root/build/resident_goblin/head_color.png').convert('RGB'),np.float32)/255; N=a.shape[0]; pos=np.load('/root/build/resident_goblin/head_pos.npy'); rng=np.random.default_rng(7)
def noise(n,s):
    x=cv2.resize(rng.standard_normal((n,n)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC); return x/x.std()
z=np.load('/root/build/resident_goblin/body.npz',allow_pickle=True); r=z['rest'].astype(float); g=lambda n:z['g_'+n]>.5
nose=r[g('nose_region')]; tip=nose[np.argmax(nose[:,2])]; eyes=[r[g(s+'_eye')].mean(0) for s in('left','right')]
blob=lambda p,s: np.exp(-(((pos-p)/s)**2).sum(-1)).astype(np.float32)
c=a**2.2
bald=np.clip((pos[...,1]-eyes[0][1]-.035)/.02,0,1)*1.; bald=np.maximum(bald,np.clip((tip[2]-.075-pos[...,2])/.02,0,1)*(np.abs(pos[...,0])<.082)*np.clip((pos[...,1]-tip[1]+.03)/.02,0,1))[...,None]
soft=cv2.GaussianBlur(c,(0,0),14*N/2048); wide=cv2.GaussianBlur(c,(0,0),90*N/2048); face=np.median(c[(np.abs(pos[...,0])<.05)&(pos[...,2]>tip[2]-.05)],0)
c=c*(1-bald)+face*.92*np.clip(soft/wide,.8,1.2)*np.exp(noise(500,1)*.035)[...,None]*bald   # 머리털 자국을 지운다
patch=np.clip(noise(26,1)*.6+noise(70,1)*.4-.75,0,1)*np.clip((pos[...,1]-tip[1]-.02)/.06,0,1)+np.clip(noise(120,1)-1.3,0,1)*.7
c*=np.exp(-patch[...,None]*np.array([.55,.40,.55],np.float32)*1.5)
warm=blob(tip,[.020,.016,.03])*.9+np.clip((np.abs(pos[...,0])-.078)/.012,0,1)*.8+sum(blob(e+[0,-.012,.01],[.020,.010,.03]) for e in eyes)*.5
c*=1+warm[...,None]*np.array([.75,.05,.10],np.float32)
c*=np.exp(-sum(blob(e+[0,.006,.012],[.024,.016,.03]) for e in eyes)[...,None]*np.array([.7,.75,.6],np.float32))
c*=np.array([.62,.66,.60],np.float32)
dirt=np.clip(noise(12,1)*.5+noise(33,1)*.5-.1,0,1.4); c*=np.exp(-dirt[...,None]*np.array([.42,.36,.42],np.float32))
fold=blob(tip+[0,.030,-.012],[.012,.012,.02])*.5+sum(blob(tip+[s*.021,-.014,-.018],[.005,.014,.02])+blob(e+[s*.017,-.056,0],[.012,.017,.03])*.8+blob(e+[-s*.004,-.015,.008],[.017,.007,.02])*1.1 for e,s in zip(eyes,(1,-1))); c*=np.exp(-fold[...,None]*np.array([.85,.95,.75],np.float32))
mouth=blob(tip+[0,-.027,-.012],[.034,.0065,.03]); c*=np.exp(-mouth[...,None]*np.array([.55,1.1,.8],np.float32))
A,B=eyes[1]+[-.012,.040,0],eyes[1]+[.010,-.050,0]      # 눈을 지나는 흉터
q=pos[...,:2]-A[:2]; ab=(B-A)[:2]; u=np.clip((q@ab)/(ab@ab),0,1); dist=np.linalg.norm(q-u[...,None]*ab,axis=-1)+.0009*noise(60,1)*.5; scar=np.exp(-(dist/.0016)**2)*np.clip((pos[...,2]-tip[2]+.07)/.02,0,1)*np.sin(np.pi*np.clip(u,.02,.98))**.4
c=c*(1-scar[...,None]*.8)+np.array([.26,.15,.12],np.float32)*scar[...,None]*.8; c*=np.exp(-np.exp(-((dist-.0040)/.0014)**2)*.5*(scar*0+1)*np.clip((pos[...,2]-tip[2]+.07)/.02,0,1))[...,None]
Image.fromarray((c.clip(0,1)**(1/2.2)*255+.5).astype(np.uint8)).resize((1024,1024),Image.LANCZOS).save('/root/work/guild/goblin_head_color.webp',quality=93)
# 팔과 다리
def dull(c,t,k=.85):
    l=(c@np.array([.25,.62,.13],np.float32))[...,None]; return (l+(c-l)*(1-k))*np.array(t,np.float32)
T='/home/user/fantasy-world/game/people/textures/'
arm=np.asarray(Image.open(T+'arms_color.webp').convert('RGB'),np.float32)/255; N=arm.shape[0]
gn=dull(arm**2.2,[.20,.27,.105]); m=np.clip(noise(40,1)*.6+noise(110,1)*.5-.8,0,1)
gn*=np.exp(-m[...,None]*np.array([.7,.5,.7],np.float32)); gn*=np.exp(noise(9,1)[...,None]*np.array([.10,.05,.08],np.float32))
save=lambda c,p: Image.fromarray((c.clip(0,1)**(1/2.2)*255+.5).astype(np.uint8)).save(p,quality=92)
save(gn,'/root/work/guild/goblin_arms_color.webp'); mean=np.median(gn.reshape(-1,3),0); print('arm',mean,'head',np.median((c.clip(0,1)).reshape(-1,3),0))
N=1024; m=np.clip(noise(40,1)*.6+noise(110,1)*.5-.6,0,1)
leg=mean*np.exp(noise(8,1)*.10+noise(300,1)*.05)[...,None]*np.exp(-m[...,None]*np.array([.7,.5,.7],np.float32))
save(leg,'/root/work/guild/goblin_legs_color.webp')
h=cv2.GaussianBlur(noise(180,1)*.6+noise(420,1)*.5,(0,0),1); gx,gy=cv2.Sobel(h,cv2.CV_32F,1,0,scale=1/8),cv2.Sobel(h,cv2.CV_32F,0,1,scale=1/8); n=np.stack([-gx*.9,gy*.9,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save('/root/work/guild/goblin_legs_normal.webp',quality=92)
Image.fromarray((np.stack([np.ones_like(h),.6+h*.03,h*0],-1).clip(0,1)*255).astype(np.uint8)).save('/root/work/guild/goblin_legs_orm.webp',quality=90)
