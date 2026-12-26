# Z128 Racing Rock (MmmPT)
intro=[('E','-:16'),('E','-:16'),('C','E4:2 G4:2 C5:2 E5:2 G4:2 C5:2 E5:2 G5:2'),('D','F#4:2 A4:2 D5:2 F#5:2 A5:2 F#5:2 A5:2 B5:2')]
A=[('Em','E5:3 E5:1 G5:2 B5:4 A5:2 G5:2 A5:2'),('C','G5:3 E5:3 C5:2 E5:2 G5:2 E5:4'),
   ('D','F#5:3 F#5:1 A5:2 D6:4 C6:2 B5:2 A5:2'),('Em','B5:6 G5:2 E5:4 -:2 D5:2'),
   ('Em','E5:3 E5:1 G5:2 B5:4 A5:2 B5:2 D6:2'),('C','E6:3 D6:3 C6:2 B5:2 C6:2 G5:4'),
   ('D','A5:3 B5:3 A5:2 F#5:2 G5:2 A5:2 F#5:2'),('B','B5:8 F#5:2 A5:2 B5:2 D#6:2')]
B=[('C','E6:6 D6:2 C6:4 G5:4'),('D','D6:6 C6:2 B5:2 A5:2 F#5:4'),('Em','G5:2 B5:2 E6:4 D6:2 B5:6'),('G','D6:4 B5:2 G5:2 A5:2 B5:6'),
   ('C','E6:6 D6:2 C6:2 E6:2 G6:4'),('D','F#6:6 E6:2 D6:4 A5:4'),('E','G#5:2 B5:2 E6:2 G#6:2 F#6:4 E6:4'),('E','E6:10 -:2 B5:2 D6:2')]
run=lambda a:' '.join(f'{n}:1' for n in a.split())
S=[('Em',run('E5 G5 B5 E6 B5 G5 E5 G5 B5 E6 G6 E6 B5 G5 B5 E6')),('C',run('C5 E5 G5 C6 G5 E5 C5 E5 G5 C6 E6 C6 G5 E5 G5 C6')),
   ('D',run('D5 F#5 A5 D6 A5 F#5 D5 F#5 A5 D6 F#6 D6 A5 F#5 A5 D6')),('B','B5:2 D#6:2 F#6:2 B6:2 A6:2 F#6:2 D#6:2 B5:2')]
CH={'Em':('E',[0,3,7]),'C':('C',[0,4,7]),'D':('D',[0,4,7]),'B':('B',[0,4,7]),'G':('G',[0,4,7]),'E':('E',[0,4,7])}
env=[(15,None,None)]*2+[(13,None,None)]*10+[(12,None,None)]*12+[(11,None,None)]*12+[(10,None,None)]
mel=dict(passos=env,vib=(9,90,8),fim=7); curta=dict(passos=env,vib=(9,90,8))
VOZES=[[],[],[]]; VOLTA=len(intro); ini=0
for bi,(ch,m) in enumerate(intro+A+B+S+A):
    root,iv=CH[ch]; r=midi(root+'2'); gu=[]; bx=[]; fill=bi==3 or bi%4==3
    VOZES[0].append([((None if n is None else mel if d>1 else curta),n,d*4) for n,d in bar(m)])
    for f in range(64):
        s,t=divmod(f,4); vb=[11,10,9,7][t] if s%4!=3 else [9,7,5,3][t]; rg=None
        if bi<2: vb=vb-3 if bi==1 else 0
        nt=r+(12 if (s//2)%2 else 0); vc=13 if f%8<6 else 7; pp=None; rb=None
        if bi==0: nt=28+f//6; vc=12
        if bi==1: nt=39+f//5; vc=12
        kick=s in(0,6,8,10); snare=s in(4,12) or (fill and s>=12)
        if bi>=1 and kick and t<3: pp=[700,1300,2400][t]; vc=15
        if bi>=1 and snare:
            if t<3: rb=[6,9,12][t]; vc=[15,13,10][t]; pp=[500,650,800][t]
        elif bi>=1 and s%2==0 and t==0: rg=1; vb=10
        gu.append((r+24,iv[f%3],vb,rg,None)); bx.append((nt,0,vc,rb,pp))
    VOZES[2].append(corta(gu,[48,16] if fill else [64]))
    if bi<2: bx=[(bx[0][0] if bi==0 else bx[32*(f//32)][0],x[0]-(bx[0][0] if bi==0 else bx[32*(f//32)][0]),x[2],x[3],x[4]) for f,x in enumerate(bx)]
    VOZES[1].append(corta(bx,[64] if bi==0 else [32,32] if bi==1 else [8]*6+[4]*4 if fill else [8]*8))
