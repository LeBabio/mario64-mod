#!/usr/bin/env python3
"""
Sépia, la ville aux trois couches (chapitre 5, seconde moitié ; le plan : docs/sepia.md).
Une ville perchée, en pente, qu'on traverse d'un bout à l'autre. La clé « couches » dit dans quelles couches un morceau existe :
1 l'esquisse, 2 la peinture, 3 le blanc. Sans clé, il est dans les trois.

    python3 outils/sepia.py           # le lieu
    python3 outils/sepia.py --sol     # la peinture du sol
    python3 outils/sepia.py --plan f.png   # vu du ciel, pour vérifier
"""
import math
import sys

import numpy as np

import bati as B
from bati import Piece, Toit, arche, maille, murs, ry, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, grand_arbre, monte, points_plateaux, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

D = 114.0
VIDE = -15.0
Y_EAU, Y_LIT = 8.4, 4.3
# la rue, du bas jusqu'en haut : (x, z, hauteur)
ENTREE = [(0, 101, 0), (0, 90, 0), (0, 72, 0)]
RUE = [(0, 57, 0.0), (0, 48, 0.8), (-9, 41, 2.2), (-20, 36.5, 3.8), (-28, 29, 5.6), (-28, 19, 7.2), (-19, 11, 8.2), (-8, 6, 8.9), (5, 3, 9.0), (16, -3, 9.0), (24, -10, 9.0), (24, -14, 9.2), (22, -23, 10), (8, -24, 10), (-8, -24, 10)]
CHANTIER = [(-10, -45, 17), (4, -45, 17), (18, -46, 17)]
HAUT = [(0, -76, 20.5), (0, -84, 22), (0, -98, 22)]
ILES = [(ENTREE, 11.0), (RUE, 11.0), (CHANTIER, 8.0), (HAUT, 12.5)]
MASSES = [(5, 3, 15.0), (-26, -12, 11.5), (-14, -14, 10), (0, -14, 10), (14, -14, 10), (38, -16, 11.5), (46, -13, 7), (26, -28, 9), (0, -92, 14), (0, -22, 14), (-12, -26, 10), (0, 52, 17)]
CANAL = (-30.5, 48.0, -16.0, -8.0)                         # x0, x1, z0, z1
LAVOIR = (-20.5, -11.5)                                    # il enjambe le canal, entre ces deux x
COUR = (-33.0, -18.6, -20.0, -4.0)
FOSSE, TRANCHEE, RAVIN = (58.6, 70.6), (16.8, 29.2), (-73.6, -52.0)
RANG = -30.5                                               # la rangée de maisons du nord, qui se tient contre le mur du chantier
TOITS = [(22, 10), (12, 10), (2, 10), (-8, 10)]
Z_MUR = -38.4                                              # le mur du chantier
TILLEUL, TRONC = (5.0, 3.0), (15.5, 1.7)
TOUR, Y_TOUR = (0.0, -98.0), 22.0
ROUE, R_ROUE, N_AUBES = (38.0, 13.4, -14.4), 5.8, 6
APPUIS = [((2.0, 18.0, -55.4), 3), ((6.5, 18.7, -59.2), 2), ((2.6, 19.4, -63.6), 1), ((-3.2, 19.9, -65.2), 3), ((-2.0, 20.4, -70.9), 1)]


def _dense(pts, n=14):
    P = np.array(pts, float)
    out = []
    for a, b in zip(P[:-1], P[1:]):
        out += [a + (b - a) * t for t in np.linspace(0, 1, n, endpoint=False)]
    return np.array(out + [P[-1]])


_S = np.concatenate([_dense(p) for (p, _) in ILES])
_R = np.concatenate([np.full(len(_dense(p)), r) for (p, r) in ILES])


def terre(x, z):
    """À quelle distance du bord de la ville est-on ? (négatif : dessus)"""
    x, z = np.asarray(x, float), np.asarray(z, float)
    d = np.full(x.shape, 99.0)
    for (px, pz, _), r in zip(_S[::2], _R[::2]):
        d = np.minimum(d, np.hypot(x - px, z - pz) - r)
    for (px, pz, r) in MASSES:
        d = np.minimum(d, np.hypot(x - px, z - pz) - r)
    d = np.where((z < FOSSE[1] - 0.2) & (z > 54), np.maximum(d, np.abs(x) - 15.5), d)
    for (px, pz, *_) in MAISONS:
        d = np.minimum(d, np.hypot(x - px, z - pz) - 6.4)
    a = 1.1 * np.sin(x / 4.3 + 1) * np.cos(z / 5.1) + 0.5 * np.sin(x / 1.9 + z / 2.3)
    d = d + a
    d = np.maximum(d, np.minimum(z - RAVIN[0], RAVIN[1] - z) + 0.5 * np.sin(x / 3.0))              # le ravin coupe la ville en deux
    d = np.where((z < Z_MUR + 1.0) & (z > RAVIN[1] - 1), np.maximum(d, np.abs(x - 3) - 19 + a), d)
    return d


def sol_de(x, z):
    """La hauteur du sol, sans les bords de la ville."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    n, h = np.zeros(x.shape), np.zeros(x.shape)
    for (px, pz, y) in _S:
        w = 1.0 / ((x - px) ** 2 + (z - pz) ** 2 + 2.0) ** 2.5
        n, h = n + w, h + w * y
    y = h / n
    # le chantier est sept mètres au-dessus de la rue, d'un coup
    s = lisse(Z_MUR + 0.6, Z_MUR - 0.6, z) * lisse(RAVIN[0] - 4, RAVIN[0] + 4, z)
    y = np.where(z < -18, np.where(z > -56, np.minimum(y, 10.2) * (1 - s) + 17.0 * s, np.maximum(y, 17.0)), y)
    # les quais, la cour : plats
    q = lisse(5.0, 1.5, np.maximum(np.maximum(CANAL[0] - 2 - x, x - CANAL[1]), np.maximum(-18.5 - z, z + 5.0)))
    y = y * (1 - q) + 9.1 * q
    # le fossé de l'entrée : on peut toujours en ressortir du côté sud, par la droite
    large = 1.0 + 8.0 * lisse(4.0, 9.0, x)
    f = lisse(FOSSE[0], FOSSE[0] + 0.7, z) * lisse(FOSSE[1], FOSSE[1] - large, z)
    y = y * (1 - f) - 5.0 * f
    # la tranchée de la rue des Fours : pareil
    large = 1.0 + 7.0 * lisse(-30.0, -34.0, x)
    f = lisse(TRANCHEE[0], TRANCHEE[0] + 0.7, z) * lisse(TRANCHEE[1], TRANCHEE[1] - large, z) * lisse(-14.5, -15.5, x)
    y = y * (1 - f) + 0.6 * f
    # le lit du canal
    c = np.maximum(np.maximum(CANAL[0] - x, x - CANAL[1]), np.maximum(CANAL[2] - z, z - CANAL[3]))
    f = lisse(0.05, -0.75, c)
    y = y * (1 - f) + Y_LIT * f
    return y


def relief(x, z):
    y, d = sol_de(x, z), terre(x, z)
    return y - 34.0 * lisse(0.0, 7.0, d) - 5.0 * lisse(-0.6, 0.6, d)


def masques(x, z):
    n = 0.24 * bruit2(x, z, 2.6, 1) + 0.14 * bruit2(x, z, 1.0, 2)
    x, z = np.asarray(x, float), np.asarray(z, float)
    pave = np.min([dist_rue(x, z, [(a, b) for (a, b, _) in p]) - w for (p, w) in ((ENTREE, 2.6), (RUE, 3.1), (HAUT, 3.0))] +
                  [np.hypot(x - 5, z - 3) - 10.8, np.hypot(x, z + 86) - 10.5, np.maximum(np.abs(x - 6) - 26, np.abs(z + 6.6) - 1.7), np.maximum(np.abs(x - 6) - 33, np.abs(z + 17.6) - 1.7)], axis=0)
    terre_ = np.min([np.maximum(np.abs(x - 3) - 20, np.abs(z + 45) - 6.6), np.maximum(np.abs(x + 27) - 6.5, np.abs(z + 12) - 8.5), np.maximum(np.abs(x) - 18, np.abs(z - 64.6) - 6.5),
                     np.maximum(np.abs(x + 28) - 14, np.abs(z - 23) - 5.8), np.maximum(np.abs(x - 9) - 40, np.abs(z + 12) - 4.4)], axis=0)
    return pave + n, terre_ + n, 9 + 0 * x


# ------------------------------------------------------------------------------------------------ des formes
BOIS, PIERRE, CLAIR, CREPI, TUILE, CREME = "a9764a", "cdbb9c", "e6d7b8", "e3c79a", "a8573a", "f4efe4"


def poutres(*segs, r=0.09):
    return unir(*[boudin(a, b, r) for (a, b) in segs])


def volee(d, m, y0, y1, w=0.62):
    """Un escalier de planches, de d (x, z) en y0 jusqu'à m en y1, et son palier. Pour les pieds : une rampe. -> (ce qu'on voit, ce qu'on touche)"""
    L = math.hypot(m[0] - d[0], m[1] - d[1])
    ux, uz = (m[0] - d[0]) / L, (m[1] - d[1]) / L
    H_ = y1 - y0
    n = int(math.ceil(H_ / 0.29))
    def loc(p):                                            # (en travers, en hauteur, en long)
        x, z = p[:, 0] - d[0], p[:, 2] - d[1]
        return np.column_stack([x * uz - z * ux, p[:, 1] - y0, x * ux + z * uz])
    f = unir(*[boite((0, H_ * (k + 1) / n - 0.05, L * (k + 0.5) / n), (w, 0.05, L / n / 2 + 0.03), 0.02) for k in range(n)],
             *[boudin((t * w * 0.8, -0.02, 0), (t * w * 0.8, H_ - 0.16, L), 0.07) for t in (-1, 1)])
    pal = boite((0, H_ - 0.07, L + 0.40), (w, 0.07, 0.45), 0.03)
    c, k = L / math.hypot(L, H_), H_ / math.hypot(L, H_)
    r = lambda q: np.maximum(np.maximum(np.abs(q[:, 0]) - w, np.abs(q[:, 2] - L / 2) - L / 2 - 0.1), np.abs(q[:, 1] * c - q[:, 2] * k + 0.09) - 0.09)
    return (lambda p: np.minimum(f(loc(p)), pal(loc(p)))), (lambda p: np.minimum(r(loc(p)), pal(loc(p))))


def charpente(a=3.0, b=2.5, h=3.1, ht=3.0, etages=1, monte=False, pont=False):
    """Une maison qui n'est encore que des traits : des poteaux, des poutres. monte : un escalier et des planchers, jusqu'au faîte.
    pont : une plate-forme au sommet, à la hauteur du faîte."""
    X, Z = a - 0.12, b - 0.12
    coins = [(s * X, t * Z) for s in (-1, 1) for t in (-1, 1)]
    ys = [3.0 + 2.7 * k for k in range(etages - 1)] + [h]
    S = [((x, -0.3, z), (x, h, z)) for (x, z) in coins]
    for y in ys:
        S += [((-X, y, t * Z), (X, y, t * Z)) for t in (-1, 1)] + [((s * X, y, -Z), (s * X, y, Z)) for s in (-1, 1)]
    F = h + ht
    S += [((-X, F, 0), (X, F, 0))] + [((s * X, h, t * Z), (s * X, F, 0)) for s in (-1, 1) for t in (-1, 1)] + [((0, h, t * Z), (0, F, 0)) for t in (-1, 1) if not monte]
    y0 = 0.0
    for y in ys:                                           # les croix, sur les côtés
        S += [((s * X, y0 + 0.2, -Z), (s * X, y - 0.2, Z)) for s in (-1, 1)]
        y0 = y
    lo, hi = (-a - 0.4, -0.5, -b - 0.4), (a + 0.4, F + 0.4, b + 0.4)
    P = [P_("bois", BOIS, poutres(*S), lo, hi, 0.075, 3400)]
    C = [maille(poutres(*S[:4], r=0.16), lo, hi, 0.2, 200)]
    if monte:                                              # un plancher par étage, percé du côté où l'on monte
        niv = ys + [F + 0.05]
        y0, s = 0.0, 1
        for i, y in enumerate(niv):
            haut = i == len(niv) - 1
            cote = (-1) ** i                               # un escalier de planches le long du pignon ; le dernier, le long de la façade
            d, m = ((s * (X - 0.55), cote * (Z - 0.30)), (s * (X - 0.55), -cote * (Z - 0.62))) if not haut else ((s * (X - 1.08), cote * (Z - 0.76)), (-s * (X - 1.38), cote * (Z - 0.76)))
            sol_ = boite((-s * 0.575, y - 0.09, 0), (X - 0.675, 0.09, Z - 0.05), 0.04) if not haut else boite((-s * 0.35, y - 0.09, 0), (2.05, 0.09, 1.0), 0.04)
            mar, rampe = volee(d, m, y0, y)
            if not haut:                                   # un garde-corps, aux deux pignons
                mar = unir(mar, *[boudin((t * X, y + 0.85, -Z), (t * X, y + 0.85, Z), 0.08) for t in (-1, 1)], *[boudin((t * X, y - 0.1, k * Z * 0.5), (t * X, y + 0.85, k * Z * 0.5), 0.06) for t in (-1, 1) for k in (-1, 0, 1)])
                rampe = unir(rampe, *[boite((t * X, y + 0.45, 0), (0.09, 0.45, Z), 0.02) for t in (-1, 1)])
            lo2, hi2 = (-a - 0.5, y0 - 0.3, -b - 0.2), (a + 0.5, y + 1.1, b + 0.2)
            A = [P_("bois", "c79a66", unir(sol_, mar), lo2, hi2, 0.06, 2200), maille(unir(sol_, rampe), lo2, hi2, 0.08, 700)]
            P.append(A[0]); C.append(A[1])
            y0, s = y, -s
    if pont:
        A = solide("bois", "c79a66", boite((0, F - 0.02, 0), (X, 0.10, 1.3), 0.05), (-a - 0.3, F - 0.4, -1.6), (a + 0.3, F + 0.3, 1.6), 0.09, 300, 0.16)
        P.append(A[0]); C.append(A[1])
    return P, C


def mur_perce(l=30.0, h=6.6, ep=1.0, trou=None, c=PIERRE, creneaux=True, fond=1.0):
    """Un mur droit, d'ouest en est. trou = (largeur, hauteur) : une arche au milieu."""
    n = int(l / 2.2)
    f0 = lambda p: smax(np.maximum(np.abs(p[:, 0]) - l / 2, np.abs(p[:, 2]) - ep + 0.012 * np.clip(p[:, 1], 0, 9) - 0.05 * np.sin(p[:, 0] * 0.8 + p[:, 1])), np.maximum(p[:, 1] - h, -fond - p[:, 1]), 0.10)
    fs = [f0]
    if creneaux:
        x = lambda p: (p[:, 0] / l * n + 0.5) % 1.0 - 0.5
        fs.append(lambda p: smax(np.maximum(np.abs(x(p)) * l / n - 0.62, np.abs(p[:, 2]) - ep + 0.02), np.maximum(p[:, 1] - h - 0.85, h - 0.3 - p[:, 1]), 0.12))
    f = unir(*fs) if len(fs) > 1 else f0
    P = []
    if trou:
        a0 = arche(trou[0], trou[1], -3, 3)
        a = lambda p: np.minimum(a0(p), a0(p + V(0, 0.5, 0)))      # (sous l'arche, le sol passe : pas de pierre au ras des pavés)
        g = f
        f = lambda p: smax(np.maximum(g(p), np.abs(p[:, 0]) - l / 2 - 0.1), -a(p), 0.07)
        P.append(P_("uni", "b79a72", lambda p: np.maximum(np.maximum(np.maximum(np.abs(a(p) - 0.12) - 0.24, np.abs(np.abs(p[:, 2]) - ep) - 0.09), -p[:, 1]), np.where(p[:, 1] < 0.6, trou[0] / 2 - 0.13 - np.abs(p[:, 0]), -9.0)), (-trou[0] / 2 - 0.6, -0.1, -ep - 0.4), (trou[0] / 2 + 0.6, trou[1] + 0.6, ep + 0.4), 0.09, 1400))
    A = solide("pierre", c, f, (-l / 2 - 0.3, -fond - 0.2, -ep - 0.4), (l / 2 + 0.3, h + 1.2, ep + 0.4), 0.17, int(1500 + l * 60), 0.27)
    return [A[0]] + P, [A[1]]


def tourelle(h=8.6, r=2.3):
    fut = tour([(-3, r + 0.35), (0, r + 0.28), (1.0, r), (h - 1.0, r - 0.16), (h - 0.6, r + 0.22), (h, r + 0.22), (h + 0.05, r)])
    A = solide("pierre", CLAIR, fut, (-r - 0.8, -3.2, -r - 0.8), (r + 0.8, h + 0.3, r + 0.8), 0.15, 1400, 0.26)
    t = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - (r + 0.75) * np.clip(1 - (p[:, 1] - h + 0.2) / (r * 2.2), 0, None) ** 1.3 - 0.04) * 0.8, h - 0.25 - p[:, 1], 0.1)
    v, n, tr = maille(t, (-r - 1.1, h - 0.6, -r - 1.1), (r + 1.1, h + r * 2.4, r + 1.1), 0.13, 1100)
    P = [A[0], Piece("tuile", TUILE, v, n, tr, np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 4 / 6.2832, (h + 5 - v[:, 1]) * 1.1 / 3.4]))]
    P += [k.place(V(0, h * 0.45, r - 0.12)) for k in B.fenetre(volets=False, fleurs=False, cadre="b79a72")]
    return P, [A[1], maille(t, (-r - 1.1, h - 0.6, -r - 1.1), (r + 1.1, h + r * 2.4, r + 1.1), 0.3, 260)]


def seuil(l=9.0, prof=1.3):
    A = solide("pierre", CLAIR, boite((0, -1.4, 0), (l / 2, 1.4, prof), 0.12), (-l / 2 - 0.2, -3, -prof - 0.3), (l / 2 + 0.2, 0.3, prof + 0.3), 0.13, 500, 0.22)
    return [A[0]], [A[1]]


def planche(l=13.0, larg=0.72):
    """Le pont, dans l'esquisse : une seule planche, qui plie un peu."""
    y = lambda x: -0.30 * (1 - (2 * x / l) ** 2)
    f = lambda p: smax(np.maximum(np.abs(p[:, 0]) - larg, np.abs(p[:, 2]) - l / 2), np.abs(p[:, 1] - y(p[:, 2]) + 0.09) - 0.09, 0.04)
    A = solide("bois", "c79a66", f, (-larg - 0.2, -0.8, -l / 2 - 0.2), (larg + 0.2, 0.3, l / 2 + 0.2), 0.08, 700, 0.13)
    return [A[0]], [A[1]]


def pont_leve(l=9.0, larg=2.3):
    """Relevé contre la porte : on voit le dessous du tablier, et ses chaînes. Il ne bouche que le haut de l'arche."""
    R = rot(-14, 0, 0)
    f = lambda p: boite((0, 0, 0), (larg, l / 2, 0.14), 0.06)((p - V(0, 4.6 + l / 2, 1.6)) @ R)
    P = [P_("bois", BOIS, f, (-larg - 0.3, 4, -0.6), (larg + 0.3, 5.2 + l, 4.2), 0.10, 700)]
    tr = unir(*[boite((0, y, 0.17), (larg + 0.05, 0.14, 0.08), 0.04) for y in (-3.4, 0, 3.4)])
    P.append(P_("bois", "6b4a30", lambda p: tr((p - V(0, 4.6 + l / 2, 1.6)) @ R), (-larg - 0.3, 4, -0.6), (larg + 0.3, 5.2 + l, 4.4), 0.08, 500))
    P.append(P_("uni", "5a5066", poutres(((-2.6, 6.4, 0.8), (-larg, 8.6, 1.9)), ((2.6, 6.4, 0.8), (larg, 8.6, 1.9)), r=0.05), (-3, 6, 0), (3, 9, 2.4), 0.05, 260))
    return P, [maille(f, (-larg - 0.3, 4, -0.6), (larg + 0.3, 5.2 + l, 4.2), 0.2, 260)]


def coule(p, g, s=1.0):
    """Un bruit qui coule vers le bas : la peinture épaisse."""
    return 0.10 * s * np.sin(p[:, 0] * 2.3 / s + g) * np.cos(p[:, 2] * 2.1 / s - g) + 0.06 * s * np.sin(p[:, 0] * 4.7 / s + p[:, 2] * 3.9 / s + g * 2)


def bouchon(l=3.4, h=4.4, ep=1.1, graine=0):
    """De la peinture qui a rempli une arche, et qui a bavé des deux côtés."""
    a = arche(l + 0.3, h + 0.15, -ep, ep)
    f = fondre(0.4, a, *[boudin((x, y, z * (ep + 0.05)), (x, -0.1, z * (ep + 0.15)), 0.26, 0.42) for i, (x, y) in enumerate(((-1.1, 2.6), (-0.3, 3.4), (0.6, 2.9), (1.25, 1.9))) for z in (-1, 1)])
    e = l / 2 + 0.7
    A = solide("uni", CREME, lambda p: f(p) + 0.4 * coule(p, graine), (-e, -0.6, -ep - 1.0), (e, h + 0.6, ep + 1.0), 0.13, 1500, 0.24)
    return [A[0]], [A[1]]


def porte_close(l=3.4, h=4.4):
    a = arche(l + 0.1, h + 0.05, -0.16, 0.16)
    lame = lambda p: a(p) + 0.03 * (np.abs(((p[:, 0] + 9) / 0.42) % 1 - 0.5) > 0.44)
    A = solide("bois", "8a5a38", lame, (-l / 2 - 0.3, -0.3, -0.4), (l / 2 + 0.3, h + 0.3, 0.4), 0.07, 1300, 0.2)
    fer = lambda p: np.maximum(a(p) - 0.04, np.minimum(np.abs(np.abs(p[:, 1] - 2.0) - 1.1) - 0.11, np.abs(p[:, 0]) - 0.03))
    pan = boite((0, 2.45, 0.24), (0.75, 0.32, 0.05), 0.04)
    return [A[0], P_("uni", "4a4356", fer, (-l / 2 - 0.3, 0, -0.4), (l / 2 + 0.3, h + 0.3, 0.4), 0.06, 800), P_("uni", "f0dfba", pan, (-1, 2, 0.1), (1, 2.9, 0.4), 0.05, 160)], [A[1]]


def coulee(l=12.0, larg=3.4, dy=1.6, creux=0.5, ep=0.9, graine=0):
    """Une langue de peinture durcie, de z = +l/2 (en bas, y = 0) à z = -l/2 (y = dy) : on marche dessus."""
    t = lambda z: np.clip(0.5 - z / l, 0, 1)
    y = lambda z: dy * t(z) - creux * np.sin(t(z) * math.pi) + 0.0
    def f(p):
        k = p[:, 1] - y(p[:, 2])
        w = larg * (1 + 0.16 * np.sin(p[:, 2] * 0.9 + graine) + 0.08 * np.sin(p[:, 2] * 2.3 + graine * 2)) - 0.10 * np.clip(-k, 0, 3)
        d = smax(np.maximum(np.abs(p[:, 0]) - w, np.abs(p[:, 2]) - l / 2 - 0.4), np.maximum(k, -ep - k - 0.35 * np.sin(p[:, 0] * 2.0 + graine) * np.sin(p[:, 2] * 1.3)), 0.35)
        return d + 0.35 * coule(p, graine)
    gou = [boudin((s * larg * (0.75 + 0.1 * math.sin(i * 3)), float(y(z)) - 0.3, z), (s * larg * (0.75 + 0.1 * math.sin(i * 3)), float(y(z)) - 1.3 - 0.9 * abs(math.sin(i * 2.1 + graine)), z), 0.24, 0.10) for i, z in enumerate(np.linspace(-l * 0.42, l * 0.42, 7)) for s in (-1, 1)]
    g = fondre(0.3, f, *gou)
    lo, hi = (-larg * 1.35, min(0, dy) - creux - ep - 2.6, -l / 2 - 0.8), (larg * 1.35, max(0, dy) + 0.6, l / 2 + 0.8)
    A = P_("uni", CREME, g, lo, hi, 0.15, 2600)
    return [A], [maille(f, lo, hi, 0.24, 900)]


def nappe(l=12.0, larg=8.0, y0=-4.2, graine=0):
    """Un morceau de canal rempli de peinture sèche ; le dessus est en y = 0, un peu bosselé."""
    f = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - l / 2, np.abs(p[:, 2]) - larg / 2), np.maximum(p[:, 1] - 0.12 * np.sin(p[:, 0] * 0.8 + graine) * np.cos(p[:, 2] * 1.1) - 0.05 * np.sin(p[:, 0] * 2.6 + p[:, 2] * 2.2), y0 - p[:, 1]))
    A = solide("uni", CREME, f, (-l / 2 - 0.2, y0 - 0.3, -larg / 2 - 0.2), (l / 2 + 0.2, 0.5, larg / 2 + 0.2), 0.22, 1600, 0.4)
    return [A[0]], [A[1]]


def lavoir(l=9.0, larg=13.0, dessous=7.3, sol=9.2):
    """Il enjambe le canal : on ne passe que dessous, dans l'eau. Origine : au milieu, y = 0 en bas du monde (hauteurs absolues)."""
    base = lambda p: smax(np.maximum(np.abs(p[:, 0]) - l / 2, np.abs(p[:, 2]) - larg / 2), np.maximum(p[:, 1] - sol - 0.25, np.where(np.abs(p[:, 2]) < 3.7, dessous, 3.0) - p[:, 1]), 0.08)
    A = solide("pierre", PIERRE, base, (-l / 2 - 0.3, 2.8, -larg / 2 - 0.3), (l / 2 + 0.3, sol + 0.6, larg / 2 + 0.3), 0.17, 1700, 0.3)
    m = lambda p: smax(np.maximum(np.abs(p[:, 0] + l * 0.30) - 0.42, np.abs(p[:, 2]) - 8.3), np.maximum(p[:, 1] - sol - 11.4, sol - 0.4 - p[:, 1]), 0.08)
    M = solide("crepi", CREPI, m, (-l / 2 - 0.3, sol - 0.7, -8.6), (l / 2, sol + 11.8, 8.6), 0.18, 1200, 0.3)
    po = unir(*[boudin((l * 0.38, sol, z), (l * 0.38, sol + 3.3, z), 0.20) for z in (-5.6, -1.9, 1.9, 5.6)])
    Q = solide("bois", BOIS, po, (l * 0.2, sol - 0.2, -7), (l * 0.6, sol + 3.6, 7), 0.10, 700, 0.2)
    T = Toit("pignon", larg / 2, l * 0.36, sol + 2.9, 1.3, 0.5, 1.1)
    R90 = rot(0, 90, 0)
    v, n, t = maille(T.champ(), (-larg / 2 - 1.2, sol + 2.2, -l * 0.42 - 1.2), (larg / 2 + 1.2, sol + 5.8, l * 0.42 + 1.2), 0.13, 1500)
    toit = Piece("tuile", TUILE, v, n, t, T.uv(v)).place((0.3, 0, 0), R90)
    vc, nc, tc = maille(T.champ(), (-larg / 2 - 1.2, sol + 2.2, -l * 0.42 - 1.2), (larg / 2 + 1.2, sol + 5.8, l * 0.42 + 1.2), 0.28, 500)
    bac = lambda p: np.maximum(boite((0.7, sol + 0.55, 0), (1.5, 0.45, 4.6), 0.12)(p), -boite((0.7, sol + 0.95, 0), (1.2, 0.5, 4.3), 0.08)(p))
    K = solide("pierre", CLAIR, bac, (-1.2, sol, -5), (2.6, sol + 1.3, 5), 0.11, 1100, 0.2)
    grille = unir(*[boudin((l / 2 + 0.05, dessous - 0.2, z), (l / 2 + 0.05, Y_EAU + 0.5, z), 0.07) for z in np.linspace(-3.4, 3.4, 12)])
    G = P_("uni", "4a4356", grille, (l / 2 - 0.3, dessous - 0.5, -3.8), (l / 2 + 0.4, Y_EAU + 0.8, 3.8), 0.07, 700)
    return [A[0], M[0], Q[0], toit, K[0], G], [A[1], M[1], Q[1], (vc @ R90.T + V(0.3, 0, 0), nc @ R90.T, tc), K[1]]


def pas_creuse(l=9.0):
    """Dans l'esquisse, on n'a pas encore creusé sous le lavoir."""
    f = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - l / 2 + 0.3, np.abs(p[:, 2]) - 3.95), np.maximum(p[:, 1] - 7.7, 3.6 - p[:, 1])) + 0.08 * np.sin(p[:, 1] * 3 + p[:, 2] * 2)
    A = solide("roche", "c9ad84", f, (-l / 2 - 0.2, 3.3, -4.3), (l / 2 + 0.2, 8.0, 4.3), 0.2, 900, 0.36)
    return [A[0]], [A[1]]


def enceinte(x0=-33.0, x1=-18.6, z0=-20.0, z1=-4.0, h=11.0):
    """Les murs de la cour ; hauteurs depuis le sol. L'est est fermé par le lavoir."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    X, Z = (x1 - x0) / 2, (z1 - z0) / 2
    u = lambda p: np.min([np.maximum(np.abs(np.abs(p[:, 2]) - Z) - 0.45, np.abs(p[:, 0]) - X - 0.45), np.maximum(np.abs(p[:, 0] + X) - 0.45, np.abs(p[:, 2]) - Z)], 0)
    f = lambda p: smax(u(p), np.maximum(p[:, 1] - h, -5.5 - p[:, 1]), 0.08)
    A = solide("crepi", CREPI, f, (-X - 0.7, -5.7, -Z - 0.7), (X + 0.7, h + 0.3, Z + 0.7), 0.2, 2400, 0.34)
    cap = lambda p: np.maximum((p[:, 1] - h - 0.62 + 0.75 * np.abs(u(p) + 0.45)) * 0.8, np.maximum(u(p) - 0.28, h - 0.12 - p[:, 1]))
    v, n, t = maille(cap, (-X - 1.0, h - 0.4, -Z - 1.0), (X + 1.0, h + 0.9, Z + 1.0), 0.13, 2200)
    return [A[0], Piece("tuile", TUILE, v, n, t, np.column_stack([(v[:, 0] + v[:, 2]) / 3.4, np.abs(v[:, 1]) / 3.4]))], [A[1], maille(cap, (-X - 1.0, h - 0.4, -Z - 1.0), (X + 1.0, h + 0.9, Z + 1.0), 0.28, 700)]


def echafaud(niveaux=((0.0, 1.7), (2.6, 3.4), (5.2, 5.1), (7.8, 6.8)), larg=1.5):
    """Des planches de plus en plus hautes : (x, hauteur). Rien au-dessus de la tête quand on saute de l'une à l'autre. Pour grimper dans l'esquisse."""
    H = max(y for (_, y) in niveaux)
    xs = sorted({x for (x, _) in niveaux})
    x0, x1 = xs[0] - 1.3, xs[-1] + 1.3
    pl = unir(*[boite((x, y - 0.09, 0), (1.25, 0.09, larg / 2), 0.04) for (x, y) in niveaux])
    A = solide("bois", "c79a66", pl, (x0 - 0.3, 0.8, -larg), (x1 + 0.3, H + 0.3, larg), 0.08, 1000, 0.14)
    z = larg * 0.55
    haut = lambda x: max(y for (u, y) in niveaux if abs(u - x) < 1.6)
    t = [((x, -0.3, s * z), (x, haut(x) + 0.7, s * z)) for x in [x0] + [u + 1.3 for u in xs] for s in (-1, 1)]
    t += [((u - 1.3, 0.3, -z), (u + 1.3, haut(u), -z)) for u in xs]
    return [A[0], P_("bois", BOIS, poutres(*t, r=0.07), (x0 - 0.3, -0.5, -larg), (x1 + 0.3, H + 1.2, larg), 0.08, 2200)], [A[1]]


def aube(larg=1.5):
    """Un godet de la roue du moulin, toujours à plat ; le dessus est en y = 0."""
    A = solide("bois", "b98552", boite((0, -0.13, 0), (0.95, 0.13, larg), 0.06), (-1.2, -0.5, -larg - 0.3), (1.2, 0.2, larg + 0.3), 0.08, 300, 0.14)
    b = poutres(*[((x, -0.2, z), (0, 0.0 - 0.75, z)) for x in (-0.8, 0.8) for z in (-larg + 0.1, larg - 0.1)], r=0.07)
    return [A[0], P_("bois", "8a5a38", b, (-1.1, -1, -larg - 0.2), (1.1, 0, larg + 0.2), 0.07, 300)], [A[1]]


def roue(r=5.8, n=6, larg=1.5):
    fs = [anneau((0, 0, z), k, 0.13, rot(90, 0, 0)) for z in (-larg - 0.15, larg + 0.15) for k in (r, r * 0.62)]
    fs += [boudin((0, 0, z), (r * math.cos(a), r * math.sin(a), z), 0.11) for z in (-larg - 0.15, larg + 0.15) for a in np.arange(n * 2) * math.pi / n]
    fs.append(boudin((0, 0, -larg - 1.6), (0, 0, larg + 0.5), 0.34))
    e = r + 0.4
    return [P_("bois", "8a5a38", unir(*fs), (-e, -e, -larg - 1.9), (e, e, larg + 0.9), 0.11, 5200)], []


def jetee(l=3.2, larg=1.1, h=6.0):
    f = unir(boite((0, -0.10, 0), (larg, 0.10, l / 2), 0.04))
    A = solide("bois", "b98552", f, (-larg - 0.2, -0.4, -l / 2 - 0.2), (larg + 0.2, 0.2, l / 2 + 0.2), 0.08, 300, 0.14)
    return [A[0], P_("bois", BOIS, poutres(*[((s * (larg - 0.15), -h, z), (s * (larg - 0.15), 0.35, z)) for s in (-1, 1) for z in (-l * 0.4, l * 0.4)], r=0.12), (-larg - 0.2, -h - 0.2, -l / 2), (larg + 0.2, 0.6, l / 2), 0.11, 400)], [A[1]]


def moulin(h=11.6, a=3.6, b=3.2, grenier=True):
    """Le moulin à eau : une haute maison ; tout en haut, le grenier."""
    P, S = B.maison(a=a, b=b, h=h, ht=3.6, etages=4, mur=CREPI, tuile=TUILE, volet="8a5a38", fleur="d98a4a", colombage=True, chem=None, lucarne=False, graine=5)
    return P, S


def moulin_trace(h=11.6, a=3.6, b=3.2, grenier=9.0):
    """Le même, pas encore construit : on voit le grenier, avec son plancher."""
    P, S = charpente(a, b, h, 3.6, 4)
    A = solide("bois", "c79a66", unir(boite((0, grenier - 0.1, 0), (a - 0.1, 0.1, b - 0.1), 0.04), boite((0, grenier - 0.1, b + 0.55), (1.3, 0.1, 0.7), 0.04)), (-a, grenier - 0.4, -b), (a, grenier + 0.2, b + 1.5), 0.10, 500, 0.18)
    return P + [A[0]], S + [A[1]]


def grue(h=15.0, l=11.0):
    m = poutres(*[((s * 0.8, -0.4, t * 0.8), (s * 0.8, h, t * 0.8)) for s in (-1, 1) for t in (-1, 1)], *[((s * 0.8, y, -0.8), (s * 0.8, y + 1.6, 0.8)) for s in (-1, 1) for y in np.arange(0, h - 1.6, 1.6)],
                *[((-0.8, y, t * 0.8), (0.8, y + 1.6, t * 0.8)) for t in (-1, 1) for y in np.arange(0, h - 1.6, 1.6)], r=0.08)
    br = poutres(((-3.6, h + 0.1, 0), (l, h + 0.1, 0)), ((-3.6, h + 0.1, 0), (0, h + 2.6, 0)), ((0, h + 2.6, 0), (l, h + 0.1, 0)), ((0, h, 0), (0, h + 2.6, 0)), r=0.13)
    cr = unir(poutres(((l - 0.6, h, 0), (l - 0.6, h - 6.4, 0)), r=0.04), boite((l - 0.6, h - 7.0, 0), (0.75, 0.6, 0.75), 0.05))
    cp = boite((-3.2, h - 0.8, 0), (0.9, 0.8, 0.7), 0.08)
    lo, hi = (-4.6, -0.6, -1.4), (l + 0.6, h + 3, 1.4)
    c = maille(unir(boite((0, h / 2, 0), (0.95, h / 2, 0.95), 0.05), boite((l * 0.45, h + 0.1, 0), (l * 0.6, 0.15, 0.2), 0.05)), lo, hi, 0.28, 500)
    return [P_("bois", BOIS, m, lo, hi, 0.085, 3600), P_("bois", "8a5a38", br, lo, hi, 0.09, 700), P_("bois", "c79a66", unir(cr, cp), lo, hi, 0.09, 700)], [c]


def appui(couche=3, r=1.35, graine=0):
    """Un appui du ravin. Le dessus est en y = 0. Blanc : une goutte géante, figée. Peinture : un bout de toit. Esquisse : une planche et ses étais."""
    e = r * 1.6
    if couche == 3:
        f = fondre(0.5, tour([(-4.2, 0.12), (-2.6, 0.42), (-1.3, r * 0.62), (-0.5, r), (-0.1, r), (0, r - 0.12)]), boudin((r * 0.6, -0.4, 0.3), (r * 0.6, -2.4, 0.3), 0.26, 0.10), boudin((-r * 0.5, -0.4, -0.5), (-r * 0.5, -1.9, -0.5), 0.24, 0.09))
        g = lambda p: smax(f(p), p[:, 1], 0.08)
        A = solide("uni", CREME, g, (-e, -4.5, -e), (e, 0.2, e), 0.11, 1300, 0.2)
        return [A[0]], [A[1]]
    if couche == 2:
        T = Toit("croupe", r * 0.86, r * 0.86, -0.75, 0.62, 0.35, 0.55)
        t = lambda p: smax(T.champ(0.5)(p), p[:, 1], 0.08)
        v, n, tr = maille(t, (-e, -2.2, -e), (e, 0.3, e), 0.08, 1000)
        m = tour([(-3.4, 0.2), (-2.4, r * 0.55), (-0.8, r * 0.82)])
        return [Piece("tuile", TUILE, v, n, tr, T.uv(v)), P_("crepi", CREPI, lambda p: m(p) + 0.08 * np.sin(p[:, 1] * 5 + p[:, 0] * 3), (-e, -3.7, -e), (e, -0.6, e), 0.10, 700)], [maille(t, (-e, -2.2, -e), (e, 0.3, e), 0.16, 400), maille(m, (-e, -3.7, -e), (e, -0.6, e), 0.24, 200)]
    A = solide("bois", "c79a66", boite((0, -0.09, 0), (r, 0.09, r), 0.04), (-e, -0.4, -e), (e, 0.2, e), 0.08, 300, 0.16)
    q = r * 0.8
    b = poutres(*[((s * q, -0.1, t * q), (s * q * 0.2, -3.6, t * q * 0.2)) for s in (-1, 1) for t in (-1, 1)], *[((s * q * 0.75, -1.2, -q * 0.75), (s * q * 0.75, -1.2, q * 0.75)) for s in (-1, 1)], r=0.07)
    return [A[0], P_("bois", BOIS, b, (-e, -3.9, -e), (e, 0, e), 0.075, 700)], [A[1]]


def pont_du_ravin(l=22.6, larg=1.7, dy=3.4):
    """Il ne se pose qu'une fois le ravin passé. De z = +l/2 (y = 0) à -l/2 (y = dy)."""
    y = lambda z: dy * np.clip(0.5 - z / l, 0, 1) + 1.0 * np.cos(np.clip(z / l, -0.5, 0.5) * math.pi)
    pl = lambda p: smax(np.maximum(np.abs(p[:, 0]) - larg, np.abs(p[:, 2]) - l / 2 - 0.3), np.abs(p[:, 1] - y(p[:, 2]) + 0.16) - 0.16, 0.05) + 0.03 * (np.abs((p[:, 2] / 0.5) % 1 - 0.5) > 0.44)
    zs = np.linspace(-l / 2, l / 2, 13)
    ra = unir(*[chemin([(s * larg, float(y(z)) + 1.0, z) for z in zs], [0.09] * 13) for s in (-1, 1)], *[boudin((s * larg, float(y(z)) - 0.3, z), (s * larg, float(y(z)) + 1.05, z), 0.09) for z in zs for s in (-1, 1)])
    lo, hi = (-larg - 0.4, -0.8, -l / 2 - 0.6), (larg + 0.4, dy + 2.6, l / 2 + 0.6)
    bord = unir(*[chemin([(s * larg, float(y(z)) + 0.55, z) for z in zs], [0.3] * 13) for s in (-1, 1)])
    return [P_("bois", "b98552", pl, lo, hi, 0.10, 3400), P_("bois", "7a5236", ra, lo, hi, 0.09, 3000)], [maille(pl, lo, hi, 0.18, 700), maille(bord, lo, hi, 0.25, 600)]


# --- la tour penchée. Elle penche vers +x ; tout ce qui s'y accroche suit son axe
H_TOUR = 16.6
def axe(y):
    return 0.052 * y + 0.0022 * y * y
R_TOUR = lambda y: 3.7 - 0.045 * y


def tour_penchee(h=H_TOUR):
    def droit(p):
        q = p.copy()
        q[:, 0] = p[:, 0] - axe(np.clip(p[:, 1], -1, h + 9))
        return q
    F = lambda g: (lambda p: g(droit(p)))
    c = float(axe(h))
    lo, hi = (-5.0, -1.2, -5.2), (c + 5.6, h + 0.6, 5.2)
    fut = F(lambda q: smax((np.hypot(q[:, 0], q[:, 2]) - R_TOUR(q[:, 1]) - 0.4 * lisse(0.8, 0.0, q[:, 1])) * 0.95, np.maximum(q[:, 1] - h + 0.2, -1.0 - q[:, 1]), 0.10))
    A = solide("pierre", CLAIR, fut, lo, hi, 0.17, 2600, 0.3)
    te = F(lambda q: smax(np.hypot(q[:, 0], q[:, 2]) - 4.35, np.maximum(q[:, 1] - h, h - 0.7 - q[:, 1] + 0.35 * np.clip(np.hypot(q[:, 0], q[:, 2]) - 3.0, 0, 2)), 0.08))
    T = solide("pierre", PIERRE, te, (c - 5, h - 1.0, -5), (c + 5, h + 0.3, 5), 0.13, 1200, 0.22)
    co = F(unir(*[boudin((3.7 * math.sin(a), h - 0.1, 3.7 * math.cos(a)), (3.7 * math.sin(a), h + 4.0, 3.7 * math.cos(a)), 0.21) for a in np.arange(8) * math.pi / 4 + math.pi / 8]))
    C = solide("bois", "8a5a38", co, (c - 5, h - 0.3, -5), (c + 6, h + 4.3, 5), 0.11, 1300, 0.2)
    ga = F(unir(*[boite((3.75 * math.sin(a), h + 0.45, 3.75 * math.cos(a)), (1.35, 0.45, 0.12), 0.06, rot(0, math.degrees(a), 0)) for a in np.arange(8) * math.pi / 4 if abs(a - math.pi / 2) > 0.1]))
    G = solide("pierre", CLAIR, ga, (c - 5, h - 0.2, -5), (c + 5.4, h + 1.2, 5), 0.13, 1100, 0.22)
    co_ = Toit("cone", 4.0, 4.0, 0.0, 5.6, 0.7, 1.35)
    champ = co_.champ()
    base = V(float(axe(h + 4)), h + 3.7, 0)
    v, n, t = maille(champ, (-5.4, -0.9, -5.4), (5.4, 6.4, 5.4), 0.15, 1900)
    vc, nc, tc = maille(champ, (-5.4, -0.9, -5.4), (5.4, 6.4, 5.4), 0.34, 420)
    P = [A[0], T[0], C[0], G[0], Piece("tuile", TUILE, v + base, n, t, co_.uv(v))]
    P.append(P_("uni", "e6b23c", unir(boudin((0, 5.2, 0), (0, 7.0, 0), 0.06), boule((0, 5.9, 0), 0.2), boule((0, 7.0, 0), 0.12)), (-0.4, 5, -0.4), (0.4, 7.3, 0.4), 0.05, 260).place(base))
    # les anneaux de pierre, la porte peinte sur le mur, les petites fenêtres
    an = F(lambda q: np.maximum(np.min([np.abs(q[:, 1] - y) for y in (0.9, 5.6, 8.3)], 0) - 0.14, np.abs(np.hypot(q[:, 0], q[:, 2]) - R_TOUR(q[:, 1])) - 0.12))
    P.append(P_("pierre", PIERRE, an, lo, hi, 0.10, 2600))
    P += [k.place(V(0, 0.05, float(R_TOUR(0)) + 0.22)) for k in B.porte(bois="8a5a38", cadre="b79a72")]
    return P, [A[1], T[1], C[1], G[1], (vc + base, nc, tc)]


def cadran(r=1.75):
    """Le cadran de l'horloge, sans ses aiguilles ; il regarde vers +z."""
    M = rot(90, 0, 0)
    P = [P_("bois", "8a5a38", lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1]) - r) - 0.17, np.abs(p[:, 2]) - 0.20), (-r - 0.4, -r - 0.4, -0.4), (r + 0.4, r + 0.4, 0.4), 0.07, 1100),
         P_("uni", "fbf1da", lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1]) - r, np.abs(p[:, 2]) - 0.08), (-r - 0.2, -r - 0.2, -0.3), (r + 0.2, r + 0.2, 0.3), 0.08, 300)]
    tr = unir(*[boite((0.80 * r * math.sin(a), 0.80 * r * math.cos(a), 0.10), (0.05 if k % 3 else 0.085, 0.13 if k % 3 else 0.22, 0.03), 0.02, rot(0, 0, -math.degrees(a))) for k, a in enumerate(np.arange(12) * math.pi / 6)])
    P.append(P_("uni", "5a3a2a", tr, (-r, -r, 0), (r, r, 0.25), 0.035, 1100))
    return P, []


MARCHES_TOUR = [(98, 1.7, 2), (142, 3.4, 2), (186, 5.1, 1), (230, 6.8, 1), (274, 8.5, 3), (318, 10.2, 3), (2, 11.9, 2), (46, 13.5, 1), (90, 15.0, 3)]      # angle, hauteur, couche


def marche_tour(couche=2, ang=0, bras=1.9):
    P, S = appui(couche, 1.12)
    x, z = -math.sin(math.radians(ang)), -math.cos(math.radians(ang))
    P.append(P_("bois", "8a5a38", boudin((0, -0.35, 0), (x * bras, -1.3, z * bras), 0.13), (-3.2, -1.7, -3.2), (3.2, 0, 3.2), 0.09, 200))
    return P, S


def lit_escalier(l=5.0, h=5.0):
    """Des marches de pierre pour remonter du fond du canal (dans toutes les couches). De x = 0 (en bas) à x = l (en haut)."""
    n = 10
    f = unir(*[boite((l * (k + 0.5) / n + 0.25 * (n - k) / n, h * (k + 1) / n / 2 - 0.3, 0), (l * (1 - k / n) / 2 + 0.05 if False else l / n / 2 + 0.06, h * (k + 1) / n / 2 + 0.3, 1.2), 0.03) for k in range(n)])
    A = solide("pierre", PIERRE, f, (-0.4, -0.8, -1.5), (l + 0.6, h + 0.3, 1.5), 0.11, 1200, 0.16)
    return [A[0]], [A[1]]


def etai(h=3.0):
    return [P_("bois", BOIS, poutres(((0, 0, 0), (0, h, 0)), r=0.12), (-0.3, -0.2, -0.3), (0.3, h + 0.2, 0.3), 0.08, 120)], []


def tas(genre="planches", graine=0):
    g = np.random.default_rng(graine)
    if genre == "planches":
        f = unir(*[boite((g.uniform(-0.1, 0.1), 0.10 + 0.17 * k, g.uniform(-0.1, 0.1)), (1.9, 0.07, 0.62), 0.03, rot(0, g.uniform(-5, 5), 0)) for k in range(6)])
        A = solide("bois", "c79a66", f, (-2.4, -0.2, -1.2), (2.4, 1.3, 1.2), 0.08, 1000, 0.2)
    else:
        f = unir(*[boite((x + 0.5 * (y % 2) - 1.0, 0.24 + 0.46 * y, z), (0.46, 0.22, 0.30), 0.05) for y in range(3) for x in np.arange(0, 3 - y) for z in (-0.33, 0.33)])
        A = solide("pierre", CLAIR, f, (-2, -0.2, -1), (2, 1.7, 1), 0.08, 1100, 0.2)
    return [A[0]], [A[1]]


# ------------------------------------------------------------------------------------------------ la ville
M_ = lambda **k: dict(mur=CREPI, tuile=TUILE, volet="8a5a38", fleur="d98a4a") | k
MODELES = [
    dict(a=2.9, b=2.5, h=3.1, ht=3.0, graine=21),
    dict(a=2.9, b=2.5, h=5.7, ht=3.0, etages=2, colombage=True, graine=22),
    dict(a=2.4, b=2.4, h=5.8, ht=4.2, toit="cone", etages=2, chem=None, graine=23),
    dict(a=3.0, b=2.5, h=3.2, ht=3.3, toit="croupe", graine=24),
    dict(a=3.0, b=2.5, h=5.7, ht=3.0, etages=2, boutique="b8503a", graine=25),
    dict(a=2.4, b=2.4, h=3.3, ht=4.4, toit="cone", chem=None, graine=26),
]
DITS = ("La porte est peinte sur le mur. Un joli travail. La poignée est même un peu usée, aux bons endroits.", "« Fermé pour cause de peinture fraîche. » La peinture a trois cents ans.", "On frappe. Ça fait un bruit de toile.",
        "Un écriteau : « Ne pas gratter. » Quelqu'un a gratté le « Ne pas ».", "Fermé. Mais dans l'esquisse, personne n'avait encore pensé à la porte. Ni au mur.")
MURS = ("ecd3a4", "e2bd8c", "f0dfba", "d9ae86", "e8c69a", "eed8b4")
TUILES = ("a8573a", "8a4a34", "b8683f", "9a5a3c")
MAISONS = [                                                # x, z, vers où elle regarde, le modèle
    (-9.0, 50.5, 0, 48, 0), (9.0, 48.5, 0, 47, 1), (3.0, 37.6, -4.5, 44.5, 4), (-27.0, 43.6, -22, 36.5, 1), (-12.6, 31.2, -20, 36.0, 3), (-36.0, 34.5, -29, 30, 2),
    (-36.0, 11.4, -28.5, 14.0, 0), (-26.5, 4.0, -20.5, 10, 0), (-12.0, 18.8, -15.5, 11, 1), (-3.0, 17.6, 2, 8, 2), (9.0, 18.2, 5, 5, 4), (19.4, 9.4, 8, 4, 1), (27.6, 0.4, 20, -6, 3),
    (33.0, -27.4, 25, -22, 2), (-20.5, -29.5, -9, -24.5, 0), (-11.0, -82.0, 0, -84, 1), (11.0, -83.0, 0, -84, 0), (-11.2, -93.0, 0, -90, 5), (10.6, -93.6, 0, -90, 3),
]
PORCHE = (-14.5, 38.75)


def plan(f):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    n = 460
    ax = np.linspace(-D, D, n)
    X, Z = np.meshgrid(ax, ax)
    W = pays()
    Y = W.haut(X, Z)
    fig, a = plt.subplots(figsize=(13, 13))
    a.imshow(np.where(Y < VIDE + 3, np.nan, Y), extent=(-D, D, D, -D), cmap="terrain", vmin=-6, vmax=24)
    a.contour(X, Z, np.where(Y < VIDE + 3, np.nan, Y), levels=np.arange(-6, 24, 1), colors="k", linewidths=0.3)
    p, t, _ = masques(X, Z)
    a.contour(X, Z, p, levels=[0], colors="w", linewidths=0.8)
    for (x, z, vx, vz, m) in MAISONS:
        k = MODELES[m]
        an = math.atan2(vx - x, vz - z)
        c = [(s * (k["a"] + 0.5), t * (k["b"] + 0.5)) for (s, t) in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
        a.plot([x + u * math.cos(an) + w * math.sin(an) for (u, w) in c], [z - u * math.sin(an) + w * math.cos(an) for (u, w) in c], "r-")
    for (x, _) in TOITS:
        a.plot([x - 3.7, x + 3.7, x + 3.7, x - 3.7, x - 3.7], [RANG - 3.1, RANG - 3.1, RANG + 3.1, RANG + 3.1, RANG - 3.1], "m-")
    for ((x, y, z), c) in APPUIS:
        a.plot(x, z, "o", c=("k", "r", "w")[c - 1], mec="k")
    a.set_xlim(-55, 55); a.set_ylim(112, -114)
    a.set_xticks(range(-50, 51, 10)); a.set_yticks(range(-110, 111, 10)); a.grid(alpha=0.25)
    fig.savefig(f, dpi=75)


def pays():
    W = Pays("sepia", D, relief, masques)
    for (x, z, *_, m) in MAISONS:
        W.socle(x, z, max(MODELES[m]["a"], MODELES[m]["b"]) + 0.3, round(float(sol_de(x, z)), 3), 1.6)
    W.socle(*TILLEUL, 9.0, 9.0, 3)
    W.socle(TOUR[0], TOUR[1], 5.6, Y_TOUR, 3)
    W.socle(38.0, -21.2, 4.4, 9.2, 1.5)
    return W


def _vers(dx, dz):
    return math.degrees(math.atan2(dx, dz)) % 360


def sepia(sol):
    W = pays()
    if sol:
        return W.peindre(3072, lambda x, z: lisse(-3, 2, terre(x, z)))
    ob, H = W.ob, W.H

    def met(f, x, z, an=0.0, y=None, rayon=0.0, /, c=None, mod="sepia", quand=None, avant=None, plus=None, **k):
        q = dict(plus or {})
        if c: q["couches"] = list(c)
        if quand: q["quand"] = quand
        if avant: q["avant"] = avant
        W.plan.append((mod, f, k, x, z, an, y, q))
        if rayon:
            W.sans.append((x, z, rayon))

    # ---- la porte basse
    zr = FOSSE[0] - 2.4
    met("mur_perce", 0, zr, 0, 0.0, l=31.0, h=7.0, fond=4.0, c=(1, 3))
    met("mur_perce", 0, zr, 0, 0.0, l=31.0, h=7.0, fond=4.0, trou=(3.6, 4.6), c=(2,))
    for s in (-1, 1):
        met("tourelle", 5.0 * s, zr, 0, 0.0)
        W.sans.append((5.0 * s, zr, 3.0))
    met("seuil", 0, FOSSE[0] - 0.2, 0, 0.03, l=8.0, prof=1.2)
    met("planche", 0, (FOSSE[0] + FOSSE[1]) / 2 + 0.2, 0, 0.12, c=(1,), l=14.0)
    met("pont_leve", 0, zr, 0, 0.0, c=(2,), l=6.5)
    W.sans += [(x, 64.6, 7.0) for x in (-10, 0, 10)]
    # ---- les maisons : dessinées, puis bâties
    PORTES = []
    for i, (x, z, vx, vz, m) in enumerate(MAISONS):
        k = dict(MODELES[m])
        a = _vers(vx - x, vz - z)
        y = H(x, z)
        k |= dict(mur=MURS[i % 6], tuile=TUILES[i % 4], volet=("8a5a38", "7a6a4a", "9a5a3c")[i % 3], fleur=("d98a4a", "e8c06a")[i % 2])
        met("maison", x, z, a, y, 4.6, c=(2, 3), mod="bati", **k)
        p, ap, _ = B.seuil(x, y, z, a, **{q: v for q, v in k.items() if q not in ("mur", "tuile", "volet", "fleur", "colombage")})
        PORTES.append(dict(x=p[0], z=p[2], y=p[1], angle=ap, couches=[2, 3], texte=DITS[i % 5]))
        grimpe = (x, z) == (9.0, 18.2)                     # (celle où l'on trouve un portrait)
        met("charpente", x, z, a, y, c=(1,), a=k["a"], b=k["b"], h=k["h"], ht=min(3.0, k["ht"]), etages=k.get("etages", 1), monte=grimpe)
    # ---- le porche : bouché par la peinture, ou par sa porte ; dans l'esquisse, on passe
    px, pz = PORCHE
    ap = _vers(-0.925, -0.379)
    yp = H(px, pz)
    met("mur_perce", px, pz, ap, yp, l=25.0, h=6.4, trou=(3.4, 4.4), creneaux=False, fond=4.0, ep=0.9)
    met("bouchon", px, pz, ap, yp, c=(3,), ep=0.95)
    met("porte_close", px, pz, ap, yp, c=(2,))
    W.sans.append((px, pz, 5.0))
    dx, dz = math.sin(math.radians(ap)), math.cos(math.radians(ap))
    ex, ez = px - 2.0 * dx + 3.6 * dz, pz - 2.0 * dz - 3.6 * dx          # l'échafaudage, contre le mur, du côté d'où l'on vient
    met("echafaud", ex, ez, ap, H(ex, ez), 2.5, c=(1,), niveaux=((0.0, 1.7), (2.6, 3.3), (5.2, 4.9), (7.8, 6.3)))
    # ---- la tranchée de la rue des Fours : seule la peinture qui a coulé la traverse
    z0, z1 = TRANCHEE[1] + 0.8, TRANCHEE[0] - 0.8
    y0, y1 = H(-28, z0), H(-28, z1)
    met("coulee", -28, (z0 + z1) / 2, 0, y0 + 0.12, c=(3,), l=z0 - z1, larg=2.3, dy=round(y1 - y0, 2), creux=0.5, graine=1)
    W.sans += [(-28, 23, 7.5), (-36, 23, 6)]
    # ---- le tilleul
    xt, zt = TILLEUL
    yt = H(xt, zt)
    pl = monte(*TRONC, 7, 1.6, 1.68, 1.15, 1.7, 200)
    met("grand_arbre", xt, zt, 0, yt, 3.0, c=(3,), mod="pays", quand="tilleul", h=TRONC[0], r=TRONC[1], plateaux=pl, couronne=6.0, champignon=CREME, feuille="8fae4a")
    met("grand_arbre", xt, zt, 0, yt, 3.0, c=(2,), mod="pays", quand="tilleul", h=TRONC[0], r=TRONC[1], evite=pl, couronne=6.0, feuille="8fae4a")
    W.chemins["tilleul"] = points_plateaux(*TRONC, pl, xt, yt, zt)
    ob("pousse", xt, zt, id=0, couches=[1])
    for q in PORTES:
        ob("porte", q.pop("x"), q.pop("z"), nu=True, **q)
    # ---- le canal
    x0, x1, zc0, zc1 = CANAL
    n = 7
    L = (x1 - x0) / n
    for i in range(n):
        met("nappe", x0 + (i + 0.5) * L, (zc0 + zc1) / 2, 0, 8.86, c=(3,), l=round(L + 0.1, 2), larg=zc1 - zc0 + 0.3, y0=Y_LIT - 9.2, graine=i)
    xl = (LAVOIR[0] + LAVOIR[1]) / 2
    met("lavoir", xl, -12.0, 0, 0.0)
    met("pas_creuse", xl, -12.0, 0, 0.0, c=(1,))
    met("enceinte", (COUR[0] + COUR[1]) / 2, -12.0, 0, 9.1)
    for (x, z) in ((28.0, zc0 + 1.15), (5.0, zc1 - 1.15), (-28.6, zc1 - 1.15)):
        met("lit_escalier", x, z, 0, Y_LIT, l=5.0, h=4.8)
    met("echafaud", -31.2, zc1 + 2.0, 0, 9.1, c=(1,), niveaux=((0.0, 1.95), (2.6, 3.9), (5.2, 5.85), (7.8, 7.8), (10.4, 9.75), (7.8, 11.7)))
    W.sans += [(x, -12, 6.0) for x in range(-30, 49, 6)] + [(-30, -5.6, 3), (-26, -18, 2)]
    met("pont", 24.0, -12.0, 90, 9.1, mod="pays", l=10.0, larg=1.6)
    # ---- le moulin
    cx, cy, cz = ROUE
    w = 0.34
    met("roue", cx, cz, 0, cy, c=(2,), plus=dict(mobile=dict(type="tour", axe="z", vit=w)))
    met("roue", cx, cz, 0, cy, c=(1, 3))
    for k in range(N_AUBES):
        a = 90 + 360 * k / N_AUBES
        x, y = cx + R_ROUE * math.cos(math.radians(a)), cy + R_ROUE * math.sin(math.radians(a))
        met("aube", x, cz, 0, y, c=(2,), plus=dict(mobile=dict(type="cercle", axe=[cx, cy], r=R_ROUE, vit=w, angle=a)))
        met("aube", x, cz, 0, y, c=(1, 3))
    met("jetee", 45.3, cz - 0.5, 0, 9.15)
    met("moulin", 38.0, -21.2, 0, 9.2, 5.0, c=(2, 3))
    met("moulin_trace", 38.0, -21.2, 0, 9.2, c=(1,))
    # ---- les toits du nord : R1 se grimpe dans l'esquisse ; R3 n'existe que dans la peinture ; de R4, le blanc coule par-dessus le mur
    m2 = dict(a=3.0, b=2.5, h=5.7, ht=3.0, etages=2, chem=None, lucarne=False)
    for i, (x, y) in enumerate(TOITS):
        met("maison", x, RANG, 0, y, 4.4, c=(2,) if i == 2 else (2, 3), mod="bati", **m2, mur=MURS[(i + 2) % 6], tuile=TUILES[i], volet="8a5a38", fleur="d98a4a", colombage=i % 2 == 0, graine=31 + i, boutique="b8503a" if i == 1 else None)
        met("charpente", x, RANG, 0, y, c=(1,), a=3.0, b=2.5, h=5.7, ht=3.0, etages=2, monte=i == 0, pont=i == 3)
    met("bouchon", TOITS[2][0], RANG, 0, 10, c=(3,), l=6.4, h=3.4, ep=2.2, graine=2)      # (R3, effondrée sous la peinture)
    xr = TOITS[3][0]
    met("mur_perce", 3.0, Z_MUR, 0, 17.0, l=42.0, h=7.0, fond=8.6, ep=0.9, creneaux=False)
    met("coulee", xr, Z_MUR + 4.3, 0, 18.75, c=(3,), l=7.0, larg=1.7, dy=5.65, creux=0.15, graine=3)
    met("coulee", xr, Z_MUR, 0, 24.36, c=(3,), l=1.0, larg=1.9, dy=0.0, creux=0.0, graine=5)
    met("coulee", xr, Z_MUR - 5.0, 180, 17.15, c=(3,), l=8.6, larg=1.9, dy=7.2, creux=0.3, graine=4)
    # ---- le chantier
    met("grue", 12.0, -45.5, 200, 17.0, 2.4)
    for (f, x, z, a, g) in (("planches", 17.5, -43.0, 20, 1), ("planches", 5.0, -42.0, -12, 2), ("pierres", 18.6, -48.4, 60, 3), ("pierres", -2.2, -42.4, 5, 4), ("planches", -14.0, -47.4, 78, 5)):
        met("tas", x, z, a, None, 2.2, genre=f, graine=g)
    # ---- le ravin
    for i, ((x, y, z), c) in enumerate(APPUIS):
        met("appui", x, z, 30 * i, y, c=(c,), couche=c, graine=i)
    W.chemins["ravin"] = [[0, 17, -50.6]] + [list(p) for (p, _) in APPUIS] + [[-1.0, 20.5, -76.0]]
    W.chemins["ravin_couches"] = [[c, 0, 0] for (_, c) in APPUIS]
    met("pont_du_ravin", -9.0, (RAVIN[0] + RAVIN[1]) / 2, 0, 17.0, c=(2,), quand="eclat:sepia:4", l=23.2, dy=3.5)
    # ---- la place haute, la tour, l'horloge
    tx, tz = TOUR
    met("tour_penchee", tx, tz, 0, Y_TOUR, 6.0)
    yh = 6.95
    xh, zh = tx + float(axe(yh)), tz + float(R_TOUR(yh)) + 0.12
    met("cadran", xh, zh, 0, Y_TOUR + yh)
    ob("horloge", xh, zh + 0.16, y=Y_TOUR + yh, r=1.4)
    pts = []
    for (a, y, c) in MARCHES_TOUR:
        r = float(R_TOUR(y)) + (1.35 if y < 11 else 2.45)
        x, z = tx + float(axe(y)) + r * math.sin(math.radians(a)), tz + r * math.cos(math.radians(a))
        met("marche_tour", x, z, 0, Y_TOUR + y, c=(c,), quand="horloge", couche=c, ang=a, bras=round(r - float(R_TOUR(y)) + 0.2, 2))
        pts.append([round(x, 3), round(Y_TOUR + y, 3), round(z, 3)])
    yc = Y_TOUR + H_TOUR
    W.chemins["tour"] = pts + [[round(tx + float(axe(H_TOUR)) + 2.6, 3), yc, tz]]
    W.chemins["tour_couches"] = [[c, 0, 0] for (_, _, c) in MARCHES_TOUR]
    ob("manivelle", -4.4, -90.6, id=1, couches=[1], angle=20)
    ob("manivelle", 4.4, -90.6, id=2, couches=[2], angle=-20)
    ob("chambre", tx + float(axe(H_TOUR)), tz, y=yc)
    ob("sortie", 0.0, 101.5, vers="galerie")
    # ---- les gens (dans la peinture), et leur forme sous le blanc
    for (q, x, z, vx, vz) in (("muscade", -21.6, 9.0, -20, 14), ("noisette", 11.6, 7.4, 6, 10), ("cannelle", -8.8, -6.4, -4, 0), ("bistre", -5.6, -86.2, 0, -80)):
        ob("pantin", x, z, qui=q, couches=[2], angle=round(_vers(vx - x, vz - z), 1))
        ob("bosse", x, z, couches=[3])
        W.sans.append((x, z, 1.5))
    xg = 9.0; zg = 18.2
    ob("portrait", ex + 7.8 * dz, ez - 7.8 * dx, y=H(ex, ez) + 6.3 + 1.0, id=0, qui="muscade", couches=[1])
    ob("portrait", 20.0, -12.0, y=Y_LIT + 1.0, id=1, qui="cannelle", couches=[1])
    ob("portrait", xg, zg, y=H(xg, zg) + 8.75 + 1.0, id=2, qui="noisette", couches=[1])
    ob("portrait", 17.0, -49.4, 1.0, id=3, qui="bistre", couches=[1])
    # ---- ce qui meuble la ville (au bord de la rue, jamais au milieu)
    for (x, z) in ((3.4, 88), (-3.4, 78), (4.2, 52.4), (-5.0, 39.4), (-16.4, 42.6), (-31.8, 27.6 + 4), (-25.8, 12.4), (-9.0, 10.4), (-5.0, -5.6), (12.6, -5.6), (31, -6.0), (16.2, -18.2), (-1.0, -18.2), (3.6, -76), (-7.4, -78.6), (4.0, -89.6)):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        W.sans.append((x, z, 0.8))
    for (x, z, a) in ((-1.6, -5.4, 180), (18.4, -5.4, 180), (7.6, -18.4, 0), (-5.4, 9.2, 190), (6.8, -86, 270)):
        met("banc", x, z, a, None, 1.2, mod="bourg")
    met("etal", 11.4, -1.8, 300, None, 1.8, c=(2,), mod="bourg", c1="b8503a", fruits=("d98a4a", "c25a3a", "e8c06a"))
    met("etal", -1.8, 10.0, 160, None, 1.8, c=(2,), mod="bourg", c1="7a8a4a", fruits=("e8c06a", "d98a4a", "a8573a"), graine=1)
    for (x, z) in ((-6.0, 47.6), (6.4, 43.2), (-22.6, 28.6), (-31.6, 15.4), (15.4, 6.6), (-15.6, -23.4), (28.4, -22.6), (8.2, -79)):
        met("tonneau", x, z, 0, None, 0.9, c=(2, 3), mod="bourg")
    for (x, z, a, g) in ((-6.4, 45.4, 30, 7), (0.6, -21.0, 85, 8), (-17.6, 13.4, 60, 9)):
        met("tas", x, z, a, None, 1.6, c=(1,), graine=g)
    # ---- les éclats
    ob("eclat", 0, 50.6, 1.35, id=0, nom="La porte basse")
    q = W.chemins["tilleul"][-1]
    ob("eclat", q[0], q[2], y=round(q[1] + 1.35, 3), id=1, nom="Le tilleul de la place", couches=[3], quand="tilleul")
    ob("eclat", -26.0, -18.0, 1.35, id=2, nom="La cour sans porte")
    ob("eclat", 38.0, -21.4, y=9.2 + 9.0 + 1.35, id=3, nom="Le grenier du moulin", couches=[1])
    ob("eclat", 0.0, -78.0, 1.35, id=4, nom="Le ravin")
    ob("eclat", 5.0, -5.4, 1.35, id=5, nom="Les quatre portraits", condition="portraits")
    ob("eclat", -3.0, 95.0, 1.35, id=6, nom="Les perles", condition="perles")
    # ---- les perles : quatre par couche
    for (x, z, y, c) in ((-10.6, 64.0, None, None), (px, pz, yp + 6.4 + 0.9, None), (-39.0, 24.4, None, None), (12.0, RANG, 10 + 9.6, [3]), (2.0, RANG, 10 + 9.6, [2]), (44.6, -12.0, Y_LIT + 0.9, None), (-12.6, -12.0, 5.3, [2]),
                         (16.0, 16.4 - 9.6, None, [3]), (3.0, Z_MUR, 24.9, None), (12.0 + 8.6 * math.cos(math.radians(200)), -45.5 - 8.6 * math.sin(math.radians(200)), 17 + 15.1 + 1.0, [1]), (0, -108.4, None, None), (7.0, -82.6, None, [3])):
        ob("perle", x, z, 0.9 if y is None else 0.0, y, **(dict(couches=c) if c else {}))
    # ---- ceux qui rôdent : chacun dans sa couche
    for (g, c, L) in (("tache", 2, ((-3.0, 44.0), (-24.0, 34.0), (0.0, -20.4), (16.0, -20.0), (2.0, -47.0))), ("gomme", 3, ((-6.0, 43.0), (-20.0, 11.0), (13.0, -12.0), (-6.0, -47.5))),
                      ("taillecrayon", 1, ((2.0, 45.0), (-26.0, 33.0), (10.0, -8.0), (22.0, -46.0))), ("buvard", 3, ((1.6, 81.0), (-8.0, 38.6), (12.0, -3.6), (8.0, -47.0))), ("buvard", 2, ((-28.0, 30.0), (3.2, -23.6)))):
        for k, (x, z) in enumerate(L):
            ob(g, x, z, 0.2 if g != "gomme" else 1.0, couches=[c], **(dict(encre=("jaune", "violet", "orange", "bleu", "rouge")[k]) if g == "tache" else {}))
    for (x, z) in ((-1.0, 38.4), (-13.0, 9.6)):
        ob("adhesif", x, z, 0.2, couches=[2])         # le rouleau adhésif : toujours à côté d'une lanterne dont on peut faire le tour
    ob("tampon", 0, -85.0, 0.05)                      # le Grand Buvard, au milieu de la place haute
    # ---- les gouttes
    for (p, nb) in (([(0, 94), (0, 74)], 5), ([(0, 47), (-8, 41.6)], 3), ([(-20, 36.6), (-27, 30.5)], 3), ([(-28, 15), (-19, 11), (-9, 7)], 6), ([(-10, -6.4), (18, -6.4)], 6), ([(20, -21.6), (-6, -22.0)], 7), ([(-6, -47), (14, -48.6)], 5)):
        W.file(p, nb)
    W.rond(xt, zt, 6.4, 8)
    W.rond(-26.0, -12.0, 2.6, 5, y=5.4, couches=[2])
    W.rond(0, -85.0, 6.6, 8)                          # (autour du Grand Buvard)
    for z in (68.6, 65.4, 62.2):
        ob("goutte", 0, z, y=0.7, couches=[1])
    for q in W.chemins["tilleul"][:-1:2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.8, couches=[3], quand="tilleul")
    for x in (34, 14, 8, -2, -7.5):
        ob("goutte", x, -12.0, y=5.6, couches=[2])
    # ---- ce que chaque éclat remet en marche : voir scripts/reveils.gd
    for (x, z, r) in ((TOUR[0], TOUR[1], 7.0), (0, 48, 4.0), (-28, 30, 3.0)):
        W.sans.append((x, z, r))
    W.batir()
    W.terrain(1.0, vide=VIDE)
    W.bois(26, 4, 104, 11, libre=0.6, raide=0.45)
    vues = dict(arrivee=[[7.5, 5.0, 104.0], [0, 6.0, 40.0]], porte=[[8.0, 5.0, 78.0], [0, 3.0, 57.0]], canal=[[30, 22, 8], [8, 9, -14]], tour=[[9.0, 25.0, -76.0], [0.6, 32.0, -98.0]], horloge=[[4.0, 28.5, -84.0], [0.6, 29.0, -95.0]],
                chambre=[[tx + float(axe(H_TOUR)) + 3.0, yc + 2.4, tz + 3.4], [tx + float(axe(H_TOUR)) - 1.0, yc + 1.2, tz - 1.0]], haut=[[26, 46, 30], [0, 12, -30]])
    W.ecrire(dict(titre="Sépia", arrivee=[0, 0.4, 97.0], fond=-24, rayon=300, rayon_eclat=26, musique="sepia", ambiance="sepia", couches=3, sans_vent=1, roche="d9b98a", retour="galerie", carte=[-60, -116, 60, 114],
                  eaux=[[x0, zc0, x1, zc1, Y_EAU]], vues=vues, brume=-9.0),
             (lambda x, z: (terre(x, z) < -1.0), 100, 9000))


if __name__ == "__main__":
    if "--plan" in sys.argv:
        plan(sys.argv[sys.argv.index("--plan") + 1])
        sys.exit()
    sepia("--sol" in sys.argv)
