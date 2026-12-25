"""골목의 아침 새소리. 녹음 하나를 잘라 가까운 새와 먼 새로 겹치고 바람을 깔아, 이음매 없이 도는 48초로 만든다.

python birds.py <birds-isaiah658.ogg> <나올 .ogg>
"""
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfiltfilt, fftconvolve
sr=44100
x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',sys.argv[1],'-ac','1','-ar',str(sr),'-f','f32le','-'],capture_output=True).stdout,np.float32)
x=sosfiltfilt(butter(4,1500,'hp',fs=sr,output='sos'),x)
L=48*sr; rng=np.random.default_rng(5); out=np.zeros((L,2))
def clip(a,b,f=.25):
    y=x[int(a*sr):int(b*sr)].copy(); n=int(f*sr); w=np.linspace(0,1,n); y[:n]*=w; y[-n:]*=w[::-1]; return y
def ring(sec,cut):      # 멀리서 울리는 새소리
    n=int(sec*sr); t=np.arange(n)/sr; r=rng.normal(size=(n,2))*np.exp(-t*6.9/sec)[:,None]
    r=sosfiltfilt(butter(2,cut,'lp',fs=sr,output='sos'),r,axis=0); return r/np.sqrt((r**2).sum(0))
near,far=ring(1.1,6500),ring(1.9,3600)
def put(y,at,g,pan,dry,rev):
    y2=np.stack([y*np.cos(pan),y*np.sin(pan)],1)*dry
    w=np.stack([fftconvolve(y,rev[:,c]) for c in (0,1)],1)*(1-dry)
    w[:len(y2)]+=y2; idx=(int(at*sr)+np.arange(len(w)))%L; np.add.at(out,idx,w*g)
for a,b,at,g,pan,dry,rev in [(0,9.2,0,.8,.45,.5,near),(9,17.2,13,.75,1.1,.45,near),(17,20.8,25,.55,.3,.4,near),(24.6,28.3,34,.4,1.2,.3,near),
  (0,17,20,.42,1.2,.0,far),(3,20.5,40,.36,.3,.0,far),(5,14,5,.3,.9,.0,far)]:
    put(clip(a,b),at,g,pan,dry,rev)
air=np.fft.irfft(np.fft.rfft(rng.normal(size=(L,2)),axis=0)*(1/(1+(np.fft.rfftfreq(L,1/sr)/260)**1.4))[:,None],axis=0)
air*=.012/air.std()*(1+.35*np.sin(np.arange(L)/L*2*np.pi*3))[:,None]
out=out/np.abs(out).max()*.55+air
subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(sr),'-ac','2','-i','-','-c:a','libvorbis','-q:a','4',sys.argv[2]],input=out.astype(np.float32).tobytes())
print(out.std(),np.abs(out).max())
