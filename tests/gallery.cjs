const {chromium}=require(process.env.PLAYWRIGHT_PATH||'playwright');
const fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url'),zlib=require('node:zlib');
const src=path.resolve('build/previews');
const dst=path.resolve('build/gallery');
fs.mkdirSync(dst,{recursive:true});
// Set print density metadata without resampling Chromium's screenshots.
function tagged(png) {
    const tag=Buffer.alloc(21);
    tag.writeUInt32BE(9);tag.write('pHYs',4);tag.writeUInt32BE(11811,8);tag.writeUInt32BE(11811,12);
    tag[16]=1;tag.writeUInt32BE(zlib.crc32(tag.subarray(4,17)),17);
    return Buffer.concat([png.subarray(0,33),tag,png.subarray(33)]);
}
(async()=>{
    const browser=await chromium.launch({headless:true});
    try {
        for(const [name,views,dpr] of [['药时_预览',['board','home'],2],['手动药板',['board'],1]]) {
            const width=(390+12)*views.length+12;
            const page=await browser.newPage({viewport:{width,height:868},deviceScaleFactor:dpr});
            await page.goto(pathToFileURL(path.resolve('app/src/main/assets/index.html')).href);
            await page.setContent('<body style="display:flex;gap:12px;padding:12px;background:#dee6f3;margin:0">'+
                views.map(v=>'<img style="border-radius:22px" width="390" height="844" src="'+pathToFileURL(path.join(src,v+'.png')).href+'">').join('')+'</body>');
            const shot=await page.screenshot();fs.writeFileSync(path.join(dst,name+'.png'),tagged(shot));
            await page.close();
        }
    } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
