# ZX128 Champions Lap v3 (conclusao do jogo): notas originais, escritas como pistas para o leitor do jogo; nao repete, acaba em silencio
# vozes: 0 = canal A melodia, 1 = canal C do autor (baixo e bateria), 2 = canal B do autor (arpejo e segunda voz)
S=15
_M=[('F','C3:2 F3:1 A3:3'),('Eb/G','G3:2 A#3:1 D#4:3'),('Ab6','C4:2 D#4:1 F4:3'),('Bb7','D4:2 F4:1 G#4:3'),
 ('C7sus4','G4:4 F4:2'),('C7','E4:3 G4:3'),('F','A4:4 F4:2'),('Bb','D4:2 F4:1 A#4:3'),('C7sus4','G4:3 E4:3'),('F','F4:6'),('F','F4:6')]
CH={'F':([5,9,0],41),'Eb/G':([3,7,10],43),'Ab6':([8,0,3,5],44),'Bb7':([10,2,5,8],46),'C7sus4':([0,5,7,10],36),'C7':([0,4,7,10],36),'Bb':([10,2,5],46)}
env=lambda i:(9,11,13,14)[i] if i<4 else max(11,14-i//20)
MEL=dict(passos=[(env(i),None,None) for i in range(90)],vib=(15,200,8)); VOZ=dict(passos=[(11,None,None)])
q=lambda f:f*12//90
VOLTA=11; VOZES=[[],[],[]]
for bi,(ch,mel) in enumerate(_M):
    pcs,low=CH[ch]; notas=sorted(48+((p-48)%12) for p in pcs); m=bar(mel); fim=bi==10
    hs=[next(x for x in range(n-3,n-12,-1) if x%12 in pcs) for n,_ in m]
    VOZES[0].append([(dict(MEL,passos=[(max(0,env(i)-q(i)),None,None) for i in range(90)]) if fim else MEL,n,d*S) for n,d in m])
    if bi>=6: VOZES[2].append([(dict(passos=[(max(0,11-q(i)),None,None) for i in range(90)]) if fim else VOZ,h,d*S) for h,(n,d) in zip(hs,m)])
    else: VOZES[2].append([(dict(passos=[(8,None,None)],arp=[x-notas[0] for x in notas for _ in range(3)]),notas[0],90)])
    im=[]
    for f in range(90):
        u,t=divmod(f,S); n=low+(12 if u in(2,5) else 0); p=None; z=None; v=(14,13,12,11,10,9)[min(5,t//2)]
        if (u==0 or u==2 and bi<9) and t<5: p=900+t*550; v=15
        if u==3 and t<8 and bi<9: z=6+t; v=max(8,15-t)
        if bi==8 and u>=3 and t%5<3: z=10; v=8+u+t%5
        if bi==9 and f<60: z=2; v=max(9,15-f//8)
        if fim: v=max(0,12-q(f))
        im.append((n,0,v,z,p))
    VOZES[1].append(corta(im,[15]*6))
for v in VOZES: v.append([(None,None,1)])
