'use strict';
const $ = id => document.getElementById(id);
let data, floor, renderId=0;
const kindNames={start:'起点',empty:'可停留路口',event:'事件',battle:'普通战斗',supply:'补给',exit:'升降/出口',winch:'机关',rest:'休息',boss:'Boss',elite:'可选精英',merchant:'商人'};
function neighbors(id){
  return floor.edges.filter(e => (!e.gate || $('gate').checked) && (e.a===id||e.b===id)).map(e=>e.a===id?e.b:e.a);
}
function describe(id){
  const n=floor.nodes.find(v=>v.id===id);
  document.querySelectorAll('.node').forEach(el=>el.classList.toggle('selected',el.dataset.id===id));
  $('node-title').textContent=n.id+' · '+n.label+' / '+kindNames[n.kind];
  const gates=floor.edges.filter(e=>e.gate&&(e.a===id||e.b===id));
  $('detail').textContent=(n.reward||'连接路线，可原路返回；不触发事件或奖励。')+
    ' 当前连接：'+neighbors(id).join('、')+'。'+
    (gates.length&&!$('gate').checked?' 含尚未开启的桥梁。':'')+
    (n.requires_cleared?' 领取条件：先击败 '+n.requires_cleared+'，从另一侧进入也不能绕过条件。':'');
}
function preview(example){
  const group=document.querySelector('#route-preview');
  group.replaceChildren();
  if((example.requires||example.opens_during_route)&&!$('gate').checked){$('route-status').textContent='该路线经过绞盘并使用开桥后的连接。请开启上方演示开关，再查看完整步行预算。';return;}
  const points=example.path.map(id=>floor.nodes.find(n=>n.id===id));
  for(let i=1;i<points.length;i++){
    if(!neighbors(points[i-1].id).includes(points[i].id)) throw Error('Invalid preview edge');
  }
  const NS='http://www.w3.org/2000/svg';
  const line=document.createElementNS(NS,'polyline');
  line.setAttribute('points',points.map(n=>n.x+','+n.y).join(' '));
  line.setAttribute('fill','none');line.setAttribute('stroke','#c08738');line.setAttribute('stroke-width','4');
  group.appendChild(line);
  const visits=new Map();
  points.slice(1).forEach((n,i)=>{if(!visits.has(n.id))visits.set(n.id,{node:n,steps:[]});visits.get(n.id).steps.push(i+1);});
  visits.forEach(({node:n,steps})=>{
    const label=steps.join('/'), width=Math.max(16,label.length*7+6);
    const dot=document.createElementNS(NS,'rect');dot.setAttribute('x',n.x+23-width/2);dot.setAttribute('y',n.y-40);dot.setAttribute('width',width);dot.setAttribute('height','16');dot.setAttribute('fill','#263e50');
    const text=document.createElementNS(NS,'text');text.setAttribute('x',n.x+23);text.setAttribute('y',n.y-28);text.setAttribute('fill','#fff');text.setAttribute('font-size','11');text.setAttribute('text-anchor','middle');text.textContent=label;
    group.append(dot,text);
  });
  const steps=example.path.length-1, cost=example.wind?data.action_points.wind_ticket_cost:steps*data.action_points.walk_cost;
  $('route-status').textContent=example.name+'：'+example.path.join(' → ')+'；'+steps+' 条边，本段消耗 '+cost+' 行动点'+(example.wind?' + 1 张风行券；在补给处停下。':'。')+(cost>floor.ap_budget?' 超出本层初始预算 '+(cost-floor.ap_budget)+' 点，不能按此路线一次全清。':'')+' 此处仅计算费用，不实际扣除。';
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
  const junctions=floor.nodes.filter(n=>n.kind==='empty').length;
  $('stats').textContent=floor.nodes.length+' 个节点'+(junctions?'（含 '+junctions+' 个纯连接点）':'')+' / 入层 '+floor.ap_budget+' 行动点 / 最短上行 '+floor.expected.shortest_exit_steps+' 步 / 可另花 '+(floor.ap_budget-floor.expected.shortest_exit_steps)+' 点探索。全清需 '+floor.expected.cover_all_steps+' 步，应选择部分地点；每层重新补满，不跨层累计。';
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
