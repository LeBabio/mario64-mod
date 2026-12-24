# L'audit en PDF : python3 refonte.py   (lit ../audit_refonte.md, écrit refonte.html ; puis node refonte.js)
import re, pathlib
ICI = pathlib.Path(__file__).parent
J, B, R, V, O, U, E, P = '#f4b81f', '#2f7fd0', '#e2492f', '#5fa53c', '#f08a2c', '#8a63d2', '#2b2630', '#fbf6ea'

def ocre(x, y, e=1.0):
    return (f'<g transform="translate({x} {y}) scale({e})" stroke="{E}" stroke-width="2"><path d="M-9 26L-7 8H7L9 26Z" fill="#1f8f94"/><circle r="11" fill="#f6cfa4"/>'
            f'<path d="M-12 -3C-12 -16 12 -16 12 -3C6 -7 -6 -7 -12 -3Z" fill="#c8602a"/><ellipse cx="1" cy="-12" rx="13" ry="5" fill="{R}"/><path d="M9 14L24 24" stroke-width="3.5"/><circle cx="26" cy="25.5" r="4" fill="{J}"/></g>')
def tache(x, y, c, e=1.0, gentil=False):
    oeil = '<path d="M-9 -2q4 -5 8 0M3 -2q4 -5 8 0M-5 6q6 6 12 0" fill="none"/>' if gentil else '<circle cx="-5" cy="-2" r="3.4" fill="#fff"/><circle cx="7" cy="-2" r="3.4" fill="#fff"/><path d="M-11 -9L-1 -6M13 -9L4 -6M-4 8q5 -4 10 0" fill="none"/>'
    return f'<g transform="translate({x} {y}) scale({e})" stroke="{E}" stroke-width="2"><path d="M-22 14C-26 -4 -14 -22 1 -22C16 -22 27 -4 23 14C16 20 10 13 1 17C-8 21 -16 13 -22 14Z" fill="{c}"/>{oeil}</g>'

def cercle():
    s = '<svg viewBox="0 0 760 178">'
    for i, t in enumerate(["1. Elle te poursuit", "2. Tu cours autour, clic tenu", "3. Le trait se referme", "4. Elle est redevenue un dessin"]):
        x = 95 + 190 * i
        s += f'<rect x="{x-88}" y="6" width="176" height="138" rx="14" fill="#fff" stroke="{E}" stroke-width="2"/>'
        if i == 0: s += tache(x + 30, 72, U) + ocre(x - 46, 66) + f'<path d="M{x-4} 80h-14m5 -5l-6 5l6 5" fill="none" stroke="{E}" stroke-width="2.4"/>'
        if i == 1: s += f'<path d="M{x-40} 100A56 44 0 1 1 {x+46} 98" fill="none" stroke="{J}" stroke-width="11" stroke-linecap="round"/>' + tache(x, 76, U, .9) + ocre(x + 40, 104, .85)
        if i == 2: s += f'<ellipse cx="{x}" cy="76" rx="58" ry="46" fill="#fbdc83" stroke="{J}" stroke-width="11"/>' + tache(x, 76, U, .9) + ''.join(f'<circle cx="{x+a}" cy="{b}" r="4" fill="{J}" stroke="{E}" stroke-width="1.5"/>' for a, b in ((-34, 48), (34, 52), (-30, 106), (36, 102), (0, 38)))
        if i == 3: s += f'<ellipse cx="{x}" cy="82" rx="58" ry="40" fill="#d9ecc6"/>' + tache(x + 14, 78, '#f3b6c4', .8, True) + ocre(x - 50, 66, .85)
        s += f'<text x="{x}" y="166" text-anchor="middle">{t}</text>'
    return s + '</svg>'

def roue():
    import math
    c = [('jaune', J), ('orange', O), ('rouge', R), ('violet', U), ('bleu', B), ('vert', V)]
    s = '<svg viewBox="0 0 760 214">'
    pt = lambda k, r=74: (170 + r * math.sin(math.radians(60 * k)), 107 - r * math.cos(math.radians(60 * k)))
    for k in range(3):
        a, b = pt(k, 50), pt(k + 3, 50); s += f'<path d="M{a[0]:.0f} {a[1]:.0f}L{b[0]:.0f} {b[1]:.0f}" stroke="{E}" stroke-width="2.6" stroke-dasharray="3 5"/>'
    for k, (n, q) in enumerate(c):
        x, y = pt(k); s += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="25" fill="{q}" stroke="{E}" stroke-width="2.6"/>'
        a = {0: (x + 34, y + 5, 'start'), 1: (x + 34, y + 5, 'start'), 2: (x + 34, y + 5, 'start'), 3: (x + 34, y + 5, 'start'), 4: (x - 34, y + 5, 'end'), 5: (x - 34, y + 5, 'end')}[k]
        s += f'<text x="{a[0]:.0f}" y="{a[1]:.0f}" text-anchor="{a[2]}">{n}</text>'
    s += f'<text x="360" y="34" font-weight="700">Sur la roue, la bonne couleur est toujours en face.</text>'
    for i, (a, b, t) in enumerate(((U, J, 'jaune sur violet'), (O, B, 'bleu sur orange'), (R, V, 'vert sur rouge'))):
        y = 72 + 48 * i
        s += tache(390, y, a, .82) + f'<text x="424" y="{y+7}" font-size="22">+</text><circle cx="460" cy="{y}" r="14" fill="{b}" stroke="{E}" stroke-width="2.4"/><text x="484" y="{y+7}" font-size="22">=</text>' + tache(530, y, '#f3b6c4', .82, True) + f'<text x="566" y="{y+6}">{t} : guérie</text>'
    return s + '</svg>'

def acte():
    e = [("Le bourg tout gris", "trouver 3 choses", '#cfc8bb', "dans 3 maisons"), ("Le clocher", "réveiller la tache", J, "LE JAUNE"), ("La place", "premier cercle", '#fbdc83', "contre les taches"), ("La Galerie", "au crayon", '#cfc8bb', "on choisit la toile"),
         ("La Vallée", "3 petites aventures", '#cfe3f6', "les trois miroirs"), ("Le lac de papier", "le gardien", B, "LE BLEU")]
    s = '<svg viewBox="0 0 760 122">'
    for i, (a, b, c, d) in enumerate(e):
        x = 5 + 127 * i; f = '#fff' if c == B else E
        s += f'<rect x="{x}" y="10" width="116" height="100" rx="13" fill="{c}" stroke="{E}" stroke-width="2.2"/>' + f'<g text-anchor="middle" fill="{f}"><text x="{x+57}" y="38" font-weight="700" font-size="12">{a}</text><text x="{x+57}" y="62" font-size="11">{b}</text><text x="{x+57}" y="90" font-size="{15 if d.isupper() else 11}" font-weight="{700 if d.isupper() else 400}">{d}</text></g>'
        if i < 5: s += f'<path d="M{x+116} 60h10m-4 -4l4 4l-4 4" fill="none" stroke="{E}" stroke-width="2.4"/>'
    return s + '</svg>'

def ile():
    s = f'<svg viewBox="0 0 760 330"><rect x="2" y="2" width="756" height="326" rx="16" fill="#bfe0f2" stroke="{E}" stroke-width="2"/>'
    for x, y in ((60, 250), (120, 300), (640, 280), (700, 220), (560, 306), (210, 306), (690, 306), (40, 190)): s += f'<path d="M{x-16} {y}q8 -8 16 0t16 0" fill="none" stroke="#5b9cc4" stroke-width="2.4"/>'
    s += f'<path d="M90 96C70 40 170 22 380 24C600 22 700 44 676 98C660 134 560 126 470 122C430 120 330 120 290 122C200 128 108 140 90 96Z" fill="#cfe4b4" stroke="{E}" stroke-width="2.4"/>'
    s += f'<path d="M266 262C262 214 318 196 380 196C446 196 500 216 494 264C488 306 432 316 380 316C322 316 270 304 266 262Z" fill="#f7e6b5" stroke="{E}" stroke-width="2.4"/><path d="M286 258C284 222 330 206 380 206C434 206 478 224 474 260C470 292 426 302 380 302C328 302 288 292 286 258Z" fill="#cfe4b4"/>'
    s += f'<path d="M300 226C330 206 430 206 462 226" fill="none" stroke="{E}" stroke-width="13"/><path d="M300 226C330 206 430 206 462 226" fill="none" stroke="#cbbfae" stroke-width="9"/>'
    s += f'<rect x="369" y="110" width="22" height="106" fill="#ddd2bf" stroke="{E}" stroke-width="2.2"/>' + ''.join(f'<path d="M369 {y}h22" stroke="{E}" stroke-width="1.4"/>' for y in range(124, 212, 14)) + f'<rect x="362" y="202" width="36" height="22" rx="4" fill="#b98a52" stroke="{E}" stroke-width="2.2"/>'
    g = lambda x, y, t, z=14, w=700: f'<text x="{x}" y="{y}" text-anchor="middle" font-size="{z}" font-weight="{w}">{t}</text>'
    s += g(380, 262, 'Bourg-Palette', 18) + g(380, 282, 'une plage tout autour', 13, 400) + g(380, 76, 'Le Grand Pays', 18) + g(180, 74, 'La Vallée') + g(180, 91, '(à pied aussi)', 12, 400) + g(290, 56, 'Les Collines') + g(500, 56, 'La Mine') + g(596, 84, 'La Fête')
    s += '<text x="404" y="150" font-size="13">le long pont : pendant qu\'on marche,</text><text x="404" y="167" font-size="13">le jeu prépare la suite</text>' + '<text x="500" y="214" font-size="13">la muraille et la grande porte</text>' + '<text x="26" y="222" font-size="13">la mer sans fin : trop loin,</text><text x="26" y="239" font-size="13">on se réveille sur la plage</text>'
    return s + '</svg>'

def ligne(t):
    t = t.replace('&', '&amp;').replace('<', '&lt;')
    t = re.sub(r' ([»?!:;])', '\u00a0\\1', t).replace('« ', '«\u00a0')
    t = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', t)
    for n, c in (('jaune', J), ('bleu', B), ('rouge', R), ('vert', V), ('orange', O), ('violet', U)):
        t = re.sub(r'^<b>(%s)</b>$' % n, r'<b><i class="p" style="background:%s"></i>\1</b>' % c, t, flags=re.I)
    return t

def convertit(md):
    out, L, i = [], md.split('\n'), 0
    while i < len(L):
        l = L[i]
        if m := re.match(r'<!-- dessin:(\w+) -->', l): out.append('<div class="dessin">%s</div>' % {'cercle': cercle, 'roue': roue, 'acte': acte, 'ile': ile}[m[1]]()); i += 1
        elif m := re.match(r'(#+) (.*)', l): out.append('<h%d>%s</h%d>' % (len(m[1]), ligne(m[2]), len(m[1]))); i += 1
        elif l.startswith('|'):
            T = []
            while i < len(L) and L[i].startswith('|'): T.append([c.strip() for c in L[i].strip().strip('|').split('|')]); i += 1
            out.append('<table class="c%d"><tr>%s</tr>%s</table>' % (len(T[0]), ''.join('<th>%s</th>' % ligne(c) for c in T[0]), ''.join('<tr>%s</tr>' % ''.join('<td>%s</td>' % ligne(c) for c in r) for r in T[2:])))
        elif l.startswith('>'):
            q = []
            while i < len(L) and L[i].startswith('>'): q.append(L[i][1:].strip()); i += 1
            out.append('<blockquote>%s</blockquote>' % ligne(' '.join(q)))
        elif re.match(r'(- |\d+\. )', l):
            b, k = 'ul' if l[0] == '-' else 'ol', []
            while i < len(L) and (re.match(r'(- |\d+\. )', L[i]) or L[i].startswith('  ') and L[i].strip()):
                if re.match(r'(- |\d+\. )', L[i]): k.append(re.sub(r'^(- |\d+\. )', '', L[i]))
                else: k[-1] += ' ' + L[i].strip()
                i += 1
            out.append('<%s>%s</%s>' % (b, ''.join('<li>%s</li>' % ligne(x) for x in k), b))
        elif l.strip() in ('', '---'): i += 1
        else:
            q = []
            while i < len(L) and L[i].strip() and not re.match(r'(#|\||>|- |\d+\. |<!--|---)', L[i]): q.append(L[i].strip()); i += 1
            out.append('<p>%s</p>' % ligne(' '.join(q)))
    return '\n'.join(out)

CSS = '''@font-face{font-family:G;font-weight:700;src:url(../../assets/polices/grandstander-latin-700-normal.woff2)}@page{size:A4;margin:14mm 14mm 13mm}
*{box-sizing:border-box}body{font:11.2pt/1.42 "Liberation Sans",Arial,sans-serif;color:#2b2630;margin:0}h1,h2,h3{font-family:G;line-height:1.15;break-after:avoid}h1{font-size:25pt;color:#b3402c;margin:0 0 6pt}
h2{font-size:17pt;margin:18pt 0 5pt;color:#b3402c}h3{font-size:12.5pt;margin:12pt 0 3pt}p{margin:0 0 6pt}ul,ol{margin:0 0 7pt;padding-left:17pt}li{margin:0 0 3pt;break-inside:avoid}
table{border-collapse:collapse;width:100%;margin:4pt 0 9pt;font-size:10pt;line-height:1.32}th{text-align:left;background:#f3e6c8;font-weight:700}th,td{border:1px solid #cdbfa6;padding:3.5pt 6pt;vertical-align:top}tr{break-inside:avoid}
table{break-inside:avoid}table.c2 td:first-child{width:36%}blockquote{margin:6pt 0 8pt;padding:7pt 12pt;background:#fdf1cf;border-left:5px solid #f4b81f;border-radius:4px;font-size:12pt;break-inside:avoid}
.dessin{margin:6pt 0 9pt;break-inside:avoid;background:#fbf6ea;border-radius:10px;padding:5pt}.dessin svg{display:block;width:100%}svg text{font-family:"Liberation Sans",Arial,sans-serif;font-size:14px;fill:#2b2630}g[fill="#fff"] text{fill:#fff}
.p{display:inline-block;width:9pt;height:9pt;border-radius:50%;border:1.3px solid #2b2630;margin-right:5pt;vertical-align:-1pt}'''
html = '<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Audit et proposition</title><style>%s</style></head><body>%s</body></html>' % (CSS, convertit((ICI / '../audit_refonte.md').read_text()))
html = re.sub(r'font-size="(\d+)"', r'style="font-size:\1px"', html)
(ICI / 'refonte.html').write_text(html)
