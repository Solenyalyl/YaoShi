'use strict';
// One illustration in a 108-unit adaptive-icon square, exported as Android vectors and inline SVG.
const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..'),res=path.join(root,'app/src/main/res');
const round=n=>Math.round(n*10000)/10000;
function circle(x,y,r) {
  const k=.55228475*r;
  return ['M',x+r,y,'C',x+r,y+k,x+k,y+r,x,y+r,'C',x-k,y+r,x-r,y+k,x-r,y,'C',x-r,y-k,x-k,y-r,x,y-r,'C',x+k,y-r,x+r,y-k,x+r,y,'Z']
    .map(v=>typeof v==='number'?round(v):v).join(' ');
}
const L=(x1,y1,x2,y2,...stops)=>({linear:true,coords:[x1,y1,x2,y2],stops});
const R=(x,y,r,...stops)=>({linear:false,coords:[x,y,r],stops});
function paint(shape,c,a=1,width=0,even=false){return {shape,c,a,width,even};}
const disk=(x,y,r,c,a)=>paint(circle(x,y,r),c,a);
const line=(d,c,width,a)=>paint(d,c,a,width);
function group(tx,ty,rot,parts,scale=1){return {tx,ty,rot,parts,scale};}
function stops(list){return list.map((s,i)=>Array.isArray(s)?s:[round(i/(list.length-1)),s]);}
const A='http://schemas.android.com/apk/res/android';
function vector(shapes,size=108) {
  function node(p,b='  '){
    if(p.parts)return b+'<group android:translateX="'+p.tx+'" android:translateY="'+p.ty+'" android:rotation="'+p.rot+'" android:scaleX="'+p.scale+'" android:scaleY="'+p.scale+'">\n'+p.parts.map(q=>node(q,b+'  ')).join('\n')+'\n'+b+'</group>';
    const f=p.width?'stroke':'fill';
    let t=b+'<path android:pathData="'+p.shape+'"';
    if(p.width)t+=' android:strokeWidth="'+p.width+'" android:strokeLineCap="round" android:strokeLineJoin="round"';
    if(p.even)t+=' android:fillType="evenOdd"';
    if(p.a!==1)t+=' android:'+f+'Alpha="'+p.a+'"';
    if(typeof p.c==='string')return t+' android:'+f+'Color="'+p.c+'"/>';
    const g=p.c,attrs=g.linear?['startX','startY','endX','endY']:['centerX','centerY','gradientRadius'];
    t+='>\n'+b+'  <aapt:attr name="android:'+f+'Color">\n'+b+'    <gradient android:type="'+(g.linear?'linear':'radial')+'"'+attrs.map((k,i)=>' android:'+k+'="'+g.coords[i]+'"').join('')+'>\n';
    for(const [x,c] of stops(g.stops))t+=b+'      <item android:offset="'+x+'" android:color="'+c+'"/>\n';
    return t+b+'    </gradient>\n'+b+'  </aapt:attr>\n'+b+'</path>';
  }
  return '<vector xmlns:android="'+A+'" xmlns:aapt="http://schemas.android.com/aapt" android:width="'+size+'dp" android:height="'+size+'dp" android:viewportWidth="'+size+'" android:viewportHeight="'+size+'">\n'+shapes.map(p=>node(p)).join('\n')+'\n</vector>\n';
}
function svg(shapes,id,view='18 18 72 72') {
  let defs='',counter=0;
  function color(c) {
    if(typeof c==='string')return c;
    const serial=id+(++counter),name=c.linear?'linearGradient':'radialGradient';
    const attrs=c.linear?['x1','y1','x2','y2']:['cx','cy','r'];
    defs+='<'+name+' id="'+serial+'" gradientUnits="userSpaceOnUse"'+attrs.map((k,i)=>' '+k+'="'+c.coords[i]+'"').join('')+'>';
    for(const [f,hex] of stops(c.stops)){
      const trans=hex.length===9;
      defs+='<stop offset="'+f+'" stop-color="'+(trans?'#'+hex.slice(3):hex)+'"'+(trans?' stop-opacity="'+round(parseInt(hex.slice(1,3),16)/255)+'"':'')+'/>';
    }
    defs+='</'+name+'>';
    return 'url(#'+serial+')';
  }
  function node(p){
    if(p.parts)return '<g transform="translate('+p.tx+' '+p.ty+') rotate('+p.rot+') scale('+p.scale+')">'+p.parts.map(node).join('')+'</g>';
    return '<path d="'+p.shape+'" '+(p.width?'fill="none" stroke="'+color(p.c)+'" stroke-width="'+p.width+'" stroke-linecap="round" stroke-linejoin="round"':'fill="'+color(p.c)+'"')+(p.even?' fill-rule="evenodd"':'')+(p.a!==1?' opacity="'+p.a+'"':'')+'/>';
  }
  const art=shapes.map(node).join('');
  return '<svg xmlns="http://www.w3.org/2000/svg" class="illus" aria-hidden="true" viewBox="'+view+'"><defs>'+defs+'</defs>'+art+'</svg>';
}

const rect='M0 0H108V108H0Z';
const background=[
  paint(rect,L(28,16,74,91,'#48C6FE',[.37,'#218BFA'],[.72,'#155FE3'],'#163CBF')),
  paint(rect,R(38,21,55,'#6375FFFA','#0075FFFA')),
  paint(rect,R(14,86,49,'#522260FF','#002260FF')),
  paint('M0 0H108V8C67 9 38 32 23 56C14 70 7 87 0 96Z',L(21,15,48,44,'#22FFFFFF','#00FFFFFF'))
];
// The two halves share a gently curved seam. Highlights are aligned with a top-left light.
const pill='M-14.7 -13.7C-14.7 -21.82 -8.12 -28.4 0 -28.4C8.12 -28.4 14.7 -21.82 14.7 -13.7V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z';
const mint='M-14.7 -1.5C-11.2 1.15 10.8 1.15 14.7 -1.5V13.7C14.7 21.82 8.12 28.4 0 28.4C-8.12 28.4 -14.7 21.82 -14.7 13.7Z';
const seam='M-14.44 -1.7C-10.2 .93 10.2 .93 14.44 -1.7';
function capsule(){
 return group(54,54,42,[
  paint(pill,L(-14.7,-16,14.7,-13,'#C4E5FF',[.14,'#F7FCFF'],[.33,'#FFFFFF'],[.56,'#F9FCFF'],[.8,'#D5E9FF'],'#94BAF1')),
  paint(pill,R(3,-7,23,'#00FFFFFF',[.64,'#00FFFFFF'],'#8EFFFFFF')),
  paint('M3.4 -27.95C9.8 -26.6 14.7 -20.96 14.7 -13.7V-1.25L10.75 -.1V-13.7C10.75 -20.6 8.25 -25.5 3.4 -27.95Z',
    L(12,-24,11,-1,'#006988C0','#5090B5F3')),
  paint(mint,L(-14.7,9,14.7,10,'#44D6CC',[.12,'#78F4D7'],[.28,'#97FFE1'],[.48,'#54F0CB'],[.78,'#14CCB7'],'#00A2AF')),
  paint(mint,R(-3.5,9.5,21,'#0000719B',[.5,'#0000719B'],[.88,'#6900719B'],'#C000719B')),
  paint('M-14.7 11.4V13.7C-14.7 21.82 -8.12 28.4 0 28.4C8.12 28.4 14.7 21.82 14.7 13.7V2.5C13.5 18.9 7.2 25.95 -.8 26.35C-8.5 26.75 -13.9 20.7 -14.7 11.4Z',
   L(-8,29,14,13,'#640078A0','#100078A0')),
  line(seam,'#076B9D',.9,.29),
  line('M-13.6 -2.03C-8.45 .02 8.45 .02 13.6 -2.03','#FFFFFF',.7,.86),
  line('M-10.8 -12.6C-10.8 -19.9 -7.45 -23.42 -2.15 -24.35','#FFFFFF',2.65,.95),
  line('M-10.35 4.15V12.55','#FFFFFF',2.5,.77),
  disk(-10.02,16.6,1.13,'#FFFFFF',.57),
  line('M-14.15 -4.7V-14.15C-14.15 -22.11 -7.42 -27.9 0 -27.9C4.7 -27.9 8.2 -25.91 10.65 -23.1','#FFFFFF',.65,.77)
 ]);
}
function foreground() {
 const layers=[
  group(55.05,57,42,[line(pill,'#00357D',6,.037),line(pill,'#00357D',3.45,.041),line(pill,'#00357D',1.85,.06),paint(pill,'#00307E',.16)]),
  capsule()
 ];
 layers.push(group(35,35,0,[paint('M0 -5.5C.85 -1.95 1.85 -1 5.35 -.25Q6.3 0 5.35 .25C1.85 1 .85 1.95 0 5.5Q-.25 6.3 -.5 5.5C-1.35 1.95 -2.35 1 -5.85 .25Q-6.8 0 -5.85 -.25C-2.35 -1 -1.35 -1.95 -.5 -5.5Q-.25 -6.3 0 -5.5Z','#FFFFFF',.97)],.82));
 return layers;
}
// Outline the white half with a cutout so the capsule stays clear at notification size.
const topCutout='M-10.55 -1.9V-13.7C-10.55 -19.53 -5.83 -24.25 0 -24.25C5.83 -24.25 10.55 -19.53 10.55 -13.7V-1.9Z';
const mono=[group(54,54,42,[paint(pill+' '+topCutout,'#FFFFFF',1,0,true)])];
const notification=[group(-8.52,-8.52,0,mono,.38)];
function androidFiles(){
  return {
   'drawable/capsule.xml':vector(foreground()),
   'drawable/launcher_bg.xml':vector(background),
   'drawable/medication_mono.xml':vector(mono),
   'drawable/bell.xml':vector(notification,24)
  };
}
function inlineArt(){
 const illustration=svg(foreground(),'med','13 13 82 82');
 const split=illustration.indexOf('</defs>')+7;
 const behind='<circle cx="54" cy="54" r="38" fill="#E0EEFF"/><circle cx="54" cy="54" r="33" fill="#C6E0FF"/>';
 return 'function illustration(empty) {\n return '+JSON.stringify(illustration.slice(0,split))+'+\n (empty?'+JSON.stringify(behind)+':\'\')+\n '+JSON.stringify(illustration.slice(split))+';\n}\n';
}
function update(write) {
 const ui=path.join(root,'app/src/main/assets/ui.js');
 const src=fs.readFileSync(ui,'utf8');
 const start=src.indexOf('function illustration(empty) {'),end=src.indexOf('const tap=',start);
 if(start<0||end<0)throw Error('Missing illustration section');
 const outputs=Object.entries(androidFiles()).map(([k,v])=>[path.join(res,k),v]);
 outputs.push([ui,src.slice(0,start)+inlineArt()+src.slice(end)]);
 for(const [file,data] of outputs) {
   if(write)fs.writeFileSync(file,data);
   else if(fs.readFileSync(file,'utf8').replace(/\r/g,'')!==data.replace(/\r/g,''))throw Error('Asset mismatch: '+file);
 }
}
if(require.main===module)update(process.argv.includes('--write'));
module.exports={svg,background,foreground,mono,notification,update};
