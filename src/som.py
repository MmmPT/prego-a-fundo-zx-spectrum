# transforma registos do AY em som
import numpy as np, subprocess
VOL=np.array([0,.0137,.0205,.0291,.0423,.0618,.0847,.1369,.1691,.2647,.3527,.4499,.5704,.6873,.8482,1])
def render(fr,fn):
    S=882*4; n=len(fr)*S; rng=np.random.default_rng(1); A=np.array(fr); mix=np.zeros(n)
    ph=np.cumsum(np.repeat(110840/(2*A[:,3])*1.0,S)/(44100*4)); bits=rng.integers(0,2,int(ph[-1])+2); nz=bits[ph.astype(int)]
    for c in range(3):
        f=np.repeat(110840/A[:,c],S)/(44100*4); sq=(np.cumsum(f)%1<.5); usen=np.repeat((A[:,4]>>(3+c)&1)==0,S)
        mix+=(sq&(~usen|(nz==1)))*np.repeat(VOL[A[:,5+c]],S)
    x=mix.reshape(-1,4).mean(1); x=x-np.convolve(x,np.ones(2205)/2205,'same'); x=x/abs(x).max()*.8
    k=np.linspace(1,0,22050); x[-22050:]*=k
    subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar','44100','-ac','1','-i','-',*(['-b:a','160k'] if fn.endswith('mp3') else []),fn],input=(x*32767).astype('<i2').tobytes(),check=True); return len(x)/44100
