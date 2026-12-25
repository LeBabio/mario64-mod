const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const p = await b.newPage(); await p.goto('file://' + __dirname + '/pays.html'); await p.pdf({ path: __dirname + '/../' + (process.argv[2] || 'nouveau_pays') + '.pdf', preferCSSPageSize: true, printBackground: true }); await b.close(); })();
