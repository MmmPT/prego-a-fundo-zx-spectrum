import numpy as np, struct
from PIL import Image, ImageDraw
W,H,HZ=256,96,16; F,CH=160.,2.4; RW=3.4; P=12.; NP=8; NK=5; C=1.; KCV=[0,.0042,.0085,.0135,.0215]
GB=15; KW=16; REL,RAZ,FILL=6,1,0; EDGE=5.; KZ=13.5   # distancia a que a berma acaba
HILL=[-.0017,-.0006,0,.0013,.0027]   # descida forte .. subida forte
MAXK=[1,4,4,4,2]                      # curva maxima em cada inclinacao
ZZ=np.concatenate([np.arange(3.6,75,.02),np.geomspace(75,3000,2000)])
def ygr(z,p): return HZ+F*CH/z-F*HILL[p]*np.clip(z-8,0,52 if p>2 else 1e9)**2/z
def crest(p):
    y=ygr(ZZ,p); return ZZ[int(y.argmin())]
STAT=[223,203,135]   # + blocos do portico: 8, 4 e 4
RGB=np.array([[0,0,0],[0,0,215],[215,0,0],[215,0,215],[0,215,0],[0,215,215],[215,215,0],[215,215,215]],float)
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
bay=np.tile(BAY,(H//4,W//4))
PAL={0:(0,0),1:(1,1),2:(2,1),4:(4,0),7:(7,1),8:(4,1),9:(7,1),10:(6,1),11:(5,0),12:(2,0),13:(4,0),14:(5,1)}   # etiqueta -> cor, brilho
GBR=[0,0,1,0]                        # relva com o mesmo brilho das arvores (prado e neve): partilham blocos
GRASS=[4,6,7,1]                      # relva em cada nivel
def lab_rgb(l,lev):
    c,b=PAL[l]
    if l==4: c,b=GRASS[lev],GBR[lev]
    return RGB[c]*(1.2 if b else .85)
LR=np.zeros((4,15,3))
for v in range(4):
    for l in PAL: LR[v,l]=lab_rgb(l,v)
def ground(p,k,ph):
    off=ph*P/NP; S=4
    ys,xs=np.mgrid[0:H*S,0:W*S]; ys=(ys+.5)/S; xs=(xs+.5)/S
    yl=ygr(ZZ,p); ym=np.minimum.accumulate(yl)
    def inv(yv):
        idx=np.searchsorted(-ym,-yv); return idx<len(ZZ),ZZ[np.minimum(idx,len(ZZ)-1)]
    gl,zl=inv(ys[:,0]); z=np.repeat(zl[:,None],W*S,1); g=np.repeat(gl[:,None],W*S,1)
    x=(xs-W/2)*z/F-KCV[k]*z*z; t=((z+off)%P)/P; ax=abs(x)
    yv=ys[:,0]; st=np.where(yv>=56,8,np.where(yv>=32,4,2)); gz=inv(np.floor(yv/st)*st+st/2)[1]; zz_=inv(np.floor(yv/4)*4+2)[1]; gz=np.where(yv<32,zz_,gz);
    qz=inv(np.floor(yv/st)*st+st/2)[1]; t=np.repeat((((qz+off)%P)/P)[:,None],W*S,1); gt=np.repeat((((gz+off)%P)/P)[:,None],W*S,1)   # faixas de relva em passos de 4 linhas
    lab=np.zeros(z.shape,int)
    lab[g]=np.where(gt[g]<.5,1,2)
    kb=g&(ax<RW+.45); lab[kb]=np.where(t<.5,3,5)[kb]
    lab[g&(ax<RW)]=0; lab[g&(abs(ax-1.13)<.07)&(t<.5)]=4
    # berma e tracos so' ate' certa distancia, acabando num limite de blocos; dai' em diante so' relva e asfalto
    yc=int(round(float(ygr(np.array(15.5),p))/8)*8); yc=max(yc,24 if p<4 else 16); yk=int(round(float(ygr(np.array(KZ),p))/8)*8); fr=(ys<yc)&g; kf=(ys<yk)&g&(ax>=RW)&(ax<RW+.45); lab[kf]=np.where(gt<.5,1,2)[kf]; lab[fr&(ax<RW)]=0
    votes=np.stack([(lab==i).reshape(H,S,W,S).mean((1,3)) for i in range(6)]); votes[4:]*=1.25; L=votes.argmax(0)
    gd=0
    gm=g.reshape(H,S,W,S).mean((1,3))>.5
    im=np.select([L==1,L==2,L==3,L==4,L==5],[np.where(bay<1.1+(1-1)*gd,4,0),np.where(bay<0.82+(1-0.82)*gd,4,0),2,7,KW],0)
    yk0=int(round(float(ygr(np.array(KZ),p))/8)*8); fy=np.arange(H)[:,None]<yk0; cb=((np.arange(H)[:,None]+np.arange(W)[None])&1)==0
    im=np.where(fy&((L==1)|(L==2)),np.where(cb,4,0),im)      # relva longe: um so' padrao, para as margens sairem certas
    if p!=2:
        r=int(np.argmax(gm[:,128])); rd=(L[r]==0)|(L[r]==4); im[r,rd]=7
    im[(im==0)&((L==1)|(L==2))&gm]=GB      # preto do ponteado da relva, para nao se confundir com asfalto
    return im,gm
def rim(m):
    r=m.copy(); r[:,1:]|=m[:,:-1]; r[:,:-1]|=m[:,1:]; r[1:]|=m[:-1]; r[:-1]|=m[1:]; return r&~m
def plant(im,lev,cx,base,s,sd):
    """objeto principal do nivel; s = pixeis por unidade"""
    yy,xx=np.mgrid[0:H,0:W]; X=(xx+.5-cx)/s; Y=(base-(yy+.5))/s; px=1/s
    if lev==2:
        # arvore despida, ramos brancos de geada
        def seg(x0,y0,x1,y1,w):
            dx,dy=x1-x0,y1-y0; t=np.clip(((X*sd-x0)*dx+(Y-y0)*dy)/(dx*dx+dy*dy),0,1)
            return (X*sd-x0-t*dx)**2+(Y-y0-t*dy)**2<np.maximum(w,.6*px)**2
        sh=seg(0,0,0,2.0,.17)|seg(0,1.9,.15,3.5,.1)|seg(0,1.3,-1.0,2.5,.1)|seg(0,1.7,1.05,2.8,.1)
        if s>3.5: sh|=seg(-.55,1.95,-.6,3.0,.07)|seg(.55,2.27,.6,3.3,.07)|seg(.08,2.7,-.4,3.4,.07)|seg(-.6,2.05,-1.25,2.1,.07)|seg(.6,2.3,1.3,2.25,.07)
        if s>3: im[rim(sh)]=0
        im[sh]=9
    elif lev==0:
        hh=3.6; u=1-Y/hh; ins=(Y>0)&(Y<hh); tier=(u/.86*3)%1
        hw=np.where(u>.86,.17,1.3*(.16+.84*np.clip(u/.86,0,1))*(.45+.55*tier)); hw=np.maximum(hw,.55*px)
        body=ins&(abs(X)<hw)
        if s>3: im[rim(body)&(abs(X)>=hw)&ins]=0
        lbl=np.full(im.shape,8)
        if s>4 and lev==0: lbl[(tier>.84)&(abs(X)<hw*.8)]=0
        if lev==2: lbl[(tier<.5)]=9
        lbl[u>.86]=0
        if s<=2.2: lbl[:]=8 if lev==0 else 9
        im[body]=lbl[body]
    elif lev==1:
        t=np.maximum(.34,.6*px); a=np.maximum(.25,.55*px)
        sh=(abs(X)<t)&(Y>0)&(Y<3.1)|((X**2+(Y-3.1)**2)<t*t)
        if s>1.8:
            for q,y0,y1 in((-1,1.15,2.15),(1,1.45,2.6)):
                Q=X*q*sd; sh|=(abs(Y-y0)<a)&(Q>0)&(Q<1.05)|(abs(Q-1.05)<a)&(Y>y0-a)&(Y<y1)
        if s>3: im[rim(sh)]=0
        im[sh]=8
        if s>9: im[sh&(abs(X)<.6*px)&(Y>.2)&(Y<2.9)]=0
    else:
        hh=3.0; t=np.maximum(.12,.55*px); q=-sd*X
        post=(abs(X)<t)&(Y>0)&(Y<hh); top=np.maximum(.36,1.6*px)
        head=(Y<hh+.1)&(Y>hh+.1-top)&(q>-t)&(q<np.maximum(1.0,2.2*px))
        if s>4: im[rim(post)]=0
        im[post]=11; im[head]=10
def view(p,k,ph,rows=(0,12)):
    im0,gm=ground(p,k,ph); off=ph*P/NP; zc=crest(p); out=[]
    zs=sorted([(n*P-off+P*.25,0) for n in range(9)],reverse=True)
    for lev in range(4):
        im=np.zeros((H,W),int); over=False
        for zz,ob in zs:
            if zz<3: continue
            if zz<=zc and not over: im=np.where(gm,im0,im); over=True
            s=F/zz
            for sd in(-1,1):
                cx=W/2+(sd*(RW+(2.5 if lev!=3 else 1.7))+KCV[k]*zz*zz)*s
                by=float(ygr(np.array(zz),p)); cx=(np.ceil(cx/8) if sd>0 else np.floor(cx/8))*8.; q=8 if s>7 else 4; by=round(by/q)*float(q); s2=max(1,round(s*3.6/8))*8/3.6 if s>7 else s      # alinhadas aos blocos e com alturas certas
                if -30*1<cx<W+30: plant(im,lev,cx,by,s2,sd)
        if lev==2: im[(im==9)&gm&(np.arange(H)[:,None]>=int(round(float(ygr(np.array(KZ),p))/8)*8))]=0      # tronco escuro sobre a neve perto
        out.append(im)
    return out
def cells4(ims,r0,r1):
    out=[]
    for r in range(r0,r1):
        for c in range(32):
            t=[]
            for lev,im in enumerate(ims):
                b=im[r*8:r*8+8,c*8:c*8+8]; R=(b==4)|(b==GB); kw=b==KW; b=np.where(b==GB,4 if (b>=8).any() and (b==4).sum()>2.5*(b==GB).sum() and not kw.any() and (b[b>=8]<15).any() else 0,b); b=np.where(kw,1 if lev==2 else 7,b); wh=1 if kw.any() and lev==2 else 7; kk=(b==wh)|(b==2)
                if kk.any() and R.sum()>=REL and not (b>=8).any():      # berma com relva: o papel e' relva ou asfalto, o que ocupar mais
                    A=~kk&~R; ink=wh if (b==wh).sum()>=(b==2).sum() else 2
                    if R.sum()>=A.sum()*RAZ: t.append((np.packbits(kk|A).tobytes(),ink,4)); continue
                    if FILL: t.append((np.packbits(kk|R).tobytes(),ink,0)); continue
                if lev==2 and (b>=8).any():
                    T0=max((13,14,9),key=lambda q:(b==q).sum()); t.append((np.packbits((b>=8)|(b==4)).tobytes(),T0,0))
                    continue
                if lev in(0,2) and (b>=8).any(): b=np.where(b==4,8 if lev==0 else 9,b)
                elif lev==1 and (b==4).sum()>=14 and (b>=8).sum()<=12: b=np.where(b>=8,0,b)
                n=np.bincount(b.ravel(),minlength=15)
                nz=[int(i) for i in np.nonzero(n)[0] if i]
                if not nz: t.append((bytes(8),4,0)); continue
                w=n*np.array([1,3.2,3.2,0,.7,0,0,3.2,1.6,1.6,3,3.5,1.6,1.6,1.6])
                nz.sort(key=lambda i:-w[i]); ink=nz[0]
                if n[8] and n[9] and n[0]<26 and n[8]+n[9]>=30: ink,pap=9,8; t.append((np.packbits((b==9)|((b==0)&(np.roll(b,1,0)==9))).tobytes(),9,8)); continue
                if len(nz)>1 and n[0]<5 and n[nz[1]]>=n[0]: pap=nz[1]
                else: pap=0
                if pap: d=(b==ink)|((b!=pap)&(b!=0)&(b<8))
                else: d=(b==ink)|((b!=0)&(b!=4)&(ink!=4)&(b<8))|((b>=8)&(ink>=8))
                if pap and pap>ink: ink,pap,d=pap,ink,~d
                t.append((np.packbits(d).tobytes(),ink,pap))
            out.append(tuple(t))
    return out
def feat(cs):
    n=len(cs); res=[]
    for lev in range(4):
        a=np.unpackbits(np.frombuffer(b''.join(c[lev][0] for c in cs),np.uint8)).reshape(n,8,8).astype(bool)
        ink=LR[lev][[c[lev][1] for c in cs]][:,None,None]; pap=LR[lev][[c[lev][2] for c in cs]][:,None,None]
        im=np.where(a[...,None],ink,pap); p=np.pad(im,((0,0),(1,1),(1,1),(0,0)),'edge')
        bl=sum(p[:,i:i+8,j:j+8] for i in range(3) for j in range(3))/9
        if lev==3: im,bl=im*1.35,bl*1.35
        res+=[(im*.4).reshape(n,-1),(bl*1.2).reshape(n,-1)]
    return np.concatenate(res,1).astype(np.float32)
def cluster(cs,K):
    from collections import Counter
    cn=Counter(cs); u=[a for a,_ in cn.most_common()]; w=np.array([cn[a] for a in u],float)
    tr=np.array([sum(any(q>=8 for q in c[1:]) for c in t) for t in u]); ww=w**.8*(1+.9*tr)
    # asfalto sem relva nunca pode usar um bloco com relva; a berma deve continuar a ter berma
    base=[t[0] for t in u]
    gr=np.array([4 in c[1:] and any(c[0]) or c[2]==4 for c in base]); kb=np.array([bool({2,7}&set(c[1:])) and any(c[0]) for c in base])
    veg=np.array([any(q>=8 for c in t for q in c[1:]) for t in u]); green=gr|veg
    nb=np.array([bin(int.from_bytes(c[0],'big')).count('1') for c in base]); edge=gr&~veg&(nb>=2)&(nb<=30)&~np.isin(nb,[20,24])
    ww=ww*(1+EDGE*edge)
    red=np.array([2 in c[1:] and any(c[0]) for c in base]); whi=np.array([7 in c[1:] and any(c[0]) for c in base])
    ww=ww*(1+1.2*(kb&~veg))
    azul=np.array([1 in t[2][1:] for t in u])
    def pen(ci):
        P=np.zeros((len(u),len(ci)),np.float32); cg=green[ci]; ck=kb[ci]
        P+=3e7*((~green)[:,None]&cg[None]); P+=6e5*((kb&~veg)[:,None]&~ck[None]); P+=3e5*((~kb)[:,None]&ck[None])
        P+=4e5*((red&~whi)[:,None]&(whi&~red)[ci][None]|(whi&~red)[:,None]&(red&~whi)[ci][None])   # nao trocar branco por vermelho
        P+=2e6*(azul[:,None]!=azul[ci][None])*(whi[:,None]&whi[ci][None])
        return P
    if len(u)<=K: ctr=np.arange(len(u)); lab=ctr
    else:
        f=feat(u); FX=12; ctr=list(range(FX)); d=np.min([((f-f[i])**2).sum(1) for i in ctr],0)      # os 12 blocos mais usados ficam exatos
        while len(ctr)<K:
            i=int((d*ww).argmax()); ctr.append(i); d=np.minimum(d,((f-f[i])**2).sum(1))
        ctr=np.array(ctr); q=(f**2).sum(1)
        for it in range(14):
            D=q[:,None]+q[ctr][None]-2*f@f[ctr].T+pen(ctr); lab=D.argmin(1)
            for j in range(FX,K):
                m=np.where(lab==j)[0]
                if len(m): g=f[m]; DD=q[m][:,None]+q[m][None]-2*g@g.T; ctr[j]=m[(DD@ww[m]).argmin()]
        D=q[:,None]+q[ctr][None]-2*f@f[ctr].T+pen(ctr); lab=D.argmin(1)
        print('unicos',len(u),'erro',round((D.min(1)*w).sum()/w.sum()))
    T=[u[i] for i in ctr]; L=[int(l) for l in lab]
    z=next(i for i,t in enumerate(T) if not any(any(c[0]) or c[2] for c in t)); T[0],T[z]=T[z],T[0]
    sw={0:z,z:0}; return T,{a:sw.get(l,l) for a,l in zip(u,L)}
VW=[(p,k) for p in range(5) for k in range(MAXK[p]+1)]; assert len(VW)==20
GRP=[0,0,1,2,2]
import multiprocessing as mp
def job(a):
    p,k,f=a; ims=view(p,k,f); return cells4(ims,0,8),(cells4(ims,8,12) if p==2 else None)
with mp.Pool() as pool: CV=pool.map(job,[(p,k,f) for p,k in VW for f in range(8)])
def road(cs):   # os tracos centrais em reta contam muito mais: e' onde o olho nota
    return [c for n,c in enumerate(cs) if 10<=n%32<22 and all(l[1]==7 and l[2]==0 for l in c)]*60
sets={}; mapsU=np.zeros((160,256),np.uint8); mapsL=np.zeros((40,128),np.uint8)
for b in(0,1):
    for g in range(3):
        vs=[i for i in range(160) if GRP[VW[i//8][0]]==g]
        T,ix=cluster([c for i in vs for c in CV[i][0][b*128:b*128+128]*(1 if VW[i//8][1] else 1)]+[c for i in vs if VW[i//8][1]==0 for c in road(CV[i][0][b*128:b*128+128])],STAT[b]); sets[b,g]=T
        for i in vs: mapsU[i,b*128:b*128+128]=[ix[c] for c in CV[i][0][b*128:b*128+128]]
lo=[VW.index((2,k))*8+f for k in range(5) for f in range(8)]
T,ix=cluster([c for i in lo for c in CV[i][1]]+[c for i in lo if VW[i//8][1]==0 for c in road(CV[i][1])],STAT[2]); sets[2,0]=T
for n,i in enumerate(lo): mapsL[n]=[ix[c] for c in CV[i][1]]
# blocos do portico: xadrez cheio, metade de cima, metade de baixo, poste (e META no grupo de cima)
def gl(h):
    g=np.zeros((8,8),bool)
    for i,b in enumerate(bytes.fromhex(h)):
        for y in range(7):
            if b>>y&1: g[y,i+1]=g[y,i+2]=1
    return np.packbits(g,axis=1).tobytes()
GAN=[(b'\xf0'*4+b'\x0f'*4,7,0),(b'\xf0'*4+bytes(4),7,0),(bytes(4)+b'\x0f'*4,7,0),(b'\x3c'*8,2,0)]
MET=[(gl(h),10,0) for h in('7F020C027F','7F49494941','01017F0101','7E1111117E')]
for key in sets: sets[key]=sets[key]+[(t,)*4 for t in GAN+(MET if key[0]==0 else [])]
def attr(c,lev,fixo=0):
    ink,pap=c[1],c[2]; ci,bi=PAL[ink]; cp,bp=PAL[pap]
    if ink==4: ci,bi=GRASS[lev],GBR[lev]
    if pap==4: cp,bp=GRASS[lev],GBR[lev]
    if ink in(1,2,7) and not fixo: bi=GBR[lev]      # berma e tracos com o mesmo brilho do chao
    return (64 if bi or bp else 0)|cp<<3|ci
import subprocess,os
def zx0(d,pre=b''):
    open('/tmp/z.in','wb').write(pre+d); subprocess.run(['../ext/ZX0/zx0','-f']+([f'+{len(pre)}'] if pre else [])+['/tmp/z.in','/tmp/z.out'],stdout=subprocess.DEVNULL,check=True); return open('/tmp/z.out','rb').read()
packs={}; raws={}
for lev in range(4):
    for nk,key in enumerate([(0,0),(0,1),(0,2),(1,0),(1,1),(1,2),(2,0)]):
        T=sets[key]; raw=b''.join(t[lev][0] for t in T)+bytes(attr(t[lev],lev,n>=STAT[key[0]]) for n,t in enumerate(T))
        if lev==0: raws[nk]=raw
        packs[lev,nk]=zx0(raw,b'' if lev==0 else raws[nk])
    print('nivel',lev+1,'blocos',sum(len(packs[lev,n]) for n in range(7)))
# --- ceu de cada nivel: linhas de ecra 2-9 (6 com pixeis, 2 para as montanhas)
B32=np.tile(BAY,(2,64)); yy,xx=np.mgrid[0:48,0:256]
def sky(lev):
    bands=[[1,1,3,3,2,2],[1,1,5,5,7,7],[5,5,5,7,7,7],[0]*6][lev]
    px=np.zeros((48,256),bool); at=np.zeros((8,32),int)
    for r in range(6):
        nxt=bands[min(r+1,5)]; at[r]=bands[r]*8+(64 if r>=2 and lev!=3 else 0)+(nxt if nxt!=bands[r] else 0)
        dr=(1,3) if lev<2 else (2,)
        if r in dr and nxt!=bands[r]:
            amt=np.linspace(.05,.75,8)[:,None]*(np.clip((abs(np.arange(256)-127.5)-18)/40,0,1) if lev<2 else np.ones(256))[None]
            px[r*8:r*8+8]=B32[:8]<amt
    if lev<2:
        d=(xx-127.5)**2+(yy-31)**2<15.5**2
        for r in range(6):
            for c in range(32):
                q=d[r*8:r*8+8,c*8:c*8+8]
                if q.any(): px[r*8:r*8+8,c*8:c*8+8]=q; at[r,c]=(at[r,c]&0x78)|6
    if lev==3:
        px|=((xx-183)**2+(yy-24)**2<12.5**2)&~((xx-189)**2+(yy-20)**2<11.5**2); at[:6]=0x47
        rng=np.random.default_rng(4); n=0
        while n<28:
            x,y=int(rng.integers(3,253)),int(rng.integers(9,46))
            if abs(x-184)>22: px[y,x]=1; n+=1
    at[6]=[6,6,7,0][lev]*8; at[7]=[6,6,7,1][lev]*8
    return np.packbits(px,axis=1).tobytes()+at.astype(np.uint8).tobytes()
for lev in range(4): packs[lev,7]=zx0(sky(lev)); print('ceu',lev+1,len(packs[lev,7]))
# --- cars (drawn large, sampled down)
def car(w,h,player):
    S=16; im=Image.new('L',(w*S,h*S),0); m=Image.new('L',(w*S,h*S),0)
    d=ImageDraw.Draw(im); dm=ImageDraw.Draw(m)
    X=lambda x:x*w*S; Y=lambda y:y*h*S
    def poly(p,v):
        q=[(X(a),Y(b)) for a,b in p]; d.polygon(q,fill=v); dm.polygon(q,fill=255)
    def rect(a,b,c,e,v): poly([(a,b),(c,b),(c,e),(a,e)],v)
    rect(.03,.62,.2,1,150); rect(.8,.62,.97,1,150)      # tyres
    poly([(.27,0),(.73,0),(.86,.36),(.14,.36)],255)                  # cabin
    poly([(.33,.07),(.67,.07),(.76,.31),(.24,.31)],0)            # window
    if w>20 and not player: poly([(.36,.1),(.44,.1),(.38,.28),(.29,.28)],255)
    poly([(.1,.34),(.9,.34),(1,.46),(1,.78),(0,.78),(0,.46)],255)
    if player:
        poly([(.31,.05),(.69,.05),(.79,.25),(.21,.25)],255); rect(.0,.267,1,.34,255); rect(.05,.34,.95,.37,0)
    if w>12:
        rect(.0,.42,1,.46,0)
        rect(.06,.5,.28,.62,0); rect(.72,.5,.94,.62,0)
        if w>20: rect(.09,.53,.25,.59,255); rect(.75,.53,.91,.59,255)
        rect(.38,.52,.62,.66,0)
        if w>20: rect(.41,.56,.59,.62,255)
        rect(.16,.72,.84,.86,0)
        if w>20: rect(.22,.76,.28,.82,255); rect(.72,.76,.78,.82,255)
    a=np.array(im).reshape(h,S,w,S).mean((1,3)); mm=np.array(m).reshape(h,S,w,S).mean((1,3))>100
    by=np.tile(BAY,(h//4+1,w//4+1))[:h,:w]
    return (a/255>np.clip(by,.3,.7))&mm, mm
def enc(w,h,pl,shifts):
    d,m=car(w,h,pl); cols=(w+8-8//shifts+7)//8; o=b''
    for s in range(shifts):
        D=np.zeros((h,cols*8),bool); M=D.copy(); o0=s*8//shifts
        D[:,o0:o0+w]=d; M[:,o0:o0+w]=m
        N=M.copy(); N[:,1:]|=M[:,:-1]; N[:,:-1]|=M[:,1:]
        md=np.packbits(~N,axis=1); dd=np.packbits(D,axis=1)
        for c in range(cols): o+=np.stack([md[:,c],dd[:,c]],1).tobytes()
    return o,cols
SZ=[(6,4,1),(10,7,2),(16,10,2),(22,14,2),(28,17,2),(36,22,4),(44,27,4)]
asm='; gerado\n'
o,c=enc(48,30,1,4); open('player.bin','wb').write(o); asm+=f'PL_COLS equ {c}\nPL_H equ 30\n'
# chamas do escape: 2 desenhos x 4 deslocamentos, 5 colunas x 8 linhas, por cima da ultima linha de blocos do carro
FLAME=[['.XXXXXX.','XXXXXXXX','XXX.XXXX','.XX.XXX.','.X..XX..','.X...X..','.....X..'],['..XXXXX.','.XXXXXX.','.XXX.XX.','..XX..X.','..X...X.','..X.....','........']]
def flames():
    d,m=car(48,30,1); o=b''
    for fr in FLAME:
        for s in range(4):
            D=np.zeros((8,56),bool); o0=s*2; D[:6,o0:o0+48]=d[24:30]; q=np.zeros_like(D)
            for cx in(18,30):
                for y,w in enumerate(fr):
                    for i,ch in enumerate(w if cx<24 else w[::-1]): q[y+1,o0+cx-4+i]|=ch=='X'
            hot=np.repeat(q.reshape(8,7,8).any((0,2)),8); D=(D|q)&hot
            md=np.packbits(np.tile(~hot,(8,1)),axis=1); dd=np.packbits(D,axis=1); assert not hot[:8].any() and not hot[48:].any()
            for c in range(1,6): o+=np.stack([md[:,c],dd[:,c]],1).tobytes()
    return o
open('flame.bin','wb').write(flames())
# luzes de travao: blocos inteiros, tinta = carrocaria, papel = luz acesa
def brakes():
    o=b''
    for s in range(4):
        o0=s*2; L=np.zeros((8,56),bool)
        for a,b in((4,13),(35,44)): L[0:4,o0+a:o0+b]=1
        ok=np.array([c*8>=o0 and c*8+8<=o0+48 for c in range(7)]); hot=np.repeat(L.reshape(8,7,8).any((0,2))&ok,8); L&=hot
        md=np.packbits(np.tile(~hot,(8,1)),axis=1); dd=np.packbits(hot&~L,axis=1)
        for c in range(7): o+=np.stack([md[:,c],dd[:,c]],1).tobytes()
    return o
open('brk.bin','wb').write(brakes())
# faiscas (16x24, por colunas) e po' (16x8): 2 desenhos para a direita e os espelhos
def cols(a): return b''.join(np.packbits(a[:,k:k+8],axis=1).tobytes() for k in range(0,16,8))
def spark(f):
    im=Image.new('L',(64,96),0); d=ImageDraw.Draw(im); ox,oy=-8,36
    for i,an in enumerate(([-62,-38,-14,8,30,55],[-50,-26,-3,20,42,66])[f]):
        c,s=np.cos(np.radians(an)),np.sin(np.radians(an)); a,b=((16,34),(24,58),(14,40),(30,66),(18,44),(20,50))[(i+f*2)%6]
        d.line([(ox+a*c,oy+a*s),(ox+b*c,oy+b*s)],fill=255,width=5); g=b+10; d.ellipse([ox+g*c-2.5,oy+g*s-2.5,ox+g*c+2.5,oy+g*s+2.5],fill=255)
    return np.array(im.resize((16,24),Image.BOX))>105
def dustp(f):
    r=(['......XX........','..XX.XXXX..XX...','.XXXXXX.XXXXXX..','XXX.XXXXXX.XXXX.','.XXXXX.XXXXXX.XX','XX.XXXXXX.XXXXX.','.XXX..XXXX..XX..','..X.....X.......'],
       ['..XX......XX....','.XXXX.XX.XXXX.X.','XX.XXXXXXX.XXXX.','XXXXX.XXXXXXX.XX','.XX.XXXXX.XXXXX.','..XXXX.XXXXX.XX.','...XX...XX......','.X.........X....'])[f]
    return np.array([[ch=='X' for ch in l] for l in r])
for fn,q in(('dust.bin',dustp),('spark.bin',spark)):
    p=[q(0),q(1)]; b=[cols(a) for a in p]+[cols(a[:,::-1]) for a in p]; open(fn,'wb').write(bytes([len(b[0])])+b''.join(b))
tot=len(o); rb=b''; tab='sprtab:\n'
for w,h,s in SZ:
    o,c=enc(w,h,0,s); tab+=f' dw rivals+{len(rb)}\n db {c},{h},{w//2},{s}\n dw {c*h*2}\n'; rb+=o
open('rivals.bin','wb').write(rb); print('sprites',tot,len(rb))
asm+=tab
# projecao dos rivais, z = 5..60
sz=[];ls=[];cv=[[] for _ in range(NK)];ys=[[] for _ in range(5)]
for z in range(5,61):
    want=44*5.2/z
    sz.append(min(range(7),key=lambda i:abs(SZ[i][0]-want))); ls.append(min(127,round(2.0*F/z)))
    for k in range(NK): cv[k].append(min(120,round(F*KCV[k]*z)))
    for p in range(5): ys[p].append(255 if z>crest(p)+3 else max(7,round(float(ygr(np.array(float(z)),p)))))
db=lambda n,v:n+':\n'+''.join(' db '+','.join(map(str,v[i:i+32]))+'\n' for i in range(0,len(v),32))
gan=[]
for z in range(5,61):
    L=F/z; gan+=[min(127,round(4.1*L)),round(3.6*L),round(2.75*L),max(1,min(4,round(384*1.7/z/z/4))) if z<26 else 0]
asm+=db('gantab',gan)
asm+=db('ztY',sum(ys,[]))+db('ztS',sz)+db('ztL',ls)+db('ztC',sum(cv,[]))
gt=[];n=0
for p in range(5):
    for k in range(NK):
        q=VW.index((p,k)) if (p,k) in VW else 0
        gt.append(q)
# --- mountains 256px, 16 lines, 2 shifts, 64-byte lines
x=np.arange(256)*2*np.pi/256
hgt=7+2.6*np.sin(2*x+1)+2.1*np.sin(5*x)+1.6*np.sin(9*x+2)+abs(((np.arange(256)*7)%64)-32)/16-1
pan=np.array([[yy>=15-hgt[xx] for xx in range(256)] for yy in range(16)])
o=b''
for s in(0,4):
    q=np.roll(pan,-s,1); b=np.packbits(q,axis=1); o+=b.tobytes()
open('pano.bin','wb').write(o)
# --- font 5x7 columns
FT={' ':'0000000000','0':'3E5149453E','1':'00427F4000','2':'4261514946','3':'2141454B31','4':'1814127F10','5':'2745454539','6':'3C4A494930','7':'0171090503','8':'3649494936','9':'064949291E','A':'7E1111117E','B':'7F49494936','C':'3E41414122','D':'7F4141221C','E':'7F49494941','F':'7F09090901','G':'3E4149497A','H':'7F0808087F','I':'00417F4100','J':'2040413F01','K':'7F08142241','L':'7F40404040','M':'7F020C027F','N':'7F0408107F','O':'3E4141413E','P':'7F09090906','Q':'3E4151215E','R':'7F09192946','S':'4649494931','T':'01017F0101','U':'3F4040403F','V':'1F2040201F','W':'3F4038403F','X':'6314081463','Y':'0708700807','Z':'6151494543',':':'0036360000','/':'2010080402','+':'08083E0808','-':'0808080808','!':'00005F0000','>':'2214082214','<':'1422081422','.':'0060600000'}
f=np.zeros((64,8),np.uint8)
for ch,hx in FT.items():
    cs=bytes.fromhex(hx); g=np.zeros((8,8),bool)
    for i,b in enumerate(cs):
        for y in range(7):
            if b>>y&1: g[y,i+1]=1; g[y,i+2]=1
    f[ord(ch)-32]=np.packbits(g,axis=1)[:,0]
open('font.bin','wb').write(f.tobytes())
open('gen.inc','w').write(asm)
x=''

gb=[VW.index((p,k)) if (p,k) in VW else 0 for p in range(5) for k in range(NK)]
x+=db('viewbk',[[1,3,6][v//8] for v in gb])+db('viewr',[v%8*8 for v in gb])+db('maxk',MAXK)
bank={1:mapsU[:64].tobytes(),3:mapsU[64:128].tobytes(),6:mapsU[128:].tobytes()+mapsL.tobytes(),7:b'',0:b'',4:b''}
base={7:0xC000,6:0xC000,0:0xF600,4:0xF600}; cap={7:16384,6:16384,0:2560,4:2560}
where={}
for key in sorted(packs,key=lambda q:-len(packs[q])):
    d=packs[key]
    for b in (0,4,6,7):
        if len(bank[b])+len(d)<=cap[b]: where[key]=(b,base[b]+len(bank[b])); bank[b]+=d; break
    else: raise SystemExit('sem espaco')
for b in bank: open(f'bank{b}.bin','wb').write(bank[b]); print('banco',b,len(bank[b]))
x+='packtab:\n'+''.join(f' db {where[l,n][0]}\n dw {where[l,n][1]}\n' for l in range(4) for n in range(8))
open('gen.inc','w').write(asm+x)
