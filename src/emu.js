// Mini Spectrum 128K: Z80 + paginacao + AY + ecra (sem ROM)
function Spectrum128(Z80fn,banks,opt){
 opt=opt||{};const m=banks,rom=new Uint8Array(16384),map=[rom,m[5],m[2],m[0]];
 // teclas pelo indice meia-fila*5+bit; L R U D = acoes (seguem os controlos escolhidos no jogo), S = comecar
 let fc=0;const held=new Map(),KS='^ZXCVASDFGQWERT1234509876POIUY\nLKJH $MNB',ACT={L:0,R:1,U:2,D:3};
 const idx=k=>k==='S'?20:k.startsWith('@')?(opt.ctl&&opt.ctl()===2?[24,23,21,22]:opt.keymap?opt.keymap():[26,25,10,5])[ACT[k[1]]]:KS.indexOf(k);
 let t=0,reg=0,pg=0,cont=0;const ay=new Uint8Array(16),TF=70908,N=opt.samples||882;
 const buf=new Float32Array(N);let at=0,ph=[0,0,0],lv=[1,1,1],nz=1,nph=0,nb=1;
 const VOL=[0,.0137,.0205,.0291,.0423,.0618,.0847,.1369,.1691,.2647,.3527,.4499,.5704,.6873,.8482,1];
 const CS=opt.cont?a=>{const s=a>>14;if(s==1||(s==3&&(pg&1))){const x=t-14361;if(x>=0&&x<43776&&x%228<128)cont+=[6,5,4,3,2,1,0,0][x%8]*.8}}:null;
 function synth(to){const step=110840*2/(N*50.02);while(at<to&&at<N){let o=0;nph+=step/2;const np=Math.max(1,ay[6]&31);while(nph>=np){nph-=np;nz=(nz>>1)|(((nz^(nz>>3))&1)<<16);nb=nz&1}
  for(let c=0;c<3;c++){const p=Math.max(1,ay[c*2]|(ay[c*2+1]&15)<<8);ph[c]+=step;while(ph[c]>=p){ph[c]-=p;lv[c]^=1}const T=lv[c]|(ay[7]>>c&1),Z=nb|(ay[7]>>(c+3)&1);o+=(T&Z?1:0)*VOL[ay[8+c]&15]}
  buf[at++]=o/3}}
 const cpu=Z80fn({mem_read:CS?a=>{CS(a);return map[a>>14][a&16383]}:a=>map[a>>14][a&16383],
  mem_write:(a,v)=>{if(CS)CS(a);if(a>=16384)map[a>>14][a&16383]=v},
  io_read:p=>{if(!(p&1)){let r=255;for(const k of held.values()){const n=idx(k);if(n>=0&&!((p>>8)>>(n/5|0)&1))r&=~(1<<n%5)}return r}
   if(!(p&0x20)){let r=0;for(const k of held.values())r|={'@L':2,'@R':1,'@U':8,'@D':4}[k]||0;return r}return 255},
  io_write:(p,v)=>{if(!(p&0x8002)){pg=v&7;map[3]=m[pg]}else if((p&0xC002)===0xC000)reg=v&15;else if((p&0xC002)===0x8000){synth(Math.floor(t*N/TF));ay[reg]=v}}});
 const st=cpu.getState();st.pc=opt.pc;st.sp=0x6000;cpu.setState(st);
 const PAL=new Uint32Array(16).map((_,i)=>{const b=i&8?255:205;return(0xFF000000|((i&1?b:0)<<16)|((i&4?b:0)<<8)|(i&2?b:0))>>>0});
 return{held,ay,buf,cpu,mem:a=>map[a>>14][a&16383],
  frame(){fc++;at=0;cpu.interrupt(false,255);while(t<TF){if(opt.hook)opt.hook(cpu,t);cont=0;t+=cpu.run_instruction();if(CS)t+=Math.round(cont)}synth(N);t-=TF},
  draw(px){const s=m[5],fl=(fc>>4)&1;for(let y=0,o=0;y<192;y++){let a=(y&0xC0)<<5|(y&7)<<8|(y&0x38)<<2,q=0x1800+(y>>3)*32;for(let x=0;x<32;x++){const v=s[a++],w=s[q++],h=w&64?8:0,sw=fl&&w&128,i=PAL[(sw?w>>3:w)&7|h],p=PAL[(sw?w:w>>3)&7|h];for(let b=128;b;b>>=1)px[o++]=v&b?i:p}}}}}
if(typeof module!=='undefined')module.exports=Spectrum128;
