// Draws the Zare icon and everything made from it: an adey flower rising over
// the highlands like the sun. Seven petals in front and six behind make
// thirteen, one for each month.
//   node tool/build_icons.mjs [chrome.exe]
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';

const data=JSON.parse(fs.readFileSync('assets/data/calendar.json','utf8'));
export const COLORS=data.monthColors, COFFEE='#1D1512', CREAM='#F8EDE2';
const SMALL=.5, UNIT=2*Math.PI/(12+SMALL);
/** The year flower, one petal a month. Same shape as FlowerGeometry in lib/ui/paint.dart. */
export function petal(m,cx,cy,R){
  const small=m===13,len=R*(small?.6:1),inner=R*.3,half=Math.tan(UNIT*(small?SMALL:1)/2)*(small?1:.77);
  const a=-Math.PI/2+UNIT*(small?12+SMALL/2:m-.5),dx=Math.cos(a),dy=Math.sin(a),w=len*.72*half;
  const p=(al,s)=>`${+(cx+dx*al-dy*s).toFixed(2)},${+(cy+dy*al+dx*s).toFixed(2)}`;
  return `M${p(inner,0)}C${p(len*.42,w*.72)} ${p(len*.62,w*1.32)} ${p(len*.86,w*1.12)}C${p(len*.98,w)} ${p(len,w*.45)} ${p(len,0)}C${p(len,-w*.45)} ${p(len*.98,-w)} ${p(len*.86,-w*1.12)}C${p(len*.62,-w*1.32)} ${p(len*.42,-w*.72)} ${p(inner,0)}Z`;
}
export const disc=(cx,cy,r)=>`M${cx-r},${cy}a${r},${r} 0 1,0 ${2*r},0a${r},${r} 0 1,0 ${-2*r},0Z`;
export const flower=(cx,cy,R,heart,colors=COLORS)=>colors.map((c,i)=>`<path fill="${c}" d="${petal(i+1,cx,cy,R)}"/>`).join('')+`<path fill="${heart}" d="${disc(cx,cy,+(R*.19).toFixed(2))}"/>`;
export const svg=(w,h,body)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}">${body}</svg>`;

// ---- The icon ---------------------------------------------------------------
// Drawn on a 512 square. Sky and hills run 140 past it, for launcher masks.
const PI=Math.PI, CX=256, CY=344, n2=v=>+v.toFixed(2);
function ray(a,r0,r1,w,cx=CX,cy=CY){
  const dx=Math.cos(a),dy=Math.sin(a),L=r1-r0,p=(r,s)=>`${n2(cx+dx*r-dy*s)} ${n2(cy+dy*r+dx*s)}`;
  return `M${p(r0,w*.3)}C${p(r0+L*.3,w*.75)} ${p(r0+L*.45,w)} ${p(r0+L*.68,w)}C${p(r0+L*.88,w)} ${p(r1,w*.62)} ${p(r1,0)}C${p(r1,-w*.62)} ${p(r0+L*.88,-w)} ${p(r0+L*.68,-w)}C${p(r0+L*.45,-w)} ${p(r0+L*.3,-w*.75)} ${p(r0,-w*.3)}Z`;
}
const FRONT=[0,6,1,5,2,4,3].map(i=>PI+PI*(i+.5)/7), BACK=[1,2,3,4,5,6].map(i=>PI+PI*i/7);
const stops=c=>c.map(([o,k,a=1])=>`<stop offset="${o}" stop-color="${k}" stop-opacity="${a}"/>`).join('');
const lin=(id,y1,y2,c)=>`<linearGradient id="${id}" gradientUnits="userSpaceOnUse" x1="0" y1="${y1}" x2="0" y2="${y2}">${stops(c)}</linearGradient>`;
const rad=(id,cy,r,c)=>`<radialGradient id="${id}" gradientUnits="userSpaceOnUse" cx="${CX}" cy="${cy}" r="${r}">${stops(c)}</radialGradient>`;
const drop=(id,dy,b,c,o)=>`<filter id="${id}" x="-40%" y="-40%" width="180%" height="180%"><feDropShadow dx="0" dy="${dy}" stdDeviation="${b}" flood-color="${c}" flood-opacity="${o}"/></filter>`;
export const BERRY='#5B1238', DUSK='#2A0A1C', EMBER='#F26A2E', SUN='#FFC61A', GLOW='#FFE36B';
const field='x="-140" y="-140" width="792" height="792"';
const TURN=2*PI/13, ring=[7,6,8,5,9,4,10,3,11,2,12,1,0].map(i=>-PI/2+TURN*i);
const disk=`<circle cx="${CX}" cy="${CY}" r="67" fill="url(#co)" filter="url(#ps)"/>`;
/** The flower at the horizon, and the whole flower for when the sun is up. Drawn so that the top petal lies over its neighbours. */
export const sun=BACK.map(a=>`<path d="${ray(a,52,236,35)}" fill="url(#pb)"/>`).join('')+FRONT.map(a=>`<path d="${ray(a,48,218,42.5)}" fill="url(#pf)" filter="url(#ps)"/>`).join('')+disk;
export const bloom=ring.map(a=>`<path d="${ray(a+TURN/2,52,236,37)}" fill="url(#pb)"/>`).join('')+ring.map(a=>`<path d="${ray(a,48,218,45)}" fill="url(#pf)" filter="url(#ps)"/>`).join('')+disk;
const ridge=(d,id)=>`<path filter="url(#hs)" d="${d}" fill="url(#${id})"/>`;
const star=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#FFF1D0"/>`;
const MOON='M414 58A62 62 0 1 0 470 146A52 52 0 1 1 414 58Z';
/** The same picture at three times of the day. */
export const TIMES={
  sunrise:{sky:[[0,BERRY],[.5,'#B3233A'],[1,EMBER]],glow:'#FFB347',front:[[.25,'#FF9D0A'],[.62,SUN],[1,GLOW]],back:[[.3,'#E85A0C'],[1,'#FF9A1F']],far:['#7E1D3A','#4B102C'],near:['#3A0E26','#1F0716'],shade:'#6b1500',sun,rise:0},
  day:{sky:[[0,'#1767A8'],[.55,'#4FA6D8'],[1,'#CDEBEF']],glow:'#FFF0B8',front:[[.25,'#FF9D0A'],[.62,SUN],[1,GLOW]],back:[[.3,'#E85A0C'],[1,'#FF9A1F']],far:['#3F9A63','#226F4C'],near:['#17573F','#0B3429'],shade:'#7a3a00',sun:`<g transform="translate(256 214) scale(.79) translate(-${CX} -${CY})">${bloom}</g>`,rise:-130},
  evening:{sky:[[0,'#120A2C'],[.55,'#3D1D5C'],[1,'#C4524A']],glow:'#FF8A4C',front:[[.25,'#E8651A'],[.62,'#FFA62B'],[1,'#FFD166']],back:[[.3,'#A8323C'],[1,'#E0633A']],far:['#452152','#2A1440'],near:['#1D0F33','#0D0619'],shade:'#3a0a20',sun:`<path transform="translate(-34 26)" d="${MOON}" fill="#FFEFC4"/>${star(92,112,5)}${star(168,62,4)}${star(268,44,3)}${star(60,196,3.5)}${star(332,96,3)}<g transform="translate(256 400) scale(.86) translate(-${CX} -${CY})">${sun}</g>`,rise:20},
};
const paint=t=>`<defs>${lin('sky',20,365,t.sky)}${rad('gl',CY+t.rise,310,[[0,t.glow,.75],[1,t.glow,0]])}${rad('pf',CY,220,t.front)}${rad('pb',CY,238,t.back)}${rad('co',CY-20,78,[[0,'#7A2A12'],[1,'#4A130C']])}${lin('h1',310,470,[[0,t.far[0]],[1,t.far[1]]])}${lin('h2',360,570,[[0,t.near[0]],[1,t.near[1]]])}${drop('ps',3,6,t.shade,.42)}${drop('hs',-4,9,'#0c0410',.3)}</defs>`;
export const sky=`<rect ${field} fill="url(#sky)"/><rect ${field} fill="url(#gl)"/>`;
export const hills=ridge('M-140 384C-40 342 40 330 118 338S250 384 330 378S520 318 652 342V652H-140Z','h1')+ridge('M-140 410C-20 416 70 452 170 444S360 384 470 396S600 432 652 426V652H-140Z','h2');
export const flowerSun=size=>icon(size,0,bloom,`${CX-250} ${CY-250} 500 500`);
/** One colour, for themed icons, the status bar and print. */
const HILL='M10 384C80 350 150 352 214 372S400 396 502 360C440 436 300 448 210 424S80 392 10 384Z';
const flat=[...FRONT.map(a=>ray(a,96,232,33)), `M194 356A62 62 0 0 1 318 366C280 372 236 368 194 356Z`, HILL];
export const mono=c=>flat.map(d=>`<path fill="${c}" d="${d}"/>`).join('');
/** The icon as SVG: [r] is the corner radius on the 512 square. */
export const icon=(size,r=0,layers,box='0 0 512 512',time='sunrise')=>{const t=TIMES[time],art=layers??sky+t.sun+hills; return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}" width="${size}" height="${size}">${paint(t)}${r?`<clipPath id="clip"><rect width="512" height="512" rx="${r}"/></clipPath><g clip-path="url(#clip)">${art}</g>`:art}</svg>`};

if(process.argv[1]&&path.resolve(process.argv[1])===path.resolve('tool/build_icons.mjs')){
  const res='android/app/src/main/res/', chrome=process.argv[2]??'C:/Program Files/Google/Chrome/Application/chrome.exe', run=promisify(execFile);
  const write=(f,s)=>{fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,s)};
  // [k] scales the 512 drawing to the viewport and [o] is where it starts.
  const vector=(dp,k,ox,oy)=>`<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/build_icons.mjs -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="${dp}dp" android:height="${dp}dp" android:viewportWidth="${dp}" android:viewportHeight="${dp}">
    <group android:scaleX="${k}" android:scaleY="${k}" android:translateX="${ox}" android:translateY="${oy}">
${flat.map(d=>`        <path android:fillColor="#FFFFFF" android:pathData="${d}" />`).join('\n')}
    </group>
</vector>
`;
  write(res+'drawable/ic_launcher_monochrome.xml',vector(108,.122,22.8,17.6));
  write(res+'drawable/ic_notification.xml',vector(24,.0458,.28,-.3));
  // One icon for each time of the day; AppIcon.kt chooses.
  const names={sunrise:'ic_launcher',day:'ic_launcher_day',evening:'ic_launcher_evening'};
  for(const n of [...Object.values(names),'ic_launcher_round']) write(`${res}mipmap-anydpi-v26/${n}.xml`,`<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/build_icons.mjs -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/${n.replace('_round','')}_background" />
    <foreground android:drawable="@mipmap/${n.replace('_round','')}_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
`);

  // An optional name filter as the second argument draws only some of them.
  const only=process.argv[3]??'', jobs=[], add=(out,w,h,body,clear=true)=>out.includes(only)&&jobs.push({out,w,h,body,clear});
  add('assets/icon/icon.png',1024,1024,icon(1024),false);
  add('assets/icon/flower.png',600,600,flowerSun(600));
  add('assets/icon/mark.png',384,384,icon(384,116));
  const word=ink=>`<div style="display:flex;align-items:center;gap:56px;height:450px;padding-left:20px;color:${ink}">${icon(400,116)}<div><div style="font:700 208px/1.15 E">ዛሬ</div><div style="font:750 84px/1 F;font-stretch:112%;margin:6px 0 0 6px">Zare</div></div></div>`;
  add('assets/icon/wordmark.png',960,450,word(COFFEE)); add('assets/icon/wordmark_dark.png',960,450,word(CREAM));
  for(const [d,k] of [['m',1],['h',1.5],['xh',2],['xxh',3],['xxxh',4]]){
    const dir=`${res}mipmap-${d}dpi/`, full='-128 -128 768 768';
    add(dir+'ic_launcher_round.png',48*k,48*k,icon(48*k,256));
    for(const [time,n] of Object.entries(names)){
      add(`${dir}${n}.png`,48*k,48*k,icon(48*k,116,undefined,undefined,time));
      add(`${dir}${n}_background.png`,108*k,108*k,icon(108*k,0,sky,full,time),false); add(`${dir}${n}_foreground.png`,108*k,108*k,icon(108*k,0,TIMES[time].sun+hills,full,time));
    }
  }
  const ios='ios/Runner/Assets.xcassets/AppIcon.appiconset/';
  for(const n of fs.readdirSync(ios)){const m=n.match(/-([\d.]+)x[\d.]+@(\d)x\.png$/);if(m){const s=Math.round(m[1]*m[2]);add(ios+n,s,s,icon(s),false)}}
  const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'icons-')).replaceAll('\\','/'), font=f=>'file:///'+path.resolve('assets/fonts/'+f).replaceAll('\\','/');
  let next=0; await Promise.all([0,1,2].map(async i=>{for(let j;(j=jobs[next++]);){
    write(`${tmp}/p${i}.html`,`<meta charset="utf8"><style>@font-face{font-family:E;src:url("${font('NotoSerifEthiopic-VF.ttf')}");font-weight:100 900}@font-face{font-family:F;src:url("${font('RobotoFlex-Regular.ttf')}");font-weight:100 1000;font-stretch:25% 151%}body{margin:0;overflow:hidden}svg{display:block;flex:none}</style>${j.body}`);
    fs.mkdirSync(path.dirname(j.out),{recursive:true});
    await run(chrome,['--headless=new','--disable-gpu','--allow-file-access-from-files',`--user-data-dir=${tmp}/c${i}`,'--hide-scrollbars',...(j.clear?['--default-background-color=00000000']:[]),`--window-size=${j.w},${j.h}`,`--screenshot=${path.resolve(j.out)}`,`file:///${tmp}/p${i}.html`]);
  }}));
  fs.rmSync(tmp,{recursive:true,force:true}); console.log(jobs.length+' images');
}
