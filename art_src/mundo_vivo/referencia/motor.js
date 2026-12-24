// ===== motor do mundo =====
const M=MAPA,{W,H,G,hsh,ns}=M,TAU=Math.PI*2;
let SEED=7;const R=()=>{SEED=(SEED+0x6D2B79F5)|0;let t=Math.imul(SEED^SEED>>>15,1|SEED);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const rr=(a,b)=>a+(b-a)*R(),pk=a=>a[Math.floor(R()*a.length)],cl=(v,a,b)=>v<a?a:v>b?b:v,hyp=(a,b)=>Math.hypot(a.x-b.x,(a.y-b.y)*1.35);
let T=0,DAY=.08;const DUR=118;let dayRate=1/DUR;
// ---------- navegação ----------
const C=36,GW=Math.ceil(W/C),GH=Math.ceil(H/C),cost=new Float32Array(GW*GH);
const lift=(x,y)=>{const[bx,by]=M.bridge,d=Math.abs(x-bx)/165;return d<1&&Math.abs(y-by-(x-bx)*.5)<60?26*(1-d*d*.75):0};
const PS=M.P.map((p,i)=>{const n=p.t?p.n+'_parada':p.n,d=D[n];return{...p,n,s:p.s||3,o:Math.floor(hsh(i,77)*24),i}});
(()=>{for(let j=0;j<GH;j++)for(let i=0;i<GW;i++){const x=(i+.5)*C,y=(j+.5)*C;let c=2;const[k,d]=M.liq(x,y);if(k||d>-14)c=0;const[bx,by]=M.bridge;if(Math.abs(x-bx)<170&&Math.abs(y-by-(x-bx)*.5)<34)c=1;else if(c)for(const p of M.paths)if(M.dl(p,x,y)<38){c=1;break}cost[j*GW+i]=c}
for(const p of PS){const d=D[p.n],b=p.b||p.big||/cerca|pedra_m|pedra_n|barril|caix|carro|miner/.test(p.n);if(!b)continue;const hw=(p.big?24:d.bw*p.s/2*.96),hh=(p.big?14:hw*.52);for(let j=Math.floor((p.y-hh)/C);j<=(p.y+hh)/C;j++)for(let i=Math.floor((p.x-hw)/C);i<=(p.x+hw)/C;i++){if(i<0||j<0||i>=GW||j>=GH)continue;const x=(i+.5)*C,y=(j+.5)*C;if(Math.abs(x-p.x)/hw+Math.abs(y-p.y)/hh<1.12&&!(cost[j*GW+i]==1&&p.big))cost[j*GW+i]=0}}})();
const okAt=(x,y)=>{const i=Math.floor(x/C),j=Math.floor(y/C);return i>=0&&j>=0&&i<GW&&j<GH&&cost[j*GW+i]>0};
const near=(x,y)=>{if(okAt(x,y))return[x,y];for(let r=1;r<14;r++)for(let a=0;a<16;a++){const X=x+Math.cos(a*TAU/16)*r*C*.7,Y=y+Math.abs(1)*Math.sin(a*TAU/16)*r*C*.7;if(okAt(X,Y))return[X,Y]}return[x,y]};
const clear=(a,b,mc)=>{const n=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1])/14);for(let i=0;i<=n;i++){const x=a[0]+(b[0]-a[0])*i/n,y=a[1]+(b[1]-a[1])*i/n;const I=Math.floor(x/C),J=Math.floor(y/C),c=cost[J*GW+I];if(!c||mc&&c>mc)return false}return true};
const gs=new Float32Array(GW*GH),from=new Int32Array(GW*GH);
function path(x0,y0,x1,y1){[x0,y0]=near(x0,y0);[x1,y1]=near(x1,y1);const s=Math.floor(y0/C)*GW+Math.floor(x0/C),e=Math.floor(y1/C)*GW+Math.floor(x1/C);if(s==e)return[[x1,y1]];gs.fill(1e9);gs[s]=0;from[s]=-1;const hp=[[0,s]];const h=q=>Math.hypot(q%GW-e%GW,(q/GW|0)-(e/GW|0));
 const push=v=>{hp.push(v);let i=hp.length-1;while(i){const p=(i-1)>>1;if(hp[p][0]<=hp[i][0])break;[hp[p],hp[i]]=[hp[i],hp[p]];i=p}},pop=()=>{const t=hp[0],l=hp.pop();if(hp.length){hp[0]=l;let i=0;for(;;){let c=2*i+1;if(c>=hp.length)break;if(c+1<hp.length&&hp[c+1][0]<hp[c][0])c++;if(hp[i][0]<=hp[c][0])break;[hp[c],hp[i]]=[hp[i],hp[c]];i=c}}return t};
 let ok=0,it=0;while(hp.length&&it++<14000){const q=pop()[1];if(q==e){ok=1;break}const i=q%GW,j=q/GW|0;for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){if(!a&&!b)continue;const I=i+a,J=j+b;if(I<0||J<0||I>=GW||J>=GH)continue;const n=J*GW+I;if(!cost[n]||(a&&b&&(!cost[j*GW+I]||!cost[J*GW+i])))continue;const g=gs[q]+(a&&b?1.414:1)*cost[n];if(g<gs[n]){gs[n]=g;from[n]=q;push([g+h(n),n])}}}
 if(!ok)return null;const L=[[x1,y1]];let q=from[e];while(q>=0&&q!=s){L.push([(q%GW+.5)*C,((q/GW|0)+.5)*C]);q=from[q]}L.push([x0,y0]);L.reverse();const O=[];let i=0;while(i<L.length-1){let j=Math.min(L.length-1,i+7);while(j>i+1&&!clear(L[i],L[j],2))j--;O.push(L[j]);i=j}return O}
// ---------- partículas ----------
const PT=[];const part=(x,y,z,vx,vy,vz,life,col,sz=3,g=0,add=0,gr=0)=>{if(PT.length<1600)PT.push({x,y,z,vx,vy,vz,l:life,L:life,col,sz,g,add,gr})};
const burst=(x,y,z,n,cols,sp=90,life=.7,sz=4,g=220,add=0)=>{for(let i=0;i<n;i++){const a=R()*TAU,s=sp*(.3+R()*.7);part(x,y,z,Math.cos(a)*s,Math.sin(a)*s*.5,sp*(.2+R()*.9),life*(.5+R()*.6),pk(cols),pk([3,3,sz,sz+2]),g,add)}};
const smoke=(x,y,z,n,cols,s=8)=>{for(let i=0;i<n;i++)part(x+rr(-14,14),y+rr(-6,6),z+rr(0,20),rr(-22,22),rr(-8,8),rr(14,46),rr(.5,1.1),pk(cols),s*(.6+R()*.8),0,0,9)};
const RING=[];const ring=(x,y,r,col,l=.55)=>RING.push({x,y,r,col,l,L:l});
const FL=[];const flash=(x,y,r,col,l=.35)=>FL.push({x,y,r,col,l,L:l});
const TX=[];let shake=0;
// ---------- seres ----------
const E=[];let ID=0;
const NOME={heroi:'Herói',morador_1:'Fazendeiro',morador_2:'Camponês',morador_3:'Vaqueiro',morador_4:'Jardineiro',morador_5:'Construtor',morador_6:'Artesão',morador_7:'Minerador',morador_8:'Explorador',ovelha:'Ovelha',galinha:'Galinha',pato:'Pato',burro:'Burro',cavalo_laranja:'Cavalo laranja',cavalo_negro:'Cavalo negro',heroi_no_cavalo_laranja:'Herói a cavalo',heroi_no_cavalo_negro:'Cavaleiro da patrulha',heroi_no_burro:'Viajante no burro',cavaleiro_sombrio:'Cavaleiro Sombrio',dragao:'Dragão',golem_ancestral:'Golem Ancestral',lich:'Rei Lich',rei_slime:'Rei Slime',rainha_aranha:'Rainha Aranha',ent_anciao:'Ent Ancião',hidra:'Hidra',minotauro_infernal:'Minotauro Infernal',tita_de_gelo:'Titã de Gelo'};
const mk=(k,n,x,y,o)=>{const e={id:++ID,k,n,x,y,dir:R()<.5?-1:1,ph:R()*24,sp:44,st:'pare',w:rr(0,2),path:null,z:0,al:1,str:58,hp:1,mhp:1,hit:0,bub:null,...o};E.push(e);return e};
const go=(e,x,y)=>{const p=path(e.x,e.y,x,y);if(p&&p.length){e.path=p;e.st='anda'}else{e.path=null;e.st='pare';e.w=1}};
function move(e,dt,sp=e.sp){const p=e.path&&e.path[0];if(!p){e.path=null;return true}let dx=p[0]+(e.off||0)-e.x,dy=p[1]+(e.off||0)*.5-e.y,d=Math.hypot(dx,dy);if(e.vx===undefined){e.vx=dx/d;e.vy=dy/d}const k=Math.min(1,dt*6);e.vx+=(dx/(d||1)-e.vx)*k;e.vy+=(dy/(d||1)-e.vy)*k;const st=Math.min(d,sp*dt),m=Math.hypot(e.vx,e.vy)||1;if(d<30){e.x+=dx/(d||1)*st;e.y+=dy/(d||1)*st}else{e.x+=e.vx/m*st;e.y+=e.vy/m*st}if(Math.abs(dx)>7&&Math.abs(dx)>Math.abs(dy)*.18)e.dir=dx>0?1:-1;e.ph+=st/e.str*24;if(d<(e.path.length>1?16:3)){e.path.shift();if(!e.path.length){e.path=null;return true}}return false}
const door=p=>[p.x+D[p.n].bw*p.s*.12,p.y+D[p.n].bw*p.s*.27+12];
const find=(re,i=0)=>PS.filter(p=>re.test(p.n))[i];
const casas=PS.filter(p=>/^casa_/.test(p.n));const lugar={praca:[1140,1990],mercado:[860,1905],feira1:[1330,1905],feira2:[1400,2035],taverna:[1040,1720],taverna2:[1470,2310],poco:[1200,1925],faz1:[640,2560],faz2:[1010,2690],mina:[1760,460],obra:[1990,1060],serra:[380,1410],ferreiro:[340,1960],armazem:[280,2310],templo:[1250,610],salao:[1590,790],castelo:[950,1060],lago:[1900,2490],pasto:[1500,2690]};
const job={1:['faz1','mercado'],2:['faz2','feira1'],3:['pasto','taverna'],4:['templo','praca','faz2'],5:['obra','serra','armazem'],6:['ferreiro','feira2'],7:['mina','ferreiro'],8:['lago','salao','castelo']};
const EMO=['nota','cor','fala','ideia','riso','fala'];
for(let i=0;i<22;i++){const t=i%8+1,c=casas[i%casas.length],[x,y]=near(...(i%3?lugar[pk(job[t])]:lugar.praca));mk('mor','morador_'+t,x+rr(-40,40),y+rr(-20,30),{t,casa:door(c),sp:rr(40,54),str:54})}
const gostos=['praca','mercado','feira1','feira2','poco','taverna','taverna2'];
const noite=()=>DAY>.60&&DAY<.93;
function morador(e,dt){const nt=DAY>.585&&DAY<.93;if(e.st=='casa'){e.al=Math.max(0,e.al-dt*2);if(!nt){e.w-=dt;if(e.w<0){e.al=0;e.st='pare';e.w=0;e.sai=1}}return}if(e.sai){e.al=Math.min(1,e.al+dt*2);if(e.al>=1)e.sai=0}
 if(e.st=='anda'){if(move(e,dt)){if(e.vai=='casa'){e.st='casa';e.w=rr(0,6);return}e.st='pare';e.w=rr(2,6);if(R()<.7)e.bub={i:pk(EMO),l:2.2}}if(nt&&e.vai!='casa'&&!e.not){e.not=1;e.w=rr(0,3);e.st='pare'}return}
 e.w-=dt;if(e.w<0){if(nt){e.vai='casa';go(e,...e.casa)}else{e.not=0;const k=R()<.45?pk(job[e.t]):pk(gostos);e.vai=k;const[a,b]=lugar[k];go(e,a+rr(-70,70),b+rr(-24,44))}}
 else if(R()<dt*.5){const v=E.find(o=>o!=e&&o.k=='mor'&&o.st=='pare'&&hyp(o,e)<90&&o.al==1);if(v){e.dir=v.x>e.x?1:-1;v.dir=-e.dir;e.bub={i:'fala',l:1.6};v.bub={i:pk(['riso','cor','nota']),l:1.6};v.w=Math.max(v.w,1.6);e.w=Math.max(e.w,1.6)}}}
// bichos
for(let i=0;i<9;i++)mk('bicho','ovelha',1500+rr(-90,220),2690+rr(-90,80),{c:[1580,2690,190,85],sp:22,str:34,s:2});
for(let i=0;i<8;i++){const c=pk([[960,2690,130,40],[1140,2050,150,40],[620,2560,90,30]]);mk('bicho','galinha',c[0],c[1],{c:[...c],sp:34,str:26,s:2})}
for(let i=0;i<6;i++)mk('pato','pato',2150+rr(-150,150),2640+rr(-60,60),{c:[2170,2640,210,85],sp:20,str:60,s:2});
mk('bicho','cavalo_laranja',1450,2740,{c:[1580,2720,170,60],sp:40,str:92});mk('bicho','cavalo_negro',1680,2660,{c:[1580,2690,170,60],sp:40,str:92});mk('bicho','burro',470,2380,{c:[470,2330,90,40],sp:34,str:92});
function bicho(e,dt){if(e.st=='anda'){const p=e.path[0];if(Math.hypot(p[0]-e.x,p[1]-e.y)<4||move(e,dt)){e.st='pare';e.w=rr(1,5)}return}e.w-=dt;if(e.n=='galinha'||e.n=='pato'){if(e.n=='pato')e.ph+=dt*12}if(e.w<0){for(let i=0;i<8;i++){const a=R()*TAU,r=Math.sqrt(R()),x=e.c[0]+Math.cos(a)*r*e.c[2],y=e.c[1]+Math.sin(a)*r*e.c[3];if(e.k=='pato'?M.liq(x,y)[0]=='agua':okAt(x,y)){e.path=[[x,y]];e.vx=undefined;e.st='anda';if(e.k=='pato')ring(e.x,e.y,26,'#bfe6f5',.9);break}}if(e.st!='anda')e.w=1}}
// patrulhas
const rota=[[1140,1990],[1450,1240],[2100,1520],[2600,1650],[2860,1780],[2300,1590],[1500,1260],[960,1060],[1450,1240]];
mk('pat','heroi_no_cavalo_laranja',1450,1240,{rota,ri:2,sp:118,str:112,gd:1});mk('pat','heroi_no_cavalo_negro',2300,1590,{rota:[[2560,1640],[2990,1800],[3350,1860],[2990,1800],[2200,1540],[1700,1330]],ri:0,sp:108,str:112,gd:1});mk('pat','heroi_no_burro',800,1960,{rota:[[480,2060],[470,2400],[800,1960],[1150,1960],[1550,2030],[1890,2470],[1150,1960]],ri:0,sp:62,str:92});
mk('pat','heroi',2380,1610,{rota:[[2440,1620],[2300,1570],[2590,1650],[2330,1650]],ri:0,sp:66,str:58,gd:1});
function pat(e,dt){if(e.cd>0)e.cd-=dt;if(e.gd){const a=E.find(m=>m.mon&&m.hp>0&&hyp(m,e)<(m.boss?170:120));if(a){e.dir=a.x>e.x?1:-1;if(!(e.cd>0)){e.cd=.75;e.sl=.28;hurt(a,a.boss?5:7);burst(a.x,a.y,40,5,['#fff','#ffe9a0'],120,.3,3)}e.sl=Math.max(0,(e.sl||0)-dt);return}}e.sl=Math.max(0,(e.sl||0)-dt);if(e.st=='anda'){if(move(e,dt)){e.st='pare';e.w=rr(.6,2.6)}return}e.w-=dt;if(e.w<0){const p=e.rota[e.ri++%e.rota.length];go(e,p[0]+rr(-20,20),p[1]+rr(-10,10))}}
// moradores das terras sombrias
const ZM=[[['esqueleto_1','esqueleto_2','zumbi_1','zumbi_2','espectro_1','mago_1'],[4560,1400,480,220],11],[['demonio_1','demonio_2'],[4950,620,420,330],6],[['slime_1','slime_2','aranha_1','aranha_2'],[4740,2700,560,330],10],[['lobo_1','lobo_2'],[3700,650,480,260],6],[['golem_1','golem_2'],[3330,1290,260,130],3],[['goblin_1','goblin_2','orc_1','barbaro_1','arqueiro_2'],[3380,2370,270,90],8],[['espectro_2','lobo_2'],[3480,2750,380,240],5]];
for(const[ns_,c,n]of ZM)for(let i=0;i<n;i++){const nm=ns_[i%ns_.length];let x=c[0],y=c[1];for(let k=0;k<12;k++){const a=R()*TAU,r=Math.sqrt(R());x=c[0]+Math.cos(a)*r*c[2];y=c[1]+Math.sin(a)*r*c[3];if(okAt(x,y))break}mk('bicho',nm,x,y,{c,sp:rr(26,40),str:60,sel:1})}
for(let i=0;i<7;i++)mk('voa','morcego_'+(i%2+1),0,0,{c:i<4?[4560,1300,520,220]:[4950,600,420,260],o:R()*99});
// chefes
const BO=[['tita_de_gelo',3760,470,[180,110],'gelo'],['dragao',4900,620,[200,90],'fogo'],['minotauro_infernal',5080,1000,[130,60],'fogo'],['lich',4600,1330,[180,90],'roxo'],['cavaleiro_sombrio',4350,1500,[200,70],'corte'],['golem_ancestral',3330,1260,[130,70],'pedra'],['hidra',4730,2820,[190,70],'acido'],['rainha_aranha',4480,2790,[170,90],'acido'],['rei_slime',4990,2700,[130,60],'gosma'],['ent_anciao',3500,2700,[200,110],'raiz']];
for(const[n,x,y,r,fx]of BO){const e=mk('boss',n,x,y,{c:[x,y,r[0],r[1]],fx,sp:36,str:n=='cavaleiro_sombrio'||n=='dragao'?110:n=='lich'?70:86,boss:1,hp:760,mhp:760,acd:rr(3,9),at:-1,home:[x,y]});if(n=='cavaleiro_sombrio')e.sp=62}
const FXC={gelo:['#fff','#bfeaff','#6cc4ff'],fogo:['#ffe27a','#ff9132','#e8501f'],roxo:['#e7b0ff','#b45cff','#6a2ac8'],corte:['#fff','#ff8a6a','#c8202a'],pedra:['#6fd8ff','#a8957a','#7a6a55'],acido:['#e0ffa4','#8ae05a','#2f9a5a'],gosma:['#dcff9a','#6cd452','#27904a'],raiz:['#8fd04a','#8a5a34','#5a3a22']};
function bossHit(e){const c=FXC[e.fx],x=e.x+e.dir*150,y=e.y+34;burst(x,y,14,26,c,170,.9,5,260,e.fx=='fogo'||e.fx=='roxo');ring(x,y,190,c[1],.7);flash(x,y-30,260,c[1],.5);smoke(x,y,0,8,[c[2],'#6b645e'],9);const v=cam.vis(e.x,e.y);if(v)shake=Math.max(shake,5*v);
 if(e.inv)for(const t of torres)if(hyp(t,e)<430){t.sh=.5;burst(t.x,t.y,150,10,c,120,.6,4)}}
function boss(e,dt){if(e.dead!==undefined){e.dead-=dt;e.al=cl(e.dead-1.2,0,1);if(e.dead<=0){if(e.dead>-14)return;delete e.dead;e.hp=e.mhp;e.inv=0;e.mon=0;[e.x,e.y]=e.home;e.path=null;e.st='pare';e.w=1;e.al=0;e.surge=1;ring(e.x,e.y,200,FXC[e.fx][1],1);smoke(e.x,e.y,10,20,FXC[e.fx],12)}return}
 if(e.surge){e.al=Math.min(1,e.al+dt);if(e.al>=1)e.surge=0}
 if(e.at>=0){const o=e.at;e.at+=dt*19;if(o<12&&e.at>=12)bossHit(e);if(e.at>=24){e.at=-1;e.acd=e.inv?rr(4,6):rr(5,10)}return}
 e.acd-=dt;if(e.acd<0&&(!e.inv||torres.some(t=>hyp(t,e)<330))){e.at=0;if(e.inv){const t=torres.filter(t=>hyp(t,e)<430).sort((a,b)=>hyp(a,e)-hyp(b,e))[0];if(t)e.dir=t.x>e.x?1:-1}return}
 if(e.inv){if(!e.path&&!e.chegou){go(e,...(e.alvo||[1700,1330]))}else if(e.path&&move(e,dt,e.sp*1.55)){e.chegou=1;hurt(e,9999)}}else bicho(e,dt)}
// monstros em marcha
const ONDA=[['goblin_1','goblin_2','goblin_1','lobo_1','lobo_2'],['esqueleto_1','esqueleto_2','arqueiro_1','zumbi_1','zumbi_2'],['orc_1','barbaro_1','orc_2','goblin_2','mago_1'],['aranha_1','slime_1','slime_2','aranha_2','slime_1'],['demonio_1','espectro_1','demonio_2','mago_2','espectro_2'],['golem_1','barbaro_2','orc_1','lobo_1','golem_2']];
const FORCA={gob:26,lob:24,esq:32,arq:28,zum:36,orc:52,bar:52,mag:30,ara:38,sli:26,dem:46,esp:32,gol:80,mor:14};let onda=0,tOnda=2,tInv=8,iInv=0;const ORD=['golem_ancestral','cavaleiro_sombrio','rei_slime','minotauro_infernal','ent_anciao','lich','rainha_aranha','tita_de_gelo','hidra','dragao'];
const rota2=M.road.map(p=>p);
function solta(L,x0){L.forEach((n,i)=>{const hp=(FORCA[n.slice(0,3)]||30)*2.6,e=mk('mon',n,(x0||5480)+i*62+rr(-14,14),2050,{mon:1,hp,mhp:hp,sp:rr(50,60)*(n[0]=='l'?1.25:n[0]=='g'&&n[2]=='l'?.8:1),str:n[0]=='l'?88:60,off:rr(-26,26)});e.path=rota2.filter(p=>p[0]<e.x-20).map(p=>[p[0],p[1]]);if(x0)e.y=e.path[0][1];e.st='anda'})}
function monstro(e,dt){if(e.hp<=0){e.al-=dt*2.2;e.z+=dt*20;if(e.al<=0)e.rm=1;return}if(e.gelo>0){e.gelo-=dt;if(R()<dt*5)part(e.x+rr(-20,20),e.y,rr(10,70),0,0,-20,.5,'#bfeaff',3)}if(e.x>W)e.y=2060+e.off*.5;const g=E.find(o=>o.gd&&hyp(o,e)<76);if(g){e.dir=g.x>e.x?1:-1;e.ph+=dt*12;return}if(move(e,dt,e.sp*(e.gelo>0?.45:1)))hurt(e,999)}
function hurt(e,d){if(e.hp<=0)return;e.hp-=d;e.hit=.12;e.show=3;if(e.hp<=0){if(e.boss){e.dead=2.6;const c=FXC[e.fx];burst(e.x,e.y,70,70,[...c,'#ffd84a'],260,1.4,6,240);ring(e.x,e.y,330,c[1],1);flash(e.x,e.y-60,520,c[1],.9);smoke(e.x,e.y,20,26,['#5a5560','#7a7480',c[2]],15);shake=Math.max(shake,9*cam.vis(e.x,e.y));for(let i=0;i<16;i++)part(e.x,e.y,60,rr(-150,150),rr(-60,60),rr(120,300),1.6,'#ffd84a',5,330)}else{burst(e.x,e.y,36,12,['#fff','#e8dcc0','#b9a88a'],110,.6,4,120);smoke(e.x,e.y,10,5,['#6b6672','#8a8494'],8);for(let i=0;i<3;i++)part(e.x,e.y,40,rr(-50,50),rr(-20,20),rr(110,170),.9,'#ffd84a',4,330)}}}
// torres
const torres=PS.filter(p=>p.t).map(p=>{const t=p.n.split('_')[0];return Object.assign(p,{t,cd:R()*2,at:-1,sh:0})});
const TF={arqueiro:{r:470,cd:.5,d:9,v:760},canhao:{r:480,cd:1.3,d:26,v:430,a:90},magia:{r:500,cd:1,d:19,v:420},flechas:{r:560,cd:.8,d:15,v:900},gelo:{r:460,cd:1,d:9,v:480},fogo:{r:450,cd:1.1,d:20,v:440,a:80}};
const PJ=[];
function torre(t,dt){const f=TF[t.t];t.sh=Math.max(0,t.sh-dt);if(t.at>=0){const o=t.at;t.at+=dt*24;if(o<12&&t.at>=12){let a=t.alvo;if(!a||a.hp<=0)a=alvo(t,f);if(a)for(let i=0;i<(t.t=='arqueiro'||t.t=='flechas'?2:1);i++)PJ.push({t:t.t,x:t.x+rr(-10,10),y:t.y,z:(D[t.n].ay-14)*3+(i*8),a,f,x0:t.x,y0:t.y,z0:(D[t.n].ay-14)*3,l:0,d0:Math.max(80,Math.hypot(a.x-t.x,a.y-t.y)),w:i*.09});if(t.t=='canhao'){smoke(t.x,t.y,D[t.n].ay*3-30,6,['#d8d4cc','#a8a29a'],8);flash(t.x,t.y-D[t.n].ay*3+40,130,'#ffc060',.18)}}if(t.at>=24){t.at=-1;t.cd=f.cd*.35}return}t.cd-=dt;if(t.cd<0){const a=alvo(t,f);if(a){t.alvo=a;t.at=0}else t.cd=.2}}
const alvo=(t,f)=>{let b=null,m=1e9;for(const e of E)if(e.mon&&e.hp>0){const d=hyp(t,e);if(d<f.r&&d<m){m=d;b=e}}return b};
function proj(p,dt){if(p.w>0){p.w-=dt;return}const a=p.a,tz=a.boss?90:36;p.l+=p.f.v*dt/p.d0;const k=Math.min(1,p.l),px=p.x,py=p.y,pz=p.z;p.x=p.x0+(a.x-p.x0)*k;p.y=p.y0+(a.y-p.y0)*k;p.z=p.z0+(tz-p.z0)*k+Math.sin(k*Math.PI)*(p.t=='canhao'?110:p.t=='magia'?50:p.t=='arqueiro'||p.t=='flechas'?46:26);p.an=Math.atan2((p.y-p.z)-(py-pz),p.x-px);
 if(p.t=='fogo')part(p.x,p.y,p.z,rr(-14,14),0,rr(0,30),.35,pk(FXC.fogo),5,0,1);if(p.t=='magia')part(p.x,p.y,p.z,rr(-12,12),0,rr(-12,12),.4,pk(FXC.roxo),4,0,1);if(p.t=='gelo')part(p.x,p.y,p.z,0,0,-10,.35,pk(FXC.gelo),4);if(p.t=='canhao')part(p.x,p.y,p.z,0,0,8,.4,'#8a8690',5,0,0,5);
 if(k>=1){p.rm=1;const hit=e=>{hurt(e,p.f.d);if(p.t=='gelo')e.gelo=2.2};if(p.f.a)for(const e of E)if(e.mon&&e.hp>0&&hyp(e,a)<p.f.a)hit(e);if(!p.f.a)hit(a);
 if(p.t=='canhao'){burst(a.x,a.y,10,18,['#ffe27a','#ff9132','#5a5048'],170,.6,5);smoke(a.x,a.y,0,7,['#6b645e','#8d857c'],10);ring(a.x,a.y,90,'#ffd080');flash(a.x,a.y,170,'#ffa040');shake=Math.max(shake,2*cam.vis(a.x,a.y))}else if(p.t=='fogo'){burst(a.x,a.y,14,16,FXC.fogo,130,.7,5,60,1);flash(a.x,a.y,170,'#ff8030',.5)}else if(p.t=='magia'){burst(a.x,a.y,tz,14,FXC.roxo,130,.6,4,0,1);ring(a.x,a.y,70,'#c98aff');flash(a.x,a.y-30,130,'#a050ff')}else if(p.t=='gelo'){burst(a.x,a.y,20,14,FXC.gelo,120,.7,4);ring(a.x,a.y,64,'#bfeaff');flash(a.x,a.y-20,110,'#70c8ff')}else burst(a.x,a.y,tz,4,['#fff','#e8c890'],70,.3,3)}}
// ---------- câmera ----------
const cam={x:1140,y:1850,z:1,w:1920,h:1080,tour:1,tt:0,seg:null,vis(x,y){const d=Math.hypot(x-this.x,(y-this.y)*1.6)/(this.w/this.z*.5);return d<1?1:d<1.6?(1.6-d)/.6:0}};
const boss_=n=>E.find(e=>e.n==n);
// pontos do passeio: tempo, x, y, zoom, ser acompanhado
const TOUR=[[0,1130,1900,1.45],[5,1160,1930,1.3],[9.5,1010,1130,.95],[13,980,1000,.95],[18,2620,1640,.95],[24,3380,1840,1],[33,3470,1850,1.05],[37,3340,1210,1.05,'golem_ancestral'],[40,3340,1230,1.05,'golem_ancestral'],[44,3760,480,1,'tita_de_gelo'],[48,3780,500,1,'tita_de_gelo'],[52,4900,620,1,'dragao'],[57,4920,650,1,'dragao'],[61,4560,1360,1,'lich'],[65,4560,1390,1,'lich'],[69,4700,2740,.95],[73,4740,2750,.95],[77,3500,2690,1.05,'ent_anciao'],[80.5,3480,2680,1.05,'ent_anciao'],[85,2160,2600,1.05],[88,1850,2580,1],[92,1150,1930,1.2],[97,1150,1930,1.05],[104,2700,1600,.36],[109,2700,1600,.36]];
const TL=109;const ss=t=>t*t*(3-2*t);
function tour(t){t%=TL;let i=0;while(i<TOUR.length-2&&TOUR[i+1][0]<=t)i++;const a=TOUR[i],b=TOUR[i+1],k=ss((t-a[0])/(b[0]-a[0])),p=q=>{const e=q[4]&&boss_(q[4]);return e&&!e.inv&&e.dead===undefined?[q[1]*.35+e.x*.65,q[2]*.35+(e.y-60)*.65]:[q[1],q[2]]},A=p(a),B=p(b);return[A[0]+(B[0]-A[0])*k,A[1]+(B[1]-A[1])*k,Math.exp(Math.log(a[3])*(1-k)+Math.log(b[3])*k-Math.sin(k*Math.PI)*Math.min(.28,Math.hypot(B[0]-A[0],B[1]-A[1])/5200))]}
let segue=null;
function camera(dt){const base=Math.max(cam.w/1920,cam.h/1080);if(cam.tour){cam.tt+=dt;const[x,y,z]=tour(cam.tt);cam.x=x;cam.y=y;cam.z=z*base}else if(segue){if(segue.rm||segue.dead<0)segue=null;else{const k=1-Math.exp(-dt*4);cam.x+=(segue.x-cam.x)*k;cam.y+=(segue.y-50-cam.y)*k}}
 const mz=Math.max(cam.w/W,cam.h/H);cam.z=cl(cam.z,mz,4);cam.x=cl(cam.x,cam.w/2/cam.z,W-cam.w/2/cam.z);cam.y=cl(cam.y,cam.h/2/cam.z,H-cam.h/2/cam.z)}
// ---------- passo ----------
function step(dt){T+=dt;DAY=(DAY+dt*dayRate)%1;
 tOnda-=dt;if(tOnda<0){solta(ONDA[onda++%ONDA.length]);tOnda=rr(11,14)}
 tInv-=dt;if(tInv<0){let e;for(let i=0;i<10;i++){e=boss_(ORD[iInv++%ORD.length]);if(!cam.tour||!TOUR.some(q=>q[4]==e.n))break}if(e&&e.dead===undefined&&!e.inv){e.inv=1;e.mon=1;e.chegou=0;e.path=null;e.at=-1;e.acd=2;e.bub={i:'raiva',l:3}}tInv=rr(30,36)}
 for(const e of E){if(e.hit>0)e.hit-=dt;if(e.show>0)e.show-=dt;if(e.bub){e.bub.l-=dt;if(e.bub.l<0)e.bub=null}
 if(e.k=='mor')morador(e,dt);else if(e.k=='bicho'||e.k=='pato')bicho(e,dt);else if(e.k=='pat')pat(e,dt);else if(e.k=='boss')boss(e,dt);else if(e.k=='mon')monstro(e,dt);else if(e.k=='voa'){const t=T*.35+e.o,ox=e.x;e.x=e.c[0]+Math.sin(t*1.3+e.o)*e.c[2];e.y=e.c[1]+Math.sin(t*2.1+e.o*2)*e.c[3];e.dir=e.x>ox?1:-1;e.z=130+Math.sin(T*3+e.o)*22;e.ph+=dt*36}}
 for(const t of torres)torre(t,dt);for(const p of PJ)proj(p,dt);
 for(const p of PT){p.l-=dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;p.vz-=p.g*dt;if(p.z<0){p.z=0;p.vz*=-.35;p.vx*=.6;p.vy*=.6}p.sz+=p.gr*dt}
 for(const L of[RING,FL])for(const p of L)p.l-=dt;const cut=L=>{let j=0;for(let i=0;i<L.length;i++)if(L[i].l>0)L[j++]=L[i];L.length=j};cut(PT);cut(RING);cut(FL);for(const L of[E,PJ]){let j=0;for(let i=0;i<L.length;i++)if(!L[i].rm)L[j++]=L[i];L.length=j}
 shake=Math.max(0,shake-dt*14);camera(dt)}
