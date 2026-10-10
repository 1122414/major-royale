'use strict';
const $ = id => document.getElementById(id);
let data, floor, renderId=0;
const kindNames={start:'起点',empty:'连接点',event:'事件',battle:'普通战斗',supply:'补给',exit:'升降/出口',winch:'机关',rest:'休息',boss:'Boss',elite:'可选精英',merchant:'商人'};
function neighbors(id){
  return floor.edges.filter(e => (!e.gate || $('gate').checked) && (e.a===id||e.b===id)).map(e=>e.a===id?e.b:e.a);
}
function describe(id){
  const n=floor.nodes.find(v=>v.id===id);
  document.querySelectorAll('.node').forEach(el=>el.classList.toggle('selected',el.dataset.id===id));
  $('node-title').textContent=n.id+' · '+n.label+' / '+kindNames[n.kind];
  const gates=floor.edges.filter(e=>e.gate&&(e.a===id||e.b===id));
  $('detail').textContent=(n.reward||'无一次性奖励，可原路返回。')+
    ' 当前连接：'+neighbors(id).join('、')+'。'+
    (gates.length&&!$('gate').checked?' 含尚未开启的桥梁。':'')+
    (n.requires_cleared?' 领取条件：先击败 '+n.requires_cleared+'，从另一侧进入也不能绕过条件。':'');
}
function preview(example){
  const group=document.querySelector('#route-preview');
  group.replaceChildren();
  if(example.requires&&!$('gate').checked){$('route-status').textContent='该路线需要先操作绞盘。请开启上方演示开关。';return;}
  const points=example.path.map(id=>floor.nodes.find(n=>n.id===id));
  for(let i=1;i<points.length;i++){
    if(!neighbors(points[i-1].id).includes(points[i].id)) throw Error('Invalid preview edge');
  }
  const NS='http://www.w3.org/2000/svg';
  const line=document.createElementNS(NS,'polyline');
  line.setAttribute('points',points.map(n=>n.x+','+n.y).join(' '));
  line.setAttribute('fill','none');line.setAttribute('stroke','#c08738');line.setAttribute('stroke-width','4');
  group.appendChild(line);
  points.slice(1).forEach((n,i)=>{
    const dot=document.createElementNS(NS,'circle');dot.setAttribute('cx',n.x+23);dot.setAttribute('cy',n.y-25);dot.setAttribute('r','10');dot.setAttribute('fill','#263e50');
    const text=document.createElementNS(NS,'text');text.setAttribute('x',n.x+23);text.setAttribute('y',n.y-21);text.setAttribute('fill','#fff');text.setAttribute('font-size','11');text.setAttribute('text-anchor','middle');text.textContent=i+1;
    group.append(dot,text);
  });
  $('route-status').textContent=example.name+'：'+example.path.join(' → ')+'；'+(example.path.length-1)+' 条边。'+(example.wind?'风行券示例：只到补给处停下，不自动经过事件。':'');
}
async function selectFloor(id){
  const request=++renderId;
  const next=data.floors.find(f=>f.id===id);
  const response=await fetch('graphs/floor-'+String(id).padStart(2,'0')+'.svg');
  if(!response.ok) throw Error('地图图形读取失败');
  const svg=(await response.text()).replaceAll('../assets/','assets/');
  if(request!==renderId)return;
  floor=next;$('map').innerHTML=svg;$('gate').checked=false;$('map').classList.remove('open');
  $('gate-control').hidden=!floor.gates;
  $('title').textContent='第 '+id+' 层 · '+floor.name;$('lesson').textContent=floor.lesson;
  $('stats').textContent=floor.nodes.length+' 个节点 / '+floor.expected.edges_closed+' 条初始连接 / '+floor.expected.cycles_closed+' 个初始独立回路'+(floor.gates?' / 开桥后 '+floor.expected.cycles_open+' 个回路':'');
  document.querySelectorAll('#tabs button').forEach(b=>b.classList.toggle('active',Number(b.dataset.floor)===id));
  $('samples').replaceChildren();
  const examples=[...floor.examples];
  if(floor.wind_example)examples.push({name:'风行券：沿路移动 2 步',path:floor.wind_example,wind:true});
  examples.forEach(example=>{const b=document.createElement('button');b.textContent=example.name;b.onclick=()=>preview(example);$('samples').appendChild(b);});
  document.querySelectorAll('.node').forEach(n=>{
    n.onclick=()=>describe(n.dataset.id);
    n.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();describe(n.dataset.id);}};
  });
  $('route-status').textContent='';describe(floor.start);
}
$('clean').onchange=()=> $('map').classList.toggle('clean',$('clean').checked);
$('gate').onchange=()=>{$('map').classList.toggle('open',$('gate').checked);document.querySelector('#route-preview').replaceChildren();$('route-status').textContent=$('gate').checked?'K—D 已开启：6 步绕路缩短为 1 步连接。':'K—D 尚未开启；普通主路仍可到出口。';describe('Q');};
(async()=>{
  const r=await fetch('sky-city-layouts.json');if(!r.ok)throw Error('楼层数据读取失败');data=await r.json();
  data.floors.forEach(f=>{const b=document.createElement('button');b.textContent=f.id+'F · '+f.name;b.dataset.floor=f.id;b.onclick=()=>selectFloor(f.id).catch(showError);$('tabs').appendChild(b);});
  await selectFloor(1);
})().catch(showError);
function showError(error){$('title').textContent='预览未加载';$('detail').textContent=error.message+'。请通过本地 HTTP 服务打开，不能用 file:// 读取数据。';}
