import numpy as np, subprocess, json, os, sys
from som import render
FO=np.unpackbits(np.frombuffer(open('font.bin','rb').read(),np.uint8)).reshape(64,8,8).astype(bool)
Y,Wh,C,Rd=(255,255,0),(255,255,255),(0,255,255),(255,0,0)
MM=np.array([[c=='X' for c in l] for l in ('........','........','XXXXXX..','XX.X.XX.','XX.X.XX.','XX.X.XX.','XX.X.XX.','........')])
def big(im,t,row,col,n=None,sc=2):          # texto do jogo; n = letras ja' visiveis
    w=len(t)*8*sc; x0=(256-w)//2; h=8*sc
    for i,c in enumerate(t[:n]):
        g=np.kron(MM if c=='m' else FO[ord(c)-32],np.ones((sc,sc),bool)); im[row:row+h,x0+i*8*sc:x0+(i+1)*8*sc][g]=col
S=[]   # (origem, inicio, duracao, legenda, cor)
# cortes aos compassos do Racing Rock: 64 quadros cada, 32 compassos
S+=[('L',0,130,None,0),('L',131,128,None,0),('G',60,64,None,0),('G',460,64,None,0)]                          # introducao: loading, menu, semaforo
S+=[('G',524,128,'PRADO',Y),('G',1700,128,'CONTRA O TEMPO',Wh),('G',4008,128,'DESERTO',Y),('G',5072,128,'CURVAS FECHADAS',Wh)]
S+=[('G',7521,128,'NEVE',Y),('G',8754,128,'SOBE E DESCE',Wh),('G',11238,128,'NOITE',Y),('G',12458,128,'SEMPRE A FUNDO',Wh)]
S+=[('G',a,d,t,Y) for a,d,t in((5827,32,'VIRA !'),(9118,32,'SOBE !'),(8172,64,'PASSA !'),(7800,32,'TRAVA !'),(8917,32,'CUIDADO !'),(2729,64,'ACELERA !'))]
S+=[('G',3290-40,64,None,0),('G',10574-40,64,None,0),('G',14718-72,128,None,0),('G',14869,128,None,0)]        # chegadas e parabens
S+=[('F',0,228,None,0)]                                                                                      # logotipo e acorde final
FIMS=(3290,10574,14718,14869)
assert sum(x[2] for x in S[1:-1])==2048-128,sum(x[2] for x in S[1:-1])
need={}
for k,s in enumerate(S):
    if s[0]=='G':
        for i in range(s[2]): need.setdefault(s[1]+i,[]).append((k,i))
q=subprocess.Popen(['node','trail.js','260','rec'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)      # menu tal como aparece, com a musica escolhida
ME=[np.frombuffer(q.stdout.read(147456),np.uint8).reshape(192,256,3) for _ in range(200)]; q.kill(); q.wait()
p=subprocess.Popen('MOTOR=1 node trail.js 150 rec',shell=True,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL); G={}; n=0; last=max(need)
while 1:
    b=p.stdout.read(147456)
    if len(b)<147456: break
    if n in need: G[n]=np.frombuffer(b,np.uint8).reshape(192,256,3)
    n+=1
for i in range(60,124): G[i]=ME[i+20]
p.wait(); print('imagens lidas',n)
ld=np.fromfile('tr/load.rgb',np.uint8).reshape(-1,240,320,3)
m=open('menu.scr','rb').read(); logo=np.zeros((64,256,3),np.uint8); src=open('menu.py').read(); ns={}
for y in range(64):
    i=(y&0xC0)<<5|(y&7)<<8|(y&0x38)<<2
    for x in range(256):
        A=m[6144+(y>>3)*32+(x>>3)]
        if m[i+(x>>3)]>>(7-(x&7))&1: logo[y,x]=[(255 if A>>k&1 else 0) for k in(1,2,0)]
enc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','320x240','-r','50','-i','-','-vf','scale=1280:960:flags=neighbor,pad=1440:1080:80:60:black,format=yuv420p','-c:v','libx264','-crf','20','-preset','veryfast','-tune','animation','tr/v.mp4'],stdin=subprocess.PIPE)
fr=0; prev=None
for k,(o,a,d,t,c) in enumerate(S):
    for i in range(d):
        fb=np.zeros((240,320,3),np.uint8)
        if o=='L': fb=ld[min(a+i,len(ld)-1)].copy()
        elif o=='G':
            im=G[a+i].copy()
            if t:
                fast=d<=64; vis=99 if fast else i//2
                if fast or i<d-12:
                    if vis>0: im[16:39]=0; big(im,t,20,c,vis)
            fb[24:216,32:288]=im
        else:
            col=[(205,0,0)]*3 if i<3 else [(205,205,0)]*3 if 128<=i<131 else None
            if col: fb[:]=col[0]; fb[24:216,32:288]=0
            im=np.zeros((192,256,3),np.uint8); im[40:104]=logo
            if i>=64: big(im,'ZX SPECTRUM 128K',120,Wh)
            if i>=128: big(im,'2026 MmmPT',152,C)
            f=1 if i<208 else max(0,(227-i)/19); fb[24:216,32:288]=(im*f).astype(np.uint8)
        enc.stdin.write(fb.tobytes()); fr+=1
enc.stdin.close(); enc.wait(); print('quadros',fr)
# som: cassete, Racing Rock (registos do autor, tres vozes, com um acorde final em mi menor) e, por baixo, motor e choques da propria partida
N=fr*882; out=np.zeros(N)
L=np.fromfile('tr/load.raw','<i2')[:130*882]/32768; out[:len(L)]+=L*.75
R=[]
for l in open('musicas/1-prado.csv'):
    r=list(map(int,l.split(','))); R.append([max(1,r[2*c]|r[2*c+1]<<8) for c in range(3)]+[max(1,r[6]),r[7]]+[r[8+c]&15 for c in range(3)])
assert len(R)==2048
P=lambda m:round(110840/(440*2**((m-69)/12)))
for i in range(100):
    v=max(0,15-i//7); d=i%3
    R.append([P(76)+(0 if i<12 else [0,1,2,1,0,-1,-2,-1][i%8]),P((52,55,59)[d]+12),[700,1300,2400][i] if i<3 else P(40),6+i//2 if i<24 else 31,0b111000 if i>=24 else 0b101000,v,max(0,v-3),max(0,14-i//8)])
render(R,'tr/mus.wav')
mu=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','tr/mus.wav','-f','s16le','-ac','1','-ar','44100','-'],capture_output=True).stdout,'<i2')/32768
s0=130*882; q=min(len(mu),N-s0); out[s0:s0+q]+=mu[:q]*.95
g=np.fromfile('a.raw','<i2')/32768; pos=0
for k,(o,a,d,t,c) in enumerate(S):
    if o=='G' and k>=3 and a!=14869:
        f=min([d]+[e-a for e in FIMS if a<e<a+d])          # a fanfarra da chegada nao se mistura com a musica
        x=g[a*882:(a+f)*882].copy(); r=np.minimum(1,np.arange(len(x))/400); x*=r*r[::-1]; out[pos:pos+len(x)]+=x*.33
    pos+=d*882
out*=.89/abs(out).max(); (out*32767).astype('<i2').tofile('tr/a.raw')
subprocess.run(['ffmpeg','-v','error','-y','-i','tr/v.mp4','-f','s16le','-ar','44100','-ac','1','-i','tr/a.raw','-c:v','copy','-c:a','aac','-b:a','192k','-movflags','+faststart','prego-a-fundo-apresentacao.mp4'],check=True)
