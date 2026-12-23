"""Peint « Le dernier tableau », la toile que le joueur découvre à la fin : le monde entier, d'un seul coup d'oeil.
Chaque lieu est découpé dans le jeu lui-même (essais.gd, captures « s: », une fois sur du noir, une fois sur du blanc), posé sur un paysage peint ici, puis tout est repris à la touche de pinceau.

    python3 peindre_monde.py <dossier des découpes>
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "toile_monde.webp")
W, H = 2048, 1536
al = np.random.default_rng(6)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)


def hexa(c):
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def bruit(pas, graine):                                   # un bruit lisse, entre 0 et 1
    g = np.random.default_rng(graine).random((int(H / pas) + 3, int(W / pas) + 3))
    return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((int((W / pas + 3) * pas), int((H / pas + 3) * pas)), Image.BICUBIC), np.float32)[:H, :W] / 255


def melange(a, b, k):
    return a + (b - a) * np.clip(k, 0, 1)[..., None]


# ------------------------------------------------------------------ le paysage
toile = np.zeros((H, W, 3), np.float32)
net = np.zeros((H, W), np.float32)                         # là où le dessin doit rester lisible


def ciel():
    global toile
    v = Y / 640
    n = bruit(150, 1) * 0.16 + bruit(60, 2) * 0.07
    jour = melange(np.broadcast_to(hexa("4aa3dc"), toile.shape), hexa("ffeec2"), v + n - 0.12)
    nuit = melange(np.broadcast_to(hexa("352a68"), toile.shape), hexa("f0937e"), v * 1.05 + n - 0.14)
    toile = melange(jour, nuit, (X / W - 0.50 + n * 0.8) * 2.4)


def disque(cx, cy, r, flou=1.5):
    return np.clip((r - np.hypot(X - cx, Y - cy)) / flou + 0.5, 0, 1)


def soleil(cx, cy, r):                                     # celui de la première page
    global toile
    toile = melange(toile, hexa("fff3b0"), 0.62 * np.exp(-np.hypot(X - cx, Y - cy) / 210))
    im = Image.new("L", (W, H))
    d = ImageDraw.Draw(im)
    for i in range(13):
        a = TAU * i / 13 + 0.1
        r0, r1 = r * 1.24, r * (1.62 + 0.18 * (i % 2))
        d.line([cx + r0 * math.cos(a), cy + r0 * math.sin(a), cx + r1 * math.cos(a), cy + r1 * math.sin(a)], fill=255, width=17)
    toile = melange(toile, hexa("ffb21e"), np.asarray(im, np.float32) / 255)
    toile = melange(toile, hexa("ffcf34"), disque(cx, cy, r))
    im = Image.new("L", (W, H))
    d = ImageDraw.Draw(im)
    d.arc([cx - r * 0.55, cy - r * 0.45, cx + r * 0.55, cy + r * 0.55], 25, 155, fill=255, width=9)
    for s in (-1, 1):
        d.ellipse([cx + s * r * 0.34 - 8, cy - r * 0.26 - 13, cx + s * r * 0.34 + 8, cy - r * 0.26 + 13], fill=255)
    k = np.asarray(im, np.float32) / 255
    toile = melange(toile, hexa("7a3a1c"), k)
    net[:] = np.maximum(net, np.clip(disque(cx, cy, r * 1.1), 0, 1) * 0.7)


def etoiles():
    global toile
    for _ in range(90):
        x, y = al.uniform(1080, W), al.uniform(0, 420) ** 1.0
        if al.random() < (x - 1000) / 900 and y < 390:
            r = al.uniform(1.6, 5.0)
            x0, x1, y0, y1 = int(max(0, x - 40)), int(min(W, x + 40)), int(max(0, y - 40)), int(min(H, y + 40))
            d = np.hypot(X[y0:y1, x0:x1] - x, Y[y0:y1, x0:x1] - y)
            k = np.clip(r - d + 0.5, 0, 1) + 0.28 * np.exp(-d / (r * 2.4))
            toile[y0:y1, x0:x1] = melange(toile[y0:y1, x0:x1], hexa("fff4c4"), k)
            net[y0:y1, x0:x1] = np.maximum(net[y0:y1, x0:x1], np.clip(r - d + 1.5, 0, 1) * 0.8)


def nuage(cx, cy, l, c="fffaf0", ombre="c9d9ee"):
    global toile
    k = np.zeros((H, W), np.float32)
    for i in range(7):
        t = i / 6 - 0.5
        k = np.maximum(k, disque(cx + t * l, cy - (0.25 - t * t) * l * 0.40 + al.uniform(-6, 6), l * (0.12 + 0.13 * (1 - 4 * t * t)) , 5))
    k *= np.clip((cy + l * 0.10 - Y) / 6 + 0.5, 0, 1)
    toile = melange(toile, melange(np.broadcast_to(hexa(c), toile.shape), hexa(ombre), (Y - cy + l * 0.06) / (l * 0.16)), k * 0.96)


def crete(pts):                                            # une ligne de collines, qui passe par ces points
    from scipy.interpolate import PchipInterpolator
    p = np.array(pts, float)
    return PchipInterpolator(p[:, 0], p[:, 1])(np.arange(W)).astype(np.float32)


def colline(pts, haut, bas, prof=260, tr=0.10, graine=3, rayures=None):
    global toile
    c = crete(pts)[None, :] + (bruit(46, graine)[:1] - 0.5) * 9
    k = np.clip((Y - c) / 1.6 + 0.5, 0, 1)
    d = (Y - c) / prof
    coul = melange(np.broadcast_to(hexa(haut), toile.shape), hexa(bas), d + (bruit(90, graine + 40) - 0.5) * 0.55)
    if rayures is not None:                                # un champ
        r = np.sin((X + (Y - c) * rayures[1]) / rayures[0])
        coul = melange(coul, hexa(rayures[2]), np.clip(r * 2.0, 0, 1) * rayures[3])
    coul = melange(coul, np.array([255, 246, 196], np.float32), np.clip(1 - np.abs(Y - c) / 13, 0, 1) * 0.50)       # la lumière sur l'arête
    coul *= (1 + tr * (bruit(24, graine + 80) - 0.5))[..., None]
    toile = melange(toile, coul, k)


def ruban(pts, l0, l1, c, bord=None):                      # un chemin, plus étroit au loin
    global toile
    from scipy.interpolate import CubicSpline
    p = np.array(pts, float)
    t = np.linspace(0, 1, len(p))
    q = CubicSpline(t, p)(np.linspace(0, 1, 260))
    for (e, co) in ((7, bord), (0, c)):
        if co is None:
            continue
        im = Image.new("L", (W, H))
        d = ImageDraw.Draw(im)
        for i, (x, y) in enumerate(q):
            r = (l0 + (l1 - l0) * i / 259) / 2 + e * 0.5
            d.ellipse([x - r, y - r * 0.55, x + r, y + r * 0.55], fill=255)
        k = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
        toile = melange(toile, hexa(co) * (1 + 0.10 * (bruit(20, 9) - 0.5))[..., None], k)


def eau(poly, c0, c1):
    global toile
    im = Image.new("L", (W, H))
    ImageDraw.Draw(im).polygon([tuple(p) for p in poly], fill=255)
    k = np.asarray(im.filter(ImageFilter.GaussianBlur(14)), np.float32) / 255
    k = np.clip((k - 0.5) * 12 + 0.5, 0, 1)
    b = np.clip(np.asarray(Image.fromarray((k * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7)), np.float32) / 255 * 4 * (1 - np.clip(k, 0, 1)), 0, 1)
    toile = melange(toile, hexa("f3dda2"), b)
    y0, y1 = min(p[1] for p in poly), max(p[1] for p in poly)
    co = melange(np.broadcast_to(hexa(c0), toile.shape), hexa(c1), (Y - y0) / (y1 - y0))
    v = np.sin(Y / 5.2 + 5 * bruit(120, 21) + np.sin(X / 90) * 1.2) * (bruit(56, 22) > 0.55)
    toile = melange(toile, melange(co, np.array([255, 255, 255], np.float32), np.clip(v, 0, 1) * 0.34), k)
    return k


def pose(nom, cx, bas, l, miroir=False, teinte=None, k_=0.0, ombre=0.34, masque=None, brume=0.0):
    """une découpe : son milieu, son pied, sa largeur"""
    global toile
    im = decoupe(nom)
    h = im.height * l / im.width
    im = im.resize((int(l), int(h)), Image.LANCZOS)
    if miroir:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    a = np.asarray(im, np.float32)
    x0, y0 = int(cx - l / 2), int(bas - h)
    if ombre == "groupe":                                  # plusieurs choses à la fois : chacune a son ombre à son pied
        z = Image.new("L", (W, H))
        z.paste(im.getchannel("A"), (x0 + int(l * 0.008) + 3, y0 + int(l * 0.006) + 3))
        toile = melange(toile, np.array([60, 44, 74], np.float32), np.asarray(z.filter(ImageFilter.GaussianBlur(3.5)), np.float32) / 255 * 0.42)
    elif ombre:
        d = np.hypot((X - cx - l * 0.05) / (l * 0.52), (Y - bas + 2) / max(6.0, l * 0.075))
        toile = melange(toile, np.array([44, 36, 74], np.float32), np.clip(1.15 - d, 0, 1) * ombre)
    sx, sy = max(0, -x0), max(0, -y0)
    ex, ey = min(a.shape[1], W - x0), min(a.shape[0], H - y0)
    a = a[sy:ey, sx:ex]
    z = (slice(y0 + sy, y0 + ey), slice(x0 + sx, x0 + ex))
    k = a[..., 3] / 255
    if masque is not None:
        k = k * masque[z]
    c = a[..., :3]
    if teinte:
        c = c + (hexa(teinte) - c) * k_
    if brume:
        c = c + (toile[z].mean((0, 1)) - c) * brume
    toile[z] = melange(toile[z], c, k)
    net[z] = np.maximum(net[z] * (1 - k), k)


def decoupe(n):
    a, b = (np.asarray(Image.open(os.path.join(sys.argv[1], "s_%s_%d.png" % (n, i))).convert("RGB"), np.float32) for i in (0, 1))
    t = np.clip(1 - (b - a).mean(2) / 255, 0, 1)
    t[t < 0.03] = 0
    im = Image.fromarray(np.dstack([np.clip(a / np.maximum(t, 0.03)[..., None], 0, 255), t * 255]).astype(np.uint8), "RGBA")
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())


def arbres(n, x0, x1, y, r, coul, graine):                  # des bosquets, en boules
    global toile
    g = np.random.default_rng(graine)
    for _ in range(n):
        x = g.uniform(x0, x1)
        yy = y(x) + g.uniform(0, 26)
        q = r * g.uniform(0.7, 1.25)
        c = hexa(coul[g.integers(len(coul))])
        a, b, e, f = int(max(0, x - q * 2)), int(min(W, x + q * 2)), int(max(0, yy - q * 3)), int(min(H, yy + q))
        xx, yv = X[e:f, a:b], Y[e:f, a:b]
        t = toile[e:f, a:b]
        t = melange(t, hexa("5a3d2c"), (np.abs(xx - x) < q * 0.16) * (yv > yy - q) * (yv < yy))
        for (dx, dy, s) in ((0, -1.5, 1.0), (-0.55, -1.15, 0.7), (0.55, -1.2, 0.72)):
            d = np.hypot(xx - x - dx * q, yv - yy - dy * q) / (q * s)
            t = melange(t, c * (1.12 - 0.34 * np.clip((yv - yy + 1.9 * q) / (2 * q), 0, 1))[..., None], np.clip((1 - d) * q * s, 0, 1))
        toile[e:f, a:b] = t


def fleurs(n, y0, y1, evite):
    g = np.random.default_rng(5)
    cs = ["ff6a5a", "ffd24a", "ffffff", "ff9ac8", "8a6ae0"]
    for _ in range(n):
        y = y0 + (y1 - y0) * g.random() ** 0.7
        x = g.uniform(0, W)
        if evite(x, y):
            continue
        r = 2.4 + 5.5 * (y - y0) / (y1 - y0) * g.uniform(0.7, 1.2)
        a, b, e, f = int(max(0, x - 9)), int(min(W, x + 9)), int(max(0, y - 9)), int(min(H, y + 9))
        toile[e:f, a:b] = melange(toile[e:f, a:b], hexa(cs[g.integers(5)]), np.clip(r - np.hypot(X[e:f, a:b] - x, Y[e:f, a:b] - y) + 0.5, 0, 1))


TAU = 2 * math.pi
ciel()
etoiles()
soleil(236, 190, 92)
nuage(560, 150, 250)
nuage(900, 306, 190)
nuage(70, 420, 260)
nuage(1290, 210, 200, "e6c8e0", "9a86c0")
pose("lune", 1812, 372, 250, ombre=0)
pose("iles", 850, 560, 560, ombre=0, teinte="cfe6f4", k_=0.10)
pose("ballon", 1236, 470, 148, ombre=0)
pose("oiseau", 470, 330, 78, ombre=0)
# au loin : la montagne de cristal, et Sépia sur sa hauteur
colline([(0, 590), (240, 560), (520, 592), (820, 610), (1150, 600), (1500, 560), (1800, 575), (2048, 540)], "8fb6c8", "a8cfae", 160, graine=11)
pose("montagne", 1530, 626, 430, teinte="b8a8d8", k_=0.16, ombre=0)
colline([(0, 520), (110, 470), (222, 424), (330, 470), (470, 590), (640, 652), (980, 640), (1300, 628), (1560, 612), (1700, 612), (2048, 590)], "dcc48a", "b9b46e", 230, graine=12)
ruban([(236, 452), (262, 500), (214, 540), (180, 590), (232, 640), (214, 700), (250, 752)], 10, 26, "ecd6a4", "b99a62")
ruban([(90, 560), (180, 552), (290, 548), (360, 552)], 12, 12, "ecd6a4", "b99a62")
pose("sepia", 214, 742, 390, teinte="f2d9a0", k_=0.04, ombre="groupe")
# les Collines à gauche, la fête à droite
colline([(0, 770), (260, 748), (470, 700), (700, 690), (900, 690), (1200, 668), (1500, 668), (1760, 640), (2048, 660)], "a7cf5a", "6fae48", 230, graine=13, rayures=(11, 0.9, "d9d05a", 0.30))
pose("roue", 1420, 822, 320)
pose("chapiteau", 1716, 838, 350)
pose("manege", 1962, 842, 200)
arbres(16, 1180, 1330, lambda x: 742 + (x - 1180) * 0.1, 21, ["4f9a3e", "6fb444", "3f8a4a"], 31)
pose("observatoire", 1096, 716, 96, teinte="cfe0e0", k_=0.12)
# le lac, le clocher et celui d'en dessous
eau([(640, 788), (740, 744), (900, 730), (1080, 742), (1190, 782), (1150, 832), (1000, 860), (820, 858), (680, 832)], "9adcf2", "2f86c8")
pose("valclocher", 900, 838, 104, ombre=0, masque=np.clip((806 - Y) / 46 + 0.35, 0.30, 1))
pose("baleine", 756, 812, 84, ombre=0)
pose("dragon", 1046, 822, 58, ombre=0, masque=np.clip((818 - Y) / 5, 0, 1))
pose("bateau", 836, 846, 30, ombre=0)
pose("bateau", 978, 782, 24, ombre=0, miroir=True)
pose("ferme", 590, 838, 250)
pose("chene", 430, 884, 280)
arbres(12, 0, 280, lambda x: 806 - x * 0.05, 20, ["5a9a3e", "7fb444", "4a8a42"], 32)
# le premier plan : le bourg, l'atelier, les crayons
colline([(0, 960), (300, 930), (640, 900), (900, 880), (1200, 890), (1500, 912), (1780, 950), (2048, 940)], "8cc84e", "4f9e46", 330, graine=14)
ruban([(1330, 1130), (1480, 1090), (1570, 990), (1590, 850)], 40, 16, "f0d79a", "c9a565")
ruban([(700, 1130), (560, 1060), (530, 960), (560, 862)], 40, 14, "f0d79a", "c9a565")
pose("crayons", 1826, 1100, 420, ombre="groupe")
im = Image.new("L", (W, H))
ImageDraw.Draw(im).ellipse([610, 930, 1490, 1290], fill=255)
k = np.asarray(im.filter(ImageFilter.GaussianBlur(20)), np.float32) / 255
toile = melange(toile, hexa("f2dcaa") * (1 + 0.12 * (bruit(16, 51) - 0.5))[..., None], np.clip((k - 0.4) * 4, 0, 1) * 0.92)
pose("bourg", 1050, 1318, 850, ombre="groupe")
colline([(0, 1190), (300, 1160), (620, 1250), (900, 1342), (1180, 1342), (1500, 1280), (1800, 1215), (2048, 1190)], "a4d858", "5aa648", 330, graine=15)
ruban([(1120, 1560), (1070, 1460), (1110, 1390), (1092, 1318)], 190, 60, "f4dfa6", "cfa968")
ruban([(980, 1480), (760, 1452), (520, 1440), (400, 1416)], 100, 56, "f4dfa6", "cfa968")
pose("atelier", 316, 1424, 500)
pose("encrier", 1620, 1330, 230)
fleurs(760, 1250, 1536, lambda x, y: abs(x - 1090) < 150 or (580 < x < 830 and y > 1250) or (x < 620 and y < 1430) or (x > 1420 and y > 1380) or y < 1290 + abs(x - 1050) * -0.05 or (380 < x < 1000 and 1410 < y < 1500))
pose("fus", 1330, 1420, 82)
pose("duo", 698, 1506, 236)

# ------------------------------------------------------------------ la touche de pinceau : du plus gros au plus fin, là où il en faut
ref = Image.fromarray(np.clip(toile, 0, 255).astype(np.uint8))
fond = Image.fromarray(np.clip(toile * 0.92 + np.array([22, 14, 6]), 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(18))
relief = Image.new("L", (W, H), 128)
d, dr = ImageDraw.Draw(fond), ImageDraw.Draw(relief)
for (r, pas, seuil) in ((13, 13, 0), (7, 8, 15), (3.4, 5, 17), (1.8, 3.4, 22)):
    flou = ref.filter(ImageFilter.GaussianBlur(r * 0.55))
    a = np.asarray(flou, np.float32)
    g = np.asarray(flou.convert("L").filter(ImageFilter.GaussianBlur(r * 1.3)), np.float32)
    gy, gx = np.gradient(g)
    actuel = np.asarray(fond, np.float32)
    xs, ys = np.meshgrid(np.arange(0, W, pas), np.arange(0, H, pas))
    xs = np.clip(xs.ravel() + al.uniform(-pas, pas, xs.size) * 0.6, 0, W - 1)
    ys = np.clip(ys.ravel() + al.uniform(-pas, pas, ys.size) * 0.6, 0, H - 1)
    ix, iy = xs.astype(int), ys.astype(int)
    e = np.abs(a[iy, ix] - actuel[iy, ix]).max(1)
    garde = e >= seuil
    ordre = al.permutation(np.nonzero(garde)[0])
    n = 0
    for i in ordre:
        x, y, qx, qy = xs[i], ys[i], gx[iy[i], ix[i]], gy[iy[i], ix[i]]
        m = math.hypot(qx, qy)
        an = math.atan2(qx, -qy) if m > 0.35 else 0.18 * math.sin(x / 130) + 0.10 * math.cos(y / 70)
        an += al.normal(0, 0.14)
        l = r * al.uniform(1.6, 3.4)
        c = np.clip(a[iy[i], ix[i]] * al.uniform(0.955, 1.05) + al.normal(0, 3.2, 3), 0, 255).astype(int)
        q = [x - l * math.cos(an), y - l * math.sin(an), x + l * math.cos(an), y + l * math.sin(an)]
        nx, ny = -math.sin(an) * r * 0.85, math.cos(an) * r * 0.85                # une touche : large au milieu, arrondie aux bouts
        q = [(q[0], q[1]), (x - (x - q[0]) * 0.72 + nx * 0.8, y - (y - q[1]) * 0.72 + ny * 0.8), (x + nx, y + ny), (x + (q[2] - x) * 0.72 + nx * 0.8, y + (q[3] - y) * 0.72 + ny * 0.8),
             (q[2], q[3]), (x + (q[2] - x) * 0.72 - nx * 0.8, y + (q[3] - y) * 0.72 - ny * 0.8), (x - nx, y - ny), (x - (x - q[0]) * 0.72 - nx * 0.8, y - (y - q[1]) * 0.72 - ny * 0.8)]
        d.polygon(q, fill=tuple(c))
        dr.polygon(q, fill=int(al.integers(90, 170)))
        n += 1
    print("touches de %.1f : %d" % (r, n))
p = np.asarray(fond.filter(ImageFilter.GaussianBlur(0.6)), np.float32)
k = np.clip(net, 0, 1) * 0.62 + 0.10                       # les lieux et les personnages restent nets
k = np.asarray(Image.fromarray((k * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255
p = p + (toile - p) * k[..., None]
h = np.asarray(relief.filter(ImageFilter.GaussianBlur(1.5)), np.float32)
gy, gx = np.gradient(h)
p *= np.clip(1 + (gx + gy) * 0.0042 * (1 - 0.55 * net), 0.90, 1.12)[..., None]                     # l'épaisseur de la pâte
Image.fromarray(np.clip(p, 0, 255).astype(np.uint8)).save(SORTIE, quality=88, method=6)
print("toile_monde.webp : %d Ko" % (os.path.getsize(SORTIE) // 1024))
