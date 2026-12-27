globalThis.window=globalThis;const fs=require('fs'),vm=require('vm'),S=require('./emu.js');
vm.runInThisContext(fs.readFileSync('../ext/Z80.js/Z80.js','utf8')+';globalThis.Z80=Z80');
const sym={};for(const l of fs.readFileSync('rota.sym','utf8').split('\n')){const q=l.match(/^(\S+): EQU 0x(\w+)/);if(q)sym[q[1]]=parseInt(q[2],16)&0xFFFF}
const [WAIT,MODE,SECS]=[+process.argv[2]||140,process.argv[3]||'test',+process.argv[4]||170];
const sna=fs.readFileSync('rota128.sna'),bk=[...Array(8)].map(()=>new Uint8Array(16384));
bk[5].set(sna.slice(27,27+16384));bk[2].set(sna.slice(27+16384,27+32768));bk[0].set(sna.slice(27+32768,27+49152));
let o=49183;for(const b of[1,3,4,6,7]){bk[b].set(sna.slice(o,o+16384));o+=16384}
let bad=0,log=0,prof={},PF=false,pp=0,pt=0;const NAMES=['frame','getkeys','logic','buildview','sprites','drawriv','blit','column','drawcells','drawpano','hud','isr','music'].map(n=>[n,sym[n]]).sort((a,b)=>a[1]-b[1]);
const e=S(Z80,bk,{pc:sym.start,cont:true,hook:MODE!='test'?null:(c,t)=>{const pc=c.getState().pc;if(PF){prof[pp]=(prof[pp]||0)+(t>pt?t-pt:0)}pp=pc;pt=t;if(pc==sym.hud){check();if(globalThis.PEND){shot(globalThis.PEND);globalThis.PEND=null}}}});
const g=n=>e.mem(sym[n]),sg=n=>g(n)<<24>>24;
function check(){for(let i=0;i<384;i++){const r=i>>5,b=r>>2,id=e.mem(0x8000+i),sy=10+r,a=(sy&24)<<8|(sy&7)<<5|(i&31),B=b==0?bk[0]:b==1?bk[4]:bk[2],P=(e.mem(sym.tpage+b)&63)<<8,Q=(e.mem(sym.apt+b)&63)<<8;let x=e.mem(0x8200+i)!=id||bk[5][0x1800+sy*32+(i&31)]!=B[Q|id];for(let k=0;k<8;k++)if(bk[5][a+k*256]!=B[P+k*256|id])x=true;if(x){bad++;if(log++<6)console.error('ERRO',r,i&31,'id',id)}}}
const px=new Uint32Array(49152);let nf=0,ntk=0,lk=-1;const pcm=[],hist={};
const shot=n=>{e.draw(px);const b=Buffer.alloc(147456);for(let i=0;i<49152;i++){b[i*3]=px[i];b[i*3+1]=px[i]>>8;b[i*3+2]=px[i]>>16}if(n)fs.writeFileSync(n,Buffer.concat([Buffer.from('P6 256 192 255\n'),b]));return b};
const LOG=[];let mc=-1,mp=-1;function frame(){e.frame();nf++;if(process.env.PISTA&&(g('mcur')!=mc||g('playing')!=mp)){mc=g('mcur');mp=g('playing');console.error('  imagem',nf,'estado',mp,'nivel',g('level')+1,'musica',mc)}if(process.env.LOG){const S8=x=>x<<24>>24;let mz=99;for(let q=0;q<3;q++)mz=Math.min(mz,e.mem(sym.riv+q*5+1));LOG.push([g('playing'),g('level'),S8(g('curve')),g('pitch'),g('sfx'),mz,g('dleft')|e.mem(sym.dleft+1)<<8,S8(g('warn')),S8(e.mem(sym.px+1)),g('keys'),g('flt')])}if(MODE=='rec'){pcm.push(e.buf.slice());const b=shot();let w=0;while(w<b.length)try{w+=fs.writeSync(1,b,w)}catch(x){if(x.code!='EAGAIN')throw x}}if(g('tick')!=lk){lk=g('tick');ntk++;const l=g('lastf');hist[l]=(hist[l]||0)+1}}
const LV=(process.argv[4]||'0,1,2,3').split(',').map(Number),SEEDW=WAIT;
const tap=(k,n=12)=>{e.held.set(1,k);for(let i=0;i<n;i++)frame();e.held.clear()};
const until=(f,m=1500)=>{let i=0;while(!f()&&i++<m)frame();return i};
let ns=0;const Sh=n=>{if(MODE=='test')shot(n)};
if(process.env.MOTOR)for(let i=0;i<30;i++){frame();const a=sym.mute;bk[a>=0x8000?2:5][a&16383]=1}if(process.env.MSEL){const q=sym.msel;bk[q>=0x8000?2:5][q&16383]=+process.env.MSEL}if(process.env.DIF)bk[5][sym.dif&16383]=+process.env.DIF;for(let i=0;i<WAIT;i++)frame();Sh('title.ppm');const marks=[['title',nf]];
until(()=>g('playing')==4);for(let i=0;i<60;i++)frame();Sh('menu.ppm');if(MODE=='test'){until(()=>g('playing')==0,1400);for(let i=0;i<200;i++)frame();Sh('title.ppm');fs.writeFileSync('title.scr',bk[5].slice(0,6912));e.held.set(1,'P');until(()=>g('playing')==4);e.held.clear();for(let i=0;i<30;i++)frame()}e.held.set(1,'0');until(()=>g('playing')==3);for(let i=0;i<8;i++)frame();e.held.clear();
let all=true;
for(let L=0;L<4;L++){
 const a=nf;for(let i=0;i<130;i++)frame();Sh(`card${L}.ppm`);const ld=0;marks.push(['card'+(L+1),a]);until(()=>g('playing')==5);for(let q=0;q<3;q++){for(let i=0;i<(q==2?30:q?50:15);i++)if(g('playing')!=1)frame();Sh(`luz${L}${q}.ppm`);if(q==1)for(let i=0;i<38;i++)frame()}until(()=>g('playing')==1);if(process.env.LIVRE){const a=sym.tleft;bk[a>=0x8000?2:5][a&16383]=99}const T0=nf;ntk=0;let crash=0,off=0,ps=0,dir=0,sh=0;marks.push(['go'+(L+1),nf]);const px1=()=>e.mem(sym.px+1)<<24>>24;
 let i=0;for(;i<50*99;i++){e.held.clear();const X1=px1(),cu=sg('curve'),ct=sg('ctarget'),wn=sg('warn');const sp=g('spd')|e.mem(sym.spd+1)<<8,big=Math.max(Math.abs(cu),Math.abs(ct));const lim=big>=4?[590,470,440,415][L]:big==3?[720,670,590,530][L]:999;e.held.set(1,sp>lim?'A':'Q');const NAIVE=process.argv[5]=='naive';if(NAIVE)e.held.set(1,'Q');
  const snap=[X1,cu,0,1,2].map((v,q)=>q<2?v:[e.mem(sym.riv+(q-2)*5+1),e.mem(sym.riv+(q-2)*5+4)<<24>>24]);(globalThis.HIS=globalThis.HIS||[]).push(snap);const DL=+process.env.DELAY||0,SN=HIS[Math.max(0,HIS.length-1-DL)];const cost=l0=>{let s=Math.abs(l0-X1)*.25;for(let r=0;r<3;r++){const [z,l]=SN[r+2];if(z<34&&Math.abs(l-l0)<46)s+=(40-z)*6}return s};
  let m=1e9,T=0;for(const l of[-62,-30,0,30,62]){const v=cost(l);if(v<m){m=v;T=l}}
  const d=Math.max(-68,Math.min(68,T+cu*(2+L*1.5)))-X1;if(dir==0&&Math.abs(d)>9)dir=Math.sign(d);if(dir&&Math.sign(d)!=dir)dir=0;if(process.env.PISA){e.held.clear();e.held.set(1,'Q');e.held.set(2,(L&1?-X1:X1)<78==!(L&1)?'P':'O')}else{if(dir>0)e.held.set(2,'P');if(dir<0)e.held.set(2,'O');}
  frame();if(MODE=='test'&&g('playing')==1){const D=g('dleft')|e.mem(sym.dleft+1)<<8,Q=[100,70,46,30,20,12,6];for(const q of Q)if(D<=q&&D>q-6&&!globalThis['D'+L+q]){globalThis['D'+L+q]=1;globalThis.PEND=`d${L}_${q}.ppm`}}if(MODE=='test'&&g('warn')&&!globalThis['W'+L+g('warn')]){globalThis['W'+L+g('warn')]=1;for(let q=0;q<4;q++)frame();Sh(`w${L}${g('warn')}.ppm`)}if(Math.abs(px1())>=84)off++;const s=g('sfx');if(s>ps)crash++;ps=s;if(i%420==200&&sh<3)Sh(`g${L}${sh++}.ppm`);if(g('playing')!=1)break}
 e.held.clear();const w=g('won');console.error('nivel',L+1,w?'META':'perdeu','em',(i/50).toFixed(1),'s; sobra',g('tleft'),'choques',crash,'fora(s)',(off/50).toFixed(1),'fps',(ntk*50/(nf-T0)).toFixed(1),'pontos',g('score')|e.mem(sym.score+1)<<8,'carros',g('nch'),'falta',g('dleft')|e.mem(sym.dleft+1)<<8);marks.push(['end'+(L+1),nf]);
 for(let i=0;i<45;i++)frame();Sh(`end${L}.ppm`);if(!w){all=false;tap('0',30);break;L--;continue}
 if(L<3)until(()=>g('playing')==3,2500);else{for(let i=0;i<+(process.env.FIMF||400);i++)frame();Sh("fim.ppm")}}
console.error(WAIT,all?'TODOS':'falhou','erradas',bad,JSON.stringify(marks));
if(MODE=='rec'){fs.writeFileSync('marks.json',JSON.stringify(marks));const a=Buffer.alloc(nf*1764);let k=0,hp=0,pv=0,lp=0;for(const f of pcm)for(const v of f){hp=.998*(hp+v-pv);pv=v;lp+=(hp-lp)*.7;a.writeInt16LE(Math.max(-1,Math.min(1,lp*.9))*32767|0,k);k+=2}fs.writeFileSync('a.raw',a)}

if(process.env.LOG)fs.writeFileSync(process.env.LOG,JSON.stringify({marks,LOG}));

if(process.env.PILHA){const A=fs.readFileSync('musicas2.bin'),B=fs.readFileSync('musicas3.bin');let d=0;for(let i=0;i<A.length;i++)d+=e.mem(0x5B00+i)!=A[i];for(let i=0;i<B.length;i++)d+=e.mem(0xBF02+i)!=B[i];let k=0x5F99;while(k<0x6000&&e.mem(k)==0)k++;console.error('musicas alteradas:',d,'bytes; pilha mais funda em',k.toString(16))}
