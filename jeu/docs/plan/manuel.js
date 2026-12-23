// Le manuel sur papier (A4 paysage), appelé par outils/manuel.py :  node manuel.js page.html manuel.pdf
const { chromium } = require('playwright');
const [page, sortie] = [process.argv[2], process.argv[3]];
(async () => {
  const b = await chromium.launch(); const g = await b.newPage({ viewport: { width: 1047, height: 718 } });
  await g.emulateMedia({ media: 'print' });
  await g.goto('file://' + page, { waitUntil: 'load', timeout: 180000 }); await g.evaluate(() => document.fonts.ready);
  const r = await g.evaluate(() => { const d = [];
    for (const f of document.querySelectorAll('[data-fit]')) {                      // une liste trop longue rapetisse jusqu'à tenir, puis passe sur deux colonnes
      const p = f.closest('.page').getBoundingClientRect(), bas = p.bottom - 2; let t = parseFloat(getComputedStyle(f).fontSize);
      const tient = () => f.scrollHeight <= f.clientHeight + 1 && f.getBoundingClientRect().bottom <= bas + 1 && ![...f.children].some(e => e.getBoundingClientRect().bottom > bas);
      const plein = t;
      const min = t * 0.8; while (!tient() && t > min) { t -= 0.2; f.style.fontSize = t + 'px'; f.querySelectorAll('table').forEach(x => x.style.fontSize = t + 'px'); }
      if (!tient() && f.classList.contains('cote')) { f.classList.add('colonnes'); t = plein; f.style.fontSize = t + 'px'; const ok = () => f.scrollWidth <= f.clientWidth + 1 && f.scrollHeight <= f.clientHeight + 1; while (!ok() && t > plein * 0.62) { t -= 0.2; f.style.fontSize = t + 'px'; } if (ok()) continue; }
      if (!tient()) d.push('trop long : ' + (f.closest('.page').querySelector('h2,h3') || {}).textContent + ' ' + f.scrollHeight + '/' + f.clientHeight);
    }
    for (const p of document.querySelectorAll('.page')) { const h = p.getBoundingClientRect(); if (p.scrollHeight > p.clientHeight + 2) d.push('déborde : ' + (p.querySelector('h1,h2,h3') || {}).textContent + ' +' + (p.scrollHeight - p.clientHeight)); }
    return d; });
  console.log(r.length ? r.join('\n') : 'tout tient');
  const pied = '<div style="font:7px Inter,sans-serif;width:100%;padding:0 10mm;color:#8a6d4e;display:flex;justify-content:space-between"><span>Le Monde sans Couleurs, le manuel</span><span class="pageNumber"></span></div>';
  await g.pdf({ path: sortie, preferCSSPageSize: true, printBackground: true, outline: true, tagged: true, displayHeaderFooter: true, headerTemplate: '<span></span>', footerTemplate: pied, timeout: 300000 });
  await b.close();
})();
