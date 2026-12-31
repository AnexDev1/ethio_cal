// Lays PNGs out in one HTML page for a quick look:  node tool/contact_sheet.mjs dir out.html [bg]
import fs from 'node:fs';
const [dir,out,bg='#5b7f95']=process.argv.slice(2);
fs.writeFileSync(out,`<body style="margin:12px;background:${bg};font:11px sans-serif;color:#fff;display:flex;flex-wrap:wrap;gap:12px;align-items:flex-start">`+
 fs.readdirSync(dir).filter(f=>f.endsWith('.png')).map(f=>`<div>${f.replace('.png','')}<br><img style="zoom:.42" src="data:image/png;base64,${fs.readFileSync(dir+'/'+f).toString('base64')}"></div>`).join(''));
