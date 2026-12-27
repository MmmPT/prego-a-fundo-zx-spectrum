import struct,subprocess,re,sys
exec(open('carrega.py').read())
from tap import blk,hdr,num,line,R
sym=lambda n:int(re.search(r'^'+n+r': EQU 0x(\w+)',open('rota.sym').read(),re.M).group(1),16)&0xffff
_m=R('main.bin'); assert not any(_m[0x2000:0x3600]) and sym('player')==0x9600 and 0x6000+len(_m)<0xBE00
open('mainA.bin','wb').write(_m[:0x2000].rstrip(b'\0')); open('mainB.bin','wb').write(_m[0x3600:])
bl=[(0x10,0xF600,'bank0.bin'),(0x14,0xF600,'bank4.bin'),(0x11,0xC000,'bank1.bin'),(0x13,0xC000,'bank3.bin'),(0x16,0xC000,'bank6.bin'),(0x17,0xC000,'bank7m.bin'),(0x10,0xC000,'bank0m.bin'),(0x10,0x6000,'mainA.bin'),(0x10,0x9600,'mainB.bin')]
D=[R(f) for _,_,f in bl]
n=sum(map(len,D)); ones=sum(bin(b).count('1') for d in D for b in d); T=(ones*3420+(n*8-ones)*1710)/3546900
bps=round(n/T); tot=int(n/bps); W=list(map(int,sys.argv[1:8])) if len(sys.argv)>7 else [8,14,15,4,3,8,8]
open('carrega.inc','w').write(f'BPS equ {bps}\nSTEP equ {round(240*256/tot)}\nGAME equ {sym("start")}\n'+''.join(f'W{i+1} equ {w}\n' for i,w in enumerate(W))+f'dig: db {tot//100*8},{tot//10%10*8},{tot%10*8}\nblocks:\n'+''.join(f' db {p}\n dw {a},{len(d)}\n' for (p,a,_),d in zip(bl,D))+' db 0\n')
s=build(tot); open('carrega.scr','wb').write(s); png(s,'carrega.png')
o=subprocess.run(['../ext/sjasmplus/sjasmplus','carrega.asm','--sym=carrega.sym'],capture_output=True,text=True).stderr; print('\n'.join(l for l in o.split('\n') if 'error' in l or 'fim' in l)); assert ': error' not in o
C=R('carrega.bin'); b=line(10,b'\xe7'+num(0)+b':\xda'+num(0)+b':\xd9'+num(0)+b':\xfd'+num(24575)+b':\xfb')+line(15,b'\xef""\xaa')+line(20,b'\xef""\xaf')+line(30,b'\xf9\xc0'+num(0x8000))
B=[hdr(0,'PREGO',len(b),10,len(b)),blk(255,b),hdr(3,'ecra',6912,16384,32768),blk(255,s),hdr(3,'fita',len(C),0x8000,32768),blk(255,C)]+[blk(255,d) for d in D]+[blk(255,b'FIM')]
open('../jogo/prego-a-fundo-animado.tap','wb').write(b''.join(B)); print('bytes/s',bps,'segundos',tot,'carregador',len(C),'tap',sum(map(len,B)))
