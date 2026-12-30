'use strict';
const $=id=>document.getElementById(id);
const draw={
 plus:'M12 5v14M5 12h14',close:'M6 6l12 12M6 18 18 6',right:'m9 5 7 7-7 7',check:'m4 12 5 5L20 6',
 clock:'M21 12a9 9 0 1 0-18 0 9 9 0 0 0 18 0M12 7v5l4 2',
 record:'M3 5v5h5M3 10a9 9 0 1 1 2 8M12 7v5l3 2',
 bell:'M5 10a7 7 0 1 1 14 0q0 5 2 7H3q2-2 2-7ZM10 20q2 3 4 0M12 1.5V3',
 settings:'M10.6 2.4h2.8l.7 2a8 8 0 0 1 2.53 1.46l2.08-.4 2.1 3.64l-1.4 1.61a8 8 0 0 1 0 2.58l1.4 1.61-2.1 3.64-2.08-.4a8 8 0 0 1-2.53 1.46l-.7 2h-2.8l-.7-2a8 8 0 0 1-2.53-1.46l-2.08.4-2.1-3.64 1.4-1.61a8 8 0 0 1 0-2.58L3.19 9.1l2.1-3.64 2.08.4A8 8 0 0 1 9.9 4.4ZM15.35 12a3.35 3.35 0 1 1-6.7 0 3.35 3.35 0 0 1 6.7 0',
 info:'M21 12a9 9 0 1 0-18 0 9 9 0 0 0 18 0M12 7v6m0 3v.4',
 edit:'m4 16 12-12q1-1 2 0l2 2q1 1 0 2L8 20l-5 1ZM14 6l4 4',
 pill:'M4 13 13 4a5 5 0 0 1 7 7L11 20a5 5 0 0 1-7-7ZM8.5 8.5l7 7',
 trash:'M3 6h18M9 6V3h6v3M5 7l1 14h12l1-14M10 10v7m4-7v7'
};
const icon=(name,size=20)=>'<svg aria-hidden="true" viewBox="0 0 24 24" width="'+size+'" height="'+size+'" stroke="currentColor" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round" fill="none"><path d="'+draw[name]+'"/></svg>';
function illustration(empty) {
 return "<svg xmlns=\"http://www.w3.org/2000/svg\" class=\"illus\" aria-hidden=\"true\" viewBox=\"13 13 82 82\"><defs><linearGradient id=\"med1\" gradientUnits=\"userSpaceOnUse\" x1=\"-14.7\" y1=\"-16\" x2=\"14.7\" y2=\"-13\"><stop offset=\"0\" stop-color=\"#C4E5FF\"/><stop offset=\"0.14\" stop-color=\"#F7FCFF\"/><stop offset=\"0.33\" stop-color=\"#FFFFFF\"/><stop offset=\"0.56\" stop-color=\"#F9FCFF\"/><stop offset=\"0.8\" stop-color=\"#D5E9FF\"/><stop offset=\"1\" stop-color=\"#94BAF1\"/></linearGradient><radialGradient id=\"med2\" gradientUnits=\"userSpaceOnUse\" cx=\"3\" cy=\"-7\" r=\"23\"><stop offset=\"0\" stop-color=\"#FFFFFF\" stop-opacity=\"0\"/><stop offset=\"0.64\" stop-color=\"#FFFFFF\" stop-opacity=\"0\"/><stop offset=\"1\" stop-color=\"#FFFFFF\" stop-opacity=\"0.5569\"/></radialGradient><linearGradient id=\"med3\" gradientUnits=\"userSpaceOnUse\" x1=\"12\" y1=\"-24\" x2=\"11\" y2=\"-1\"><stop offset=\"0\" stop-color=\"#6988C0\" stop-opacity=\"0\"/><stop offset=\"1\" stop-color=\"#90B5F3\" stop-opacity=\"0.3137\"/></linearGradient><linearGradient id=\"med4\" gradientUnits=\"userSpaceOnUse\" x1=\"-14.7\" y1=\"9\" x2=\"14.7\" y2=\"10\"><stop offset=\"0\" stop-color=\"#44D6CC\"/><stop offset=\"0.12\" stop-color=\"#78F4D7\"/><stop offset=\"0.28\" stop-color=\"#97FFE1\"/><stop offset=\"0.48\" stop-color=\"#54F0CB\"/><stop offset=\"0.78\" stop-color=\"#14CCB7\"/><stop offset=\"1\" stop-color=\"#00A2AF\"/></linearGradient><radialGradient id=\"med5\" gradientUnits=\"userSpaceOnUse\" cx=\"-3.5\" cy=\"9.5\" r=\"21\"><stop offset=\"0\" stop-color=\"#00719B\" stop-opacity=\"0\"/><stop offset=\"0.5\" stop-color=\"#00719B\" stop-opacity=\"0\"/><stop offset=\"0.88\" stop-color=\"#00719B\" stop-opacity=\"0.4118\"/><stop offset=\"1\" stop-color=\"#00719B\" stop-opacity=\"0.7529\"/></radialGradient><linearGradient id=\"med6\" gradientUnits=\"userSpaceOnUse\" x1=\"-8\" y1=\"29\" x2=\"14\" y2=\"13\"><stop offset=\"0\" stop-color=\"#0078A0\" stop-opacity=\"0.3922\"/><stop offset=\"1\" stop-color=\"#0078A0\" stop-opacity=\"0.0627\"/></linearGradient></defs>"+
 (empty?"<circle cx=\"54\" cy=\"54\" r=\"38\" fill=\"#E0EEFF\"/><circle cx=\"54\" cy=\"54\" r=\"33\" fill=\"#C6E0FF\"/>":'')+
 "<g transform=\"translate(55.05 57) rotate(42) scale(1)\"><path d=\"M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"none\" stroke=\"#00357D\" stroke-width=\"6\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.037\"/><path d=\"M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"none\" stroke=\"#00357D\" stroke-width=\"3.45\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.041\"/><path d=\"M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"none\" stroke=\"#00357D\" stroke-width=\"1.85\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.06\"/><path d=\"M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"#00307E\" opacity=\"0.16\"/></g><g transform=\"translate(54 54) rotate(42) scale(1)\"><path d=\"M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"url(#med1)\"/><path d=\"M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"url(#med2)\"/><path d=\"M3.4 -27.95C9.8 -26.6 14.7 -20.96 14.7 -13.7V-1.25L10.75 -.1V-13.7C10.75 -20.6 8.25 -25.5 3.4 -27.95Z\" fill=\"url(#med3)\"/><path d=\"M-14.7 -1.5C-11.2 1.15 10.8 1.15 14.7 -1.5V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"url(#med4)\"/><path d=\"M-14.7 -1.5C-11.2 1.15 10.8 1.15 14.7 -1.5V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z\" fill=\"url(#med5)\"/><path d=\"M-14.7 11.4V13.7C-14.7 21.82 -8.12 28.4 0 28.4C8.12 28.4 14.7 21.82 14.7 13.7V2.5C13.5 18.9 7.2 25.95 -.8 26.35C-8.5 26.75 -13.9 20.7 -14.7 11.4Z\" fill=\"url(#med6)\"/><path d=\"M-14.44 -1.7C-10.2 .93 10.2 .93 14.44 -1.7\" fill=\"none\" stroke=\"#076B9D\" stroke-width=\"0.9\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.29\"/><path d=\"M-13.6 -2.03C-8.45 .02 8.45 .02 13.6 -2.03\" fill=\"none\" stroke=\"#FFFFFF\" stroke-width=\"0.7\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.86\"/><path d=\"M-10.8 -12.6C-10.8 -19.9 -7.45 -23.42 -2.15 -24.35\" fill=\"none\" stroke=\"#FFFFFF\" stroke-width=\"2.65\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.95\"/><path d=\"M-10.35 4.15V12.55\" fill=\"none\" stroke=\"#FFFFFF\" stroke-width=\"2.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.77\"/><path d=\"M -8.89 16.6 C -8.89 17.2241 -9.3959 17.73 -10.02 17.73 C -10.6441 17.73 -11.15 17.2241 -11.15 16.6 C -11.15 15.9759 -10.6441 15.47 -10.02 15.47 C -9.3959 15.47 -8.89 15.9759 -8.89 16.6 Z\" fill=\"#FFFFFF\" opacity=\"0.57\"/><path d=\"M-14.15 -4.7V-14.15C-14.15 -22.11 -7.42 -27.9 0 -27.9C4.7 -27.9 8.2 -25.91 10.65 -23.1\" fill=\"none\" stroke=\"#FFFFFF\" stroke-width=\"0.65\" stroke-linecap=\"round\" stroke-linejoin=\"round\" opacity=\"0.77\"/></g><g transform=\"translate(35 35) rotate(0) scale(0.82)\"><path d=\"M0 -5.5C.85 -1.95 1.85 -1 5.35 -.25Q6.3 0 5.35 .25C1.85 1 .85 1.95 0 5.5Q-.25 6.3 -.5 5.5C-1.35 1.95 -2.35 1 -5.85 .25Q-6.8 0 -5.85 -.25C-2.35 -1 -1.35 -1.95 -.5 -5.5Q-.25 -6.3 0 -5.5Z\" fill=\"#FFFFFF\" opacity=\"0.97\"/></g></svg>";
}
const tap=(a,id='')=>' data-action="'+a+'" data-id="'+id+'"';
const pad=n=>String(n).padStart(2,'0');
const hm=m=>pad(Math.floor(m/60))+':'+pad(m%60);
const time=t=>{const d=new Date(t);return pad(d.getHours())+':'+pad(d.getMinutes());};
const iso=d=>[d.getFullYear(),pad(d.getMonth()+1),pad(d.getDate())].join('-');
const dayLabel=t=>{const d=new Date(t),tomorrow=new Date();tomorrow.setDate(tomorrow.getDate()+1);return iso(d)===s.date?'今天':iso(d)===iso(tomorrow)?'明天':(d.getMonth()+1)+'月'+d.getDate()+'日';};
const esc=str=>String(str||'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function send(op,fields={}) {
 if(!window.Medication||typeof window.Medication.post!=='function'){
  toast('暂时无法连接到应用，请重新打开药时');return;
 }
 window.Medication.post(JSON.stringify(Object.assign({op},fields)));
}
const week=['一','二','三','四','五','六','日'];
const dateText=()=>{const d=new Date();return (d.getMonth()+1)+'月'+d.getDate()+'日 周'+week[(d.getDay()+6)%7];};
const repeat=p=>p.days===0?p.date:p.days===127?'每天':'每周'+week.filter((_,i)=>p.days&(1<<i)).join('、');
const ofKey=k=>s.history.concat(s.today,s.pending).find(e=>e.key===k);
const ofId=id=>s.items.find(p=>p.id===id);
const sub=t=>'<span class="sub">'+esc(t)+'</span>';
const stockLeft=p=>(p.box.match(/0/g)||[]).length;
const hasBoard=p=>!!(p&&p.box&&p.box.length);
function stockTag(p) {
 if(!hasBoard(p))return '';
 const left=stockLeft(p);
 return '<span class="stockTag'+(left?'':' zero')+'">余 '+left+' 颗</span>';
}
const action=(title,a,k='',cls='primary')=>'<button class="'+cls+'"'+tap(a,k)+'>'+title+'</button>';
const toggle=on=>'<span class="switch '+(on?'on':'')+'"></span>';
let s,tab='today',draft=null,mode='',timer=null,slot=-1,activeKey='',backTo='',reviewKeys=[],lastMinute=0,lastTest=0;
const pages=new Map();
let boxForm=null,gesture=null,suppress=null;
let pendingPanel='';
// Some WebViews recognize gap in a grid but ignore it in a flexbox.
function checkSpacing(){
 const probe=document.createElement('div');
 probe.style.cssText='display:flex;flex-direction:column;row-gap:1px;position:absolute;visibility:hidden';
 probe.appendChild(document.createElement('div'));probe.appendChild(document.createElement('div'));
 document.body.appendChild(probe);
 if(probe.scrollHeight<1)document.documentElement.classList.add('no-flex-gap');
 probe.remove();
}
checkSpacing();
$('history').innerHTML=icon('record',19)+'记录';
$('settings').innerHTML=icon('settings',22);
$('add').innerHTML=icon('plus',23)+'添加提醒';
function toast(text) {
 if(!text)return;
 clearTimeout(timer);$('toast').textContent=text;$('toast').classList.add('show');
 timer=setTimeout(()=>$('toast').classList.remove('show'),2700);
}
function nextEvent() {
 const options=s.items.filter(p=>p.enabled&&p.next>0).map(p=>({at:p.next,name:p.name}));
 s.pending.forEach(d=>options.push({at:d.snooze,name:d.name}));
 if(!options.length)return null;
 options.sort((a,b)=>a.at-b.at);
 const at=options[0].at,all=options.filter(o=>o.at===at);
 return {at,label:all.length>1?all[0].name+' 等 '+all.length+' 项':all[0].name};
}
function warn(text,a='settings',cls='') {
 return '<button class="warning '+cls+'"'+tap(a)+'>'+icon(cls?'bell':'info',19)+'<span class="grow">'+text+'</span>'+icon('right',17)+'</button>';
}
function notices() {
 let html='';
 const p=s.status;
 if(s.active)html+=warn('闹钟正在响铃，点此查看','ring','blue');
 if(s.testAt)html+=warn('<span id="left"></span>　取消试响','cancelTest','blue');
 if(!s.items.some(p=>p.enabled)&&!s.pending.length&&!s.testAt)return html;
 if(!p.post||!p.channel)html+=warn('通知已关闭，请检查提醒权限');
 else if(!p.exact||!s.scheduled)html+=warn('未能设置精确闹钟，请检查权限');
 else if(!p.volume)html+=warn('闹钟音量为零，点此检查');
 else if(!p.full||!p.high)html+=warn('锁屏可能仅显示通知，点此检查');
 return html;
}
function banner(next) {
 const valid=s.scheduled&&s.status.exact&&s.status.post&&s.status.channel;
 const has=next&&valid;
 const title=has?time(next.at):next?'请检查设置':'暂无安排';
 const subtitle=has?next.label:next?'闹钟权限或排程异常':'没有待响铃的计划';
 return '<div class="hero"><div class="arc"></div>'+illustration(false)+
 '<div class="heroLabel">'+icon('bell',18)+'下一次提醒'+(has?'<span class="date">'+dayLabel(next.at)+'</span>':'')+'</div>'+
 '<div class="heroTime '+(has?'':'none')+'">'+title+'</div><div class="heroName cut">'+esc(subtitle)+'</div></div>';
}
function schedule(d,next) {
 const due=!!s.history.find(x=>x.key===d.key)||d.snooze>0||d.when<=Date.now();
 const taken=d.recorded>0;
 const upcoming=next&&next.at===d.when;
 let status,info=d.note;
 if(taken) {info='记录于 '+(iso(new Date(d.recorded))===d.date?'':dayLabel(d.recorded)+' ')+time(d.recorded);status='<span class="tag ok">'+icon('check',15)+'已服</span>';}
 else if(d.snooze){info=time(d.snooze)+' 再提醒';status='<span class="tag next">已推迟</span>';}
 else if(due){status='<span class="tiny flex">确认已服</span>';}
 else status='<span class="tag '+(upcoming?'next':'')+'">'+(upcoming?'下一次':'未到时')+'</span>';
 const op=due||taken?'detail':'edit';
 return '<button class="item row '+(taken?'taken':due?'wait':'')+'" style="width:100%;justify-content:flex-start"'+tap(op,op==='edit'?d.plan:d.key)+'>'+
 '<span class="when">'+hm(d.minute)+(d.date!==s.date?'<small>'+esc(d.date.slice(5))+'</small>':'')+'</span>'+
 '<span class="grow"><h3 class="wrap">'+esc(d.name)+stockTag(ofId(d.plan))+'</h3>'+(info?sub(info):'')+'</span>'+status+'</button>';
}
function planRow(p) {
 if(!p.times.length)return '<div class="item"><button class="grow"'+tap('edit',p.id)+'><h3 class="wrap">'+esc(p.name)+stockTag(p)+'</h3>'+sub('仅药板')+'</button>'+action('设置提醒','edit',p.id,'tiny soft')+'</div>';
 return '<div class="item"><button class="grow"'+tap('edit',p.id)+'><h3 class="wrap">'+esc(p.name)+stockTag(p)+'</h3>'+
 sub(repeat(p)+' · '+p.times.map(hm).join('、'))+(p.note?sub(p.note):'')+'</button>'+
 '<button class="toggle" role="switch" aria-checked="'+p.enabled+'" aria-label="'+esc(p.name)+'提醒"'+tap('toggle',p.id)+'>'+toggle(p.enabled)+'</button></div>';
}
function boardRow(p) {
 const total=(p.box||'').length;
 const title='<div class="grow"><h3 class="wrap">'+esc(p.name)+'</h3>'+
    sub(p.times.length?p.times.map(hm).join('、')+(p.enabled?'':' · 已暂停'):'仅药板')+'</div>';
 if(!total)return '<div class="board unset between">'+title+action('设置颗数','boardForm',p.id,'tiny soft')+'</div>';
 const left=stockLeft(p),last=Math.floor((total-1)/10);
 const page=Math.min(last,Math.max(0,pages.get(p.id)||0)),start=page*10,end=Math.min(total,start+10);
 let cells='';
 for(let i=start;i<end;i++){
   const marked=p.box[i]==='1';
   cells+='<button type="button" class="cell"'+tap('pill',p.id)+' data-number="'+(i+1)+'" data-version="'+p.boxVersion+
     '" aria-pressed="'+marked+'" aria-label="'+esc(p.name)+' 第 '+(i+1)+' 颗，'+(marked?'已划掉，点按恢复':'未划，点按划掉')+'">'+
     '<span class="socket"><span class="tablet"></span><i></i></span><span class="num">'+(i+1)+'</span></button>';
 }
 const nav=last?'<div class="pageBtns">'+
    '<button aria-label="上一板"'+tap('prevBoard',p.id)+(page===0?' disabled':'')+'>'+icon('right',17)+'</button>'+
    '<span>'+(page+1)+' / '+(last+1)+'</span><button aria-label="下一板"'+tap('nextBoard',p.id)+(page===last?' disabled':'')+'>'+icon('right',17)+'</button></div>':
    '<small>已划掉 '+(total-left)+' 颗</small>';
 return '<article class="board"><div class="between">'+title+
    '<div class="remaining'+(left?'':' zero')+'">剩 <b>'+left+'</b> / '+total+' 颗</div></div>'+
    '<div class="blister">'+cells+'</div><div class="between boardFoot">'+nav+
    action(icon('edit',15)+'调整药板','boardForm',p.id,'textbutton')+'</div></article>';
}
function stockView() {
 if(!s.items.length)return '<div class="empty first">'+illustration(true)+'<h2>添加第一块药板</h2><p>填写药名和现有颗数<br>每颗都可以单独划掉或恢复</p></div>';
 return '<div class="boardTip">'+icon('pill',19)+'<span>点一下或横划一颗药片即可划掉，再点恢复。服药记录不会改变药量。</span></div>'+s.items.map(boardRow).join('');
}
function paint(reset=false) {
 const y=reset?0:$('main').scrollTop;
 const next=nextEvent(), stock=tab==='stock';
 const first=!s.today.length&&!s.items.some(p=>p.times.length);
 const tabs='<div class="tabs">'+[['today','今天'],['plans','全部计划'],['stock','剩余药量']].map(([k,title])=>action(title,'tab',k,tab===k?'current':'')).join('')+'<small>'+dateText()+'</small></div>';
 let body='';
 if(stock)body=stockView();
 else if(first&&(tab==='today'||!s.items.length))body='<div class="empty first">'+illustration(true)+'<h2>还没有服药提醒</h2><p>添加药名和服药时间<br>同一种药可以设置多个时间</p>'+(s.testAt?'':action(icon('bell',18)+'10 秒试响','test','','textbutton'))+'</div>';
 else {
   const rows=tab==='today'?s.today.map(d=>schedule(d,next)).join(''):s.items.map(planRow).join('');
   body=rows?'<div class="group">'+rows+'</div>':'<div class="empty">'+icon('clock',30)+'<p>'+(tab==='today'?'今天没有其他服药安排':'暂无计划')+'</p></div>';
 }
 $('main').innerHTML=notices()+(!stock&&!first?banner(next):'')+tabs+body;
 $('add').dataset.action=stock?'newBoard':'add';
 $('add').innerHTML=icon('plus',23)+(stock?'添加药板':'添加提醒');
 $('main').scrollTop=y;updateTimer();
}
function updateTimer(){
 if(!s)return;
 if(s.testAt){
  const seconds=Math.ceil((s.testAt-Date.now())/1000);
  if($('left'))$('left').textContent=seconds>0?seconds+' 秒后试响':'等待响铃';
  if(seconds<=0&&lastTest!==s.testAt){lastTest=s.testAt;setTimeout(()=>send('refresh'),900);}
 }
}
function openModal(key,title,body,keep=false) {
 const y=keep?$('sheet').scrollTop:0;mode=key;
 $('sheet').classList.toggle('show',!keep);
 $('sheet').innerHTML='<div class="between top"><h2>'+title+'</h2><button class="x" aria-label="返回"'+tap('back')+'>'+icon('close',20)+'</button></div>'+body;
 $('app').setAttribute('aria-hidden','true');$('back').hidden=false;$('sheet').scrollTop=y;
}
function closeModal(){
 $('back').hidden=true;$('sheet').innerHTML='';$('app').removeAttribute('aria-hidden');mode='';backTo='';draft=null;
}
function choice(title,key,val,on) {
 return '<button class="choice '+(on?'on':'')+'" aria-pressed="'+on+'"'+tap(key,val)+'>'+title+'</button>';
}
function quantityField(value,label,optional=false) {
 return '<label class="field" for="quantity">'+label+(optional?'<small>选填</small>':'')+'</label>'+
  '<div class="qty"><input id="quantity" type="text" inputmode="numeric" autocomplete="off" maxlength="4" placeholder="输入颗数" value="'+esc(value)+'"><span>颗</span></div>';
}
const validQuantity=v=>/^[0-9]{1,4}$/.test(v)&&Number(v)>0;
function openBoard(p){
 boxForm={id:p?p.id:-1,version:p?p.boxVersion:0,existing:hasBoard(p),name:p?p.name:'',quantity:'',kind:hasBoard(p)?'extendBoard':p?'replaceBoard':'addBoard'};
 editBoard();
}
function editBoard(keep=false){
 const b=boxForm,adding=b.id===-1;
 const body=(adding?'<label class="field" for="boxName">药名</label><input type="text" maxlength="60" id="boxName" placeholder="输入药品名称" autocomplete="off" value="'+esc(b.name)+'">':
   '<div class="detail"><b class="wrap">'+esc(b.name)+'</b>'+(b.existing?sub('当前剩余 '+stockLeft(ofId(b.id))+' 颗'):'')+'</div>')+
   (b.existing?'<div class="choices">'+choice('补充药片','boardKind','extendBoard',b.kind==='extendBoard')+choice('重新设置','boardKind','replaceBoard',b.kind==='replaceBoard')+'</div>':'')+
   quantityField(b.quantity,b.kind==='extendBoard'?'新增颗数':'现有颗数')+
   '<div class="quick">'+[6,10,12,20,30].map(n=>action(n+' 颗','qty',n,'choice')).join('')+'</div>'+
   '<p class="hint">'+(adding?'只添加药板，不设置闹钟。':!b.existing?'从当前数量开始，点按单颗药片手动划掉。':b.kind==='extendBoard'?'在原有药板后面追加，保留每一颗的划痕。':'用新颗数替换整块药板，清空原有划痕。')+'</p>'+
   action(b.existing&&b.kind==='replaceBoard'?'重新设置药板':'保存药板','saveBoard')+
   (b.existing?action(icon('trash',17)+'移除药板','askRemoveBoard','','danger'):'');
 openModal('boardForm',adding?'添加药板':b.existing?'调整药板':'设置颗数',body,keep);
}
function submitBoard(){
 const b=boxForm;
 if(!b.name.trim()){toast('请填写药名');$('boxName').focus();return;}
 if(!validQuantity(b.quantity)){toast('请输入 1 至 9999 之间的整数');$('quantity').focus();return;}
 if(b.kind==='extendBoard'&&Number(b.quantity)+ofId(b.id).box.length>9999){toast('药板总数不能超过 9999 颗');return;}
 if(b.existing&&b.kind==='replaceBoard'&&mode!=='resetBoard'){
  openModal('resetBoard','重新设置药板？','<p class="wrap">「'+esc(b.name)+'」将换成 '+Number(b.quantity)+' 颗未划掉的药片。原有划痕会清空，提醒和记录保留。</p>'+action('确认重设','saveBoard')+action('返回','back','','mutedButton'));
  return;
 }
 pages.set(b.id,b.kind==='extendBoard'?Math.floor(ofId(b.id).box.length/10):0);
 send(b.kind,{id:b.id,name:b.name.trim(),quantity:Number(b.quantity),version:b.version});
}
function editor(keep=false) {
 const p=draft;
 const times=p.times.map((m,i)=>'<div class="timechip"><button'+tap('clock',i)+'>'+hm(m)+'</button><button aria-label="移除此时间"'+tap('remove',i)+'>'+icon('close',17)+'</button></div>').join('');
 const repeatUI=choice('每天','frequency','daily',p.freq==='daily')+choice('指定星期','frequency','weekly',p.freq==='weekly')+choice('仅一天','frequency','once',p.freq==='once');
 const more=p.freq==='weekly'?'<div class="choices week">'+week.map((day,i)=>choice(day,'weekday',i,!!(p.days&(1<<i)))).join('')+'</div>':
 p.freq==='once'?action(icon('clock',17)+esc(p.date)+icon('right',16),'calendar','','oneDay'):'';
 const body='<label class="field" for="name">药名</label><input type="text" id="name" maxlength="60" autocomplete="off" placeholder="输入药品名称" value="'+esc(p.name)+'">'+
 '<label class="field" for="note">用量或备注<small>选填</small></label><input id="note" type="text" maxlength="120" autocomplete="off" placeholder="按处方或说明书填写" value="'+esc(p.note)+'">'+
 (hasBoard(p)?'<p class="hint">药板剩余 '+stockLeft(p)+' 颗，可在「剩余药量」中手动划掉。</p>':
  quantityField(p.quantity,'现有药片',true)+'<p class="hint">填入现有颗数即可创建药板，服药后手动划掉。</p>')+
 '<div class="field">提醒时间</div><div class="times">'+times+action(icon('plus',18)+(times?'再加时间':'选择时间'),'clock',-1,'addTime')+'</div>'+
 '<div class="field">重复</div><div class="choices">'+repeatUI+'</div>'+more+
 '<button class="option" style="margin-top:10px" role="switch" aria-checked="'+p.enabled+'"'+tap('editToggle')+'><span class="grow">开启提醒</span>'+toggle(p.enabled)+'</button>'+
 (p.id!==-1&&s.pending.some(x=>x.plan===p.id)?'<p class="hint">保存修改会取消此药正在等待的稍后提醒。</p>':'')+
 action('保存提醒','save')+(p.id!==-1?action(icon('trash',17)+'删除计划','removePlan','','danger'):'');
 openModal('edit',p.id===-1?'添加提醒':'编辑提醒',body,keep);
}
window.setTime=m=>{
 if(!draft||mode!=='edit')return;
 if(draft.times.some((t,i)=>t===m&&i!==slot)){toast('这个时间已添加');return;}
 if(slot<0)draft.times.push(m);else draft.times[slot]=m;
 draft.times.sort((a,b)=>a-b);editor(true);
};
window.setDate=date=>{if(draft&&mode==='edit'){draft.date=date;editor(true);}};

function logRows(records) {
 let label='',html='';
 for(const d of records) {
  if(label!==d.date){label=d.date;html+='<div class="logday">'+esc(label)+'</div>';}
  html+='<button class="log"'+tap('detail',d.key)+'><span class="when">'+hm(d.minute)+'</span><div class="grow"><h3 class="wrap">'+esc(d.name)+'</h3>'+
  (d.recorded?sub('记录于 '+(iso(new Date(d.recorded))!==d.date?iso(new Date(d.recorded))+' ':'')+time(d.recorded)):d.snooze?sub(time(d.snooze)+' 再提醒'):'')+'</div>'+
  '<span class="tag '+(d.recorded?'ok':'')+'">'+(d.recorded?'已服':'未确认')+'</span>'+icon('right',15)+'</button>';
 }
 return html;
}
function showHistory() {
 openModal('history','服药记录',s.history.length?'<p class="hint">按计划时间排列，显示最近 200 项。点开可核对或更正。</p>'+logRows(s.history):
 '<div class="empty">'+icon('record',36)+'<h2>暂无记录</h2><p>到达提醒时间后，会在这里显示。</p></div>');
}
function review(){
 const records=reviewKeys.map(ofKey).filter(Boolean);
 if(!records.length){closeModal();return;}
 openModal('review','本次提醒','<p class="hint">请逐项核对已服用的药品。</p>'+logRows(records));
}
function detail(key){
 const d=ofKey(key);if(!d){send('refresh');return;}
 if(mode!=='detail'&&mode!=='undo')backTo=mode;
 activeKey=key;
 const title=d.recorded?'已记录服药':'确认已服用？';
 let body='<div class="detail"><div class="when">'+esc(d.date)+'　'+hm(d.minute)+'</div><b class="wrap">'+esc(d.name)+'</b>'+(d.note?sub(d.note):'')+'</div>';
 if(d.recorded){
   body+='<p>记录时间　'+iso(new Date(d.recorded))+' '+time(d.recorded)+'</p>'+action('撤销这条记录','askUndo',key,'mutedButton');
 }else {
   const exists=ofId(d.plan);
   body+='<p class="hint">仅在已经服用后确认。系统将记录当前时间。'+(hasBoard(exists)?'药片需在「剩余药量」手动划掉。':'')+'</p>'+action('我已服用，记录时间','confirm',key);
   if(d.snooze)body+=action('取消 '+time(d.snooze)+' 的再次提醒','cancelLater',key,'light');
   else if(exists&&(exists.enabled||exists.days===0)&&d.date===s.date)body+=action('10 分钟后再提醒','later',key,'light');
   body+=action('暂不记录','back','','mutedButton');
 }
 openModal('detail',title,body);
}
function settings(keep=false) {
 const p=s.status;
 const row=(name,k,value,good)=>'<button class="option"'+tap('permission',k)+'><span class="grow">'+name+'</span><small style="color:'+(good?'var(--green)':'#b35217')+'">'+value+'</small>'+icon('right',16)+'</button>';
 openModal('settings','响铃检查','<div class="group">'+
   row('通知权限','post',p.post?'已开启':'去开启',p.post)+row('精确闹钟','exact',p.exact?'可用':'去开启',p.exact)+
   row('锁屏全屏提醒','full',p.full?'可用':'去开启',p.full)+row('提醒通知','channel',!p.channel?'去开启':p.high?'已开启':'请提高重要性',p.high)+
   row('系统闹钟音量','audio',p.volume?'有声':'静音',!!p.volume)+'</div>'+
   action(icon('bell',20)+(s.testAt?'取消试响':'10 秒试响'),s.testAt?'cancelTest':'test')+
   '<p class="hint">铃声和音量使用手机的闹钟设置。若锁屏后未响，请检查勿扰、后台运行和自启动权限。</p>'+
   '<p class="hint">锁屏通知不展示药名。关铃不会记为已服。所有计划和记录只保存在手机上。</p>',keep);
}
window.goBack=()=>{
 if(mode==='askRemoveBoard'||mode==='resetBoard'){editBoard();return true;}
 if(mode==='removePlan'){editor();return true;}
 if(mode==='undo'){detail(activeKey);return true;}
 if(mode==='detail'&&backTo==='history'){showHistory();return true;}
 if(mode==='detail'&&backTo==='review'){review();return true;}
 if(mode){closeModal();return true;}
 if(tab!=='today'){tab='today';paint(true);return true;}
 return false;
};
window.receive=(snapshot,event={})=>{
 s=snapshot;
 const panel=pendingPanel;pendingPanel='';
 const reviewing=event.review&&event.review.length;
 let stay=event.close&&mode==='detail'&&backTo==='review'&&reviewKeys.length>1;
 if(reviewing){tab='today';reviewKeys=event.review;}
 if(event.close||reviewing)closeModal();
 paint(!!reviewing);
 if(reviewing||stay)review();else if(mode==='settings')settings(true);
 else if(!mode&&panel){$('toast').classList.remove('show');if(panel==='history')showHistory();else settings();}
 toast(event.message);
};
document.addEventListener('input',e=>{
 if(mode==='boardForm'&&boxForm){
   if(e.target.id==='boxName')boxForm.name=e.target.value;
   if(e.target.id==='quantity')boxForm.quantity=e.target.value;
   return;
 }
 if(!draft)return;
 if(e.target.id==='name')draft.name=e.target.value;
 if(e.target.id==='note')draft.note=e.target.value;
 if(e.target.id==='quantity')draft.quantity=e.target.value;
});
function strike(el,swipe=false) {
 const id=Number(el.dataset.id),number=Number(el.dataset.number),version=Number(el.dataset.version);
 const p=ofId(id);
 if(!p||p.boxVersion!==version||number>p.box.length)return;
 const was=p.box[number-1]==='1';
 if(swipe&&was)return;
 // Ask the native model for an explicit position state. Replayed messages are idempotent.
 send('markPill',{id,number,version,crossed:swipe||!was});
}
document.addEventListener('pointerdown',e=>{
 suppress=null;gesture=null;
 const cell=e.target.closest('.cell');
 if(!cell||!e.isPrimary||e.button!==0)return;
 gesture={cell,x:e.clientX,y:e.clientY,pointer:e.pointerId};
 if(cell.setPointerCapture)try{cell.setPointerCapture(e.pointerId);}catch(_){}
});
document.addEventListener('pointercancel',()=>{gesture=null;});
document.addEventListener('pointerup',e=>{
 const g=gesture;gesture=null;
 if(!g||g.pointer!==e.pointerId||mode||tab!=='stock')return;
 const dx=Math.abs(e.clientX-g.x),dy=Math.abs(e.clientY-g.y);
 if(Math.max(dx,dy)<12)return;
 suppress={until:Date.now()+550};
 if(dx>=12&&dx>=dy)strike(g.cell,true);
});
document.addEventListener('click',e=>{
 if(suppress&&Date.now()<suppress.until&&e.detail!==0){suppress=null;return;}
 if(e.target===$('back')){window.goBack();return;}
 const el=e.target.closest('button[data-action]');if(!el)return;
 const a=el.dataset.action,k=el.dataset.id,id=Number(k);
 // Opening a new reminder needs no native data. History and settings need a real snapshot.
 if(!s&&(a==='history'||a==='settings')){
   pendingPanel=a;toast('正在读取，请稍候…');send('refresh');return;
 }
 if(!s&&(a==='clock'||a==='calendar'||a==='save')){
   toast('正在读取提醒，请稍后重试');send('refresh');return;
 }
 switch(a){
 case 'pill':strike(el);break;
 case 'prevBoard':case 'nextBoard':{
   const last=Math.floor((ofId(id).box.length-1)/10);
   const page=Math.min(last,pages.get(id)||0)+(a==='nextBoard'?1:-1);
   pages.set(id,Math.max(0,Math.min(last,page)));paint();break;
 }
 case 'newBoard':openBoard(null);break;
 case 'boardForm':openBoard(ofId(id));break;
 case 'boardKind':boxForm.kind=k;editBoard(true);break;
 case 'qty':boxForm.quantity=String(id);$('quantity').value=boxForm.quantity;break;
 case 'saveBoard':submitBoard();break;
 case 'askRemoveBoard':
  openModal('askRemoveBoard','移除药板？','<p class="wrap">「'+esc(boxForm.name)+'」的药片和划痕会移除。已设的提醒和服药记录保留。</p>'+action('移除药板','removeBoard','','dangerButton')+action('返回','back','','mutedButton'));break;
 case 'removeBoard':pages.delete(boxForm.id);send('removeBoard',{id:boxForm.id,version:boxForm.version});break;
 case 'back':window.goBack();break;
 case 'settings':settings();break;
 case 'history':showHistory();break;
 case 'tab':tab=k;paint(true);break;
 case 'ring':case 'test':case 'cancelTest':send(a);break;
 case 'permission':
  if((k==='full'&&s.status.full)||(k==='exact'&&s.status.exact))toast('当前可用');
  else send('settings',{page:k});
  break;
 case 'add':
  pendingPanel='';$('toast').classList.remove('show');
  draft={id:-1,name:'',note:'',times:[],freq:'daily',date:s?s.date:iso(new Date()),days:127,enabled:true,quantity:''};editor();break;
 case 'edit':{
  const p=ofId(id);if(!p)break;
  draft=Object.assign({},p,{times:p.times.slice(),freq:p.days===0?'once':p.days===127?'daily':'weekly',date:p.date||s.date,enabled:p.times.length?p.enabled:true,quantity:''});editor();break;
 }
 case 'clock':slot=id;send('clock',{minute:id<0?-1:draft.times[id]});break;
 case 'calendar':send('calendar',{date:draft.date});break;
 case 'remove':draft.times.splice(id,1);editor(true);break;
 case 'editToggle':draft.enabled=!draft.enabled;editor(true);break;
 case 'frequency':
  if(k==='weekly'&&draft.freq!=='weekly'&&draft.days===127)draft.days=0;
  draft.freq=k;editor(true);break;
 case 'weekday':draft.days^=1<<id;editor(true);break;
 case 'save':{
  const p=draft;
  if(!p.name.trim()){toast('请填写药名');$('name').focus();break;}
  if(!p.times.length){toast('请选择提醒时间');break;}
  if(p.freq==='weekly'&&!p.days){toast('请选择星期');break;}
  const days=p.freq==='once'?0:p.freq==='daily'?127:p.days;
  if(p.quantity&&!validQuantity(p.quantity)){toast('请输入 1 至 9999 之间的整数，或留空');$('quantity').focus();break;}
  const request={id:p.id,name:p.name.trim(),note:p.note.trim(),times:p.times,days,date:days===0?p.date:'',enabled:p.enabled};
  if(p.quantity)request.quantity=Number(p.quantity);
  send('save',request);
  break;
 }
 case 'removePlan':openModal('removePlan','删除这个计划？','<p>「'+esc(draft.name)+'」将不再提醒，'+(hasBoard(draft)?'对应药板和划痕会移除，':'')+'已有服药记录会保留。</p>'+action('删除计划','delete',draft.id,'dangerButton')+action('取消','back','','mutedButton'));break;
 case 'delete':send('delete',{id});break;
 case 'toggle':send('enable',{id,enabled:!ofId(id).enabled});break;
 case 'detail':detail(k);break;
 case 'askUndo':openModal('undo','撤销已服记录？','<p>这次服药将恢复为未确认。撤销不会重新响铃。</p>'+action('确认撤销','undo',k,'dangerButton')+action('取消','back','','mutedButton'));break;
 case 'confirm':case 'undo':case 'later':case 'cancelLater':send(a,{key:k});break;
 }
});
setInterval(()=>{
 if(!s||document.hidden)return;
 updateTimer();
 const m=Math.floor(Date.now()/60000);
 if(lastMinute!==0&&m!==lastMinute)send('refresh');
 lastMinute=m;
},1000);
