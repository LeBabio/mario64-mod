#!/usr/bin/env python3
"""Le papier des menus : la feuille, les étiquettes, les coups de pinceau et les hachures (assets/menu/*.png).   python3 outils/papeterie.py
Tout est gris ou blanc : le jeu donne la couleur (scripts/papeterie.gd), selon ce qu'Ocre a retrouvé."""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "menu")
K = 3
g = np.random.default_rng(12)


def bruit(h, l, pas, graine=0):
    r = np.random.default_rng(graine).random((max(2, h // pas + 2), max(2, l // pas + 2)))
    return np.asarray(Image.fromarray((r * 255).astype("uint8")).resize((l, h), Image.BICUBIC), float) / 255


def ecrire(nom, a):
    """a : h x l x 4, entre 0 et 1, trois fois trop grand."""
    im = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("uint8"), "RGBA")
    # (réduire sans que le noir des points vides ne bave sur les bords)
    al = np.asarray(im, float)
    pre = al.copy(); pre[..., :3] *= al[..., 3:] / 255
    l, h = im.width // K, im.height // K
    c = [np.asarray(Image.fromarray(pre[..., i].astype("float32")).resize((l, h), Image.BOX)) for i in range(4)]
    s = np.stack(c, -1); s[..., :3] = np.where(s[..., 3:] > 0.5, s[..., :3] * 255 / np.maximum(s[..., 3:], 0.5), 255)
    Image.fromarray(np.clip(s + 0.5, 0, 255).astype("uint8"), "RGBA").save(os.path.join(SORTIE, nom + ".png"), optimize=True)


def cadre(l, h, marge, tremble, graine, coin=26):
    """La distance signée (en points du fichier) à un rectangle aux coins ronds, dont le bord tremble comme un trait à la main."""
    L, H = l * K, h * K
    y, x = np.mgrid[0:H, 0:L].astype(float)
    x = x / K - l / 2; y = y / K - h / 2
    x = x + (bruit(H, L, 40 * K, graine) - 0.5) * tremble
    y = y + (bruit(H, L, 40 * K, graine + 1) - 0.5) * tremble
    qx = np.abs(x) - (l / 2 - marge - coin); qy = np.abs(y) - (h / 2 - marge - coin)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - coin


def doux(d, e=0.5):
    return np.clip(0.5 - d / (2 * e), 0, 1)


def crayon(d, ep, graine, dur=0.35):
    """Un trait de crayon le long de d = 0 : il appuie plus ou moins, et il accroche le grain du papier."""
    H, L = d.shape
    e = ep * (0.65 + 0.7 * bruit(H, L, 26 * K, graine))
    t = doux(np.abs(d) - e / 2, 0.7)
    return t * np.clip(1.15 - dur * bruit(H, L, 2 * K, graine + 1) * 1.6, 0, 1)


def feuille():
    l = h = 384
    H, L = h * K, l * K
    d = cadre(l, h, 26, 5.0, 3, 10)
    # le bord du papier est un peu déchiqueté
    d = d + (bruit(H, L, 5 * K, 9) - 0.5) * 2.4
    grain = 0.55 * bruit(H, L, 2 * K, 21) + 0.45 * bruit(H, L, 60 * K, 22)
    papier = np.array([0.975, 0.935, 0.850]) + (grain[..., None] - 0.5) * np.array([0.035, 0.040, 0.055])
    papier -= np.clip((d + 26) / 26, 0, 1)[..., None] ** 2 * np.array([0.03, 0.05, 0.08])
    ombre = doux(np.roll(d, (7 * K, 2 * K), (0, 1)) - 4, 11) * 0.42
    a = doux(d, 0.7)
    rgb = papier * a[..., None] + np.array([0.10, 0.07, 0.16]) * (1 - a[..., None])
    al = a + (1 - a) * ombre
    # le bord épais de la feuille, puis deux traits de crayon
    b = crayon(d + 0.6, 2.4, 31)
    for (t, f, c) in ((b, 0.95, (0.16, 0.11, 0.18)), (crayon(d + 15 + (bruit(H, L, 70 * K, 41) - 0.5) * 5, 1.5, 33, 0.7), 0.60, (0.35, 0.30, 0.36)), (crayon(d + 19 + (bruit(H, L, 64 * K, 43) - 0.5) * 6, 1.1, 35, 0.8), 0.42, (0.35, 0.30, 0.36))):
        rgb = rgb * (1 - t[..., None] * f) + np.array(c) * t[..., None] * f
        al = np.maximum(al, t * f)
    ecrire("feuille", np.dstack([rgb, al]))


def etiquette(nom, l, h, graine, marge=5, coin=12):
    """Un papier découpé (le fond, blanc) et son contour au crayon : deux images, pour teinter le fond seul."""
    H, L = h * K, l * K
    d = cadre(l, h, marge, 3.2, graine, coin)
    a = doux(d, 0.6)
    v = 0.955 + 0.045 * bruit(H, L, 3 * K, graine + 5)
    v = v - 0.07 * np.clip((np.mgrid[0:H, 0:L][0] / K - h * 0.62) / (h * 0.38), 0, 1)
    ecrire(nom + "_fond", np.dstack([v, v, v, a]))
    t = crayon(d + 0.4, 2.5, graine + 7, 0.30)
    d2 = cadre(l, h, marge + 0.3, 4.5, graine + 60, coin)
    t = np.maximum(t, crayon(d2 + 0.6, 1.1, graine + 8, 0.6) * 0.55)
    u = np.ones((H, L))
    ecrire(nom + "_trait", np.dstack([u, u, u, t]))


def touche(nom, l, h, graine, plein=0.80, bouts=0.16):
    """Un coup de pinceau horizontal : des poils qui filent, un départ net, une fin qui s'effiloche."""
    H, L = h * K, l * K
    y, x = np.mgrid[0:H, 0:L].astype(float)
    u = x / L; v = y / H * 2 - 1
    onde = 0.10 * np.sin(u * 5.1 + graine) + 0.05 * np.sin(u * 13 + graine * 2)
    r = np.random.default_rng(graine)
    fils = np.interp(np.arange(H), np.linspace(0, H, 46), r.random(46))[:, None]
    fin = np.interp(np.arange(H), np.linspace(0, H, 30), r.random(30))[:, None]
    debut = np.interp(np.arange(H), np.linspace(0, H, 14), r.random(14))[:, None]
    bord = plein + 0.10 * (bruit(H, L, 34 * K, graine + 2) - 0.5) * 2
    a = np.clip((bord - np.abs(v - onde * 0.6)) * 9, 0, 1)
    a *= np.clip((u - 0.010 - 0.030 * debut) * 90, 0, 1)
    a *= np.clip((1 - 0.012 - bouts * fin - u) * 40, 0, 1)
    sec = np.clip((u - 0.62) / 0.38, 0, 1) * 0.85 + 0.10
    a *= np.clip(1.25 - sec * np.clip((fils - 0.52) * 5, 0, 1) * (0.7 + 0.6 * bruit(H, L, 9 * K, graine + 4)), 0, 1)
    lum = 0.93 + 0.13 * (fils - 0.5) + 0.05 * (bruit(H, L, 12 * K, graine + 3) - 0.5)
    lum = lum - 0.10 * np.clip((np.abs(v - onde * 0.6) - bord + 0.16) * 8, 0, 1)
    ecrire(nom, np.dstack([lum, lum, lum, a]))


def hachure(nom, l, h, graine, pas=6.0):
    """Le même coup, mais au crayon : des traits penchés, serrés."""
    im = Image.new("L", (l * K, h * K), 0)
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(graine)
    x = 4.0
    while x < l - 4:
        p = [(x + r.normal(0, 0.8) + 0.34 * h * (0.5 - t) + 1.5 * np.sin(t * 3 + x), h * (0.10 + 0.80 * t) + r.normal(0, 0.5)) for t in np.linspace(r.uniform(-0.03, 0.08), r.uniform(0.92, 1.03), 7)]
        d.line([(a * K, b * K) for a, b in p], fill=int(r.uniform(120, 215)), width=max(1, int(K * r.uniform(1.0, 1.9))), joint="curve")
        x += pas * r.uniform(0.7, 1.25)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.5 * K)), float) / 255
    a *= 0.62 + 0.55 * bruit(h * K, l * K, 2 * K, graine + 1)
    u = np.ones_like(a)
    ecrire(nom, np.dstack([u, u, u, a]))


def eclabousse(nom, t, graine):
    """Une grosse tache et ses gouttes, pour les coins de la page."""
    N = t * K
    y, x = np.mgrid[0:N, 0:N].astype(float) / N * 2 - 1
    r = np.random.default_rng(graine)
    a = np.arctan2(y, x); d = np.hypot(x, y)
    ray = 0.44 + sum(r.uniform(0.02, 0.07) * np.sin(k * a + r.uniform(0, 6)) for k in range(2, 9))
    m = np.clip((ray - d) * 60, 0, 1)
    for _ in range(9):
        b, q, z = r.uniform(0, 6.28), r.uniform(0.60, 0.90), r.uniform(0.018, 0.075)
        cx, cy = q * np.cos(b), q * np.sin(b)
        al, tr = (x - cx) * np.cos(b) + (y - cy) * np.sin(b), -(x - cx) * np.sin(b) + (y - cy) * np.cos(b)
        m = np.maximum(m, np.clip((1 - np.hypot(al / 1.7, tr) / z) * z * 60, 0, 1))
    lum = 0.93 - 0.10 * np.clip((d - ray + 0.09) * 14, 0, 1) + 0.10 * np.clip(1 - np.hypot(x + 0.15, y + 0.18) * 5, 0, 1)
    ecrire(nom, np.dstack([lum, lum, lum, m]))
    # la même, au crayon : le contour et quelques hachures
    c = crayon((d - ray) * t / 2, 1.8, graine + 3, 0.4)
    h_ = np.clip(1 - np.abs(((x * 0.7 + y) * t / 2 / 7) % 1 - 0.5) * 7, 0, 1) * np.clip((ray - d) * 30, 0, 1) * np.clip((x * 0.4 + y + 0.18) * 4, 0, 1) * 0.55
    u = np.ones((N, N))
    ecrire(nom + "_crayon", np.dstack([u, u, u, np.maximum(c, h_)]))


def feuillage():
    """Une guirlande de feuilles (blanche, à teinter) pour les bords de la page, et son dessin au crayon."""
    l, h = 300, 60
    im = Image.new("L", (l * K, h * K), 0); tr = Image.new("L", (l * K, h * K), 0)
    d, e = ImageDraw.Draw(im), ImageDraw.Draw(tr)
    ax = lambda t: (10 + 280 * t, 32 + 9 * np.sin(t * 7.5))
    e.line([tuple(K * q for q in ax(t)) for t in np.linspace(0, 1, 60)], fill=230, width=int(1.8 * K))
    d.line([tuple(K * q for q in ax(t)) for t in np.linspace(0, 1, 60)], fill=255, width=int(3.0 * K))
    for i in range(15):
        t = (i + 0.6) / 15
        x, y = ax(t)
        s = 1 if i % 2 else -1
        a = np.radians(-52 * s + 9 * np.sin(i * 2.3)); lg = 19 + 4 * np.sin(i * 1.7)
        c, n = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        P = [np.array([x, y]) + c * lg * u + n * (6.2 * np.sin(np.pi * u ** 0.8)) for u in np.linspace(0, 1, 14)]
        Q = [np.array([x, y]) + c * lg * u - n * (6.2 * np.sin(np.pi * u ** 0.8)) for u in np.linspace(1, 0, 14)]
        f = [tuple(q * K) for q in P + Q]
        d.polygon(f, fill=255); tr_ = f + [f[0]]
        e.line(tr_, fill=235, width=int(1.5 * K)); e.line([tuple(P[0] * K), tuple(P[-1] * K)], fill=150, width=K)
    a = np.asarray(im, float) / 255
    lum = 0.90 + 0.12 * bruit(h * K, l * K, 9 * K, 4)
    ecrire("feuillage", np.dstack([lum, lum, lum, a]))
    u = np.ones_like(a)
    ecrire("feuillage_crayon", np.dstack([u, u, u, np.asarray(tr.filter(ImageFilter.GaussianBlur(0.4 * K)), float) / 255]))


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    feuille()
    for i in range(3): etiquette("bouton%d" % i, 192, 60, 11 + 100 * i)
    etiquette("carte", 160, 176, 71, 6, 14)
    touche("touche0", 320, 72, 3); touche("touche1", 320, 72, 8); touche("touche2", 320, 72, 14)
    hachure("hachure", 320, 72, 5)
    for i in range(3): eclabousse("tache%d" % i, 150, 4 + 7 * i)
    feuillage()
    print("papeterie :", len(os.listdir(SORTIE)), "fichiers")
