# ZX128 Loaded Road Night v2 (MmmPT): notas originais, escritas como pistas para o leitor do jogo
# vozes: 0 = canal A melodia, 1 = canal B baixo e bateria, 2 = canal C guitarra (na corrida o motor ocupa o C)
_N={'C':0,'C#':1,'D':2,'D#':3,'E':4,'F':5,'F#':6,'G':7,'G#':8,'A':9,'A#':10,'B':11}
def _m(s): return 12*(int(s[-1])+1)+_N[s[:-1]]
_A=[('Dm','D3:3 F3:3 G3:2 A3:6 G3:2'),('Eb','G3:3 D#3:3 G3:2 A#3:6 A3:2'),('Gm','G3:3 A#3:3 A3:2 G3:6 D3:2'),('A','E3:3 C#3:3 E3:2 A3:8'),
   ('Dm','D3:3 F3:3 G3:2 A3:6 D4:2'),('Bb','D4:3 A#3:3 A3:2 F3:6 A#3:2'),('Gm','A#3:3 A3:3 G3:2 D3:6 G3:2'),('A','A3:3 G3:3 E3:2 C#3:8')]
_B=[('Gm','D4:8 A#3:4 G3:4'),('Dm','A3:6 G3:2 F3:8'),('Eb','A#3:6 G3:2 D#4:8'),('A','C#4:8 E4:4 C#4:4'),
   ('Gm','D4:6 A#3:2 G3:4 A#3:4'),('Dm','F4:8 D4:4 A3:4'),('Eb','G4:6 F4:2 D#4:4 A#3:4'),('A','A3:8 C#4:8')]
_S=[('Dm','D3:2 F3:1 G3:1 A3:4 G3:1 A3:1 D4:2 A3:4'),('Eb','D#3:2 G3:1 A#3:1 D#4:4 A#3:2 G3:2 D#3:4'),('Gm','G3:2 A#3:1 C4:1 D4:4 C4:1 A#3:1 A3:2 G3:4'),('A','C#4:4 A#3:4 A3:8'),
   ('Dm','D3:3 F3:3 G3:2 A3:8'),('Bb','A#3:3 A3:3 G3:2 F3:8'),('Gm','G3:3 A#3:3 D4:2 A#3:4 G3:4'),('A','A3:6 E3:2 C#3:4 E3:2 C#3:2')]
_CH={'Dm':('D',[0,3,7],38),'Eb':('D#',[0,4,7],39),'Gm':('G',[0,3,7],43),'A':('A',[0,4,7],33),'Bb':('A#',[0,4,7],34)}
_D=[5,4,5,4]
# passo = (volume, ruido ou None, periodo ou None); o ultimo passo mantem-se
_K=[800,1500,2600]; _SN=[500,650,800]; _SR=[6,9,12]
INST={
 'mel':dict(passos=[(11,None,None)]*2+[(13,None,None)],vib=(12,140,6),fim=7),
 'voz':dict(passos=[(11,None,None)]),
 'gui':dict(passos=[(v,None,None) for v in(11,9,7,5,4,4,3,2,1)],arp=[0,7,0,7,0,0,7,0,7]),
 'bombo':dict(passos=[(13,1,800),(15,None,1500),(15,None,2600),(8,None,None),(7,None,None)]),
 'bombo2':dict(passos=[(10,1,800),(15,None,1500),(15,None,2600),(7,None,None)]),
 'prato':dict(passos=[(10,1,None),(7,None,None)]),
 'tarola':dict(passos=[(v,r,p) for v,r,p in zip((15,15,13),_SR,_SN)]+[(8,None,None),(7,None,None)]),
 'tarola2':dict(passos=[(v,r,p) for v,r,p in zip((15,15,13),_SR,_SN)]+[(7,None,None)]),
}
VOLTA=0
VOZES=[[],[],[]]
for _bi,(_c,_mel) in enumerate(_A+_B+_S):
    _root,_iv,_r=_CH[_c]; _t={(_N[_root]+i)%12 for i in _iv}; _p=0; _m1=[]; _m2=[]
    for _q in _mel.split():
        _n,_d=_q.split(':'); _n=_m(_n); _d=int(_d); _L=sum(_D[(_p+k)%4] for k in range(_d)); _p+=_d
        _m1.append((INST['mel'],_n,_L)); _m2.append((INST['voz'],next(m for m in range(_n-3,_n-11,-1) if m%12 in _t),_L))
    VOZES[0].append(_m1); VOZES[2].append(_m2 if 8<=_bi<16 else [(INST['gui'],_r+12,9)]*8)
    _b=[]
    for _s in range(16):
        _i='tarola' if _s%2==0 else 'tarola2'
        if not(_s in(4,12) or (_bi%8==7 and _s>=10)): _i='bombo2' if _s==11 else 'bombo' if _s in(0,2,6,8,10,14) else 'prato'
        _b.append((INST[_i],_r+(12 if _s in(6,14) else 0),_D[_s%4]))
    VOZES[1].append(_b)
