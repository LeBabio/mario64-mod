#!/usr/bin/env python3
"""
Un tableau caché : la Bibliothèque géante. Une tour ronde, tapissée de livres du sol au dôme.
On frappe un livre doré : ses voisins sortent du rayon, et font des marches, pour un moment.

    python3 outils/bibliotheque.py      # puis : godot --headless --path jeu -s outils/lods.gd -- bibliotheque

Les angles sont en degrés : 0 au sud (là où l'on arrive), 90 à l'est.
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
from bati import Piece, maille, ry, smax
from bourg import SORTIE, Niveau, P_
from cuisine import bloc, dur, gros, solide, vrai
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

R, RB, RM = 16.0, 14.6, 18.2                  # le dos des livres, le bord des rayons, le fond
E = 5.2                                      # d'un rayon à l'autre
Y = [E * k for k in range(7)]
HD = 37.4                                    # le pied du dôme
MONTANTS = [15 + 30 * k for k in range(12)]
BOIS, SOMBRE, OR, CREME = "9c5f35", "6b4128", "e6b23c", "f9efdb"
COUL = ("c4553d", "4f86a8", "5f9c3f", "8a5a94", "d98a3a", "3f6f8f", "b04a6f", "6f8f4a", "a8653f", "4a7a72", "d9b25e")
# les morceaux de rayon où l'on marche, étage par étage
PLANCHES = {1: ((0, 360),), 2: ((0, 360),), 3: ((54, 114), (246, 336)), 4: ((0, 360),), 5: ((0, 360),), 6: ((0, 360),)}
NICHE = (259.4, 280.6)
# les livres qui bougent : étage, angle, largeur, hauteur, et le reste
VIFS = [
    dict(k=0, a=199.6, l=0.9, h=2.7, etoile=1, cle="a"), dict(k=0, a=205.8, l=2.1, h=1.75, cle="a", rang=0), dict(k=0, a=217.4, l=2.1, h=3.45, cle="a", rang=1),
    dict(k=1, a=289.0, l=0.9, h=2.7, etoile=1, cle="b"), dict(k=1, a=295.4, l=2.1, h=1.75, cle="b", rang=0), dict(k=1, a=308.4, l=2.1, h=3.45, cle="b", rang=1),
    dict(k=2, a=25.0, l=1.9, h=1.75, cycle=5.6, phase=0.0), dict(k=2, a=39.4, l=1.9, h=1.75, cycle=5.6, phase=0.75), dict(k=2, a=50.0, l=1.9, h=3.45, cycle=5.6, phase=0.5), dict(k=2, a=63.0, l=1.9, h=3.45, cycle=5.6, phase=0.25),
    dict(k=3, a=263.2, l=1.86, h=4.3, cle="n", rang=1, sort=-2.5, si="niche"), dict(k=3, a=270.0, l=1.86, h=4.3, cle="n", rang=0, sort=-2.5, si="niche", envers=1), dict(k=3, a=276.8, l=1.86, h=4.3, cle="n", rang=2, sort=-2.5, si="niche"),
    dict(k=3, a=290.0, l=0.9, h=2.7, etoile=1, cle="d"), dict(k=3, a=297.0, l=2.1, h=1.75, cle="d", rang=0), dict(k=3, a=309.0, l=2.1, h=3.45, cle="d", rang=1),
    dict(k=4, a=331.0, l=1.5, h=4.2, cycle=4.6, phase=0.0), dict(k=4, a=352.0, l=1.5, h=4.2, cycle=4.6, phase=0.5), dict(k=4, a=24.0, l=1.5, h=4.2, cycle=3.6, phase=0.2),
    dict(k=5, a=172.0, l=0.9, h=2.7, etoile=1, cle="e"), dict(k=5, a=180.0, l=2.6, h=1.05, cle="e", rang=0, sort=7.4, p=8.4),
    dict(k=5, a=260.6, l=0.9, h=2.7, etoile=1, cle="f"), dict(k=5, a=267.4, l=2.1, h=1.75, cle="f", rang=0), dict(k=5, a=279.0, l=2.1, h=3.45, cle="f", rang=1),
]
DUREES = dict(a=10.0, b=6.5, d=6.0, e=8.0, f=5.6)
FENETRES = ((4, 120), (2, 150), (1, 0), (5, 60), (3, 0), (5, 330))      # (étage, angle) : une fenêtre à la place des livres
LUSTRE = (25.9, 3.9)
PAGE = (60.0, 12.3)


def pol(a, r):
    a = math.radians(a)
    return r * math.sin(a), r * math.cos(a)


def couronne(tex, c, r0, r1, y0, y1, a0=0, a1=360):
    """Un morceau d'anneau plein (dessus, devant, dessous, et les deux bouts)."""
    n = max(2, int((a1 - a0) / 4) + 1)
    a = np.radians(np.linspace(a0, a1, n))
    q = [(r1, y1), (r0 + 0.06, y1), (r0, y1 - 0.06), (r0, y0 + 0.06), (r0 + 0.06, y0), (r1, y0)]
    v, nn, t = [], [], []
    for i in range(5):
        (ra, ya), (rb, yb) = q[i], q[i + 1]
        if math.hypot(rb - ra, yb - ya) < 1e-6:
            continue
        m = V(yb - ya, -(rb - ra)) / math.hypot(rb - ra, yb - ya)             # (la normale du profil : rayon, hauteur)
        if i == 0 and m[1] < 0 or i == 4 and m[1] > 0 or i in (1, 2, 3) and m[0] > 0:
            m = -m
        b = sum(len(x) for x in v)
        for (r, y) in ((ra, ya), (rb, yb)):
            v.append(np.column_stack([r * np.sin(a), np.full(n, y), r * np.cos(a)]))
            nn.append(np.column_stack([m[0] * np.sin(a), np.full(n, m[1]), m[0] * np.cos(a)]))
        t += [w for j in range(n - 1) for w in ([b + j, b + j + 1, b + n + j + 1], [b + j, b + n + j + 1, b + n + j])]
    if a1 - a0 < 359:
        for (s, u) in ((-1, a[0]), (1, a[-1])):
            b = sum(len(x) for x in v)
            v.append(np.array([[r * math.sin(u), y, r * math.cos(u)] for (r, y) in ((r1, y1), (r0, y1), (r0, y0), (r1, y0))]))
            nn.append(np.tile(V(s * math.cos(u), 0, -s * math.sin(u)), (4, 1)))
            t += [[b, b + 1, b + 2], [b, b + 2, b + 3]]
    v, nn, t = np.concatenate(v), np.concatenate(nn), np.array(t)
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    s = (f * nn[t[:, 0]]).sum(1) > 0
    t = np.where(s[:, None], t[:, [0, 2, 1]], t)
    uv = np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 15.0, v[:, 1] + np.hypot(v[:, 0], v[:, 2])])
    return Piece(tex, c, v, nn, t, uv)


class Livres:
    """Des centaines de livres, en quelques facettes chacun, rangés par couleur."""
    def __init__(self):
        self.lots = {}

    def quad(self, c, tex, p, n):
        self.lots.setdefault((tex, c), []).append((np.array(p, float), np.array(n, float)))

    def livre(self, a, y, l, h, r, c, g, prof=1.7):
        u = math.radians(a)
        X, D = V(math.cos(u), 0, -math.sin(u)), V(-math.sin(u), 0, -math.cos(u))        # la largeur, et vers le milieu de la pièce
        o = -D * r + V(0, y, 0)
        w = l / 2
        prof_ = [(-w, -0.10), (-w * 0.72, 0.03), (w * 0.72, 0.03), (w, -0.10)]
        pt = lambda q, z: o + X * q[0] + D * q[1] + V(0, z, 0)
        for i in range(3):
            m = np.cross(pt(prof_[i + 1], 0) - pt(prof_[i], 0), V(0, 1, 0))
            m /= np.linalg.norm(m)
            m = m if m @ D > 0 else -m
            self.quad(c, "uni", [pt(prof_[i], 0), pt(prof_[i + 1], 0), pt(prof_[i + 1], h), pt(prof_[i], h)], m)
            for (z0, z1) in g:
                self.quad(OR, "uni", [pt(prof_[i], z0 * h) + D * 0.02, pt(prof_[i + 1], z0 * h) + D * 0.02, pt(prof_[i + 1], z1 * h) + D * 0.02, pt(prof_[i], z1 * h) + D * 0.02], m)
        self.quad("efe2c4", "uni", [o + X * -w + D * -0.10 + V(0, h, 0), o + X * w + D * -0.10 + V(0, h, 0), o + X * w - D * prof + V(0, h, 0), o - X * w - D * prof + V(0, h, 0)], (0, 1, 0))
        self.quad(c, "uni", [pt(prof_[k], h) for k in range(4)], (0, 1, 0))
        for s in (-1, 1):
            self.quad(c, "uni", [o + X * s * w - D * 0.10, o + X * s * w - D * prof, o + X * s * w - D * prof + V(0, h, 0), o + X * s * w - D * 0.10 + V(0, h, 0)], X * s)

    def pieces(self):
        P = []
        for ((tex, c), L) in self.lots.items():
            v = np.concatenate([q[0] for q in L])
            n = np.repeat(np.array([q[1] for q in L]), 4, axis=0)
            t = np.array([[4 * i + a, 4 * i + b, 4 * i + d] for i in range(len(L)) for (a, b, d) in ((0, 1, 2), (0, 2, 3))])
            f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
            t = np.where(((f * n[t[:, 0]]).sum(1) > 0)[:, None], t[:, [0, 2, 1]], t)
            P.append(Piece(tex, c, v, n, t, v[:, [0, 1]]))
        return P


def rayonnages():
    g = np.random.default_rng(12)
    L = Livres()
    P, S = [], []
    demi = lambda l: math.degrees(l / 2 / R)
    for k in range(7):
        y, haut = Y[k] + (0.4 if k == 0 else 0.0), (E - 0.35 - (0.4 if k == 0 else 0.0))
        pris = [(m - 1.3, m + 1.3) for m in MONTANTS] + [(q["a"] - demi(q["l"]) - 0.15, q["a"] + demi(q["l"]) + 0.15) for q in VIFS if q["k"] == k]
        pris += [(a - 11.5, a + 11.5) for (j, a) in FENETRES if j == k]
        if k == 3:
            pris.append(NICHE)
        pris = sorted([(a % 360, a % 360 + b - a) for (a, b) in pris])
        pris = pris + [(pris[0][0] + 360, pris[0][1] + 360)]
        fin_ = pris[0][1]
        for (a, b) in pris[1:]:
            libre = (a - fin_) * math.pi / 180 * R
            x = 0.0
            while libre - x > 0.30:
                l = min(float(g.uniform(0.42, 1.05)), libre - x)
                if libre - x - l < 0.3:
                    l = libre - x
                bandes = ((), ((0.12, 0.16), (0.84, 0.88)), ((0.10, 0.13), (0.62, 0.65), (0.88, 0.91)), ((0.55, 0.82),))[int(g.integers(4))]
                L.livre(fin_ + math.degrees((x + l / 2) / R), y, l - 0.02, haut * float(g.uniform(0.66, 0.93)), R + float(g.uniform(0.0, 0.22)), COUL[int(g.integers(len(COUL)))], bandes)
                x += l
            fin_ = max(fin_, b)
    P += L.pieces()
    # le fond, les montants, les planches
    f = np.radians(np.linspace(0, 360, 73))
    v = np.concatenate([np.column_stack([RM * np.sin(f), np.full(73, y), RM * np.cos(f)]) for y in (0.0, HD)])
    n = np.concatenate([np.column_stack([-np.sin(f), np.zeros(73), -np.cos(f)])] * 2)
    t = np.array([w for i in range(72) for w in ([i, i + 1, 74 + i], [i, 74 + i, 73 + i])])
    q = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    t = np.where(((q * n[t[:, 0]]).sum(1) > 0)[:, None], t[:, [0, 2, 1]], t)
    P.append(Piece("bois", SOMBRE, v, n, t, np.column_stack([np.tile(f * RM, 2), v[:, 1]])))
    for m in MONTANTS:
        x, z = pol(m, R + 0.45)
        P.append(P_("bois", BOIS, boite((0, HD / 2, 0), (0.28, HD / 2, 0.72), 0.12), (-0.6, -0.1, -1.0), (0.6, HD + 0.1, 1.0), 0.16, 700).place((x, 0, z), ry(m + 180)))
        S.append((lambda d: (d[0] @ ry(m + 180).T + V(x, 0, z), d[1], d[2]))(dur((-0.28, 0, -0.72), (0.28, HD, 0.72))))
    P.append(couronne("bois", SOMBRE, R - 0.35, RM, 0.0, 0.4))
    for k in range(1, 7):
        for (a0, a1) in PLANCHES[k]:
            c = couronne("bois", BOIS, RB, RM, Y[k] - 0.35, Y[k], a0, a1)
            P.append(c)
            S.append((c.v, c.n, c.t))
            d = couronne("uni", OR, RB - 0.03, RB + 0.1, Y[k] - 0.24, Y[k] - 0.12, a0, a1)
            P.append(d)
        L_ = sorted(PLANCHES[k])
        for i, (a0, a1) in enumerate(L_):                               # là où il n'y a pas de rebord, le rayon s'arrête au ras des livres
            b0 = L_[(i + 1) % len(L_)][0] + (360 if i == len(L_) - 1 else 0)
            if b0 - a1 > 1:
                c = couronne("bois", BOIS, R - 0.12, RM, Y[k] - 0.35, Y[k], a1, b0)
                P.append(c)
                S.append((c.v, c.n, c.t))
    # les murs (le dos des livres), ouverts là où un livre vif ou la niche prend la place
    def mur(a0, a1, y0, y1):
        m = max(2, int((a1 - a0) / 5) + 1)
        u = np.radians(np.linspace(a0, a1, m))
        v = np.concatenate([np.column_stack([R * np.sin(u), np.full(m, y), R * np.cos(u)]) for y in (y0, y1)])
        S.append((v, np.tile(V(0, 1, 0), (2 * m, 1)), np.array([w for i in range(m - 1) for w in ([i, i + 1, m + i], [m + i, i + 1, m + i + 1])])))
    for k in range(7):
        y0, y1 = Y[k], (Y[k + 1] if k < 6 else HD + 1)
        tr = sorted([(q["a"] - demi(q["l"]), q["a"] + demi(q["l"]), q["h"]) for q in VIFS if q["k"] == k and q.get("cle") != "n"] + ([(NICHE[0], NICHE[1], 4.4)] if k == 3 else []))
        if not tr:
            mur(0, 360, y0, y1)
            continue
        fin_ = tr[-1][1] - 360
        for (a, b, h) in tr:
            mur(fin_, a, y0, y1)
            mur(a, b, y0 + h, y1)                                       # au-dessus du livre
            fin_ = b
    # la niche : ses joues, son plafond
    (a0, a1) = NICHE
    for a in (a0, a1):
        (x0, z0), (x1, z1) = pol(a, R - 0.1), pol(a, 21.0)
        v = np.array([[x0, Y[3], z0], [x1, Y[3], z1], [x1, Y[4], z1], [x0, Y[4], z0]], float)
        n = V(math.cos(math.radians(a)), 0, -math.sin(math.radians(a))) * (1 if a == a0 else -1)
        t = np.array([[0, 1, 2], [0, 2, 3]])
        if np.cross(v[1] - v[0], v[2] - v[0]) @ n > 0:
            t = t[:, [0, 2, 1]]
        P.append(Piece("bois", SOMBRE, v, np.tile(n, (4, 1)), t, v[:, [0, 1]]))
        S.append((v, np.tile(n, (4, 1)), t))
    c = couronne("bois", BOIS, R - 0.1, 21.0, Y[3] - 0.35, Y[3], a0, a1)
    P.append(c)
    S.append((c.v, c.n, c.t))
    c = couronne("bois", SOMBRE, R - 0.05, 21.0, Y[4] - 0.75, Y[4] - 0.36, a0, a1)
    P.append(c)
    S.append((c.v, c.n, c.t))
    return P, S


def coque():
    """Le parquet, le dôme et sa rosace."""
    P, S = [], []
    for i, (r0, r1, c) in enumerate(((0.0, 3.0, "c98f56"), (3.0, 6.2, "a8683c"), (6.2, 9.6, "bd7c48"), (9.6, 13.0, "a8683c"), (13.0, R + 0.4, "8a5233"))):
        c = couronne("bois", c, r0 + 0.001, r1, -0.6, 0.0)
        P.append(c)
    a = np.arange(48) * 2 * math.pi / 48
    v = np.concatenate([[[0, 0, 0]], np.column_stack([(R + 0.6) * np.sin(a), np.zeros(48), (R + 0.6) * np.cos(a)])])
    S.append((v, np.tile(V(0, 1, 0), (49, 1)), np.array([[0, 1 + i, 1 + (i + 1) % 48] for i in range(48)])))
    dome = lambda p: -(np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2 + ((p[:, 1] - HD) * 1.7) ** 2) - RM)
    P.append(P_("uni", "3f5f8f", lambda p: smax(dome(p), 4.6 - np.hypot(p[:, 0], p[:, 2]), 0.1), (-RM - 0.5, HD, -RM - 0.5), (RM + 0.5, HD + 12, RM + 0.5), 0.5, 2600))
    S.append(maille(dome, (-RM - 0.5, HD, -RM - 0.5), (RM + 0.5, HD + 12, RM + 0.5), 0.9, 700))
    h = HD + math.sqrt(RM ** 2 - 4.6 ** 2) / 1.7
    for i in range(8):                                                   # une rosace de verre, une couleur par pétale
        u = np.radians(np.linspace(45 * i + 1.5, 45 * i + 43.5, 7))
        v = np.concatenate([[[0.25 * math.sin(u.mean()), h, 0.25 * math.cos(u.mean())]], np.column_stack([4.5 * np.sin(u), np.full(7, h), 4.5 * np.cos(u)])])
        t = np.array([[0, 1 + j, 2 + j] for j in range(6)])
        if np.cross(v[1] - v[0], v[2] - v[0])[1] < 0:
            t = t[:, [0, 2, 1]]
        P.append(Piece("verre", ("f2c75a", "e98a7c", "9cc4dc", "a8d08a", "f2c75a", "c9a0d8", "9cc4dc", "e98a7c")[i], v, np.tile(V(0, -1, 0), (8, 1)), t))
    P.append(P_("uni", OR, unir(anneau((0, h, 0), 4.6, 0.22), anneau((0, h, 0), 1.6, 0.10), *[boudin((0, h, 0), (4.6 * math.cos(q), h, 4.6 * math.sin(q)), 0.09) for q in np.arange(8) * math.pi / 4]), (-5.2, h - 0.6, -5.2), (5.2, h + 0.6, 5.2), 0.14, 2400))
    P.append(P_("uni", CREME, anneau((0, HD, 0), RM - 0.2, 0.55), (-RM - 1, HD - 1, -RM - 1), (RM + 1, HD + 1, RM + 1), 0.28, 2600))
    # les nervures du dôme
    for m in MONTANTS:
        q = [pol(m, RM * math.cos(w) - 0.12) + (HD + RM * math.sin(w) / 1.7 - 0.08,) for w in np.linspace(0.02, 1.30, 7)]
        P.append(P_("uni", OR, chemin([(x, y, z) for (x, z, y) in q], [0.20] * 7), tuple(np.min([(x, y, z) for (x, z, y) in q], axis=0) - 0.5), tuple(np.max([(x, y, z) for (x, z, y) in q], axis=0) + 0.5), 0.17, 420))
    # un grand tapis
    for i, (r, c) in enumerate(((8.6, "b0503f"), (8.0, "f2d6a0"), (7.6, "b0503f"), (4.4, "f2d6a0"), (4.1, "4f7f8f"))):
        P.append(couronne("crepi", c, 0.001, r, -0.2, 0.02 + 0.012 * i))
    return P, S


def lustre():
    """Une grande roue de laiton, pendue sous le dôme : on y tient à plusieurs."""
    y, r = LUSTRE
    f = unir(tour([(-0.5, 0.5), (-0.34, r - 0.5), (-0.1, r), (0.0, r)]), tour([(-1.3, 0.25), (-0.4, 1.1)]))
    P, S = solide("uni", "d9b25e", f, (-r - 0.4, -1.6, -r - 0.4), (r + 0.4, 0.3, r + 0.4), 0.15, 2600)
    P.append(couronne("uni", "b0503f", 0.001, r - 0.55, -0.1, 0.03))
    P.append(P_("uni", OR, anneau((0, 0.05, 0), r - 0.12, 0.14), (-r - 0.3, -0.3, -r - 0.3), (r + 0.3, 0.4, r + 0.3), 0.10, 1300))
    for i in range(8):
        x, z = pol(45 * i + 22.5, r + 0.35)
        P.append(P_("uni", CREME, tour([(-0.2, 0.22), (1.1, 0.20)], (x, 0, z)), (x - 0.4, -0.4, z - 0.4), (x + 0.4, 1.3, z + 0.4), 0.09, 140))
        P.append(P_("uni", "d9b25e", tour([(-0.5, 0.1), (-0.25, 0.42), (-0.1, 0.42)], (x, 0, z)), (x - 0.6, -0.7, z - 0.6), (x + 0.6, 0.1, z + 0.6), 0.09, 140))
        P.append(P_("verre", "ffc04a", tour([(1.1, 0.02), (1.3, 0.14), (1.7, 0.01)], (x, 0, z)), (x - 0.3, 1.0, z - 0.3), (x + 0.3, 1.9, z + 0.3), 0.05, 90))
    for i in range(3):
        x, z = pol(120 * i + 60, r - 0.2)
        P.append(P_("uni", "8d8a99", boudin((x, 0, z), (0, 13.0, 0), 0.07), (-abs(x) - 0.3, -0.2, -abs(z) - 0.3), (abs(x) + 0.3, 13.3, abs(z) + 0.3), 0.09, 200))
    return P, S


def chariot():
    """L'échelle de la bibliothèque : elle court sur son rail, un petit balcon à ses pieds."""
    y = Y[3]
    r = 13.55
    P = [P_("bois", "d9a066", boite((0, y - 0.14, r), (1.25, 0.14, 1.0), 0.08), (-1.6, y - 0.5, r - 1.3), (1.6, y + 0.2, r + 1.3), 0.10, 420)]
    P.append(P_("bois", SOMBRE, unir(*[boudin((s * 0.62, y - 0.1, r + 1.0), (s * 0.62, y + 6.4, r + 1.9), 0.09) for s in (-1, 1)], *[boudin((-0.62, y + 0.55 * j, r + 1.0 + 0.077 * j), (0.62, y + 0.55 * j, r + 1.0 + 0.077 * j), 0.06) for j in range(1, 12)],
                                    *[boudin((s * 1.15, y, r - 0.9), (s * 0.62, y - 1.4, r + 1.0), 0.07) for s in (-1, 1)], boudin((-0.62, y - 1.4, r + 1.0), (0.62, y - 1.4, r + 1.0), 0.07), *[boudin((s * 0.62, y - 1.4, r + 1.0), (s * 0.62, y, r + 1.0), 0.07) for s in (-1, 1)]),
                (-1.6, y - 1.8, r - 1.3), (1.6, y + 6.7, r + 2.2), 0.10, 1500))
    P.append(P_("uni", OR, unir(*[anneau((s * 0.62, y + 6.4, r + 1.9), 0.22, 0.09, rot(0, 0, 90)) for s in (-1, 1)]), (-1.2, y + 5.9, r + 1.4), (1.2, y + 6.9, r + 2.4), 0.07, 260))
    return P, [dur((-1.25, y - 0.28, r - 1.0), (1.25, y, r + 1.0))]


def lunettes():
    """Les lunettes de quelqu'un de très grand, posées debout : on passe dessous."""
    f = unir(*[anneau((s * 2.1, 1.75, 0), 1.6, 0.16, rot(90, 0, 0)) for s in (-1, 1)], chemin([(-0.55, 2.1, 0), (0, 2.5, 0.05), (0.55, 2.1, 0)], [0.13] * 3), *[chemin([(s * 3.65, 2.1, 0), (s * 3.85, 2.2, -1.5), (s * 3.8, 1.9, -4.2), (s * 3.7, 0.2, -5.0)], [0.12] * 4) for s in (-1, 1)])
    return vrai(([P_("uni", "4a3b3b", f, (-4.3, -0.1, -5.4), (4.3, 3.6, 0.5), 0.12, 2200)], []))


def encrier_():
    P, S = solide("uni", "3f5f8f", lambda p: smax(tour([(0, 1.7), (0.4, 2.0), (1.9, 1.8), (2.3, 1.0), (2.8, 1.0), (2.9, 1.15), (3.1, 1.15)])(p), -tour([(2.4, 0.8), (3.4, 0.85)])(p), 0.05), (-2.3, -0.2, -2.3), (2.3, 3.4, 2.3), 0.13, 1200)
    P.append(P_("uni", "2c2430", tour([(2.4, 0.82), (2.75, 0.82)]), (-1, 2.2, -1), (1, 3.0, 1), 0.10, 140))
    q = chemin([(0.2, 2.2, 0), (1.0, 4.4, 0.3), (2.2, 7.2, 0.5), (4.0, 9.6, 0.4)], [0.10, 0.12, 0.10, 0.05])
    plume = lambda p: np.maximum(np.abs(p[:, 2] - 0.3 - 0.05 * p[:, 1]) - 0.07, np.linalg.norm((p - V(2.6, 7.4, 0.4)) @ rot(0, 0, -38) / V(1.0, 2.9, 9.0), axis=1) - 1.0)
    P.append(P_("uni", "f7ecd6", unir(q, plume), (-0.4, 2.0, -0.8), (5.6, 10.6, 1.4), 0.11, 1200))
    return P, S


def globe():
    b = boule((0, 3.6, 0), 2.1)
    P, S = solide("uni", "4f86a8", b, (-2.4, 1.2, -2.4), (2.4, 6.0, 2.4), 0.2, 900)
    terres = unir(*[oeuf(tuple(V(0, 3.6, 0) + 2.02 * V(math.sin(u) * math.cos(w), math.sin(w), math.cos(u) * math.cos(w))), (0.95 * k, 0.75 * k, 0.95 * k)) for (u, w, k) in ((0.3, 0.4, 1.0), (1.5, -0.2, 0.9), (2.7, 0.5, 1.1), (3.9, -0.4, 0.8), (5.0, 0.2, 1.0), (0.9, 1.1, 0.7), (4.4, 0.9, 0.6))])
    P.append(P_("uni", "8fb35a", lambda p: np.maximum(terres(p), b(p) - 0.06), (-2.4, 1.2, -2.4), (2.4, 6.0, 2.4), 0.13, 1500))
    pied = unir(tour([(0, 1.7), (0.35, 1.5), (0.6, 0.35), (1.3, 0.3)]), anneau((0, 3.6, 0), 2.35, 0.13, rot(90, 25, 0)))
    P.append(P_("uni", OR, pied, (-2.8, -0.1, -2.8), (2.8, 6.4, 2.8), 0.13, 1300))
    S.append(maille(tour([(0, 1.7), (0.35, 1.5), (0.6, 0.4), (1.6, 0.3)]), (-2, -0.3, -2), (2, 1.8, 2), 0.25, 160))
    return P, S


def pile():
    """Des livres posés à plat, en escalier."""
    P, S = [], []
    y = 0.0
    for (l, p, h, c, dx, a) in ((3.0, 2.3, 1.0, "4f86a8", 0.0, 8), (2.6, 2.0, 0.9, "c4553d", 0.5, -10), (2.0, 1.6, 1.0, "d9b25e", 0.9, 14)):
        Q = rot(0, a, 0)
        c0 = (dx, y + h / 2, 0)
        couv = unir(boite((dx, y + 0.11, 0), (l, 0.11, p), 0.06, Q), boite((dx, y + h - 0.11, 0), (l, 0.11, p), 0.06, Q), boite(tuple(V(*c0) + Q @ V(-l + 0.1, 0, 0)), (0.16, h / 2, p), 0.10, Q))
        lo, hi = (dx - l - 1, y - 0.2, -p - 1), (dx + l + 1, y + h + 0.2, p + 1)
        P += [P_("uni", c, couv, lo, hi, 0.10, 1500), P_("uni", "efe2c4", boite(c0, (l - 0.18, h / 2 - 0.12, p - 0.2), 0.04, Q), lo, hi, 0.14, 200)]
        d = dur((-l, -h / 2, -p), (l, h / 2, p))
        S.append((d[0] @ Q.T + V(*c0), d[1], d[2]))
        y += h
    return P, S


def bibliotheque():
    N = Niveau()
    P, S = rayonnages()
    lots = np.array_split(np.arange(len(P)), 6)
    for i, l in enumerate(lots):
        N.bati("rayons%d" % i, [P[j] for j in l], S if i == 0 else [], (0, 0, 0), 0)
    N.bati("coque", *coque(), (0, 0, 0), 0)
    N.bati("lustre", *lustre(), (0, LUSTRE[0], 0), 0)
    fen = [k for k in B.fenetre(l=1.5, h=1.45, volets=False, fleurs=False)]
    for (k, a) in FENETRES:
        x, z = pol(a, R + 0.15)
        N.bati("fenetre", gros((fen, []), 2.6)[0], [], (x, Y[k] + 0.5, z), a + 180)
    for (n, m, a, r, t) in (("lunettes", lunettes(), 118, 7.6, 60), ("encrier", encrier_(), 150, 10.3, 200), ("globe", globe(), 318, 10.4, 40), ("pile", pile(), 252, 9.4, 70),
                            ("pupitre", gros(M.table(1.0, 0.72, "8a4f2f"), 4.4), 66, 9.4, 0), ("tabouret", vrai(gros(M.tabouret("c4553d"), 6.0)), 36, 10.0, 0)):
        x, z = pol(a, r)
        N.bati(n, *m, (x, 0, z), t)
    N.bati("cube", *pays.cube("f7ecd6", "c4553d"), (-3.6, 0, 7.6), 32)                     # un dé perdu sous les tables : on s'y assoit
    x, z = pol(66, 9.4)
    h = 0.72 * 4.4
    N.bati("registre", *vrai(([P_("uni", "8a5233", boite((0, 0.09, 0), (2.2, 0.09, 1.5), 0.06), (-2.5, -0.1, -1.8), (2.5, 0.4, 1.8), 0.11, 260),
                               P_("uni", "f7ecd6", lambda p: np.maximum(np.abs(p[:, 1] - 0.16 - 0.24 * np.sin(np.clip(np.abs(p[:, 0]) / 2.1, 0, 1) * 3.1)) - 0.10, np.maximum(np.abs(p[:, 0]) - 2.05, np.abs(p[:, 2]) - 1.36)), (-2.4, -0.1, -1.7), (2.4, 0.8, 1.7), 0.09, 700)], [])), (x, h, z), 246)
    # le grand livre ouvert, sur son bras de bois : il renvoie vers le haut
    x, z = pol(*PAGE)
    N.bati("bras", *vrai(([P_("bois", SOMBRE, unir(boudin((0, -0.1, 0), (0, -0.4, 3.6), 0.20), boudin((0, -0.1, 0), (0, -2.6, 3.6), 0.16)), (-0.5, -3.0, -0.4), (0.5, 0.3, 4.1), 0.11, 420)], [])), (x, Y[4] + 0.0, z), PAGE[0])
    N.bati("chariot", *chariot(), (0, 0, 0), 121, mobile=dict(type="arc", angle=118, duree=19.0))

    O = []

    def ob(genre, x, y, z, **k):
        O.append(dict(genre=genre, pos=[round(float(x), 3), round(float(y), 3), round(float(z), 3)], **k))

    def oa(genre, a, r, y, **k):
        x, z = pol(a, r)
        ob(genre, x, y, z, **k)
    ob("sortie", 0, 0, 12.6, vers="maison_biblio")
    ob("gardelivres", 0, 0, 0, durees=DUREES)
    for q in VIFS:
        d = dict(l=round(q["l"] - 0.04, 3), h=q["h"], p=q.get("p", 2.1), couleur=("d9b25e" if q.get("etoile") else COUL[int(q["a"]) % 8]), sort=q.get("sort", 0.35 if q.get("etoile") else 3.1))
        for c in ("etoile", "cle", "rang", "cycle", "phase", "si", "envers"):
            if c in q:
                d["quand" if c == "si" else c] = q[c]
        if q.get("cle") in ("a", "b", "d") and not q.get("etoile"):
            d["quand"] = "biblio_haut"                                  # (une fois en haut, l'escalier du bas reste sorti)
        oa("livre", q["a"], R, Y[q["k"]], angle=round(q["a"] + 180, 2), **d)
    oa("page", PAGE[0], PAGE[1], Y[4], angle=PAGE[0] + 180, force=23.4, etape="biblio_haut")
    oa("eclat", 270, 17.3, Y[3] + 1.35, id=0, nom="Le livre jamais rendu")
    oa("eclat", 0, 15.2, Y[6] + 1.35, id=1, nom="Le tout dernier rayon")
    ob("don", 0, LUSTRE[0], 0, don="secrets")
    x, z = pol(66, 9.4)
    ob("curieux", x, h, z, texte=["Le registre des emprunts. « Le Manuel du parfait pinceau : rendu. Les Vingt-quatre bleus : rendu. »", "« Histoire d'un petit bonhomme : jamais rendu. Rangé à l'envers au quatrième rayon, pour qu'on ne le voie plus. G. »"], portee=3.0)
    ob("curieux", *[(q[0], 0.8, q[1]) for q in [pol(202, 13.6)]][0], texte=["Un dos tout doré, un peu usé au milieu. On dirait qu'on a tapé dessus souvent."], portee=2.0)
    p6, p0 = pol(12, 13.2), pol(120, 9.0)
    ob("courant", 0, 0, 0, cle="eclat:bibliotheque:1", v=13.0, pts=[[p6[0], Y[6] + 1.6, p6[1]], [*pol(60, 10.0)[:1], 27.6, pol(60, 10.0)[1]], [pol(130, 9.0)[0], 19.0, pol(130, 9.0)[1]], [pol(220, 8.0)[0], 10.0, pol(220, 8.0)[1]], [pol(300, 5.0)[0], 4.0, pol(300, 5.0)[1]], [0.0, 1.2, 3.0]],
       vue=[-8.0, 20.0, -8.0, 4.0, 14.0, 6.0], dit="Mille pages se mettent à voler : elles redescendent jusqu'au tapis")
    for (a, r, y) in ((199, 13.4, 0.8), (206, 13.4, 2.6), (217.4, 13.4, 4.3), (235, 15.2, Y[1] + 0.7), (255, 15.2, Y[1] + 0.7), (275, 15.2, Y[1] + 0.7), (296, 13.6, Y[1] + 2.5), (308.5, 13.6, Y[1] + 4.2), (345, 15.2, Y[2] + 0.7), (5, 15.2, Y[2] + 0.7),
                      (39.4, 13.4, Y[2] + 2.5), (63, 13.4, Y[2] + 4.2), (95, 15.2, Y[3] + 0.7), (140, 13.6, Y[3] + 1.2), (160, 13.6, Y[3] + 2.3), (180, 13.6, Y[3] + 1.2), (200, 13.6, Y[3] + 2.3), (220, 13.6, Y[3] + 1.2), (320, 15.2, Y[4] + 0.7), (342, 15.2, Y[4] + 0.7), (8, 15.2, Y[4] + 0.7),
                      (60, 12.3, Y[4] + 5.0), (60, 12.3, Y[4] + 7.0), (120, 15.2, Y[5] + 0.7), (150, 15.2, Y[5] + 0.7), (180, 11.0, Y[5] + 1.8), (225, 15.2, Y[5] + 0.7), (300, 15.2, Y[6] + 0.7), (330, 15.2, Y[6] + 0.7)):
        oa("goutte", a, r, y)
    for (a, r, y, e) in ((132.6, 8.56, 0.1, "bleu"), (168, 8.0, 0.1, "orange"), (110, 15.2, Y[5] + 0.1, "violet")):
        oa("tache", a, r, y, encre=e)
    for (a, r, y) in ((285, 6.5, 0.1), (256, 15.2, Y[1] + 0.05), (344, 15.2, Y[2] + 0.05), (92, 15.2, Y[4] + 0.05), (215, 15.2, Y[5] + 0.05), (322, 15.2, Y[6] + 0.05)):
        oa("punaise", a, r, y)
    ob("lumiere", 0, LUSTRE[0] + 2.4, 0, couleur="ffd9a0", portee=22.0, force=1.8)
    oa("lumiere", 66, 8.0, 7.0, couleur="ffd9a0", portee=14.0, force=1.4)
    oa("lumiere", 270, 16.8, Y[3] + 3.2, couleur="ffe08a", portee=6.0, force=1.6)
    pt = lambda a, r, y: [round(pol(a, r)[0], 3), round(y, 3), round(pol(a, r)[1], 3)]
    ch = dict(a=[pt(199.6, 13.2, 0), pt(205.8, 13.7, 1.75), pt(217.4, 13.7, 3.45), pt(227, 15.2, Y[1])], b=[pt(289, 15.1, Y[1]), pt(295.4, 13.7, Y[1] + 1.75), pt(308.4, 13.7, Y[1] + 3.45), pt(318, 15.2, Y[2])],
              c=[pt(16, 15.2, Y[2]), pt(25, 13.7, Y[2] + 1.75), pt(39.4, 13.7, Y[2] + 1.75), pt(50, 13.7, Y[2] + 3.45), pt(63, 13.7, Y[2] + 3.45), pt(73, 15.2, Y[3])], d=[pt(290, 15.1, Y[3]), pt(297, 13.7, Y[3] + 1.75), pt(309, 13.7, Y[3] + 3.45), pt(318.5, 15.2, Y[4])],
              e=[pt(172, 15.1, Y[5]), pt(180, 14.0, Y[5] + 1.05), pt(180, 9.4, Y[5] + 1.05), pt(180, 1.9, LUSTRE[0])], f=[pt(260.6, 15.1, Y[5]), pt(267.4, 13.7, Y[5] + 1.75), pt(279, 13.7, Y[5] + 3.45), pt(287, 15.2, Y[6])],
              chariot=[pt(112, 14.9, Y[3]), pt(248, 15.0, Y[3])], page=[pt(PAGE[0], PAGE[1], Y[4] + 0.6), pt(PAGE[0], 15.3, Y[5])], niche=[pt(270, 15.1, Y[3]), pt(270, 17.0, Y[3])])
    infos = dict(titre="La Bibliothèque géante", arrivee=[0.0, 0.3, 8.6], angle=180, fond=-20, rayon=90, rayon_eclat=22, musique="biblio", ambiance="biblio", retour="maison_biblio", maillages=[], herbes=[], eaux=[],
                 objets=O, eclats=2, carte=[-20, -20, 20, 20], chemins=ch, batis=N.batis, taille=N.n)
    open(os.path.join(SORTIE, "bibliotheque.bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    perles.semer("bibliotheque", infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, "bibliotheque.json"), "w"), ensure_ascii=False)
    print("bibliotheque : %d bâtis, %dk triangles, %d objets, %.1f Mo" % (len(N.batis), sum(s["nt"] for b in N.batis for s in b["surfaces"]) // 1000, len(O), N.n / 1e6))


if __name__ == "__main__":
    bibliotheque()
