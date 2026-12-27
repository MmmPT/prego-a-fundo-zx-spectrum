import base64
p=open('modelo-pagina.html').read()
R=lambda f:base64.b64encode(open(f,'rb').read()).decode()
p=p.replace('Rota 48','Rota 128').replace('ZX Spectrum 48K a correr','ZX Spectrum 128K, com lombas e música, a correr')
p=p.replace('A para travar, Enter para começar.','A para travar, Enter para começar, M liga e desliga a música durante o jogo. Se perderes, Começar repete a fase e Travar volta ao início.')
p=p.replace('<header><h1>Rota 128</h1><button id="snd"','<header><h1>Rota 128</h1><button id="mus" data-k="M">Música</button><button id="snd"')
p=p.replace('header{','header h1{margin-right:auto!important;font-size:24px!important;white-space:nowrap}header button{padding:0 11px;font-size:15px}header{gap:10px;')
i=p.rindex('<script>{'); 
files=[(5,0x2000,'main.bin'),(0,0x3600,'bank0.bin'),(4,0x3600,'bank4.bin')]+[(b,0,f'bank{b}.bin') for b in(1,3,6)]+[(7,0,'bank7m.bin'),(0,0,'bank0m.bin')]
import re
start=int(re.search(r'^start: EQU 0x(\w+)',open('rota.sym').read(),re.M).group(1),16)&0xffff
js='<script>\n'+open('emu.js').read()+'</script>\n<script>{\nconst DATA=['+',\n'.join(f'[{b},{o},"{R(f)}"]' for b,o,f in files)+'''];
const bk=Array.from({length:8},()=>new Uint8Array(16384));
for(const[b,o,s]of DATA){const d=Uint8Array.from(atob(s),c=>c.charCodeAt(0));if(b===5){bk[5].set(d.subarray(0,16384-o),o);bk[2].set(d.subarray(16384-o))}else bk[b].set(d,o)}
let ac=null,when=0,sound=false;
const emu=Spectrum128(Z80,bk,{pc:'''+str(start)+''',cont:true}),held=emu.held;
const g=document.getElementById('c').getContext('2d'),im=g.createImageData(256,192),px=new Uint32Array(im.data.buffer);
let hp=0,pv=0;
function frame(){emu.frame();if(sound&&ac&&ac.state==='running'){const b=ac.createBuffer(1,882,44100),d=b.getChannelData(0);for(let i=0;i<882;i++){const v=emu.buf[i];hp=.998*(hp+v-pv);pv=v;d[i]=hp*.8}const s=ac.createBufferSource();s.buffer=b;s.connect(ac.destination);if(when<ac.currentTime+.01)when=ac.currentTime+.06;if(when<ac.currentTime+.25){s.start(when);when+=.02}}}
let prev=0,acc=0;function loop(n){acc+=Math.min(100,n-prev);prev=n;let d=false;while(acc>=20){frame();acc-=20;d=true}if(d){emu.draw(px);g.putImageData(im,0,0)}requestAnimationFrame(loop)}
requestAnimationFrame(n=>{prev=n;loop(n)});
'''
j=p.index('const press=(id',i)
p=p[:i]+js+p[j:]
p=p.replace('},70)','},b.id==="l"||b.id==="r"?70:260)').replace("Enter:'0',","Enter:'0',KeyM:'M',")
p=p.replace('Conduz-se um carro vermelho ao pôr do sol, ultrapassam-se rivais e ganha-se tempo a cada fase','Quatro níveis (prado, deserto, neve e noite), cada um com uma meta para alcançar dentro do tempo')
for o,n in (('data-k="O"','data-k="@L"'),('data-k="P"','data-k="@R"'),('data-k="Q"','data-k="@U"'),('data-k="A"','data-k="@D"'),('data-k="0"','data-k="S"')):
    assert o in p; p=p.replace(o,n)
i=p.index('const KB={'); j=p.index('\n',i)
p=p[:i]+'''const KB={ArrowLeft:'@L',ArrowRight:'@R',ArrowUp:'@U',ArrowDown:'@D',Enter:'\\n',Space:' ',ShiftLeft:'^'};
for(const c of 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')KB['Key'+c]=c;for(let n=0;n<10;n++)KB['Digit'+n]=''+n;
/* no menu, tocar numa linha do ecra escolhe essa opcao */
const cv=document.getElementById('c');cv.addEventListener('pointerdown',e=>{const b=cv.getBoundingClientRect(),y=(e.clientY-b.top)/b.height*24,s=emu.mem(PLAY);let k='S';if(s===4){k=['1','2','3','4','5','6','0'][Math.floor((y-8.5)/2)];if(!k)return}else if(s===1)return;e.preventDefault();held.set('tap',k);setTimeout(()=>held.delete('tap'),200)});'''+p[j:]
p=p.replace("e.code==='Enter'&&e.target.id==='snd'","(e.code==='Enter'||e.code==='Space')&&e.target.id==='snd'")
sym=lambda n:int(re.search(r'^'+n+r': EQU 0x(\w+)',open('rota.sym').read(),re.M).group(1),16)&0xffff
p=p.replace("cont:true})","cont:true,ctl:()=>emu.mem(%d),keymap:()=>[0,1,2,3].map(i=>emu.mem(%d+i))})"%(sym('ctl'),sym('keymap'))).replace("let hp=0,pv=0;","const PLAY=%d;let hp=0,pv=0;"%sym('playing'),1)
p=p.replace('Rota 128','Prego a Fundo').replace('aria-label="Ecrã do jogo"','aria-label="Ecrã do jogo" style="touch-action:manipulation"')
i=p.index('<p>'); j=p.index('</p>',i); p=p[:i]+'<p>Toca numa opção do menu para a escolher, ou em Começar para jogar. No teclado: setas para conduzir, Enter para começar, M liga e desliga a música durante o jogo. Se o tempo acabar, é game over e voltas ao menu.'+p[j:]
open('../web/index.html','w').write(p)
