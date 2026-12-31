// Makes the store graphics, brand files and social posts from real screenshots
// in brand/source, the app's colours, patterns and fonts. The landscapes come from
//   flutter test tool/render_scenes_test.dart
//   node tool/build_brand.mjs [name filter] [chrome.exe]
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {COLORS,COFFEE,CREAM,BERRY,DUSK,EMBER,SUN,GLOW,flower,flowerSun,icon,mono,svg} from './build_icons.mjs';

const run=promisify(execFile), filter=process.argv[2]??'', chrome=process.argv[3]??'C:/Program Files/Google/Chrome/Application/chrome.exe';
const data=JSON.parse(fs.readFileSync('assets/data/calendar.json','utf8'));
const url=f=>'file:///'+path.resolve(f).replaceAll('\\','/');
const COTTON='#F6F6F3';
const lum=h=>{const c=[1,3,5].map(i=>parseInt(h.slice(i,i+2),16)/255).map(v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4);return .2126*c[0]+.7152*c[1]+.0722*c[2]};
const on=h=>lum(h)>.3?COFFEE:'#FFFFFF';
const mix=(a,b,t)=>'#'+[1,3,5].map(i=>Math.round(parseInt(a.slice(i,i+2),16)*(1-t)+parseInt(b.slice(i,i+2),16)*t).toString(16).padStart(2,'0')).join('');

/** A woven band, as in lib/ui/paint.dart, for one month's pattern. */
function tibeb(month,w,cell,main,tint,ink,rows=1){
  const q=data.tibeb[month-1]; let out='';
  for(let r=0;r<9*rows;r++) for(let c=0;c<Math.ceil(w/cell);c++){
    const rr=r%8,cc=c%12,ch=q[rr>4?8-rr:rr][cc>6?12-cc:cc];
    if(ch!=='.') out+=`<rect x="${c*cell}" y="${r*cell}" width="${cell+.3}" height="${cell+.3}" fill="${ch==='1'?main:ch==='2'?tint:ink}"/>`;
  }
  return `<svg width="${w}" height="${9*rows*cell}" style="display:block" shape-rendering="crispEdges">${out}</svg>`;
}
const band=(m,w,cell,bg,rows)=>{const o=on(bg);return tibeb(m,w,cell,o,mix(bg,o,.45),mix(bg,o,.75),rows)};
let uid=0; const own=s=>{const n='u'+uid++; return s.replace(/id="(\w+)"/g,(_,i)=>`id="${i}${n}"`).replace(/url\(#(\w+)\)/g,(_,i)=>`url(#${i}${n})`)};
const box=(size,body,style='')=>`<div style="width:${size}px;height:${size}px;flex:none;line-height:0;${style}">${body}</div>`;
/** The flower alone, the app icon, and the year view's flower with one colour for each month. */
const bloom=(size,style)=>box(size,own(flowerSun(size)),style);
const tile=(size,time='sunrise',style)=>box(size,own(icon(size,116,undefined,undefined,time)),style);
const year=(size,heart,style)=>box(size,svg(108,108,flower(54,54,53.5,heart)).replace(/width="108" height="108"/,`width="${size}" height="${size}"`),style);
const sky=(...c)=>`linear-gradient(${c.join(',')})`, scene=n=>`url('${url(`brand/source/scenes/${n}.png`)}') center/cover`;
const DAWN=sky(BERRY,'#B3233A 50%',EMBER), NIGHT=sky('#120A2C','#3D1D5C 55%','#C4524A'), NOON=sky('#1767A8','#4FA6D8 55%','#CDEBEF');
const css=`@font-face{font-family:Flex;src:url("${url('assets/fonts/RobotoFlex-Regular.ttf')}");font-weight:100 1000;font-stretch:25% 151%}
@font-face{font-family:Eth;src:url("${url('assets/fonts/NotoSerifEthiopic-VF.ttf')}");font-weight:100 900;unicode-range:U+1200-139F,U+2D80-2DDF}
@font-face{font-family:EthS;src:url("${url('assets/fonts/NotoSansEthiopic-VF.ttf')}");font-weight:100 900;unicode-range:U+1200-139F,U+2D80-2DDF}
*{box-sizing:border-box;margin:0}body{overflow:hidden;font-family:EthS,Flex;color:${COFFEE}}
.h{font-family:Eth,Flex;font-weight:800;font-stretch:112%;line-height:1.12;text-wrap:balance}.am .h,.h.am{font-weight:700;line-height:1.32}
.c{position:absolute}.f{display:flex}`;
const phone=(src,w)=>`<div style="width:${w}px;border-radius:${w*.078}px;padding:${w*.018}px;background:#0d0a09;box-shadow:0 ${w*.03}px ${w*.09}px rgba(20,12,8,.32)"><img src="${url(src)}" style="display:block;width:100%;border-radius:${w*.062}px"></div>`;
const W=(n,w,style='')=>`<img src="${url(`brand/source/widgets/${n}.png`)}" style="display:block;width:${w}px;${style}">`;
/** A woven band in gold, for the gradients. */
const gold=(m,w,cell,rows)=>tibeb(m,w,cell,SUN,'rgba(255,198,26,.45)',CREAM,rows);
const jobs=[]; const add=(out,w,h,bg,body,cls='')=>jobs.push({out,w,h,html:`<meta charset="utf8"><style>${css}</style><body class="${cls}" style="width:${w}px;height:${h}px;background:${bg};position:relative">${body}</body>`});

// ---- Google Play ------------------------------------------------------------
const play=l=>`brand/play_store/${l==='am'?'amharic':'english'}/`;
// The phone pictures are one long landscape cut into eight, from sunrise to night.
// Phones lie across the cuts, so that each picture continues in the next one.
const PW=1080, PH=1920, LONG=PW*8;
const wave=(y,amp,k,p)=>{let d=`M0 ${PH}`; for(let x=0;x<=LONG;x+=40) d+=`L${x} ${(y+amp*Math.sin(x/k+p)+amp*.45*Math.sin(x/k*2.3+p*2)).toFixed(1)}`; return d+`L${LONG} ${PH}Z`};
/** [from, full, full, to] says where along the landscape each time of the day is seen. */
const times=[
  [[-2,-1,1.1,2.3],['#5B1238','#B3233A 38%','#F26A2E 72%','#FFB347'],['#8E2C4C','#5B1840','#2A0A1C']],
  [[1.1,2.3,3.6,4.7],['#155E9C','#3D93CB 40%','#8CCBE6 74%','#E9F3DC'],['#5FAE72','#2F7F56','#124A37']],
  [[3.6,4.7,5.3,6.1],['#8A3210','#D46A1C 42%','#F9A83A 74%','#FFDD8C'],['#B4612A','#7C3A1C','#3E1A10']],
  [[5.3,6.1,9,10],['#120A2C','#38195A 45%','#8A3560 74%','#DB6A4C'],['#4A2358','#2C1444','#130822']],
];
const STARS=Array.from({length:46},(_,i)=>`<circle cx="${6500+(i*733)%2100}" cy="${30+(i*397)%1100}" r="${2+i%3}" fill="#FFF1D0" opacity="${.45+(i%5)*.12}"/>`).join('');
const landscape=times.map(([[a,b,c,d],sky4,land],t)=>`<div class="c" style="inset:0;-webkit-mask-image:linear-gradient(90deg,transparent ${a*12.5}%,#000 ${b*12.5}%,#000 ${c*12.5}%,transparent ${d*12.5}%)"><div class="c" style="inset:0;background:${sky(...sky4)}"></div>${t?'':`<div class="c" style="left:690px;top:560px">${bloom(1300)}</div>`}<svg class="c" style="left:0;top:0" width="${LONG}" height="${PH}">${t===3?STARS+'<path transform="translate(5930 330) scale(1.9)" d="M414 58A62 62 0 1 0 470 146A52 52 0 1 1 414 58Z" fill="#FFEFC4"/>':''}<path d="${wave(1290,46,420,.4)}" fill="${land[0]}"/><path d="${wave(1480,52,330,2)}" fill="${land[1]}"/><path d="${wave(1690,38,470,4)}" fill="${land[2]}"/></svg></div>`).join('');
/** A phone seen at an angle. x and y are its centre in the landscape. */
const tilted=([src,x,y,w,rz,ry=0,rx=8])=>{
  const h=w*2.16, side=ry<0?1:-1, edge=Array.from({length:15},(_,i)=>`${side*(i+1)*.9}px ${(i+1)*.35}px 0 ${i>12?'#2a2523':i%14<2?'#8d8783':'#5d5754'}`).join(',');
  return `<div class="c" style="left:${x-w/2}px;top:${y-h/2}px;width:${w}px;transform:perspective(3600px) rotateX(${rx}deg) rotateY(${ry}deg) rotateZ(${rz}deg)"><div style="border-radius:${w*.105}px;padding:${w*.022}px;background:#0b0908;box-shadow:inset 0 0 0 2px #6f6864,${edge},${side*30}px 60px 90px 10px rgba(12,4,10,.5)"><img src="${url(`brand/source/${src}.png`)}" style="display:block;width:100%;border-radius:${w*.085}px"></div></div>`;
};
const PHONES=l=>[
  ['home',760,-10,18], ['today',1920,-10,18], ['month',3040,10,-18], ['year',4130,10,-18],
  ['studio',5240,-10,18], ['holidays',6340,-10,18], ['greeting',7400,10,-18], ['bahire',8260,-6,12],
].map(([src,x,rz,ry])=>[`${l}/${src}`,x,1400,900,rz,ry]);
const shots=[
  ['home','The Ethiopian calendar on your home screen','የኢትዮጵያ ቀን መቁጠሪያ በመነሻ ገጽዎ ላይ'],
  ['today','Today, in Ethiopian time','ዛሬ፣ በኢትዮጵያ ሰዓት'],
  ['month','Two calendars in one view','ሁለት ቀን መቁጠሪያ በአንድ ገጽ'],
  ['year','A whole year in bloom','ዓመቱ እንደ አበባ'],
  ['studio','26 widgets to make your own','26 ዊጀቶች በሚወዱት መልክ'],
  ['holidays','Every holiday and fast','በዓላትና አጽዋማት በሙሉ'],
  ['greeting','Send a card for the feast','ለበዓሉ የምኞት ካርድ ይላኩ'],
  ['bahire','See how Fasika is worked out','ፋሲካ እንዴት እንደሚወጣ ይመልከቱ'],
];
const long=(l,from=0,to=8)=>{
  const am=l==='am', near=x=>x>from*PW-900&&x<to*PW+900;
  return landscape+PHONES(am?'am':'en').filter(p=>near(p[1])).map(tilted).join('')
    +shots.map(([,en,amh],i)=>`<div class="c h ${am?'am':''}" style="left:${i*PW+72}px;top:84px;width:900px;color:#fff;font-size:${am?80:86}px;text-wrap:balance">${am?amh:en}</div>`).join('');
};
for(const l of ['en-US','am']){
  shots.forEach(([s],i)=>add(`${play(l)}phone_screenshots/${i+1}_${s}.png`,PW,PH,BERRY,`<div class="c" style="left:${-i*PW}px;top:0;width:${LONG}px;height:${PH}px;overflow:hidden">${long(l,i,i+1)}</div>`));
  // All eight side by side, to look at and to share.
  add(`brand/promo/store_${l.slice(0,2)}_4320x960.png`,LONG/2,PH/2,BERRY,`<div class="c" style="left:0;top:0;width:${LONG}px;height:${PH}px;overflow:hidden;transform:scale(.5);transform-origin:0 0">${long(l)}</div>`);
}
for(const l of ['en-US','am']){
  const am=l==='am';
  add(`${play(l)}icon.png`,512,512,BERRY,box(512,own(icon(512))));
  add(`${play(l)}feature_graphic.png`,1024,500,scene('feature'),`<div class="c" style="left:56px;top:56px;width:520px;color:#fff"><div class="h ${am?'am':''}" style="font-size:${am?112:120}px;line-height:1.1">${am?'ዛሬ':'Zare'}</div>
    <div class="h ${am?'am':''}" style="font-size:${am?34:35}px;font-weight:650;margin-top:10px">${am?'የኢትዮጵያ ቀን መቁጠሪያ<br>ለመነሻ ገጽዎ':'The Ethiopian calendar<br>for your home screen'}</div></div>`);
}

// Foldable screenshots stay just as the app drew them, in the shapes Google asks for.
// They are redrawn only because Google Play does not take pictures with alpha.
for(const l of ['en-US','am']){
  const from=`brand/source/${l.slice(0,2)}/`;
  for(const f of fs.readdirSync(from).filter(f=>f.startsWith('fold_'))){
    const b=fs.readFileSync(from+f), w=b.readUInt32BE(16), h=b.readUInt32BE(20);
    add(`${play(l)}foldable_screenshots/${f.slice(5)}`,w,h,'#fff',`<img src="${url(from+f)}" style="display:block;width:${w}px">`);
  }
}

// ---- Logo files -------------------------------------------------------------
const L='brand/logo/', wm=(ink,am)=>`<div class="f" style="height:100%;align-items:center;gap:44px;padding:0 30px">${bloom(380)}<div class="h ${am?'am':''}" style="font-size:${am?230:250}px;color:${ink}">${am?'ዛሬ':'Zare'}</div></div>`;
const TIME=['sunrise','day','evening'];
if(!filter||'logo'.includes(filter)){
  fs.mkdirSync(L,{recursive:true});
  fs.writeFileSync(L+'mark.svg',flowerSun(500));
  fs.writeFileSync(L+'mark_black.svg',svg(512,512,mono('#000000'))); fs.writeFileSync(L+'mark_white.svg',svg(512,512,mono('#FFFFFF')));
  for(const t of TIME) fs.writeFileSync(`${L}icon_${t}.svg`,icon(512,116,undefined,undefined,t));
}
for(const am of [false,true]) for(const dark of [false,true]) add(`${L}wordmark_${am?'am':'en'}${dark?'_on_dark':''}.png`,am?980:1180,440,'transparent',wm(dark?CREAM:COFFEE,am));
for(const t of TIME) add(`${L}icon_${t}_1024.png`,1024,1024,BERRY,box(1024,own(icon(1024,0,undefined,undefined,t))));

// ---- Social -----------------------------------------------------------------
const S='brand/social/', small=(am=false)=>`<div class="f" style="gap:18px;align-items:center;color:#fff">${bloom(76)}<div class="h ${am?'am':''}" style="font-size:44px">${am?'ዛሬ':'Zare'}</div></div>`;
add(S+'profile.png',1080,1080,BERRY,box(1080,own(icon(1080))));
const cover=(n,w,h,img,x)=>add(S+n,w,h,scene(img),`<div class="c" style="left:${w*x}px;top:${h*.11}px;color:#fff"><div class="h" style="font-size:${h*.21}px;line-height:1.1">Zare</div><div class="h" style="font-size:${h*.075}px;margin-top:${h*.02}px;font-weight:650">The Ethiopian calendar<br>for your home screen</div></div>`);
cover('cover_x_1500x500.png',1500,500,'wide',.07); cover('cover_facebook_1640x624.png',1640,624,'wide',.12); cover('cover_linkedin_1584x396.png',1584,396,'strip',.25);

const post=(n,bg,body,cls='')=>add(S+n,1080,1080,bg,body,cls);
post('post_1_launch.png',scene('square_sunrise'),`<div class="c" style="left:0;right:0;top:48px;text-align:center;color:#fff"><div class="h am" style="font-size:128px;line-height:1.15">ዛሬ</div><div class="h" style="font-size:44px;font-weight:650">Meet Zare, your Ethiopian calendar</div></div>`);
post('post_2_widgets.png',DAWN,`<div class="c h" style="left:90px;top:46px;font-size:84px;color:#fff">26 widgets</div>
  <div class="c f" style="left:90px;top:172px;gap:20px;width:900px;flex-wrap:wrap">${W('TodayWidget',440)}${W('ClockWidget',440)}<div style="width:440px;display:grid;gap:20px">${W('MonthWidget',440)}</div><div style="width:440px;display:grid;gap:20px;align-content:start">${W('FastingWidget',440)}<div class="f" style="gap:20px">${W('GeezWidget',210)}${W('EventWidget',210)}</div></div></div>
  <div class="c" style="left:90px;bottom:40px">${small()}</div><div class="c" style="right:90px;bottom:58px;color:#fff;font-size:32px;font-weight:600">Free on Android</div>`);
post('post_3_year.png',CREAM,`<div class="c" style="left:165px;top:64px">${year(750,COFFEE)}</div><div class="c h" style="left:0;right:0;bottom:120px;text-align:center;font-size:66px">12 big petals. 1 small one.</div><div class="c" style="left:0;right:0;bottom:62px;text-align:center;font-size:36px;font-weight:500">The Ethiopian year, with Pagume in its place</div>`);
post('post_4_clock.png',DAWN,`<div class="c" style="left:60px;top:590px">${bloom(960)}</div><div class="c h" style="left:70px;right:70px;top:78px;font-size:68px;color:#fff;text-align:center;white-space:nowrap">The day starts at sunrise</div><div class="c" style="left:140px;top:226px">${W('ClockWidget',800,'filter:drop-shadow(0 20px 40px rgba(0,0,0,.4))')}</div>`);
post('post_5_holidays.png',sky('#93350F','#DB7420 55%','#FFD069'),`<div class="c h" style="left:70px;top:90px;width:470px;font-size:86px;color:#fff">Never miss a feast</div><div class="c" style="left:72px;top:470px;width:400px;color:#fff;font-size:40px;line-height:1.4;font-weight:600">Public, Orthodox, Islamic and cultural days, for any year</div><div class="c" style="left:-150px;top:830px">${bloom(520)}</div><div class="c" style="right:64px;top:90px">${phone('brand/source/en/holidays.png',470)}</div>`);
post('post_6_languages.png',sky('#0F4F85','#2F86BE 60%','#8CCBE6'),`<div class="c" style="left:620px;top:610px">${bloom(700)}</div><div class="c" style="left:70px;top:80px;color:#fff">${['አማርኛ','Afaan Oromoo','ትግርኛ','English'].map(t=>`<div class="h" style="font-size:118px;line-height:1.4">${t}</div>`).join('')}</div><div class="c" style="left:70px;bottom:64px">${small()}</div>`);
post('post_7_icon.png',NIGHT,`<div class="c h" style="left:80px;right:80px;top:110px;font-size:84px;color:#fff;text-align:center">An icon that follows the day</div><div class="c f" style="left:75px;top:430px;gap:45px">${[['sunrise','Morning'],['day','Midday'],['evening','Evening']].map(([t,n])=>`<div>${tile(280,t,'filter:drop-shadow(0 16px 28px rgba(0,0,0,.4))')}<div style="color:#fff;font-size:38px;font-weight:650;text-align:center;margin-top:34px">${n}</div></div>`).join('')}</div><div class="c f" style="left:0;right:0;bottom:70px;justify-content:center">${small()}</div>`);
// Holiday greetings ready to post: Amharic wording as in the app's cards.
const wish=(n,m,am,en)=>post(n,COLORS[m-1],`<div class="c" style="top:0">${band(m,1080,10,COLORS[m-1],2)}</div><div class="c" style="bottom:0">${band(m,1080,10,COLORS[m-1],2)}</div><div class="c f" style="inset:190px 70px;flex-direction:column;justify-content:center;text-align:center;color:${on(COLORS[m-1])}"><div class="h am" style="font-size:96px">${am}</div><div class="h" style="font-size:46px;margin-top:30px;font-weight:650">${en}</div><div class="f" style="margin-top:52px;gap:16px;align-items:center;justify-content:center">${tile(64)}<div class="h" style="font-size:32px">Zare</div></div></div>`);
wish('greeting_enkutatash.png',1,'እንኳን ለአዲሱ ዓመት በሰላም አደረሳችሁ!','Happy Ethiopian New Year!');
wish('greeting_genna.png',4,'እንኳን ለብርሃነ ልደቱ በሰላም አደረሳችሁ!','Merry Genna!');
wish('greeting_timket.png',5,'እንኳን ለብርሃነ ጥምቀቱ በሰላም አደረሳችሁ!','Happy Timket!');
wish('greeting_fasika.png',8,'እንኳን ለብርሃነ ትንሣኤው በሰላም አደረሳችሁ!','Happy Fasika!');
wish('greeting_eid.png',11,'ኢድ ሙባረክ!','Eid Mubarak!');
const story=(n,bg,title,shot,am)=>add(S+n,1080,1920,bg,`<div class="c" style="top:0">${gold(1,1080,9,2)}</div><div class="c f" style="left:70px;right:70px;top:162px;height:368px;align-items:center;justify-content:center;text-align:center;color:#fff"><div class="h ${am?'am':''}" style="font-size:${am?84:80}px">${title}</div></div><div class="c" style="left:190px;top:530px">${phone(shot,700)}</div>`);
story('story_1.png',DAWN,'The Ethiopian calendar for your home screen','brand/source/en/home.png');
story('story_2_am.png',NOON,'የኢትዮጵያ ቀን መቁጠሪያ ለመነሻ ገጽዎ','brand/source/am/home.png',true);
add(S+'story_3_am.png',1080,1920,scene('story_sunrise'),`<div class="c" style="left:0;right:0;top:260px;text-align:center;color:#fff"><div class="h am" style="font-size:240px;line-height:1.15">ዛሬ</div><div class="h am" style="font-size:60px;font-weight:650;margin-top:10px">የኢትዮጵያ ቀን መቁጠሪያ</div></div>`);

// ---- Promo and overview -----------------------------------------------------
add('brand/promo/promo_1920x1080.png',1920,1080,scene('promo'),`<div class="c" style="left:110px;top:74px;color:#fff"><div class="h" style="font-size:150px;line-height:1.1">Zare</div><div class="h" style="font-size:46px;font-weight:650;margin-top:8px">The Ethiopian calendar for your home screen</div></div>
  <div class="c" style="left:1110px;top:226px">${phone('brand/source/en/home.png',370)}</div><div class="c" style="left:1505px;top:110px">${phone('brand/source/en/year.png',370)}</div>`);
add('docs/screens.png',1840,800,COTTON,`<div class="f" style="gap:32px;padding:32px">${['onboarding','today','month','year','dark'].map(s=>phone(`brand/source/en/${s}.png`,329)).join('')}</div>`);
add('docs/widgets.png',1840,1044,'#5B7F95',`<div class="f" style="gap:32px;padding:44px;align-items:flex-start"><div style="display:grid;gap:32px">${W('TodayWidget',560)}${W('ClockWidget',560)}${W('YearDotsWidget',560)}</div><div style="display:grid;gap:32px">${W('MonthWidget',560)}${W('ProgressEthiopianWidgetProvider',560)}</div><div style="display:grid;gap:32px">${W('DualWidget',560)}${W('FastingWidget',560)}<div class="f" style="gap:32px">${W('GeezWidget',264)}${W('EventWidget',264)}</div></div></div>`);
const names=data.months.en;
const chip=(c,n,h)=>`<div style="background:${c};color:${on(c)};height:${h}px;border-radius:14px;padding:12px;font-size:18px;font-weight:650">${n}<br><span style="font-weight:450;font-size:16px">${c}</span></div>`;
add('brand/brand_sheet.png',1920,1080,COTTON,`<div class="c" style="left:0;top:0;width:640px;height:1080px;background:${scene('story_sunrise')}"></div>
  <div class="c" style="left:0;width:640px;top:110px;text-align:center;color:#fff"><div class="h am" style="font-size:150px;line-height:1.15">ዛሬ</div><div class="h" style="font-size:72px">Zare</div></div>
  <div class="c f" style="left:710px;top:64px;gap:34px">${TIME.map(t=>tile(230,t)).join('')}${box(230,svg(512,512,mono(COFFEE)).replace(/width="512" height="512"/,'width="230" height="230"'))}</div>
  <div class="c" style="left:710px;top:340px;width:1140px;display:grid;grid-template-columns:repeat(7,1fr);gap:12px">${[[BERRY,'Berry'],[DUSK,'Dusk'],[EMBER,'Ember'],[SUN,'Sun'],[GLOW,'Glow'],[CREAM,'Cream'],[COFFEE,'Coffee']].map(([c,n])=>chip(c,n,130)).join('')}</div>
  <div class="c" style="left:710px;top:516px;width:1140px;display:grid;grid-template-columns:repeat(7,1fr);gap:12px">${COLORS.map((c,i)=>chip(c,names[i],84)).join('')}</div>
  <div class="c" style="left:710px;top:740px;width:1140px;display:grid;grid-template-columns:repeat(2,1fr);gap:16px 24px">${[1,2,3,4,5,6].map(m=>`<div style="overflow:hidden;border-radius:10px">${band(m,558,9,COLORS[m-1]).replace('style="display:block"',`style="display:block;background:${COLORS[m-1]}"`)}</div>`).join('')}</div>`);

/** Google Play wants a 32-bit icon, but Chrome drops alpha when nothing is see-through. */
function addAlpha(file){
  const b=fs.readFileSync(file); if(b[25]!==2) return;
  const w=b.readUInt32BE(16),h=b.readUInt32BE(20),idat=[]; for(let p=8;p<b.length;){const n=b.readUInt32BE(p); if(b.toString('latin1',p+4,p+8)==='IDAT') idat.push(b.subarray(p+8,p+8+n)); p+=n+12;}
  const raw=zlib.inflateSync(Buffer.concat(idat)),row=w*3,px=Buffer.alloc(row*h),out=Buffer.alloc((w*4+1)*h);
  for(let y=0;y<h;y++) for(let x=0,t=raw[y*(row+1)];x<row;x++){
    const a=x>2?px[y*row+x-3]:0,u=y?px[(y-1)*row+x]:0,c=x>2&&y?px[(y-1)*row+x-3]:0,p=a+u-c,pa=Math.abs(p-a),pu=Math.abs(p-u),pc=Math.abs(p-c);
    px[y*row+x]=raw[y*(row+1)+1+x]+[0,a,u,(a+u)>>1,pa<=pu&&pa<=pc?a:pu<=pc?u:c][t];
  }
  for(let i=0;i<w*h;i++){const o=(i/w|0)*(w*4+1)+1+(i%w)*4; px.copy(out,o,i*3,i*3+3); out[o+3]=255;}
  const chunk=(t,d)=>{const c=Buffer.concat([Buffer.from(t),d]),n=Buffer.alloc(4),k=Buffer.alloc(4); n.writeUInt32BE(d.length); k.writeUInt32BE(zlib.crc32(c)); return Buffer.concat([n,c,k])};
  const head=Buffer.from(b.subarray(16,29)); head[9]=6;
  fs.writeFileSync(file,Buffer.concat([b.subarray(0,8),chunk('IHDR',head),chunk('IDAT',zlib.deflateSync(out,{level:9})),chunk('IEND',Buffer.alloc(0))]));
}
const todo=jobs.filter(j=>j.out.includes(filter)), tmp=fs.mkdtempSync(path.join(os.tmpdir(),'brand-'));
let next=0; await Promise.all([0,1,2].map(async k=>{for(let j;(j=todo[next++]);){
  fs.mkdirSync(path.dirname(j.out),{recursive:true}); const page=`${tmp}/p${k}.html`; fs.writeFileSync(page,j.html);
  await run(chrome,['--headless=new','--disable-gpu','--allow-file-access-from-files',`--user-data-dir=${tmp}/c${k}`,'--hide-scrollbars','--default-background-color=00000000',`--window-size=${j.w},${j.h}`,`--screenshot=${path.resolve(j.out)}`,url(page)]);
  if(j.out.endsWith('/icon.png')) addAlpha(j.out);
}}));
fs.rmSync(tmp,{recursive:true,force:true}); console.log(todo.length+' images');
