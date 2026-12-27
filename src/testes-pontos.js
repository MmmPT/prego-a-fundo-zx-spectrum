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
const sc=()=>g('score')|e.mem(sym.score+1)<<8, start=()=>{e.held.set(1,'0');until(()=>g('playing')==3);run(8);e.held.clear();until(()=>g('playing')==1)};
const set=v=>{poke('score',v&255);poke('score',v>>8,1)}, livre=()=>{poke('tleft',50);poke('px',0,1);for(let r=0;r<3;r++){poke('riv',45,r*5+1)}};
// 1. silencio: nenhuma voz de musica entre o inicio do cartao e a luz verde, a nao ser os bips
{e.held.set(1,'0');until(()=>g('playing')==3);let som3=0,n3=0;while(g('playing')==3){frame();n3++;if(n3>3)som3+=(e.ay[8]|e.ay[9]|e.ay[10])>0;if(n3==8)e.held.clear()}
 ok('cartao em silencio ('+n3+' imagens)',som3==0);let v=[];while(g('playing')==5){frame();v.push(e.ay[8]?1:0)}ok('luzes: '+(v.join('').match(/1+/g)||[]).length+' bips seguidos de silencio',(v.join('').match(/1+/g)||[]).length>=2);
 let q=0;while(g('jptr')|e.mem(sym.jptr+1)<<8&&e.mem(sym.jptr+1)&&q++<100)frame();ok('musica arranca '+q+' imagens depois do verde',q<60);
 const ref=JSON.parse(fs.readFileSync('/tmp/ref.json'))[1];let L=[];for(let i=0;i<300;i++){L.push([e.ay[8],e.ay[9]]);frame()}let best=1e9,bo=0;for(let o=0;o<8;o++){let d=0;for(let i=0;i<280;i++)d+=(L[i+o][0]!=ref[i][0][1])+(L[i+o][1]!=ref[i][1][1]);if(d<best){best=d;bo=o}}ok('e do principio (diferencas '+best+')',best==0)}
// 2. ritmo por segundo
const ritmo=(k,n,esp,sp)=>{set(1000);if(k)e.held.set(1,k);else e.held.clear();run(3);const a=sc();for(let i=0;i<n;i++){livre();if(sp){poke('spd',sp&255);poke('spd',sp>>8,1)}frame()}const r=(sc()-a)*50/n;e.held.clear();ok((k||'sem teclas')+': '+r+' pontos/s (esperado '+esp+')',Math.abs(r-esp)<1)};
ritmo('',200,10,300);ritmo('Q',200,25,300);ritmo('A',200,5,300);poke('spd',0);poke('spd',0,1);{set(500);let i=0;for(;i<100;i++){livre();poke('spd',0);poke('spd',0,1);frame()}ok('parado: '+(sc()-500),sc()-500<=1)}
// 3. choques a serio: poe um rival em frente
const bate=cor=>{poke('sfx',0);poke('riv',45,6);poke('riv',45,11);poke('riv',(g('riv')&0,(e.mem(sym.riv+2)&0xF8)|cor),2);poke('riv',0,4);poke('rtgt',0,0);poke('px',0,1);poke('riv',5,1);poke('spd',0x90);poke('spd',1,1);const a=sc(),n=g('nch');let i=0;while(g('nch')==n&&i++<40){poke('riv',6,1);poke('riv',0x80,0);poke('riv',(e.mem(sym.riv+2)&0xF8)|cor,2);poke('riv',0,4);poke('rtgt',0,0);poke('px',0,1);poke('sfx',0);frame()}const d=sc()-a;run(1);poke('riv',45,1);run(20);return d};
poke('nch',0);for(const[c,n,x]of[[6,'amarelo',-50],[7,'branco',-25],[5,'azul, 3.o choque',-125],[6,'amarelo, 4.o',-50]]){set(1000);const d=bate(c);ok(n+': '+d+' (esperado '+x+')',d>=x&&d<=x+3)}
set(10);bate(6);ok('nunca desce abaixo de zero: '+sc(),sc()<100);
// 4. fim de nivel
let sc0=0;const bonusVisto=()=>{const s=sc(),r=s!=sc0&&s-sc0>=100&&sc0>0;sc0=s;return r};const acaba=(lv,nch,perf,t)=>{until(()=>g('playing')==1);poke('level',lv);poke('nch',nch);poke('perf',perf);set(1000);poke('tleft',t);poke('dleft',2);poke('dleft',0,1);poke('spd',0);poke('spd',2,1);until(()=>g('playing')==2,200);const t2=g('tleft'),a=sc();let mus=0,k=0;until(()=>{if(++k>150)mus+=(e.ay[8]|e.ay[9])>0;if(!globalThis['z'+lv+nch]&&g('tleft')==0&&k>60&&bonusVisto()){globalThis['z'+lv+nch]=1;run(6);shot('b'+lv+nch+'.ppm')}return g('playing')!=2},2500);return[sc()-a-20*t2,t2,mus]};
let R;R=acaba(0,1,0,7);ok('nivel com choques: so 20 x '+R[1]+' s, extra '+R[0],R[0]==0);ok('depois da fanfarra, silencio',R[2]==0);
R=acaba(1,0,0,7);ok('nivel limpo: extra '+R[0],R[0]==100);
R=acaba(3,0,3,5);ok('4 niveis limpos: extra '+R[0],R[0]==600);run(100);ok('ecra final com a sua musica',g('playing')==6&&g('mcur')==5&&e.ay[8]>0);
