# ajudas comuns as pistas das musicas (notas em MIDI)
N={'C':0,'C#':1,'D':2,'D#':3,'E':4,'F':5,'F#':6,'G':7,'G#':8,'A':9,'A#':10,'B':11}
def midi(s): return 12*(int(s[-1])+1)+N[s[:-1]]
def per(m): return int(round(1773400/(16*440*2**((m-69)/12))))
def bar(s): return [(None if t.split(':')[0]=='-' else midi(t.split(':')[0]),int(t.split(':')[1])) for t in s.split()]
def corta(im,cortes):
    """im: imagens (nota, desvio do arpejo, volume, ruido, periodo) de um compasso; cortes: duracoes. Devolve notas com instrumento = conteudo."""
    o=[]; p=0
    for L in cortes:
        q=im[p:p+L]; p+=L; n=q[0][0]
        if all(x[2]==0 for x in q): o.append((None,None,L)); continue
        ps=tuple((v,r,pp) for _,_,v,r,pp in q); ar=tuple(x[0]+x[1]-n for x in q)
        o.append((dict(passos=ps,arp=ar if any(ar) else None),n,L))
    assert p==len(im); return o
