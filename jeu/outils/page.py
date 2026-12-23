#!/usr/bin/env python3
"""
La première page (chapitre 6, la dernière des quatre zones) : un dessin d'enfant au crayon de cire. Tout est plat, debout sur une grande feuille.
Au bout de la feuille, la grande toile vide (elle est peinte par scripts/grande_toile.gd). Le plan : docs/dernier_tableau.md

    python3 outils/page.py
"""
import math

import numpy as np

import bati as B
from bati import Piece, maille
from bourg import P_
from coulisses import pave
from dernier import Essai
from pays import Pays
from sculpture import V, chemin, unir

FEUILLE, LIGNE = "f8f0dd", "3d3242"
X, Z0, Z1 = 32.0, -52.0, 57.0                               # la feuille
TOILE = (0.0, -27.5, 44.0, 33.0)                            # la grande toile vide : le milieu, la largeur, la profondeur


# ------------------------------------------------------------------------------------------------ dessiner à plat
def poly(pts):
    """La distance à un polygone (négative dedans)."""
    P = np.array(pts, float)
    Q = np.roll(P, -1, 0)
    def f(p):
        d = np.full(len(p), 1e9)
        s = np.ones(len(p))
        for a, b in zip(P, Q):
            e, w = b - a, p - a
            t = np.clip((w @ e) / (e @ e), 0, 1)
            d = np.minimum(d, np.hypot(*(w - t[:, None] * e).T))
            c1, c2, c3 = p[:, 1] >= a[1], p[:, 1] < b[1], e[0] * w[:, 1] > e[1] * w[:, 0]
            s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        return s * d
    return f


def rond(x, y, r, ry=None, a=0.0):
    ry = ry or r
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    def f(p):
        u, v = (p[:, 0] - x) * c + (p[:, 1] - y) * s, -(p[:, 0] - x) * s + (p[:, 1] - y) * c
        k = np.hypot(u / r, v / ry)
        return (k - 1) * min(r, ry)
    return f


def baton(a, b, ra, rb=None):
    a, b, rb = np.array(a, float), np.array(b, float), rb or ra
    def f(p):
        e = b - a
        t = np.clip(((p - a) @ e) / (e @ e), 0, 1)
        return np.hypot(*(p - a - t[:, None] * e).T) - (ra + (rb - ra) * t)
    return f


def ou(*fs):
    return lambda p: np.min([f(p) for f in fs], axis=0)


def tremble(f, k=0.05, graine=0):                           # un enfant ne tire pas droit
    return lambda p: f(p + k * np.stack([np.sin(p[:, 1] * 3.1 + graine) + 0.5 * np.sin(p[:, 1] * 7.7 + graine * 2), np.sin(p[:, 0] * 2.7 + graine * 3) + 0.5 * np.sin(p[:, 0] * 8.3)], 1))


def plaque(c, f, lo, hi, z=0.0, ep=0.05, pas=0.06, faces=900):
    g = lambda p: np.maximum(f(p[:, :2]), np.abs(p[:, 2] - z) - ep)
    return P_("uni", c, g, (lo[0] - 0.2, lo[1] - 0.2, z - ep - pas * 1.5), (hi[0] + 0.2, hi[1] + 0.2, z + ep + pas * 1.5), min(pas, ep * 1.3), faces)


def traits(lignes, r=0.055, z=0.08, c=LIGNE, k=0.035, faces=130, pas=None):
    """Des traits de crayon de cire : chaque ligne est une suite de points (x, y)."""
    fs, tous = [], []
    for n, l in enumerate(lignes):
        L = np.array(l, float)
        d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(L, axis=0).T))])
        m = max(len(l) if len(l) > 8 else 2, int(d[-1] / max(0.22, r * 3.2)) + 1)      # (un petit rond reste rond)
        t = np.linspace(0, d[-1], m)
        q = np.stack([np.interp(t, d, L[:, 0]), np.interp(t, d, L[:, 1])], 1)
        q = q + k * np.stack([np.sin(t * 2.9 + n * 1.7), np.sin(t * 3.7 + n * 2.3)], 1)
        fs.append(chemin([(x, y, z) for x, y in q], [r * (0.85 + 0.3 * math.sin(i * 1.9 + n)) for i in range(m)]))
        tous.append(q)
    Q = np.concatenate(tous)
    e = r * 2.5
    lo, hi = (Q[:, 0].min() - e, Q[:, 1].min() - e, z - e), (Q[:, 0].max() + e, Q[:, 1].max() + e, z + e)
    return P_("uni", c, unir(*fs), lo, hi, pas or r * 0.8, faces * max(4, len(Q) // 3))


def cercle(x, y, r, ry=None, a0=0, a1=370, n=22):
    ry = ry or r
    return [(x + r * math.cos(math.radians(a)), y + ry * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n)]


def au_sol(c, gauche, droite, y=0.02):
    """Une bande posée sur la feuille, entre deux bords (x, z)."""
    n = len(gauche)
    v = np.array([(x, y, z) for x, z in gauche] + [(x, y, z) for x, z in droite])
    t = np.concatenate([[(i, i + 1, n + i + 1), (i, n + i + 1, n + i)] for i in range(n - 1)])
    a, b, d = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    haut = np.cross(b - a, d - a)[:, 1] < 0                  # (le moteur veut les triangles dans l'autre sens)
    t = np.where(haut[:, None], t, t[:, [0, 2, 1]])
    return Piece("uni", c, v, np.tile(V(0, 1, 0), (len(v), 1)), t)


def dur_(lo, hi):
    k = pave("uni", FEUILLE, lo, hi)
    return (k.v, k.n, k.t)


# ------------------------------------------------------------------------------------------------ la feuille
CHEMIN = [(0.5, 50), (1.6, 42), (-1.6, 34), (1.8, 26), (4.2, 18), (3.4, 9), (0.8, 2), (0, -4)]


def feuille():
    """Une feuille de papier à dessin, grande comme un champ, un coin replié ; l'herbe et le chemin sont gribouillés dessus."""
    from bourg import lisser_pts
    L = np.array(lisser_pts(CHEMIN, 10))
    d = np.gradient(L, axis=0)
    d /= np.maximum(np.hypot(*d.T)[:, None], 1e-9)
    n = np.stack([-d[:, 1], d[:, 0]], 1)
    s = np.arange(len(L))
    l1, l2 = 1.45 + 0.18 * np.sin(s * 0.83), 1.45 + 0.18 * np.sin(s * 0.61 + 2)
    G, D = L + n * l1[:, None], L - n * l2[:, None]
    P = [pave("uni", FEUILLE, (-X, -0.35, Z0), (X, 0.0, Z1))]
    zz = np.linspace(-6.5, 54, 62)                           # l'herbe : elle déborde, elle s'arrête où le bras de l'enfant s'arrêtait
    P.append(au_sol("8fd04c", [(-27.5 - 1.5 * math.sin(z * 0.7) - 1.1 * math.sin(z * 1.9), z) for z in zz], [(27.0 + 1.6 * math.sin(z * 0.6 + 1) + 1.0 * math.sin(z * 2.1), z) for z in zz], 0.015))
    P.append(au_sol("f2bf62", [tuple(q) for q in G], [tuple(q) for q in D], 0.035))
    P.append(au_sol("f2bf62", [(-7.6, 13.0), (-7.4, 16.0), (-4.0, 18.2), (1.8, 19.4)], [(-9.2, 13.0), (-9.4, 17.0), (-4.6, 20.0), (2.0, 21.2)], 0.030))
    f = [chemin([(x, 0.03, z) for x, z in b[::3]], [0.07 + 0.02 * math.sin(i) for i in range(len(b[::3]))]) for b in (G, D)]
    P.append(P_("uni", "a8763a", unir(*f), (-6, -0.1, -6), (8, 0.2, 52), 0.10, 5200))
    c = 9.5                                                  # le coin replié (celui de Plume)
    v = np.array([(X - c, 0.05, Z0 - 0.02), (X + 0.02, 0.05, Z0 + c), (X - c + 1.0, 0.95, Z0 + c - 1.0), (X - c, 0.02, Z0 - 0.02), (X + 0.02, 0.02, Z0 + c)])
    t = np.array([(0, 1, 2), (0, 2, 1)])
    P.append(Piece("uni", "e6d9bc", v, np.tile(V(0, 1, 0), (5, 1)), t))
    return P, [dur_((-X, -1.5, Z0), (X, 0.0, Z1))]


LETTRES = {"G": [[(0.62, 0.86), (0.35, 1.0), (0.08, 0.72), (0.05, 0.3), (0.3, 0.0), (0.62, 0.16), (0.64, 0.46), (0.38, 0.46)]], "A": [[(0.0, 0.0), (0.34, 1.0), (0.68, 0.0)], [(0.12, 0.36), (0.56, 0.36)]],
           "R": [[(0.05, 0.0), (0.05, 1.0), (0.5, 0.92), (0.52, 0.6), (0.08, 0.5), (0.6, 0.0)]], "N": [[(0.6, 0.0), (0.6, 1.0), (0.05, 0.0), (0.05, 1.0)]],      # (le N est à l'envers : elle a six ans)
           "C": [[(0.6, 0.84), (0.3, 1.0), (0.05, 0.6), (0.12, 0.16), (0.4, 0.0), (0.62, 0.14)]], "E": [[(0.58, 1.0), (0.06, 1.0), (0.06, 0.0), (0.6, 0.02)], [(0.06, 0.52), (0.46, 0.52)]],
           "6": [[(0.5, 1.0), (0.12, 0.6), (0.06, 0.2), (0.32, 0.0), (0.56, 0.2), (0.4, 0.46), (0.1, 0.34)]], "S": [[(0.56, 0.88), (0.3, 1.0), (0.08, 0.78), (0.5, 0.42), (0.52, 0.12), (0.26, 0.0), (0.04, 0.14)]]}


def titre():
    """Son nom, en grand, à plat sur la feuille."""
    P = []
    for (mot, x0, z, h, col) in (("GARANCE", -7.6, 47.6, 2.5, "d8453c"), ("6 ANS", 4.6, 45.0, 1.7, "3f77c9")):
        x = x0
        for i, k in enumerate(mot):
            if k == " ":
                x += h * 0.4
                continue
            b = 0.18 * math.sin(i * 2.4) * h * 0.4
            m = [[(x + u * h * 0.82, -(z - b - w * h)) for (u, w) in l] for l in LETTRES[k]]
            q = traits(m, 0.13, 0.04, col, 0.05, 150, 0.09)
            R = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)      # (x, y, z) -> (x, z, -y) : couché sur la feuille
            P.append(Piece("uni", col, q.v @ R.T, q.n @ R.T, q.t))
            x += h * 0.82
    return P, []


# ------------------------------------------------------------------------------------------------ ce qu'elle a dessiné
def maison_dessin():
    """Une maison : un carré, un triangle, de la fumée."""
    mur, toit = [(-2.6, 0), (2.5, 0), (2.8, 4.0), (-2.4, 4.3)], [(-3.4, 4.05), (3.5, 3.85), (0.25, 7.1)]
    che, por = [(1.25, 5.3), (2.05, 4.9), (2.25, 7.0), (1.35, 7.1)], [(-0.7, 0), (0.6, 0), (0.7, 2.15), (-0.55, 2.3)]
    f1, f2 = [(-2.05, 2.1), (-1.05, 2.0), (-1.0, 3.2), (-1.95, 3.3)], [(1.15, 2.2), (2.2, 2.1), (2.25, 3.2), (1.25, 3.35)]
    P = [plaque("ffd95a", tremble(poly(mur), 0.05, 1), (-3, 0), (3, 4.5), 0, 0.10, 0.12, 700), plaque("e8483c", tremble(poly(toit), 0.06, 2), (-3.6, 3.7), (3.7, 7.2), 0.03, 0.12, 0.12, 700),
         plaque("b0703f", poly(che), (1.1, 4.8), (2.4, 7.2), -0.05, 0.08, 0.10, 260), plaque("4a86d8", tremble(poly(por), 0.03, 3), (-0.9, 0), (0.9, 2.5), 0.06, 0.09, 0.10, 420)]
    P += [plaque("bfe6f7", poly(q), (min(a for a, _ in q), min(b for _, b in q)), (max(a for a, _ in q), max(b for _, b in q)), 0.06, 0.09, 0.10, 260) for q in (f1, f2)]
    ferme = lambda q: q + [q[0]]
    croix = lambda q: [[((q[0][0] + q[3][0]) / 2, (q[0][1] + q[3][1]) / 2), ((q[1][0] + q[2][0]) / 2, (q[1][1] + q[2][1]) / 2)], [((q[0][0] + q[1][0]) / 2, (q[0][1] + q[1][1]) / 2), ((q[2][0] + q[3][0]) / 2, (q[2][1] + q[3][1]) / 2)]]
    P.append(traits([ferme(mur), ferme(toit), ferme(por), ferme(f1), ferme(f2), che[1:3] + [che[3], che[0]]] + croix(f1) + croix(f2) + [cercle(0.38, 1.05, 0.09)], 0.065, 0.17))
    P.append(traits([[(1.8 + 0.25 * t + (0.35 + 0.10 * t) * math.cos(t * 2.0), 7.3 + 0.34 * t + (0.35 + 0.08 * t) * math.sin(t * 2.0)) for t in np.linspace(0, 9, 60)]], 0.06, 0.0, "8d8794", 0.0))
    return P, [dur_((-2.6, 0, -0.35), (2.7, 4.0, 0.35)), dur_((-1.7, 4.0, -0.35), (2.0, 5.6, 0.35))]


def fleur(h=8.4, c="f06a9a", graine=0):
    """Une fleur plus haute que la maison. Elle sourit."""
    n = 7
    pe = [rond(1.35 * math.cos(2 * math.pi * k / n + 0.2), h + 1.35 * math.sin(2 * math.pi * k / n + 0.2), 0.85, 0.62, math.degrees(2 * math.pi * k / n + 0.2)) for k in range(n)]
    tige = [(0.25 * math.sin(y * 0.8 + graine), y) for y in np.linspace(0, h - 1.7, 14)]
    P = [traits([tige], 0.17, 0.0, "3f9a4a", 0.0, 90, 0.12), plaque("4fae52", ou(rond(1.15, h * 0.36, 1.1, 0.42, 28), rond(-1.05, h * 0.50, 1.0, 0.40, 150)), (-2.4, h * 0.2), (2.6, h * 0.7), 0.0, 0.08, 0.11, 420)]
    P.append(plaque(c, tremble(ou(*pe), 0.04, graine), (-2.4, h - 2.4), (2.4, h + 2.4), 0.0, 0.09, 0.11, 1100))
    P.append(plaque("ffd23c", tremble(rond(0, h, 0.92), 0.03, graine), (-1.1, h - 1.1), (1.1, h + 1.1), 0.05, 0.10, 0.10, 420))
    P.append(traits([cercle(0, h, 0.92), cercle(-0.30, h + 0.22, 0.07), cercle(0.32, h + 0.20, 0.07), cercle(0, h - 0.02, 0.48, None, 205, 335, 9)], 0.055, 0.16))
    P.append(traits([cercle(1.35 * math.cos(2 * math.pi * k / n + 0.2) * 1.04, h + 1.35 * math.sin(2 * math.pi * k / n + 0.2) * 1.04, 0.74, None, math.degrees(2 * math.pi * k / n + 0.2) - 125, math.degrees(2 * math.pi * k / n + 0.2) + 125, 12) for k in range(n)], 0.05, 0.10))
    return P, [dur_((-0.2, 0, -0.2), (0.2, h - 1.0, 0.2))]


def arbre_dessin(h=5.4, r=2.1, c="58b04a", graine=0):
    """Un arbre : un bâton et une boule gribouillée."""
    g = np.random.default_rng(graine)
    gri = [(r * 0.86 * (1 - t / 34) * math.cos(t * 1.15 + graine), h + r * 0.86 * (1 - t / 34) * math.sin(t * 1.15 + graine)) for t in np.linspace(0, 30, 90)]
    P = [plaque("a8703c", poly([(-0.32, 0), (0.36, 0), (0.24, h - r * 0.6), (-0.22, h - r * 0.6)]), (-0.5, 0), (0.5, h - r * 0.6), 0, 0.10, 0.12, 260),
         plaque(c, tremble(rond(0, h, r, r * 0.94), 0.10, graine), (-r - 0.3, h - r - 0.3), (r + 0.3, h + r + 0.3), 0, 0.11, 0.13, 800), traits([gri], 0.06, 0.14, "2f7a34", 0.02),
         plaque("e8483c", ou(*[rond(*q, 0.17) for q in [(g.uniform(-0.6, 0.6) * r, h + g.uniform(-0.6, 0.6) * r) for _ in range(5)]]), (-r, h - r), (r, h + r), 0.14, 0.08, 0.08, 420),
         traits([[(-0.32, 0), (-0.22, h - r)], [(0.36, 0), (0.24, h - r)], cercle(0, h, r, r * 0.94, 0, 372, 30)], 0.06, 0.16)]
    return P, [dur_((-0.34, 0, -0.3), (0.34, h - r, 0.3))]


def silhouette(k=1.0):
    """Ocre, vu de face, comme elle l'a dessiné : un béret de travers, une cloche, deux bâtons, et un bras plus long que l'autre."""
    fs = [rond(0, 0.985, 0.335, 0.30), rond(-0.05, 1.30, 0.385, 0.135, 13), rond(-0.12, 1.45, 0.075), poly([(-0.12, 0.72), (0.12, 0.72), (0.25, 0.26), (-0.25, 0.26)]),
          baton((-0.13, 0.60), (-0.40, 0.44), 0.062, 0.072), baton((0.13, 0.60), (0.64, 0.40), 0.062, 0.076), baton((-0.10, 0.30), (-0.11, 0.07), 0.080, 0.088), baton((0.10, 0.30), (0.11, 0.07), 0.080, 0.088)]
    f = ou(*fs)
    return lambda p: f(p / k) * k


def famille():
    """Elle, et quelqu'un dont il ne reste que la place : tout autour, elle a colorié."""
    K = 1.12
    S = silhouette(K)
    bl = [(2.25 * math.cos(a) * (1 + 0.07 * math.sin(5 * a)) + 0.75, 1.38 + 1.62 * math.sin(a) * (1 + 0.06 * math.sin(7 * a + 1))) for a in np.linspace(0, 2 * math.pi, 40)[:-1]]
    fond = lambda p: np.maximum(np.maximum(poly(bl)(p), 0.02 - p[:, 1]), -(S(p) - 0.03))
    P = [plaque("9ad4ef", fond, (-1.8, 0), (3.3, 3.2), -0.06, 0.05, 0.045, 3600), plaque(LIGNE, lambda p: np.maximum(np.abs(S(p) - 0.05) - 0.026, 0.01 - p[:, 1]), (-0.7, 0), (0.9, 1.8), 0.0, 0.05, 0.035, 3200)]
    x = 1.52                                                 # la petite Garance : deux couettes, une robe en triangle, des doigts en râteau
    P.append(plaque("d5364d", ou(rond(x, 1.28, 0.40, 0.38), rond(x - 0.46, 1.34, 0.15, 0.20, 20), rond(x + 0.46, 1.34, 0.15, 0.20, -20)), (x - 0.8, 0.8), (x + 0.8, 1.8), 0.02, 0.05, 0.05, 700))
    P.append(plaque("ffcfae", rond(x, 1.22, 0.33, 0.31), (x - 0.4, 0.8), (x + 0.4, 1.6), 0.07, 0.05, 0.05, 420))
    P.append(plaque("f28ab8", poly([(x - 0.10, 0.90), (x + 0.10, 0.90), (x + 0.36, 0.34), (x - 0.36, 0.34)]), (x - 0.5, 0.3), (x + 0.5, 1.0), 0.04, 0.05, 0.05, 360))
    main = lambda mx, my, s: [[(mx, my), (mx + s * 0.13 * math.cos(a), my + 0.13 * math.sin(a))] for a in (-0.7, 0.0, 0.7)]
    P.append(traits([cercle(x, 1.22, 0.33, 0.31), [(x - 0.10, 0.90), (x + 0.10, 0.90), (x + 0.36, 0.34), (x - 0.36, 0.34), (x - 0.10, 0.90)], [(x - 0.14, 0.76), (0.86, 0.47)], [(x + 0.14, 0.76), (x + 0.58, 1.02)],
                     [(x - 0.13, 0.34), (x - 0.15, 0.03), (x - 0.28, 0.03)], [(x + 0.13, 0.34), (x + 0.15, 0.03), (x + 0.28, 0.03)]]
                    + main(x + 0.58, 1.02, 1) + main(0.86, 0.47, -1), 0.028, 0.13, LIGNE, 0.010, 90))
    P.append(traits([cercle(x - 0.125, 1.27, 0.095), cercle(x + 0.130, 1.27, 0.095), [(x - 0.03, 1.28), (x + 0.03, 1.28)], cercle(x, 1.19, 0.15, None, 205, 335, 9)], 0.017, 0.14, LIGNE, 0.0, 160))
    P.append(plaque(LIGNE, ou(rond(x - 0.115, 1.265, 0.030), rond(x + 0.120, 1.265, 0.030)), (x - 0.2, 1.2), (x + 0.2, 1.35), 0.13, 0.02, 0.018, 220))
    P.append(traits([[(-1.35, 2.55), (-1.05, 2.72), (-0.85, 2.5), (-0.6, 2.72), (-0.35, 2.52)], [(2.35, 2.35), (2.55, 2.55), (2.75, 2.32), (2.95, 2.5)]], 0.04, 0.02, "ffffff", 0.02))
    return P, []


def oiseau_v(l=1.0):
    """Un oiseau : un V."""
    return [traits([[(-l, 0.34 * l), (-0.55 * l, 0.52 * l), (-0.2 * l, 0.3 * l), (0, 0), (0.24 * l, 0.34 * l), (0.6 * l, 0.55 * l), (l, 0.32 * l)]], 0.07, 0.0)], []


def nuage_dessin(l=3.0):
    """Un nuage : des bosses, et du bleu qui déborde."""
    b = [rond(-0.55 * l, 0, 0.42 * l, 0.30 * l), rond(0.0, 0.14 * l, 0.50 * l, 0.36 * l), rond(0.55 * l, -0.02 * l, 0.40 * l, 0.28 * l)]
    f = ou(*b)
    P = [plaque("cfe8f6", f, (-l * 1.1, -l * 0.4), (l * 1.1, l * 0.6), 0, 0.10, 0.14, 700), plaque("6ba6da", lambda p: np.abs(f(p)) - 0.05, (-l * 1.1, -l * 0.4), (l * 1.1, l * 0.6), 0.08, 0.06, 0.08, 1400)]
    return P, []


def cadre_toile():
    """Le bord de la grande toile : quatre lattes, à plat."""
    (cx, cz, l, p) = TOILE
    e, P = 0.55, []
    for (lo, hi) in (((-l / 2 - e, -p / 2 - e), (l / 2 + e, -p / 2)), ((-l / 2 - e, p / 2), (l / 2 + e, p / 2 + e)), ((-l / 2 - e, -p / 2), (-l / 2, p / 2)), ((l / 2, -p / 2), (l / 2 + e, p / 2))):
        P.append(pave("bois", "c58f58", (lo[0], -0.2, lo[1]), (hi[0], 0.10, hi[1])))
    return P, [(k.v, k.n, k.t) for k in P]


def tabouret():
    P = [P_("bois", "b9814c", chemin([(-0.02, 0.44, 0), (0.02, 0.44, 0)], [0.30, 0.30]), (-0.4, 0.2, -0.4), (0.4, 0.8, 0.4), 0.05, 400)]
    f = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.34, np.abs(p[:, 1] - 0.44) - 0.05)
    P = [P_("bois", "b9814c", f, (-0.45, 0.3, -0.45), (0.45, 0.6, 0.45), 0.04, 420)]
    P.append(P_("bois", "8a5a34", unir(*[chemin([(0.18 * math.cos(a), 0.42, 0.18 * math.sin(a)), (0.30 * math.cos(a), 0, 0.30 * math.sin(a))], [0.04, 0.035]) for a in (0.4, 2.5, 4.6)]), (-0.4, -0.05, -0.4), (0.4, 0.5, 0.4), 0.035, 500))
    return P, []


# ------------------------------------------------------------------------------------------------ 4. la première page
def dernier_page():
    W = Essai("dernier_page")
    pose = lambda f, x, y, z, a=0, **k: W.emprunte("page", f, x, y, z, a, **k)
    ob = W.ob
    pose("feuille", 0, 0, 0)
    pose("titre", 0, 0, 0)
    pose("maison_dessin", -8.4, 0, 12.6, 4)
    pose("fleur", -15.4, 0, 14.0, 6)
    pose("fleur", 15.6, 0, 20.0, -8, h=3.2, c="f59a3c", graine=2)
    pose("fleur", -20.6, 0, 24.0, 12, h=2.4, c="a879dc", graine=4)
    pose("arbre_dessin", 17.0, 0, 8.4, -10)
    pose("arbre_dessin", -22.5, 0, 9.0, 12, h=4.4, r=1.7, c="7cc24a", graine=3)
    pose("famille", 9.4, 0, 14.6, -14)
    for (x, y, z, l) in ((-3.0, 11.0, 4.0, 1.1), (0.6, 12.6, 2.0, 0.9), (21.0, 12.0, 2.0, 1.2), (11.0, 14.5, -2.0, 0.8)):
        pose("oiseau_v", x, y, z, 0, l=l)
    for (x, y, z, l) in ((-17.0, 14.0, -2.0, 3.4), (9.5, 16.5, -6.0, 3.0), (25.0, 11.0, -3.0, 2.6)):
        pose("nuage_dessin", x, y, z, 0, l=l)
    pose("cadre_toile", TOILE[0], 0, TOILE[1])
    pose("tabouret", 0, 0, -6.4)
    ob("toile", 0, 53.5, y=0.0, vers="dernier_crayon", angle=180, retour=1)
    ob("place_vide", 9.4, 14.6, y=0.0, angle=-14)           # le blanc en forme de bonhomme
    ob("garance", 0, -6.4, y=0.0, angle=180, sauf="chapitre6")
    ob("grande_toile", TOILE[0], TOILE[1], y=0.0, l=TOILE[2], p=TOILE[3])
    for (x, z) in ((1.6, 42), (-1.6, 34), (1.8, 26), (4.2, 18), (3.4, 9), (0.8, 2)):
        ob("goutte", x, z, y=1.0)
    W.batir()
    W.ecrire(dict(titre="La première page", arrivee=[0.9, 0.4, 44.5], rayon=330, rayon_eclat=20, musique="page", ambiance="cire", aspect=4, fond=-18, retour="dernier_crayon", carte=[-X, Z0, X, Z1],
                  vues=dict(arrivee=[[-14.0, 15.0, 52.0], [0.0, 4.0, 10.0], [4.6, 3.2, 50.0], [-1.0, 3.6, 14.0]])))


if __name__ == "__main__":
    dernier_page()
