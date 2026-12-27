# compila as musicas de musicas/N-nome.py (0 menu, 1 a 4 niveis, 5 ecra final) para o banco 7 e gera a referencia dos registos do AY
# cada musica define VOZES (3 listas de compassos; compasso = [(instrumento, nota midi ou None, imagens)]) e VOLTA (compasso onde repete)
#   voz 0: canal A melodia; voz 1: canal B baixo e bateria; voz 2: canal C acompanhamento (na corrida o C e' do motor; o ruido passa para o B)
# instrumento: passos [(volume, ruido, periodo)], arp, vib (inicio, divisor, tabela), fim (volume da ultima imagem), desl (deslize da nota anterior)
# pista: 00 pausa; 01-7F nota (midi-27 + transposicao); 80+i instrumento; A0 volta; A1 fim do padrao;
#        A2 padrao (endereco, transposicao); A3 n duracao longa; C0+n duracao n+1
# passo: volume | 80 fica no ultimo | 40 +ruido | 20 +periodo(2) | 10 +repeticoes;  90 = volta ao primeiro passo
import os,json
CLK=1773400; NOMES=['0-menu','1-prado','2-deserto','3-neve','4-noite','5-final']
per=lambda n: int(round(CLK/(16*440*2**((n+27-69)/12))))
KV={200:82,180:91,90:183,140:118,150:110,160:103}                          # amplitude do vibrato = periodo*K/16384
TV={6:[0,1,1,0,-1,-1],8:[0,1,2,1,0,-1,-2,-1]}
org=0xC000+os.path.getsize('bank7.bin')+os.path.getsize('menu.zx0')
# zonas: banco 7 (niveis) e, para o menu e o ecra final, RAM livre fora dos bancos (copiada no arranque a partir do banco 0)
Z=[[org,bytearray(),0x4000],[0x5B00,bytearray(),0x4A0],[0xBF02,bytearray(),0xFC]]; pref=[0]; w=lambda v:bytes((v&255,v>>8))
def put(b):
    b=bytes(b)
    for o,m,_ in Z:
        i=bytes(m).find(b)
        if i>=0: return o+i
    for z in pref:
        o,m,mx=Z[z]
        if len(m)+len(b)<=mx: m.extend(b); return o+len(m)-len(b)
    raise SystemExit('NAO CABE')
def norm(q,d):               # instrumento em forma canonica
    if q is None: return None
    p=list(q['passos']); L=len(p); modo='fica'
    if L==d or L>40:
        for k in range(1,L//2+1):
            if all(p[i]==p[i%k] for i in range(L)): 
                if k>1: p=p[:k]; modo='volta'
                break
    if modo=='fica':
        while len(p)>1 and p[-1]==p[-2]: p.pop()
    a=q.get('arp')
    if a:
        a=list(a)
        for k in range(1,len(a)+1):
            if all(a[i]==a[i%k] for i in range(len(a))): a=a[:k]; break
    return (tuple(p),modo,tuple(a) if a else None,q.get('vib'),q.get('fim'),q.get('desl',0))
def modelo(vozes,volta):     # o que o chip deve tocar, imagem a imagem: a musica e, a seguir, mais uma volta
    F=[]
    for v in vozes:
        f=[]; prev=0
        for b in v+v[volta:]:
            for q,n,d in b:
                if n is None: f+=[(None,0,None)]*d; continue
                P,modo,a,vib,fim,desl=q; base=per(n-27)
                if vib: am=max(1,base*KV[vib[1]]>>14)
                for i in range(d):
                    vol,r,p=P[i%len(P)] if modo=='volta' else P[min(i,len(P)-1)]
                    if p is None:
                        p=per(n-27+(a[i%len(a)] if a else 0))
                        if desl and i<3:
                            p+=(prev-base)*(3-i)//5
                        if vib and i>vib[0]: p+=TV[vib[2]][i%vib[2]]*am
                    if fim is not None and i==d-1: vol=fim
                    f.append((p,vol,r))
                prev=base
        F.append(f)
    return list(zip(*F))
def pista(bars,ids,volta):
    def enc(b,t0=0):
        o=bytearray(); I=D=None
        for q,n,d in b:
            if n is not None and ids[q]!=I: I=ids[q]; o+=bytes([0x80|I]) if I<32 else bytes([0xA4,I])
            if d!=D: D=d; o+=bytes([0xC0+d-1]) if d<=64 else bytes([0xA3,d])
            o.append(0 if n is None else n-27-t0)
        return bytes(o)
    def key(b):
        r=next((n for _,n,_ in b if n is not None),0); return tuple((i,None if n is None else n-r,d) for i,n,d in b),r
    # divide em meios compassos quando isso poupa memoria
    best=None
    for div in(1,2):
        bs=[]; vi=0
        for k,b in enumerate(bars):
            if k==volta: vi=len(bs)
            T=sum(x[2] for x in b); acc=0; cut=None
            if div==2:
                for j,x in enumerate(b):
                    if acc==T//2: cut=j
                    acc+=x[2]
            bs+= [b[:cut],b[cut:]] if cut else [b]
        ks=[key(b) for b in bs]; pats={}
        for k,r in ks: pats.setdefault(k,[]).append(r)
        use={}; tot=0
        for k,rs in pats.items():
            L=len(enc([(i,None if n is None else n+rs[0],d) for i,n,d in k]))
            if len(rs)>1 and L*len(rs)>L+1+4*len(rs): use[k]=rs[0]; tot+=L+1+4*len(rs)
            else: tot+=L*len(rs)
        if best is None or tot<best[0]: best=(tot,bs,ks,use,vi)
    tot,bs,ks,use,vi=best; ad={k:put(enc([(i,None if n is None else n+r0,d) for i,n,d in k])+b'\xa1') for k,r0 in use.items()}
    o=bytearray(); lp=0
    for j,((k,r),b) in enumerate(zip(ks,bs)):
        if j==vi: lp=len(o)
        o+=b'\xa2'+w(ad[k])+bytes([(r-use[k])&255]) if k in ad else enc(b)
    a=put(o+b'\xa0'); return a,a+lp
tab=[]; refs=[]; info=[]
for nome in NOMES:
    f=f'musicas/{nome}.py'
    if not os.path.exists(f): tab.append(None); refs.append(None); info.append(0); print(nome,'nao existe: usa a do nivel 1'); continue
    g={}; exec(open('musicas/comum.py').read(),g); exec(open(f).read(),g); a0=sum(len(z[1]) for z in Z); pref=[1,2,0] if nome[0] in '05' else [0]; volta=g['VOLTA']
    V=[[[(norm(q,d),n,d) for q,n,d in b] for b in v] for v in g['VOZES']]
    T=[sum(d for b in v for _,_,d in b) for v in V]; assert len(set(T))==1,T
    cont={}
    for v in V:
        for b in v:
            for q,n,d in b:
                if q and n is not None: cont[q]=cont.get(q,0)+1
    curto=lambda q:not(q[2] or q[3] or q[5] or q[4] is not None)
    usados=sorted(cont,key=lambda q:(curto(q),-cont[q])); NL=sum(not curto(q) for q in usados); assert len(usados)<=48,len(usados); defs=b''
    for p,modo,a,vib,fim,desl in usados:
        s=b''; k=0
        while k<len(p):
            j=k
            while j<len(p) and p[j]==p[k]: j+=1
            n=j-k; vol,r,pp=p[k]; ult=modo=='fica' and j==len(p); e=(bytes([r]) if r is not None else b'')+(w(pp) if pp is not None else b''); h=vol|(0x40 if r is not None else 0)|(0x20 if pp is not None else 0)
            if ult: s+=bytes([h|0x80])+e
            elif n*(1+len(e))>2+len(e): s+=bytes([h|0x10])+e+bytes([n])
            else: s+=(bytes([h])+e)*n
            k=j
        if modo=='volta': s+=b'\x90'
        if curto((p,modo,a,vib,fim,desl)): defs+=w(put(s)); continue
        defs+=w(put(s))+(w(put(bytes(x&127 for x in a)+b'\x80')) if a else b'\0\0')+bytes([vib[0] if vib else 0,KV[vib[1]] if vib else 0,(1 if vib and vib[2]==6 else 0)|(2 if desl else 0),255 if fim is None else fim])
    ida=put(defs); ids={q:k for k,q in enumerate(usados)}
    vs=[pista(v,ids,volta) for v in V]; tab.append(put(w(ida)+bytes([NL])+b''.join(w(a)+w(l) for a,l in vs)))
    R=modelo(V,volta); refs.append(R); info.append(sum(len(z[1]) for z in Z)-a0); print(f'{nome}: {T[0]/50:.2f} s, {sum(len(z[1]) for z in Z)-a0} bytes, {len(usados)} instrumentos',end='')
    c=f'musicas/{nome}.csv'
    if os.path.exists(c):    # confere com os registos do autor (canais dele: melodia, acompanhamento, baixo)
        M=[list(map(int,l.split(','))) for l in open(c)]; bv=bp=bn=0; DD=[]; mx=0; assert len(M)==T[0],(len(M),T[0])
        for x,r in zip(M,R):
            for cs,vz in((0,0),(1,2),(2,1)):
                P,vv=x[2*cs]|x[2*cs+1]<<8,x[8+cs]; no=not x[7]>>(3+cs)&1; p,v,rr=r[vz]
                bv+=vv!=v; bn+=no!=(rr is not None) or (no and x[6]!=rr)
                if vv and v and P!=p: bp+=1; mx=max(mx,abs(P-p)/P); DD.append((M.index(x),vz,P,p,vv))
        print(f'; face ao autor: volumes diferentes {bv}, ruidos {bn}, periodos {bp} (maximo {mx*100:.1f}%)',DD[:12] if os.environ.get('VER') else '')
    else: print()
if tab[0] is None: tab[0]=tab[1]; refs[0]=refs[1]      # sem musica propria, o menu usa a do primeiro nivel
out=Z[0][1]; open('musicas.bin','wb').write(out); open('musicas2.bin','wb').write(Z[1][1]); open('musicas3.bin','wb').write(Z[2][1]); print('fora do banco 7:',len(Z[1][1]),'de',Z[1][2],'e',len(Z[2][1]),'de',Z[2][2]); livre=0x10000-org-len(out)-(os.path.getsize('fim.zx0') if os.path.exists('fim.zx0') else 0)
print('total',len(out),'livre no banco 7:',livre)
if livre<0: print('NAO CABE')
open('musicas.inc','w').write(f'MSONGS equ {org}\nmtab: dw '+','.join(str(t or 0) for t in tab)+'\npertab:\n dw 0\n'+''.join(' dw '+','.join(str(per(n)) for n in range(a,min(a+16,80)))+'\n' for a in range(1,80,16)))
json.dump(refs,open('/tmp/ref.json','w'))
