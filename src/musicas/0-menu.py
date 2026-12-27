# ZX128 Menu Engine Speed: notas originais, escritas como pistas para o leitor do jogo (repete inteira)
# vozes: 0 = canal A melodia, 1 = canal C do autor (baixo e bateria), 2 = canal B do autor (guitarra e segunda voz)
S=4
_M=[('Dm','-:16')]*4+[
 ('Dm','D4:3 D4:3 F4:2 A4:6 G4:2'),('Dm','F4:3 D4:3 C4:2 D4:8'),('Bb','D4:3 F4:3 G4:2 A#4:6 A4:2'),('C','G4:3 E4:3 D4:2 C4:8'),
 ('Dm','D4:3 D4:3 F4:2 A4:6 C5:2'),('Bb','A#4:3 A4:3 F4:2 D4:8'),('Gm','G4:3 A#4:3 A4:2 G4:6 F4:2'),('A','E4:8 C#4:4 A3:4'),
 ('Dm','D4:4 A4:4 F4:4 D4:4'),('Bb','A#3:4 F4:4 D4:8'),('C','C4:4 G4:4 E4:4 C4:4'),('A','A4:8 -:8')]
CH={'Dm':('D',[0,3,7],38),'Bb':('A#',[0,4,7],34),'C':('C',[0,4,7],36),'Gm':('G',[0,3,7],43),'A':('A',[0,4,7],33)}
MEL=dict(passos=[(v,None,None) for v in (8,10,12,13)]+[(max(8,13-i//14),None,None) for i in range(4,36)],vib=(18,180,6))
VOZ=dict(passos=[(11,None,None)]); GUI=dict(passos=[(v,None,None) for v in(11,9,7,5)])
VOLTA=0; VOZES=[[],[],[]]
for bi,(ch,mel) in enumerate(_M):
    root,iv,r=CH[ch]; tons={(N[root]+i)%12 for i in iv}; m=bar(mel)
    VOZES[0].append([(None if n is None else MEL,n,d*S) for n,d in m])
    g=[(GUI,r+12+(7 if s%4>=2 else 0),S) for s in range(16)]
    if bi<2: g=[(None,None,64)]
    if bi>=8:
        g=[]; s=0
        for n,d in m:
            if n is None: g+=[(GUI,r+12+(7 if k%4>=2 else 0),S) for k in range(s,s+d)]
            else: g.append((VOZ,next(x for x in range(n-3,n-11,-1) if x%12 in tons),d*S))
            s+=d
    VOZES[2].append(g)
    im=[]
    for f in range(16*S):
        s,t=divmod(f,S); n=r+(12 if s%4==2 else 0); p=None; z=None; v=12 if bi>=4 else 0
        if s%2==0 and t<3: p=1500+t*650+(200 if s%4 else 0); v=15-t*2
        if s in(4,12) or (bi%4==3 and s>=12):
            if t<3: z=(6,9,12)[t]; v=(15,13,10)[t]
        elif bi>=4 and s%4==2 and t==0: z=1; v=11
        if bi<2 and s%8>=6: p=2600-((s%8-6)*S+t)*150; v=13
        im.append((n,0,v,z,p))
    c=[]; s=0
    while s<16:                          # junta semicolcheias mudas ou de baixo seguido a anterior
        L=2 if s%2==0 and (bi>=4 or s%8!=6 or True) and im[(s+1)*S][0]==im[s*S][0] and not (bi%4==3 and s>=12) else 1
        c.append(L*S); s+=L
    VOZES[1].append(corta(im,c))
