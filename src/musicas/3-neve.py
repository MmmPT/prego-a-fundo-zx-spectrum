# ZX128 Frozen Speed (MmmPT)
run=lambda a:' '.join(f'{n}:2' for n in a.split())
intro=[('Em',run('E5 B5 G5 B5 F#5 B5 G5 B5')),('C',run('E5 C6 G5 C6 E5 C6 G5 C6')),
   ('Am',run('E5 C6 A5 C6 E5 C6 A5 C6')),('B','F#5:4 B5:4 D#5:2 E5:2 F#5:2 A5:2')]
A=[('Em','B5:6 A5:2 G5:2 F#5:2 E5:4'),('C','G5:6 A5:2 G5:2 E5:2 C5:4'),('D','A5:6 G5:2 F#5:2 A5:2 D6:4'),('Em','B5:12 E5:2 F#5:2'),
   ('Em','G5:4 F#5:2 G5:2 B5:4 E5:4'),('C','C6:4 B5:2 A5:2 G5:4 E5:4'),('Am','A5:4 B5:2 C6:2 B5:2 A5:2 E5:4'),('B','F#5:4 D#5:4 F#5:4 B5:4')]
B=[('C','E5:4 G5:4 C6:6 B5:2'),('D','A5:6 F#5:2 D5:4 A5:4'),('Em','B5:8 G5:4 E5:4'),('G','D6:6 C6:2 B5:8'),
   ('C','C6:4 B5:2 C6:2 E6:4 C6:4'),('D','D6:4 C6:2 B5:2 A5:4 F#5:4'),('Em','G5:2 A5:2 B5:4 E6:8'),('B','D#6:8 B5:4 F#5:4')]
S=[('Em',run('E5 G5 B5 G5 E6 B5 G5 B5')),('C',run('E5 G5 C6 G5 E6 C6 G5 C6')),
   ('D',run('F#5 A5 D6 A5 F#5 A5 D6 A5')),('B','F#5:2 B5:2 D#6:2 B5:2 F#5:4 B5:4')]
CH={'Em':('E',[0,3,7]),'C':('C',[0,4,7]),'D':('D',[0,4,7]),'B':('B',[0,4,7]),'G':('G',[0,4,7]),'Am':('A',[0,3,7])}
def harm(n,ch,d):
    root,iv=CH[ch]; tons={(N[root]+i)%12 for i in iv}
    if d>=4:
        for m in range(n-3,n-10,-1):
            if m%12 in tons: return m
    esc=[0,3,4,6,7,9,11] if ch=='B' else [0,2,4,6,7,9,11]; m=n; k=0
    while k<2:
        m-=1
        if m%12 in esc: k+=1
    return m
def env(k): return [(15-k,None,None)]*2+[(13-k,None,None)]*10+[(12-k,None,None)]*12+[(11-k,None,None)]*12+[(10-k,None,None)]
V=(12,160,8); mel=dict(passos=env(0),vib=V,fim=7); sino=dict(passos=env(2),vib=V,fim=5); eco=dict(passos=env(6),vib=V,fim=1); eco2=dict(passos=env(6),vib=V)
voz=dict(passos=[(11,None,None)],fim=7)
VOZES=[[],[],[]]; VOLTA=len(intro)
for bi,(ch,m) in enumerate(intro+A+B+S+B):
    root,iv=CH[ch]; r=midi(root+'2'); b=bar(m); bx=[]; fill=bi%4==3 and bi>=4
    VOZES[0].append([(sino if bi<4 else mel,n,d*4) for n,d in b])
    if bi<4: VOZES[2].append([(None,None,6)]+[(eco,n,d*4) for n,d in b[:-1]]+[(eco2,b[-1][0],b[-1][1]*4-6)])
    elif bi<8: VOZES[2].append(corta([(r+12+(7 if (f//4)%4>=2 else 0),0,[11,9,8,5][f%4],None,None) for f in range(64)],[8]*8))
    else: VOZES[2].append([(voz,harm(n,ch,d),d*4) for n,d in b])
    for f in range(64):
        s,t=divmod(f,4); nt=r+(12 if s%4==2 else 0); vc=12 if t<3 else 8; rb=pp=None
        if bi<3: vc=8 if f<48 else 6
        kick=s%2==0 and bi>=4; snare=bi>=4 and s in(4,12)
        if bi==3 or (fill and s>=12): snare=s>=12 or s==8
        if kick and t<2: pp=[1100,2400][t]; vc=15
        if snare:
            if t<3: rb=[7,10,13][t]; vc=[15,12,9][t]; pp=[500,700,900][t]
        elif bi>=4 and s%4==2 and t==0: rb=1; vc=11
        if bi<2 and f%32<24: rb=2+f%3; vc=4; nt=r
        bx.append((nt,0,vc,rb,pp))
    VOZES[1].append(corta(bx,[24,4,4]*2 if bi<2 else [4]*16))
