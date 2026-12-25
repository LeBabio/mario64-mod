#!/usr/bin/env python3
"""Les matières des bâtiments, peintes par calcul et sans raccord visible. Le gris multiplie la couleur du modèle ; l'alpha porte le trait de crayon."""
import os

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
T = 512
Y, X = np.mgrid[0:T, 0:T] / T
L = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def bruit(sx, sy, g):
    """Un bruit doux qui se répète : sx, sy = taille des taches (en pixels)."""
    f = np.fft.fft2(np.random.default_rng(g).normal(size=(T, T)))
    fy, fx = np.meshgrid(np.fft.fftfreq(T), np.fft.fftfreq(T), indexing="ij")
    n = np.fft.ifft2(f * np.exp(-2 * np.pi ** 2 * ((fx * sx) ** 2 + (fy * sy) ** 2))).real
    return n / n.std()


def ecrire(nom, v, trait, teinte=(1, 1, 1)):
    v = np.clip(v, 0, 1.0)
    im = np.stack([np.clip(v * t, 0, 1) for t in teinte] + [1 - np.clip(trait, 0, 0.95)], -1)
    Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(os.path.join(SORTIE, "b_%s.png" % nom))


def crepi():
    v = 0.93 + 0.025 * bruit(60, 60, 1) + 0.022 * bruit(22, 5, 2) + 0.012 * bruit(3, 3, 3)
    n = bruit(26, 2.2, 5)
    ecrire("crepi", v, 0.42 * L(2.35, 2.9, n))


def uni():
    ecrire("uni", 0.94 + 0.022 * bruit(50, 50, 6) + 0.014 * bruit(5, 5, 7), 0 * X)


def bois():
    n = 4
    k = np.floor(X * n).astype(int)
    u = X * n - k
    g = np.random.default_rng(8)
    ton = g.uniform(0.86, 1.0, n)[k]
    veine = np.sin((u * 5 + 0.22 * bruit(16, 90, 9)) * 6.283)
    bord = np.minimum(u, 1 - u)
    v = ton * (0.93 + 0.045 * veine + 0.02 * bruit(4, 40, 10)) * (0.70 + 0.30 * L(0.0, 0.07, bord))
    ecrire("bois", v, np.maximum(0.9 * L(0.035, 0.012, bord), 0.38 * L(0.86, 0.99, veine)))


def tuile():
    """Des écailles rondes, posées en quinconce : chacune a sa teinte et son ombre."""
    n = 8
    v, trait = np.zeros((T, T)), np.zeros((T, T))
    g = np.random.default_rng(12)
    ton = g.uniform(0.80, 1.0, (n, n))
    ondule = 0.010 * bruit(18, 18, 13)
    yy = (Y * n + ondule * 2)
    fait = np.zeros((T, T), bool)
    # du haut vers le bas de l'image : v grandit quand on descend la pente ; la tuile du dessus recouvre celle du dessous
    for r in range(0, -3, -1):
        j = np.floor(yy).astype(int) + r
        xx = X * n + 0.5 * (j % 2) + ondule
        i = np.floor(xx).astype(int)
        fx, fy = xx - i - 0.5, yy - j                        # fy : 0 en haut de la tuile, elle descend jusqu'à ~1,35
        fin = 0.95 + 0.42 * np.sqrt(np.clip(1 - (fx / 0.5) ** 2, 0, 1))
        dedans = (fy < fin)
        d = np.minimum(fin - fy, (0.5 - np.abs(fx)) * 1.3)
        c = ton[j % n, i % n] * (0.80 + 0.20 * L(0.1, 1.2, fy)) * (0.86 + 0.14 * L(0.0, 0.10, d))
        q = 0.92 * L(0.085, 0.03, d)
        m = dedans & ~fait & (r == -1)
        if r == -1:
            v[m], trait[m] = c[m], q[m]
            fait |= m
        elif r == 0:
            v0, t0 = c, q
        else:
            pass
    m = ~fait
    ombre = 0.80
    v[m], trait[m] = (v0 * ombre)[m], t0[m] * 0
    v *= 1 + 0.02 * bruit(5, 5, 14)
    ecrire("tuile", v, trait)


def pierre():
    g = np.random.default_rng(15)
    n = 6
    P = np.array([((i + 0.5 * (j % 2) + g.uniform(-0.22, 0.22)) / n, (j + 0.5 + g.uniform(-0.16, 0.16)) / (n + 2)) for j in range(n + 2) for i in range(n)])
    tous = np.concatenate([P + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)]) * [1, 1.45]
    ton = np.tile(g.uniform(0.84, 1.0, len(P)), 9)
    w = np.column_stack([(X + 0.006 * bruit(20, 20, 16)).ravel(), ((Y + 0.006 * bruit(20, 20, 17)) * 1.45).ravel()])
    d, i = cKDTree(tous).query(w, k=2)
    e = (d[:, 1] - d[:, 0]).reshape(T, T)
    v = ton[i[:, 0]].reshape(T, T) * (0.86 + 0.14 * L(0.01, 0.07, e)) * (1 + 0.02 * bruit(6, 6, 18))
    j = L(0.008, 0.020, e)
    ecrire("pierre", 0.70 * (1 - j) + v * j, 0.85 * L(0.022, 0.006, e))


def roche():
    """La roche des falaises : des couches douces, un peu penchées, et quelques fissures."""
    y = Y + 0.030 * bruit(70, 84, 21) + 0.0035 * bruit(15, 15, 22)      # (trop plissées, les couches se replient et font des nœuds, comme du bois)
    k = y * 5
    g = np.random.default_rng(23)
    ton = g.uniform(0.82, 1.0, 5)
    i = np.floor(k).astype(int)
    u = k - i
    a, b = ton[i % 5], ton[(i + 1) % 5]
    v = a + (b - a) * L(0.72, 1.0, u)
    v = v * (0.90 + 0.10 * L(0.0, 0.16, u)) * (1 + 0.030 * bruit(26, 7, 24) + 0.014 * bruit(5, 3, 25))
    P = g.uniform(0, 1, (9, 2))                               # des fissures : le bord de grandes écailles, qui s'amincit et s'arrête
    tous = np.concatenate([P + [a_, b_] for a_ in (-1, 0, 1) for b_ in (-1, 0, 1)]) * [1, 0.62]
    w = np.column_stack([(X + 0.016 * bruit(20, 20, 26) + 0.005 * bruit(6, 6, 27)).ravel(), ((Y + 0.016 * bruit(20, 20, 29)) * 0.62).ravel()])
    d, _ = cKDTree(tous).query(w, k=2)
    e, ici = (d[:, 1] - d[:, 0]).reshape(T, T), L(0.55, 1.25, bruit(42, 42, 30))
    ecrire("roche", v, np.maximum(0.60 * L(0.055, 0.015, np.minimum(u, 1 - u)) * L(-0.5, 0.6, bruit(40, 14, 28)), 0.55 * ici * L(0.003 + 0.010 * ici, 0.001, e)))


def dessus():
    """Le dessus d'un rocher, le sol d'une grotte : de la pierre usée par les pas, quelques fissures qui s'arrêtent, des cailloux."""
    g = np.random.default_rng(41)
    P = g.uniform(0, 1, (13, 2))
    tous = np.concatenate([P + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
    w = np.column_stack([(X + 0.020 * bruit(34, 34, 42) + 0.006 * bruit(9, 9, 43)).ravel(), (Y + 0.020 * bruit(34, 34, 44) + 0.006 * bruit(9, 9, 45)).ravel()])
    d, i = cKDTree(tous).query(w, k=2)
    e = (d[:, 1] - d[:, 0]).reshape(T, T)
    ton = np.tile(g.uniform(0.89, 0.99, len(P)), 9)[i[:, 0]].reshape(T, T)
    v = 0.945 + (ton - 0.94) * L(0.0, 0.05, e)
    v = v * (1 + 0.026 * bruit(40, 40, 46) + 0.016 * bruit(7, 7, 47))
    ici = L(0.1, 0.8, bruit(46, 46, 48))                      # (une fissure sur deux, et elle s'amincit avant de finir)
    trait = 0.62 * ici * L(0.004 + 0.014 * ici, 0.002, e)
    v = v * (1 - 0.13 * ici * L(0.045, 0.0, e))
    for _ in range(26):                                       # les cailloux : une ombre dessous, un dessus clair, un trait
        x, y, r, a = g.uniform(0, 1), g.uniform(0, 1), g.uniform(0.008, 0.021), g.uniform(0, np.pi)
        dx, dy = (X - x + 0.5) % 1 - 0.5, (Y - y + 0.5) % 1 - 0.5
        q = np.hypot(dx * np.cos(a) + dy * np.sin(a), (dy * np.cos(a) - dx * np.sin(a)) * 1.45) / r
        v = v * (1 - 0.20 * L(1.9, 0.9, np.hypot(dx - 0.004, dy - 0.006) / r))
        m = L(1.05, 0.93, q)
        v = v * (1 - m) + m * (0.99 - 0.13 * L(-0.5, 1.0, (dx + dy) / r))
        trait = np.maximum(trait * (1 - m), 0.72 * L(0.80, 0.94, q) * L(1.14, 1.02, q))
    ecrire("dessus", v, trait)


def feuille():
    """Le feuillage des grands arbres : des touches en forme de feuille, la pointe en bas ; des masses au soleil, d'autres à l'ombre."""
    g = np.random.default_rng(51)
    soleil = L(-0.75, 0.75, 0.8 * bruit(40, 32, 52) + 0.45 * bruit(17, 14, 53))
    ton, trait = 0.90 + 0.02 * bruit(9, 9, 54), np.zeros((T, T))
    n = 15
    P = [((i + 0.5 * (j % 2) + g.uniform(-0.38, 0.38)) / n, (j + g.uniform(-0.38, 0.38)) / n) for j in range(n) for i in range(n)]
    for (x, y) in P:                                          # du haut vers le bas : chacune recouvre un peu celles du dessus
        a, l, c = g.normal(0, 0.55), g.uniform(0.050, 0.070), g.uniform(0.84, 1.0)
        dx, dy = (X - x + 0.5) % 1 - 0.5, (Y - y + 0.5) % 1 - 0.5
        u, v = dx * np.cos(a) + dy * np.sin(a), (dy * np.cos(a) - dx * np.sin(a)) / l
        q = np.abs(u) / l - 0.46 * np.sqrt(np.clip(1 - v * v, 0, 1)) * (1 - 0.32 * v)
        m = L(0.03, -0.03, q) * (np.abs(v) < 1)
        ton = ton * (1 - 0.10 * L(0.20, 0.0, q) * (np.abs(v) < 1.15) * (1 - m))
        ton = ton * (1 - m) + m * c * (1.02 - 0.12 * L(0.2, -0.9, v)) * (1 - 0.05 * L(0.05, 0.0, np.abs(u) / l))
        trait = trait * (1 - m)
        trait = np.maximum(trait, 0.55 * L(0.075, 0.02, np.abs(q)) * L(-0.15, 0.55, v) * (np.abs(v) < 1.02))
    im = [np.clip(ton * (s + (h - s) * soleil), 0, 1) for s, h in ((0.70, 1.0), (0.81, 1.0), (0.88, 0.80))]
    im = np.stack(im + [1 - np.clip(trait, 0, 0.95)], -1)
    Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(os.path.join(SORTIE, "b_feuille.png"))


if __name__ == "__main__":
    for f in (crepi, uni, bois, tuile, pierre, roche, dessus, feuille):
        f()
    Image.new("RGBA", (4, 4), (0, 0, 0, 0)).save(os.path.join(SORTIE, "carte_vide.png"))
    print("matières peintes")
