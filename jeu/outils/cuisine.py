#!/usr/bin/env python3
"""
Un tableau caché : la Cuisine géante. Ocre y est grand comme une souris.
Le chemin : les tiroirs ouverts, le plan de travail, l'évier ; le grille-pain, qui lance jusqu'à l'étagère du bocal à biscuits ;
les plaques chaudes, puis la vapeur de la bouilloire, qui monte jusqu'à la hotte ; le plateau pendu, et le gâteau sur la table.

    python3 outils/cuisine.py      # puis : godot --headless --path jeu -s outils/lods.gd -- cuisine
"""
import json
import math
import os
import zlib

import numpy as np

import pays
import perles

import bati as B
import maisons as M
from bati import Piece, maille, plan_rond, ry, smax
from bourg import SORTIE, Niveau, P_, tonneau
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

X0, X1, Z, H = -30.0, 34.5, 17.0, 27.0         # la pièce
XC, A = (X0 + X1) / 2, (X1 - X0) / 2
CY, CZ, CX = 8.5, -9.5, 14.0                   # le plan de travail : hauteur, bord de devant, bout
EY = 17.6                                      # l'étagère
EVIER = (-20.6, -15.4, -13.9, -11.4)
GRILLE = (-10.0, -11.5)
PLAQUES = (0.0, 4.7, 9.4)
VAPEUR = (12.2, -11.9)
HOTTE = (1.4, 10.4, 18.2, -10.6)
TABLE = (28.0, -9.6, 6.1)
CREME, BOIS, SOMBRE, OR, CUIVRE = "f9efdb", "c98a4c", "8a5233", "e6b23c", "d9824a"


def gros(m, k):
    """Un meuble de maison, k fois plus grand."""
    return [p.place(e=k) for p in m[0]], [(v * k, n, t) for (v, n, t) in m[1]]


def vrai(m):
    """La collision est la forme qu'on voit."""
    return m[0], [(p.v, p.n, p.t) for p in m[0]]


def solide(tex, c, f, lo, hi, pas, faces, gros_=None):
    return [P_(tex, c, f, lo, hi, pas, faces)], [maille(f, lo, hi, gros_ or pas * 1.8, max(140, faces // 3))]


def bloc(tex, c, lo, hi, r=0.15, pas=0.22, faces=500):
    m, e = (V(*lo) + V(*hi)) / 2, (V(*hi) - V(*lo)) / 2
    return P_(tex, c, boite(tuple(m), tuple(e), r), tuple(V(*lo) - 0.4), tuple(V(*hi) + 0.4), pas, faces)


def dur(lo, hi):
    """Une collision toute droite, exacte."""
    (a, b, c), (d, e, f) = lo, hi
    v = np.array([[x, y, z] for x in (a, d) for y in (b, e) for z in (c, f)], float)
    t = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
    return v, np.tile(V(0, 1, 0), (8, 1)), t


# ------------------------------------------------------------------------------------------------ la pièce
def piece():
    P, S, F = [], [], []
    pl = plan_rond(A, Z, 3.4)

    def rayon(t):
        lo, hi, d = 0.0, 60.0, (math.sin(t), math.cos(t))
        for _ in range(44):
            m = (lo + hi) / 2
            lo, hi = (m, hi) if pl(np.array([d[0] * m]), np.array([d[1] * m]))[0] < 0 else (lo, m)
        return d[0] * lo, d[1] * lo
    n = 160
    bord = np.array([rayon(t) for t in np.linspace(0, 2 * math.pi, n + 1)])
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(bord, axis=0), axis=1))])

    def bande(tex, c, y0, y1, r=0.0):
        q = np.hypot(bord[:, 0], bord[:, 1])[:, None]
        b = bord - bord / q * r
        v = np.concatenate([np.column_stack([b[:, 0] + XC, np.full(n + 1, y), b[:, 1]]) for y in (y0, y1)])
        d = np.roll(bord[:-1], -1, 0) - np.roll(bord[:-1], 1, 0)
        d = np.concatenate([d, d[:1]])
        nn = np.column_stack([-d[:, 1], np.zeros(n + 1), d[:, 0]])
        nn *= np.where((nn[:, [0, 2]] * bord).sum(1) > 0, -1, 1)[:, None]
        nn /= np.linalg.norm(nn, axis=1)[:, None]
        t = []
        for i in range(n):
            a, b_, c_, d_ = i, i + 1, n + 1 + i + 1, n + 1 + i
            for w in ([a, b_, c_], [a, c_, d_]):
                m = np.cross(v[w[1]] - v[w[0]], v[w[2]] - v[w[0]])
                t.append(w if m @ nn[i] < 0 else [w[0], w[2], w[1]])            # (le moteur attend l'ordre inverse de la normale)
        return Piece(tex, c, v, np.concatenate([nn, nn]), np.array(t), np.column_stack([np.concatenate([L, L]), v[:, 1]]))
    P += [bande("crepi", "f6e3b4", 6.0, H), bande("bois", "a9cbb6", 0.0, 6.0, 0.25), bande("uni", CREME, 5.8, 6.5, 0.45), bande("uni", SOMBRE, 0.0, 0.9, 0.5), bande("uni", CREME, H - 0.8, H, 0.5)]
    # la frise de carreaux bleus et blancs, au-dessus du plan de travail
    for k in range(29):
        x = X0 + 2.6 + k * 1.55
        if x < CX + 1.0:
            for j in range(3):
                P.append(P_("uni", ("fbf6e8", "9cc4dc")[(k + j) % 2], boite((x, CY + 1.0 + 1.55 * j, -Z + 0.28), (0.74, 0.74, 0.12), 0.08), (x - 1, CY + 1.55 * j, -Z), (x + 1, CY + 2.0 + 1.55 * j, -Z + 0.7), 0.30, 40))
    # le carrelage
    lots = {}
    e = 3.0
    for i in range(int(2 * A / e) + 2):
        for j in range(int(2 * Z / e) + 2):
            x0, z0 = X0 - 0.5 + i * e, -Z - 0.5 + j * e
            q = [(np.clip(x, X0, X1), np.clip(z, -Z, Z)) for (x, z) in ((x0, z0), (x0 + e - 0.09, z0), (x0 + e - 0.09, z0 + e - 0.09), (x0, z0 + e - 0.09))]
            if q[0][0] >= q[1][0] or q[0][1] >= q[2][1]:
                continue
            lots.setdefault((i + j) % 2, []).append([(x, 0.0, z) for (x, z) in q])
    for k, l in lots.items():
        v = np.array(l, float).reshape(-1, 3)
        t = np.array([[4 * i + a, 4 * i + b, 4 * i + c] for i in range(len(l)) for (a, b, c) in ((0, 1, 2), (0, 2, 3))])
        if np.cross(v[1] - v[0], v[2] - v[0])[1] > 0:
            t = t[:, [0, 2, 1]]
        P.append(Piece("uni", ("e9c9a0", "d98f6a")[k], v, np.tile(V(0, 1, 0), (len(v), 1)), t, v[:, [0, 2]]))
    j = np.array([[X0, -0.03, -Z], [X1, -0.03, -Z], [X1, -0.03, Z], [X0, -0.03, Z]])
    for (y, c, s) in ((-0.03, "b9a48c", 1), (H, "f3e6cf", -1)):
        v = j.copy()
        v[:, 1] = y
        t = np.array([[0, 1, 2], [0, 2, 3]])
        if np.cross(v[1] - v[0], v[2] - v[0])[1] * s > 0:
            t = t[:, [0, 2, 1]]
        P.append(Piece("uni", c, v, np.tile(V(0, s, 0), (4, 1)), t, v[:, [0, 2]]))
    for x in range(-24, 34, 9):
        P.append(bloc("bois", SOMBRE, (x - 0.7, H - 1.4, -Z), (x + 0.7, H + 0.3, Z), 0.25, 0.4, 260))
    S.append(dur((X0 - 1, -1.0, -Z - 1), (X1 + 1, 0.0, Z + 1)))
    v = np.concatenate([np.column_stack([bord[:-1, 0] * 0.995 + XC, np.full(n, y), bord[:-1, 1] * 0.99]) for y in (-0.5, H + 0.5)])       # le mur, coins ronds compris
    F.append((v, np.tile(V(0, 1, 0), (2 * n, 1)), np.array([w for i in range(n) for w in ([i, (i + 1) % n, n + i], [n + i, (i + 1) % n, n + (i + 1) % n])])))
    F.append(dur((X0 - 1, H, -Z - 1), (X1 + 1, H + 1, Z + 1)))
    return P, S, F


# ------------------------------------------------------------------------------------------------ le long meuble du nord
def meuble():
    P, S = [], []
    (a, b, c, d) = EVIER
    vert = "7fb3a0"
    # le bas : des placards, et un creux pour l'évier
    P.append(bloc("bois", vert, (X0 + 0.2, 0.7, -Z), (a - 0.5, CY - 0.4, CZ - 0.5), 0.2, 0.3, 700))
    P.append(bloc("bois", vert, (c + 0.5, 0.7, -Z), (-2.2, CY - 0.4, CZ - 0.5), 0.2, 0.3, 700))
    P.append(bloc("bois", vert, (a - 0.6, 0.7, CZ - 1.4), (c + 0.6, CY - 0.4, CZ - 0.5), 0.2, 0.3, 500))
    P.append(bloc("uni", "5a5a68", (X0 + 0.4, 0.0, -Z), (CX - 0.5, 0.9, CZ - 1.3), 0.1, 0.4, 200))
    for (x0, x1) in ((-23.0, -20.9), (-20.5, -17.4), (-17.0, -13.9), (-13.5, -10.4), (-10.0, -6.5), (-6.1, -2.7)):            # les portes, leurs moulures et leurs boutons
        P.append(bloc("uni", "e9f0dc", (x0 + 0.15, 1.3, CZ - 0.6), (x1 - 0.15, CY - 1.0, CZ - 0.32), 0.12, 0.18, 260))
        P.append(bloc("bois", "8cc0ac", (x0 + 0.6, 1.8, CZ - 0.45), (x1 - 0.6, CY - 1.5, CZ - 0.22), 0.1, 0.18, 200))
        P.append(P_("uni", OR, boule((x1 - 0.42, 4.6, CZ - 0.12), 0.21), (x1 - 0.9, 4.1, CZ - 0.6), (x1, 5.1, CZ + 0.4), 0.09, 90))
    # le dessus, en bois clair, percé par l'évier
    f = lambda p: smax(boite(((X0 + CX) / 2, CY - 0.28, (CZ - Z) / 2), ((CX - X0) / 2 - 0.02, 0.28, (CZ + Z) / 2), 0.18)(p), -boite(((a + c) / 2, CY, (b + d) / 2), ((c - a) / 2, 2.0, (d - b) / 2), 0.7)(p), 0.05)
    P.append(P_("bois", "e6bd86", f, (X0 - 0.4, CY - 1.0, -Z - 0.4), (CX + 0.4, CY + 0.4, CZ + 0.4), 0.17, 2600))
    # la cuve
    g = lambda p: smax(boite(((a + c) / 2, CY - 1.9, (b + d) / 2), ((c - a) / 2 + 0.28, 2.05, (d - b) / 2 + 0.28), 0.9)(p), -boite(((a + c) / 2, CY + 0.2, (b + d) / 2), ((c - a) / 2 - 0.06, 3.9, (d - b) / 2 - 0.06), 0.7)(p), 0.08)
    P.append(P_("uni", "f7f3ea", g, (a - 1, CY - 4.4, b - 1), (c + 1, CY + 0.6, d + 1), 0.16, 1800))
    # les collisions : quatre blocs autour de la cuve, et son fond
    S += [dur((X0, CY - 0.56, -Z), (a, CY, CZ)), dur((c, CY - 0.56, -Z), (CX, CY, CZ)), dur((a, 0, -Z), (c, CY, b)), dur((a, CY - 0.56, d), (c, CY, CZ)), dur((a, 0, b), (c, CY - 3.7, d))]
    S += [dur((X0, 0, -Z), (a, CY - 0.3, CZ - 0.32)), dur((c, 0, -Z), (-2.1, CY - 0.3, CZ - 0.32)), dur((a, 0, d), (c, CY - 0.3, CZ - 0.32)), dur((-2.1, 0, -Z), (CX, CY - 0.3, CZ - 0.06))]
    # la bonde, une cuillère oubliée
    P.append(P_("uni", "8d8a99", anneau(((a + c) / 2, CY - 3.66, (b + d) / 2), 0.55, 0.12), (a, CY - 4, b), (c, CY - 3.2, d), 0.10, 200))
    P.append(P_("uni", "c9c8d4", fondre(0.1, oeuf((a + 1.5, CY - 3.45, b + 1.3), (0.62, 0.12, 0.42)), boudin((a + 2.0, CY - 3.45, b + 1.45), (a + 4.6, CY - 3.35, b + 2.5), 0.10, 0.15)), (a, CY - 4, b), (c, CY - 3, d), 0.09, 340))
    # le robinet
    x, z = (a + c) / 2, b - 0.8
    r = unir(tour([(CY - 0.1, 0.62), (CY + 0.35, 0.55), (CY + 0.5, 0.30)], (x, 0, z)), chemin([(x, CY, z), (x, CY + 3.0, z), (x, CY + 4.0, z + 0.5), (x, CY + 4.35, z + 1.5), (x, CY + 4.0, z + 2.4), (x, CY + 3.1, z + 2.6)], [0.3, 0.28, 0.27, 0.27, 0.27, 0.30]),
             *[fondre(0.1, boudin((x, CY + 0.9, z), (x + s * 1.1, CY + 1.0, z), 0.15), oeuf((x + s * 1.35, CY + 1.05, z), (0.36, 0.34, 0.34))) for s in (-1, 1)])
    q = solide("uni", "d9b25e", r, (x - 2.0, CY - 0.4, z - 0.9), (x + 2.0, CY + 5.0, z + 3.2), 0.11, 1500)
    P += q[0]
    S += q[1]
    return P, S


def tiroirs():
    """Quatre tiroirs tirés comme des marches."""
    P, S = [], []
    x0, x1 = X0 + 0.7, -23.4
    for k, (h, l) in enumerate(((1.7, 6.6), (3.4, 5.0), (5.1, 3.4), (6.8, 1.8))):
        z = CZ + l
        f = lambda p, h=h, z=z: smax(boite(((x0 + x1) / 2, h - 0.75, (z + CZ) / 2 - 0.5), ((x1 - x0) / 2, 0.75, (z - CZ) / 2 + 0.5), 0.12)(p), -boite(((x0 + x1) / 2, h + 0.6, (z + CZ) / 2 - 0.7), ((x1 - x0) / 2 - 0.28, 0.95, (z - CZ) / 2 + 0.4), 0.10)(p), 0.03)
        P.append(P_("bois", "e6bd86", f, (x0 - 0.3, h - 1.8, CZ - 1.4), (x1 + 0.3, h + 0.3, z + 0.3), 0.15, 900))
        P.append(bloc("uni", "e9f0dc", (x0 - 0.1, h - 1.5, z - 0.05), (x1 + 0.1, h + 0.0, z + 0.22), 0.1, 0.15, 260))
        P.append(P_("uni", OR, boudin(((x0 + x1) / 2 - 0.8, h - 0.75, z + 0.42), ((x0 + x1) / 2 + 0.8, h - 0.75, z + 0.42), 0.13), (x0, h - 1.3, z), (x1, h - 0.2, z + 0.9), 0.09, 160))
        c = ("e98a7c", "f7ecd6", "9cc4dc", "f2c75a")[k]               # des torchons pliés, bien à ras : on y marche
        P.append(bloc("crepi", c, (x0 + 0.3, h - 0.5, CZ - 0.6), (x1 - 0.3, h - 0.05, z - 0.3), 0.18, 0.2, 260))
        S.append(dur((x0, h - 1.5, CZ - 0.6), (x1, h, z + 0.22)))
    return P, S


def etageres():
    P, S = [], []
    for (x0, x1) in ((-28.4, -17.6), (-13.6, -6.2)):
        P.append(bloc("bois", "c98a4c", (x0, EY - 0.6, -Z), (x1, EY, -13.2), 0.15, 0.2, 700))
        S.append(dur((x0, EY - 0.6, -Z), (x1, EY, -13.2)))
        for x in (x0 + 1.2, x1 - 1.2):
            P.append(P_("uni", "5a5a68", unir(boudin((x, EY - 3.4, -Z + 0.2), (x, EY - 0.6, -Z + 0.2), 0.16), boudin((x, EY - 3.2, -Z + 0.2), (x, EY - 0.7, -14.2), 0.14)), (x - 0.5, EY - 4, -Z - 0.3), (x + 0.5, EY - 0.2, -13.4), 0.13, 220))
    return P, S


def bocal_biscuits(r=1.75, h=4.1, plein=2.7):
    """Le bocal, ouvert : on y saute, et on en ressort."""
    dehors = tour([(0, r * 0.82), (0.5, r), (h - 0.8, r), (h - 0.35, r * 0.93), (h, r * 0.98)])
    f = lambda p: smax(dehors(p), -tour([(plein - 0.4, r - 0.2), (h + 0.5, r - 0.2)])(p), 0.04)
    P = [P_("uni", "7db6cf", f, (-r - 0.3, -0.2, -r - 0.3), (r + 0.3, h + 0.3, r + 0.3), 0.11, 1900)]
    P.append(P_("uni", CREME, unir(*[lambda p, y=y: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r - 0.01) - 0.05, np.abs(p[:, 1] - y) - 0.13) for y in (0.75, 3.05)]), (-r - 0.3, 0.3, -r - 0.3), (r + 0.3, 3.5, r + 0.3), 0.09, 700))
    b = boule((0, 1.9, r - 0.02), 0.62)
    P.append(P_("uni", "d99a4e", lambda p: np.maximum(b(p), np.abs(np.linalg.norm(p[:, [0, 2]], axis=1) - r) - 0.09), (-1, 1, r - 0.8), (1, 2.8, r + 0.4), 0.07, 260))
    P.append(P_("uni", "6e4024", unir(*[boule((x, 1.9 + y, math.sqrt(r * r - x * x) + 0.07), 0.10) for (x, y) in ((-0.25, 0.2), (0.2, 0.28), (0.05, -0.1), (0.32, -0.22), (-0.3, -0.25))]), (-1, 1, r - 0.6), (1, 2.8, r + 0.4), 0.05, 200))
    g = np.random.default_rng(4)
    for k in range(9):
        a, q = k * 2.4, (0.0 if k == 0 else 0.55 + 0.5 * (k % 2))
        P.append(P_("uni", ("d99a4e", "c98238", "e6b56a")[k % 3], boite((q * math.cos(a), plein - 0.14 + 0.02 * k, q * math.sin(a)), (0.62, 0.12, 0.62), 0.12, rot(float(g.uniform(-7, 7)), float(g.uniform(0, 90)), float(g.uniform(-7, 7)))), (-r, plein - 1, -r), (r, plein + 0.8, r), 0.10, 130))
    # la collision : le fond, et un anneau
    m = 28
    a = np.arange(m) * 2 * math.pi / m
    S = [maille(tour([(-0.1, r - 0.1), (plein, r - 0.1)]), (-r - 0.3, -0.4, -r - 0.3), (r + 0.3, plein + 0.4, r + 0.3), 0.2, 200)]
    v = np.concatenate([np.column_stack([q * np.cos(a), np.full(m, y), q * np.sin(a)]) for (q, y) in ((r, 0), (r * 0.98, h), (r - 0.2, h), (r - 0.2, plein - 0.3))])
    t = [w for k in range(3) for i in range(m) for w in ([k * m + i, k * m + (i + 1) % m, (k + 1) * m + i], [(k + 1) * m + i, k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m])]
    S.append((v, np.tile(V(0, 1, 0), (len(v), 1)), np.array(t)))
    return P, S


def boite_fer(r, h, c, c2):
    f = tour([(0, r), (h, r)])
    P, S = solide("uni", c, lambda p: f(p) - 0.0, (-r - 0.3, -0.2, -r - 0.3), (r + 0.3, h + 0.2, r + 0.3), 0.12, 520)
    P.append(P_("uni", c2, unir(*[tour([(y - 0.09, r + 0.06), (y + 0.09, r + 0.06)]) for y in (0.14, h - 0.12, h - 0.5)]), (-r - 0.3, -0.1, -r - 0.3), (r + 0.3, h + 0.2, r + 0.3), 0.09, 640))
    return P, [maille(tour([(-0.1, r), (h, r)]), (-r - 0.3, -0.4, -r - 0.3), (r + 0.3, h + 0.3, r + 0.3), 0.24, 160)]


def bouteille(h, r, c, bouchon=SOMBRE):
    f = tour([(0, r * 0.9), (0.2, r), (h * 0.55, r), (h * 0.72, r * 0.42), (h, r * 0.36)])
    P, S = solide("uni", c, f, (-r - 0.2, -0.2, -r - 0.2), (r + 0.2, h + 0.3, r + 0.2), 0.12, 560)
    P.append(P_("bois", bouchon, tour([(h - 0.05, r * 0.38), (h + 0.35, r * 0.42)]), (-r, h - 0.3, -r), (r, h + 0.6, r), 0.09, 120))
    P.append(P_("uni", CREME, lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.05, np.maximum(np.abs(p[:, 1] - h * 0.3) - h * 0.13, np.abs(p[:, 0]) - r * 0.8) - p[:, 2] * 0), (-r - 0.2, 0, 0), (r + 0.2, h * 0.6, r + 0.2), 0.08, 200))
    return P, S


def cuisiniere():
    """La cuisinière en émail, ses boutons, et derrière les plaques, un rang de casseroles."""
    P, S = [], []
    x0, x1 = -2.1, CX - 0.15
    P.append(bloc("uni", "f7ecd6", (x0, 0.8, -Z), (x1, CY - 0.45, CZ - 0.25), 0.3, 0.28, 900))
    P.append(bloc("uni", "5f86c8", (x0 - 0.05, CY - 1.7, CZ - 0.4), (x1 + 0.05, CY - 0.35, CZ + 0.02), 0.2, 0.2, 420))
    P.append(bloc("uni", "4a4a58", (x0 + 0.9, CY - 0.12, -15.6), (11.3, CY + 0.035, CZ - 0.18), 0.05, 0.16, 420))
    for (a, b) in ((-1.3, 5.3), (6.1, 13.2)):                      # les portes des fours
        P.append(bloc("uni", "e6d6bd", (a, 1.4, CZ - 0.4), (b, CY - 2.1, CZ - 0.05), 0.25, 0.2, 420))
        P.append(bloc("verre", "ffb45c", (a + 1.2, 2.2, CZ - 0.2), (b - 1.2, CY - 3.9, CZ + 0.03), 0.2, 0.2, 260))
        P.append(P_("uni", "c9c8d4", boudin((a + 0.8, CY - 2.7, CZ + 0.25), (b - 0.8, CY - 2.7, CZ + 0.25), 0.15), (a, CY - 3.2, CZ - 0.2), (b, CY - 2.2, CZ + 0.7), 0.12, 160))
    for x in (-0.6, 1.9, 4.4, 6.9, 9.4, 11.9):
        P.append(P_("uni", CREME, fondre(0.05, lambda p, x=x: np.maximum(np.hypot(p[:, 0] - x, p[:, 1] - CY + 1.05) - 0.40, np.abs(p[:, 2] - CZ - 0.1) - 0.16), boite((x, CY - 1.05, CZ + 0.3), (0.09, 0.36, 0.1), 0.05)), (x - 0.8, CY - 1.8, CZ - 0.3), (x + 0.8, CY - 0.4, CZ + 0.8), 0.08, 220))
    # les casseroles du fond : le mur du passage
    for (x, r, h, c) in ((0.0, 1.25, 2.6, "c4553d"), (3.0, 1.45, 3.4, CUIVRE), (6.1, 1.3, 2.4, "5f9c8a"), (9.0, 1.4, 3.0, "e0a838")):
        q = marmite(r, h, c)
        P += [k.place((x, CY, -15.35)) for k in q[0]]
        S += [(v + V(x, CY, -15.35), n, t) for (v, n, t) in q[1]]
    return P, S


def marmite(r, h, c):
    f = unir(tour([(0, r * 0.93), (0.25, r), (h - 0.35, r), (h - 0.2, r + 0.12), (h - 0.05, r + 0.12)]), *[anneau((s * (r + 0.05), h * 0.62, 0), 0.34, 0.10, rot(90, 0, 0)) for s in (-1, 1)])
    P, S = solide("uni", c, f, (-r - 0.8, -0.2, -r - 0.4), (r + 0.8, h + 0.3, r + 0.4), 0.12, 760)
    P.append(P_("uni", CREME, unir(tour([(h - 0.05, r + 0.05), (h + 0.18, r * 0.75), (h + 0.42, 0.22)]), boule((0, h + 0.62, 0), 0.25)), (-r - 0.3, h - 0.3, -r - 0.3), (r + 0.3, h + 1.1, r + 0.3), 0.10, 420))
    return P, [maille(unir(tour([(-0.1, r), (h, r)]), tour([(h - 0.1, r * 0.9), (h + 0.4, 0.3)]), boule((0, h + 0.62, 0), 0.25)), (-r - 0.4, -0.4, -r - 0.4), (r + 0.4, h + 1.2, r + 0.4), 0.22, 260)]


def bouilloire(c="c4553d"):
    """Ronde, avec son bec qui souffle vers le haut."""
    corps = fondre(0.3, oeuf((0, 1.35, 0), (1.75, 1.45, 1.6)), tour([(0, 1.3), (0.4, 1.5)]))
    bec = chemin([(0, 1.3, 1.2), (0, 1.7, 2.0), (0, 2.5, 2.5), (0, 2.9, 2.6)], [0.42, 0.34, 0.26, 0.28])
    f = lambda p: smax(fondre(0.2, corps, bec)(p), -boudin((0, 2.6, 2.55), (0, 3.6, 2.7), 0.17)(p), 0.03)
    P, S = solide("uni", c, f, (-2.0, -0.2, -1.9), (2.0, 3.4, 3.2), 0.11, 1700)
    P.append(P_("uni", CREME, unir(tour([(2.62, 0.75), (2.85, 0.62), (3.0, 0.2)]), boule((0, 3.12, 0), 0.24)), (-1, 2.4, -1), (1, 3.6, 1), 0.08, 300))
    P.append(P_("bois", SOMBRE, chemin([(0, 2.4, -1.2), (0, 3.6, -1.1), (0, 4.2, 0.0), (0, 3.6, 1.0), (0, 2.5, 1.2)], [0.13, 0.15, 0.2, 0.15, 0.13]), (-0.5, 2.0, -1.7), (0.5, 4.7, 1.7), 0.10, 420))
    return P, S


def hotte():
    """La hotte : un large rebord où l'on marche, et son conduit."""
    x0, x1, y, z = HOTTE
    m = (x0 + x1) / 2
    corps = fondre(0.9, boite((m, y - 0.65, (z - Z) / 2), ((x1 - x0) / 2, 0.65, (z + Z) / 2), 0.2), boite((m, y + 4.6, -15.7), (1.9, 6.0, 1.3), 0.4))
    f = lambda p: smax(corps(p), -boite((m, y - 1.6, (z - Z) / 2), ((x1 - x0) / 2 - 0.6, 1.0, (z + Z) / 2 - 0.6), 0.2)(p), 0.05)
    P, S = solide("crepi", "f0c49a", f, (x0 - 0.4, y - 1.8, -Z - 0.4), (x1 + 0.4, H, z + 0.4), 0.2, 1700, 0.3)
    P.append(bloc("uni", CUIVRE, (x0 - 0.16, y - 0.95, -Z), (x1 + 0.16, y - 0.40, z + 0.16), 0.12, 0.16, 520))
    for x in np.arange(x0 + 0.9, x1 - 0.5, 1.5):               # des ustensiles pendus au rebord
        P.append(P_("uni", "c9c8d4", unir(boudin((x, y - 1.3, z - 0.15), (x, y - 3.4, z - 0.15), 0.07), oeuf((x, y - 3.9, z - 0.15), (0.38, 0.5, 0.16))), (x - 0.6, y - 4.7, z - 0.6), (x + 0.6, y - 1.0, z + 0.3), 0.09, 160))
    return P, S


def beurre():
    P, S = solide("uni", "f7dd7a", boite((0, 0.85, 0), (1.35, 0.7, 0.95), 0.18), (-1.7, -0.1, -1.3), (1.7, 1.8, 1.3), 0.12, 420)
    P.append(P_("uni", "fbf6e8", tour([(0, 1.7), (0.12, 1.95), (0.22, 1.9)], zplat=0.75), (-2.2, -0.2, -2), (2.2, 0.5, 2), 0.09, 420))
    return P, [dur((-1.35, -0.1, -0.95), (1.35, 1.55, 0.95))]


def planche():
    """Une planche à découper, un gros couteau planté, une miche."""
    P = [bloc("bois", "b9773f", (-2.6, 0.0, -1.9), (2.6, 0.35, 1.9), 0.16, 0.16, 420)]
    P.append(P_("uni", "d99a4e", fondre(0.2, oeuf((-0.7, 1.05, -0.3), (1.5, 0.95, 1.05)), oeuf((-0.7, 1.35, -0.3), (1.0, 0.85, 0.8))), (-2.6, 0, -1.8), (1.3, 2.6, 1.2), 0.13, 520))
    P.append(P_("uni", "f2d6a0", unir(*[boudin((-1.5 + 0.6 * k, 1.95 - 0.08 * abs(k - 1.2), -0.8), (-1.2 + 0.6 * k, 1.95 - 0.08 * abs(k - 1.2), 0.2), 0.09) for k in range(4)]), (-2.2, 1.4, -1.4), (1.2, 2.5, 0.8), 0.08, 260))
    P.append(P_("uni", "c9c8d4", boite((1.9, 1.9, 0.2), (0.05, 1.7, 0.55), 0.05, rot(0, 0, 8)), (1.0, 0, -0.8), (2.8, 3.9, 1.2), 0.08, 260))
    P.append(P_("bois", SOMBRE, boudin((1.66, 3.7, 0.2), (1.42, 5.2, 0.2), 0.24, 0.28), (0.8, 3.2, -0.4), (2.2, 5.8, 0.8), 0.11, 220))
    return P, [dur((-2.6, -0.1, -1.9), (2.6, 0.35, 1.9)), maille(oeuf((-0.7, 0.95, -0.3), (1.5, 1.15, 1.05)), (-2.6, -0.4, -1.8), (1.3, 2.6, 1.2), 0.25, 160), dur((1.6, 0, -0.35), (2.1, 5.0, 0.75))]


def plateau_pendu(l):
    """Un plateau de balance, au bout de ses trois chaînes ; l'axe est en haut, à l metres au-dessus."""
    f = tour([(-l, 1.35), (-l + 0.12, 1.6), (-l + 0.3, 1.62)])
    P = [P_("uni", "d9b25e", lambda p: smax(f(p), -tour([(-l + 0.2, 1.42), (-l + 0.6, 1.44)])(p), 0.03), (-1.9, -l - 0.2, -1.9), (1.9, -l + 0.6, 1.9), 0.09, 760)]
    for a in (0.5, 2.6, 4.7):
        P.append(P_("uni", "8d8a99", boudin((1.5 * math.cos(a), -l + 0.25, 1.5 * math.sin(a)), (0, -l + 5.0, 0), 0.06), (-1.8, -l, -1.8), (1.8, -l + 5.4, 1.8), 0.12, 120))
    P.append(P_("uni", "8d8a99", unir(boudin((0, -l + 5.0, 0), (0, 0, 0), 0.07), boule((0, -l + 5.0, 0), 0.24), boule((0, 0, 0), 0.4)), (-0.7, -l + 4.5, -0.7), (0.7, 0.7, 0.7), 0.13, 220))
    m = 20
    a = np.arange(m) * 2 * math.pi / m
    v = np.concatenate([[[0, -l + 0.2, 0]], np.column_stack([1.5 * np.cos(a), np.full(m, -l + 0.2), 1.5 * np.sin(a)]), np.column_stack([1.35 * np.cos(a), np.full(m, -l - 0.05), 1.35 * np.sin(a)])])
    t = [w for i in range(m) for w in ([0, 1 + (i + 1) % m, 1 + i], [1 + i, 1 + (i + 1) % m, 1 + m + i], [1 + m + i, 1 + (i + 1) % m, 1 + m + (i + 1) % m])]
    return P, [(v, np.tile(V(0, 1, 0), (len(v), 1)), np.array(t))]


def grande_table():
    r = TABLE[2]
    P = [P_("bois", "b9773f", unir(tour([(0, 2.6), (0.5, 2.2), (1.4, 0.9), (CY - 1.6, 0.8), (CY - 0.7, 2.6)])), (-3, -0.2, -3), (3, CY, 3), 0.2, 900)]
    P.append(P_("uni", "f7ecd6", lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r + 0.02 - 0.16 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 22) * np.clip((CY - 0.3 - p[:, 1]) * 0.8, 0, 1)) - 0.16, np.maximum(p[:, 1] - CY + 0.05, CY - 2.4 - p[:, 1])), (-r - 0.6, CY - 2.7, -r - 0.6), (r + 0.6, CY + 0.2, r + 0.6), 0.14, 5200))
    P.append(P_("uni", "f7ecd6", tour([(CY - 0.35, r), (CY, r - 0.04)]), (-r - 0.3, CY - 0.6, -r - 0.3), (r + 0.3, CY + 0.2, r + 0.3), 0.18, 900))
    P.append(P_("uni", "e2564a", lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r + 0.8) - 0.16, np.abs(p[:, 1] - CY) - 0.03), (-r, CY - 0.2, -r), (r, CY + 0.2, r), 0.11, 1100))
    f = tour([(0, 1.6), (1.2, 0.9), (CY - 1.6, 0.8), (CY - 0.8, 2.4)])
    m = 40
    a = np.arange(m) * 2 * math.pi / m
    v = np.concatenate([[[0, CY, 0], [0, CY - 0.5, 0]], np.column_stack([r * np.cos(a), np.full(m, CY), r * np.sin(a)]), np.column_stack([r * np.cos(a), np.full(m, CY - 0.5), r * np.sin(a)])])
    t = [w for i in range(m) for w in ([0, 2 + (i + 1) % m, 2 + i], [1, 2 + m + i, 2 + m + (i + 1) % m], [2 + i, 2 + (i + 1) % m, 2 + m + i], [2 + m + i, 2 + (i + 1) % m, 2 + m + (i + 1) % m])]
    return P, [maille(f, (-3, -0.4, -3), (3, CY - 0.3, 3), 0.4, 300), (v, np.tile(V(0, 1, 0), (len(v), 1)), np.array(t))]


ETAGES = ((4.0, 1.7), (3.0, 3.4), (2.0, 5.1))


def gateau():
    """La pièce montée : trois étages, de la crème, des cerises."""
    P, S = [], []
    y0 = 0.0
    for k, (r, h) in enumerate(ETAGES):
        P.append(P_("uni", ("f3c3cf", "fbe9c8", "c98a5a")[k], tour([(y0, r), (h - 0.12, r), (h, r - 0.12)]), (-r - 0.3, y0 - 0.3, -r - 0.3), (r + 0.3, h + 0.3, r + 0.3), 0.15, 760))
        coul = lambda p, r=r, h=h, k=k: np.maximum(np.hypot(p[:, 0], p[:, 2]) - r - 0.09, np.maximum(p[:, 1] - h - 0.03, h - 0.45 - 0.24 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * (13 - 3 * k) + k) - p[:, 1])) - 0.02
        P.append(P_("uni", "fffaf0", coul, (-r - 0.4, h - 1.0, -r - 0.4), (r + 0.4, h + 0.3, r + 0.4), 0.11, 1500))
        n = int(r * 4)
        P.append(P_("uni", "fffaf0", unir(*[oeuf((r * math.cos(6.2832 * i / n), y0 + 0.13, r * math.sin(6.2832 * i / n)), (0.24, 0.20, 0.24)) for i in range(n)]), (-r - 0.5, y0 - 0.2, -r - 0.5), (r + 0.5, y0 + 0.5, r + 0.5), 0.12, 900))
        S.append(maille(tour([(y0 - 0.1, r), (h, r)]), (-r - 0.5, y0 - 0.5, -r - 0.5), (r + 0.5, h + 0.5, r + 0.5), 0.3, 260))
        y0 = h
    for (r, y, n) in ((3.5, 1.7, 5), (2.5, 3.4, 4)):
        for i in range(n):
            a = 6.2832 * (i + 0.5) / n
            c = (r * math.cos(a) * 0.96, y, r * math.sin(a) * 0.96)
            P.append(P_("uni", "fffaf0", tour([(-0.05, 0.36), (0.12, 0.32), (0.3, 0.12)], c), (c[0] - 0.6, y - 0.2, c[2] - 0.6), (c[0] + 0.6, y + 0.6, c[2] + 0.6), 0.08, 100))
            P.append(P_("uni", "d8324a", boule((c[0], y + 0.42, c[2]), 0.23), (c[0] - 0.5, y, c[2] - 0.5), (c[0] + 0.5, y + 0.9, c[2] + 0.5), 0.07, 100))
    return P, S


def tasse(c="5fae9c"):
    f = lambda p: smax(tour([(0, 0.7), (0.3, 1.0), (1.5, 1.25)])(p), -tour([(1.25, 1.1), (2.0, 1.2)])(p), 0.04)
    P, S = solide("uni", c, unir(f, anneau((1.45, 0.85, 0), 0.40, 0.12, rot(90, 0, 0))), (-1.5, -0.2, -1.5), (2.2, 1.8, 1.5), 0.10, 640)
    P.append(P_("uni", "8a5233", tour([(1.15, 1.08), (1.3, 1.1)]), (-1.4, 1.0, -1.4), (1.4, 1.5, 1.4), 0.12, 160))
    P.append(P_("uni", "fbf6e8", tour([(0, 1.3), (0.12, 1.7), (0.2, 1.65)]), (-2, -0.2, -2), (2, 0.5, 2), 0.10, 360))
    return P, S


# ------------------------------------------------------------------------------------------------ par terre
def chat():
    """Le chat, roulé en boule sur son coussin. (le corps se soulève doucement : il respire)"""
    corps = fondre(0.9, oeuf((0.2, 1.6, 0), (3.7, 2.2, 3.0)), oeuf((-1.6, 1.5, 0.6), (2.0, 1.8, 2.1)), oeuf((2.2, 1.5, 0.5), (1.9, 1.9, 2.2)))
    tete = fondre(0.25, oeuf((-2.5, 1.55, 2.6), (1.5, 1.25, 1.25)), oeuf((-2.9, 1.15, 3.55), (0.62, 0.45, 0.42)),
                  *[lambda p, s=s: np.maximum(tour([(0, 0.55), (0.55, 0.36), (1.05, 0.06)], zplat=0.6)((p - V(-2.5 + s * 0.85, 2.3, 2.35)) @ rot(0, 0, -s * 16)), -9) for s in (-1, 1)])
    queue = chemin([(3.2, 0.8, -1.2), (3.9, 0.75, 0.8), (3.2, 0.7, 2.6), (1.4, 0.65, 3.5), (-0.4, 0.65, 3.6)], [0.75, 0.68, 0.62, 0.55, 0.42])
    pattes = unir(boudin((-0.9, 0.5, 3.0), (-1.9, 0.45, 4.0), 0.55, 0.5), boudin((-3.6, 0.5, 2.6), (-3.5, 0.45, 3.9), 0.5, 0.46))
    tout = fondre(0.35, corps, tete, queue, pattes)
    lo, hi = (-5.2, -0.3, -3.6), (5.4, 4.6, 5.2)
    P = [P_("crepi", "e8975a", tout, lo, hi, 0.17, 5200)]
    P.append(P_("crepi", "c9743c", unir(*[lambda p, x=x: np.maximum(np.abs(p[:, 0] - x - 0.35 * np.sin(p[:, 2] * 0.9)) - 0.26, np.maximum(tout(p) - 0.045, 1.9 - p[:, 1])) for x in (-0.6, 0.8, 2.2, 3.4)]), lo, hi, 0.13, 1500))
    P.append(P_("crepi", "fff3e0", unir(oeuf((-2.9, 1.12, 3.66), (0.56, 0.38, 0.40)), oeuf((-2.0, 0.44, 4.12), (0.5, 0.42, 0.42)), oeuf((-3.5, 0.44, 4.0), (0.48, 0.42, 0.42)), oeuf((-0.5, 0.66, 3.6), (0.5, 0.45, 0.45))), lo, hi, 0.10, 700))
    P.append(P_("uni", "e2657a", oeuf((-2.93, 1.32, 4.05), (0.16, 0.11, 0.08)), (-3.3, 1.0, 3.7), (-2.5, 1.7, 4.3), 0.04, 100))
    yeux = [chemin([(-2.9 + s * 0.62 + d, 1.72 - 0.10 * (1 - (d / 0.3) ** 2), 3.72 - 0.20 * abs(s * 0.62 + d)) for d in (-0.3, -0.15, 0, 0.15, 0.3)], [0.05] * 5) for s in (-1, 1)]
    P.append(P_("uni", "4a3b3b", unir(*yeux), (-4.2, 1.3, 3.0), (-1.6, 2.1, 4.2), 0.045, 400))
    P.append(P_("uni", "fff8e8", unir(*[boudin((-2.9 + s * 0.45, 1.1 + 0.02 * k, 3.95), (-2.9 + s * 1.7, 1.0 + 0.22 * k, 3.7), 0.025) for s in (-1, 1) for k in (-1, 0, 1)]), (-5, 0.5, 3.3), (-1, 1.7, 4.3), 0.05, 400))
    return P, [maille(tout, lo, hi, 0.34, 1500)]


def coussin():
    f = tour([(0, 5.3), (0.35, 5.9), (0.7, 5.3)], zplat=0.86)
    P, S = solide("crepi", "5f86c8", f, (-6.3, -0.2, -5.6), (6.3, 1.1, 5.6), 0.2, 1300, 0.4)
    P.append(P_("crepi", CREME, lambda p: np.maximum(np.abs(f(p)) - 0.16, np.abs(p[:, 1] - 0.36) - 0.15), (-6.5, 0, -5.7), (6.5, 0.8, 5.7), 0.13, 1600))
    return P, S


def balai():
    a, b = (0, 1.8, 0), (0, 15.0, -3.6)
    P = [P_("bois", "c98a4c", boudin(a, b, 0.24), (-0.6, 1.2, -4.2), (0.6, 15.6, 0.6), 0.16, 400), P_("bois", "e6bd66", tour([(0, 1.7), (1.4, 1.2), (2.3, 0.4)], plis=22, creux=0.06, zplat=0.5), (-2, -0.2, -1.2), (2, 2.7, 1.2), 0.12, 1300),
         P_("uni", "c4553d", tour([(1.3, 1.28), (1.6, 1.12)], zplat=0.52), (-1.6, 1.0, -1), (1.6, 1.9, 1), 0.09, 260)]
    return P, [maille(unir(boudin(a, b, 0.24), tour([(0, 1.7), (1.4, 1.2), (2.3, 0.4)], zplat=0.5)), (-2, -0.3, -4.2), (2, 15.6, 1.2), 0.3, 420)]


def pomme(c="d8433a", r=1.3):
    f = lambda p: smax(oeuf((0, r * 0.92, 0), (r, r * 0.92, r))(p), -oeuf((0, r * 1.95, 0), (r * 0.42, r * 0.32, r * 0.42))(p), 0.25)
    P, S = solide("uni", c, f, (-r - 0.2, -0.2, -r - 0.2), (r + 0.2, 2 * r + 0.3, r + 0.2), 0.12, 560)
    P.append(P_("bois", SOMBRE, boudin((0, r * 1.6, 0), (0.12, r * 2.2, 0), 0.07, 0.09), (-0.4, r * 1.4, -0.4), (0.5, r * 2.5, 0.4), 0.06, 100))
    P.append(P_("uni", "6cb04a", oeuf((0.42, r * 2.05, 0), (0.42, 0.06, 0.2), rot(0, 0, 20)), (-0.2, r * 1.7, -0.5), (1.2, r * 2.5, 0.5), 0.05, 120))
    return P, S


def cuisine():
    N = Niveau()
    P, S, F = piece()
    N.bati("piece", P, S, (0, 0, 0), 0)
    N.bati("fins", [], F, (0, 0, 0), 0, fin=1)
    for (n, m, p, a) in (("meuble", meuble(), (0, 0, 0), 0), ("tiroirs", tiroirs(), (0, 0, 0), 0), ("etageres", etageres(), (0, 0, 0), 0), ("cuisiniere", cuisiniere(), (0, 0, 0), 0), ("hotte", hotte(), (0, 0, 0), 0),
                         ("bouilloire", bouilloire(), (VAPEUR[0], CY, VAPEUR[1] - 2.6), 0), ("bocal", bocal_biscuits(), (-25.6, EY, -15.05), 0), ("fer1", boite_fer(1.25, 1.5, "e2564a", "f7ecd6"), (-20.0, EY, -15.1), 0),
                         ("fer2", boite_fer(1.25, 3.0, "f2c75a", "5fae9c"), (-22.6, EY, -15.1), 0), ("huile", bouteille(4.4, 0.85, "8fae4a"), (-7.4, EY, -15.7), 0), ("sirop", bouteille(3.6, 0.8, "b0486a"), (-12.4, EY, -15.8), 20),
                         ("beurre", beurre(), (-5.9, CY, -12.0), 0), ("planche", planche(), (-25.4, CY, -14.2), 8), ("table", grande_table(), (TABLE[0], 0, TABLE[1]), 0), ("gateau", gateau(), (TABLE[0], CY, TABLE[1]), 0),
                         ("tasse", tasse(), (TABLE[0] - 2.6, CY, TABLE[1] + 4.3), 200), ("coussin", coussin(), (-14.0, 0, 5.5), 0), ("balai", balai(), (15.4, 0, -10.6), -4), ("pomme1", pomme(), (6.0, 0, 10.5), 0), ("pomme2", pomme("e0a838", 1.15), (8.9, 0, 11.6), 80),
                         ("sac1", gros(M.sac(), 5.2), (31.0, 0, 11.5), 0), ("sac2", gros(M.sac("e6d3a8"), 4.4), (26.6, 0, 13.6), 40), ("tabouret", vrai(gros(M.tabouret(), 9.0)), (21.5, 0, 2.6), 0), ("tonneau", gros(tonneau(), 5.5), (-26.4, 0, 12.6), 0),
                         ("fenetre1", gros(B_fenetre(), 5.0), (X1 - 0.2, 9.0, 3.5), -90), ("fenetre2", gros(B_fenetre(), 5.0), (X0 + 0.2, 9.0, 4.0), 90)):
        N.bati(n, *m, p, a)
    N.bati("cube", *pays.cube(), (-1.6, 0, 9.4), 20)                                      # un morceau de sucre tombé par terre : on s'y assoit
    for (x, z) in ((8.0, 6.0), (TABLE[0], TABLE[1])):
        N.bati("lampe", *[gros(M.suspension(1.3, "e98a7c"), 5.0)[0], []], (x, H, z), 0)
    N.bati("chat", *chat(), (-14.0, 0.45, 5.5), 0, mobile=dict(type="va", vers=[0, 0.16, 0], duree=4.2))
    l = 15.0
    ax = (CX + TABLE[0] - 5.6) / 2
    N.bati("plateau", *plateau_pendu(l), (ax, CY + l, -12.0), 0, mobile=dict(type="pendule", angle=9.5, duree=6.4))
    # la petite porte des souris
    q = gros(B.porte(bois="c4553d") if isinstance(B.porte(), tuple) else (B.porte(bois="c4553d")[:-1], []), 0.92)
    N.bati("souris", q[0], [], (X0 + 0.1, 0, 10.6 - 4.0), 90)

    O = []

    def ob(genre, x, y, z, **k):
        O.append(dict(genre=genre, pos=[round(float(x), 3), round(float(y), 3), round(float(z), 3)], **k))
    ob("sortie", 2.0, 0, 14.6, vers="maison_cave")
    ob("grillepain", GRILLE[0], CY, GRILLE[1], force=23.2)
    for k, x in enumerate(PLAQUES):
        ob("plaque", x, CY + 0.03, -11.75, r=1.62, duree=5.4, phase=[0.0, 0.40, 0.75][k])
    ob("appel", -3.25, CY, -11.8, cle="bouilloire", duree=15.0, motif="feu")
    ob("vapeur", VAPEUR[0], CY, VAPEUR[1], appel="bouilloire", haut=11.6, r=1.35, bec=2.9, toujours="eclat:cuisine:1", vue=[4.0, 14.0, 6.0, 8.0, 13.0, -13.0], dit="La bouilloire ne s'arrête plus de chanter : la vapeur reste")
    ob("eclat", -25.6, EY + 2.7 + 1.35, -15.05, id=0, nom="Le bocal à biscuits")
    ob("eclat", 3.0, HOTTE[2] + 1.35, -12.3, id=1, nom="Tout en haut de la hotte")
    ob("don", TABLE[0], CY + ETAGES[2][1], TABLE[1], don="biscuit")
    ob("curieux", -16.9, 0.5, 11.4, texte=["Un chat grand comme une maison. Il ronronne, et les casseroles tremblent un peu.", "On va le laisser dormir. Marche sur la pointe des pieds."], portee=4.0)
    ob("curieux", 2.6, CY, -9.9, texte=["Les plaques rougissent chacune à leur tour. Quand elle tremblote, c'est qu'elle va chauffer !"], portee=2.2)
    ob("porte", X0 + 0.35, 0, 6.6, nu=True, angle=90, texte="« C'est pour quoi ? » dit une toute petite voix. « On a déjà du fromage, merci ! »")
    for (x, y, z) in ((-26.3, 2.4, -4.2), (-26.3, 4.1, -5.8), (-26.3, 5.8, -7.4), (-26.3, 7.5, -8.9), (-22.0, CY + 0.7, -10.5), (-17.2, CY + 0.7, -10.5), (-13.0, CY + 0.7, -10.5), (-10.0, CY + 6.0, -11.5), (-10.0, CY + 8.0, -11.5), (-9.6, EY + 0.7, -14.4),
                      (-15.6, EY + 1.9, -14.6), (-18.4, EY + 0.7, -14.5), (-22.6, EY + 3.7, -15.1), (2.35, CY + 0.7, -11.5), (7.05, CY + 0.7, -11.5), (11.6, CY + 0.7, -11.5), (9.6, HOTTE[2] + 0.7, -12.2), (6.0, HOTTE[2] + 0.7, -12.2),
                      (TABLE[0] - 5.0, CY + 0.7, TABLE[1]), (TABLE[0], CY + 0.7, TABLE[1] + 5.0), (TABLE[0] + 3.4, CY + 2.4, TABLE[1]), (TABLE[0], CY + 4.1, TABLE[1] + 2.5), (6.0, 0.7, -4.0), (12.0, 0.7, 2.0), (-4.0, 0.7, 3.0)):
        ob("goutte", x, y, z)
    for (x, z) in ((-19.4, -14.6), (-15.0, -12.2)):
        ob("goutte", x, CY - 2.6, z)
    for (x, y, z, e) in ((-4.0, 0.1, 0.5, "rouge"), (12.5, 0.1, 6.0, "vert"), (-23.0, CY + 0.1, -11.5, "orange"), (TABLE[0] + 0.6, CY + 0.1, TABLE[1] + 5.0, "violet")):
        ob("tache", x, y, z, encre=e)
    ob("lumiere", TABLE[0], H - 9.0, TABLE[1], couleur="ffd9a0", portee=26.0, force=1.6)
    ob("lumiere", 2.0, 4.0, -5.0, couleur="ff9a4a", portee=16.0, force=1.8)
    ch = dict(tiroirs=[[-26.3, h, CZ + l - 0.8] for (h, l) in ((1.7, 6.6), (3.4, 5.0), (5.1, 3.4), (6.8, 1.8))] + [[-24.0, CY, -10.6]], etagere=[[-10.0, EY, -14.5], [-12.6, EY, -14.4], [-18.6, EY, -14.4], [-20.0, EY + 1.5, -15.1], [-22.6, EY + 3.0, -15.1], [-25.6, EY + 2.7, -15.05]],
              plaques=[[-2.1, CY, -11.5], [2.35, CY, -11.5], [7.05, CY, -11.5], [11.7, CY, -11.5]], hotte=[[9.4, HOTTE[2], -12.2], [3.0, HOTTE[2], -12.3]], beurre=[[-5.9, CY + 1.55, -12.0]],
              plateau=[[13.2, CY, -12.0], [ax, CY + 0.2, -12.0], [TABLE[0] - 5.0, CY, -11.0]], gateau=[[TABLE[0] - 3.5, CY + 1.7, TABLE[1]], [TABLE[0] - 2.5, CY + 3.4, TABLE[1]], [TABLE[0] - 1.4, CY + 5.1, TABLE[1]]])
    (a, b, c, d) = EVIER
    infos = dict(titre="La Cuisine géante", arrivee=[2.0, 0.3, 10.8], angle=180, fond=-20, rayon=120, rayon_eclat=24, musique="cuisine", ambiance="cuisine", poupee=True, retour="maison_cave", maillages=[], herbes=[], eaux=[[a, b, c, d, CY - 0.55]],
                 objets=O, eclats=2, chemins=ch, batis=N.batis, taille=N.n)
    infos["carte"] = [XC - A - 2, -A - 2, XC + A + 2, A + 2]
    open(os.path.join(SORTIE, "cuisine.bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    perles.semer("cuisine", infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, "cuisine.json"), "w"), ensure_ascii=False)
    print("cuisine : %d bâtis, %dk triangles, %d objets, %.1f Mo" % (len(N.batis), sum(s["nt"] for b in N.batis for s in b["surfaces"]) // 1000, len(O), N.n / 1e6))


def B_fenetre():
    q = B.fenetre(volets=False, fleurs=False)
    return (q if isinstance(q, list) else q[0]), []


if __name__ == "__main__":
    cuisine()
