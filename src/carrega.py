# imagem e animacao do carregamento
import numpy as np, struct
src=open('conv.py').read(); g={}
exec(src[:src.index('def plant(')].split('def rim(')[0],g)
m=open('menu.py').read(); m=m[:m.index("# faixas")]+m[m.index("# faixas"):m.index("for i,(r,cols)")]
_f=open('menu.py').read(); exec(m); exec(_f[_f.index('def scr('):_f.index("open('menu.scr','wb')")]); exec(_f[_f.index('def png('):_f.index('png(open(')]); W,H,F,CH,HZ,RW=256,96,160.,2.4,16,g['RW']
S=4; ys,xs=np.mgrid[0:H*S,0:W*S]; ys=(ys+.5)/S; xs=(xs+.5)/S; dd=np.maximum(ys-HZ,.02); z=F*CH/dd; ax=abs((xs-128)*z/F); gd=ys>HZ
lab=np.zeros(z.shape,int); lab[gd]=1; lab[gd&(ax<RW+.45)]=2; lab[gd&(ax<RW)]=0; lab[gd&(abs(ax-1.13)<.075)]=3; lab[(ys<32)&(lab==2)]=1; lab[(ys<32)&(lab==3)]=0
L=np.stack([(lab==i).reshape(H,S,W,S).mean((1,3))*(1.2 if i==3 else 1) for i in range(4)]).argmax(0)
px=logo_px.copy(); at=logo_at.copy(); kind=np.zeros((24,32),int); ck=((np.arange(H)[:,None]+np.arange(W))&1)==0
rd=np.zeros((H,W),bool)
for r in range(12):
    for c in range(32):
        s=(slice(r*8,r*8+8),slice(c*8,c*8+8)); b=L[s]; n=np.bincount(b.ravel(),minlength=4)
        if n[2]>=3 and n[1]>=6 and n[1]>=n[0]: rd[s]=b!=1; kind[r+10,c]=4; at[r+10,c]=0x27      # berma sobre relva
        elif n[2]>=3: rd[s]=b==2; kind[r+10,c]=2; at[r+10,c]=7
        elif n[3]: rd[s]=b==3; kind[r+10,c]=3; at[r+10,c]=7
        elif n[1]: rd[s]=(b==1)&(ck[s] if r<4 else g['bay'][s]<.82); kind[r+10,c]=1 if r>=4 and (b==1).all() else 0; at[r+10,c]=4
px[80:176]=rd
pan=np.unpackbits(np.frombuffer(open('pano.bin','rb').read()[:512],np.uint8)).reshape(16,256).astype(bool); px[64:80]=pan; at[8]=0x30; at[9]=0x30
d,mk=car(48,30,1); y0=80+64
for y in range(30):
    for x in range(48):
        if mk[y,x]: px[y0+y,104+x]=d[y,x]
for r,c in enumerate((0x45,0x42,0x42,7)): at[18+r,13:19]=c; kind[18+r,13:19]=0; px[(18+r)*8:(18+r)*8+8,104:152]&=np.vstack([mk[r*8:r*8+8],np.zeros((8,48),bool)])[:8]
# texto e barra
font=np.unpackbits(np.frombuffer(open('font.bin','rb').read(),np.uint8)).reshape(64,8,8).astype(bool)
def text(r,c,t,a):
    for i,ch in enumerate(t): px[r*8:r*8+8,(c+i)*8:(c+i)*8+8]=font[ord(ch)-32]; at[r,c+i]=a
def build(total):
    text(22,4,'META DAQUI A',7); text(22,17,'%03d'%total,0x46); text(22,21,'SEGUNDOS',7)
    at[23]=0x44; px[23*8+3,8:248]=1; ch=((np.arange(8)[:,None]>>1)+(np.arange(8)>>1))&1; px[184:192,248:256]=ch
    return scr(px,at)
# animacao: so' muda atributos; 8 fases, so' as diferencas
P=5.; NP=8
def state(r,f): zz=F*CH/max(1,(r-10)*8+4-HZ); return ((zz+f*P/NP)%P)/P<.5
def frame(f):
    a=at.copy()
    for r in range(13,22):
        on=state(r,f)
        for c in range(32):
            k=kind[r,c]
            if k==1: a[r,c]=0x24 if on else 4
            if k==2: a[r,c]=2 if on else 7
            if k==4: a[r,c]=0x22 if on else 0x27
            if k==3: a[r,c]=7 if on else 0
    return a
fr=[frame(f) for f in range(NP)]; st=bytearray(); nw=0
for f in range(NP):
    A,B=fr[f],fr[(f+1)%NP]; w=[(0x5800+r*32+c,int(B[r,c])) for r in range(24) for c in range(32) if A[r,c]!=B[r,c]]; nw+=len(w)
    while len(w)%3: w.append(w[-1])
    for x,v in w: st+=struct.pack('<HB',x,v)
    st+=bytes([PAUSE:=130,0,0])
st+=bytes([0,1,0]); at=fr[0].copy()
open('anim.bin','wb').write(st); print('animacao',len(st),'bytes',nw,'escritas por ciclo')
