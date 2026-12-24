#!/usr/bin/env python3
"""
La Nuit étoilée, un tableau caché (à l'observatoire de la Vallée). Des îles dans un ciel peint, en spirale autour de la lune, et cinq
constellations qu'on relie en se balançant au compas. Le plan : docs/nuit.md. Le jeu : scripts/objets_nuit.gd et scripts/nuit.gd

    python3 outils/nuit.py   # puis : godot --headless --path jeu -s outils/lods.gd -- nuit
"""
import json
import math
import os
import zlib

import numpy as np

import bati as B
import bourg as BG
import perles
from bati import maille, smax
from bourg import SORTIE, Niveau, P_, banc
from pays import solide
from sculpture import V, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

HERBE, HERBE2, ROCHE = "3f78b8", "3a94a4", "6670b0"
H = lambda s: [int(s[i:i + 2], 16) for i in (0, 2, 4)]


# ------------------------------------------------------------------------------------------------ le plan : une spirale autour de la lune
A = V(0, 0, 0)                          # l'arrivée
A2 = V(5.8, 1.0, -9.2)                  # d'où part le Moulin
def dirh(deg): return V(math.cos(math.radians(deg)), 0, math.sin(math.radians(deg)))
U0 = dirh(-20)                          # vers l'est
B0 = A2 + U0 * 21.5 + V(0, 3.0, 0)
C = V(45.0, 14.0, -39.0)                # la rive de la rivière de lait
U1 = dirh(-112)                         # au-dessus de la rivière, vers le nord
D = V(4.0, 20.0, -101.0)                # l'île du Chat
U2 = dirh(180)                          # vers l'ouest
E = D + U2 * 34.5 + V(0, 3.0, 0)
U3 = dirh(99)                           # vers le sud
F = E + U3 * 60.0 + V(0, 1.0, 0)        # le nid
LUNE = V(-4.0, 46.0, -53.0)
R_L, R_I, O_I = 13.0, 10.6, 5.2         # la lune : le grand rond, le rond qu'on lui retire, et de combien il est remonté
FOND_L = O_I - R_I                      # le creux de la lune, sous son milieu
U4 = V(1.0, 0, 0)
ILES = dict(arrivee=(A, 6.8), bord=(A2, 2.7), moulin=(B0, 3.8), rive=(C, 7.4), chat=(D, 6.4), queue=(E, 4.6), nid=(F, 5.2))

# les constellations : (a, b) le long de u et vers le haut, depuis « o » (le bord d'où l'on part)
CONST = [
    dict(nom="moulin", o=A2, u=U0, etoiles=[(6.2, 6.4), (10.6, 10.6), (6.2, 14.8), (15.0, 14.8), (15.0, 6.4)], traits=[(0, 1), (1, 2), (1, 3), (1, 4)], cadre=(-3.5, 23.5), recul=19.0, haut=8.6, mouchette=2,
         dessin=[[(9.4, 9.0), (8.2, 0.2), (13.0, 0.2), (11.8, 9.0)], [(9.0, 9.6), (10.6, 12.4), (12.2, 9.6), (9.0, 9.6)], [(6.2, 6.4), (5.0, 8.0), (9.6, 11.2)], [(6.2, 14.8), (7.8, 16.0), (11.2, 11.6)], [(15.0, 14.8), (16.2, 13.2), (11.6, 10.0)],
                 [(15.0, 6.4), (13.4, 5.2), (10.0, 9.8)], [(10.6, 0.2), (10.6, 2.2)]]),
    dict(nom="bateau", o=C, u=U1, etoiles=[(9.6, 7.4), (27.4, 12.6), (16.0, 19.8)], traits=[], cadre=(-4.0, 33.0), recul=20.0, haut=9.0, mouchette=1,
         rails=[[(9.6, 7.4), (12.2, 5.6), (16.0, 5.0), (21.0, 5.0), (24.8, 5.8), (28.0, 8.0)], [(27.4, 12.6), (24.6, 15.0), (21.0, 18.2), (18.4, 21.2)], [(16.0, 19.8), (13.6, 16.8), (11.2, 14.0), (9.2, 11.8)]],
         dessin=[[(18.4, 21.2), (18.4, 5.0)], [(27.4, 12.6), (9.2, 11.8)], [(9.6, 7.4), (28.0, 8.0)], [(18.4, 21.2), (21.6, 22.2), (18.4, 23.2), (18.4, 21.2)], [(8.0, 3.2), (11, 4.0), (14, 3.2), (17, 4.0), (20, 3.2), (23, 4.0), (26, 3.2), (29, 4.0)]]),
    dict(nom="chat", o=D, u=U2, etoiles=[(6.8, 12.4), (10.2, 6.7), (17.4, 7.9), (24.4, 7.0), (29.4, 10.6)], traits=[(0, 1), (1, 2), (2, 3), (3, 4)], cadre=(-4.5, 39.0), recul=20.0, haut=7.4, mouchette=2, cligne=(3.0, 1.7),
         dessin=[[(6.8, 12.4), (5.4, 14.0), (4.0, 13.0), (4.8, 11.6)], [(10.2, 6.7), (9.2, 3.4), (9.6, 0.4), (11.2, 0.4), (12.0, 3.8), (17.4, 4.6), (23.6, 3.8), (24.0, 0.4), (25.6, 0.4), (26.4, 3.6), (27.0, 5.4)],
                 [(24.4, 7.0), (25.2, 9.4), (26.2, 12.6), (28.0, 11.2), (30.6, 11.2), (32.2, 12.6), (33.0, 9.4), (32.0, 6.8), (29.4, 5.4), (27.0, 5.4)], [(27.2, 9.0), (28.0, 8.6), (28.6, 9.0)], [(30.2, 9.0), (30.8, 8.6), (31.6, 9.0)], [(29.4, 8.0), (29.0, 7.4), (29.4, 7.0), (29.8, 7.4), (29.4, 8.0)], [(33.0, 8.2), (35.0, 8.8)], [(33.0, 7.6), (35.0, 7.2)]]),
    dict(nom="oiseau", o=E, u=U3, etoiles=[(8.6, 7.4), (21.0, 9.6), (34.0, 9.2), (46.6, 7.4)], traits=[(0, 1), (1, 2), (2, 3)], cadre=(-4.0, 64.0), recul=21.0, haut=6.5, mouchette=1,
         dessin=[[(8.6, 7.4), (13.0, 14.6), (22.6, 13.2)], [(46.6, 7.4), (42.0, 14.6), (31.8, 13.2)], [(21.0, 9.6), (24.4, 4.6), (27.4, 2.2), (30.4, 4.6), (34.0, 9.2)], [(22.6, 13.2), (24.6, 17.4), (27.4, 18.6), (30.2, 17.4), (31.8, 13.2)], [(27.4, 18.6), (27.0, 20.4), (28.4, 19.6)],
                 [(25.8, 16.2), (26.2, 15.8)], [(29.0, 16.2), (28.6, 15.8)], [(26.8, 15.2), (27.4, 14.0), (28.0, 15.2), (26.8, 15.2)], [(24.4, 4.6), (25.4, 0.4), (27.4, 2.2), (29.4, 0.4), (30.4, 4.6)]]),
    dict(nom="petit", o=LUNE, u=U4, etoiles=[(-6.4, 4.2), (-1.8, 7.6), (-6.8, 11.6), (-1.8, 15.8), (3.8, 15.0), (6.6, 9.8), (11.4, 13.4)], traits=[(i, i + 1) for i in range(6)], cadre=(-14.0, 16.0), recul=23.0, haut=5.6, mouchette=-1, traite=1,
         dessin=[[(-6.4, 4.2), (-4.0, 4.2), (-2.6, 7.0), (-1.0, 4.2), (2.0, 4.2), (2.6, 9.4), (6.6, 9.8)], [(-1.8, 7.6), (-3.0, 10.6), (-6.8, 11.6)], [(-3.0, 10.6), (-3.6, 13.4), (-1.8, 15.8)], [(3.8, 15.0), (4.4, 12.6), (2.6, 9.4)],
                 [(-1.8, 15.8), (-4.0, 16.6), (-2.6, 18.6), (2.2, 19.0), (5.4, 17.0), (3.8, 15.0)], [(0.8, 18.9), (1.2, 20.0)], [(-1.2, 13.2), (-1.0, 12.8)], [(2.0, 13.2), (1.8, 12.8)], [(-0.4, 11.6), (0.4, 11.2), (1.2, 11.6)], [(11.4, 13.4), (13.4, 15.2), (13.0, 13.2), (11.4, 13.4)]]),
]


# ------------------------------------------------------------------------------------------------ les formes
def ile(r, graine=0, herbe=HERBE, h=None, bosse=0.0):
    """Une île du ciel : la peinture s'enroule dessous, en tourbillon."""
    g = np.random.default_rng(graine + 40)
    a, b = g.uniform(0, 6, 2)
    h = h or 1.8 + r * 1.05
    on = lambda p: 0.05 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + a) + 0.035 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + b)
    ec = lambda p: p / np.stack([1 - on(p) / r, np.ones(len(p)), 1 - on(p) / r], 1)
    dessus = lambda p: smax(tour([(-0.85, r * 0.90), (-0.5, r + 0.05), (-0.14, r + 0.02), (0.0, r - 0.12)])(ec(p)), p[:, 1], 0.06)
    def roc(p):
        y = np.clip(-p[:, 1] / h, 0, 1)
        t = 3.4 * y + np.arctan2(p[:, 0], p[:, 2])          # des côtes qui tournent en descendant
        q = tour([(-h, 0.15), (-h * 0.80, r * 0.20), (-h * 0.5, r * 0.52), (-h * 0.22, r * 0.86), (-0.45, r * 0.94)])(ec(p))
        return (q + (0.05 + 0.05 * np.sin(y * 3.1)) * r * np.sin(t * 5) * np.clip(y * 4, 0, 1)) * 0.85
    e = r * 1.2 + 0.2
    pas = max(0.12, r * 0.046)
    A_ = solide("touches", herbe, dessus, (-e, -1.2, -e), (e, 0.2, e), pas, 1200)
    R = solide("touches", ROCHE, roc, (-e, -h - 0.4, -e), (e, -0.3, e), pas * 1.4, 1800)
    return [A_[0], R[0]], [A_[1], R[1]]


def cypres(h=6.0, graine=0, c="2f6f8a"):
    """Un cyprès comme une flamme, qui monte en tournant."""
    g = np.random.default_rng(graine)
    ph = g.uniform(0, 6)
    def f(p):
        y = np.clip(p[:, 1] / h, 0, 1)
        dx, dz = 0.16 * np.sin(y * 7 + ph) * h / 6, 0.16 * np.cos(y * 6 + ph) * h / 6
        x, z = p[:, 0] - dx, p[:, 2] - dz
        a = np.arctan2(x, z)
        R = h * 0.165 * (np.sin(np.pi * np.clip(y * 0.94 + 0.06, 0, 1)) ** 0.75) * (1.05 - 0.62 * y) * 1.5
        R = R * (1 + 0.16 * np.sin(a * 3 + y * 13 + ph) + 0.06 * np.sin(a * 5 - y * 17))
        return smax((np.hypot(x, z) - R) * 0.6, np.maximum(p[:, 1] - h, 0.25 - p[:, 1]), 0.12)
    e = h * 0.36
    P = [P_("touches", c, f, (-e, 0.0, -e), (e, h + 0.2, e), h * 0.030, 1500), P_("bois", "6a4a3a", boudin((0, -0.4, 0), (0, h * 0.3, 0), 0.16 * h / 6), (-0.5, -0.5, -0.5), (0.5, h * 0.3, 0.5), 0.07, 140)]
    return P, [maille(boudin((0, -0.4, 0), (0, h * 0.86, 0), 0.158 * h, 0.05 * h), (-0.25 * h, -0.6 - 0.1 * h, -0.25 * h), (0.25 * h, h, 0.25 * h), 0.035 * h, 160)]


def escargot(h=3.4, tours=1.55, c="6f8fe0", graine=0):
    """Une plante du ciel : sa pointe s'enroule comme un coup de pinceau, une petite lampe au bout."""
    g = np.random.default_rng(graine)
    n, r0 = 26, h * 0.30
    pts = [(0, -0.3, 0), (0.03 * h, h * 0.35, 0)]
    R = [0.10 * h / 3.4, 0.10 * h / 3.4]
    for i in range(n + 1):
        t = i / n
        a = math.pi - t * tours * 2 * math.pi
        r = r0 * (1 - 0.80 * t)
        pts.append((r0 + r * math.cos(a), h * 0.68 + r * math.sin(a), 0.0))
        R.append(h / 3.4 * (0.095 - 0.045 * t))
    f = chemin(pts, R)
    bout = V(*pts[-1])
    e = h * 0.75
    P = [P_("uni", c, f, (-0.4, -0.4, -0.4), (e, h * 1.1, 0.4), 0.055 * h / 3.4, 900), P_("verre", "ffd98a", boule(bout, 0.17 * h / 3.4), bout - 0.4, bout + 0.4, 0.06, 160)]
    feuille = unir(*[oeuf((0.16 * s, h * y, 0.05), (0.24 * h / 3.4, 0.07, 0.13), rot(0, 0, 28 * s)) for (s, y) in ((1, 0.18), (-1, 0.27))])
    P.append(P_("uni", HERBE2, feuille, (-0.7, 0, -0.4), (0.7, h * 0.5, 0.5), 0.05, 220))
    return P, [maille(lambda p: f(p) - 0.05 * h / 3.4, (-0.4, -0.5, -0.4), (e, h * 1.1, 0.4), 0.10 * h / 3.4, 320)]


def meule(c="f0c45a"):
    f = lambda p: tour([(0, 1.05), (0.8, 1.25), (1.5, 1.05), (2.15, 0.35), (2.3, 0.05)])(p) + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 16 + p[:, 1] * 6)
    A_ = solide("uni", c, f, (-1.5, -0.1, -1.5), (1.5, 2.5, 1.5), 0.09, 900, 0.2)
    return [A_[0]], [A_[1]]


def lune():
    """Le croissant, couché comme un hamac : le creux en haut. Debout dans le plan x, y ; épais de cinq mètres au milieu."""
    def f(p):
        x, y, z = p.T
        g = np.hypot(x, y) - R_L
        i = np.hypot(x, y - O_I) - R_I
        e = 2.6 * np.clip((8.6 - y) / 10.0, 0.16, 1.0)
        q = smax(np.sqrt(np.maximum(g + 2.2, 0) ** 2 + (np.maximum(np.abs(z) - e + 2.2, 0)) ** 2) - 2.2 + np.minimum(np.maximum(g + 2.2, np.abs(z) - e + 2.2), 0), np.maximum(np.abs(z) - e, g), 0.2)
        q = smax(q, -i, 0.16)
        for (cx, cy, r, s) in CRATERES:
            q = smax(q, -(np.sqrt((x - cx) ** 2 + (y - cy) ** 2 + (z - s * (e + r * 0.55)) ** 2) - r), 0.15)
        return q * 0.9
    A_ = solide("lune", "ffd978", f, (-13.6, -13.6, -3.2), (13.6, 9.6, 3.2), 0.22, 7500, 0.36)
    return [A_[0]], [A_[1]]


CRATERES = [(-7.0, -7.2, 1.5, 1), (2.6, -9.4, 1.9, 1), (7.6, -4.6, 1.1, 1), (-2.4, -11.0, 0.9, 1), (-10.6, -1.6, 0.9, 1), (6.2, -9.0, 0.7, 1), (4.0, -8.6, 1.7, -1), (-5.6, -8.4, 1.4, -1), (9.6, -2.6, 1.0, -1)]


def nid(r=2.7):
    g = np.random.default_rng(5)
    fs = []
    for k in range(46):
        a, d, y = g.uniform(0, 6.28), g.uniform(r * 0.86, r * 1.12), g.uniform(0.02, 0.72)
        t = a + math.pi / 2 + g.uniform(-0.45, 0.45)
        l = g.uniform(0.8, 1.5)
        c = V(d * math.sin(a), y, d * math.cos(a))
        e = V(math.sin(t) * l, g.uniform(-0.22, 0.30), math.cos(t) * l)
        fs.append(boudin(c - e, c + e, 0.10, 0.06))
    f = unir(*fs, lambda p: smax(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.34, np.abs(p[:, 1] - 0.24) - 0.30, 0.15))
    e = r + 2.0
    dur = lambda p: smax(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.42, np.abs(p[:, 1] - 0.30) - 0.36, 0.2)
    return [P_("bois", "8a6a9a", f, (-e, -0.3, -e), (e, 1.4, e), 0.075, 5200)], [maille(dur, (-e, -0.2, -e), (e, 1.0, e), 0.2, 500)]


def oeufs():
    f = unir(*[oeuf((x, 0.42, z), (0.40, 0.52, 0.40), rot(12, a, 8)) for (x, z, a) in ((0.0, 0.5, 0), (0.62, -0.25, 80), (-0.55, -0.3, 200))])
    A_ = solide("uni", "e8f0ff", f, (-1.4, -0.2, -1.2), (1.4, 1.2, 1.4), 0.06, 700, 0.15)
    return [A_[0]], [A_[1]]


def quai():
    """Le petit quai de la rivière de lait."""
    pl = unir(*[B_box((0, -0.10, -0.25 - 0.62 * k), (1.15, 0.09, 0.28)) for k in range(6)])
    pil = unir(*[boudin((x, -1.4, z), (x, 0.55, z), 0.12) for x in (-1.1, 1.1) for z in (-0.4, -3.2)])
    A_ = solide("bois", "a88ac0", pl, (-1.4, -0.4, -4.0), (1.4, 0.2, 0.3), 0.07, 700)
    K = solide("bois", "7a5f9a", pil, (-1.4, -1.6, -3.6), (1.4, 0.8, 0.0), 0.07, 500)
    L = P_("verre", "ffd98a", unir(boule((-1.1, 0.78, -3.2), 0.20), boule((1.1, 0.78, -3.2), 0.20)), (-1.5, 0.5, -3.6), (1.5, 1.1, -2.8), 0.05, 260)
    return [A_[0], K[0], L], [A_[1], K[1]]


def B_box(c, e):
    from sculpture import boite
    return boite(c, e, 0.05)


def nuee(n, e, graine):
    """Un nuage de peinture, roulé en volutes : du décor."""
    g = np.random.default_rng(graine)
    L = []
    for k in range(n):
        x, y, r = float(g.uniform(-e, e)), float(g.uniform(-0.1, 0.25) * e), float(g.uniform(0.28, 0.5) * e)
        z = float(g.uniform(-0.3, 0.3) * e)
        L.append(lambda p, c=V(x, y, z), r=r, s=g.choice((-1, 1)), a=g.uniform(0, 6): (np.linalg.norm((p - c) / V(1, 0.72, 0.62), axis=1) - r * (1 + 0.10 * np.sin(7.0 * np.hypot(p[:, 0] - c[0], p[:, 1] - c[1]) / r * 1.3 + s * np.arctan2(p[:, 1] - c[1], p[:, 0] - c[0]) + a))) * 0.6)
    f = unir(*L)
    return [P_("touches", ("8fa8e8", "a8c4ee", "7a8fd8")[graine % 3], f, (-1.7 * e, -0.75 * e, -0.8 * e), (1.7 * e, 0.85 * e, 0.8 * e), 0.075 * e, 2600)], []


# ------------------------------------------------------------------------------------------------ la rivière de lait d'étoiles
def lisse_pts(P, n=14):
    """Une courbe douce (Catmull-Rom) qui passe par tous les points."""
    P = [V(*p) for p in P]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [P[-2]])


QUAI_C = C + dirh(-58) * 7.0            # où le bateau attend, de ce côté
QUAI_D = D + dirh(28) * 6.6
RIVIERE = lisse_pts([(98, 25, -8), (76, 17.5, -22), (60, 14.4, -40), tuple(QUAI_C + dirh(-58) * 5.2 + V(0, -0.75, 0)), (46, 14.0, -64), (54, 17.0, -84), (45, 21.0, -103), (26, 21.0, -108), tuple(QUAI_D + dirh(28) * 4.6 + V(0, -0.75, 0)),
                     (3, 15.6, -86), (-14, 10.0, -84), (-34, 7.0, -96), (-62, 9.0, -104), (-92, 17.0, -90)])


def lit_riviere(larg=3.6):
    """Le ruban de la rivière : sommets et triangles, x du ruban en u (0 à 1), chemin en v (mètres)."""
    T = np.gradient(RIVIERE, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    N_ = np.cross(T, V(0, 1, 0))
    N_ /= np.linalg.norm(N_, axis=1, keepdims=True)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(RIVIERE, axis=0), axis=1))])
    return T, N_, s


# ------------------------------------------------------------------------------------------------ le lieu
def hauteur(x, z):
    y = np.full(np.shape(x), -99.0)
    for (c, r) in ILES.values():
        y = np.where(np.hypot(x - c[0], z - c[2]) < r, c[1], y)
    return y


def monde_de(k, a, b, dz=0.0):
    c = CONST[k]
    u = c["u"]
    return c["o"] + u * a + V(0, b, 0) + V(-u[2], 0, u[0]) * dz


def nuit():
    N = Niveau()
    for i, (n, (c, r)) in enumerate(ILES.items()):
        N.bati("ile_" + n, *ile(r, i, (HERBE, HERBE2, "5a72c8")[i % 3]), c, 47 * i)
    N.bati("lune", *lune(), LUNE, 0)
    maisons = [((C[0] + 2.2, C[1], C[2] + 3.6), 200, dict(a=1.7, b=1.5, h=2.3, ht=2.3, mur="8fa6e6", tuile="3f4fa8", volet="f0c45a", fleur="f0c45a", bois="5a4a86", chem=(0.7, -0.4), lucarne=False, graine=1)),
               ((C[0] + 5.4, C[1], C[2] - 0.2), 262, dict(a=1.5, b=1.5, h=2.9, ht=2.6, toit="cone", mur="a8b8ee", tuile="7a4fa0", volet="f0c45a", fleur="f7f0ff", bois="5a4a86", chem=None, lucarne=False, graine=2)),
               ((D[0] + 2.0, D[1], D[2] - 3.4), 20, dict(a=1.8, b=1.5, h=2.2, ht=2.2, mur="9fd0dc", tuile="3f4fa8", volet="f0c45a", fleur="f0c45a", bois="5a4a86", chem=(0.7, -0.4), lucarne=False, graine=5))]
    for (p, a, k) in maisons:
        N.bati("maison", *B.maison(**k)[:2], p, a)
    seuils = [B.seuil(*p, a, **k)[:2] for (p, a, k) in maisons]
    N.bati("quai", *quai(), QUAI_C - dirh(-58) * 0.6 + V(0, 0.02, 0), 90 + 58 - 180 + 0)
    N.bati("quai", *quai(), QUAI_D - dirh(28) * 0.6 + V(0, 0.02, 0), 90 - 28 - 180)
    N.bati("nid", *nid(), F + V(0.2, 0, 0.6), 0)
    N.bati("oeufs", *oeufs(), F + V(1.0, 0.0, 1.7), 20)
    N.bati("banc", *banc(), A + V(-3.6, 0, 0.6), 65)
    arbres = [(A, -4.4, -3.2, 6.6), (A, -5.4, -1.4, 4.6), (A, 4.8, 3.0, 5.2), (C, -3.8, 5.0, 7.2), (C, -5.3, 3.4, 5.0), (C, 6.0, 3.2, 4.4), (D, 5.0, -2.2, 6.4), (D, -1.6, -5.2, 4.8), (E, -2.6, -2.4, 5.6), (F, -3.8, -1.6, 5.4), (B0, 2.2, -1.9, 4.6)]
    for k, (o, x, z, h) in enumerate(arbres):
        N.bati("cypres", *cypres(h, k, ("2f6f8a", "2a5a94", "3a7f86")[k % 3]), o + V(x, -0.05, z), 37 * k)
    plantes = [(A, 3.6, -3.4, 3.0, 20), (A, -1.8, 5.0, 2.4, 160), (A2, 1.5, 1.4, 2.0, -30), (B0, -1.6, -2.4, 2.6, 200), (C, -1.6, -5.8, 3.2, 40), (C, 0.2, 6.3, 2.4, 190), (D, -4.6, 2.8, 3.0, 120), (D, 0.8, 5.0, 2.3, 10), (E, 2.6, 2.4, 2.6, 60), (E, 0.4, -3.6, 2.2, 230), (F, 3.6, -2.6, 2.8, 300)]
    for k, (o, x, z, h, a) in enumerate(plantes):
        N.bati("volute", *escargot(h, 1.35 + 0.12 * (k % 4), ("6f8fe0", "8a7fdc", "5fa8d0")[k % 3], k), o + V(x, -0.03, z), a)
    for (o, x, z) in ((C, -2.6, 1.6), (D, -3.2, -2.6), (A, 1.6, 4.9)):
        N.bati("meule", *meule(), o + V(x, -0.03, z), 0)
    for k, (x, y, z, n, e, a) in enumerate(((-24, -8, -18, 5, 7.0, 10), (30, -10, -2, 5, 6.0, -25), (70, 4, -62, 6, 8.0, 70), (22, 6, -76, 5, 6.5, 0), (-60, 12, -70, 6, 8.0, 95), (-22, 14, -128, 6, 9.0, 0), (34, 34, -70, 4, 5.0, 40), (-34, 38, -34, 4, 5.0, 120), (-6, -12, -60, 7, 10.0, 0), (60, 26, -18, 4, 5.5, -40))):
        N.bati("nuee", *nuee(n, e, k), (x, y, z), a)

    O = []

    def ob(genre, p, **k):
        O.append(dict(genre=genre, pos=[round(float(q), 3) for q in p], **k))
    ob("sortie", A + V(0, 0, 4.9), vers="maison_observatoire")
    for (p, a), t in zip(seuils, ("Chut. Il est très tard, et ça fait très longtemps qu'il est très tard. Tout le monde dort.", "Une voix toute ensommeillée : « Encore cinq minutes... » Elle a dit la même chose à la peinture, quand elle séchait.", "Un mot sur la porte : « Réveillez-moi quand il fera jour. » Personne n'a osé lui dire.")):
        ob("porte", p, angle=a, nu=True, texte=t)
    T, N_, s = lit_riviere()
    ob("riviere_lait", (0, 0, 0), pts=[[round(float(c), 2) for c in p] for p in RIVIERE])
    for k, c in enumerate(CONST):
        u = c["u"]
        d = dict(n=k, nom=c["nom"], u=[round(float(u[0]), 5), round(float(u[2]), 5)], etoiles=c["etoiles"], traits=c["traits"], dessin=c["dessin"], cadre=c["cadre"], recul=c["recul"], haut=c["haut"], mouchette=c["mouchette"])
        for q in ("rails", "cligne", "traite"):
            if q in c:
                d[q] = c[q]
        ob("figure_ciel", c["o"], **d)
    # les éclats : un par constellation, là où elle nous amène
    ob("eclat", B0 + V(0, 1.35, 0), id=0, nom="Le Moulin", condition="nuit_c0")
    ob("eclat", C + V(-0.6, 1.35, -1.6), id=1, nom="Le Bateau", condition="nuit_c1")
    ob("eclat", E + V(0.2, 1.35, 0.2), id=2, nom="Le Chat", condition="nuit_c2")
    ob("eclat", F + V(-2.0, 1.35, -3.0), id=3, nom="L'Oiseau", condition="nuit_c3")
    ob("eclat", LUNE + V(0.0, FOND_L + 1.35, 0), id=4, nom="Celle qui n'a pas de nom", condition="nuit_c4")
    # le vent du Moulin : du bord à la rive
    G0, G1 = A2 + U0 * 3.6 + V(0, 1.6, 0), B0 + V(0, 0, 0)
    vent = lisse_pts([tuple(G0), tuple(A2 + U0 * 11 + V(0, 5.4, 0)), tuple(G1 + V(-1.0, 3.6, 1.2)), tuple(G1 + V(6.5, 6.4, -3.6)), tuple((G1 + C) / 2 + V(3.0, 5.6, 1.0)), tuple(C + V(-3.4, 3.4, 6.2)), tuple(C + V(-1.6, 2.2, 1.0))], 4)
    ob("courant", (0, 0, 0), cle="nuit_c0", v=12.5, r=2.3, pts=[[round(float(q), 2) for q in p] for p in vent])
    # de la lune à l'arrivée : une étoile filante
    glisse = lisse_pts([tuple(LUNE + V(4.6, FOND_L + 1.9, 3.4)), tuple(LUNE + V(12, -1.0, 12)), tuple(LUNE + V(12, -16, 30)), tuple(LUNE + V(-4, -30, 38)), (-7.0, 8.0, -7.0), (-1.4, 2.4, -0.6)], 5)
    ob("courant", (0, 0, 0), cle="nuit_lune", v=16.0, r=2.4, pts=[[round(float(q), 2) for q in p] for p in glisse])
    for (x, z) in ((-1.4, -2.0), (0.6, -4.0), (3.2, -5.4)):
        ob("goutte", A + V(x, 0.7, z))
    ob("goutte", A2 + V(-0.6, 0.7, -0.6))
    for (o, L) in ((B0, ((1.6, 1.0), (-1.6, 1.6), (0.2, -2.4))), (C, ((-4.2, -1.4), (0.8, 0.6), (2.6, -2.6), (-0.6, 4.4), (4.6, -3.4))), (D, ((2.8, 1.8), (-2.2, 0.4), (-3.8, -0.8), (3.6, -0.6), (0.4, 2.8))), (E, ((-1.6, 1.4), (1.4, -1.6), (-2.6, 0.2))), (F, ((-2.6, 0.6), (2.6, -1.4), (0.0, -3.8)))):
        for (x, z) in L:
            ob("goutte", o + V(x, 0.7, z))
    for x in (-6.0, -3.0, 3.0, 6.0):
        ob("goutte", LUNE + V(x, O_I - math.sqrt(R_I ** 2 - x * x) + 0.8, 0))
    for (k, a, b) in ((0, 10.6, 5.2), (0, 18.0, 5.6), (1, 5.4, 3.2), (1, 18.5, 0.6), (1, 24.0, 9.6), (2, 8.4, 3.0), (2, 17.4, 2.6), (2, 32.6, 5.6), (3, 14.6, 6.6), (3, 27.4, 7.6), (3, 40.2, 6.2), (3, 52.6, 4.2)):      # au passage, des gouttes à prendre au vol
        ob("goutte", monde_de(k, a, b), fixe=1)
    # les six perles
    ob("perle", A2 + V(1.7, 0.8, -1.4))
    ob("perle", monde_de(0, 10.6, 17.2))                    # au-dessus du moyeu : on s'élance bien haut
    ob("perle", C + V(5.8, 0.8, -3.6))
    ob("perle", monde_de(2, 9.6, 15.0))                     # au-dessus du bout de la queue
    ob("perle", E + V(-3.4, 0.8, 0.6))
    ob("perle", LUNE + V(-9.3, 9.2, 0))                     # à la pointe de la lune
    sans = [(A[0], A[2] + 4.9, 1.9), (A[0] - 3.6, A[2] + 0.6, 1.0), (F[0] + 0.2, F[2] + 0.6, 3.2)] + [(p[0], p[2], 2.6) for (p, a, k) in maisons] + [((o + V(x, 0, z))[0], (o + V(x, 0, z))[2], 0.7) for (o, x, z, *_) in arbres + plantes]
    for (o, x, z) in ((C, -2.6, 1.6), (D, -3.2, -2.6), (A, 1.6, 4.9)):
        sans.append((o[0] + x, o[2] + z, 1.3))
    dans = lambda x, z: np.min([np.hypot(x - c[0], z - c[2]) - r for (c, r) in ILES.values()], axis=0) < -0.45
    plein = lambda x, z: (np.full(np.shape(x), 9.0),) * 3
    infos = dict(titre="La Nuit étoilée", arrivee=[0.0, 0.4, 1.6], angle=180, fond=-26, rayon=190, rayon_eclat=26, musique="nuit_etoilee", ambiance="nuit", retour="maison_observatoire", carte=[-66, -118, 66, 14], maillages=[], eaux=[], objets=O, eclats=5,
                 arrivees={}, chemins=dict(iles=[[round(float(q), 3) for q in c] + [r] for (c, r) in ILES.values()], lune=[float(q) for q in LUNE], quais=[[round(float(q), 3) for q in p] for p in (QUAI_C, QUAI_D)]))
    centre = V(0, 0, -52)
    # (herbes() travaille autour de zéro : ecrit() remettra tout en place, et repeindra en bleu)
    infos["herbes"] = BG.herbes(N, [(x - centre[0], z - centre[2], r) for (x, z, r) in sans], lambda x, z: hauteur(x + centre[0], z + centre[2]), plein, lambda x, z: dans(x + centre[0], z + centre[2]), 66, 60000)
    infos |= dict(batis=N.batis, taille=N.n)
    return infos, N, centre


def ecrit():
    infos, N, centre = nuit()
    octets = bytearray(b"".join(N.octets))
    g = np.random.default_rng(3)
    lin = lambda c: ((np.array(H(c)) / 255 + 0.055) / 1.055) ** 2.4
    verts, fleurs = [lin(c) for c in ("4a88b8", "3f9aa0", "5f86b8", "58a4a8")], [lin(c) for c in ("fff2c0", "ffd25a", "f7f4ff", "c8b0ff")]
    for h in infos["herbes"]:
        a = np.frombuffer(bytes(octets[h["debut"]:h["debut"] + h["n"] * 64]), "<f4").reshape(-1, 16).copy()
        if len(a):
            m = a.reshape(-1, 16)
            # la matrice est rangée par lignes de quatre : (x, y, z, origine)
            for l, c in ((3, centre[0]), (7, centre[1]), (11, centre[2])):
                m[:, l] += c
            C_ = fleurs if h["fleur"] else verts
            m[:, 12:15] = np.array([C_[i] for i in g.integers(0, 4, len(m))]) * g.uniform(0.85, 1.12, (len(m), 1))
            octets[h["debut"]:h["debut"] + h["n"] * 64] = m.astype("<f4").tobytes()
    open(os.path.join(SORTIE, "nuit.bin"), "wb").write(zlib.compress(bytes(octets), 9))
    perles.semer("nuit", infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, "nuit.json"), "w"), ensure_ascii=False)
    O = infos["objets"]
    print("nuit : %d bâtis, %dk triangles, %d objets (%d perles), %.1f Mo" % (len(N.batis), sum(s["nt"] for b in N.batis for s in b["surfaces"]) // 1000, len(O), sum(o["genre"] == "perle" for o in O), N.n / 1e6))


if __name__ == "__main__":
    ecrit()
