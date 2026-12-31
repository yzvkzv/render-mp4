import { Application, Container, Graphics } from 'pixi.js';
import './style.css';

const W=540,H=960;
const app=new Application();
await app.init({width:W,height:H,background:'#8fc5c3',antialias:true,autoDensity:true,resolution:Math.min(window.devicePixelRatio||1,2)});
document.querySelector('#stage').appendChild(app.canvas);
app.canvas.setAttribute('aria-label','Animasi 2.5D Raka memancing di sungai');

const root=new Container();app.stage.addChild(root);
const far=new Container(),mid=new Container(),water=new Container(),props=new Container(),actor=new Container(),front=new Container(),fx=new Container();
[root].forEach(x=>x.sortableChildren=true);
for(const [i,l] of [far,mid,water,front,props,actor,fx].entries()){l.zIndex=i;root.addChild(l)}

function shape(parent,color,x,y,w,h,r=0){const g=new Graphics().roundRect(x,y,w,h,r).fill(color);parent.addChild(g);return g}
function ellipse(parent,color,x,y,rx,ry){const g=new Graphics().ellipse(x,y,rx,ry).fill(color);parent.addChild(g);return g}
function line(parent,color,width,pts){const g=new Graphics().moveTo(pts[0][0],pts[0][1]);for(const p of pts.slice(1))g.lineTo(p[0],p[1]);g.stroke({color,width,cap:'round',join:'round'});parent.addChild(g);return g}
function hill(parent,color,pts){const g=new Graphics().moveTo(...pts[0]);for(const p of pts.slice(1))g.lineTo(...p);g.lineTo(W,H).lineTo(0,H).closePath().fill(color);parent.addChild(g);return g}

// Painted depth layers: each is independently animated with its own parallax.
shape(far,'#b5d8c5',0,0,W,H);
hill(far,'#6f9f83',[[0,330],[85,235],[170,300],[280,180],[390,270],[470,205],[540,280]]);
hill(far,'#477d70',[[0,440],[100,350],[210,410],[330,300],[430,380],[540,320]]);
for(let i=0;i<9;i++){const x=25+i*66;ellipse(far,'#315f54',x,340+(i%3)*25,42,75);shape(far,'#765b43',x-5,390,10,110)}
hill(mid,'#8eaa75',[[0,520],[90,465],[175,500],[270,430],[380,490],[470,450],[540,500]]);
for(let i=0;i<14;i++){const x=i*43-10;ellipse(mid,i%2?'#4b795c':'#5c8964',x,480+(i%4)*13,28,48)}
// river plane and bank
hill(water,'#397e83',[[0,545],[100,520],[210,555],[320,520],[430,550],[540,520]]);
shape(water,'#397e83',0,560,W,400);
for(let i=0;i<15;i++){const y=600+i*24;line(water,i%2?'#8bc8bd':'#5da6a0',2,[[25+(i%3)*14,y],[150,y-4],[270,y+2],[410,y-3],[520,y]])}
hill(front,'#54785b',[[0,830],[110,790],[220,820],[340,780],[440,815],[540,790]]);
for(let i=0;i<38;i++){const x=(i*71)%W,y=790+(i*37)%160;line(front,'#294d3f',2,[[x,y],[x-5,y-18-(i%9)],[x+2,y-30-(i%7)]])}

// Raka's reusable articulated paper-doll rig.
const rig=new Container();actor.addChild(rig);rig.position.set(315,700);rig.scale.set(1.42);
ellipse(rig,'#1d3330',0,145,62,13);
const legs=new Container();rig.addChild(legs);
const legA=line(legs,'#293b3c',23, [[-17,72],[-22,125],[-37,145]]);
const legB=line(legs,'#344447',23, [[17,72],[25,122],[38,144]]);
shape(legs,'#4a382b',-52,140,34,12,5);shape(legs,'#4a382b',25,140,34,12,5);
const torso=new Container();rig.addChild(torso);
shape(torso,'#234e70',-38,5,76,82,18);
shape(torso,'#d2b28b',-5,14,10,56,3);
const neck=shape(torso,'#b98261',-10,-8,20,22,5);
const head=new Container();rig.addChild(head);head.position.set(0,-35);
ellipse(head,'#b98261',0,0,31,36);
shape(head,'#172c31',-30,-27,60,19,10);ellipse(head,'#172c31',-20,-15,15,12);ellipse(head,'#172c31',18,-18,13,10);
ellipse(head,'#172c31',-11,2,3,4);ellipse(head,'#172c31',11,2,3,4);
line(head,'#70483d',2,[[-7,17],[0,20],[8,17]]);
const arms=new Container();rig.addChild(arms);
const backArm=line(arms,'#b98261',15,[[-32,18],[-62,42],[-52,72]]);
const frontArm=line(arms,'#b98261',15,[[32,18],[57,42],[47,72]]);
ellipse(arms,'#b98261',-52,72,9,9);ellipse(arms,'#b98261',47,72,9,9);
const rod=new Graphics();props.addChild(rod);
const fishingLine=new Graphics();props.addChild(fishingLine);
const bucket=new Container();props.addChild(bucket);bucket.position.set(430,812);
shape(bucket,'#b97d4b',-24,-32,48,42,7);line(bucket,'#e3b77a',4,[[-24,-29],[-12,-43],[12,-43],[24,-29]]);
const fish=new Container();water.addChild(fish);fish.position.set(290,600);fish.visible=false;
ellipse(fish,'#e5b66c',0,0,34,15);const tail=new Graphics().moveTo(27,0).lineTo(48,-15).lineTo(45,15).closePath().fill('#c98a4d');fish.addChild(tail);ellipse(fish,'#172c31',-18,-3,3,3);
const ripples=[];for(let i=0;i<5;i++){const g=new Graphics().ellipse(0,0,12+i*9,3+i).stroke({color:0xc4eee0,alpha:.55,width:2});water.addChild(g);ripples.push(g)}
const sun=ellipse(far,'#f5d79a',435,115,42,42);
const clouds=new Container();far.addChild(clouds);for(let i=0;i<4;i++){ellipse(clouds,'#e3eee0',i*115+35,145+(i%2)*35,42,15);}

let playing=true,elapsed=0;const status=document.querySelector('#scene-state');
document.querySelector('#play-toggle').addEventListener('click',e=>{playing=!playing;e.currentTarget.textContent=playing?'Jeda':'Lanjut'});
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
app.ticker.add(ticker=>{
 if(!playing)return;elapsed+=ticker.deltaTime/60;const t=elapsed;
 far.x=Math.sin(t*.12)*5;mid.x=Math.sin(t*.25)*12;front.x=Math.sin(t*.55)*18;
 clouds.x=(t*5)%180-40;water.y=Math.sin(t*1.3)*2;
 // Idle breathing, blinking, head and articulated arm movement.
 const breath=Math.sin(t*2.1)*2;torso.y=breath;head.rotation=Math.sin(t*.65)*.035;
 const blink=Math.sin(t*1.7)>0.985;head.scale.y=blink?.88:1;
 const phase=t%12;const casting=phase>2&&phase<4.2,reeling=phase>7&&phase<9.4,jumping=phase>8.5&&phase<10.2;
 backArm.rotation=casting?-.75:reeling?-.38:Math.sin(t*1.8)*.06;
 frontArm.rotation=casting?-.95:reeling?-.65:Math.sin(t*1.5)*.05;
 rod.clear().moveTo(345,760).quadraticCurveTo(casting?455:420,casting?600:650,casting?455:435,casting?485:575).stroke({color:0x513c2c,width:7,cap:'round'});
 fishingLine.clear().moveTo(casting?455:435,casting?485:575).quadraticCurveTo(phase>4&&phase<7?385:425,570,phase>4&&phase<7?330:365,phase>4&&phase<7?615:640).stroke({color:0xf0e5c6,width:2});
 fish.visible=jumping;
 fish.y=jumping?590-Math.sin((phase-8.5)/1.7*Math.PI)*125:610+Math.sin(t*2)*3;
 fish.rotation=jumping?-.25:0;
 ripples.forEach((r,i)=>{r.position.set(365+(i%2)*35,645+Math.sin(t+i)*8);r.scale.set(1+((t*.5+i*.2)%1)*.7);r.alpha=.55-((t*.5+i*.2)%1)*.5});
 bucket.rotation=reeling?Math.sin(t*9)*.035:0;
 rig.y=700+(reeling?Math.sin(t*8)*3:0);
 status.textContent=jumping?'FISH JUMP / SPLASH':reeling?'REEL / LINE TENSION':casting?'CAST / LINE RELEASE':'IDLE / RIVER BREEZE';
});
window.addEventListener('resize',()=>{const host=document.querySelector('.stage-wrap');const scale=Math.min(host.clientWidth/W,host.clientHeight/H);app.renderer.resize(W,H);app.canvas.style.width='100%';app.canvas.style.height='100%';});
