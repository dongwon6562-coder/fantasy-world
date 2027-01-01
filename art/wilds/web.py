import numpy as np
from PIL import Image, ImageDraw, ImageFilter
g=np.random.default_rng(4); S=2048; im=Image.new('L',(S,S),0); d=ImageDraw.Draw(im); c=S/2+g.normal(0,40,2); m=19; a=np.sort(np.arange(m)/m*6.283+g.normal(0,.07,m)); R=[min((S/2-6)/max(abs(np.cos(q)),abs(np.sin(q))),S*.62) for q in a]
P=lambda i,f:(c[0]+np.cos(a[i%m])*R[i%m]*f,c[1]+np.sin(a[i%m])*R[i%m]*f)
for i in range(m): d.line([tuple(c),P(i,1)],fill=235,width=7)
for k in range(30):
    f=.05+.93*(k/30)**1.05
    for i in range(m):
        if g.random()<.07 or (k>20 and g.random()<.16): continue
        p,q=np.array(P(i,f+.02*i/m)),np.array(P(i+1,f+.02*((i+1)/m))); mid=(p+q)/2+(c-(p+q)/2)*.10*(1+.5*g.random()); pts=[tuple((1-t)**2*p+2*t*(1-t)*mid+t*t*q) for t in np.linspace(0,1,9)]; d.line(pts,fill=int(g.uniform(130,215)),width=5)
for _ in range(260): x,y=g.uniform(0,S,2); r=g.uniform(1,4); d.ellipse([x-r,y-r,x+r,y+r],fill=90)
b=im.filter(ImageFilter.GaussianBlur(16)).point(lambda v:int(v*.55)); l=np.maximum(np.asarray(im),np.asarray(b)); l=np.asarray(Image.fromarray(l).resize((512,512),Image.LANCZOS))
Image.fromarray(np.dstack([np.full((512,512,3),235,np.uint8),l])).save('/home/user/fantasy-world/game/wilds/textures/web.webp',quality=86,exact=True)
