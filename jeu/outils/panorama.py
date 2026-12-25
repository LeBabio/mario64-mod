#!/usr/bin/env python3
"""
Le grand paysage peint, tout au fond, de l'autre côté de la mer (docs/ile.md) : une vraie côte, des collines, des montagnes, calculées puis repeintes au pinceau.
On regarde depuis l'île, au ras des toits ; chaque colonne de l'image est une direction, et l'on avance vers l'horizon en gardant ce qui dépasse.
Deux couches, posées en arc de cercle à des distances différentes : quand on marche, la côte bouge un peu devant les montagnes.

  python3 panorama.py [bourg]      écrit assets/textures/pano_<lieu>_<couche>.webp et pano_<lieu>_brume.webp ; lu par scripts/lointains.gd
"""
import json
import math
import os
import sys

import numpy as np
from concurrent.futures import ProcessPoolExecutor

from PIL import Image
from scipy.ndimage import gaussian_filter, uniform_filter

ICI = os.path.dirname(os.path.abspath(__file__))
TEXTURES = os.path.join(ICI, "..", "assets", "textures")
SORTIE = os.path.join(ICI, "..", "assets", "niveaux", "loin")
OEIL = 8.0                                                   # la hauteur d'où l'on peint
MER = -0.8
PONT = -43.0                                                 # la ligne du pont, vers le nord (outils/pont.py)
COUCHES = ((700.0, 0.0, 1250.0), (1500.0, 1250.0, 9e9))       # la distance où on la pose, et ce qu'elle montre (de tant à tant de mètres)


def hexa(c):
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def h2(i, j, g=0):
    n = np.asarray(i).astype(np.int64) * 374761393 + np.asarray(j).astype(np.int64) * 668265263 + int(g) * 1274126177
    n = (n ^ (n >> 13)) * 1103515245 & 0x7fffffff
    return ((n ^ (n >> 11)) & 0xfffff).astype(np.float32) / 1048576.0


def bruit(x, z, g=0):
    i, j = np.floor(x), np.floor(z)
    u, v = x - i, z - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (h2(i, j, g) * (1 - u) + h2(i + 1, j, g) * u) * (1 - v) + (h2(i, j + 1, g) * (1 - u) + h2(i + 1, j + 1, g) * u) * v


def nues(x, z, n=5, g=0, crete=False):
    s, a, t = 0.0, 0.5, 0.0
    for k in range(n):
        b = bruit(x, z, g + k)
        s, t, a = s + a * ((1 - np.abs(2 * b - 1)) ** 1.6 if crete else b), t + a, a * 0.5
        x, z = x * 2.03 * 0.8 - z * 2.03 * 0.6 + 7.3, x * 2.03 * 0.6 + z * 2.03 * 0.8 + 3.1
    return s / t


def bosses(x, z, pas, dens, g=0, sapin=False):
    """Des arbres vus de loin : une boule par case, à peu près. (la hauteur, de 0 à 1 ; un nombre au hasard par arbre)"""
    h, q = np.zeros(np.shape(x)), np.zeros(np.shape(x))
    i, j = np.floor(x / pas), np.floor(z / pas)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            a, b = i + di, j + dj
            d = np.hypot(x / pas - a - 0.2 - 0.6 * h2(a, b, g), z / pas - b - 0.2 - 0.6 * h2(a, b, g + 1))
            r = 0.45 + 0.30 * h2(a, b, g + 2)
            k = np.where(h2(a, b, g + 3) < dens, (np.clip(1.25 - 1.25 * d / r, 0, 1.2) if sapin else np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1))) * (0.7 + 0.6 * h2(a, b, g + 4)), 0)
            q = np.where(k > h, h2(a, b, g + 5), q)
            h = np.maximum(h, k)
    return h, q


# ---------------------------------------------------------------- le pays, vu de l'île (x vers l'est, n vers le nord, en mètres)
def cote(x):
    """Où commence la terre, devant nous : des caps et des baies."""
    c = 730 + 120 * np.sin(x / 260.0 + 0.6) * np.sin(x / 610.0) + 60 * (bruit(x / 140.0, x * 0 + 3.0) - 0.5) + 0.00042 * x * x + 22 * (bruit(x / 34.0, x * 0 + 9.0) - 0.5)
    k = np.exp(-((x - PONT) / 60.0) ** 2)                     # la pointe où le pont touche terre
    return c * (1 - k) + 692 * k


def relief(x, n):
    c = cote(x)
    d = n - c                                                # à combien de la côte
    v = 1 - lisse(250, 520, np.abs(x - 40))                  # le pays d'en face : bas et doux ; à l'ouest des collines, à l'est la vallée et ses falaises
    ouest, est = lisse(-180, -620, x), lisse(230, 520, x)
    col = nues(x / 330.0, n / 300.0, 4, 11)
    dome = lambda X, N, r, h: h * np.clip(1 - ((x - X) ** 2 + (n - N) ** 2) / r ** 2, 0, 1) ** 1.5
    y = 6 + 26 * lisse(10, 260, d) + 46 * (col - 0.35) * lisse(20, 300, d)
    y = y + ouest * (70 * nues(x / 230.0, n / 210.0, 3, 21) ** 1.4 * lisse(0, 200, d) + 40 * lisse(200, 900, d))
    y = y + dome(-430, 1010, 190, 62) + dome(-650, 1130, 240, 95) + dome(-300, 1190, 170, 58) + dome(90, 1160, 210, 46) + dome(-60, 1010, 120, 24)
    # à l'est, un plateau coupé net au-dessus de l'eau
    fal = 62 + 34 * nues(x / 210.0, n / 260.0, 3, 31) + 24 * lisse(1000, 1400, n)
    y = y * (1 - est) + est * (y * 0.25 + fal * lisse(4, 26, d + 14 * nues(x / 46.0, n / 60.0, 3, 35)))
    # la montagne de la Mine, au milieu, et la grande chaîne
    m = lisse(1500, 2500, n)
    ch = nues(x / 700.0 + 2.0, n / 800.0, 7, 41, True)
    y = y + m * (90 + 640 * ch ** 1.5 * (0.55 + 0.45 * np.cos((x - 200) / 1500.0)) * lisse(1700, 3400, n))
    pic = lambda X, N, r, h, g: h * np.clip(1 - np.hypot(x - X, (n - N) * 1.1) / r * (0.80 + 0.45 * nues(x / 170.0, n / 170.0, 5, g)), 0, 1) ** 1.25
    y = np.maximum(y, np.maximum(pic(330, 2300, 760, 400, 51) + 20, pic(-900, 2800, 900, 430, 57) + 20))
    y = np.where(d < 0, MER - 3, np.maximum(y * lisse(-2, 60, d) + 0.6, MER + 0.4))
    return y, d, est, ouest, v


# ---------------------------------------------------------------- les montagnes autour de la Vallée du Miroir (tout l'horizon ; n vers le nord)
SOMMETS = [(-560, 1700, 980, 1080, 11), (330, 2300, 900, 900, 13), (1150, 1500, 820, 620, 17), (-1500, 900, 900, 860, 19), (-1750, -150, 820, 600, 23), (-1150, -1150, 860, 700, 29), (-250, -1900, 950, 780, 31), (1750, 500, 800, 640, 37), (700, -1700, 700, 420, 41)]


def relief_vallee(x, n):
    q = np.hypot(x, n)
    y = -12 + (40 + 120 * nues(x / 300.0, n / 300.0, 4, 111) ** 1.3) * lisse(610, 900, q) + 0.09 * np.clip(q - 700, 0, 1500)
    ch = nues(x / 520.0 + 5.0, n / 520.0, 6, 141, True)
    y = y + 270 * ch ** 1.5 * lisse(620, 1500, q)
    tous = [t for (X, N, r, h, g) in SOMMETS for t in ((X, N, r, h, g), (X + 0.42 * r * math.cos(g), N + 0.42 * r * math.sin(g), 0.62 * r, 0.80 * h, g + 1), (X + 0.40 * r * math.cos(g + 2.4), N + 0.40 * r * math.sin(g + 2.4), 0.66 * r, 0.70 * h, g + 2))]
    for (X, N, r, h, g) in tous:                              # chaque sommet a deux épaules
        d = np.hypot(x - X, n - N) / r
        ar = nues(x / 300.0, n / 300.0, 6, g, True)           # des arêtes, qui descendent du sommet
        y = np.maximum(y, 0.80 * h * np.clip(1.0 - d * (0.66 + 0.62 * nues(x / 210.0, n / 210.0, 5, g)) - 0.34 * (1 - ar) * lisse(0.0, 0.4, d) - 0.16 * (1 - nues(x / 95.0, n / 95.0, 4, g + 7, True)) * lisse(0.0, 0.12, d), 0, 1) ** 1.12 + 10)
    s = np.arctan2(x, n)                                      # une trouée au sud-est : par là, le Grand Pays
    k = np.exp(-(((s - math.atan2(0.83, -0.558)) / 0.30) ** 2))
    y = y * (1 - 0.62 * k * lisse(300, 900, q)) + 16 * k
    u = 0 * x
    return y, u + 200.0, u, u, u


VUES = dict(
    bourg=dict(az=(-100.0, 100.0), haut=(-0.022, 0.262), l=8192, h=640),
    vallee=dict(az=(-180.0, 180.0), haut=(-0.05, 0.71), l=8192, h=720, OEIL=14.0, MER=20.0, COUCHES=((620.0, 0.0, 1150.0), (775.0, 1150.0, 9e9)), relief=relief_vallee, CRAYONS=[], PORTEE=(600.0, 5200.0), BRUME=(150.0, 2300.0), SAPINS=True, choses=None, pale="vallee"))
PORTEE, SAPINS, BRUME = (560.0, 5600.0), False, (420.0, 2100.0)
CRAYONS = [(-196, 800, 5.5, 58, "e23a2a"), (-168, 838, 6.5, 84, "f4c12c"), (-140, 806, 4.5, 40, "5aa83c"), (-112, 860, 7.0, 96, "2f7fd0"), (-90, 818, 4.5, 50, "f08a3c"),
           (6, 826, 5.0, 62, "8a5ac8"), (34, 870, 6.5, 90, "e23a2a"), (62, 832, 4.5, 44, "2f7fd0"), (96, 900, 7.0, 78, "f4c12c"), (142, 850, 5.0, 52, "5aa83c"), (205, 905, 6.0, 70, "f08a3c")]
CHENE = (-430, 1010, 40.0)


def debout(X, N, Y, c):
    for (x, n, r0, h, coul) in CRAYONS:
        m = (np.abs(X - x) < r0) & (np.abs(N - n) < r0)
        if not m.any():
            continue
        d = np.hypot(X[m] - x, N[m] - n) / r0
        base = float(relief(np.array([[float(x)]]), np.array([[float(n)]]))[0][0, 0])
        haut = base + h - np.where(d < 0.30, d * 5, np.where(d < 0.86, 1.5 + (d - 0.30) * 3.2 * r0, 1.5 + 0.56 * 3.2 * r0 + 0.5))
        ok = d < 1
        lum = 0.62 + 0.46 * np.clip((x - X[m]) / r0 * 0.9 + 0.35, 0, 1)
        k = np.where((d < 0.30)[..., None], hexa(coul), np.where((d < 0.86)[..., None], hexa("f0d3a0"), hexa(coul)))
        Y[m] = np.where(ok, np.maximum(Y[m], haut), Y[m])
        c[m] = np.where(ok[..., None], k * lum[..., None], c[m])
    return Y, c


def peins(larg, haut, az0, az1, h0, h1, pas):
    bouts = [(a, min(a + 256, larg), larg, haut, az0, az1, h0, h1, pas) for a in range(0, larg, 256)]
    with ProcessPoolExecutor(4) as ex:
        M = list(ex.map(bande, bouts))
    return [np.concatenate([m[k] for m in M], 1) for k in range(3)] + [np.linspace(h1, h0, haut)]


def bande(b):
    debut, fin, larg, haut, az0, az1, h0, h1, pas = b
    az = np.radians(np.linspace(az0, az1, larg, dtype=np.float32))[debut:fin]
    q = np.exp(np.linspace(math.log(PORTEE[0]), math.log(PORTEE[1]), pas, dtype=np.float32))
    rng = np.linspace(h1, h0, haut, dtype=np.float32)        # la tangente de l'angle, du haut en bas
    larg = fin - debut
    img = np.zeros((haut, larg, 3), np.float32)
    prof = np.full((haut, larg), 1e9, np.float32)
    alt = np.zeros((haut, larg), np.float32)
    bloc = 64
    for a in range(0, larg, bloc):
        A = az[a:a + bloc][:, None]
        X, N = np.sin(A) * q[None], np.cos(A) * q[None]
        Y, d, est, ouest, v = relief(X, N)
        nu = Y.copy()
        e = 3.0
        gx = (relief(X + e, N)[0] - Y) / e
        gn = (relief(X, N + e)[0] - Y) / e
        pente = np.hypot(gx, gn)
        loin = np.hypot(X, N) if SAPINS else N
        foret = lisse(0.46, 0.60, nues(X / 120.0, N / 120.0, 4, 61) + 0.10 * ouest + 0.13 * SAPINS) * (pente < 0.9) * (d > 24) * lisse(420, 300, Y)
        B1, Q1 = bosses(X, N, 9.0 if SAPINS else 13.0, 0.95, 71, SAPINS)
        B2, Q2 = bosses(X + 5, N, 17.0, 0.16, 81, SAPINS)
        arb = np.where(foret > 0.5, B1, B2 * (d > 24) * (pente < 0.5) * (Y < 230))
        qa = np.where(foret > 0.5, Q1, Q2)
        Y = Y + arb * (13.0 if SAPINS else 10.0)
        # les couleurs
        lum = np.clip(0.60 + 0.80 * (0.85 * gx + 0.25 * -gn + 0.10) / np.sqrt(0.6 + pente ** 2), 0.12, 1.12)      # le soleil vient de la gauche, un peu derrière nous
        p = nues(X / 90.0, N / 60.0, 3, 91)[..., None]
        herbe = hexa("a9cf5e") * (1 - p) + hexa("7db64a") * p
        champ = h2(np.floor(X / 62 + 0.3 * np.floor(N / 80)), np.floor(N / 80), 95)
        ble = ((champ > 0.72) & (pente < 0.28) & (d > 40) & (Y < 120) & (X < 230) & (not SAPINS))[..., None]
        herbe = np.where(ble, hexa("e9cf6a") * 0.6 + hexa("d9ad4c") * 0.4 * (1 + 0.2 * np.sin(X / 1.7))[..., None], herbe)
        roc = hexa("e3bd92") * (0.86 + 0.24 * bruit(X / 9.0, nu / 5.0, 97))[..., None] * (1 - 0.16 * (np.sin(nu / 3.4 + 2 * bruit(X / 60.0, nu / 30.0, 99)) > 0.35))[..., None]
        haute = lisse(700, 1300, loin)[..., None] if SAPINS else lisse(1400, 2100, N)[..., None]
        roc = roc * (1 - haute) + haute * (hexa("b9a7a6") * (0.85 + 0.25 * bruit(X / 40.0, nu / 25.0, 98))[..., None])
        kr = np.maximum(lisse(0.85, 1.35, pente), haute[..., 0] * lisse(0.50, 0.80, pente))[..., None]
        c = herbe * (1 - kr) + roc * kr
        neige = lisse(330 if SAPINS else 250, 420 if SAPINS else 330, nu + 90 * (nues(X / 130.0, N / 130.0, 4, 93) - 0.5) - 60 * lisse(0.9, 1.6, pente))[..., None]
        c = c * (1 - neige) + hexa("fbfbff") * neige
        sable = (lisse(34, 10, d) * (1 - kr[..., 0]))[..., None]
        c = c * (1 - sable) + hexa("f2dfae") * sable
        vert = np.where((qa < 0.4)[..., None], hexa("5d9838"), np.where((qa < 0.75)[..., None], hexa("6ea83f"), hexa("8abf52")))
        if SAPINS:
            vert = np.where((qa < 0.5)[..., None], hexa("74b07a"), np.where((qa < 0.8)[..., None], hexa("86bf84"), hexa("a0d08c")))
        ka = (arb > 0.02)[..., None]
        c = np.where(ka, vert * (0.62 + 0.50 * arb[..., None]), c)
        l = lum[..., None]
        ombre = hexa("7f86c0") * 1.05
        c = c * (l * hexa("fff4dc") + (1 - l) * ombre * 0.95)
        if SAPINS:                                          # la neige éclaire, même à l'ombre
            c = c * (1 - 0.42 * neige) + hexa("f4f6ff") * 0.42 * neige
        Y, c = debout(X, N, Y, c)
        # ce qui dépasse
        ang = (Y - OEIL) / q[None]
        M = np.maximum.accumulate(ang, 1)
        for i in range(M.shape[0]):
            k = np.searchsorted(M[i], rng)
            ok = k < len(q)
            k = np.minimum(k, len(q) - 1)
            img[ok, a + i] = c[i, k[ok]]
            prof[ok, a + i] = np.where(d[i, k[ok]] < 0, 1e9, q[k[ok]])      # (la mer n'est pas dans l'image)
            alt[:, a + i] = OEIL + rng * q[k]
    return img, prof, alt


def pinceau(im, a, r=3):
    """Le filtre de Kuwahara : chaque point prend la couleur du voisinage le plus calme ; il reste des coups de pinceau, et des bords nets."""
    best, out = np.full(a.shape, 1e9), np.zeros_like(im)
    w = np.maximum(uniform_filter(a, r + 1), 1e-4)
    moy = np.stack([uniform_filter(im[..., k] * a, r + 1) / w for k in range(3)], -1)
    var = sum(uniform_filter(im[..., k] ** 2 * a, r + 1) / w - moy[..., k] ** 2 for k in range(3))
    var = var + (w < 0.05) * 10
    o = (r + 1) // 2
    for di in (-o, o):
        for dj in (-o, o):
            v = np.roll(var, (di, dj), (0, 1))
            m = v < best
            best = np.where(m, v, best)
            out = np.where(m[..., None], np.roll(moy, (di, dj), (0, 1)), out)
    return out


def choses(c, al, br, ss, L, H, az0, az1, h0, h1):
    from PIL import ImageDraw
    z = 3
    im = Image.new("RGBA", (L * z, H * z), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def ou(x, n, y):
        q = math.hypot(x, n)
        return ((math.degrees(math.atan2(x, n)) - az0) / (az1 - az0) * L * z, (h1 - (y - OEIL) / q) / (h1 - h0) * H * z)
    sol = lambda x, n: float(relief(np.array([[float(x)]]), np.array([[float(n)]]))[0][0, 0])
    e = lambda q: z * L / math.radians(az1 - az0) / q        # un mètre, à cette distance, en pixels de côté
    ev = lambda q: z * H / (h1 - h0) / q                       # et en hauteur
    def trait(pts, l, coul, q):
        d.line([ou(*p) for p in pts], fill=coul, width=max(1, int(l * e(q))), joint="curve")
    # la grande roue de la Fête, sur la côte de l'ouest
    x, n = -640.0, 0.0
    n = float(cote(np.array([x]))[0]) + 46
    q, y0, R = math.hypot(x, n), sol(-640, n), 40.0
    cy = y0 + R + 9
    ux, un = n / q, -x / q                                   # elle nous fait face
    rond = lambda a, r: (x + ux * r * math.cos(a), n + un * r * math.cos(a), cy + r * math.sin(a))
    for s in (-1, 1):
        trait([(x + ux * s * 21, n + un * s * 21, y0 - 2), (x, n, cy)], 2.6, (214, 120, 84, 255), q)
    for r, l in ((R, 2.4), (R * 0.86, 1.3)):
        trait([rond(a, r) for a in np.linspace(0, 2 * math.pi, 90)], l, (232, 92, 74, 255), q)
    for i in range(12):
        a = 2 * math.pi * i / 12 + 0.13
        trait([(x, n, cy), rond(a, R)], 0.9, (244, 226, 190, 255), q)
        px, py = ou(*rond(a, R))
        w, h = 4.6 * e(q), 4.6 * ev(q)
        d.ellipse([px - w, py - h * 0.3, px + w, py + h * 1.7], fill=[(244, 193, 44, 255), (47, 127, 208, 255), (90, 168, 60, 255), (240, 138, 60, 255), (138, 90, 200, 255), (226, 58, 42, 255)][i % 6])
    # des chapiteaux à côté
    for (dx, r, h, co) in ((-62, 17, 25, (240, 138, 60, 255)), (-34, 12, 18, (47, 127, 208, 255)), (52, 15, 23, (226, 58, 42, 255))):
        X, y = x + ux * dx, sol(x + ux * dx, n + 14) - 2
        N = n + un * dx + 6
        p = [ou(X - ux * r, N - un * r, y + h * 0.42), ou(X, N, y + h), ou(X + ux * r, N + un * r, y + h * 0.42)]
        d.polygon(p, fill=co)
        d.polygon([ou(X - ux * r * 0.9, N - un * r * 0.9, y), ou(X - ux * r * 0.9, N - un * r * 0.9, y + h * 0.42), ou(X + ux * r * 0.9, N + un * r * 0.9, y + h * 0.42), ou(X + ux * r * 0.9, N + un * r * 0.9, y)], fill=(250, 238, 208, 255))
        d.polygon([ou(X - ux * r * 0.3, N, y), ou(X - ux * r * 0.25, N, y + h * 0.42), ou(X + ux * r * 0.25, N, y + h * 0.42), ou(X + ux * r * 0.3, N, y)], fill=co)
    # le grand chêne, sur sa colline
    x, n, R = CHENE
    q, y0 = math.hypot(x, n), sol(x, n)
    d.polygon([ou(x - 9, n, y0 - 3), ou(x - 4.5, n, y0 + 10), ou(x - 7, n, y0 + 24), ou(x + 7, n, y0 + 24), ou(x + 4.5, n, y0 + 10), ou(x + 10, n, y0 - 3)], fill=(132, 92, 62, 255))
    g = np.random.default_rng(5)
    B = sorted([(R * 0.86 * math.sqrt(g.uniform()) * math.cos(a), 0.56 * R * math.sqrt(g.uniform()) * math.sin(a)) for a in g.uniform(0, 2 * math.pi, 150)], key=lambda p: p[1])
    for (u, v) in B:
        l = np.clip(0.55 + 0.30 * v / R - 0.28 * u / R + g.uniform(-0.10, 0.10), 0, 1)
        k = (hexa("3f7a34") * (1 - l) + hexa("a4cf58") * l) * 255
        px, py = ou(x + u, n, y0 + 44 + v)
        w = g.uniform(5.5, 9.0)
        d.ellipse([px - w * e(q), py - w * 0.8 * ev(q), px + w * e(q), py + w * 0.8 * ev(q)], fill=tuple(int(i) for i in k) + (255,))
    # l'observatoire, au bord de la falaise de l'est, et la cascade
    x = 520.0
    n = float(cote(np.array([x]))[0]) + 62
    q, y0 = math.hypot(x, n), sol(x, n) - 3
    ux, un = n / q, -x / q
    P = lambda dx, y: ou(x + ux * dx, n + un * dx, y0 + y)
    d.polygon([P(-13, 0), P(-11, 30), P(11, 30), P(13, 0)], fill=(246, 232, 204, 255))
    d.polygon([P(3, 0), P(3, 30), P(11, 30), P(13, 0)], fill=(206, 188, 196, 255))
    a = np.linspace(0, math.pi, 30)
    d.polygon([P(14 * math.cos(u), 30 + 15 * math.sin(u)) for u in a], fill=(84, 116, 184, 255))
    d.polygon([P(14 * math.cos(u), 30 + 15 * math.sin(u)) for u in a[:14]] + [P(2, 30)], fill=(66, 92, 156, 255))
    d.polygon([P(-8, 36), P(-22, 48), P(-19, 52), P(-3, 41)], fill=(230, 178, 60, 255))
    d.rectangle([*P(-3, 19), *P(3, 9)], fill=(120, 96, 90, 255))
    x = 395.0
    c0 = float(cote(np.array([x]))[0])
    ys = np.linspace(0, 1, 14)
    haut = sol(x, c0 + 40)
    b = [ou(x + 1.5 * math.sin(7 * v) - 3 - 3.5 * v, c0 + 28 - 26 * v, haut + 1 - (haut + 2) * v) for v in ys]
    h = [ou(x + 1.5 * math.sin(7 * v + 1) + 3 + 5.0 * v, c0 + 28 - 26 * v, haut + 1 - (haut + 2) * v) for v in ys]
    d.polygon(b + h[::-1], fill=(238, 248, 252, 255))
    o = np.asarray(im.resize((L, H), Image.BOX), np.float32) / 255
    k = o[..., 3:]
    o = np.where(k > 0, o[..., :3] / np.maximum(k, 1e-3), 0)
    c = c * (1 - k) + o * k
    a2 = k[..., 0]
    bb = np.full(al.shape, 0.24)
    br2 = br.reshape(H, ss, L).mean(1) * (1 - a2) + bb * a2
    return c, np.maximum(al, a2), np.repeat(br2, ss, 0)


def lieu(nom, essai=False):
    ss = 1 if essai else 2                                   # on peint deux fois plus haut, puis on réduit : des bords doux
    vu = VUES[nom]
    globals().update({k: x for k, x in vu.items() if k.isupper() or k == "relief"})      # (les autres processus en héritent)
    (az0, az1), (h0, h1), L, H = vu["az"], vu["haut"], vu["l"], vu["h"]
    if essai:
        L, H = L // 2, H // 2
    img, prof, alt, rng = peins(L, H * ss, az0, az1, h0, h1, 1300 if essai else 2600)
    brumes = []
    for k, (pose, a, b) in enumerate(COUCHES):
        # la couche de devant ne montre que la côte ; celle du fond, tout, même ce que la côte cache (elle peut bouger)
        m = ((prof >= a) & (prof < min(b, 1e8))).astype(float)
        c = pinceau(img * m[..., None], m, 5)
        c = np.where((m > 0)[..., None], c, 0)
        # la brume : de loin, et au ras de l'eau
        br = 1 - np.exp(-np.maximum(prof - BRUME[0], 0) / BRUME[1])
        br = np.clip(br + 0.42 * np.exp(-np.maximum(alt - MER, 0) / (6 + prof * 0.022)), 0, 0.96)
        br = np.where(prof < 1e8, br, 0)
        if k == len(COUCHES) - 1:                           # sous la crête de la côte, on prolonge la couleur vers le bas
            for i in range(1, H * ss):
                v = (m[i] < 0.5) & (m[i - 1] > 0.5)
                c[i, v], br[i, v], m[i, v] = c[i - 1, v], br[i - 1, v], 1.0
        red = lambda x: x.reshape(H, ss, L, *x.shape[2:]).mean(1)
        al = red(m)
        c = red(c * m[..., None]) / np.maximum(al, 1e-3)[..., None]
        for _ in range(3):                                  # la couleur déborde un peu sous le bord, sinon il devient sombre
            vide = al < 0.02
            w = uniform_filter((~vide).astype(float), 5)
            f = np.stack([uniform_filter(c[..., i] * ~vide, 5) / np.maximum(w, 1e-3) for i in range(3)], -1)
            c = np.where((vide & (w > 0))[..., None], f, c)
        if k == 0 and vu.get("choses", True):
            c, al, br = choses(c, al, br, ss, L, H, az0, az1, h0, h1)
        brumes.append(gaussian_filter(np.where(al > 0.02, red(br), 0), 1.0))
        im = np.concatenate([np.clip(c, 0, 1), al[..., None]], -1)
        Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(TEXTURES, "pano_%s_%d.webp" % (nom, k)), quality=93, method=5, exact=True)
    br = np.stack([brumes[0], brumes[1], 0 * brumes[0]], -1)
    Image.fromarray((np.clip(br, 0, 1) * 255).astype(np.uint8), "RGB").resize((L // 2, H // 2), Image.BOX).save(os.path.join(TEXTURES, "pano_%s_brume.webp" % nom), quality=92, method=5)
    f = os.path.join(SORTIE, "panorama.json")
    tout = json.load(open(f)) if os.path.exists(f) else {}
    tout[nom] = dict(oeil=OEIL, az=[az0, az1], haut=[h0, h1], couches=[c[0] for c in COUCHES], pale=vu.get("pale", "grandpays"))
    json.dump(tout, open(f, "w"))


if __name__ == "__main__":
    for n in [a for a in sys.argv[1:] if a[0] != "-"] or ["bourg"]:
        lieu(n, "--essai" in sys.argv)
        print("panorama", n)
