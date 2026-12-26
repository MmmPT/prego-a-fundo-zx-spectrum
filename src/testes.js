globalThis.window=globalThis;const fs=require('fs'),vm=require('vm'),S=require('./emu.js');
vm.runInThisContext(fs.readFileSync('../ext/Z80.js/Z80.js','utf8')+';globalThis.Z80=Z80');
const sym={};for(const l of fs.readFileSync('rota.sym','utf8').split('\n')){const q=l.match(/^(\S+): EQU 0x(\w+)/);if(q)sym[q[1]]=parseInt(q[2],16)&0xFFFF}
const [WAIT,MODE,SECS]=[+process.argv[2]||140,process.argv[3]||'test',+process.argv[4]||170];
const sna=fs.readFileSync('rota128.sna'),bk=[...Array(8)].map(()=>new Uint8Array(16384));
bk[5].set(sna.slice(27,27+16384));bk[2].set(sna.slice(27+16384,27+32768));bk[0].set(sna.slice(27+32768,27+49152));
let o=49183;for(const b of[1,3,4,6,7]){bk[b].set(sna.slice(o,o+16384));o+=16384}
let bad=0,log=0,prof={},PF=false,pp=0,pt=0;const NAMES=['frame','getkeys','logic','buildview','sprites','drawriv','blit','column','drawcells','drawpano','hud','isr','music'].map(n=>[n,sym[n]]).sort((a,b)=>a[1]-b[1]);
const e=S(Z80,bk,{pc:sym.start,cont:true,hook:MODE!='test'?null:(c,t)=>{const pc=c.getState().pc;if(PF){prof[pp]=(prof[pp]||0)+(t>pt?t-pt:0)}pp=pc;pt=t;if(pc==sym.hud)check()}});
const g=n=>e.mem(sym[n]),sg=n=>g(n)<<24>>24;
function check(){for(let i=0;i<384;i++){const r=i>>5,b=r>>2,id=e.mem(0x8000+i),sy=10+r,a=(sy&24)<<8|(sy&7)<<5|(i&31),B=b==0?bk[0]:b==1?bk[4]:bk[2],P=(e.mem(sym.tpage+b)&63)<<8,Q=(e.mem(sym.apt+b)&63)<<8;let x=e.mem(0x8200+i)!=id||bk[5][0x1800+sy*32+(i&31)]!=B[Q|id];for(let k=0;k<8;k++)if(bk[5][a+k*256]!=B[P+k*256|id])x=true;if(x){bad++;if(log++<6)console.error('ERRO',r,i&31,'id',id)}}}
const px=new Uint32Array(49152);let nf=0,ntk=0,lk=-1;const pcm=[],hist={};
const shot=n=>{e.draw(px);const b=Buffer.alloc(147456);for(let i=0;i<49152;i++){b[i*3]=px[i];b[i*3+1]=px[i]>>8;b[i*3+2]=px[i]>>16}if(n)fs.writeFileSync(n,Buffer.concat([Buffer.from('P6 256 192 255\n'),b]));return b};
function frame(){e.frame();nf++;if(MODE=='rec'){pcm.push(e.buf.slice());const b=shot();let w=0;while(w<b.length)try{w+=fs.writeSync(1,b,w)}catch(x){if(x.code!='EAGAIN')throw x}}if(g('tick')!=lk){lk=g('tick');ntk++;const l=g('lastf');hist[l]=(hist[l]||0)+1}}

const until=(f,m=3000)=>{let i=0;while(!f()&&i++<m)frame();return i},run=n=>{for(let i=0;i<n;i++)frame()};
const key=(k,n=6)=>{e.held.set(1,k);run(n);e.held.clear();run(8)};
const poke=(n,v,o=0)=>{const a=sym[n]+o;bk[a>=0x8000?2:5][a&16383]=v};const ok=(t,c)=>console.log(c?'ok  ':'FALHA',t);
const posx=()=>e.mem(sym.px+1)<<24>>24,spd=()=>g('spd')|e.mem(sym.spd+1)<<8;
until(()=>g('playing')==4);run(60);shot('m1.ppm');
key('2');ok('Kempston',g('ctl')==1);shot('m2.ppm');key('3');ok('Sinclair',g('ctl')==2);key('1');ok('teclado',g('ctl')==0);
ok('som inicial: musica',g('msel')==1&&g('mcur')==0);key('5');shot('m3.ppm');ok('so motor',g('msel')==0);run(20);ok('motor escolhido: menu em silencio',!e.ay[8]&&!e.ay[9]&&!e.ay[10]);
key('4');run(10);shot('m4.ppm');key('Z');key('Z');key('X');shot('m5.ppm');key('0');key('K');key(' ');run(60);
ok('redefinir Z X K ESPACO',[0,1,2,3].map(i=>e.mem(sym.keymap+i)).join()=='1,2,32,35'&&g('playing')==4);
const start=()=>{e.held.set(1,'0');until(()=>g('playing')==3);run(8);e.held.clear();until(()=>g('playing')==1)};
const som=()=>{e.held.set(1,'@U');run(40);const v=[e.ay[8],e.ay[9],e.ay[10]],p=e.ay[4]|e.ay[5]<<8;run(40);const p2=e.ay[4]|e.ay[5]<<8;e.held.clear();return[v,p,p2]};const drive=(L,U,D,R,t)=>{e.held.set(1,U);run(60);const s=spd();e.held.set(2,L);run(25);const x=posx();e.held.set(2,R);run(50);const y=posx();e.held.clear();e.held.set(1,D);run(20);ok(t+' acelera '+s+' esq '+x+' dir '+y+' trava '+spd(),s>150&&x<-5&&y>x+5&&spd()<s+200);e.held.clear()};
start();run(40);{e.held.set(1,'K');run(60);const p=e.ay[4]|e.ay[5]<<8,q=spd();ok('so motor na corrida: A e B calados, periodo '+p+' a '+q,!e.ay[8]&&!e.ay[9]&&e.ay[10]>=8&&Math.abs(p-(1800-2*q))<60);e.held.clear();poke('sfx',18);run(3);ok('choque com ruido',!(e.ay[7]&32)&&e.ay[10]==14);run(60)}drive('Z','K',' ','X','teclas novas');
poke('score',0x88);poke('score',0x13,1);poke('tleft',1);until(()=>g('playing')==2);run(120);shot('m6.ppm');e.held.set(1,' ');until(()=>g('playing')==4);e.held.clear();run(60);
ok('recorde '+(g('record')|e.mem(sym.record+1)<<8),(g('record')|e.mem(sym.record+1)<<8)>=5000);shot('m7.ppm');
key('5');for(let s=1;s<=4;s++){start();poke('level',s-1);run(30);ok('musica do nivel '+s,g('mcur')==s);e.held.set(1,'@U');e.held.set(1,'K');let ma=0,mb=0,mot=0,acordes=0;for(let i=0;i<900;i++){poke('px',0,1);poke('sfx',0);poke('tleft',50);frame();ma+=e.ay[8]>0;mb+=e.ay[9]>0;const p=e.ay[4]|e.ay[5]<<8;mot+=(e.ay[10]==8||e.ay[10]==9)&&Math.abs(p-(1800-2*spd()))<=40&&!!(e.ay[7]&32)}ok('musica '+s+' + motor: melodia '+ma+' baixo '+mb+' motor '+mot+' ',ma>60&&mb>60&&mot>885);poke('sfx',18);run(3);ok('choque por cima',!(e.ay[7]&32)&&e.ay[10]==14);e.held.clear();poke('tleft',1);until(()=>g('playing')==2);run(100);e.held.set(1,' ');until(()=>g('playing')==4);e.held.clear();run(40);ok('de volta ao menu',g('mcur')==0)}
key('2');start();run(60);drive('@L','@U','@D','@R','Kempston');poke('tleft',1);until(()=>g('playing')==2);run(100);e.held.set(1,'@D');until(()=>g('playing')==4);e.held.clear();run(40);
key('3');start();drive('6','9','8','7','Sinclair');
poke('tleft',50);poke('dleft',2);poke('dleft',0,1);until(()=>g('playing')==3,1500);until(()=>g('playing')==1);{const A=(r,c)=>bk[5][0x1800+r*32+c];let mau=0,visto=0;e.held.set(1,'9');for(let i=0;i<2600&&g('playing')==1;i++){poke('tleft',50);poke('px',0,1);frame();const w=g('warn')<<24>>24;if(e.cpu.getState&&i%7==0){const L=A(0,10)&128,R=A(0,20)&128;if(Math.abs(w)==4)visto++;if((L&&w!=-4)||(R&&w!=4))mau++}}ok('setas: piscam so do lado certo (visto '+visto+', mau '+mau+')',mau<=2)}{e.held.clear();poke('tleft',1);until(()=>g('playing')==2);e.held.set(1,'9');run(150);ok('acelerador preso nao sai sozinho',g('playing')==2);shot('go.ppm');e.held.clear();run(60);e.held.set(1,'9');until(()=>g('playing')==4,600);ok('game over volta ao menu, nivel '+g('level'),g('playing')==4&&g('level')==0);e.held.clear();run(40);shot('m9.ppm');start();until(()=>g('playing')==1,1500);ok('recomeca na fase '+g('stage'),g('stage')==1&&g('level')==0);run(100);poke('level',3);poke('dleft',2);poke('dleft',0,1);e.held.set(1,'9');until(()=>g('won')==1);e.held.clear();run(1200);shot('fim2.ppm');ok('fim a espera',g('playing')==6);key('L',12);ok('qualquer tecla volta ao menu',until(()=>g('playing')==4)<200)}console.log('erradas',bad);