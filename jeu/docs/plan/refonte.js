// L'audit en PDF (A4 debout) :  python3 refonte.py && node refonte.js
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const b = await chromium.launch(); const g = await b.newPage();
  await g.goto('file://' + path.join(__dirname, 'refonte.html')); await g.evaluate(() => document.fonts.ready);
  await g.pdf({ path: path.join(__dirname, '..', 'audit_refonte.pdf'), preferCSSPageSize: true, printBackground: true });
  await b.close();
})();
