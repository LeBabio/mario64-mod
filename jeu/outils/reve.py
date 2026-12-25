#!/usr/bin/env python3
"""
Le Rêve (chapitre 4, le violet) : ce que Garance voit quand elle ferme les yeux. La nuit, des nuages qui portent, des objets géants, une
pesanteur légère. On se réveille sur un lit immense ; au loin, tout droit, derrière la lune, une grande toile blanche.

    python3 outils/reve.py
"""
import math

import numpy as np

from bati import Piece, maille, ry, smax
from bourg import P_, lisse
from coulisses import nappe, pave
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

LAINE = ("f1ebfb", "f9dfeb", "dfe7fc", "e9dcf8")        # les nuages : blanc, rose, bleu, lilas
JAUNE, ROSE, BLEU, LILAS, CREME = "f7d774", "f2a0bd", "7fb2ee", "b69ae6", "fff4dc"
LIT = (0.0, 47.0)
MATELAS = 4.75


# ------------------------------------------------------------------------------------------------ les nuages
def nuage(r=4.0, graine=0, c=None, k=0.62):
    """Un nuage qui porte : tout en boules, plat dessus (y = 0)."""
    g = np.random.default_rng(graine)
    n = int(6 + r * 0.9)
    b = [oeuf((0, -r * 0.10, 0), (r * 0.86, r * 0.40, r * 0.86))]
    for i in range(n):
        a = 2 * math.pi * (i + g.uniform(-0.2, 0.2)) / n
        q = min(r * g.uniform(0.27, 0.37), 3.4)
        d = r - q * 0.92
        b.append(oeuf((d * math.sin(a), -q * g.uniform(0.35, 0.60), d * math.cos(a)), (q * 1.12, q * 0.95, q * 1.12)))
    for i in range(4):
        a, d = g.uniform(0, 6.28), r * g.uniform(0.1, 0.45)
        b.append(oeuf((d * math.sin(a), -r * 0.30, d * math.cos(a)), (r * 0.40, r * k * g.uniform(0.6, 0.9), r * 0.40)))
    f0 = fondre(min(0.5, r * 0.10), *b)
    f = lambda p: smax(f0(p), p[:, 1], min(0.22, r * 0.06))
    e = r * 1.16 + 0.3
    pas = max(0.16, r * 0.052)
    A = solide("uni", c or LAINE[graine % 4], f, (-e, -r * 1.05 - 0.5, -e), (e, 0.25, e), pas, int(900 + r * 160), pas * 1.5)
    return [A[0]], [A[1]]


def houle(graine=0, l=26.0):
    """Des bancs de nuages, loin et bas : on ne marche pas dessus."""
    g = np.random.default_rng(graine)
    b = [oeuf((g.uniform(-l, l) * 0.6, g.uniform(-2, 1.0), g.uniform(-l, l) * 0.34), (l * g.uniform(0.18, 0.34), l * g.uniform(0.07, 0.13), l * g.uniform(0.14, 0.24))) for _ in range(9)]
    return [P_("uni", ("cfc2ee", "e6c6e2", "bcc6f0")[graine % 3], fondre(1.2, *b), (-l, -l * 0.3, -l * 0.7), (l, l * 0.3, l * 0.7), 1.1, 1500)], []


# ------------------------------------------------------------------------------------------------ le lit géant
def lit(k=1.0, detail=True):
    """14 m de large, 22 de long ; la tête au sud (+z). k : la taille (un tout petit lit se cache dessous)."""
    P, S = [], []
    def met(tex, c, f, lo, hi, pas, faces, dur=True):
        a = P_(tex, c, f, lo, hi, pas, faces)
        P.append(a)
        if dur:
            S.append(maille(f, lo, hi, pas * 1.7, max(140, faces // 3)))
    mat = boite((0, 4.2, 0), (7.0, 0.55, 11.0), 0.42)
    met("crepi", "f4e9d6", lambda p: np.maximum(mat(p), np.where(p[:, 2] < 3.6, p[:, 1] - 4.58, -9.0)) if detail else mat(p), (-7.2, 3.5, -11.2), (7.2, 4.9, 11.2), 0.20, 1600)      # (sous la couverture, le matelas est un peu plus bas)
    bois = "b3744a"
    arc = lambda p, l, h: smax(np.abs(p[:, 0]) - l, np.where(np.abs(p[:, 0]) < 99, p[:, 1] - h + 0.030 * p[:, 0] ** 2, 0), 0.8)
    tete = lambda p: smax(arc(p, 7.7, 11.6), np.maximum(np.abs(p[:, 2] - 11.55) - 0.42, 0.9 - p[:, 1]), 0.25)
    pied = lambda p: smax(arc(p, 7.7, 6.9), np.maximum(np.abs(p[:, 2] + 11.55) - 0.36, 0.9 - p[:, 1]), 0.25)
    met("bois", bois, tete, (-8.2, 0.6, 10.9), (8.2, 12.0, 12.3), 0.20, 1700)
    met("bois", bois, pied, (-8.2, 0.6, -12.2), (8.2, 7.2, -10.9), 0.20, 1200)
    for s in (-1, 1):
        for (z, h) in ((11.55, 11.0), (-11.55, 6.4)):
            met("bois", "9c6240", tour([(-0.1, 0.55), (0.5, 0.80), (1.2, 0.52), (h - 1.4, 0.55), (h - 0.6, 0.85), (h, 0.60)], (s * 7.7, 0, z)), (s * 7.7 - 1.1, -0.2, z - 1.1), (s * 7.7 + 1.1, h + 0.3, z + 1.1), 0.14, 700)
            met("uni", JAUNE, boule((s * 7.7, h + 0.75, z), 0.95), (s * 7.7 - 1.1, h - 0.4, z - 1.1), (s * 7.7 + 1.1, h + 1.9, z + 1.1), 0.15, 420)
    if detail:
        # la couverture : des carrés de toutes les couleurs
        met("uni", "c8b2ee", boite((0, 4.25, -3.2), (7.25, 0.52, 7.4), 0.40), (-7.5, 3.5, -10.8), (7.5, 4.95, 4.4), 0.20, 1500)
        T = (ROSE, JAUNE, BLEU, "8fd0a6", LILAS, CREME, "f3a86f")
        for i in range(5):
            for j in range(5):
                x, z = -5.5 + 2.75 * i, -8.9 + 2.75 * j
                P.append(P_("uni", T[(i * 3 + j * 5 + i * j) % 7], boite((x, 4.70, z), (1.28, 0.105, 1.28), 0.09), (x - 1.45, 4.5, z - 1.45), (x + 1.45, 4.9, z + 1.45), 0.13, 120))
        P.append(P_("uni", CREME, boudin((-7.2, 4.62, 4.35), (7.2, 4.62, 4.35), 0.34), (-7.7, 4.2, 3.9), (7.7, 5.1, 4.8), 0.15, 500))
        # la jupe du lit : du tissu plissé jusqu'au nuage, sauf à l'est (le rideau)
        for (a0, a1, b) in (((-6.7, -10.9), (-6.7, 10.9), 0), ((6.7, 10.9), (6.7, 1.8), 0), ((6.7, -1.8), (6.7, -10.9), 0)):
            a, c = V(a0[0], 0, a0[1]), V(a1[0], 0, a1[1])
            d = (c - a) / np.linalg.norm(c - a)
            m, L = V(-d[2], 0, d[0]), np.linalg.norm(c - a)
            f = lambda u, v, a=a, c=c, m=m, L=L: tuple(a[i] + (c[i] - a[i]) * u + m[i] * 0.16 * np.sin(u * L * 4.2) * (1.15 - v) if i != 1 else 0.02 + 3.75 * v for i in range(3))
            n = int(L * 5)
            P += [nappe("uni", "9d83d6", f, n, 3), nappe("uni", "9d83d6", f, n, 3, envers=True)]
            w = pave("uni", "9d83d6", np.minimum(a, c) - V(0.15, 0, 0.0), np.maximum(a, c) + V(0.15, 3.9, 0.0))
            S.append((w.v, w.n, w.t))
    P = [q for q in P if q is not None]
    if k != 1.0:
        P = [q.place(e=k) for q in P]
        S = [(v * k, n, t) for (v, n, t) in S]
    return P, S


def oreiller(l=4.0, h=1.4, p=3.0, c=CREME, galon=ROSE):
    """Un gros oreiller, bien gonflé : le dessus (y = 0) est presque plat."""
    def f(q):
        x, z = np.abs(q[:, 0]) / l, np.abs(q[:, 2]) / p
        e = np.clip(1 - x ** 4, 0, 1) * np.clip(1 - z ** 4, 0, 1)
        y = q[:, 1] + h
        d = np.abs(y) - h * (0.10 + 0.90 * e ** 0.45)
        bord = np.maximum(np.abs(q[:, 0]) - l * (1 - 0.09 * (1 - z ** 2)), np.abs(q[:, 2]) - p * (1 - 0.09 * (1 - x ** 2)))
        return smax(d * 0.62, bord, 0.25)
    lo, hi = (-l - 0.3, -2 * h - 0.3, -p - 0.3), (l + 0.3, 0.4, p + 0.3)
    A = solide("crepi", c, f, lo, hi, 0.15, 1500, 0.28)
    P = [A[0]]
    if galon:
        P.append(P_("uni", galon, lambda q: smax(f(q) - 0.05, np.abs(q[:, 1] + h) - 0.13, 0.05), (-l - 0.4, -h - 0.4, -p - 0.4), (l + 0.4, -h + 0.4, p + 0.4), 0.12, 700))
    return P, [A[1]]


# ------------------------------------------------------------------------------------------------ la lune, les étoiles
def lune(R=11.0, r=9.0, dx=-5.0, dy=1.5, e=1.9):
    """Un croissant debout, le ventre à l'est, qui dort avec un bonnet de nuit. On marche dans son creux."""
    d2 = lambda p: smax(np.hypot(p[:, 0], p[:, 1]) - R, r - np.hypot(p[:, 0] - dx, p[:, 1] - dy), 0.35)
    f = lambda p: smax(d2(p) * 0.95, np.abs(p[:, 2]) - e, 0.55)
    lo, hi = (-10.4, -R - 0.3, -e - 0.3), (R + 0.3, R + 0.4, e + 0.3)
    A = solide("verre", "f6d980", f, lo, hi, 0.24, 4600, 0.34)
    P, S = [A[0]], [A[1]]
    for s in (-1, 1):                                         # un visage de chaque côté : un œil fermé, une joue, un sourire
        z = s * (e + 0.02)
        oeil = chemin([(5.6, 3.4, z), (6.3, 2.85, z), (7.2, 2.75, z), (8.0, 3.2, z)], [0.10, 0.16, 0.16, 0.10])
        cils = unir(*[boudin((x, y, z), (x + a, y - 0.55, z), 0.07) for (x, y, a) in ((5.9, 3.0, -0.35), (6.7, 2.75, -0.05), (7.6, 2.9, 0.30))])
        bouche = chemin([(3.9, -2.6, z), (4.7, -3.3, z), (5.7, -3.45, z), (6.5, -3.0, z)], [0.09, 0.15, 0.15, 0.09])
        P.append(P_("uni", "8a5a3c", unir(oeil, cils, bouche), (3.4, -4.0, z - 0.3), (8.6, 4.0, z + 0.3), 0.075, 1100))
        P.append(P_("uni", "f3a08e", oeuf((7.4, -0.6, z), (1.15, 0.80, 0.16)), (6.0, -1.6, z - 0.3), (8.8, 0.4, z + 0.3), 0.12, 260))
        P.append(P_("verre", "f2cf70", unir(*[lambda p, x=x, y=y, q=q: np.maximum(np.hypot(p[:, 0] - x, p[:, 1] - y) - q, np.abs(p[:, 2] - z) - 0.07) for (x, y, q) in ((1.6, 8.6, 0.8), (3.6, 7.0, 0.5), (1.0, -8.9, 0.6), (-2.0, -9.1, 0.42))]), (-3, -10, z - 0.2), (5, 10, z + 0.2), 0.10, 700))
    return P, S


def etoile(r=1.7, c=JAUNE, corde=0.0, graine=0):
    """Une étoile à plat, toute ronde (le dessus en y = 0)."""
    def f(p):
        a = np.arctan2(p[:, 0], p[:, 2]) + graine * 0.7
        q = np.hypot(p[:, 0], p[:, 2])
        R = r * (0.80 + 0.22 * np.cos(5 * a))
        return smax((q - R) * 0.80, np.abs(p[:, 1] + 0.30) - 0.30, 0.22)
    e = r * 1.15
    A = solide("verre", c, f, (-e, -0.75, -e), (e, 0.15, e), 0.10, 700, 0.17)
    P = [A[0]]
    if corde:
        P.append(P_("uni", "d9cff2", boudin((0, -0.2, 0), (0, corde, 0), 0.035), (-0.1, -0.3, -0.1), (0.1, corde, 0.1), 0.06, 120))
    return P, [A[1]]


# ------------------------------------------------------------------------------------------------ les objets géants
def lampe(h=6.4):
    """Une lampe de chevet."""
    pied = tour([(-0.2, 1.4), (0.15, 1.5), (0.45, 0.8), (0.8, 0.42), (1.5, 0.85), (2.4, 0.95), (3.2, 0.42), (h - 1.6, 0.16), (h, 0.14)])
    ab = lambda p: smax(np.abs(np.hypot(p[:, 0], p[:, 2]) - (2.35 - 0.42 * (p[:, 1] - h + 1.8))) * 0.9 - 0.10, np.abs(p[:, 1] - h + 0.5) - 1.35, 0.08)
    A = solide("uni", "7f9ae6", pied, (-1.7, -0.3, -1.7), (1.7, h + 0.1, 1.7), 0.13, 1300, 0.24)
    B = solide("verre", "ffd9a0", ab, (-3.4, h - 2.2, -3.4), (3.4, h + 1.2, 3.4), 0.12, 2200, 0.24)
    G = P_("uni", ROSE, unir(anneau((0, h - 1.8, 0), 2.40, 0.13), anneau((0, h + 0.82, 0), 1.24, 0.11)), (-3, h - 2.1, -3), (3, h + 1.1, 3), 0.10, 900)
    return [A[0], B[0], G], [A[1], B[1]]


def crayon(h=7.0, c="ee6a5a", r=0.55):
    """Un crayon de couleur planté dans un nuage, la pointe en l'air."""
    six = lambda p, q: np.max([np.abs(p[:, 0] * math.cos(a) + p[:, 2] * math.sin(a)) for a in (0, math.pi / 3, 2 * math.pi / 3)], axis=0) - q
    corps = lambda p: smax(six(p, r), np.maximum(p[:, 1] - h + 1.5, -1.0 - p[:, 1]), 0.06)
    bois = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - np.clip((h - p[:, 1]) * 0.36, 0, r * 1.02), np.maximum(p[:, 1] - h + 0.42, h - 1.62 - p[:, 1]), 0.04)
    mine = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - np.clip((h - p[:, 1]) * 0.36, 0, r), h - 0.44 - p[:, 1], 0.02)
    e = r * 1.3
    A = solide("uni", c, corps, (-e, -1.1, -e), (e, h - 1.3, e), 0.09, 700, 0.18)
    return [A[0], P_("bois", "ecc692", bois, (-e, h - 1.8, -e), (e, h - 0.3, e), 0.07, 420), P_("uni", c, mine, (-0.3, h - 0.6, -0.3), (0.3, h + 0.1, 0.3), 0.04, 160)], [A[1]]


def cubes(tour_=((0, 0, 0, 0), (0.2, 1, 0.1, 25)), t=1.7, graine=0):
    """Des cubes de bois d'enfant. tour_ : (x, étage, z, angle)."""
    P, S = [], []
    for k, (x, n, z, a) in enumerate(tour_):
        c = V(x, n * 2 * t * 0.98 + t, z)
        f = lambda p, c=c, a=a: boite(c, (t, t, t), t * 0.20, ry(a))(p)
        e = t * 1.5
        A = solide("bois", ("f0b85a", "e98a7c", "8fc4ea", "a5d18e")[(k + graine) % 4], f, c - e, c + e, 0.14, 700, 0.26)
        P.append(A[0])
        S.append(A[1])
        for q in range(4):                                    # un rond peint sur chaque face
            R = ry(a + 90 * q)
            d = lambda p, c=c, R=R: (lambda w: np.maximum(np.hypot(w[:, 0], w[:, 1]) - t * 0.52, np.abs(w[:, 2] - t + 0.10) - 0.16))((p - c) @ R)
            P.append(P_("uni", CREME, d, c + R @ V(0, 0, t) - t * 0.62, c + R @ V(0, 0, t) + t * 0.62, 0.11, 160))
    return P, S


def ours(c="d9a071", clair="f3d9b4"):
    """Un ours en peluche de neuf mètres, assis, qui dort."""
    corps = fondre(0.5, oeuf((0, 2.5, 0), (2.5, 2.7, 2.2)), *[oeuf((s * 2.0, 0.9, 1.7), (1.05, 1.0, 1.9), rot(0, s * 24, 0)) for s in (-1, 1)], *[oeuf((s * 2.35, 3.1, 0.9), (0.80, 1.55, 0.85), rot(-38, 0, s * 30)) for s in (-1, 1)])
    tete = fondre(0.35, oeuf((0, 6.5, 0.4), (2.35, 2.1, 2.1)), *[boule((s * 1.85, 8.2, 0.2), 0.85) for s in (-1, 1)])
    A = solide("crepi", c, fondre(0.4, corps, tete), (-4.0, -0.4, -2.8), (4.0, 9.4, 4.2), 0.20, 4200, 0.36)
    P = [A[0]]
    d = fondre(0.4, corps, tete)
    P.append(P_("crepi", clair, unir(oeuf((0, 5.95, 2.15), (1.05, 0.80, 0.72)), *[boule((s * 1.85, 8.25, 0.72), 0.52) for s in (-1, 1)], *[oeuf((s * 2.72, 0.95, 3.45), (0.62, 0.62, 0.28), rot(0, s * 24, 0)) for s in (-1, 1)], lambda p: smax(d(p) - 0.07, oeuf((0, 2.5, 2.2), (1.55, 1.8, 0.9))(p), 0.05)), (-3.8, 0.1, 0.2), (3.8, 9.0, 4.0), 0.12, 2200))
    P.append(P_("uni", "5a3a34", unir(oeuf((0, 6.35, 2.82), (0.34, 0.24, 0.18)), chemin([(0, 6.15, 2.9), (0, 5.85, 2.88)], [0.05, 0.05]), chemin([(-0.34, 5.78, 2.74), (0, 5.64, 2.86), (0.34, 5.78, 2.74)], [0.05, 0.07, 0.05]),
        *[chemin([(s * 0.62, 6.95, 2.40), (s * 0.95, 6.80, 2.34), (s * 1.28, 6.95, 2.18)], [0.06, 0.10, 0.06]) for s in (-1, 1)]), (-1.6, 5.4, 1.9), (1.6, 7.3, 3.2), 0.06, 900))
    P.append(P_("uni", "e9617c", fondre(0.1, *[oeuf((s * 0.85, 4.55, 2.25), (0.85, 0.55, 0.32), rot(0, 0, s * 14)) for s in (-1, 1)], boule((0, 4.55, 2.35), 0.36)), (-2, 3.8, 1.7), (2, 5.3, 2.9), 0.09, 500))
    return P, [A[1]]


def reveil():
    """Un gros réveil à deux cloches (arrêté : on rêve)."""
    corps = lambda p: smax(np.hypot(p[:, 0], p[:, 1] - 2.7) - 2.1, np.abs(p[:, 2]) - 0.85, 0.35)
    A = solide("uni", "6fa8dc", unir(corps, *[boudin((s * 1.0, 1.2, 0), (s * 1.6, 0.1, 0), 0.24, 0.30) for s in (-1, 1)]), (-2.4, -0.3, -1.1), (2.4, 5.0, 1.1), 0.13, 1500, 0.24)
    cl = unir(*[lambda p, s=s: smax(np.linalg.norm(p - V(s * 1.25, 4.75, 0), axis=1) - 0.95, (4.70 - p[:, 1]) + s * 0.3 * (p[:, 0] - s * 1.25), 0.08) for s in (-1, 1)], anneau((0, 5.5, 0), 0.55, 0.10, rot(90)))
    B = solide("uni", JAUNE, cl, (-2.5, 4.3, -1.1), (2.5, 6.3, 1.1), 0.11, 900, 0.22)
    P = [A[0], B[0]]
    for s in (1, -1):
        z = s * 0.88
        P.append(P_("verre", CREME, lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 2.7) - 1.72, np.abs(p[:, 2] - z) - 0.05), (-2, 0.8, z - 0.2), (2, 4.6, z + 0.2), 0.10, 400))
        P.append(P_("uni", "6b4f8f", unir(boudin((0, 2.7, z + s * 0.08), (-s * 0.75, 3.45, z + s * 0.08), 0.09), boudin((0, 2.7, z + s * 0.08), (0, 4.0, z + s * 0.08), 0.07), *[boule((1.45 * math.sin(k * math.pi / 6), 2.7 + 1.45 * math.cos(k * math.pi / 6), z + s * 0.04), 0.09) for k in range(12)]), (-1.7, 1.0, z - 0.25), (1.7, 4.4, z + 0.25), 0.055, 900))
    return P, [A[1], B[1]]


def chausson(c="ee8fae"):
    """Un chausson à pompon."""
    s = fondre(0.25, oeuf((0, 0.62, -0.9), (1.05, 0.80, 1.25)), oeuf((0, 0.40, 0.9), (0.95, 0.50, 1.5)))
    f = lambda p: smax(smax(s(p), -p[:, 1], 0.12), -oeuf((0, 1.25, 1.1), (0.78, 0.95, 1.25))(p), 0.12)
    A = solide("crepi", c, f, (-1.3, -0.2, -2.4), (1.3, 1.7, 2.6), 0.11, 1200, 0.2)
    return [A[0], P_("crepi", CREME, unir(boule((0, 1.48, -0.95), 0.42), lambda p: smax(s(p) - 0.06, np.abs(p[:, 1] - 0.10) - 0.10, 0.05)), (-1.5, -0.2, -2.6), (1.5, 2.1, 2.7), 0.10, 900)], [A[1]]


def livres(pile=((2.6, 0.85, 1.9, 0, "5f86d6"), (2.4, 0.80, 1.8, 16, "d8685f"), (2.0, 0.55, 1.6, -8, "6fae78"))):
    """Une pile de livres géants : un escalier jusqu'au matelas."""
    P, S, y = [], [], 0.0
    for (l, h, p, a, c) in pile:
        R = ry(a)
        couv = lambda q: smax(boite((0, y + h, 0), (l, h, p), 0.16, R)(q), -boite((l * 0.10, y + h, 0), (l * 1.02, h - 0.16, p * 1.2), 0.03, R)(q), 0.02)
        page = boite((l * 0.02, y + h, 0), (l * 0.93, h - 0.13, p * 0.94), 0.05, R)
        e = l * 1.3
        P += [P_("uni", c, couv, (-e, y - 0.1, -e), (e, y + 2 * h + 0.1, e), 0.10, 900), P_("crepi", "fbf1dc", page, (-e, y, -e), (e, y + 2 * h, e), 0.13, 400)]
        S.append(maille(boite((0, y + h, 0), (l, h, p), 0.12, R), (-e, y - 0.2, -e), (e, y + 2 * h + 0.2, e), 0.24, 260))
        y += 2 * h
    return P, S


def dessin():
    """Une feuille debout, et le bonhomme de la petite : tout de travers, un bras trop long."""
    A = solide("crepi", "fffaf0", boite((0, 2.3, 0), (1.75, 2.2, 0.05), 0.05, rot(0, 0, 4)), (-2.1, -0.1, -0.2), (2.1, 4.8, 0.2), 0.11, 500, 0.2)
    P = [A[0]]
    z = 0.09
    T = lambda pts, r=0.055: chemin([(x, y, z) for (x, y) in pts], [r] * len(pts))
    rond = lambda x, y, q, n=14: T([(x + q * math.cos(6.2832 * k / n), y + q * 1.06 * math.sin(6.2832 * k / n)) for k in range(n + 1)])
    P.append(P_("uni", "6b4a78", unir(rond(-0.1, 2.85, 0.62), rond(-0.34, 2.92, 0.05, 6), rond(0.16, 2.86, 0.07, 6), T([(-0.36, 2.58), (-0.08, 2.46), (0.20, 2.62)]), T([(-0.12, 2.24), (-0.16, 1.45)]), T([(-0.16, 1.45), (-0.52, 0.72), (-0.72, 0.74)]), T([(-0.16, 1.45), (0.24, 0.66), (0.46, 0.72)])), (-1.2, 0.4, 0.0), (1.1, 3.7, 0.2), 0.045, 1600))
    P.append(P_("uni", "2ba3ac", unir(T([(-0.14, 1.98), (-0.72, 1.70), (-0.80, 1.52)], 0.06), T([(-0.14, 1.98), (0.62, 2.02), (1.10, 1.62), (1.36, 1.18)], 0.06)), (-1.1, 1.0, 0.0), (1.6, 2.3, 0.2), 0.045, 500))
    P.append(P_("uni", "f2553d", unir(T([(-0.72, 3.30), (-0.30, 3.62), (0.36, 3.52), (0.62, 3.18)], 0.09), T([(-0.72, 3.30), (0.62, 3.18)], 0.09)), (-1.0, 3.0, 0.0), (0.9, 3.9, 0.22), 0.045, 500))
    return P, [A[1]]


def bateau(c=CREME):
    """Un bateau en papier, qui vogue sur les nuages."""
    q = [(-3.0, 1.5, 0), (3.0, 1.5, 0), (-1.5, 0, 0.0), (1.5, 0, 0.0), (0, 1.5, 1.0), (0, 1.5, -1.0), (0, 3.6, 0), (-1.25, 1.2, 0), (1.25, 1.2, 0), (0, 0, 0)]
    T = [(0, 2, 4), (4, 2, 3), (4, 3, 1), (0, 5, 2), (5, 3, 2), (5, 1, 3), (7, 4, 6), (4, 8, 6), (7, 6, 5), (5, 6, 8), (0, 4, 7), (1, 8, 4), (0, 7, 5), (1, 5, 8)]
    v, n, t = [], [], []
    for (a, b, d) in T:
        A, B, D = V(*q[a]), V(*q[b]), V(*q[d])
        m = np.cross(B - A, D - A)
        m /= max(np.linalg.norm(m), 1e-9)
        for (x, y, z, s) in ((A, B, D, 1), (A, D, B, -1)):
            k = len(v)
            v += [x, y, z]
            n += [m * s] * 3
            t.append((k, k + 2, k + 1))
    return [Piece("crepi", c, np.array(v), np.array(n), np.array(t))], []


def grande_toile(l=40.0, h=26.0):
    """Le grand blanc : une toile vide, sur son chevalet."""
    P = [P_("verre", "fffdf7", boite((0, h / 2 + 3.0, 0), (l / 2, h / 2, 0.35), 0.3), (-l / 2 - 0.5, 2.5, -0.8), (l / 2 + 0.5, h + 3.6, 0.8), 0.5, 700)]
    cadre = lambda p: smax(np.maximum(np.abs(p[:, 0]) - l / 2 - 1.0, np.abs(p[:, 1] - h / 2 - 3.0) - h / 2 - 1.0), np.maximum(-np.maximum(np.abs(p[:, 0]) - l / 2 + 0.2, np.abs(p[:, 1] - h / 2 - 3.0) - h / 2 + 0.2), np.abs(p[:, 2]) - 0.7), 0.3)
    P.append(P_("bois", "c99a55", cadre, (-l / 2 - 1.6, 1.4, -1.1), (l / 2 + 1.6, h + 4.6, 1.1), 0.30, 3000))
    P.append(P_("bois", "a06c44", unir(*[boudin((s * l * 0.30, h + 7.0, -0.9), (s * l * 0.42, -7.0, -1.4), 0.75) for s in (-1, 1)], boudin((0, h + 4, -1.2), (0, -7.0, -9.0), 0.7), boudin((-l * 0.46, 1.6, 0.3), (l * 0.46, 1.6, 0.3), 0.65)), (-l / 2, -8, -10), (l / 2, h + 8.2, 1.4), 0.38, 2600))
    w = pave("uni", "ffffff", (-l / 2 - 1, -8, -0.6), (l / 2 + 1, h + 4.5, 0.6))
    return P, [(w.v, w.n, w.t)]


# ------------------------------------------------------------------------------------------------ le lieu
def reve():
    W = Pays("reve", 100.0, lambda x, z: 0.0 * x, lambda x, z: (9 + 0 * x,) * 3)
    ob = W.ob
    def pose(f, x, y, z, a=0, **k):
        W.plan.append(("reve", f, k, x, z, a, y, {}))
    n = [0]
    def nu(x, y, z, r, c=None):
        n[0] += 1
        pose("nuage", x, y, z, (n[0] * 47) % 360, r=r, graine=n[0] % 9, c=c)
    def lum(x, y, z, c, portee=14.0, force=6.0):
        ob("lumiere", x, z, y=y, couleur=c, portee=portee, force=force)
    # --- le lit, où l'on se réveille
    X, Z = LIT
    nu(X, 0, Z, 18.0, "ece4fa")
    pose("lit", X, 0, Z)
    ob("sortie", X, Z + 9.9, y=MATELAS, vers="coulisses")
    for s in (-1, 1):
        ob("coussin", X + s * 4.6, Z + 7.0, y=MATELAS, r=1.9, teinte=(ROSE, BLEU)[s > 0], force=21.0)
    pose("livres", X - 10.2, 0, Z + 2.0, 90)
    pose("chausson", X - 9.2, 0, Z - 6.0, 195)
    pose("chausson", X - 11.8, 0, Z - 5.4, 170)
    pose("reveil", X + 12.0, 0, Z + 7.5, 215)
    pose("cubes", X + 11.5, 0, Z - 9.0, 20, tour_=((0, 0, 0, 0), (0.25, 1, 0.1, 28), (-3.7, 0, 1.0, 50)), t=1.55)
    lum(X, 9.5, Z - 2, "ffe2b8", 20.0, 6.0)
    # sous le lit, le rêve dans le rêve : un tout petit lit
    ob("rideau", X + 6.7, Z, y=0.0, id=0, l=3.7, h=3.75, angle=90, teinte="7f5fc8")
    pose("lit", X - 1.5, 0, Z, -90, k=0.17, detail=True)
    for (dx, dz) in ((-4.6, 7), (-4.6, -7), (3.0, 7.5), (3.0, -7.5)):
        pose("etoile", X + dx, 2.2 + 0.3 * math.sin(dx + dz), Z + dz, 0, r=0.5, corde=1.4)
    ob("eclat", X - 1.5, Z, y=2.3, id=5, nom="Le rêve dans le rêve")
    lum(X - 1.0, 2.6, Z + 3.5, "ffd89a", 9.0, 6.0)
    lum(X - 1.0, 2.6, Z - 4.5, "c9a6ff", 9.0, 6.0)
    W.rond(X + 1.0, Z, 3.6, 8, y=0.0)
    W.file([(X, Z - 9), (X, Z + 1)], 5, y=MATELAS)
    # --- la petite, et sa lampe
    A = (-42.0, 3.0, 35.0)
    nu(-21.6, 0.9, 42.5, 2.6)
    nu(-28.4, 1.9, 38.6, 2.5)
    nu(*A, 9.5, "f9dfeb")
    pose("lampe", A[0] - 4.6, A[1], A[2] + 2.6)
    lum(A[0] - 4.6, A[1] + 4.6, A[2] + 2.6, "ffcf90", 17.0, 9.0)
    ob("petite", A[0] - 0.6, A[2] + 1.6, y=A[1], angle=60)
    pose("dessin", A[0] - 2.4, A[1], A[2] - 1.2, 55)
    for k, (dx, dz, h, c) in enumerate(((-7.2, -2.4, 7.6, "ee6a5a"), (-6.6, -4.6, 6.2, "f2b63c"), (-4.9, -6.4, 8.2, "5f9ee0"), (5.0, 6.6, 5.6, "7ac07a"), (6.8, 4.6, 7.0, "b07ad8"))):
        pose("crayon", A[0] + dx, A[1], A[2] + dz, k * 20, h=h, c=c)
    W.file([(-21.6, 42.5), (-28.4, 38.6), (-35.5, 36.0)], 6, y=2.4)
    W.rond(A[0] - 0.6, A[2] + 1.6, 3.4, 7, y=A[1])
    # --- les sept moutons
    M = (-38.0, 13.5, -38.0)
    mo = [(-43.0 + 2.6 * math.sin(i * 1.3), 4.0 + 1.25 * i, 18.6 - 7.5 * i) for i in range(7)]
    for i, (x, y, z) in enumerate(mo):
        ob("mouton", x, z, y=y, id=i, angle=170 + 20 * math.sin(i * 2.0), force=16.0, **(dict(vers=[3.0 * (1 if i == 3 else -1), 0, 0], duree=8.0) if i in (3, 5) else {}))
        if i < 6:
            ob("goutte", x, z - 3.7, y=y + 4.6)
    W.chemins["moutons"] = [list(p) for p in mo] + [list(M)]
    nu(*M, 7.0, "dfe7fc")
    ob("eclat", M[0], M[2], y=M[1] + 1.4, id=1, nom="Les sept moutons", condition="moutons")
    pose("cubes", M[0] - 4.2, M[1], M[2] - 1.0, 10, tour_=((0, 0, 0, 12),), t=1.2, graine=2)
    # --- la tour d'oreillers
    T = (-14.0, 13.5, -50.0)
    nu(-28.4, 14.6, -44.6, 2.6)
    nu(*T, 10.5, "e9dcf8")
    O = (CREME, "f6c6d6", "c6dcfa", "e2d2f8", "fbe3b0", "cdebd2")
    for k in range(8):
        pose("oreiller", T[0] + 0.7 * math.sin(k * 2.2), T[1] + 2.7 * (k + 1), T[2] + 0.7 * math.cos(k * 1.7), k * 37, l=4.6, h=1.42, p=3.9, c=O[k % 6], galon=(ROSE, BLEU, JAUNE, LILAS)[k % 4])
    haut = T[1] + 2.7 * 8
    pas = []
    for k, (dy, a) in enumerate(((2.6, 200), (5.2, 262), (16.0, 330), (18.8, 28))):      # deux marches, un grand rebond, deux marches
        q = V(T[0] + 7.4 * math.sin(math.radians(a)), T[1] + dy, T[2] + 7.4 * math.cos(math.radians(a)))
        pose("oreiller", *q, a, l=2.2, h=0.62, p=2.0, c=O[(k + 2) % 6], galon=(BLEU, ROSE)[k % 2])
        pose("etoile", q[0], q[1] - 1.1, q[2], a, r=1.2, corde=0)
        pas.append([round(float(c), 2) for c in q])
    ob("coussin", pas[1][0], pas[1][2], y=pas[1][1] - 0.05, r=1.5, teinte=ROSE, force=23.0)
    W.chemins["tour"] = pas + [[T[0], round(haut, 2), T[2]]]
    ob("eclat", T[0], T[2], y=haut + 1.4, id=3, nom="La tour d'oreillers")
    for (a, dy) in ((290, 10.0), (302, 13.0), (315, 16.5)):
        ob("goutte", T[0] + 7.4 * math.sin(math.radians(a)), T[2] + 7.4 * math.cos(math.radians(a)), y=T[1] + dy + 1.5)
    W.rond(*T[::2], 8.4, 9, y=T[1])
    # --- la lune
    L = (14.0, 46.0, -36.0)
    ch = [(-6.6, haut + 1.6, -45.6), (-0.6, haut + 2.4, -41.0)]
    for p in ch:
        nu(*p, 2.3)
    pose("lune", *L)
    fond_ = [L[0] - 5.0, L[1] - 7.5, L[2]]
    W.chemins["lune"] = [list(p) for p in ch] + [[L[0] - 7.4, round(L[1] - 7.15, 2), L[2]]]
    et = [(-2.6, -4.5, 0), (-6.6, -1.9, 0), (-2.7, 0.7, 0), (-6.9, 3.3, 0), (-10.9, 5.9, 0), (-9.0, 8.5, -3.7)]
    for k, (x, y, dz) in enumerate(et):
        pose("etoile", L[0] + x, L[1] + y, L[2] + dz, k * 30, r=1.6, graine=k, corde=0)
        if k:
            ob("goutte", L[0] + x, L[2] + dz, y=L[1] + y + 0.7)
    W.chemins["croissant"] = [[L[0] + x, L[1] + y, L[2] + dz] for (x, y, dz) in et] + [[L[0] - 1.6, round(L[1] + 10.9, 2), L[2]]]
    ob("eclat", L[0] + 0.6, L[2], y=L[1] + 11 + 1.35, id=0, nom="Le croissant de lune")
    lum(L[0] - 4.5, L[1] + 1.0, L[2] + 4.0, "ffe6a0", 24.0, 7.0)
    lum(L[0] - 4.5, L[1] + 1.0, L[2] - 4.0, "ffe6a0", 24.0, 7.0)
    # --- la constellation, à l'est
    C = [(25.0, 1.0, 39.0), (32.5, 3.6, 33.0), (39.5, 6.2, 26.5), (35.0, 8.8, 17.8), (42.5, 11.4, 11.0), (37.5, 14.0, 2.0), (43.0, 16.6, -6.5), (36.0, 19.2, -14.0)]
    nu(20.4, 0.4, 42.5, 2.4)
    for k, p in enumerate(C):
        nu(*p, (2.6, 4.6)[k == len(C) - 1])
    W.chemins["constellation"] = [[x, round(y + 1.5, 2), z] for (x, y, z) in C[:-1]] + [[C[-1][0], C[-1][1] + 1.5, C[-1][2]]]
    ob("constellation", 0, 0, y=0.0, duree=5.5)
    ob("eclat", C[-1][0], C[-1][2] - 1.4, y=C[-1][1] + 1.4, id=2, nom="La constellation", condition="constellation")
    lum(C[-1][0], C[-1][1] + 3.0, C[-1][2], "ffe6a0", 12.0, 5.0)
    # --- l'ours
    U = (13.0, -3.0, 8.0)
    nu(8.5, -1.2, 24.5, 2.8)
    nu(*U, 8.5, "f9dfeb")
    pose("ours", U[0] + 0.5, U[1], U[2] - 1.5, -8)
    W.rond(U[0], U[2], 6.4, 8, y=U[1])
    ob("goutte", U[0] + 0.5, U[2] - 1.2, y=U[1] + 9.4)
    ob("coussin", U[0] - 5.2, U[2] + 3.6, y=U[1], r=1.5, teinte=JAUNE, force=22.0)
    lum(U[0], U[1] + 6.0, U[2] + 6.0, "ffd0b0", 15.0, 5.0)
    # --- derrière la lune : le chemin du cauchemar, et le grand blanc
    K = (11.0, 37.6, -47.5)
    nu(*K, 6.0, "dfe7fc")
    W.chemins["derriere"] = [fond_, [K[0], K[1], K[2] + 3.4]]
    u = np.linspace(0, 1, 1500)
    q = np.column_stack([K[0] * (1 - u) + 17.0 * np.sin(2 * math.pi * u) * lisse(0, 0.12, u), K[1] + 8.0 * u + 1.2 * np.sin(u * 14) * u * (1 - u) * 4, K[2] - 5.6 - 92.0 * u])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    pts = np.column_stack([np.interp(np.arange(0, s[-1], 2.0), s, q[:, i]) for i in range(3)])
    W.chemins["cauchemar"] = np.round(pts, 2).tolist()
    N = len(pts)
    trous = sorted({k for (a, l) in ((13, 2), (22, 2), (30, 3), (38, 2), (45, 3), (52, 2)) for k in range(a, a + l) if k < N - 5})
    ob("cauchemar", 0, 0, y=0.0, trous=trous, vitesse=6.9)
    for k in range(6, N - 3, 3):
        ob("goutte", pts[k][0], pts[k][2], y=round(float(pts[k][1]) + (2.6 if k in trous else 0.7), 2))
    F = (float(pts[-1][0]), float(pts[-1][1]), float(pts[-1][2]) - 9.5)
    nu(F[0], F[1], F[2], 10.5, "fbf7ff")
    pose("grande_toile", F[0], F[1], F[2] - 17.0)
    ob("eclat", F[0], F[2] - 2.0, y=F[1] + 1.4, id=4, nom="Le grand blanc", condition="cauchemar")
    lum(F[0], F[1] + 8.0, F[2] - 4.0, "fff4e0", 26.0, 7.0)
    # --- depuis la tête de l'ours, quatre nuages vers l'éventail
    Q = [(22.4, 7.4, 2.6), (28.2, 10.6, -5.2), (21.6, 13.8, -12.4), (26.6, 17.0, -20.4)]
    for k, p in enumerate(Q):
        nu(*p, (1.9, 1.8, 1.9, 2.8)[k], "ffe9c9" if k == 3 else None)
    ob("goutte", Q[0][0], Q[0][2], y=Q[0][1] + 1.0, fixe=1)
    ob("goutte", Q[2][0], Q[2][2], y=Q[2][1] + 1.0, fixe=1)
    ob("pinceau_perdu", Q[3][0], Q[3][2], y=Q[3][1] + 1.1, pinceau="eventail")
    lum(Q[3][0], Q[3][1] + 2.5, Q[3][2], "ffe6a0", 10.0, 4.0)
    W.chemins["eventail"] = [[U[0] + 0.5, U[1] + 8.6, U[2] - 1.2]] + [list(p) for p in Q]
    # --- des bancs de nuages, des bateaux de papier, des taches qui dorment mal
    g = np.random.default_rng(4)
    for k in range(20):
        a, d = 2 * math.pi * k / 20 + g.uniform(-0.1, 0.1), g.uniform(75, 125)
        pose("houle", d * math.sin(a), g.uniform(-24, -10), -30 + d * 1.25 * math.cos(a), g.uniform(0, 360), graine=k % 5)
    for k in range(9):
        pose("houle", g.uniform(-50, 50), g.uniform(-34, -24), g.uniform(-130, 50), g.uniform(0, 360), graine=k % 5)
    for (x, y, z, a) in ((-62, -6, 12, 40), (58, -8, 34, 120), (-55, -4, -70, 75), (52, 2, -60, 200), (-20, -9, 4, 20)):
        pose("bateau", x, y, z, a)
    k_t = 0
    for (x, y, z) in ((-46.0, 3.0, 29.0), (T[0] + 7.4, T[1], T[2] + 3.2), (T[0] - 7.0, T[1], T[2] - 3.0), (U[0] + 6.0, U[1], U[2] + 3.0), (F[0] + 6, F[1], F[2] + 1), (10.0, 0.0, 36.0)):
        ob("tache", x, z, y=y + 0.2, encre=("jaune", "orange", "vert", "rouge", "jaune", "violet")[k_t]); k_t += 1
    ob("gomme", T[0] - 5.5, T[2] + 5.6, y=T[1] + 0.8)
    for k, (x, y, z, c) in enumerate(((T[0] + 1.6, T[1], T[2] + 7.2, "f4eefa"), (U[0] - 1.6, U[1], U[2] + 4.6, "f4eefa"))):
        ob("cameleon", x, z, y=y + 0.2, id=k, teinte=c)                             # les caméléons : de la couleur du nuage
    W.plan.append(("pays", "cube", dict(c="8fc4f0", points="fffaf0"), X + 3.4, Z - 4.6, 24, MATELAS, {}))          # un cube de bébé, sur la couverture : on s'y assoit
    ob("doute", -4.2, 45.4, y=4.77, angle=35, si="cauchemar")                       # le jour, il tient dans une poche : au bord du lit
    W.batir()
    W.ecrire(dict(titre="Le Rêve", arrivee=[X, MATELAS + 0.35, Z - 1.0], rayon=320, rayon_eclat=26, musique="reve", ambiance="reve", fond=-22, pesanteur=0.6,
                  vues=dict(arrivee=[[30.0, 34.0, 52.0], [2.0, 34.0, -40.0], [6.5, 9.5, 58.5], [0.0, 9.0, 20.0]],
                            blanc=[[F[0] + 15.0, F[1] + 5.0, F[2] + 19.0], [F[0], F[1] + 13.0, F[2] - 17.0], [F[0] - 4.0, F[1] + 2.2, F[2] + 9.0], [F[0], F[1] + 11.0, F[2] - 17.0]])))


if __name__ == "__main__":
    reve()
