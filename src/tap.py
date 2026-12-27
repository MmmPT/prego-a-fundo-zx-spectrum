import struct
def blk(flag,d):
    b=bytes([flag])+d; x=0
    for c in b:x^=c
    b+=bytes([x]); return struct.pack('<H',len(b))+b
hdr=lambda t,n,l,a,b: blk(0,bytes([t])+n.ljust(10).encode()+struct.pack('<HHH',l,a,b))
num=lambda n:str(n).encode()+b'\x0e\0\0'+struct.pack('<H',n)+b'\0'
def line(n,d): d+=b'\r'; return struct.pack('>H',n)+struct.pack('<H',len(d))+d
R=lambda f:open(f,'rb').read()
if __name__=='__main__':
    main=R('main.bin'); scr=R('loading.scr')
    b=line(10,b'\xe7'+num(0)+b':\xda'+num(0)+b':\xd9'+num(0)+b':\xfd'+num(24575)+b':\xfb')+line(15,b'\xef""\xaa')+line(20,b'\xef""\xaf')+line(30,b'\xf9\xc0'+num(24576))
    t=hdr(0,'PREGO',len(b),10,len(b))+blk(255,b)+hdr(3,'ecra',6912,16384,32768)+blk(255,scr)+hdr(3,'prego',len(main),24576,32768)+blk(255,main)
    for f in['0','4','1','3','6','7m','0m']: t+=blk(255,R(f'bank{f}.bin'))
    open('../jogo/prego-a-fundo.tap','wb').write(t); print('tap',len(t),'segundos ~',round(len(t)*8*1.5*2*855/3.5e6*1.0))

