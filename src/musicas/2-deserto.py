# ZX128 Desert Rider v2 (MmmPT)
intro=[('E','-:16'),('E','-:16'),('E','-:8 B4:2 C5:1 B4:1 G#4:4'),('E','E4:2 F4:2 G#4:2 A4:2 B4:2 C5:2 D5:2 D#5:2')]
A=[('E','E5:6 F5:1 E5:1 G#5:4 F5:2 E5:2'),('E','B5:4 C6:2 B5:2 A5:2 G#5:2 A5:4'),('F','A5:6 B5:1 A5:1 C6:4 A5:2 F5:2'),('E','G#5:2 A5:1 G#5:1 F5:2 E5:10'),
   ('E','E5:2 G#5:2 B5:4 C6:2 B5:2 D6:2 C6:2'),('Am','E6:8 D6:2 C6:2 B5:2 A5:2'),('Dm','D6:4 F6:2 E6:2 D6:2 C6:2 B5:2 C6:2'),('E','B5:2 C6:1 B5:1 G#5:4 E5:8')]
B=[('Am','A5:8 E6:6 D6:2'),('Am','C6:4 D6:2 C6:2 A5:8'),('F','F5:4 A5:4 C6:4 F6:4'),('E','E6:12 D6:2 C6:2'),
   ('Dm','D6:8 A5:4 D6:2 E6:2'),('Am','E6:6 C6:2 A5:8'),('F','F6:4 E6:2 D6:2 C6:2 B5:2 A5:2 C6:2'),('E','B5:12 -:4')]
S=[('E','E5:4 F5:2 G#5:2 B5:4 G#5:2 F5:2'),('F','A5:4 C6:2 A5:2 F5:4 A5:4'),
   ('Dm','D5:4 F5:2 A5:2 D6:4 C6:2 A5:2'),('E','B5:4 G#5:2 F5:2 E5:8')]
CH={'E':'E','F':'F','Am':'A','Dm':'D'}
VOZES=[[],[],[]]; VOLTA=len(intro); prev=0
def ins(n,d):
    k=2 if per(n)<100 else 0; e=[(15-k,None,None)]*2+[(13-k,None,None)]*10+[(12-k,None,None)]*12+[(11-k,None,None)]*12+[(10-k,None,None)]
    q=dict(passos=e,vib=(7,150,8))
    if d>1: q['fim']=7
    if d>=4 and prev: q['desl']=1
    return q
for bi,(ch,m) in enumerate(intro+A+B+S+A):
    prev=0; r=midi(CH[ch]+'2'); gu=[]; bx=[]; v=[]; root=CH[ch]
    for n,d in bar(m):
        v.append((None if n is None else ins(n,d),n,d*5)); prev=1 if n is not None else prev
    VOZES[0].append(v); drone=bi<4 or bi in(12,13); fill=bi%4==3
    for f in range(80):
        s,t=divmod(f,5); gal=s%4!=1; rg=rb=pp=None
        if drone: g,a=r+(0,0,7,0)[s//4],0; vb=11 if gal else 8
        else: g,a=r+12,7 if t%2 else 0; vb=[12,11,9,8,7][t] if gal else 4
        if bi==0: vb=max(0,min(13,f//5))
        step=1 if (root=='E' and s in(14,15) and bi%2) else 0
        nt=r+step+(12 if s in(10,11) else 0); vc=(13 if t<4 else 8) if gal else 6
        kick=s in(0,2,3,8,10,11); snare=s in(4,12) or (fill and s>=12)
        if bi==0: kick=s in(0,8); vc=0; snare=False
        if bi==1: kick=s in(0,3,6,8,11,14); vc=0; snare=False
        if kick and t<3: pp=[900,1600,2900][t]; vc=15
        if snare:
            if t<3: rb=[9,14,20][t]; vc=[15,13,10][t]; pp=[600,800,1100][t]
        elif bi>=2 and s%4==2 and t==0: rg=2; vb=10
        gu.append((g,a,vb,rg,None)); bx.append((nt,0,vc,rb,pp))
    VOZES[2].append(corta(gu,[20]*4 if drone else [60,20] if fill else [80]))
    VOZES[1].append(corta(bx,[5]*16))
