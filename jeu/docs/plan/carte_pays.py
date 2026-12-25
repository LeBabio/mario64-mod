"""La carte annotée du nouveau Grand Pays (docs/nouveau_pays.md) -> docs/plan/carte_pays.png"""
import os, sys
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(ICI, "..", "..", "outils"))
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import relief_pays as R

Z0, Z1 = -128, 186
n = 900
x, z = np.meshgrid(np.linspace(-200, 200, n), np.linspace(Z0, Z1, int(n * (Z1 - Z0) / 400)))
Y = R.relief(x, z)
g = 400 / n
gz, gx = np.gradient(Y, g)
s = np.hypot(gx, gz)
l = np.clip(0.6 + 0.45 * (-gx * 0.6 - gz * 0.4) / np.sqrt(1 + s * s) * 1.6, 0, 1.15)
c = np.where((s > 0.95)[..., None], [214, 190, 160], np.array([158, 205, 110]))
c = np.where((R.plateau(x, z) > 0)[..., None] & (s < 0.95)[..., None], [240, 232, 214], c)
c = np.where(((z < -104 + 26 * R.lisse(-46, -84, x)) & (s < 0.95))[..., None], [250, 247, 240], c)
P, T, W = R.masques(x, z)
c = np.where(((T < 0) & (Y > -0.6))[..., None], [226, 198, 146], c)
c = np.where((Y < -0.7)[..., None], [96, 160, 214], c)
im = Image.fromarray(np.clip(c * (0.45 + 0.62 * l[..., None]), 0, 255).astype("uint8")).resize((1800, int(1800 * (Z1 - Z0) / 400)), Image.LANCZOS)
d = ImageDraw.Draw(im, "RGBA")
K = 1800 / 400
p = lambda a, b: ((a + 200) * K, (b - Z0) * K)
F = lambda t, gras=True: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if gras else ""), t)

def mot(a, b, t, taille=22, c=(40, 34, 52), f=(255, 252, 244, 225)):
    X, Z = p(a, b)
    w = d.textbbox((0, 0), t, font=F(taille))
    lw, h = w[2], w[3]
    d.rounded_rectangle([X - lw / 2 - 8, Z - h / 2 - 5, X + lw / 2 + 8, Z + h / 2 + 7], 9, fill=f)
    d.text((X - lw / 2, Z - h / 2), t, font=F(taille), fill=c)

def rond(a, b, r, c, e=None, larg=5):
    X, Z = p(a, b)
    d.ellipse([X - r * K, Z - r * K, X + r * K, Z + r * K], fill=c, outline=e, width=larg)

rond(*R.MONT, 33, (150, 200, 196, 210), (90, 140, 140, 255))
rond(*R.MONT, 20, (190, 222, 204, 220), (120, 160, 150, 255), 3)
rond(*R.MONT, 9, (255, 246, 228, 235), (170, 160, 140, 255), 3)
g = np.random.default_rng(3)
cs = [(226, 80, 60), (242, 182, 60), (74, 143, 216), (108, 176, 74), (154, 112, 208), (240, 138, 60)]
for k in range(70):
    a, b = R.FORET[0] + g.normal(0, 17), R.FORET[1] + g.normal(0, 17)
    if R.riviere(np.array(a), np.array(b)) > 3 and min(np.hypot(a + 12, b - 80) - 11, float(R.masques(np.array([a]), np.array([b]))[1][0])) > 1.5 and -58 < a < 24 and b < 146:
        rond(a, b, 1.5, cs[k % 6] + (255,), (60, 50, 60, 255), 2)
rond(*R.CHENE, 9, (74, 128, 52, 255), (40, 70, 34, 255))
for r in (20, 15.5, 11, 6.5):
    rond(*R.LABY, r, None, (66, 120, 50, 255), 9)
rond(*R.ROI, 13, None, (150, 60, 50, 255), 5)
for i, (nom, (a, b, r)) in enumerate(R.PARCELLES.items()):
    rond(a, b, r, (255, 255, 255, 120), (214, 60, 110, 255), 6)
    mot(a, b, "abcdefghi"[i], 24, (214, 60, 110))
for (a, b, t) in ((57, 114, "1"), (-34, 104, "2"), (146, 6, "3"), (63, -86, "4"), (-108, 16, "5"), (120, -62, "6")):
    X, Z = p(a, b)
    d.polygon([(X, Z - 26), (X + 24, Z + 16), (X - 24, Z + 16)], fill=(250, 200, 60, 255), outline=(60, 50, 30))
    d.text((X - 8, Z - 14), t, font=F(24), fill=(40, 34, 20))
d.rectangle([*p(39, -94), *p(61, -90)], fill=(232, 180, 60, 255), outline=(90, 70, 30))
rond(*R.ENCRIER, 6, (90, 120, 184, 255), (40, 50, 90, 255))
rond(*R.PHARE, 3.4, (250, 250, 250, 255), (90, 160, 70, 255), 6)
d.rectangle([*p(47, 153), *p(53, 186)], fill=(206, 190, 166, 255), outline=(90, 80, 70))
for (a, b, t) in ((50, 176, "le pont du bourg"), (84, 128, "La crête (Sienne)"), (-14, 126, "La forêt des crayons"), (158, 60, "La montagne pliée"), (124, 2, "Mine"), (112, 66, "lac"), (174, 140, "vers la Vallée"),
                  (50, -103, "Le Grand Cadre"), (140, -46, "L'encrier"), (8, -78, "Le plateau blanc"), (-118, 44, "Le grand chêne"), (-160, 86, "Le labyrinthe"), (-128, -30, "Le Roi"), (-84, 100, "La ferme"),
                  (-178, 122, "Le phare"), (-90, 148, "la toile de la Galerie"), (-168, -34, "La grotte"), (-52, -58, "La falaise"), (20, 30, "la rivière"), (-74, 60, "Le verger volant"), (0, -118, "le bord déchiré de la feuille")):
    mot(a, b, t, 20)
im.save(os.path.join(ICI, "carte_pays.png"))
