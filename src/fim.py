# ecra final (depois do nivel 4)
import numpy as np, subprocess, os
from PIL import Image, ImageDraw
_s=open('menu.py').read(); exec(_s[:_s.index("put(word('PREGO'")]); exec(_s[_s.index("src=open('conv.py')"):_s.index("for i,(r,cols)")]); exec(_s[_s.index("def scr("):_s.index("FT8=")]); exec(_s[_s.index("FT8="):_s.index("_g=[")]); exec(_s[_s.index("def png("):_s.index("png(open(")])
px[:]=0; at[:]=0
put(word('PARABÉNS',200,39,10,3),24,0)
for r in range(5): at[r]=0x46 if r<3 else 0x42
S=8
def draw(w,h,f):
    im=Image.new('L',(w*S,h*S),0); f(ImageDraw.Draw(im)); return np.array(im.resize((w,h),Image.BOX))/255.
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.+.03
# taca 64x72, com sombra a direita
def cup(d):
    s=S
    def e(a,**k): d.ellipse([v*s for v in a],**k)
    def p(q,v): d.polygon([(x*s,y*s) for x,y in q],fill=v)
    for sx in(1,-1):
        X=lambda x:32+sx*x
        a=sorted([X(16),X(30)]); e([a[0],8,a[1],32],fill=255); a=sorted([X(16),X(26)]); e([a[0],12,a[1],28],fill=0)
    p([(12,3),(52,3),(50,22),(43,36),(35,42),(29,42),(21,36),(14,22)],255)
    p([(29,42),(35,42),(34,50),(41,55),(23,55),(30,50)],255)
    d.rectangle([18*s,56*s,46*s,60*s],fill=255); d.rectangle([14*s,62*s,50*s,71*s],fill=255)
c=draw(64,72,cup); yy,xx=np.mgrid[0:72,0:64]; m=c>.5
sh=np.clip((xx-36)/18.,0,.62)*(yy<56); sh[(abs(xx-19)<1.2)&(yy>7)&(yy<24)]=1
t=m&(sh<np.tile(BAYER,(18,16)))
t[3:5,12:52]=1; t[6,13:51]=0
one=np.array([[ch=='X' for ch in l] for l in ('...XX...','..XXX...','.XXXX...','...XX...','...XX...','...XX...','...XX...','...XX...','...XX...','..XXXX..','..XXXX..')]); t[14:27,27:37]=1; t[15:26,28:36]=~one
x0,y0=96,40; px[y0:y0+72,x0:x0+64]=t; at[5:14,12:20]=0x46
# bandeiras de xadrez
def flag(sx):
    a=np.zeros((72,72),bool)
    for y in range(72):
        for x in range(72):
            u=x-10; w=y-6-3.2*np.sin(u/8.)-u*.12
            if 0<=u<48 and 0<=w<32: a[y,x]=((u//8+int(w)//8)&1)==0 or w<1 or w>=31 or u>=47
            if 6<=x<9 and y>=2: a[y,x]=1
    return a if sx>0 else a[:,::-1]
f=flag(1); px[40:112,168:240]|=f; px[40:112,16:88]|=f[:,::-1]
at[5:14,21:30]=0x47; at[5:14,2:11]=0x47
# confetis: so' em blocos vazios; o jogo faz rodar as cores 2..5
rng=np.random.RandomState(4)
for r in range(5,14):
    for c in range(32):
        b=px[r*8:r*8+8,c*8:c*8+8]
        if not b.any():
            at[r,c]=0x42+rng.randint(4)
            if rng.rand()<.45: continue
            for k in range(1):
                y,x=rng.randint(0,7),rng.randint(0,7); b[y:y+2,x:x+(2 if rng.rand()<.6 else 1)]=1
# carro no podio de estrada
g=np.tile(((np.arange(8)[:,None]+np.arange(8))&1)==0,(1,32))
d,_=car(48,30,1); px[120:150,104:152]=d
for q,cc in enumerate((0x45,0x42,0x42,7)): at[15+q,13:19]=cc
fl=['.XXXXXX.','XXXXXXXX','XXX.XXXX','.XX.XXX.','.X..XX..','.X...X..','.....X..']
for cx,k in((122,1),(134,-1)):
    for y,l in enumerate(fl):
        for x,ch in enumerate(l[::k]):
            if ch=='X': px[145+y,cx-4+x]=1
at[18,14:18]=0x46
for (cx,col) in((32,6),(176,5)):
    e,_=car(36,22,0) if 0 else car(44,27,0); px[123:150,cx:cx+44]=e; at[15:19,cx//8:cx//8+6]=0x40+col
px[152:154]=1; at[19]=7; px[154:160,::2]=0
def txt(r,c,s,a):
    for i,ch in enumerate(s): px[r*8:r*8+8,(c+i)*8:(c+i)*8+8]=FT8[ord(ch)-32]
    at[r]=a
at[14]=0x47; at[20]=0x47; at[21]=0x46; at[22]=0x45; at[23]=7
txt(20,6,'VENCESTE AS 4 FASES',0x47); txt(21,10,'PONTOS',0x46); txt(22,7,'DIFICULDADE',0x45)
open('fim.scr','wb').write(scr(px,at)); subprocess.run(['../ext/ZX0/zx0','-f','fim.scr','fim.zx0'],stdout=subprocess.DEVNULL,check=True); png(scr(px,at),'fim.png'); print('fim comprimido',os.path.getsize('fim.zx0'))
