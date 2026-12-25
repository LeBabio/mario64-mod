"""Le schéma de la nouvelle Mine (docs/nouvelle_mine.md) -> docs/plan/carte_mine.png"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ICI = os.path.dirname(os.path.abspath(__file__))
L, H, K = 1800, 1280, 6.4
p = lambda x, z: (L / 2 + x * K, 640 + z * K)
F = lambda t, g=True: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if g else ""), t)
SALLES = dict(gare=(0, 78, 24, 13), grande=(0, 6, 40, 33), noire=(-92, -46, 32, 22), lac=(-96, 36, 30, 24), puits=(98, 16, 23, 26), forge=(4, -74, 34, 19), reserve=(66, 78, 15, 11), muree=(84, -66, 18, 12))
TUNNELS = [("gare", "grande"), ("grande", "noire"), ("grande", "lac"), ("grande", "puits"), ("grande", "forge"), ("gare", "reserve"), ("forge", "muree"), ("noire", "forge")]
m = Image.new("L", (L, H), 0); d = ImageDraw.Draw(m)
for (x, z, a, b) in SALLES.values():
    q = [p(x + a * (1 + 0.05 * math.sin(5 * t) + 0.03 * math.sin(9 * t + x)) * math.cos(t), z + b * (1 + 0.05 * math.sin(5 * t) + 0.03 * math.sin(9 * t + x)) * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 90)]
    d.polygon(q, fill=255)
for (a, b) in TUNNELS: d.line([p(*SALLES[a][:2]), p(*SALLES[b][:2])], fill=255, width=64)
m = m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.GaussianBlur(1.5))
im = Image.new("RGB", (L, H), "#3b3850"); im.paste(Image.new("RGB", (L, H), "#26243a"), (0, 0), m.filter(ImageFilter.MaxFilter(13))); im.paste(Image.new("RGB", (L, H), "#e9e2d2"), (0, 0), m)
d = ImageDraw.Draw(im, "RGBA")
d.ellipse([*p(-19, -9), *p(19, 23)], fill="#6c6a8c"); d.text(p(-7.5, 15.5), "le gouffre", font=F(22), fill="#ffffff")
d.ellipse([*p(-114, 24), *p(-80, 50)], fill="#7ec4ea"); d.ellipse([*p(84, 2), *p(112, 30)], fill="#cfd8f2"); d.ellipse([*p(-4, -86), *p(12, -74)], fill="#8a6a5c")
def courbe(pts, n=24):
    P = [pts[0]] + list(pts) + [pts[-1]]; o = []
    for i in range(1, len(P) - 2):
        a, b, c, e = map(np.array, P[i - 1:i + 3])
        for t in np.linspace(0, 1, n): o.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)))
    return o
def voie(pts, c, tirets=False, w=9):
    q = [p(*a) for a in courbe(pts)]
    if not tirets: d.line(q, fill="#3a3348", width=w + 6, joint="curve")
    for i in range(len(q) - 1):
        if not tirets or (i // 5) % 2 == 0: d.line([q[i], q[i + 1]], fill=c, width=w)
J, B, V, R, O = "#f2bf2c", "#2f86d8", "#4aa84a", "#dc4a3c", "#8a5ac8"
voie([(0, 84), (0, 62), (-4, 44), (-24, 26)], "#8a8398")
voie([(-24, 26), (-30, 8), (-40, -18), (-66, -34), (-92, -60), (-108, -44), (-92, -34), (-62, -46), (-30, -62), (-10, -66)], J)
voie([(-24, 26), (-44, 30), (-70, 24), (-84, 30), (-112, 42), (-104, 52), (-78, 48), (-52, 40), (-24, 26)], B)
voie([(-24, 26), (0, 30), (24, 24), (44, 18), (62, 16)], J)
voie([(62, 16), (80, 12), (88, 2), (106, 0), (114, 14), (108, 32), (90, 32), (84, 20), (92, 10), (102, 12)], B)
voie([(-30, 8), (-14, -4), (8, -14), (26, -10), (44, 18)], V, True)
voie([(10, -66), (34, -72), (60, -72), (90, -66)], R, True)
voie([(8, 80), (30, 82), (50, 80), (68, 78)], O, True)
def rond(x, z, t, c="#2a2436", r=17):
    X, Z = p(x, z); d.ellipse([X - r, Z - r, X + r, Z + r], fill=c, outline="#ffffff", width=3); w = d.textlength(t, font=F(20)); d.text((X - w / 2, Z - 12), t, font=F(20), fill="#ffffff")
def nom(x, z, t, s=26):
    X, Z = p(x, z); w = d.textlength(t, font=F(s)); d.rounded_rectangle([X - w / 2 - 10, Z - 6, X + w / 2 + 10, Z + s + 8], 8, fill=(255, 252, 244, 235)); d.text((X - w / 2, Z), t, font=F(s), fill="#2a2436")
rond(-108, -44, "1"); rond(-112, 42, "2"); rond(102, 12, "3")
nom(0, 91, "La gare"); nom(0, -33, "La grande salle"); nom(-92, -73, "La galerie noire"); nom(-97, 62, "Le lac de cristal"); nom(98, 45, "Le puits (sortie en haut)"); nom(4, -97.5, "La forge"); nom(72, 91.5, "La réserve"); nom(88, -82, "La galerie murée")
X, Z = p(-24, 26); d.rectangle([X - 15, Z - 15, X + 15, Z + 15], fill="#7a3040", outline="#ffffff", width=3); nom(-24, 31, "Grenat", 21)
q = [(J, "voie jaune", 0), (B, "voie bleue", 0), (V, "raccourci vert", 1), (R, "voie rouge", 1), (O, "voie violette", 1)]
d.rounded_rectangle([1270, 330, 1545, 0 + 330 + 34 * 6 + 12], 10, fill=(255, 252, 244, 240))
for i, (c, t, k) in enumerate(q):
    z = 352 + 34 * i
    for a in range(1286, 1346, 20 if k else 60): d.line([(a, z), (a + (11 if k else 60), z)], fill=c, width=9)
    d.text((1360, z - 13), t, font=F(21, False), fill="#2a2436")
rond((1316 - L / 2) / K, (352 + 34 * 5 - 640) / K, "1", r=13); d.text((1360, 352 + 34 * 5 - 13), "les soufflets", font=F(21, False), fill="#2a2436")
im.save(os.path.join(ICI, "carte_mine.png"), optimize=True)
