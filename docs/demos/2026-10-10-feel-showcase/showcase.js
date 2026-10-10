'use strict';
const canvas = document.querySelector('#scene');
const ctx = canvas.getContext('2d');
const W = 1440, H = 810;
const C = {ink:'#35303a', purple:'#725491', paper:'#f1e8d8', red:'#a04d4b', gold:'#a47a39'};
const clamp = v => Math.max(0, Math.min(1, v));
const ease = v => {v=clamp(v); return v*v*(3-2*v);};
const out = v => 1-Math.pow(1-clamp(v),3);
const lerp = (a,b,p) => a+(b-a)*p;
let scene='map', time=0, playing=true, reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
let ready=false, last=performance.now(), recording=null;
const images={};
const notes={
 map:[
  [0,'01 / 路线落笔','目的地先于移动变得清楚','路径从脚下写向目的地；可达路线、目的地和世界地景占据同一张纸。'],
  [2.2,'02 / 行进','让玩家感到自己穿过了这片地方','棋子沿路线移动，留下墨迹与脚步；抵达地点后才开始揭示新区域。'],
  [4.8,'03 / 揭示','发现是一小段值得停留的瞬间','雾边向外退开，旧档案馆由淡到实；地点名称与奖励稍后出现。'],
  [7.8,'04 / 世界回应','追兵在哪里，下一步会到哪里','红色追迹与下一回合抵达圈直接标在地图上；常态保持安静，让危险有分量。'],
  [11,'05 / 带走所得','收获与下一步，落在同一个视线内','档案碎片沿弧线收入行囊，通往撤离点的路线亮起，探索形成一个完整句子。']
 ],
 battle:[
  [0,'01 / 录制','把动作收进一段可见的记忆','出牌后留下同形的脚本印记，让玩家先建立“这个动作被记住了”的联系。'],
  [2.4,'02 / 命中','先蓄势，再接触，最后结算','攻击轨迹碰到敌人时才出现受击、碎片与伤害；重点是同步，而不是持续抖动。'],
  [4.8,'03 / 复演','复演需要自己的动作语言','脚本印记向战场释放紫色残影；同一攻击轨迹再次出现，结果明确归属于那段记忆。'],
  [7.2,'04 / 终结','最后一击应该有不一样的句号','终结保留短暂停顿、向外散开的墨屑和收束；界面稳定，结果有时间被看清。']
 ]
};
const durations={map:14,battle:10};
function label(text,x,y,size=18,color=C.ink,align='left'){
 ctx.fillStyle=color;ctx.font=`${size}px Wenkai, serif`;ctx.textAlign=align;ctx.textBaseline='middle';ctx.fillText(text,x,y);
}
function line(points,color,width=2,alpha=1,dash=[]){
 ctx.save();ctx.globalAlpha=alpha;ctx.strokeStyle=color;ctx.lineWidth=width;ctx.lineCap='round';ctx.lineJoin='round';ctx.setLineDash(dash);ctx.beginPath();points.forEach((p,i)=>i?ctx.lineTo(...p):ctx.moveTo(...p));ctx.stroke();ctx.restore();
}
function circle(x,y,r,color,width=2){ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.strokeStyle=color;ctx.lineWidth=width;ctx.stroke();}
function panel(x,y,w,h,fill=C.paper,stroke='#c3b4a1'){
 ctx.fillStyle=fill;ctx.fillRect(x,y,w,h);ctx.strokeStyle=stroke;ctx.lineWidth=1;ctx.strokeRect(x+.5,y+.5,w-1,h-1);
}
function diamond(x,y,r,color,fill=true){ctx.beginPath();ctx.moveTo(x,y-r);ctx.lineTo(x+r*.7,y);ctx.lineTo(x,y+r);ctx.lineTo(x-r*.7,y);ctx.closePath();ctx.fillStyle=color;ctx.strokeStyle=color;fill?ctx.fill():ctx.stroke();}
function pathPoint(points,p){const f=clamp(p)*(points.length-1),i=Math.min(points.length-2,Math.floor(f));return [lerp(points[i][0],points[i+1][0],f-i),lerp(points[i][1],points[i+1][1],f-i)];}
function drawRoute(points,p,color,width=3,dash=[]){
 const n=Math.floor(clamp(p)*(points.length-1));line([...points.slice(0,n+1),pathPoint(points,p)],color,width,1,dash);
}
function stamp(x,y,kind,title,alpha=1){
 ctx.save();ctx.globalAlpha=alpha;ctx.fillStyle=C.paper;ctx.beginPath();ctx.arc(x,y,21,0,Math.PI*2);ctx.fill();circle(x,y,21,C.ink,1.5);circle(x,y,26,'#7a6b7444',1);
 if(kind==='archive'){line([[x-9,y+8],[x-9,y-5],[x,y-12],[x+9,y-5],[x+9,y+8],[x-9,y+8]],C.ink);line([[x-4,y+6],[x-4,y-3],[x+4,y-3],[x+4,y+6]],C.ink,1);}
 else if(kind==='exit'){line([[x-8,y+9],[x-8,y-10],[x+5,y-10],[x+5,y+9]],C.purple);line([[x-1,y],[x+12,y],[x+7,y-5],[x+12,y],[x+7,y+5]],C.purple);}
 else diamond(x,y,9,C.gold);
 ctx.fillStyle='#efe5d4ed';ctx.fillRect(x-66,y+30,132,29);label(title,x,y+44,17,C.ink,'center');ctx.restore();
}
const route=[[337,595],[409,558],[467,505],[539,480],[590,436],[669,408],[747,356]];
const exitRoute=[[747,356],[827,380],[903,354],[964,291],[1020,254]];
function mapFrame(t){
 ctx.drawImage(images.map,0,0,W,H);
 // The procedural fog is a separate layer. No UI or routes are baked into the generated art.
 const reveal=ease((t-4.8)/2.5);
 ctx.save();const fog=ctx.createRadialGradient(890,307,50+reveal*330,950,240,610+reveal*210);fog.addColorStop(0,`rgba(225,218,232,${.91*(1-reveal)})`);fog.addColorStop(.55,`rgba(224,216,232,${.9*(1-reveal*.8)})`);fog.addColorStop(1,'rgba(240,233,221,0)');ctx.fillStyle=fog;ctx.fillRect(500,0,940,650);ctx.restore();
 ctx.fillStyle='#eee5d388';ctx.fillRect(0,0,W,81);
 label('失落档案区',48,39,31);label('第三纸页 / 勘探中',49,67,14,'#746779');
 label(t<8?'风平浪静':'追迹已显露',1385,44,18,t<8?C.ink:C.red,'right');
 label('N',75,151,14,'#7c6e79','center');line([[75,167],[75,220]],'#7c6e79',1);diamond(75,174,10,'#7c6e79');
 line(route,'#65516455',2,1,[4,9]);line(exitRoute,'#65516444',1.5,1,[3,8]);
 drawRoute(route,out((t-.4)/1.8),C.purple,3);
 const move=reduced?(t>=4.5?1:0):ease((t-2.1)/2.4);
 const [px,py]=pathPoint(route,move);
 for(let i=0;i<18;i++){const p=i/18;if(p<move){const [x,y]=pathPoint(route,p);ctx.fillStyle='#6f547b88';ctx.beginPath();ctx.ellipse(x,y+6,2,3,.7,0,Math.PI*2);ctx.fill();}}
 stamp(337,595,'camp','临时营地');
 stamp(747,356,'archive','旧档案馆',.25+.75*reveal);
 stamp(1020,254,'exit','撤离门',.35+.65*ease((t-10.5)/1.5));
 // Destination confirmation ring settles instead of looping forever.
 if(t>4.5&&t<6){const p=(t-4.5)/1.5;ctx.save();ctx.globalAlpha=1-p;circle(747,356,26+p*65,C.purple,2);ctx.restore();}
 ctx.save();ctx.translate(px,py-20);ctx.shadowColor='#46334166';ctx.shadowBlur=13;ctx.shadowOffsetY=9;ctx.fillStyle=C.paper;ctx.beginPath();ctx.arc(0,0,15,0,Math.PI*2);ctx.fill();ctx.shadowBlur=0;ctx.shadowOffsetY=0;diamond(0,0,10,C.purple);ctx.restore();
 if(t>6.2){const a=out((t-6.2)/.6);ctx.save();ctx.globalAlpha=a;panel(650,424+(1-a)*12,210,66,'#f5eddfed');label('发现 · 残存的记录',670,444,17);label(t<11.7?'可带走 1 枚档案碎片':'已收入行囊',670,471,14,C.purple);ctx.restore();}
 if(t>7.8){const p=clamp((t-7.8)/1.4);const threat=[[1150,591],[1056,541],[959,507],[861,459],[747,356]];drawRoute(threat,out(p),C.red,2.5,[7,6]);ctx.save();ctx.globalAlpha=out(p);diamond(1150,584,16,C.red);label('追兵',1150,620,17,C.red,'center');circle(747,356,39+(reduced?0:3*Math.sin(t*3)),C.red,1.5);panel(882,546,206,49,'#f1e5d9ef','#a9786e');label('下一回合抵达此处',985,571,17,C.red,'center');ctx.restore();}
 if(t>10.8){drawRoute(exitRoute,out((t-10.8)/1.8),C.gold,3);}
 if(t>11&&t<12.4){const p=out((t-11)/1.4),x=lerp(747,1235,p),y=lerp(400,735,p)-160*Math.sin(p*Math.PI);diamond(x,y,12,C.gold);}
 panel(38,712,342,64,'#f3eadbf0');label('探索 → 发现 → 世界回应',57,735,17);label('让一次移动产生可读、可期待的结果',57,760,13,'#81717a');
 panel(1160,705,235,68,'#f3eadbf0');label('行囊',1180,726,14,'#81717a');label(t>=12.2?'档案碎片　01':'档案碎片　00',1180,751,20,C.purple);
 for(let i=0;i<22;i++){let x=(i*157+Math.sin(t*.25+i)*18)%1440,y=(i*73+t*(reduced?0:4))%810;ctx.fillStyle='#fff7e884';ctx.beginPath();ctx.arc(x,y,1.5,0,Math.PI*2);ctx.fill();}
}
function card(x,y,title,detail,accent=C.purple,scale=1,alpha=1){
 ctx.save();ctx.globalAlpha=alpha;ctx.translate(x,y);ctx.scale(scale,scale);ctx.shadowColor='#302b3530';ctx.shadowBlur=16;panel(-62,-80,124,160,'#f4ead9',accent);ctx.shadowBlur=0;panel(-54,-72,108,92,'#e6dccc',accent);diamond(0,-26,24,accent,false);line([[-27,-12],[24,-40]],accent,4);label(title,0,44,21,C.ink,'center');label(detail,0,66,12,accent,'center');ctx.restore();
}
function burst(x,y,p,color,power=1){
 if(p<0||p>1)return;ctx.save();ctx.globalAlpha=1-p;
 for(let i=0;i<18;i++){let a=i*2.399, r=(12+out(p)*90)*power;ctx.save();ctx.translate(x+Math.cos(a)*r,y+Math.sin(a)*r*.65);ctx.rotate(a);ctx.fillStyle=color;ctx.fillRect(0,0,(9+i%4)*power*(1-p)+1,2+i%3);ctx.restore();}
 circle(x,y,10+out(p)*72*power,color,Math.max(.5,4*(1-p)));ctx.restore();
}
const hits=[{start:2.5,impact:2.78,damage:6,color:C.gold},{start:5.25,impact:5.53,damage:6,color:C.purple},{start:7.3,impact:7.58,damage:12,color:C.purple}];
function battleFrame(t){
 ctx.drawImage(images.map,0,0,W,H);ctx.fillStyle='#eee6d6d9';ctx.fillRect(0,0,W,H);
 const g=ctx.createRadialGradient(720,395,100,720,395,710);g.addColorStop(0,'#f7f1e200');g.addColorStop(1,'#c9bfce88');ctx.fillStyle=g;ctx.fillRect(0,0,W,H);
 label('一段记忆，再次命中',48,47,30);label('录制 / 蓄势 / 命中 / 复演 / 终结',49,79,15,'#81717c');
 let recoil=0,attack=0;
 for(const h of hits){const p=t-h.impact;if(p>=0&&p<.4)recoil+=(reduced?0:Math.sin(Math.min(1,p/.12)*Math.PI/2)*Math.exp(-p*9)*23);if(t>=h.start-.18&&t<h.impact+.3)attack+=(reduced?0:Math.sin(clamp((t-h.start+.18)/.6)*Math.PI)*22);}
 const death=out((t-7.78)/1.15);
 ctx.save();ctx.fillStyle='#41364826';ctx.beginPath();ctx.ellipse(370,583,100,13,0,0,Math.PI*2);ctx.fill();ctx.beginPath();ctx.ellipse(1060,583,100*(1-death),13,0,0,Math.PI*2);ctx.fill();ctx.restore();
 if(t>5&&t<5.75){ctx.save();ctx.globalAlpha=.22*(1-clamp((t-5.25)/.5));ctx.drawImage(images.hero,286+attack,166,270,405);ctx.restore();}
 ctx.drawImage(images.hero,240+attack,172,270,405);
 ctx.save();ctx.globalAlpha=1-death;ctx.translate(1070+recoil,577);ctx.rotate(reduced?0:death*.12);ctx.drawImage(images.enemy,-155,-427,290,435);ctx.restore();
 label('弥墨',365,619,23,C.purple,'center');label('档案执行者',1060,619,23,C.red,'center');
 const dealt=hits.filter(h=>t>=h.impact).reduce((n,h)=>n+h.damage,0),hp=Math.max(0,24-dealt);
 panel(971,647,178,5,'#bdb0a4','#bdb0a4');ctx.fillStyle=C.red;ctx.fillRect(971,647,178*hp/24,5);label(`${hp} / 24`,1060,675,15,C.red,'center');
 // Source marks remain stable while the replay travels back into the world.
 panel(575,147,288,80,'#f0e6d7cd','#9e89ac');label('记忆脚本',595,170,15,C.purple);
 for(let i=0;i<2;i++){const active=t>1.3+i*.3;ctx.save();ctx.globalAlpha=active?1:.2;diamond(647+i*102,201,11,C.purple);line([[664+i*102,201],[680+i*102,201]],C.purple,2);ctx.restore();}
 if(t>.55&&t<1.8){const p=out((t-.55)/1.25);card(lerp(530,647,p),lerp(700,201,p)-80*Math.sin(p*Math.PI),'弹幕','录入脚本',C.purple,lerp(1,.15,p),1-p*.3);}
 if(t<.55||t>1.8)card(530,710,'弹幕','基础攻击',C.gold,.72,t<2.4?1:.45);
 card(665,710,'复演','释放已录制动作',C.purple,.72,t<4.8?1:.4);
 card(800,710,'合响','终结演示',C.purple,.72,t<7.2?1:.45);
 if(t>=4.8&&t<5.5){let p=out((t-4.8)/.7);ctx.save();ctx.globalAlpha=1-p*.5;line([[749,201],[lerp(749,475,p),lerp(201,368,p)]],C.purple,3);diamond(lerp(749,475,p),lerp(201,368,p),11,C.purple);circle(749,201,13+p*34,C.purple,2);ctx.restore();}
 for(const h of hits){
  const fly=clamp((t-h.start)/(h.impact-h.start)),age=t-h.impact;
  if(t>=h.start&&age<.08){const x=lerp(474,1050,fly),y=lerp(358,353,fly);ctx.save();ctx.globalAlpha=age>0?1-age/.08:1;line([[x-110,y+24],[x,y]],h.color,h.damage===12?9:5);line([[x-77,y+34],[x+8,y-7]],'#f9f1df',2);ctx.restore();}
  if(age>=0&&age<.8){const strong=h.damage===12;burst(1060,351,age/.65,h.color,strong?1.6:1);ctx.save();ctx.globalAlpha=1-clamp((age-.35)/.45);ctx.font=`${strong?57:42}px Wenkai, serif`;ctx.textAlign='center';ctx.textBaseline='middle';ctx.lineWidth=6;ctx.strokeStyle=C.paper;ctx.strokeText(`−${h.damage}`,1140,266-out(age/.8)*55);label(`−${h.damage}`,1140,266-out(age/.8)*55,strong?57:42,h.color,'center');ctx.restore();
   if(!reduced&&age<.055){ctx.fillStyle='#fff5e533';ctx.fillRect(880,190,345,390);}
  }
 }
 if(t>5.5&&t<6.7){ctx.save();ctx.globalAlpha=1-clamp((t-6)/.7);label('复演 · 原样返回',718,327,27,C.purple,'center');ctx.restore();}
 if(t>8.3){const p=out((t-8.3)/.6);ctx.save();ctx.globalAlpha=p;panel(567,355,310,105,'#f5ebdce8','#a78b55');label('记录完成',722,392,30,C.ink,'center');label('带着这段记忆继续前进',722,432,17,C.gold,'center');ctx.restore();}
}
function renderFrame(name,t){
 ctx.resetTransform();ctx.clearRect(0,0,W,H);ctx.globalAlpha=1;
 if(name==='map')mapFrame(t);else battleFrame(t);
 ctx.strokeStyle='#544a4633';ctx.lineWidth=1;ctx.strokeRect(14.5,14.5,W-29,H-29);
}
function sync(){
 if(ready)renderFrame(scene,time);
 document.querySelector('#timeline').value=time;document.querySelector('#clock').textContent=`${time.toFixed(1)} / ${durations[scene].toFixed(1)} s`;
 const n=notes[scene].filter(n=>time>=n[0]).at(-1)||notes[scene][0];
 document.querySelector('#phase').textContent=n[1];document.querySelector('#caption').textContent=n[2];document.querySelector('#description').textContent=n[3];
 document.querySelector('#play').textContent=playing?'暂停':'播放';
}
function select(name){
 scene=name;time=0;document.querySelector('#timeline').max=durations[scene];
 for(const id of ['map','battle'])document.querySelector('#'+id).setAttribute('aria-pressed',String(id===scene));
 document.querySelector('#intent').textContent=scene==='map'?'看路线、迷雾和追兵能否在空间上说明局势。背景负责世界感，动画负责把注意力交给下一件重要的事。':'看录制与复演能否形成视觉因果。轻击和终结共享一套语言，用不同的力度与停顿分出层次。';
 document.querySelector('#steps').replaceChildren(...notes[scene].map(n=>{const b=document.createElement('button');b.textContent=n[1].split(' / ')[1];b.onclick=()=>{time=n[0];playing=true;last=performance.now();};return b;}));sync();
}
document.querySelector('#map').onclick=()=>select('map');document.querySelector('#battle').onclick=()=>select('battle');
document.querySelector('#play').onclick=()=>{playing=!playing;last=performance.now();sync();};
document.querySelector('#restart').onclick=()=>{time=0;playing=true;last=performance.now();};
document.querySelector('#timeline').oninput=e=>{time=Number(e.target.value);playing=false;sync();};
document.querySelector('#reduced').checked=reduced;
document.querySelector('#reduced').onchange=e=>{reduced=e.target.checked;};
document.addEventListener('visibilitychange',()=>{last=performance.now();});
document.querySelector('#export').onclick=()=>{
 if(!ready||recording)return;
 const button=document.querySelector('#export');
 if(!canvas.captureStream||typeof MediaRecorder==='undefined'){button.textContent='当前浏览器不支持导出';return;}
 const mime=['video/webm;codecs=vp9','video/webm;codecs=vp8','video/mp4'].find(m=>MediaRecorder.isTypeSupported(m));
 if(!mime){button.textContent='当前浏览器无可用编码器';return;}
 const stream=canvas.captureStream(30), chunks=[], name=scene;
 let recorder;
 try{recorder=new MediaRecorder(stream,{mimeType:mime,videoBitsPerSecond:6000000});}
 catch(e){stream.getTracks().forEach(t=>t.stop());button.textContent='无法启动视频编码';return;}
 document.querySelectorAll('button,input').forEach(e=>e.disabled=true);
 recorder.ondataavailable=e=>{if(e.data.size)chunks.push(e.data);};
 recorder.onstop=()=>{
  stream.getTracks().forEach(t=>t.stop());recording=null;playing=false;
  document.querySelectorAll('button,input').forEach(e=>e.disabled=false);button.textContent='导出本段视频';
  const url=URL.createObjectURL(new Blob(chunks,{type:mime})),a=document.createElement('a');a.href=url;a.download=`paper-echo-${name}.${mime.includes('mp4')?'mp4':'webm'}`;a.click();setTimeout(()=>URL.revokeObjectURL(url),60000);
 };
 time=0;playing=true;last=performance.now();sync();recording=recorder;recorder.start();button.textContent='正在录制…请保持页面可见';
};
function frame(now){
 if(ready){
  if(playing&&!document.hidden){
   // An input callback can reset last after the pending frame timestamp was captured.
   time+=Math.max(0,Math.min(.1,(now-last)/1000));
   if(time>=durations[scene]){if(recording){time=durations[scene];playing=false;recording.stop();}else time%=durations[scene];}
  }
  sync();
 }
 last=now;requestAnimationFrame(frame);
}
async function start(){
 try{
  await Promise.all(Object.entries({map:'archive-map.png',hero:'../../../assets/sprites/paper/paper_mimo.png',enemy:'../../../assets/sprites/paper/paper_executor.png'}).map(async([k,src])=>{const im=new Image();im.src=src;await im.decode();images[k]=im;}));
  await document.fonts.load('18px Wenkai');ready=true;document.querySelector('.stage').classList.add('ready');select('map');playing=!reduced;requestAnimationFrame(frame);
 }catch(e){document.querySelector('#loading').textContent='素材加载失败：请从项目根目录启动本地服务器。';console.error(e);}
}
start();
