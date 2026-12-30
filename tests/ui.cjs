const {chromium}=require(process.env.PLAYWRIGHT_PATH||'playwright');
const {pathToFileURL}=require('node:url');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const assets=path.resolve(process.argv[2]||'app/src/main/assets');
const base=pathToFileURL(path.join(assets,'index.html')).href;
const out=path.resolve('build/previews');
fs.mkdirSync(out,{recursive:true});
// Drop unsupported declarations before parsing. Resetting the inset shorthand in
// a live document would also wipe out the explicit top/right/bottom/left fix.
function legacyPage(){
 const folder=path.resolve('build/legacy-ui');
 fs.mkdirSync(folder,{recursive:true});
 for(const file of ['index.html','ui.js'])fs.copyFileSync(path.join(assets,file),path.join(folder,file));
 const css=fs.readFileSync(path.join(assets,'ui.css'),'utf8').replace(/([;{])\s*inset\s*:[^;}]+/gi,'$1');
 fs.writeFileSync(path.join(folder,'ui.css'),css+'\n*{gap:0!important}');
 return pathToFileURL(path.join(folder,'index.html')).href;
}
function fixture(){
 const today='2026-12-30',at=m=>new Date('2026-12-30T00:00:00+08:00').getTime()+m*60000;
 const data={items:[],today:[],history:[],date:today,testAt:0,pending:[],active:false,scheduled:true,
    status:{post:true,channel:true,exact:true,full:true,high:true,volume:4}};
 const task=(id,name,times,next,note='')=>({id,name,note,times,days:127,date:'',enabled:true,next:at(next),boxVersion:1,box:''});
 const dose=(p,minute,recorded=0)=>({plan:p.id,key:p.id+'_'+today+'_'+minute,name:p.name,note:p.note,date:today,minute,when:at(minute),recorded:recorded?at(recorded):0,snooze:0});
 window.demo=()=>{
   const a=task(1,'药品 A',[480,870,1200],870,'白色药盒');
   const b=task(2,'药品 B',[720,1140],1140,'蓝色药盒');
   const c=task(3,'药品 C',[1230],1230);
   a.box='1101000000';b.box='10001000000000000000';
   data.items=[a,b,c];data.today=[dose(a,480,484),dose(b,720),dose(a,870),dose(b,1140),dose(a,1200),dose(c,1230)];
   data.history=[data.today[1],data.today[0]];window.receive(data);
 };
 window.data=data;window.calls=[];
 window.Medication={post:v=>{
   const q=JSON.parse(v);window.calls.push(q);const d=data.history.find(r=>r.key===q.key);
   if(q.op==='clock'){window.setTime(window.picker);return;}
   if(q.op==='calendar'){window.setDate('2027-01-01');return;}
   const p=data.items.find(t=>t.id===q.id);
   if(q.op==='save'){data.items=[{...q,id:1,next:at(870),box:q.quantity?'0'.repeat(q.quantity):p?.box||'',boxVersion:p?.boxVersion||1}];}
   if(q.op==='addBoard')data.items.push({id:7,name:q.name,enabled:false,note:'',date:'',days:127,times:[],box:'0'.repeat(q.quantity),boxVersion:1});
   if(q.op==='markPill'){
     if(q.version===p.boxVersion)p.box=p.box.slice(0,q.number-1)+(q.crossed?'1':'0')+p.box.slice(q.number);
     window.receive(data);return;
   }
   if(q.op==='extendBoard'||q.op==='replaceBoard'){
     p.box=(q.op==='extendBoard'?p.box:'')+'0'.repeat(q.quantity);
     p.boxVersion++;
   }
   if(q.op==='removeBoard'){
     if(!p.times.length)data.items=data.items.filter(t=>t.id!==q.id);
     else{p.box='';p.boxVersion++;}
   }
   if(q.op==='enable')data.items.find(t=>t.id===q.id).enabled=q.enabled;
   if(q.op==='delete')data.items=data.items.filter(t=>t.id!==q.id);
   if(q.op==='test')data.testAt=Date.now()+10000;
   if(q.op==='cancelTest')data.testAt=0;
   if(q.op==='confirm'){d.recorded=Date.now();d.snooze=0;data.pending=[];}
   if(q.op==='undo')d.recorded=0;
   if(q.op==='later'){d.snooze=Date.now()+600000;data.pending=[d];}
   if(q.op==='cancelLater'){d.snooze=0;data.pending=[];}
   window.receive(data,{close:true});
 }};
 window.receive(data);
}
async function checkPanel(p,label) {
 await p.waitForTimeout(220);
 const panel=await p.evaluate(()=>{
   const sheet=document.getElementById('sheet'),top=sheet.querySelector('.top');
   if(!top)return null;
   const r=sheet.getBoundingClientRect(),h=top.getBoundingClientRect();
   const hit=document.elementFromPoint(h.left+h.width/2,h.top+h.height/2);
   return {label:top.querySelector('h2').innerText,top:r.top,bottom:r.bottom,height:innerHeight,
      onScreen:r.top>=-1&&r.bottom<=innerHeight+1&&r.height>0&&top.contains(hit)};
 });
 assert.ok(panel&&panel.label===label&&panel.onScreen,label+' inaccessible '+JSON.stringify(panel));
}
async function earlyTap(b){
 const p=await b.newPage({viewport:{width:360,height:720},isMobile:true,hasTouch:true});
 await p.goto(base);
 await p.locator('#add').tap();await checkPanel(p,'添加提醒');
 await p.locator('#name').fill('保留草稿');await p.evaluate(fixture);
 assert.equal(await p.locator('#name').inputValue(),'保留草稿');
 assert.equal(await p.evaluate(()=>window.calls.length),0);
 await p.reload();
 await p.evaluate(()=>{window.Medication={post:()=>{}};});
 await p.locator('#settings').tap();await p.evaluate(fixture);await checkPanel(p,'响铃检查');
 await p.close();console.log('Early taps and late snapshot passed.');
}
async function run(b,width,height,shots,legacy=false) {
 const ctx=await b.newContext({viewport:{width,height},deviceScaleFactor:shots?3:1,isMobile:true,hasTouch:true,locale:'zh-CN',timezoneId:'Asia/Shanghai'});
 const p=await ctx.newPage();p.setDefaultTimeout(4000);const errors=[];
 p.on('pageerror',e=>errors.push(e.message));
 p.on('console',e=>{if(e.type()==='error')errors.push(e.text());});
 await p.clock.setFixedTime(new Date('2026-12-30T12:05:00+08:00'));
 await p.goto(legacy?legacyPage():base);await p.evaluate(fixture);
 const appName=fs.readFileSync('app/src/main/res/values/strings.xml','utf8').match(/<string name="app_name">([^<]+)<\/string>/)[1];
 assert.equal(await p.title(),appName);
 assert.equal(await p.locator('header h1').innerText(),appName);
 const click=async (a,id)=>p.locator('button[data-action="'+a+'"]'+(id==null?'':'[data-id="'+id+'"]')).first()[legacy?'tap':'click']();
 const snap=async name=>{
   assert.ok(await p.evaluate(()=>['main','sheet'].every(id=>{const el=document.getElementById(id);return el.scrollWidth<=el.clientWidth+1;})),name+' overflow '+width);
   if(shots) {await p.waitForTimeout(240);await p.screenshot({path:path.join(out,name+'.png'),animations:'disabled'});}
 };
 const read=()=>p.evaluate(()=>window.data);
 const cell=(id,n)=>p.locator('button.cell[data-id="'+id+'"][data-number="'+n+'"]');
 await snap('empty');
 await p.locator('#add').tap();await checkPanel(p,'添加提醒');
 if(legacy){
   assert.ok(await p.locator('html.no-flex-gap').count());
   assert.ok(await p.locator('[data-action="save"]').evaluate(b=>b.getBoundingClientRect().bottom<=innerHeight+1),'Save should be visible at 720px height');
   await p.setViewportSize({width,height:360});
   await p.locator('#name').fill('软键盘测试');await checkPanel(p,'添加提醒');
   await p.locator('[data-action="save"]').scrollIntoViewIfNeeded();
   assert.ok(await p.locator('[data-action="save"]').evaluate(b=>b.getBoundingClientRect().bottom<=innerHeight+1));
   await p.setViewportSize({width,height});
 }
 await p.locator('.x').tap();
 await p.locator('#settings').tap();await checkPanel(p,'响铃检查');
 assert.ok(await p.evaluate(()=>window.goBack()));
 await p.locator('#history').tap();await checkPanel(p,'服药记录');await click('back');
 await click('test');assert.ok((await read()).testAt>0);await click('cancelTest');
 await click('tab','stock');await p.locator('#add').tap();await checkPanel(p,'添加药板');
 await p.locator('#boxName').fill('独立药板');await click('qty',12);await click('saveBoard');
 assert.equal((await read()).items[0].box,'000000000000');
 await cell(7,4).tap();assert.equal((await read()).items[0].box,'000100000000');
 await cell(7,4).tap();assert.equal((await read()).items[0].box,'000000000000');
 await click('boardForm',7);await click('askRemoveBoard');await click('removeBoard');
 assert.equal((await read()).items.length,0);await click('tab','today');
 await click('add');await click('save');assert.equal((await read()).items.length,0);
 await p.locator('#name').fill('药品 A');await p.locator('#note').fill('白色药盒');
 await p.locator('#quantity').fill('10');
 for(const m of [480,870,1200,870]){
    await p.evaluate(v=>window.picker=v,m);await click('clock',-1);
 }
 assert.equal(await p.locator('.timechip').count(),3);
 await p.evaluate(()=>document.getElementById('toast').classList.remove('show'));
 await snap('edit');
 await click('frequency','weekly');await click('weekday',0);await click('weekday',4);
 await click('save');assert.equal((await read()).items[0].days,17);
 assert.equal((await read()).items[0].box,'0000000000');
 assert.deepEqual((await read()).items[0].times,[480,870,1200]);
 await click('tab','plans');await click('toggle',1);assert.equal((await read()).items[0].enabled,false);
 await click('edit',1);await click('frequency','once');await click('calendar');await click('save');
 assert.equal((await read()).items[0].date,'2027-01-01');
 await click('edit',1);await click('removePlan');await click('delete',1);assert.ok(!(await read()).items.length);
 await p.evaluate(()=>window.demo());await click('tab','today');await snap('home');
 const key='2_2026-12-30_720';
 const before=(await read()).items.map(i=>i.box);
 await click('detail',key);await snap('confirm');await click('later',key);
 assert.equal((await read()).pending.length,1);
 await click('detail',key);await click('confirm',key);assert.equal((await read()).pending.length,0);
 assert.ok((await read()).history[0].recorded);
 assert.deepEqual((await read()).items.map(i=>i.box),before,'confirm and snooze cannot change stock');
 await click('history');await p.locator('#sheet [data-action=detail][data-id="'+key+'"]').click();await click('askUndo',key);await click('undo',key);
 assert.equal((await read()).history[0].recorded,0);
 assert.deepEqual((await read()).items.map(i=>i.box),before,'undo cannot change stock');
 await p.evaluate(k=>window.receive(window.data,{review:[k]}),key);
 await p.locator('#sheet [data-action=detail]').click();await click('back');await click('back');
 await click('tab','plans');await snap('plans');await click('settings');await snap('settings');await click('back');
 await click('tab','stock');await snap('board');
 const priorLog=(await read()).history;
 await cell(1,8).tap();assert.equal((await read()).items[0].box,'1101000100');
 await cell(1,8).tap();assert.equal((await read()).items[0].box,before[0]);
 const r=await cell(1,3).boundingBox();
 await p.mouse.move(r.x+6,r.y+25);await p.mouse.down();await p.mouse.move(r.x+r.width+12,r.y+26,{steps:6});await p.mouse.up();
 assert.equal((await read()).items[0].box,'1111000000','drag must only cross starting pill');
 await cell(1,3).tap();assert.equal((await read()).items[0].box,before[0]);
 // A real touch gesture must not also trigger the synthetic click.
 const client=await ctx.newCDPSession(p);
 await client.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:r.x+4,y:r.y+22}]});
 await client.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:r.x+r.width-5,y:r.y+24}]});
 await client.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
 await p.waitForTimeout(120);
 assert.equal((await read()).items[0].box,'1111000000','touch swipe marks one pill');
 await cell(1,3).tap();
 await click('nextBoard',2);await cell(2,14).tap();await click('prevBoard',2);await click('nextBoard',2);
 assert.equal(await cell(2,14).getAttribute('aria-pressed'),'true');
 await click('boardForm',2);await snap('refill');await click('qty',6);await click('saveBoard');
 assert.equal((await read()).items[1].box,'10001000000001000000000000');
 await click('boardForm',2);await click('boardKind','replaceBoard');await click('qty',10);await click('saveBoard');await click('saveBoard');
 assert.equal((await read()).items[1].box,'0000000000');
 await click('boardForm',3);await p.locator('#quantity').fill('0');await click('saveBoard');
 assert.equal((await read()).items[2].box,'');
 await p.locator('#quantity').fill('1');await click('saveBoard');await cell(3,1).tap();
 assert.equal((await read()).items[2].box,'1');await cell(3,1).tap();assert.equal((await read()).items[2].box,'0');
 assert.deepEqual((await read()).history,priorLog);
 await click('tab','plans');
 await p.evaluate(()=>{window.data.status.post=false;window.data.items[0].name='<b>模拟文本</b>';window.receive(window.data);});
 assert.ok((await p.locator('#main').innerText()).includes('<b>模拟文本</b>'));
 assert.match(await p.locator('.warning').innerText(),/通知/);
 assert.deepEqual(errors,[]);console.log(width,height,legacy?'without inset and gap':'normal','passed. Bridge actions:',await p.evaluate(()=>window.calls.length));
 await ctx.close();
}
(async()=>{
 const b=await chromium.launch({headless:true});
 try{
   await run(b,360,720,false,true);
   await earlyTap(b);
   await run(b,390,844,true);await run(b,320,620,false);await run(b,430,932,false);
 }finally{await b.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
