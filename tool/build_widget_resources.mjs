// Writes each widget's metadata, picker names and manifest entries.
// Run after adding a widget to Kinds.kt:  node tool/build_widget_resources.mjs
import fs from 'node:fs';
const kotlin='android/app/src/main/kotlin/', res='android/app/src/main/res/', manifest='android/app/src/main/AndroidManifest.xml';
const T={light:['Light','ነጭ'],dark:['Dark','ጥቁር'],glass:['Glass','ብርጭቆ'],glass_dark:['Dark glass','ጥቁር ብርጭቆ']};
const orig=(base,cls,key,en,am,size,enD,amD)=>[['light',''],['dark','Dark'],['glass','Glassy'],['glass_dark','GlassyDark']].map(([t,s])=>
  ({cls:'.'+cls.replace('*',s),key:`${key}_${t}`,en:`${en}, ${T[t][0].toLowerCase()}`,am:`${am} · ${T[t][1]}`,size,enD,amD}));
const w=(cls,key,en,am,size,enD,amD)=>({cls:'.widget.'+cls,key,en,am,size,enD,amD});
const all=[
  w('TodayWidget','today','Today','ዛሬ',[4,2],'The day, its fast or feast, and what comes next','ዕለቱ፣ ጾሙ ወይም በዓሉ እና ቀጣዩ'),
  w('MonthWidget','month','Month','ወር',[4,4],'The full Ethiopian month with holidays','ሙሉ የወሩ ቀን መቁጠሪያ ከበዓላት ጋር'),
  w('ClockWidget','clock','Ethiopian clock','የኢትዮጵያ ሰዓት',[4,2],'Live time, counted the Ethiopian way','በኢትዮጵያ አቆጣጠር የሚሄድ ሰዓት'),
  w('HolidayWidget','holiday','Next holiday','ቀጣይ በዓል',[4,2],'Days until the next holiday','እስከ ቀጣዩ በዓል የቀሩ ቀናት'),
  w('YearDotsWidget','year','Year in dots','ዓመቱ በነጥቦች',[4,2],'Every day of the year, one dot each','እያንዳንዱ የዓመቱ ቀን በአንድ ነጥብ'),
  w('DualWidget','dual','Two calendars','ሁለት ቀን መቁጠሪያ',[4,2],'Ethiopian and Gregorian side by side','የኢትዮጵያና የጎርጎርዮስ ጎን ለጎን'),
  w('FastingWidget','fasting','Fasting','ጾም',[4,2],'Today’s fast, or how long until the next','የዛሬ ጾም ወይም ቀጣዩ ጾም'),
  w('AgendaWidget','agenda','Coming up','በቅርቡ',[4,3],'Your events and upcoming holidays','ዝግጅቶችዎና መጪ በዓላት'),
  w('EventWidget','event','Countdown','ቀን ቆጣሪ',[2,2],'Days until an event you pinned','እስከ መረጡት ዝግጅት የቀሩ ቀናት'),
  w('GeezWidget','geez','Ge’ez day','የግእዝ ቁጥር',[2,2],'Today’s date as a Ge’ez numeral','የዛሬ ቀን በግእዝ ቁጥር'),
  ...orig('','MyHomeWidget*Provider','date','Date','ቀን',[2,2],'The Ethiopian date and weekday','የኢትዮጵያ ቀንና ዕለት'),
  ...orig('','MyHomeWidgetDay*Provider','day','Weekday','ዕለት',[2,1],'The weekday, large','ዕለቱ በትልቁ'),
  ...orig('','ProgressEthiopianWidget*Provider','eth_progress','Ethiopian progress','የኢትዮጵያ ጊዜ ሂደት',[4,2],'How much of the day, week, month and year has passed','ከቀኑ፣ ከሳምንቱ፣ ከወሩና ከዓመቱ ምን ያህል አለፈ'),
  ...orig('','ProgressGregorianWidget*Provider','greg_progress','Gregorian progress','የጎርጎርዮስ ጊዜ ሂደት',[4,2],'Day, week, month and year progress','የቀን፣ ሳምንት፣ ወርና ዓመት ሂደት'),
];
if(all.length!==26) throw new Error('expected 26 widgets, got '+all.length);
const dp=n=>({1:57,2:130,3:203,4:276}[n]);
for(const x of all) fs.writeFileSync(`${res}xml/widget_${x.key}.xml`,`<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools"
    android:configure="@CONFIG@"
    android:description="@string/widget_${x.key}_about"
    android:initialLayout="@layout/widget_${x.key==='clock'?'clock':'image'}"
    android:minWidth="${dp(x.size[0])}dp"
    android:minHeight="${dp(x.size[1])}dp"
    android:minResizeWidth="57dp"
    android:minResizeHeight="57dp"
    android:previewImage="@drawable/preview_${x.key}"
    android:resizeMode="horizontal|vertical"
    android:targetCellWidth="${x.size[0]}"
    android:targetCellHeight="${x.size[1]}"
    android:updatePeriodMillis="1800000"
    android:widgetCategory="home_screen"
    android:widgetFeatures="reconfigurable|configuration_optional"
    tools:targetApi="31" />
`.replace('@CONFIG@',(fs.readFileSync('android/app/build.gradle.kts','utf8').match(/namespace = "(.+?)"/)||[])[1]+'.WidgetConfigActivity'));
const esc=s=>s.replace(/&/g,'&amp;');
for(const [dir,k,app] of [['values','en','app_name_en'],['values-am','am','app_name_am']]){
  fs.mkdirSync(res+dir,{recursive:true});
  fs.writeFileSync(`${res}${dir}/widget_strings.xml`,`<?xml version="1.0" encoding="utf-8"?>\n<resources>\n${all.map(x=>`    <string name="widget_${x.key}">${esc(x[k])}</string>\n    <string name="widget_${x.key}_about">${esc(x[k+'D'])}</string>`).join('\n')}\n</resources>\n`);
}
const m=fs.readFileSync(manifest,'utf8');
const block=all.map(x=>`        <receiver
            android:name="${x.cls}"
            android:exported="true"
            android:label="@string/widget_${x.key}">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/widget_${x.key}" />
        </receiver>`).join('\n');
fs.writeFileSync(manifest,m.replace(/<!-- widgets:start -->[\s\S]*<!-- widgets:end -->/,`<!-- widgets:start -->\n${block}\n        <!-- widgets:end -->`));
fs.writeFileSync('tool/widget_keys.json',JSON.stringify(Object.fromEntries(all.map(x=>[x.cls.split('.').pop(),x.key])),null,1));
