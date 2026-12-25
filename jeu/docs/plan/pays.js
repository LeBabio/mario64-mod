const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const p = await b.newPage(); await p.goto('file://' + __dirname + '/pays.html'); await p.pdf({ path: __dirname + '/../nouveau_pays.pdf', preferCSSPageSize: true, printBackground: true }); await b.close(); })();
