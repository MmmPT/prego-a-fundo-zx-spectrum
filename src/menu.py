# ecra do menu e ecra de carregamento
import numpy as np, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
FT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def word(t,w,h,slant,ext):
    S=8; f=ImageFont.truetype(FT,400); b=f.getbbox(t,stroke_width=10); im=Image.new('L',(b[2]-b[0],b[3]-b[1])); ImageDraw.Draw(im).text((-b[0],-b[1]),t,font=f,fill=255,stroke_width=10,stroke_fill=255)
    im=im.resize(((w-slant-ext)*S,(h-ext)*S)); c=Image.new('L',(w*S,h*S)); c.paste(im,(0,0))
    k=slant/(h-ext); c=c.transform(c.size,Image.AFFINE,(1,k,-slant*S,0,1,0),Image.BILINEAR)
    m=np.array(c.resize((w,h),Image.BOX))>120
    sh=np.zeros_like(m)
    for i in range(1,ext+1): sh[i:,i:]|=m[:-i,:-i]
    ed=np.zeros_like(m); ed[1:,1:]|=m[:-1,:-1]; 
    yy,xx=np.mgrid[0:h,0:w]
    out=m.copy(); gap=np.zeros_like(m); gap[1:,1:]=m[:-1,:-1]; gap[1:]|=m[:-1]; gap[:,1:]|=m[:,:-1]
    out|=sh&~m&~gap&((xx+yy)&1==0)
    return out
px=np.zeros((192,256),bool); at=np.full((24,32),7)
def put(m,x,y): px[y:y+m.shape[0],x:x+m.shape[1]]|=m
put(word('PREGO',168,31,12,4),16,1); put(word('A FUNDO',216,31,12,4),32,33)
for r,c in enumerate([6,6,2,2,6,6,2,2]): at[r]=0x40+c

# faixas de velocidade
for y,x0,x1 in((8,190,248),(14,186,236),(20,182,244),(40,6,34),(46,4,30),(52,6,26)): px[y:y+2,x0:x1]=1
logo_px,logo_at=px.copy(),at.copy()
src=open('conv.py').read(); BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
exec(src[src.index('def car('):src.index('def enc(')])
d,_=car(48,30,1)
for i,(r,cols) in enumerate(((9,[5,2,2,7]),(13,[6,6,6,7]),(17,[5,5,5,7]))):
    px[r*8:r*8+30,200:248]=d
    for q,c in enumerate(cols): at[r+q,25:31]=c+(0 if c==7 else 64)
def scr(p,a):
    o=bytearray(6912); b=np.packbits(p,axis=1)
    for y in range(192): o[(y&0xC0)<<5|(y&7)<<8|(y&0x38)<<2:][:0]; i=(y&0xC0)<<5|(y&7)<<8|(y&0x38)<<2; o[i:i+32]=b[y].tobytes()
    o[6144:]=a.astype(np.uint8).tobytes(); return bytes(o)
FT8=np.unpackbits(np.frombuffer(open('font.bin','rb').read(),np.uint8)).reshape(64,8,8).astype(bool)
_g=['........','........','XXXXXX..','XX.X.XX.','XX.X.XX.','XX.X.XX.','XX.X.XX.','........']; _g=np.array([[c=='X' for c in l] for l in _g])
for i,ch in enumerate('2026 MmmPT'): px[184:192,(22+i)*8:(23+i)*8]=_g if ch=='m' else FT8[ord(ch)-32]; at[23,22+i]=5
at[19,22]=0x45
open('menu.scr','wb').write(scr(px,at))
subprocess.run(['../ext/ZX0/zx0','-f','menu.scr','menu.zx0'],stdout=subprocess.DEVNULL,check=True)
def png(s,f):
    im=np.zeros((192,256,3),np.uint8); v=lambda i,b:[(255 if b else 205) if i>>k&1 else 0 for k in(1,2,0)]
    for y in range(192):
        i=(y&0xC0)<<5|(y&7)<<8|(y&0x38)<<2
        for x in range(256):
            A=s[6144+(y>>3)*32+(x>>3)]; on=s[i+(x>>3)]>>(7-(x&7))&1; im[y,x]=v(A&7 if on else A>>3&7,A&64)
    Image.fromarray(im).resize((768,576),0).save(f)
png(open('menu.scr','rb').read(),'menu.png')
import os; print('menu comprimido',os.path.getsize('menu.zx0'))
# ecra de carregamento: logotipo por cima da estrada do jogo
if os.path.exists('title.scr'):
    t=bytearray(open('title.scr','rb').read()); L=scr(logo_px,logo_at)
    for y in range(192):
        i=(y&0xC0)<<5|(y&7)<<8|(y&0x38)<<2
        if y<64: t[i:i+32]=L[i:i+32]
        elif y>=176: t[i:i+32]=bytes(32)
    t[6144:6144+256]=L[6144:6144+256]; open('loading.scr','wb').write(bytes(t)); png(t,'loading.png')
open('bank7m.bin','wb').write(open('bank7.bin','rb').read()+open('menu.zx0','rb').read()+(open('musicas.bin','rb').read() if os.path.exists('musicas.bin') else b'')+open('fim.zx0','rb').read())
