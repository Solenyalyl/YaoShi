'use strict';
const {chromium}=require(process.env.PLAYWRIGHT_PATH||'playwright');
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib'),assert=require('node:assert/strict');
const {svg,foreground,background,mono,notification,update}=require('../tools/icons.cjs');
const dir=path.resolve(__dirname,'../build/gallery');
fs.mkdirSync(dir,{recursive:true});
update(false);
let n=0;
const view=(size=192,rad=24,kind='color')=>{
 const art=kind==='color'?[...background,...foreground()]:kind==='notification'?notification:mono;
 const frame=kind==='notification'?'0 0 24 24':'18 18 72 72';
 const bg=kind==='color'?'transparent':'#2E4168';
 return '<div style="flex:none;width:'+size+'px;height:'+size+'px;overflow:hidden;border-radius:'+rad+'%;background:'+bg+'">'+svg(art,'v'+(++n)+'g',frame)+'</div>';
};
function save(name,png){
 const tag=Buffer.alloc(21);
 tag.writeUInt32BE(9);tag.write('pHYs',4);tag.writeUInt32BE(11811,8);tag.writeUInt32BE(11811,12);
 tag[16]=1;tag.writeUInt32BE(zlib.crc32(tag.subarray(4,17)),17);
 fs.writeFileSync(path.join(dir,name+'.png'),Buffer.concat([png.subarray(0,33),tag,png.subarray(33)]));
}
(async()=>{
 const b=await chromium.launch({headless:true});
 const page=await b.newPage();
 async function render(w,h,html){
  await page.setViewportSize({width:w,height:h});
  await page.setContent('<body style="margin:0"><style>svg{display:block}</style>'+html+'</body>');
 }
 try{
  await render(1024,1024,view(1024,0));
  save('icon-1024',await page.screenshot());
  await render(272,272,view(272,24));
  save('icon-preview',await page.screenshot({omitBackground:true}));
  const cases=view(192,24)+view(192,50)+view(192,50,'mono');
  const small=[64,48,32].map(x=>view(x,50)+view(x,24)).join('')+view(48,50,'mono')+view(28,0,'notification');
  const row='display:flex;align-items:center;justify-content:center;gap:20px';
  await render(660,330,'<div style="height:330px;background:#ecf1f7;display:flex;flex-direction:column;justify-content:center;gap:26px"><div style="'+row+'">'+cases+'</div><div style="'+row+'">'+small+'</div></div>');
  save('icon-checks',await page.screenshot());
  for(const parts of [foreground(),mono]){
   const v=svg(parts,'mask','0 0 108 108');
   const radii=await page.evaluate(async text=>{
    const img=new Image();img.src='data:image/svg+xml,'+encodeURIComponent(text);await img.decode();
    const canvas=document.createElement('canvas'),c=canvas.getContext('2d');canvas.width=canvas.height=1080;
    c.drawImage(img,0,0,1080,1080);
    const px=c.getImageData(0,0,1080,1080).data;
    let opaque=0,first=0;
    for(let y=0;y<1080;y++)for(let x=0;x<1080;x++){
     const a=px[(1080*y+x)*4+3];
     if(a<1)continue;
     const rr=Math.hypot(x-539.5,y-539.5)/10;
     if(a>=128)opaque=Math.max(opaque,rr);
     first=Math.max(rr,first);
    }
    return {opaque,first};
   },v);
   console.log('Foreground radii (108-unit artboard)',radii);
   assert.ok(radii.opaque>25 && radii.opaque<=33,'central artwork must fit round safe zone');
   assert.ok(radii.first<36,'shadow should not be clipped by round mask');
  }
  fs.writeFileSync(path.join(dir,'icon.svg'),svg([...background,...foreground()],'icon').replace('class="illus" aria-hidden="true"','width="1024" height="1024"'));
 }finally{await b.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
