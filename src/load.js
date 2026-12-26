globalThis.window=globalThis;const fs=require('fs'),vm=require('vm');
vm.runInThisContext(fs.readFileSync('../ext/Z80.js/Z80.js','utf8')+';globalThis.Z80=Z80');
const REC=process.argv[2]=='rec',MAX=+process.argv[3]||1e9,SPEED=+process.argv[4]||1,JIT=+process.argv[5]||0;
const sym={};for(const l of fs.readFileSync('carrega.sym','utf8').split('\n')){const q=l.match(/^(\S+): EQU 0x(\w+)/);if(q)sym[q[1]]=parseInt(q[2],16)&0xffff}
const bk=[...Array(8)].map(()=>new Uint8Array(16384)),rom=new Uint8Array(16384);
const tap=fs.readFileSync('../jogo/prego-a-fundo-animado.tap');let blocks=[],p=0;while(p<tap.length){const n=tap[p]|tap[p+1]<<8;blocks.push(tap.slice(p+2,p+2+n));p+=2+n}
bk[5].set(blocks[3].slice(1,6913));const code=blocks[5];bk[2].set(code.slice(1,-1),0);
const dat=blocks.slice(6);
// gerador de impulsos
let T=0,edge=0,lvl=0,gen=(function*(){for(const b of dat){for(let i=0;i<3223;i++)yield 2168;yield 667;yield 735;for(const v of b)for(let k=128;k;k>>=1){const w=v&k?1710:855;yield w;yield w}yield 3546900}while(1)yield 3546900})();
let next=gen.next().value;const sc=()=>SPEED*(1+(Math.random()-.5)*2*JIT);let nx=next*sc();
const ear=t=>{while(t>=nx){lvl^=1;nx+=gen.next().value*sc()}return lvl?0x40:0};
let pg=0,map=[rom,bk[5],bk[2],bk[0]],cont=0,border=7,bt=[];const f0=()=>T%70908;
const CS=a=>{const s=a>>14;if(s==1||(s==3&&(pg&1))){const x=f0()-14361;if(x>=0&&x<43776&&x%228<128)cont+=[6,5,4,3,2,1,0,0][x%8]*.8}};
const c=Z80({mem_read:a=>{CS(a);return map[a>>14][a&16383]},mem_write:(a,v)=>{CS(a);if(a>=16384)map[a>>14][a&16383]=v},io_read:q=>q&1?255:(0xBF|ear(T)),io_write:(q,v)=>{if(!(q&1)){if((v&7)!=border){bt.push([f0(),border]);border=v&7}}if(!(q&0x8002)){pg=v&7;map[3]=bk[pg]}}});
const s=c.getState();s.pc=0x8000;s.sp=0x5FF0;c.setState(s);
let fr=0,W={},wt=0,sp0=0,last=0;const work=sym.work,GAME=sym.GAME;
const PAL=i=>{const b=i&8?255:205;return[(i&2)?b:0,(i&4)?b:0,(i&1)?b:0]};
function out(){const w=320,h=240,o=Buffer.alloc(w*h*3);let bi=0;const m=bk[5],fl=(fr>>4)&1;for(let y=0;y<h;y++){for(let x=0;x<w;x+=16){const t=(y+40)*228+(x>>1)+(x>=288?0:0);while(bi<bt.length&&bt[bi][0]<=t)bi++;const q=PAL(bi<bt.length?bt[bi][1]:border);for(let k=0;k<16;k++)o.set(q,(y*w+x+k)*3)}
 if(y>=24&&y<216){const Y=y-24;let a=(Y&0xC0)<<5|(Y&7)<<8|(Y&0x38)<<2,z=0x1800+(Y>>3)*32;for(let x=0;x<256;x++){const A=m[z+(x>>3)],on=m[a+(x>>3)]>>(7-(x&7))&1;o.set(PAL((on?A&7:A>>3&7)|(A&64?8:0)),(y*w+32+x)*3)}}}
 let k=0;while(k<o.length)try{k+=fs.writeSync(1,o,k)}catch(e){if(e.code!='EAGAIN')throw e}}
const t00=Date.now(),RG=JSON.parse(process.env.RG||'[]'),au=[],lev=new Uint8Array(3528);let li=0;let pc=0x8000;
while(fr<MAX){pc=c.getState().pc;if(pc==GAME)break;if(pc==work&&!wt){wt=T;sp0=c.getState().sp}else if(wt&&c.getState().sp==sp0+2){const d=T-wt+17;const b=Math.round(d/10)*10;W[b]=(W[b]||0)+1;wt=0}
 cont=0;const d=c.run_instruction()+0;T+=d+Math.round(cont);{ear(T);const e=Math.min(3528,Math.floor(f0()/70908*3528));if(e<li)li=0;while(li<e)lev[li++]=lvl}const f=Math.floor(T/70908);if(f!=last){last=f;fr++;if(REC){const on=RG.some(r=>fr>=r[0]&&fr<r[1]);if(on){out();const o=Buffer.alloc(1764);for(let i=0;i<882;i++){let v=0;for(let k=0;k<4;k++)v+=lev[(i*4+k)]||0;o.writeInt16LE((v/4-.5)*9000|0,i*2)}au.push(o)}}bt=[];li=0}if(pc==sym.fail){console.error('ERRO DE LEITURA aos',(T/3546900).toFixed(1),'s');break}}
if(REC)fs.writeFileSync('la.raw',Buffer.concat(au));console.error('fim: pc',pc.toString(16),pc==GAME?'JOGO':'',' tempo',(T/3546900).toFixed(1),'s; texto',[0,1,2].map(i=>map[(sym.dig>>14)][(sym.dig+i)&16383]/8).join(''),'work T:',JSON.stringify(W));
if(pc==GAME){const R=f=>fs.readFileSync(f),eq=(f,b,o)=>{const d=R(f);for(let i=0;i<d.length;i++)if(b[o+i]!=d[i])return false;return true};const all=new Uint8Array(32768);all.set(bk[5]);all.set(bk[2],16384);console.error('memoria igual:',eq('bank0.bin',bk[0],0x3600),eq('bank4.bin',bk[4],0x3600),eq('bank1.bin',bk[1],0),eq('bank3.bin',bk[3],0),eq('bank6.bin',bk[6],0),eq('bank7m.bin',bk[7],0),eq('mainA.bin',all,0x2000),eq('mainB.bin',all,0x5600));if(REC)fs.writeFileSync('/dev/null','')}
