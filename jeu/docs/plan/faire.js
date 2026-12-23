// Les plans du jeu sur papier (A4 paysage) :  node faire.js plan.html plan_du_jeu.pdf ; node faire.js grand.html grand_plan.pdf
const { chromium } = require('playwright'); const path = require('path');
const [page, sortie] = [process.argv[2] || 'plan.html', process.argv[3] || 'plan_du_jeu.pdf'];
(async () => {
  const b = await chromium.launch(); const g = await b.newPage({ viewport: { width: 1122, height: 794 } });
  await g.goto('file://' + path.join(__dirname, page)); await g.evaluate(() => document.fonts.ready);
  const r = await g.evaluate(() => [...document.querySelectorAll('.page')].map(p => { const h = p.getBoundingClientRect(), d = [];
    for (const e of p.querySelectorAll('*')) { const r = e.getBoundingClientRect(); if (r.bottom > h.bottom - 6 || r.right > h.right - 6) d.push(e.tagName + ' ' + Math.round(r.bottom - h.bottom) + ' ' + (e.textContent || '').slice(0, 30));
      if (e.clientWidth && (e.scrollWidth > e.clientWidth + 2 || e.scrollHeight > e.clientHeight + 3) && getComputedStyle(e).display !== 'inline') d.push('déborde ' + e.tagName + '.' + e.className + ' ' + (e.scrollHeight - e.clientHeight) + ' ' + (e.textContent || '').trim().slice(0, 30)); }
    return d.slice(0, 7); }));
  r.forEach((d, i) => console.log('page', i + 1, d.length ? d : 'tient'));
  await g.pdf({ path: path.join(__dirname, '..', sortie), width: '297mm', height: '210mm', printBackground: true });
  await b.close();
})();
