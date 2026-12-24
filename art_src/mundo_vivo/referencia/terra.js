// pinta o chão (webp com furos no líquido) e os quadros do líquido
const fs=require('fs'),cp=require('child_process'),M=require('./mapa.js');const{W,H,G,hsh,ns,dl,paths,plaza,biome,liq,el}=M;const w=W/G,h=Math.ceil(H/G);
const hx=s=>s.split(' ').map(c=>[0,2,4].map(i=>parseInt(c.slice(i,i+2),16)));
const PAL={grama:hx('3a6b35 47803b 579544 6aa94c 82bd58'),neve:hx('a9c3dc c3d8ea d8e7f3 e8f2fa ffffff'),lava:hx('2a1f28 382830 473138 583c40 6b4a48'),treva:hx('2b2a3a 373448 443f57 524a66 645a78'),pantano:hx('2f4430 3a5236 47603a 566f40 6b8148'),encanto:hx('2f6a5c 3a8069 4a9674 63ad80 86c792'),ruina:hx('4d6b3c 5f7d45 748f50 8a9c5e a3aa74'),areia:hx('c09a5c d2ad6c e0c07e ecd092 f7e2ae')};
const ROAD={grama:hx('7d5c3c 94704a a9845a bd996c'),neve:hx('8f98ab a3adbf b7c2d1 cbd6e2'),lava:hx('4a3436 5b4242 6d504c 7f6058'),treva:hx('4a4256 5a5066 6b5f75 7c7084')};
const COB=hx('55565f 6b6c74 82838a 9a9ba0'),EAR=hx('3b2a22 54392a 6d4b33');
const LQ=new Uint8Array(w*h),LD=new Float32Array(w*h);const K=['agua','lava','pantano'];
for(let j=0;j<h;j++)for(let i=0;i<w;i++){const[k,d]=liq(i*G,j*G);LQ[j*w+i]=k?K.indexOf(k)+1:0;LD[j*w+i]=d}
const o=Buffer.alloc(w*h*4),pick=(P,v)=>P[Math.max(0,Math.min(P.length-1,Math.floor(v*P.length)))];
for(let j=0;j<h;j++)for(let i=0;i<w;i++){const q=j*w+i,x=i*G,y=j*G,r=hsh(i,j,1);if(LQ[q]){let b=0;for(let k=1;k<=6;k++)if(j-k>=0&&!LQ[q-k*w]){b=k;break}const lim=LQ[q]==1?6:4;if(!b||b>lim)continue;let c=EAR[b<3?2:b<5?1:0];if(LQ[q]==2)c=[40,24,28];if(hsh(i>>1,j,5)>.8)c=c.map(v=>v*1.18);o.set([...c.map(v=>Math.min(255,v)),255],q*4);continue}
 const b=biome(x,y);let v=.5+(ns(x/260,y/150,11)-.5)*1.0+(ns(x/48,y/26,12)-.5)*.62+(r-.5)*.17;let c=pick(PAL[b],v);
 // tufos e detalhes
 const ti=i>>2,tj=j>>2,tr=hsh(ti,tj,13);if(tr>.86){const a=i&3,bb=j&3;const on=(bb==1&&(a==0||a==2))||(bb==2&&a==1);if(on)c=pick(PAL[b],v+(tr>.93?.3:-.3));if(b=='grama'&&tr>.985&&a==1&&bb==1)c=hx('ffe27a f48fb1 ffffff b99cff')[Math.floor(hsh(ti,tj,14)*4)];if(b=='lava'&&tr>.97&&on)c=[232,96,32]}
 if(b=='lava'){const cr=Math.abs(ns(x/90,y/50,15)-.5);if(cr<.012)c=[255,140,50];else if(cr<.026)c=[170,56,28]}
 // caminhos
 let rd=1e9;for(const p of paths){const d=dl(p,x,y)*(p===paths[0]?1:1.35);if(d<rd)rd=d}const wob=(ns(x/36,y/24,16)-.5)*22+(r-.5)*5;const e=46-rd+wob;if(e>0){const R=ROAD[b]||ROAD.grama;c=pick(R,(e<6?.12:.55)+(ns(x/40,y/16,17)-.5)*.7+(r-.5)*.2);if(hsh(i>>1,j>>1,18)>.965)c=R[3].map(v=>Math.min(255,v+14));}
 else if(e>-5&&r>.4)c=c.map(v=>v*.82);
 const pe=el(plaza,x,y)*140+wob*.5,cf=el([930,1050,190,80],x,y)*80+wob*.5;if(pe>0||cf>0){const u=(x+2*y)/42,s=(x-2*y)/30+(Math.floor(u)&1)*.5,fu=u-Math.floor(u),fs2=s-Math.floor(s),t=hsh(Math.floor(u),Math.floor(s),19);c=fu<.12||fs2<.12?COB[0]:pick(COB.slice(1),.2+t*.75+(fu>.8?.2:0));if(t>.9&&r>.6)c=[96,130,70]}
 const d=LD[q];if(d>-22&&b!='lava'&&e<=0){if(d>-9)c=b=='neve'?[190,214,232]:b=='pantano'?[52,60,38]:pick(PAL.areia,.3+r*.4);else if(hsh(i,j,20)>.5)c=c.map(v=>v*.88)}else if(d>-16&&b=='lava')c=r>.5?[96,44,34]:[70,36,34];
 o.set([...c.map(v=>v|0),255],q*4)}
const enc=(raw,W,H,out,q)=>cp.execFileSync('ffmpeg',['-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',W+'x'+H,'-i','-','-c:v','libwebp','-lossless','1','-compression_level','4',out],{input:raw});
fs.mkdirSync('web',{recursive:true});enc(o,w,h,'web/chao.webp');fs.writeFileSync('chao.raw',o);
const WP=[hx('1d4f7a 256493 2f7bab 3d93c0 58aed2'),hx('8f1d14 c2381a e8601f ff9132 ffd05a'),hx('2a4a2c 355d30 437336 56893c 7aa84a')],HI=[[214,242,250],[255,244,170],[176,214,96]];
const reg=[[2,1],[3,2],[1,3]];const R={agua:[1800,0,3240,3200],lava:[4480,150,5400,920],pantano:[4180,2430,5400,3120]},N=12,RG={};
for(const k in R){const[a,b,c,d]=R[k].map(v=>Math.floor(v/G)),rw=c-a,rh=d-b,cols=k=='agua'?6:4,rows=N/cols,S=Buffer.alloc(rw*cols*rh*rows*4),t=K.indexOf(k);for(let f=0;f<N;f++){const ox=(f%cols)*rw,oy=(f/cols|0)*rh;for(let j=0;j<rh;j++)for(let i=0;i<rw;i++){const X=a+i,Y=b+j,q=Y*w+X;if(LQ[q]!=t+1||o[q*4+3])continue;const D=LD[q],sp=t?1:2;let v=(t?.35:.62)-Math.min(1,D/90)*(t?-.5:.55)+(ns(X/22,Y/10,30)-.5)*.35;let c=pick(WP[t],v);const u=ns(X/(t?9:15),Y/5,31)*3+ns(X/40,Y/30,32)*2-Y*(t?0:.045)*0-f/N*1;const fr=u*1-Math.floor(u);if(fr<(t?.09:.07))c=WP[t][Math.min(4,WP[t].indexOf(c)+(t?1:1))];if(fr<.026&&hsh(X>>1,Y,33)>.35)c=HI[t];
 const edge=D+2.2*Math.sin(6.283*(f/N+ns(X/14,Y/14,34)*2));if(edge<(t==0?7:5))c=t==0?HI[0]:t==1?[120,30,20]:[92,120,60];else if(t==0&&edge<11)c=WP[0][4];
 if(t==2&&hsh(X>>2,Y>>2,35)>.985){const ph=(hsh(X>>2,Y>>2,36)+f/N)%1;if(ph<.5)c=HI[2]}
 S.set([...c,255],((oy+j)*rw*cols+ox+i)*4)}}enc(S,rw*cols,rh*rows,'web/liq_'+k+'.webp');RG[k]={x:a*G,y:b*G,w:rw,h:rh,cols,N}}
fs.writeFileSync('liq.json',JSON.stringify(RG));console.log('ok',M.P.length,'objetos')
