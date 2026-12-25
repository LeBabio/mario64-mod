#!/usr/bin/env python3
"""
Les autres maisons : une pièce derrière chaque porte du jeu. Mêmes règles que maisons.py (des pièces rondes, meublées avec ses meubles).
Chacune a une raison de s'ouvrir, une chose à regarder et une petite bêtise.

    python3 outils/chez.py [auberge …]      # puis : godot --headless --path jeu -s outils/lods.gd -- maison_auberge …
"""
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from contextlib import contextmanager

import numpy as np

import bati as B
import maisons as M
from bati import Piece, arche, maille, ry, smax
from bourg import P_, tonneau
from coulisses import mannequin, nappe
from maisons import (BOIS, CREME, LIVRES, OR, SOMBRE, Assise, Salle, barque, chien_dessine, commode, comptoir, cheminee_, cube, escabeau, etagere, feuille,
                     fenetres, horloge, lit, lits_superposes, miroir_pied, ourson, pave, plante, sac, solide, suspension, table, tableau, tabouret, trait)
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

VERT, CORDE = "5f9c3f", "8a6a4a"


@contextmanager
def taille(a, z, h=M.H):
    """Une pièce plus grande (ou plus petite) que les autres."""
    avant = (M.A, M.Z, M.H)
    M.A, M.Z, M.H = a, z, h
    try:
        yield
    finally:
        M.A, M.Z, M.H = avant


class Ronde(Salle):
    """Une pièce ronde, avec son plafond et ses trois poutres en étoile."""
    def __init__(self, nom, r, haut, mur, bas, **k):
        super().__init__(nom, mur, bas, poutres=False, rond=r, haut=haut, **k)
        self.R, self.haut = r, haut
        self.plateau(haut, ("f3e6cf", "eee0c6"), -1)
        for a in (0, 60, 120):
            self.P.append(P_("bois", SOMBRE, boite((0, haut - 0.06, 0), (r - 0.05, 0.16, 0.14), 0.05, ry(a)), (-r, haut - 0.4, -r), (r, haut + 0.2, r), 0.12, 260))

    def contre(self, m, a, d=0.36, y=0.0):
        """Contre le mur courbe : a, l'angle depuis le nord, vers l'est ; d, de combien le meuble s'avance."""
        q = self.R - d
        self.pose(m, q * math.sin(math.radians(a)), -q * math.cos(math.radians(a)), -a, y)

    def sur_mur(self, P, a, y):
        self.mur(P, 0, -a, y)

    def en(self, a, r):
        return r * math.sin(math.radians(a)), -r * math.cos(math.radians(a))


# ------------------------------------------------------------------------------------------------ des petites choses
def corde(pts, r=0.016, c=CORDE):
    """Une ficelle, d'un point au suivant."""
    Q = np.array(pts, float)
    k = np.linspace(0, 1, len(Q))
    d = Q[-1] - Q[0]
    a = V(0, 1, 0) if abs(d[1]) < 0.7 * np.linalg.norm(d) else V(1, 0, 0)
    n = np.cross(d, a) / np.linalg.norm(np.cross(d, a))
    b = np.cross(n, d) / np.linalg.norm(np.cross(n, d))
    f = lambda u, v: tuple(np.interp(u, k, Q[:, i]) + r * (np.cos(v * 2 * math.pi) * n[i] + np.sin(v * 2 * math.pi) * b[i]) for i in range(3))
    m = nappe("uni", c, f, max(1, (len(Q) - 1)), 6)
    dehors = m.v - np.stack([np.interp(np.repeat(np.linspace(0, 1, max(1, len(Q) - 1) + 1), 7), k, Q[:, i]) for i in range(3)], 1)
    return m if (m.n * dehors).sum() > 0 else nappe("uni", c, f, max(1, (len(Q) - 1)), 6, True)


def bouquet(c="e8566c", h=0.42, r=0.20, n=9, coeur="ffe08a"):
    T, F, C = [], [], []
    for i in range(n):
        a, u = i * 2.4, math.sqrt((i + 0.5) / n)
        p = (r * u * math.cos(a), h * (1.08 - 0.34 * u * u), r * u * math.sin(a))
        T.append(boudin((p[0] * 0.25, 0, p[2] * 0.25), p, 0.016))
        F.append(oeuf(p, (0.085, 0.055, 0.085)))
        C.append(boule((p[0], p[1] + 0.045, p[2]), 0.034))
    b = ((-r - 0.12, -0.05, -r - 0.12), (r + 0.12, h * 1.3 + 0.1, r + 0.12))
    return [P_("uni", VERT, unir(*T), *b, 0.03, 320), P_("uni", c, fondre(0.02, *F), *b, 0.035, 90 * n), P_("uni", coeur, unir(*C), *b, 0.028, 40 * n)]


def seau(c="8fb7c9", fleurs="e8566c", k=1.0, coeur="ffe08a"):
    P = [P_("uni", c, lambda p: smax(tour([(0, 0.17), (0.40, 0.25)])(p), -tour([(0.08, 0.13), (0.45, 0.22)])(p), 0.02), (-0.32, -0.05, -0.32), (0.32, 0.46, 0.32), 0.035, 420)]
    P += [q.place((0, 0.14, 0)) for q in bouquet(fleurs, 0.55, 0.24, 10, coeur)]
    return [q.place(e=k) for q in P], [(v * k, n, t) for (v, n, t) in [maille(tour([(0, 0.24), (0.7, 0.24)]), (-0.4, -0.2, -0.4), (0.4, 0.9, 0.4), 0.11, 80)]]


def garnir(l, h, n, c, objets, graine=0, prof=0.55):
    """Une étagère, et ce qu'on pose dessus : objets(k, x, g) -> des pièces posées en y = 0."""
    g = np.random.default_rng(graine)
    P, S = etagere(l, h, prof, n, "rien", c)
    pas = (h - 0.16) / n
    for k in range(n):
        x = -l / 2 + 0.34
        while x < l / 2 - 0.26:
            q, e = objets(k, g)
            P += [m.place((x, 0.12 + pas * k, prof * 0.55)) for m in q]
            x += e
    return P, S


def casier(l=2.6, h=2.0, nx=7, ny=5, graine=0):
    """Le casier du facteur : une case par habitant, et des lettres qui dépassent."""
    g = np.random.default_rng(graine)
    dx, dy = (l - 0.12) / nx, (h - 0.12) / ny
    X, Y = [-l / 2 + 0.06 + dx * (i + 0.5) for i in range(nx)], [0.06 + dy * (j + 0.5) for j in range(ny)]
    trous = lambda p: np.max([np.min([np.abs(p[:, 0] - x) for x in X], 0) - dx / 2 + 0.028, np.min([np.abs(p[:, 1] - y) for y in Y], 0) - dy / 2 + 0.028, 0.08 - p[:, 2]], 0)
    f = lambda p: np.maximum(boite((0, h / 2, 0.22), (l / 2, h / 2, 0.22), 0.05)(p), -trous(p))
    P = [P_("bois", "b9773f", f, (-l / 2 - 0.1, -0.1, -0.1), (l / 2 + 0.1, h + 0.1, 0.6), 0.055, 2600)]
    lots = {}
    for x in X:
        for y in Y:
            for q in range(g.integers(0, 4)):
                c = ("fbf1dc", "f4c4c0", "bcd9e6", "f4dfa4")[g.integers(4)]
                lots.setdefault(c, []).append(boite((x - 0.09 + 0.055 * q, y - 0.02, 0.33), (0.012, dy * 0.30, 0.15), 0.008, rot(0, 0, g.uniform(-9, 9))))
    P += [P_("uni", c, unir(*q), (-l / 2, 0, 0.1), (l / 2, h, 0.6), 0.03, 40 * len(q)) for c, q in lots.items()]
    return P, [pave(None, (-l / 2, -0.2, 0), (l / 2, h, 0.46))]


def puzzle():
    """Mille pièces, toutes blanches. Il en manque une."""
    t = 0.19
    def bosse(p, a, b):
        i = np.floor(p[:, a] / t)
        return 0.030 * np.sin((p[:, b] / t) * math.pi) * np.where(i % 2 == 0, 1, -1)
    rainure = lambda p: np.minimum(np.abs((p[:, 0] + bosse(p, 2, 2) * 0 + 0.028 * np.sin(p[:, 2] / t * 2 * math.pi)) % t - t / 2), np.abs((p[:, 2] + 0.028 * np.sin(p[:, 0] / t * 2 * math.pi)) % t - t / 2))
    f = lambda p: np.maximum(smax(boite((0, 0.02, 0), (0.66, 0.02, 0.47), 0.012)(p), 0.010 - rainure(p) - np.maximum(0, 0.030 - p[:, 1]), 0.006), 0.10 - np.maximum(np.abs(p[:, 0] - 0.29), np.abs(p[:, 2] - 0.095)))
    P = [P_("uni", "f7f5ef", f, (-0.8, -0.03, -0.6), (0.8, 0.08, 0.6), 0.018, 5200)]
    g = np.random.default_rng(3)
    for k in range(6):
        a = g.uniform(0, 6.28)
        q = (0.92 * math.cos(a) * 0.86, 0, 0.92 * math.sin(a) * 0.80)
        P.append(P_("uni", "f7f5ef", unir(boite((0, 0.016, 0), (0.075, 0.016, 0.075), 0.01), oeuf((0.10, 0.016, 0), (0.035, 0.016, 0.035))), (-0.15, -0.03, -0.15), (0.2, 0.07, 0.15), 0.022, 90).place(q, ry(g.uniform(0, 360))))
    return P, []


def lampion(c="ffb35a", fil=0.8, r=0.24, monture="4a3b3b"):
    """Une lanterne d'Ambre, au bout de son fil (accrochée en y = 0)."""
    y = -fil - r
    A_ = np.arange(6) * math.pi / 3
    P = [corde([(r * q * math.cos(a), y + h * r, r * q * math.sin(a)) for (q, h) in ((0.5, 1.0), (0.86, 0.62), (1.03, 0.0), (0.86, -0.62), (0.5, -1.0))], 0.012, monture) for a in A_]
    P += revolution(monture, [(y + r * 0.86, r * 0.62), (y + r * 1.04, r * 0.60), (y + r * 1.22, r * 0.16), (y + r * 1.24, 0.0)], 14) + revolution(monture, [(y - r * 0.86, r * 0.62), (y - r * 1.06, r * 0.55), (y - r * 1.07, 0.0)], 14)
    return P + ([corde([(0, 0, 0), (0, -fil, 0)], 0.012, monture)] if fil > 0.05 else []) + [
            P_("verre", c, oeuf((0, y, 0), (r * 0.94, r * 0.98, r * 0.94)), (-r, y - r - 0.05, -r), (r, y + r + 0.05, r), 0.06, 220)], []


def marmite():
    f = lambda p: smax(oeuf((0, 0.42, 0), (0.52, 0.44, 0.52))(p), np.maximum(p[:, 1] - 0.66, -oeuf((0, 0.46, 0), (0.45, 0.38, 0.45))(p)), 0.02)
    P = [P_("uni", "4a4652", unir(f, anneau((0, 0.67, 0), 0.47, 0.045), *[boudin((0.30 * math.cos(a), 0.12, 0.30 * math.sin(a)), (0.38 * math.cos(a), 0.0, 0.38 * math.sin(a)), 0.05) for a in (0.5, 2.6, 4.7)]), (-0.65, -0.05, -0.65), (0.65, 0.8, 0.65), 0.05, 1100),
         P_("uni", "e6953c", oeuf((0, 0.56, 0), (0.45, 0.035, 0.45)), (-0.5, 0.45, -0.5), (0.5, 0.65, 0.5), 0.045, 260),
         P_("uni", VERT, unir(*[oeuf((0.22 * math.cos(a), 0.60, 0.22 * math.sin(a)), (0.06, 0.025, 0.045)) for a in (0.3, 2.0, 4.4)]), (-0.4, 0.5, -0.4), (0.4, 0.7, 0.4), 0.03, 120),
         P_("bois", BOIS, unir(boudin((0.10, 0.55, 0.05), (0.46, 1.10, 0.18), 0.028)), (0, 0.4, -0.1), (0.6, 1.2, 0.3), 0.04, 120)]
    return P, [maille(tour([(0, 0.45), (0.7, 0.5)]), (-0.7, -0.2, -0.7), (0.7, 0.9, 0.7), 0.13, 120)]


def bol(c="4f86c8", soupe="e6953c"):
    P = [P_("uni", c, lambda p: np.maximum(np.abs(np.linalg.norm(p - V(0, 0.16, 0), axis=1) - 0.14) - 0.022, p[:, 1] - 0.16), (-0.2, -0.05, -0.2), (0.2, 0.22, 0.2), 0.028, 260)]
    if soupe:
        P.append(P_("uni", soupe, oeuf((0, 0.12, 0), (0.125, 0.02, 0.125)), (-0.15, 0.08, -0.15), (0.15, 0.16, 0.15), 0.025, 100))
    return P, []


def chou(k=1.0):
    """Un chou grand comme un fauteuil : on s'assoit dessus."""
    P = [P_("uni", "a5cf6a", oeuf((0, 0.34, 0), (0.44, 0.24, 0.44)), (-0.6, -0.05, -0.6), (0.6, 0.8, 0.6), 0.06, 300)]
    for (n, r, y, c, i) in ((7, 0.62, 0.22, "6ba33f", 64), (5, 0.48, 0.34, "86bb52", 46)):
        L = [oeuf(tuple(ry(360 * j / n) @ V(0, y, r)), (0.36, 0.30, 0.055), ry(360 * j / n) @ rot(i * 0.6, 0, 0)) for j in range(n)]
        P.append(P_("uni", c, fondre(0.02, *L), (-1.1, -0.1, -1.1), (1.1, 0.95, 1.1), 0.055, 1300))
    r = Assise(([q.place(e=k) for q in P], [(v * k, n, t) for (v, n, t) in [maille(tour([(0, 0.62), (0.52, 0.56)]), (-0.8, -0.2, -0.8), (0.8, 0.7, 0.8), 0.14, 160)]]))
    r.haut = 0.54 * k
    return r


def liane(l=3.0, h=2.6, graine=0, fleur=None):
    """Une plante qui grimpe au mur (au ras de z = 0)."""
    g = np.random.default_rng(graine)
    T, F, Q = [], [], []
    for k in range(4):
        x, y, L = -l * 0.35 + l * 0.24 * k, 0.0, []
        while y < h * g.uniform(0.75, 1.0):
            L.append((x, y, 0.06))
            x += g.uniform(-0.22, 0.22)
            y += 0.26
            F.append(oeuf((x + g.uniform(-0.16, 0.16), y, 0.10), (0.13, 0.09, 0.035), rot(0, 0, g.uniform(0, 180))))
            if fleur and g.random() < 0.22:
                Q.append(oeuf((x + g.uniform(-0.18, 0.18), y + 0.08, 0.15), (0.075, 0.075, 0.045)))
        T.append(chemin(L, [0.022] * len(L)))
    b = ((-l * 0.7, -0.1, -0.05), (l * 0.7, h + 0.5, 0.25))
    return [P_("uni", "5a7f3a", unir(*T), *b, 0.04, 700), P_("uni", "6fae4a", unir(*F), *b, 0.045, 60 * len(F))] + ([P_("uni", fleur, unir(*Q), *b, 0.04, 60 * len(Q))] if Q else [])


def piano():
    P, S = solide("bois", "7a4a34", unir(boite((0, 0.62, 0.22), (0.85, 0.62, 0.22), 0.05), boite((0, 0.64, 0.46), (0.85, 0.07, 0.22), 0.04), *[boudin((x, 0, 0.60), (x, 0.6, 0.60), 0.045) for x in (-0.76, 0.76)]), (-1.0, -0.1, -0.1), (1.0, 1.35, 0.8), 0.06, 900)
    touches = lambda p: np.maximum(boite((0, 0.72, 0.52), (0.74, 0.022, 0.13), 0.012)(p), 0.010 - np.abs((p[:, 0] + 0.74) % 0.10 - 0.05) - np.maximum(0, 0.725 - p[:, 1]))
    P.append(P_("uni", "fffaf0", touches, (-0.8, 0.68, 0.35), (0.8, 0.76, 0.7), 0.02, 1100))
    P.append(P_("uni", "f7ecd6", boite((0, 1.0, 0.47), (0.30, 0.17, 0.012), 0.01, rot(-14, 0, 0)), (-0.4, 0.75, 0.35), (0.4, 1.25, 0.6), 0.035, 90))
    return P, S


def contrebasse(c="a85a34"):
    f = fondre(0.10, oeuf((0, 0.52, 0), (0.40, 0.42, 0.17)), oeuf((0, 1.02, 0), (0.30, 0.32, 0.15)))
    P, S = solide("bois", c, f, (-0.6, -0.05, -0.3), (0.6, 1.5, 0.3), 0.055, 800)
    P.append(P_("uni", "4a3328", unir(boudin((0, 1.1, 0.13), (0, 2.05, 0.10), 0.045), oeuf((0, 2.15, 0.10), (0.08, 0.13, 0.08)), *[boudin((-0.10 * q, 2.08, 0.10), (0.10 * q, 2.10, 0.10), 0.02) for q in (1, 1.4)], boite((0, 0.62, 0.18), (0.13, 0.06, 0.03), 0.02),
                                      *[chemin([(x + 0.05 * q, 0.82, 0.155), (x, 0.70, 0.165), (x - 0.05 * q, 0.56, 0.175)], [0.014] * 3) for (x, q) in ((-0.19, 1), (0.19, -1))]), (-0.4, 0.4, -0.05), (0.4, 2.35, 0.3), 0.03, 900))
    P.append(P_("uni", "fff3df", unir(*[boudin((x, 0.60, 0.21), (x * 0.6, 2.05, 0.155), 0.007) for x in (-0.05, 0.0, 0.05)]), (-0.1, 0.5, 0.1), (0.1, 2.1, 0.25), 0.02, 240))
    return P, S


def tambour(c="e2564a", r=0.42, h=0.5):
    P, S = solide("uni", c, tour([(0.0, r * 0.94), (0.05, r), (h - 0.05, r), (h, r * 0.94)]), (-r - 0.1, -0.1, -r - 0.1), (r + 0.1, h + 0.1, r + 0.1), 0.06, 420)
    P += [P_("uni", CREME, tour([(h - 0.02, r * 0.92), (h + 0.02, r * 0.90)]), (-r, h - 0.1, -r), (r, h + 0.1, r), 0.045, 160), P_("uni", OR, unir(anneau((0, 0.07, 0), r, 0.03), anneau((0, h - 0.06, 0), r, 0.03), *[boudin((r * 1.01 * math.cos(a), 0.08, r * 1.01 * math.sin(a)), (r * 1.01 * math.cos(a + 0.35), h - 0.07, r * 1.01 * math.sin(a + 0.35)), 0.014) for a in np.arange(9) * 0.698]), (-r - 0.1, 0, -r - 0.1), (r + 0.1, h, r + 0.1), 0.035, 700)]
    r_ = Assise((P, S))
    r_.haut = h
    return r_


def gramophone():
    P, S = solide("bois", "8a4f2f", boite((0, 0.14, 0), (0.30, 0.14, 0.26), 0.05), (-0.4, -0.05, -0.4), (0.4, 0.35, 0.4), 0.06, 260)
    P += [q.place((-0.10, 0.42, -0.08), rot(48, 20, 0)) for q in revolution(OR, [(0, 0.03), (0.20, 0.06), (0.40, 0.14), (0.52, 0.24), (0.60, 0.40)])]
    P.append(P_("uni", "2e2430", tour([(0.28, 0.20), (0.31, 0.20)]), (-0.3, 0.2, -0.3), (0.3, 0.4, 0.3), 0.04, 160))
    return P, S


def fusee_(c="e2564a", c2="ffe08a", h=0.62):
    b = ((-0.2, -0.05, -0.2), (0.2, h + 0.4, 0.2))
    return [P_("uni", c, tour([(0.14, 0.10), (h, 0.10)]), *b, 0.045, 180), P_("uni", c2, tour([(h, 0.14), (h + 0.26, 0.01)]), *b, 0.04, 160), P_("uni", CREME, unir(anneau((0, 0.26, 0), 0.10, 0.018), anneau((0, h - 0.1, 0), 0.10, 0.018)), *b, 0.03, 160),
            P_("bois", BOIS, boudin((0.10, 0, 0), (0.10, h * 0.8, 0), 0.016), *b, 0.03, 60)]


def etabli(l=2.2):
    P, S = solide("bois", "9a6a44", unir(boite((0, 0.90, 0), (l / 2, 0.07, 0.42), 0.04), *[boite((x, 0.42, z), (0.07, 0.42, 0.07), 0.03) for x in (-l / 2 + 0.14, l / 2 - 0.14) for z in (-0.28, 0.28)], boite((0, 0.28, 0), (l / 2 - 0.12, 0.04, 0.32), 0.03)), (-l / 2 - 0.1, -0.1, -0.6), (l / 2 + 0.1, 1.1, 0.6), 0.07, 900)
    P.append(P_("uni", "6f7683", unir(boite((-l / 2 + 0.34, 1.10, 0.22), (0.15, 0.10, 0.12), 0.03), boite((-l / 2 + 0.34, 1.10, 0.46), (0.15, 0.10, 0.05), 0.03), boudin((-l / 2 + 0.34, 1.06, 0.3), (-l / 2 + 0.34, 1.06, 0.62), 0.03)), (-l / 2, 0.9, 0), (-l / 2 + 0.7, 1.3, 0.8), 0.045, 320))
    return P, [pave(None, (-l / 2, -0.2, -0.42), (l / 2, 0.97, 0.42))]


def outils_ranges(c="6f7683"):
    """Du plus petit au plus grand, au mur."""
    L = [unir(boudin((0.32 * k, 0, 0.05), (0.32 * k, 0.34 + 0.10 * k, 0.05), 0.026), boite((0.32 * k, 0.36 + 0.10 * k, 0.07), (0.07 + 0.012 * k, 0.045 + 0.008 * k, 0.05), 0.02)) for k in range(6)]
    return [P_("uni", c, unir(*L), (-0.2, -0.1, -0.05), (1.9, 1.1, 0.2), 0.03, 1100).place((-0.8, 0, 0))]


def drape(l=1.0, h=1.0, p=0.6, c="f4efe6", graine=0):
    """Un meuble sous un drap : on devine ce que c'est, ou pas."""
    g = np.random.default_rng(graine)
    a = g.uniform(0, 6)
    pli = lambda q: 0.045 * np.sin(np.arctan2(q[:, 0] / l, q[:, 2] / p) * 11 + a) * np.clip((h - q[:, 1]) * 1.6, 0, 1)
    f = lambda q: boite((0, h / 2, 0), (l / 2, h / 2, p / 2), 0.16)(q) - pli(q) - 0.10 * np.clip(0.35 - q[:, 1], 0, 0.35)
    m = 0.25
    return [P_("crepi", c, f, (-l / 2 - m, -0.02, -p / 2 - m), (l / 2 + m, h + 0.15, p / 2 + m), 0.055, 1300)], [pave(None, (-l / 2, -0.2, -p / 2), (l / 2, h, p / 2))]


def coussin(c="e98a7c", l=0.55, h=0.22, p=0.42):
    f = lambda q: boite((0, h, 0), (l, h, p), min(h, p) * 0.75)(q) + 0.05 * np.clip(np.abs(q[:, 0]) / l * np.abs(q[:, 2]) / p, 0, 1) - 0.02
    return [P_("crepi", c, f, (-l - 0.1, -0.05, -p - 0.1), (l + 0.1, 2 * h + 0.1, p + 0.1), 0.06, 420)], [pave(None, (-l, -0.1, -p), (l, 2 * h, p))]


def fauteuil(c="b8323a"):
    """Un fauteuil de théâtre."""
    P = [P_("uni", c, fondre(0.04, boite((0, 0.42, 0.04), (0.27, 0.09, 0.26), 0.07), boite((0, 0.80, -0.24), (0.29, 0.40, 0.07), 0.07)), (-0.5, 0.1, -0.5), (0.5, 1.35, 0.5), 0.055, 420),
         P_("bois", "6b3f22", unir(*[boite((x, 0.32, 0.0), (0.04, 0.32, 0.26), 0.03) for x in (-0.33, 0.33)]), (-0.5, -0.05, -0.4), (0.5, 0.75, 0.4), 0.05, 260)]
    r = Assise((P, [pave(None, (-0.36, -0.2, -0.30), (0.36, 0.50, 0.30)), pave(None, (-0.30, 0.4, -0.32), (0.30, 1.18, -0.16))]))
    r.haut = 0.51
    return r


def roue_dentee(r=1.0, e=0.14, n=14, c="a8683c", trous=5):
    f = lambda p: np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 2]) - r - 0.075 * np.clip(np.sin(np.arctan2(p[:, 0], p[:, 2]) * n) * 3, -1, 1), np.abs(p[:, 1]) - e),
                             -np.min([np.hypot(p[:, 0] - r * 0.58 * math.cos(a), p[:, 2] - r * 0.58 * math.sin(a)) - r * 0.22 for a in np.arange(trous) * 2 * math.pi / trous], 0))
    return [P_("bois", c, f, (-r - 0.2, -e - 0.1, -r - 0.2), (r + 0.2, e + 0.1, r + 0.2), 0.06, 1500)]


def papier(tris, c):
    """Des triangles de papier plié : plats, et visibles des deux côtés."""
    v, n, t = [], [], []
    for q in tris:
        a, b, d = (V(*x) for x in q)
        m = np.cross(b - a, d - a)
        m = m / np.linalg.norm(m)
        for s in (1, -1):
            k = len(v)
            v += [a, b, d]
            n += [m * s] * 3
            t.append([k, k + 2, k + 1] if s > 0 else [k, k + 1, k + 2])       # (le moteur attend l'ordre inverse de la normale)
    return Piece("uni", c, np.array(v), np.array(n), np.array(t))


def oiseau_plie(c="fffaf0", k=1.0):
    """Un oiseau de papier plié, ailes ouvertes ; il regarde vers +z."""
    T = [((0, 0.02, 0.20), (0, -0.12, 0.02), (0, 0.06, -0.10)), ((0, -0.12, 0.02), (0, 0.06, -0.10), (0, -0.02, -0.16)), ((0, 0.02, 0.20), (0, 0.22, 0.30), (0, 0.05, 0.10)), ((0, 0.22, 0.30), (0, 0.17, 0.40), (0, 0.13, 0.28)), ((0, 0.05, -0.08), (0, 0.20, -0.36), (0, -0.04, -0.14))]
    A_ = [((0, 0.05, 0.12), (s * 0.26, 0.13, 0.06), (0, 0.06, -0.10)) for s in (-1, 1)] + [((0, 0.06, -0.10), (s * 0.26, 0.13, 0.06), (s * 0.46, 0.05, -0.12)) for s in (-1, 1)]
    return [q.place(e=k) for q in (papier(T, c), papier(A_, c))]


def revolution(c, profil, n=28, tex="uni"):
    """Une paroi mince, ouverte, tournée autour de y : [(y, r)...]."""
    y, r = np.array(profil, float).T
    k = np.linspace(0, 1, len(y))
    f = lambda u, v: (np.interp(v, k, r) * np.cos(u * 2 * math.pi), np.interp(v, k, y), np.interp(v, k, r) * np.sin(u * 2 * math.pi))
    return [nappe(tex, c, f, n, len(y) - 1, e) for e in (False, True)]


def rouleaux(n=7, graine=0):
    """Des toiles roulées, debout dans un tonneau."""
    g = np.random.default_rng(graine)
    P, S = tonneau()
    lots = {}
    for i in range(n):
        a, r = i * 2.4, 0.25 * math.sqrt((i + 0.4) / n)
        q = (r * math.cos(a), 0.3, r * math.sin(a))
        h = g.uniform(0.75, 1.25)
        lots.setdefault((CREME, "e6dcc8", "f4dfa4")[i % 3], []).append(boudin(q, (q[0] * 1.7, 0.6 + h, q[2] * 1.7), 0.055))
    return P + [P_("uni", c, unir(*L), (-0.7, 0.2, -0.7), (0.7, 2.2, 0.7), 0.04, 200 * len(L)) for c, L in lots.items()], S


def cadres_retournes(n=5):
    """Des tableaux posés contre le mur, la peinture de l'autre côté."""
    P = []
    for i in range(n):
        l, h = 0.55 + 0.10 * ((i * 7) % 4), 0.72 + 0.10 * ((i * 5) % 3)
        R, q = rot(-9 - i, 0, 0), (0.10 * i - 0.2, h * 0.99, 0.16 + 0.13 * i)
        cadre = unir(*[boite((s * l, 0, 0), (0.045, h, 0.035), 0.02) for s in (-1, 1)], *[boite((0, s * h, 0), (l + 0.045, 0.045, 0.035), 0.02) for s in (-1, 1)], boite((0, 0, 0), (l, 0.03, 0.02), 0.015))
        P += [P_("bois", "b9773f", cadre, (-l - 0.1, -h - 0.1, -0.1), (l + 0.1, h + 0.1, 0.1), 0.045, 420).place(q, R), P_("crepi", "e6dcc8", boite((0, 0, -0.01), (l, h, 0.03), 0.01), (-l - 0.1, -h - 0.1, -0.1), (l + 0.1, h + 0.1, 0.1), 0.05, 80).place(q, R)]
    return P, [pave(None, (-0.95, -0.2, 0), (0.95, 1.5, 0.35 + 0.13 * n))]


def chevalet(l=1.2, h=0.9, c="fffaf0", motif=()):
    P = [P_("bois", BOIS, unir(boudin((-0.5, 0, 0.25), (-0.08, 2.0, -0.10), 0.035), boudin((0.5, 0, 0.25), (0.08, 2.0, -0.10), 0.035), boudin((0, 0, -0.7), (0, 1.9, -0.12), 0.035), boite((0, 0.80, 0.16), (0.62, 0.035, 0.07), 0.02)), (-0.8, -0.05, -0.9), (0.8, 2.15, 0.4), 0.05, 700)]
    R, q = rot(-9, 0, 0), (0, 0.84 + h / 2, 0.12)
    P.append(P_("uni", c, boite((0, 0, 0), (l / 2, h / 2, 0.03), 0.012), (-l / 2 - 0.1, -h / 2 - 0.1, -0.1), (l / 2 + 0.1, h / 2 + 0.1, 0.1), 0.045, 120).place(q, R))
    P += [m.place(q, R) for m in motif]
    return P, [pave(None, (-0.6, -0.2, -0.4), (0.6, 1.8, 0.26))]


def poele():
    corps = tour([(0.10, 0.36), (0.16, 0.42), (0.80, 0.42), (0.92, 0.34), (0.98, 0.14)])
    f = lambda p: np.minimum(smax(corps(p), -boite((0, 0.48, 0.42), (0.17, 0.14, 0.14), 0.05)(p), 0.03), unir(boudin((0, 0.95, 0), (0, M.H, 0), 0.10), *[boudin((0.28 * math.cos(a), 0, 0.28 * math.sin(a)), (0.28 * math.cos(a), 0.2, 0.28 * math.sin(a)), 0.045) for a in (0.8, 2.4, 3.9, 5.5)])(p))
    P, S = solide("uni", "4a4652", f, (-0.55, -0.05, -0.55), (0.55, M.H, 0.55), 0.06, 1300, 0.2)
    P.append(P_("verre", "ff9a3c", boite((0, 0.48, 0.30), (0.16, 0.13, 0.03), 0.02), (-0.3, 0.2, 0.2), (0.3, 0.7, 0.4), 0.05, 80))
    return P, S


def fauteuil_rond(c="5fae9c"):
    f = fondre(0.08, boite((0, 0.28, 0.02), (0.46, 0.20, 0.42), 0.14), boite((0, 0.72, -0.36), (0.46, 0.52, 0.13), 0.13), *[boite((q * 0.46, 0.44, 0.0), (0.12, 0.26, 0.40), 0.12) for q in (-1, 1)])
    P = [P_("crepi", c, f, (-0.75, -0.05, -0.65), (0.75, 1.4, 0.6), 0.07, 900)]
    r = Assise((P, [pave(None, (-0.56, -0.2, -0.44), (0.56, 0.48, 0.42)), pave(None, (-0.46, 0.4, -0.50), (0.46, 1.2, -0.26))]))
    r.haut = 0.48
    return r


def poudre(l=0.7, h=0.42):
    return [P_("uni", "fbf6ea", oeuf((0, 0, 0), (l, h, l * 0.85)), (-l - 0.1, -0.02, -l), (l + 0.1, h + 0.1, l), 0.08, 420)], []


def guirlande(ax, az, bx, bz, y, creux=0.4, n=11, cs=("e2564a", "ffe08a", "4f86c8", "8cc061")):
    """Des fanions, d'un point à l'autre."""
    pt = lambda t: V(ax + (bx - ax) * t, y - creux * 4 * t * (1 - t), az + (bz - az) * t)
    T = np.linspace(0, 1, n + 1)
    pts = [tuple(pt(t)) for t in T]
    P = [corde(pts)]
    a = math.degrees(math.atan2(-(bz - az), bx - ax))
    for i, t in enumerate((T[:-1] + T[1:]) / 2):
        tri = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) * 0.9 + (-p[:, 1]) * 0.45 - 0.12, p[:, 1]), np.abs(p[:, 2]) - 0.012)
        P.append(P_("uni", cs[i % len(cs)], tri, (-0.2, -0.32, -0.05), (0.2, 0.04, 0.05), 0.028, 90).place(tuple(pt(t)), ry(a)))
    return P, []


# ------------------------------------------------------------------------------------------------ les pièces du bourg
def fleurs():
    s = Salle("fleurs", "fbe6e2", "8fbf86", plinthe="5f8f5a", sol=("d9a97c", "cf9d70"))
    CS = ("e8566c", "f2b63c", "e88ab0", "9a70d0", "f7f0ff", "ff8a4a")
    s.pose(garnir(3.0, 2.1, 2, "e9d2a8", lambda k, g: (seau(("d9694a", "5fae9c", "8fb7c9")[g.integers(3)], CS[g.integers(6)], 0.78)[0], 0.56), 4), -2.9, -M.Z + 0.05)
    s.pose(garnir(2.2, 1.2, 1, "e9d2a8", lambda k, g: (seau("8fb7c9", CS[g.integers(6)], 0.9)[0], 0.62), 7), 0.5, -M.Z + 0.05)
    s.pose(comptoir(2.8, 1.0, "5f9c3f"), 3.0, -1.5)
    s.pose((bouquet("e8566c", 0.5, 0.22, 11), []), 2.2, -1.45, 0, 1.06)
    s.pose((bouquet("f2b63c", 0.5, 0.22, 11), []), 3.5, -1.65, 0, 1.06)
    for (x, z, c, k) in ((-5.2, -0.6, "f2b63c", 1.2), (-5.3, 0.5, "e8566c", 1.2), (-5.1, 1.6, "9a70d0", 1.2), (-4.3, 0.1, "e88ab0", 1.05), (5.3, 1.0, "ff8a4a", 1.25), (5.2, 2.2, "f7f0ff", 1.15)):
        s.pose(seau("8fb7c9", c, k), x, z)
    # le vase du bout, et la commande que personne n'est venu chercher
    s.pose(table(0.55, 0.72, nappe_="f4efe6"), -2.0, 1.9)
    s.pose(([P_("uni", "4f86c8", tour([(0, 0.13), (0.14, 0.18), (0.30, 0.09), (0.36, 0.13)]), (-0.3, -0.05, -0.3), (0.3, 0.45, 0.3), 0.04, 300)] + [q.place((0, 0.30, 0)) for q in bouquet("b9b2ac", 0.45, 0.20, 9, "8f8a86")], []), -2.0, 1.9, 0, 0.74)
    s.pose(tabouret("8cc061"), 0.4, 2.6)
    s.pose(sac("c9a27a", 2), 5.2, -3.4)
    s.mur(liane(2.4, 2.8, 5, "e88ab0"), -2.6, 90, 0.2)
    s.mur(tableau(0.95, 0.7, "fff3df", OR, bouquet_plat())[0], 1.6, -90, 2.4)
    fenetres(s, (1.4, 90), (-1.8, -90), volet="5f8f5a")
    s.pose(guirlande(-5.6, 3.2, 5.6, 3.2, 4.3, 0.5, 15, ("e8566c", "f2b63c", "8cc061", "f7f0ff")), 0, 0)
    s.tapis(0.2, 0.9, 1.9, "8cc061", "fff3df", "8cc061")
    s.lampe(0.4, 0.8, 1.2, "e8566c")
    s.ob("lumiere", 3.4, -2.6, 2.6, couleur="fff0d0", portee=6.0, force=1.4)
    s.ob("curieux", 2.8, -1.5, 1.1, texte=["« Rouge devant, jaune derrière. » C'est brodé sur un napperon.", "Le napperon est encadré. Au dos du cadre, il y a écrit : « Rouge devant, jaune derrière. »"])
    s.ob("curieux", -2.0, 1.9, 0.9, texte=["Le seul bouquet gris de la boutique, dans le plus beau vase.", "« Commande pour l'Atelier. Payée d'avance. Personne n'est venu la chercher. » Cerise change l'eau tous les jours quand même."])
    for (x, z, y) in ((-2.9, -4.7, 2.9), (0.4, 0.8, 0.7), (4.6, 3.4, 0.7)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Cerise")


def bouquet_plat():
    return [trait("5f9c3f", *[[(0, -0.28), (x, y)] for (x, y) in ((-0.22, 0.10), (0, 0.18), (0.22, 0.08))]), *[P_("uni", c, oeuf((x, y, 0.05), (0.09, 0.09, 0.02)), (x - 0.12, y - 0.12, 0.0), (x + 0.12, y + 0.12, 0.1), 0.025, 90) for (x, y, c) in ((-0.22, 0.12, "f2b63c"), (0.22, 0.10, "f2b63c"), (0, 0.20, "e8566c"))]]


def auberge():
    s = Salle("auberge", "e8d9f0", "8f7ab0", plinthe="5f4a80", sol=("b98a64", "ad7e5a"))
    CS = ("e2564a", "f2b63c", "5fae9c", "4f86c8")
    for i, x in enumerate((-4.6, -2.3, 0.0, 2.3)):
        s.pose(lit(1.15, 2.1, CS[i]), x, -3.75)
        s.mur(tableau(0.34, 0.30, "fff3df", BOIS, [trait("4a3b3b", *CHIFFRES[i], r=0.014)])[0], x, 0, 2.05)
        s.pose(tabouret(CS[i], 0.40), x + 1.05, -4.5)
        s.pose(chandelle(), x + 1.05, -4.5, 0, 0.40)
    # le lit numéro 3 est occupé (il fait semblant de dormir : c'est un traversin)
    s.pose(([P_("uni", "5fae9c", fondre(0.12, oeuf((0, 0.72, 0.2), (0.34, 0.24, 0.70)), oeuf((0, 0.70, 0.75), (0.22, 0.20, 0.24))), (-0.6, 0.4, -0.7), (0.6, 1.1, 1.2), 0.07, 420), P_("uni", CREME, oeuf((0, 0.76, -0.62), (0.17, 0.16, 0.17)), (-0.3, 0.5, -0.9), (0.3, 1.0, -0.3), 0.05, 160),
             P_("uni", "8f7ab0", fondre(0.05, oeuf((0, 0.90, -0.70), (0.17, 0.11, 0.17)), oeuf((0.16, 0.98, -0.84), (0.11, 0.07, 0.10)), oeuf((0.30, 0.92, -0.90), (0.06, 0.06, 0.06))), (-0.3, 0.7, -1.1), (0.45, 1.15, -0.4), 0.045, 260)], []), 0.0, -3.75)
    s.pose(comptoir(2.4, 1.05, "8f7ab0"), 4.4, 0.9, 90)
    s.pose(([P_("uni", OR, unir(oeuf((0, 0.03, 0), (0.15, 0.12, 0.15)), boule((0, 0.16, 0), 0.03)), (-0.2, 0, -0.2), (0.2, 0.25, 0.2), 0.03, 200)], []), 4.35, 1.6, 0, 1.11)
    s.pose(([P_("uni", "a8362c", boite((0, 0.02, 0), (0.34, 0.02, 0.24), 0.015), (-0.4, -0.05, -0.3), (0.4, 0.08, 0.3), 0.035, 90), P_("uni", "fffaf0", boite((0, 0.05, 0), (0.31, 0.02, 0.21), 0.015), (-0.4, 0, -0.3), (0.4, 0.1, 0.3), 0.035, 90)], []), 4.35, 0.5, 78, 1.11)
    s.mur(cles(), 0.9, -90, 1.9)
    s.pose(table(1.0, nappe_="f4efe6"), -3.2, 1.7)
    for (x, z) in ((-4.6, 2.3), (-1.9, 2.4)):
        s.pose(tabouret("8f7ab0"), x, z)
    s.pose(bol("e2564a"), -3.5, 1.6, 0, 0.88)
    s.pose(bol("4f86c8"), -2.8, 1.8, 0, 0.88)
    s.pose(malle(), -5.3, -0.9, 90)
    s.pose(plante(1.0, "5f4a80", 11), 5.2, 3.4)
    fenetres(s, (-1.4, 90), (1.3, 90), (-2.4, -90), volet="8f7ab0")
    s.tapis(-3.2, 1.7, 2.1, "8f7ab0", "f4e6f8", "8f7ab0")
    s.lampe(-3.2, 1.7, 1.2, "8f7ab0")
    s.lampe(2.6, 0.4, 1.5, "e2564a")
    s.ob("curieux", 4.35, 1.6, 1.1, son="ting", texte=["Ting !", "Personne. Mais le lit numéro 3 a remonté sa couverture."])
    s.ob("curieux", 4.35, 0.2, 1.1, texte=["Le registre. « Propriétaire : Anatole Complet. »", "Voilà. L'auberge s'appelle « Complet ». C'est écrit en grand sur la porte, et personne n'a jamais osé frapper."])
    s.ob("curieux", 0.0, -2.9, 0.8, texte=["Il ronfle. Il ronfle très bien. Trop bien.", "« Je dors », dit le lit numéro 3."])
    for (x, z, y) in ((-4.6, -3.6, 1.4), (2.3, -3.6, 1.4), (-3.2, 1.7, 1.6)):
        s.ob("goutte", x, z, y)
    s.fini("L'auberge Complet")


CHIFFRES = ([[(-0.03, 0.04), (0.02, 0.08), (0.02, -0.08)]], [[(-0.05, 0.05), (0, 0.08), (0.05, 0.04), (-0.05, -0.08), (0.05, -0.08)]], [[(-0.05, 0.08), (0.05, 0.08), (0, 0.01), (0.05, -0.04), (0, -0.08), (-0.05, -0.06)]],
            [[(0.03, -0.08), (0.03, 0.08), (-0.05, -0.02), (0.06, -0.02)]])


def chandelle(c="ffe08a"):
    return [P_("uni", CREME, unir(tour([(0, 0.10), (0.03, 0.10)]), boudin((0, 0, 0), (0, 0.22, 0), 0.035)), (-0.2, -0.03, -0.2), (0.2, 0.3, 0.2), 0.035, 160), P_("verre", c, oeuf((0, 0.31, 0), (0.035, 0.07, 0.035)), (-0.1, 0.2, -0.1), (0.1, 0.42, 0.1), 0.025, 80)], []


def cles(n=8):
    P = [P_("bois", "8a5233", boite((0, 0, 0.03), (0.75, 0.42, 0.03), 0.03), (-0.9, -0.6, -0.05), (0.9, 0.6, 0.15), 0.06, 140)]
    L = [fondre(0.01, anneau((-0.54 + 0.36 * (i % 4), 0.18 - 0.40 * (i // 4), 0.09), 0.05, 0.014, rot(90, 0, 0)), boudin((-0.54 + 0.36 * (i % 4), 0.13 - 0.40 * (i // 4), 0.09), (-0.54 + 0.36 * (i % 4), -0.02 - 0.40 * (i // 4), 0.09), 0.013), boite((-0.51 + 0.36 * (i % 4), -0.01 - 0.40 * (i // 4), 0.09), (0.03, 0.02, 0.01), 0.008)) for i in range(n)]
    return P + [P_("uni", OR, unir(*L), (-0.8, -0.5, 0.04), (0.8, 0.35, 0.15), 0.02, 900)]


def malle(c="b04a3f"):
    P, S = solide("bois", c, fondre(0.03, boite((0, 0.24, 0), (0.55, 0.24, 0.32), 0.06), lambda p: np.maximum(np.hypot((p[:, 1] - 0.46) * 1.5, p[:, 2]) - 0.32, np.maximum(np.abs(p[:, 0]) - 0.55, 0.44 - p[:, 1]))), (-0.7, -0.05, -0.45), (0.7, 0.8, 0.45), 0.055, 700)
    P.append(P_("uni", OR, unir(*[lambda p, x=x: np.maximum(np.abs(p[:, 0] - x) - 0.035, np.maximum(boite((0, 0.24, 0), (0.7, 0.25, 0.33), 0.05)(p), -1.0)) for x in (-0.36, 0.36)], boite((0, 0.44, 0.33), (0.07, 0.08, 0.03), 0.02)), (-0.6, 0, -0.42), (0.6, 0.6, 0.42), 0.04, 420))
    r = Assise((P, S))
    r.haut = 0.67
    return r


def facteur():
    s = Salle("facteur", "dbe9f2", "5a86b0", plinthe="34597c", sol=("c79a6a", "bb8d5e"))
    s.pose(casier(3.0, 2.3, 8, 5, 2), -3.4, -M.Z + 0.05)
    s.pose(etagere(1.7, 1.5, n=3, graine=18, c="8a4f2f"), 0.5, -M.Z + 0.05)
    s.pose(table(1.15, 0.80, c="8a4f2f"), 1.6, 0.9)
    s.pose(puzzle(), 1.6, 0.9, 12, 0.81)
    s.pose(tabouret("5a86b0"), 0.0, 1.4)
    s.pose(tabouret("5a86b0"), 2.9, 1.9)
    s.pose(lit(1.2, 2.1, "e2564a"), 4.7, -3.5)
    s.pose(comptoir(1.9, 0.95, "5a86b0"), -4.7, 0.4, 90)
    s.pose(([P_("uni", c, boite((0.0, 0.02 + 0.03 * i, 0), (0.17, 0.014, 0.11), 0.008, ry(i * 13)), (-0.3, -0.02, -0.3), (0.3, 0.3, 0.3), 0.03, 60) for i, c in enumerate(("fbf1dc", "f4c4c0", "fbf1dc", "bcd9e6", "f4dfa4"))], []), -4.6, 0.1, 0, 1.02)
    s.pose(([P_("uni", "a8683c", fondre(0.05, boite((0, 0.30, 0), (0.34, 0.26, 0.12), 0.08), boite((0, 0.40, 0.09), (0.35, 0.17, 0.06), 0.05)), (-0.5, -0.05, -0.3), (0.5, 0.7, 0.3), 0.05, 420), P_("uni", "8a5233", anneau((0, 0.56, 0), 0.26, 0.022, rot(90, 0, 0)), (-0.4, 0.2, -0.1), (0.4, 0.95, 0.1), 0.03, 260)], []), -4.7, 1.0, 90, 1.02)
    s.pose(horloge("5a86b0"), 2.3, -M.Z + 0.10)
    s.pose(plante(0.9, "5a86b0", 13), -5.1, 3.4)
    # le trajet de la tournée, au mur
    s.mur(tableau(1.5, 1.0, "f4e6c8", BOIS, [trait("5a86b0", [(-0.6, -0.3), (-0.4, 0.1), (-0.1, 0.3), (0.2, 0.1), (0.1, -0.2), (0.4, -0.3), (0.6, 0.1)]), trait("e2564a", [(0.55, 0.05), (0.65, 0.15)], [(0.65, 0.05), (0.55, 0.15)], r=0.02)])[0], 0.4, 90, 2.4)
    fenetres(s, (-2.5, 90), (0.6, -90), volet="5a86b0")
    s.tapis(1.6, 0.9, 2.3, "e2564a", "fff3df", "e2564a")
    s.lampe(1.6, 0.9, 1.3, "e2564a")
    s.lampe(-3.2, -0.8, 1.7, "5a86b0")
    s.ob("curieux", 1.6, 0.9, 1.0, texte=["Un puzzle de mille pièces, toutes blanches. Sur la boîte : « Tempête de neige, la nuit, vue de très loin ».", "Il en manque une. On voit bien laquelle : c'est la blanche."])
    s.ob("curieux", -3.4, -4.6, 1.2, texte=["Une case par habitant. Celle d'Olive déborde de miettes, celle de Miel de cailloux.", "Dans celle d'Ocre, une enveloppe : « À remettre en main propre. » Et dessous : « Attendre qu'elle soit propre. »"])
    s.pose(escabeau(2, 0.8, 0.42, "c98f56"), 0.5, -3.7)
    for (x, z, y) in ((0.5, -4.8, 2.1), (-3.4, -4.7, 2.9), (4.7, -3.3, 1.3)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Basile")


def lanternes():
    s = Ronde("lanternes", 5.2, 4.7, "f7dfb4", "b0703c", sol=("a8764c", "9c6b43"))
    s.contre(cheminee_("d9b48f"), 0, 0.30)
    s.pose(marmite(), 0.0, -3.55)
    s.ob("lumiere", 0.0, -3.6, 1.1, couleur="ff9a4a", portee=5.0, force=3.0)
    # du plus près au plus loin : la dernière est toute seule, avec une couverture
    g = np.random.default_rng(4)
    for i, (a, r, f) in enumerate(((20, 2.6, 0.5), (55, 3.4, 0.9), (88, 2.4, 0.4), (118, 3.6, 1.1), (150, 2.2, 0.6), (-28, 2.9, 0.8), (-58, 3.5, 0.5), (-92, 2.5, 1.0), (-122, 3.5, 0.6), (180, 1.0, 0.45), (-150, 2.4, 0.9))):
        x, z = s.en(a, r)
        s.pose(lampion(("ffb35a", "ffd98a", "ff9a4a", "ffe6a8")[g.integers(4)], f, 0.20 + 0.06 * (i % 3)), x, z, 0, s.haut)
    s.contre(etagere(1.9, 1.5, n=2, plein="pots", graine=9), 68, 0.42)
    s.contre(lit(1.15, 2.0, "e6b23c"), -72, 1.25)
    s.contre(commode(1.1, 0.85, "b0703c"), 108, 0.34)
    s.pose(table(0.85, nappe_="ffe08a"), 1.3, 1.1)
    s.pose(bol("e2564a"), 1.75, 1.25, 0, 0.88)
    s.ob("piece_lanterne", 1.15, 0.90, 0.88, k="verre", si="pigment:jaune", sauf="piece_verre")      # sous le verre, une tache : elle voulait souffler les lanternes
    s.pose(tabouret("e6b23c"), 0.1, 1.7)
    s.pose(tabouret("e6b23c"), 2.5, 1.8)
    s.pose(escabeau(3, 0.8, 0.42, "c98f56"), -3.3, 1.5, 65)
    x, z = s.en(140, 4.2)
    s.pose(coussin("b04a3f", 0.36, 0.13, 0.32), x, z, -140)
    s.pose(([q.place((0, 0.24 + 0.68, 0)) for q in lampion("ffd98a", 0.02, 0.22)[0]], []), x, z, -140, 0.0)
    s.sur_mur(B.fenetre(l=1.15, h=1.5, volet="b0703c", volets=False, fleurs=False), 38, 1.55)
    s.sur_mur(B.fenetre(l=1.15, h=1.5, volet="b0703c", volets=False, fleurs=False), -38, 1.55)
    s.tapis(1.2, 1.2, 1.9, "e6b23c", "fff3df", "e6b23c")
    s.ob("lumiere", 0.0, 0.6, 3.0, couleur="ffd08a", portee=11.0, force=2.6)
    s.ob("curieux", 0.0, -3.5, 0.9, son="gorgee", soin=2, texte=["La soupe d'Ambre. Elle mijote depuis si longtemps qu'elle a son propre tabouret.", "...Elle est très bonne. Ça réchauffe jusqu'aux doigts de pinceau."])
    s.ob("curieux", x, z, 0.6, texte=["Ses lanternes sont accrochées dans l'ordre : de la plus proche à la plus seule.", "Voici la plus seule. Elle a un coussin, et une étiquette : « Pas seule. Au calme. »"])
    for (q, w, y) in ((-3.9, 1.8, 2.0), (3.6, -1.4, 1.2), (-3.6, -1.1, 1.3)):
        s.ob("goutte", q, w, y)
    s.fini("Chez Ambre")


def serre():
    s = Ronde("serre", 5.6, 5.4, "e4f0d6", "8fbf86", plinthe="5f8f5a", sol=("c9b08a", "bda37d"))
    g = np.random.default_rng(6)
    for i, a in enumerate((-20, 22, 62, 104, -64, -106)):            # de hautes fenêtres : ici, la lumière travaille
        s.sur_mur(B.fenetre(l=1.7, h=2.7, volet="5f8f5a", volets=False, fleurs=False), a, 1.35)
    for (a, r, h, k) in ((0, 4.5, 2.4, 1.5), (43, 4.4, 1.5, 1.3), (83, 4.4, 2.0, 1.4), (-43, 4.4, 1.9, 1.5), (-84, 4.5, 2.3, 1.4), (128, 4.5, 1.3, 1.2), (-128, 4.5, 1.6, 1.3)):
        x, z = s.en(a, r)
        P, S = plante(h / k, ("d9694a", "5fae9c", "e6b23c")[g.integers(3)], int(g.integers(99)))
        s.pose(([q.place(e=k) for q in P], [(v * k, n, t) for (v, n, t) in S]), x, z, g.uniform(0, 360))
    for a, f in ((-42, "e88ab0"), (43, None), (84, "f2b63c"), (-85, None)):
        s.sur_mur(liane(1.6, 3.9, int(a) % 17, f), a, 0.6)
    s.pose(chou(1.15), 1.9, -0.6)
    s.pose(chou(0.8), 2.9, 0.9, 40)
    s.pose(solide("bois", "a8764c", unir(boite((0, 0.28, 0), (1.3, 0.28, 0.6), 0.08)), (-1.5, -0.1, -0.8), (1.5, 0.7, 0.8), 0.08, 420), -1.7, -1.0, 14)
    s.pose(([P_("crepi", "6b4a34", oeuf((0, 0.50, 0), (1.18, 0.16, 0.48)), (-1.3, 0.3, -0.6), (1.3, 0.75, 0.6), 0.07, 420), P_("uni", "6fae4a", unir(*[oeuf((-0.9 + 0.3 * i + 0.05 * q, 0.76, (0.16 if i % 2 else -0.14)), (0.05, 0.13, 0.03), rot(0, 40 * q, 24 * q)) for i in range(7) for q in (-1, 1)]), (-1.2, 0.5, -0.4), (1.2, 1.0, 0.4), 0.04, 700)], []), -1.7, -1.0, 14)
    s.pose(sac("c9a27a", 5), -3.4, 1.7, 30)
    s.pose(tabouret("8cc061"), -0.6, 1.6)
    s.pose(([P_("uni", "5fae9c", fondre(0.03, tour([(0, 0.20), (0.34, 0.17)]), boudin((0.14, 0.12, 0), (0.44, 0.40, 0), 0.035), oeuf((0.46, 0.42, 0), (0.05, 0.07, 0.07)), anneau((-0.18, 0.24, 0), 0.14, 0.022, rot(90, 0, 0))), (-0.45, -0.05, -0.3), (0.6, 0.6, 0.3), 0.035, 700)], []), 0.6, 1.9, 200)
    s.ob("lumiere", 0.0, 0.0, 4.2, couleur="f4ffd8", portee=12.0, force=2.8)
    s.ob("curieux", -1.7, -1.0, 0.9, texte=["Le mot est encore piqué dans la terre : « Partis chercher du vert. »", "Dessous, d'une autre écriture : « Trouvé ! » Et dessous encore : « Il y en a trop, à l'aide. »"])
    s.ob("curieux", 1.9, -0.6, 0.9, texte=["Un chou grand comme un fauteuil. Pistache dit que c'en est un.", "Il y a un marque-page entre la douzième feuille et la treizième."])
    for (x, z, y) in ((1.9, -0.6, 1.5), (-1.7, -1.0, 1.4), (2.9, 0.9, 1.3)):
        s.ob("goutte", x, z, y)
    s.fini("La serre de Pistache")


def musique():
    s = Salle("musique", "f6d9d0", "b0506a", plinthe="6f2f45", sol=("c08a5c", "b47e52"))
    s.pose(piano(), -3.0, -M.Z + 0.08)
    s.pose(tabouret("b0506a", 0.52), -3.0, -3.7)
    s.pose(contrebasse(), 0.4, -4.55, 4)
    s.pose(tambour("e2564a", 0.55, 0.62), 2.0, -3.9)
    s.pose(tambour("4f86c8", 0.36, 0.5), 3.1, -4.3)
    s.pose(commode(1.4, 0.95, "b0506a"), -M.A + 0.12, 0.4, 90)
    s.pose(gramophone(), -M.A + 0.42, 0.4, 90, 0.98)
    # l'accordéon, sur son coussin, et la page 1
    s.pose(table(0.75, 0.72, nappe_="fff3df"), 2.4, 0.7)
    s.pose(coussin("b0506a", 0.42, 0.07, 0.32), 2.4, 0.7, 10, 0.74)
    soufflet = lambda p: np.maximum(boite((0, 0.17, 0), (0.26, 0.15, 0.13), 0.03)(p), -0.0) + 0.018 * np.sin(p[:, 0] * 62)
    s.pose(([P_("uni", "e2564a", unir(*[boite((q * 0.30, 0.17, 0), (0.06, 0.17, 0.15), 0.03) for q in (-1, 1)]), (-0.45, -0.05, -0.25), (0.45, 0.45, 0.25), 0.035, 260), P_("uni", CREME, soufflet, (-0.35, -0.02, -0.22), (0.35, 0.40, 0.22), 0.022, 1300)], []), 2.4, 0.7, 10, 0.88)
    s.pose(pupitre(), 3.9, 1.0, -60)
    for (x, z) in ((1.0, 2.0), (3.3, 2.5)):
        s.pose(tabouret("e6b23c"), x, z)
    s.pose(etagere(1.9, 2.0, n=3, graine=33, c="8a4f2f"), M.A - 0.05, -2.2, -90)
    s.pose(plante(0.9, "b0506a", 15), 5.1, 3.4)
    notes = [P_("uni", "6f2f45", unir(*[fondre(0.01, oeuf((x, y, 0.03), (0.10, 0.075, 0.03), rot(0, 0, 20)), boudin((x + 0.09, y, 0.03), (x + 0.09, y + 0.38, 0.03), 0.018), boudin((x + 0.09, y + 0.38, 0.03), (x + 0.22, y + 0.26, 0.03), 0.022)) for (x, y) in ((-1.6, 0.0), (-0.8, 0.35), (0.0, 0.10), (0.8, 0.45), (1.6, 0.20))]), (-1.9, -0.2, -0.02), (2.0, 1.1, 0.1), 0.03, 1300)]
    s.mur(notes, -0.2, 0, 2.6)
    fenetres(s, (2.6, 90), (-1.6, 90), (0.6, -90), volet="b0506a")
    s.tapis(2.4, 0.9, 2.3, "b0506a", "fbe3b0", "b0506a")
    s.lampe(2.4, 0.7, 1.3, "b0506a")
    s.lampe(-3.0, -2.6, 1.6, "e6b23c")
    s.ob("curieux", 2.4, 0.7, 1.0, son="accordeon", texte=["L'accordéon de rechange. La partition est ouverte à la page 1. Elle est tout usée, la page 1.", "Les autres pages sont comme neuves."])
    s.ob("curieux", -3.0, -4.6, 1.0, son="note", texte=["Un piano sans touches noires. Un mot, sur le côté : « Elles faisaient peur au chat. »", "On cherche encore le chat."])
    for (x, z, y) in ((2.0, -3.9, 1.4), (-5.6, 0.4, 2.2), (5.7, -2.2, 2.6)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Prune")


def pupitre():
    P = [P_("uni", "4a4652", unir(boudin((0, 0, 0), (0, 1.1, 0), 0.025), *[boudin((0, 0.18, 0), (0.28 * math.cos(a), 0, 0.28 * math.sin(a)), 0.022) for a in (0.5, 2.6, 4.7)], boite((0, 1.25, 0.0), (0.30, 0.20, 0.015), 0.01, rot(-20, 0, 0))), (-0.45, -0.05, -0.45), (0.45, 1.6, 0.45), 0.035, 700),
         P_("uni", "fffaf0", boite((0, 1.26, 0.03), (0.25, 0.16, 0.012), 0.008, rot(-20, 0, 0)), (-0.35, 1.0, -0.15), (0.35, 1.5, 0.2), 0.035, 90)]
    return P, [maille(tour([(0, 0.2), (1.4, 0.2)]), (-0.3, -0.2, -0.3), (0.3, 1.5, 0.3), 0.12, 60)]


def freres():
    """Chez Carmin et Vermeil : une ligne à la craie coupe la pièce en deux. À gauche, tout est droit ; à droite, tout vole."""
    s = Salle("freres", "f2dcc4", "9a5a48", plinthe="5f342c", sol=("b98a64", "ad7e5a"))
    # la moitié de Carmin
    s.pose(etabli(2.3), -4.0, -M.Z + 0.75)
    s.mur(outils_ranges(), -4.0, 0, 1.75)
    for i in range(4):
        s.pose((fusee_(("e2564a", "4f86c8", "f2b63c", "8cc061")[i], "ffe08a", 0.40 + 0.09 * i), []), -4.1 + 0.36 * i, -M.Z + 0.75, 0, 0.98)
    s.pose(lit(1.15, 2.1, "b04a3f"), -4.8, 0.6, 90)
    s.pose(etagere(1.5, 1.6, n=3, plein="pots", graine=2, c="9a6a44"), -M.A + 0.05, -2.4, 90)
    # celle de Vermeil
    s.pose(lit(1.15, 2.1, "f2b63c"), 4.6, 0.4, -74)
    s.pose(tambour("e2564a", 0.50, 0.55), 2.2, -3.9)
    s.pose(malle("4f86c8"), 4.2, -4.1, -18)
    g = np.random.default_rng(8)
    for i in range(11):
        c = ("e2564a", "f2b63c", "4f86c8", "8cc061", "e88ab0")[i % 5]
        s.pose(([P_("uni", c, boule((0, 0.11, 0), 0.11), (-0.2, -0.05, -0.2), (0.2, 0.3, 0.2), 0.045, 120)], []), g.uniform(1.0, 5.2), g.uniform(-3.0, 3.6))
    for i, (x, y, z) in enumerate(((2.0, 1.9, -2.2), (2.5, 2.4, -2.2), (3.0, 2.0, -2.2))):    # trois balles restées en l'air : il est parti trop vite
        s.pose(([P_("uni", ("e2564a", "f2b63c", "4f86c8")[i], boule((0, 0, 0), 0.13), (-0.2, -0.2, -0.2), (0.2, 0.2, 0.2), 0.05, 140)], []), x, z, 0, y)
    s.mur(tableau(1.1, 1.5, "f2b63c", "b8323a", [P_("uni", "b8323a", unir(oeuf((0, 0.1, 0.05), (0.26, 0.30, 0.02))), (-0.4, -0.3, 0), (0.4, 0.5, 0.1), 0.035, 160), trait("fff3df", [(-0.12, 0.02), (0, -0.06), (0.12, 0.02)], [(-0.10, 0.2), (-0.10, 0.24)], [(0.10, 0.2), (0.10, 0.24)], r=0.022, z=0.08)])[0], 3.1, 0, 2.7)
    s.pose(guirlande(0.4, -4.6, 5.9, 2.8, 4.3, 0.6, 13), 0, 0)
    for q in (-0.07, 0.05):                                       # (deux traits, vus de près)
        f = lambda u, v, q=q: (0.10 * np.sin((-4.8 + 9.4 * u) * 1.7) + q + 0.05 * v, np.full(np.shape(u), 0.022), -4.8 + 9.4 * u)
        k = nappe("uni", "fffaf0", f, 40, 1)
        s.P.append(k if k.n[0][1] > 0 else nappe("uni", "fffaf0", f, 40, 1, True))
    fenetres(s, (-0.6, 90), (2.4, -90), volet="9a5a48")
    s.lampe(-2.6, -0.4, 1.3, "b04a3f")
    s.lampe(2.8, 0.2, 1.3, "f2b63c")
    s.ob("curieux", 0.0, 0.6, 0.6, texte=["Une ligne à la craie coupe la pièce en deux. À gauche, tout est rangé par taille. À droite, tout est rangé par terre.", "Vue de près, la ligne est faite de deux traits. Ils l'ont tracée tous les deux, le même soir, chacun de son côté."])
    s.ob("curieux", -4.0, -4.2, 1.1, texte=["Marteau, pince, tournevis... et une balle de jonglage. Rouge.", "Elle est à sa place, entre la pince et la lime. Avec une étiquette : « À rendre. »"])
    s.pose(([P_("uni", "e2564a", boule((0, 0.11, 0), 0.11), (-0.2, -0.05, -0.2), (0.2, 0.3, 0.2), 0.045, 120)], []), -3.0, -M.Z + 0.95, 0, 0.98)
    for (x, z, y) in ((2.5, -2.2, 3.0), (4.2, -4.1, 1.4), (-4.8, 0.6, 1.3)):
        s.ob("goutte", x, z, y)
    s.fini("Chez Carmin et Vermeil")


def timide():
    """La maison timide : tout s'est caché sous un drap."""
    s = Ronde("timide", 4.0, 4.1, "f0e4ea", "c9a9b8", plinthe="a07f92", sol=("cbb096", "c0a58c"))
    for (a, d, l, h, p, g) in ((0, 0.55, 1.5, 1.9, 0.6, 1), (52, 0.70, 1.0, 1.0, 0.7, 2), (96, 0.62, 0.8, 1.5, 0.55, 3), (-55, 0.95, 1.9, 0.75, 1.1, 4), (-104, 0.6, 0.9, 1.25, 0.6, 5)):
        s.contre(drape(l, h, p, ("f7f1ea", "f0e8f2", "f3ece2")[g % 3], g), a, d)
    s.pose(drape(0.9, 0.55, 0.9, "f7f1ea", 7), 0.7, 0.4)
    s.pose(drape(0.36, 0.45, 0.36, "f3ece2", 8), -0.5, 1.0)
    # le portrait regarde le mur ; on ne voit que ses oreilles, toutes roses
    dos = [P_("bois", "b9773f", unir(*[boite((q * 0.46, 0, 0.06), (0.05, 0.60, 0.04), 0.02) for q in (-1, 1)], *[boite((0, q * 0.56, 0.06), (0.50, 0.05, 0.04), 0.02) for q in (-1, 1)], boite((0, 0, 0.05), (0.46, 0.03, 0.02), 0.01)), (-0.6, -0.7, -0.05), (0.6, 0.7, 0.2), 0.045, 420),
           P_("crepi", "e6dcc8", boite((0, 0, 0.02), (0.46, 0.56, 0.03), 0.01), (-0.6, -0.7, -0.05), (0.6, 0.7, 0.12), 0.05, 80), P_("uni", "f29a9a", unir(*[oeuf((q * 0.62, 0.16, 0.05), (0.12, 0.17, 0.05), rot(0, 0, q * -14)) for q in (-1, 1)]), (-0.9, -0.2, -0.05), (0.9, 0.5, 0.2), 0.045, 260)]
    s.sur_mur(dos, 24, 2.55)
    s.sur_mur(B.fenetre(l=0.9, h=1.1, volet="c9a9b8", volets=False, fleurs=False), -28, 2.2)
    s.tapis(0.2, 0.6, 1.7, "f29a9a", "fbeef0", "f29a9a")
    s.ob("lumiere", 0.0, 0.2, 3.0, couleur="ffe6ea", portee=8.0, force=2.2)
    s.pose(suspension(0.9, "f29a9a"), 0, 0.2, 0, s.haut)
    x, z = s.en(24, 3.3)
    s.ob("curieux", x, z, 1.2, texte=["Un portrait. Il regarde le mur. On ne voit que ses oreilles : elles sont toutes roses.", "Il vaut mieux ne rien dire."])
    s.ob("curieux", 0.7, 0.4, 0.7, texte=["Tout est sous un drap. Sous celui-ci, il y a un autre drap.", "« Merci de n'avoir pas regardé », dit une toute petite étiquette."])
    for (a, r, y) in ((52, 3.3, 1.7), (-104, 3.3, 2.0), (180, 2.2, 0.7)):
        x, z = s.en(a, r)
        s.ob("goutte", x, z, y)
    s.fini("La maison timide")


def cabane():
    s = Salle("cabane", "d6ecd9", "f0a85a", plinthe="c97b34", sol=("d9a568", "cf9858"))
    CS = ("e2564a", "f2b63c", "4f86c8", "8cc061", "e88ab0", "9a70d0")
    # deux murs de coussins, et un drap tendu par-dessus
    k = 0
    for (x0, z0, dx, dz, a) in ((-2.6, -3.6, 0, 1.15, 90), (1.4, -3.6, 0, 1.15, 90)):
        for j in range(2):
            for i in range(3 - (j if x0 > 0 else 0)):
                s.pose(coussin(CS[k % 6], 0.56, 0.27, 0.40), x0 + dx * i, z0 + dz * (i + 0.5 * j), a, 0.52 * j)
                k += 1
    for i in range(3):
        s.pose(coussin(CS[(i * 2 + 1) % 6], 0.60, 0.27, 0.40), -1.75 + 1.15 * i, -4.55, 0, 0.0)
    toit = lambda q: lambda u, v: (-2.9 + 4.6 * u, 1.95 - 0.42 * np.sin(u * math.pi) * np.sin(v * math.pi) - 0.55 * np.abs(2 * u - 1) ** 3 + 0.05 * np.sin(v * 9 + u * 7), -4.9 + 4.0 * v)
    for e in (False, True):
        s.P.append(nappe("crepi", "bcd9e6", toit(0), 26, 20, e))
    s.pose(([P_("bois", BOIS, unir(*[boudin((x, 0, z), (x, 1.62, z), 0.05) for x in (-2.75, 1.55) for z in (-1.0,)]), (-3, -0.05, -1.3), (1.8, 1.8, -0.7), 0.06, 160)], [pave(None, (x - 0.08, -0.2, -1.08), (x + 0.08, 1.6, -0.92)) for x in (-2.75, 1.55)]), 0, 0)
    s.pose(ourson(), -0.7, -3.6, 0)
    s.pose(lits_superposes("8cc061", "f2b63c"), 4.7, -2.9)
    s.pose(cube(0.40, "e98a7c"), 3.0, 2.0, 20)
    s.pose(cube(0.30, "5fae9c"), 3.7, 1.4, 50)
    s.pose(cube(0.30, "4f86c8"), 3.05, 2.05, 5, 0.80)
    s.pose(tambour("f2b63c", 0.34, 0.42), -4.7, 2.4)
    # le panneau, à l'entrée de la cabane, et les dessins
    s.pose(([P_("bois", "c98f56", unir(boudin((0, 0, 0), (0, 0.9, 0), 0.04), boite((0, 0.92, 0.04), (0.42, 0.22, 0.03), 0.03, rot(0, 0, 5))), (-0.6, -0.05, -0.15), (0.6, 1.3, 0.2), 0.05, 320), trait("e2564a", [(-0.30, 1.0), (-0.30, 0.86)], [(-0.18, 0.86), (-0.12, 1.0), (-0.06, 0.88)], [(0.04, 1.0), (0.16, 0.88)], [(0.24, 0.9), (0.32, 1.0)], r=0.014, z=0.09)], []), 2.35, -0.9, -8)
    for i, (u, a, y) in enumerate(((-1.9, 90, 2.3), (-0.4, 90, 2.6), (1.0, 90, 2.2), (1.4, -90, 2.5), (2.7, -90, 2.2))):
        s.mur(feuille(0.72, 0.9, (-6, 4, 3, -4, 6)[i], [grand_ocre(1.0 + 0.1 * (i % 3)), trait("e2564a", [(0.18, 0.0), (0.30, 0.26)], r=0.02), trait("4f86c8", [(-0.30, -0.34), (0.30, -0.34)])])[0], u, a, y)
    s.pose(guirlande(-6.0, 1.6, 6.0, 1.6, 4.2, 0.7, 17), 0, 0)
    fenetres(s, (3.0, 90), (-0.2, -90), volet="c97b34")
    s.tapis(-0.6, -2.4, 1.9, "4f86c8", "ffe08a", "4f86c8")
    s.tapis(2.6, 2.2, 1.6, "8cc061", "fff3df")
    s.lampe(1.8, 1.4, 1.3, "f0a85a")
    s.ob("lumiere", -0.7, -3.0, 1.0, couleur="ffe08a", portee=4.0, force=2.4)
    s.ob("curieux", 2.35, -0.9, 0.9, texte=["« INTERDIT AUX GRANDS. »", "Plus bas, en tout petit, d'une autre couleur : « Sauf Ocre. »"])
    s.ob("curieux", -5.6, -0.2, 1.2, texte=["Des dessins. Sur chacun, il y a un bonhomme avec un très grand pinceau.", "Sur chacun, il est plus grand que le clocher."])
    for (x, z, y) in ((-0.7, -2.4, 0.7), (3.05, 2.05, 1.9), (4.7, -2.7, 2.9)):
        s.ob("goutte", x, z, y)
    s.fini("La cabane des enfants")


def grand_ocre(k=1.0):
    r = lambda *L: [(x * k, y * k) for (x, y) in L]
    return trait("5b4a5a", r((-0.10, 0.18), (0, 0.28), (0.10, 0.18), (0.06, 0.06), (-0.06, 0.06), (-0.10, 0.18)), r((0, 0.06), (0, -0.14)), r((0, -0.14), (-0.10, -0.32)), r((0, -0.14), (0.10, -0.32)), r((0, 0.0), (-0.16, -0.08)), r((0, 0.0), (0.18, 0.02)), r=0.016)


def theatre():
    with taille(7.6, 7.6, 6.4):
        s = Salle("theatre", "a8434f", "6f2730", plinthe="4a1a22", sol=("a8764c", "9c6b43"))
        SC = 0.95                                                 # la hauteur de la scène
        f = lambda p: smax(np.maximum(np.abs(p[:, 0]) - 5.6, p[:, 2] + 2.55 + 0.045 * p[:, 0] ** 2), np.maximum(p[:, 1] - SC, -0.3 - p[:, 1]), 0.08)
        s.pose(solide("bois", "b9773f", lambda p: np.maximum(f(p), -p[:, 2] - 7.5), (-5.9, -0.3, -7.6), (5.9, SC + 0.2, -2.2), 0.13, 2200, 0.26), 0, 0)
        # la toile du fond : une colline, une lune de carton ; tout est prêt, il ne manque que les ombres
        fond = [P_("uni", "f4dfa4", boite((0, 1.7, 0.03), (4.3, 1.7, 0.03), 0.02), (-4.5, -0.1, -0.1), (4.5, 3.6, 0.2), 0.12, 160),
                P_("uni", "8a5a7a", lambda p: np.maximum(np.maximum(p[:, 1] - 1.05 - 0.45 * np.sin(p[:, 0] * 0.9 + 0.6), np.abs(p[:, 2] - 0.10) - 0.03), np.maximum(np.abs(p[:, 0]) - 4.28, -p[:, 1])), (-4.5, -0.1, 0), (4.5, 1.7, 0.2), 0.08, 900),
                P_("uni", "4a2f55", lambda p: np.maximum(np.maximum(p[:, 1] - 0.62 - 0.30 * np.sin(p[:, 0] * 1.4 + 2.6), np.abs(p[:, 2] - 0.18) - 0.03), np.maximum(np.abs(p[:, 0]) - 4.28, -p[:, 1])), (-4.5, -0.1, 0.1), (4.5, 1.2, 0.3), 0.08, 900)]
        s.pose((fond, []), 0, -7.35, 0, SC)
        s.pose(([P_("verre", "fff3c4", tour([(-0.05, 0.62), (0.05, 0.62)]), (-0.8, -0.2, -0.8), (0.8, 0.2, 0.8), 0.07, 260).place((0, 0, 0), rot(90, 0, 0)), corde([(0, 0.6, 0), (0, 2.6, 0)], 0.02)], []), 1.9, -7.0, 0, SC + 2.6)
        # les rideaux, le manteau, les feux de la rampe
        for m in (-1, 1):
            plis = lambda p, m=m: np.maximum(np.abs(p[:, 2] + 4.55 + 0.16 * np.sin(p[:, 0] * 7.0)) - 0.10, np.maximum(np.abs(p[:, 0] - m * (4.75 - 0.10 * np.clip(p[:, 1], 0, 3))) - 0.95 - 0.16 * np.abs(p[:, 1] - 1.6), np.maximum(p[:, 1] - 5.2, SC + 0.02 - p[:, 1])))
            s.P.append(P_("crepi", "c23a44", plis, (min(m * 2.6, m * 6.6), SC - 0.1, -5.0), (max(m * 2.6, m * 6.6), 5.3, -4.1), 0.10, 2200))
            s.P.append(P_("uni", OR, unir(boudin((m * 5.55, 2.4, -4.45), (m * 3.95, 2.25, -4.35), 0.07), boule((m * 3.9, 2.05, -4.32), 0.12)), (min(m * 3.6, m * 5.8), 1.8, -4.8), (max(m * 3.6, m * 5.8), 2.7, -4.0), 0.07, 260))
        mant = lambda p: np.maximum(np.abs(p[:, 2] + 4.32 + 0.10 * np.sin(p[:, 0] * 7.0)) - 0.10, np.maximum(np.abs(p[:, 0]) - 5.9, np.maximum(p[:, 1] - 6.3, 4.75 - 0.30 * np.abs(np.sin(p[:, 0] * 1.35)) - p[:, 1])))
        s.P.append(P_("crepi", "a8323c", mant, (-6.0, 4.2, -4.7), (6.0, 6.35, -4.0), 0.11, 2200))
        s.P.append(P_("verre", "ffd98a", unir(*[oeuf((x, SC + 0.09, -2.78 - 0.045 * x * x), (0.10, 0.09, 0.08)) for x in np.linspace(-4.6, 4.6, 11)]), (-4.9, SC - 0.1, -4.1), (4.9, SC + 0.3, -2.5), 0.06, 500))
        s.P.append(P_("uni", "4a1a22", unir(*[oeuf((x, SC + 0.06, -2.66 - 0.045 * x * x), (0.16, 0.12, 0.07)) for x in np.linspace(-4.6, 4.6, 11)]), (-4.9, SC - 0.1, -4.1), (4.9, SC + 0.3, -2.4), 0.06, 700))
        for m in (-1, 1):
            s.pose(escabeau(2, 1.0, SC / 2, "b9773f"), m * 5.1, -2.25, 0)
        for (r, z) in enumerate((0.2, 1.7, 3.2, 4.7)):           # quatre rangs, et l'allée du milieu
            for x in (-4.3, -3.45, -2.6, -1.75, 1.75, 2.6, 3.45, 4.3):
                s.pose(fauteuil(("b8323a", "a82c36")[r % 2]), x, z, 180)
        s.tapis(0.0, 2.4, 0.95, "e6b23c", "8f2730")
        # le trou du souffleur
        s.P.append(P_("bois", "6b3f22", lambda p: np.maximum(np.abs(np.linalg.norm((p - V(0, SC, -3.0)) * V(1, 1.1, 1), axis=1) - 0.48) - 0.04, np.maximum(p[:, 2] + 3.0, SC - p[:, 1])), (-0.7, SC - 0.1, -3.7), (0.7, SC + 0.6, -2.8), 0.05, 420))
        for (u, a) in ((-0.6, 90), (3.2, 90), (-3.2, -90), (0.6, -90)):
            s.mur([P_("uni", OR, unir(boudin((0, -0.2, 0.02), (0, -0.1, 0.22), 0.04), tour([(-0.10, 0.10), (-0.06, 0.13)], c=(0, 0, 0.24))), (-0.25, -0.4, -0.05), (0.25, 0.1, 0.5), 0.045, 260), P_("verre", "ffe0a0", oeuf((0, 0.10, 0.24), (0.11, 0.16, 0.11)), (-0.2, -0.1, 0), (0.2, 0.3, 0.45), 0.05, 140)], u, a, 3.0)
        s.pose(lustre(), 0, 1.6, 0, 6.4)
        s.ob("lumiere", 0, 1.6, 4.6, couleur="ffd9a0", portee=11.0, force=2.4)
        s.ob("lumiere", 0, -4.9, SC + 2.6, couleur="fff0c8", portee=7.0, force=2.6)
        s.ob("curieux", 0, -4.4, SC + 0.8, son="applaudit", portee=1.3, texte=["La scène. Un pas, un salut...", "Quelque part dans le noir, quelqu'un applaudit. Un seul rang, mais de bon cœur."])
        s.ob("curieux", 0, -2.1, 1.0, portee=1.3, texte=["Le trou du souffleur. Il y a une chaise, une bougie, et un cahier ouvert.", "« Acte I : le silence. Acte II : le silence, mais plus fort. » C'était une pièce difficile."])
        s.ob("curieux", 6.9, 3.4, 1.0, texte=["L'affiche. « Relâche jusqu'au retour des ombres. » Les ombres sont là. Personne n'a prévenu l'affiche.", "Dessous, on devine une affiche plus vieille : « Dernière représentation : hier soir. »"])
        s.mur(tableau(0.95, 1.3, "f4dfa4", "6f2730", [trait("4a2a35", [(-0.3, 0.42), (0.3, 0.42)], [(-0.22, 0.30), (0.22, 0.30)], r=0.022), P_("uni", "4a2f55", oeuf((0, -0.12, 0.05), (0.26, 0.26, 0.02)), (-0.4, -0.5, 0), (0.4, 0.3, 0.1), 0.04, 160)])[0], 3.4, -90, 2.2)
        for (x, z, y) in ((-3.0, -5.2, SC + 0.7), (3.0, -5.2, SC + 0.7), (0.0, 5.0, 0.7), (-5.6, 3.2, 0.7), (5.6, 1.2, 0.7)):
            s.ob("goutte", x, z, y)
        s.fini("Le théâtre du bourg")


def lustre():
    P = [P_("uni", OR, unir(boudin((0, 0, 0), (0, -1.0, 0), 0.03), anneau((0, -1.15, 0), 0.75, 0.05), *[chemin([(0, -0.9, 0), (0.4 * math.cos(a), -1.3, 0.4 * math.sin(a)), (0.75 * math.cos(a), -1.12, 0.75 * math.sin(a))], [0.03] * 3) for a in np.arange(8) * math.pi / 4]), (-1.0, -1.5, -1.0), (1.0, 0.1, 1.0), 0.055, 1300),
         P_("verre", "ffe0a0", unir(*[oeuf((0.75 * math.cos(a), -0.98, 0.75 * math.sin(a)), (0.07, 0.13, 0.07)) for a in np.arange(8) * math.pi / 4]), (-1.0, -1.2, -1.0), (1.0, -0.7, 1.0), 0.045, 420)]
    return P, []


def moulin():
    s = Ronde("moulin", 5.0, 5.6, "f6ead2", "c9a06a", sol=("c08a5c", "b47e52"))
    # la meule, son coffre, l'arbre et ses engrenages (ils tournent : l'eau est revenue)
    s.pose(solide("bois", "9a6a44", tour([(0, 1.35), (0.55, 1.35), (0.60, 1.28)]), (-1.6, -0.1, -1.6), (1.6, 0.8, 1.6), 0.10, 900), 0, -0.6)
    s.mobiles.append(("meule", ([P_("pierre", "cbbfae", lambda p: smax(tour([(0, 1.12), (0.30, 1.12)])(p), -tour([(-0.1, 0.24), (0.5, 0.24)])(p), 0.03), (-1.3, -0.05, -1.3), (1.3, 0.4, 1.3), 0.08, 900), P_("bois", "6b3f22", unir(boudin((0, 0, 0), (0, 3.9, 0), 0.13), boite((0, 0.15, 0), (0.6, 0.06, 0.08), 0.03)), (-0.7, -0.05, -0.3), (0.7, 4.1, 0.3), 0.08, 420),
                      P_("uni", "8f7a62", unir(*[boite((0.7 * math.cos(a), 0.31, 0.7 * math.sin(a)), (0.32, 0.015, 0.03), 0.01, ry(-math.degrees(a) + 20)) for a in np.arange(6) * math.pi / 3]), (-1.2, 0.25, -1.2), (1.2, 0.36, 1.2), 0.035, 420)] + [q.place((0, 3.55, 0)) for q in roue_dentee(1.05, 0.13, 18)],
                     [maille(tour([(0, 1.12), (0.30, 1.12)]), (-1.3, -0.1, -1.3), (1.3, 0.5, 1.3), 0.16, 200)]), (0, 0.60, -0.6), dict(type="tour", vit=0.6)))
    s.mobiles.append(("engrenage", (roue_dentee(0.72, 0.13, 12, "b9773f", 4) + [P_("bois", "6b3f22", boudin((0, -0.3, 0), (0, 1.2, 0), 0.10), (-0.2, -0.4, -0.2), (0.2, 1.3, 0.2), 0.07, 120)], []), (1.84, 4.15, -0.6), dict(type="tour", vit=-0.9)))
    # la trémie
    s.pose(([P_("bois", "c98f56", lambda p: np.maximum(np.abs(np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])) - 0.16 - 0.42 * np.clip(p[:, 1], 0, 0.7)) - 0.03, np.maximum(p[:, 1] - 0.7, -p[:, 1])), (-0.6, -0.05, -0.6), (0.6, 0.8, 0.6), 0.05, 700)], []), 0.0, -1.35, 0, 1.35)
    g = np.random.default_rng(5)
    for (a, r, k) in ((-30, 4.1, 1.35), (-46, 4.2, 1.2), (-60, 4.1, 1.05), (-72, 4.2, 0.9), (-83, 4.2, 0.75), (-92, 4.2, 0.6)):       # du plus gros au plus petit
        x, z = s.en(a, r)
        P, S = sac("efe2c4", int(a) % 5)
        s.pose(([q.place(e=k) for q in P], [(v * k, n, t) for (v, n, t) in S]), x, z, g.uniform(0, 360))
    x, z = s.en(-101, 4.2)
    s.pose(([q.place(e=0.36) for q in sac("f4c4a2")[0]], []), x, z)
    s.pose(poudre(0.75, 0.40), *s.en(50, 3.6))
    s.pose(poudre(0.45, 0.24), *s.en(66, 3.0))
    s.contre(etagere(1.9, 1.9, n=3, plein="pains", graine=12), 88, 0.42)
    s.pose(escabeau(4, 0.9, 0.42, "c98f56"), *s.en(122, 2.7), -122 + 180)
    s.contre(solide("bois", "a8764c", boite((0, 0.84, 0), (0.62, 0.84, 0.36), 0.08), (-0.8, -0.1, -0.5), (0.8, 1.8, 0.5), 0.08, 420), 122, 0.62)
    for a in (-10, 24, -118):
        s.sur_mur(B.fenetre(l=1.0, h=1.4, volet="5f8f5a", volets=False, fleurs=False), a, 1.7)
    s.ob("lumiere", 0.8, 1.6, 3.4, couleur="ffe6b0", portee=11.0, force=2.8)
    s.pose(suspension(1.0, "c9a06a"), 0.8, 2.6, 0, s.haut)
    s.ob("curieux", 0.0, 0.5, 1.0, son="engrenage", portee=1.5, texte=["La meule tourne depuis que l'eau est revenue. Il n'y a rien dessous.", "Le meunier dit que ça l'occupe."])
    s.ob("curieux", x, z, 0.7, texte=["Des sacs, du plus gros au plus petit. Le dernier tient dans une main.", "« Miettes. Pour Olive. Pour ses moineaux. Enfin, pour Miette, et pour l'autre Miette. »"])
    for (q, w, y) in ((*s.en(122, 4.35), 2.5), (*s.en(-30, 4.1), 2.0), (*s.en(50, 3.6), 1.1)):
        s.ob("goutte", q, w, y)
    s.fini("Le moulin")


# ------------------------------------------------------------------------------------------------ au Jardin
def vent():
    """Dans la tour du vent : la réserve de Garance."""
    s = Ronde("vent", 4.6, 5.2, "f0dfbd", "d98f62", sol=("c9a884", "bd9c78"), vers="jardin")
    # la rose des vents, au sol
    for i in range(8):
        a, L = math.radians(45 * i), 2.5 if i % 2 == 0 else 1.6
        d, n = V(math.sin(a), 0, -math.cos(a)), V(math.cos(a), 0, math.sin(a))
        for q, c in ((-1, "34597c" if i % 2 == 0 else "d98f62"), (1, "8fb7dc" if i % 2 == 0 else "f4c4a2")):
            v = np.array([V(0, 0.03, 0), d * L + V(0, 0.03, 0), (d * 0.42 + n * q * 0.36) + V(0, 0.03, 0)])
            t = np.array([[0, 1, 2]])
            if np.cross(v[1] - v[0], v[2] - v[0])[1] > 0:
                t = t[:, ::-1]
            s.P.append(Piece("uni", c, v, np.tile(V(0, 1, 0), (3, 1)), t))
    s.tapis(0, 0, 2.9, "e6dcc8", "f4e9d2")
    s.contre(cadres_retournes(5), -28, 0.42)
    s.contre(cadres_retournes(4), 34, 0.42)
    s.pose(rouleaux(8, 1), *s.en(68, 3.7))
    s.pose(rouleaux(6, 2), *s.en(86, 3.8))
    s.contre(garnir(1.8, 1.7, 3, BOIS, lambda k, g: (pot_pinceaux(int(g.integers(9)))[0], 0.36), 3), -78, 0.42)
    s.contre(malle("5fae9c"), -112, 0.50)
    s.pose(escabeau(2, 0.9, 0.42, "c98f56"), *s.en(118, 3.2), 180 - 118)
    # douze oiseaux pliés, au bout de leurs fils
    g = np.random.default_rng(9)
    for i in range(12):
        a, r, y = i * 137.5, 0.7 + 2.5 * math.sqrt(i / 12), 2.5 + 1.5 * ((i * 5) % 12) / 12
        x, z = s.en(a, r)
        cap = (a + 90) if i != 7 else a - 90
        s.pose((oiseau_plie(("fffaf0", "f4dfa4", "bcd9e6", "f4c4c0")[i % 4], 1.15) + [corde([(0, 0.1, 0), (0, s.haut - y, 0)], 0.010, "8a7a6a")], []), x, z, -cap, y)
    for a in (-52, 8, 142):
        s.sur_mur(B.fenetre(l=0.95, h=1.3, volet="d98f62", volets=False, fleurs=False), a, 2.1)
    s.ob("lumiere", 0, 0, 3.6, couleur="fff0d0", portee=11.0, force=2.6)
    x, z = s.en(76, 3.4)
    s.ob("curieux", x, z, 1.1, texte=["Des toiles roulées, la peinture en dedans. « Ciel, essai 1. » « Ciel, essai 2. » Il y en a jusqu'à 31.", "Dehors, c'est le 32."])
    s.ob("curieux", 0.0, -0.3, 1.0, portee=1.4, texte=["Des oiseaux en papier, au bout d'un fil. Ils regardent tous du même côté, sauf un."], qui="plume")
    x, z = s.en(-28, 3.4)
    s.ob("curieux", x, z, 1.1, texte=["Des tableaux retournés contre le mur, pour ne plus les voir.", "Au dos du premier : « Trop bleu. » Au dos du deuxième : « Pas assez bleu. » Au dos du troisième : « C'est moi, ou c'est le bleu ? »"])
    for (a, r, y) in ((118, 4.0, 1.7), (-112, 3.9, 1.5), (180, 2.4, 0.7)):
        s.ob("goutte", *s.en(a, r), y)
    s.fini("Dans la tour du vent", musique="jardin")


def pot_pinceaux(g=0, c=None):
    c = c or ("d9694a", "5fae9c", "4f86c8", "f2b63c")[g % 4]
    r = np.random.default_rng(g)
    L = [boudin((0.04 * math.cos(a), 0.05, 0.04 * math.sin(a)), (0.11 * math.cos(a), 0.36 + 0.08 * r.random(), 0.11 * math.sin(a)), 0.013) for a in np.arange(5) * 1.257 + r.random()]
    return [P_("uni", c, tour([(0, 0.09), (0.20, 0.11)]), (-0.16, -0.03, -0.16), (0.16, 0.25, 0.16), 0.035, 160), P_("bois", BOIS, unir(*L), (-0.2, 0.1, -0.2), (0.2, 0.55, 0.2), 0.022, 320)], []


def atelier():
    """Chez Garance (on n'y entre qu'avec la clé, tout à la fin)."""
    with taille(7.0, 6.0):
        s = Salle("atelier", "f6ead2", "c9784a", sol=("c08a5c", "b47e52"), vers="jardin")
        # le chevalet, et la pomme carrée
        pomme = [P_("uni", "e2564a", boite((0.02, -0.02, 0.05), (0.20, 0.19, 0.03), 0.06), (-0.3, -0.3, 0), (0.3, 0.3, 0.1), 0.035, 200), trait("5f9c3f", [(0.02, 0.17), (0.06, 0.30), (0.16, 0.32)], r=0.02), trait("4f86c8", [(-0.46, -0.24), (0.46, -0.24)], r=0.016)]
        s.pose(chevalet(1.2, 0.9, "fffaf0", pomme), -1.2, -2.6, 24)
        s.pose(tabouret("d9694a", 0.52), -0.3, -1.4)
        s.pose(chevalet(0.9, 0.7), 2.0, -4.6, -14)
        # la grande table : des pots, des brosses, une palette
        s.pose(etabli(2.6), 4.4, -M.Z + 0.75)
        for i in range(6):
            s.pose(pot_pinceaux(i), 3.5 + 0.36 * i, -M.Z + 0.62 + 0.12 * (i % 2), 0, 0.98)
        s.pose(poele(), -5.9, -4.6, 40)
        s.ob("lumiere", -5.4, -4.0, 0.8, couleur="ff9a4a", portee=5.0, force=2.6)
        s.pose(fauteuil_rond("5fae9c"), -4.4, -2.4, 130)
        s.pose(etagere(2.4, 2.6, n=4, plein="pots", graine=14), -3.2, -M.Z + 0.05)
        s.pose(etagere(2.4, 2.2, n=4, graine=15, c="8a4f2f"), M.A - 0.05, -1.0, -90)
        s.pose(lit(1.3, 2.2, "9a70d0"), 5.6, 3.6, 180)
        s.pose(commode(1.3, 0.95, "5fae9c"), -M.A + 0.12, 1.2, 90)
        s.pose(bocal_poisson(), -M.A + 0.42, 1.2, 90, 0.98)
        s.pose(rouleaux(8, 4), 5.7, -3.6)
        s.pose(cadres_retournes(1), -5.2, 5.4, 180)
        # la corde à dessins : de nouveaux, et pas un seul d'effacé
        dessins = [trait("f2b63c", [(-0.1, 0.1), (0, 0.2), (0.1, 0.1), (0, 0), (-0.1, 0.1)]), trait("4f86c8", [(-0.2, -0.1), (-0.1, 0.0), (0, -0.1), (0.1, 0.0), (0.2, -0.1)]), trait("5f9c3f", [(-0.2, -0.2), (0, 0.2), (0.2, -0.2)]), trait("e2564a", [(-0.15, -0.2), (-0.15, 0.05), (0, 0.2), (0.15, 0.05), (0.15, -0.2)]), trait("8a5a94", [(-0.2, 0.1), (0.2, -0.1)], [(-0.2, -0.1), (0.2, 0.1)])]
        for i, d in enumerate(dessins):
            s.pose((feuille(0.5, 0.62, (-4, 5, -2, 6, -5)[i], [d])[0], []), -4.6 + 1.7 * i, 2.0, 0, 3.15 - 0.10 * math.sin(math.pi * (i + 0.5) / 5) * 2)
        s.pose(([corde([(-6.9 + 13.8 * t, 3.62 - 0.30 * math.sin(math.pi * t), 1.98) for t in np.linspace(0, 1, 15)])], []), 0, 0)
        fenetres(s, (-1.6, 90), (3.6, 90), (2.2, -90), volet="4f8f86")
        s.tapis(-1.0, -1.6, 2.4, "d9694a", "fff3df", "d9694a")
        s.tapis(4.6, 2.6, 1.5, "9a70d0", "f4e6f8")
        s.lampe(-1.0, -1.0, 1.3, "d9694a")
        s.lampe(4.6, 3.6, 1.4, "9a70d0")
        s.pose(table(1.15, 0.80, c="8a4f2f"), 1.7, -1.2)            # la table du milieu : le thé, et ce qu'elle dessine en ce moment
        for i, (x, z, a, d) in enumerate(((1.3, -1.5, 20, dessins[1]), (2.0, -1.4, -15, dessins[2]), (1.6, -0.8, 6, dessins[0]))):
            s.P += [q.place((x, 0.835 + 0.012 * i, z), ry(a) @ rot(-90, 0, 0)) for q in feuille(0.46, 0.58, 0, [d])[0]]
        s.pose(bol("e2564a", "8a4a2a"), 2.4, -0.9, 0, 0.82)
        s.pose(bol("4f86c8", "8a4a2a"), 1.0, -1.0, 0, 0.82)
        s.pose(tabouret("5fae9c"), 0.7, 0.2)
        s.pose(tabouret("e6b23c"), 3.1, -0.3)
        s.ob("curieux", -1.2, -2.4, 1.2, texte=["Une pomme. Carrée. Avec trois signatures différentes, toutes de Garance.", "« Je n'arrivais pas à choisir. Alors je n'ai pas choisi. »"])
        s.ob("curieux", 4.4, -5.0, 1.2, texte=["Ses pots, ses brosses, une palette pas lavée. Le bord de la table a toutes les couleurs de tous les tableaux.", "Il y a un tiroir marqué « Gommes ». Il est vide. Dedans, un mot : « Plus besoin. »"])
        s.ob("curieux", -M.A + 0.5, 1.2, 1.2, texte=["Un poisson rouge dans un bocal. Il est trop gros pour le bocal.", "« Pour Indigo. Il est à lui. Ne pas le laisser au soleil : il se vante. »"])
        for (x, z, y) in ((-0.3, -1.4, 1.2), (5.6, 3.4, 1.3), (-3.2, -5.6, 3.4), (2.0, -3.4, 0.7)):
            s.ob("goutte", x, z, y)
        s.fini("Chez Garance", musique="jardin")


def bocal_poisson():
    P, S = M.bocal(0.34)
    return P + [q.place((0, 0.32, 0), None, 0.52) for q in M.poisson()[0]], []


# ------------------------------------------------------------------------------------------------ plus loin
def ferme():
    s = Salle("ferme", "f7e6c4", "9aa85a", plinthe="5f6f34", sol=("c79a6a", "bb8d5e"), vers="collines")
    s.pose(cheminee_("e6d6bd"), -3.4, -M.Z + 0.30)
    s.pose(marmite(), -3.4, -3.45)
    s.ob("lumiere", -3.4, -3.8, 1.0, couleur="ff9a4a", portee=5.0, force=2.8)
    s.pose(table(1.25, 0.84, nappe_="f4c4a2"), 0.8, 0.6)
    oeufs = [P_("uni", c, unir(*[oeuf((x, 0.10, z), (0.075, 0.10, 0.075)) for (x, z) in L]), (-0.4, -0.03, -0.4), (0.4, 0.25, 0.4), 0.035, 110 * len(L)) for c, L in (("fbf1dc", ((-0.10, 0.0), (0.08, 0.10), (0.02, -0.14))), ("e6b98a", ((0.16, -0.06), (-0.06, 0.16))))]
    panier = revolution("c98f56", [(0.01, 0.0), (0.0, 0.24), (0.17, 0.33), (0.20, 0.36), (0.17, 0.35)], tex="bois")
    s.pose((panier + oeufs, []), 0.8, 0.5, 0, 0.86)
    for (x, z) in ((-0.9, 0.9), (2.4, 1.0), (0.9, 2.3)):
        s.pose(tabouret("9aa85a"), x, z)
    # le nid vide, sur son trône
    s.pose(cube(0.42, "c98f56"), 3.1, -3.7)
    s.pose(([P_("uni", "e6c46a", lambda p: anneau((0, 0.12, 0), 0.34, 0.13)(p) + 0.02 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 19 + p[:, 1] * 30), (-0.6, -0.05, -0.6), (0.6, 0.35, 0.6), 0.05, 900)], []), 3.1, -3.7, 0, 0.86)
    s.mur(tableau(1.0, 0.8, "fffaf0", OR, [trait("c4553d", [(-0.24, -0.05), (-0.10, 0.12), (0.14, 0.10), (0.26, 0.22)], [(-0.24, -0.05), (0.05, -0.18), (0.20, 0.02)]), trait("8f8a96", [(0.26, 0.22), (0.34, 0.18)], [(0.0, -0.18), (0.0, -0.30)], [(0.08, -0.16), (0.10, -0.30)])])[0], 3.0, 0, 2.6)
    for (x, z, a) in ((5.4, -1.6, 0), (5.3, -0.6, 40), (5.5, 0.6, 70)):
        s.pose(bidon(), x, z, a)
    s.pose(etagere(2.0, 1.9, n=3, plein="pains", graine=22), 0.4, -M.Z + 0.05)
    s.pose(sac("e6c46a", 3), -5.3, 1.0)
    s.pose(sac("efe2c4", 1), -5.2, 2.1, 60)
    s.pose(plante(1.0, "9aa85a", 17), -5.0, 3.6)
    fenetres(s, (-0.6, 90), (1.8, -90), volet="5f9c3f")
    s.tapis(0.8, 0.7, 2.3, "9aa85a", "fff3df", "9aa85a")
    s.lampe(0.8, 0.6, 1.3, "c8553d")
    s.ob("curieux", 3.1, -3.5, 1.0, texte=["Un nid vide, sur un coussin. Au mur, l'esquisse d'une poule, recommencée onze fois.", "« J'ai peint les œufs avant la poule. Depuis, j'hésite. G. »"])
    s.ob("curieux", 0.8, 0.5, 1.0, son="tic", texte=["Des œufs. L'un d'eux a bougé.", "Non. Si. Il attend sûrement que sa mère soit décidée."])
    for (x, z, y) in ((0.4, -4.75, 2.5), (5.4, -0.6, 1.8), (-3.4, 0.8, 0.7)):
        s.ob("goutte", x, z, y)
    s.fini("La ferme", musique="collines")


def bidon(c="b9c4cc"):
    return solide("uni", c, unir(tour([(0, 0.27), (0.62, 0.27), (0.80, 0.14), (0.90, 0.14), (0.95, 0.19), (1.0, 0.17)]), *[anneau((q * 0.25, 0.70, 0), 0.08, 0.02, rot(90, 0, 0)) for q in (-1, 1)]), (-0.45, -0.05, -0.4), (0.45, 1.1, 0.4), 0.05, 700)


def phare():
    """Le dedans des phares : il n'y en a qu'un pour les trois, avec trois portes."""
    s = Ronde("phare", 5.0, 5.4, "f6efe0", "8fb7c9", plinthe="4f7f9a", sol=("c9b08a", "bda37d"), vers="vallee")
    s.O[0] |= dict(cle="phare_bleu", texte="Le phare de la Vallée. Sa lampe dort encore, sa porte aussi.")
    for (a, vers, cle, c, t) in ((-60, "collines", "phare_vert", "4fae5a", "Le phare des Collines. Sa lampe dort encore, sa porte aussi."), (60, "fete", "phare_rouge", "e2564a", "Le phare de la Fête. Sa lampe dort encore, sa porte aussi.")):
        s.mur(B.porte(bois=c)[:-1], 0, -a, 0.0)
        x, z = s.en(a, s.R)
        s.O.append(dict(genre="porte", nu=True, pos=[round(x, 3), 0.0, round(z, 3)], angle=-a, vers=vers, cle=cle, texte=t))
    for (a, c) in ((180, "4a86d8"), (-60, "4fae5a"), (60, "e2564a")):          # un vitrail au-dessus de chaque porte
        s.sur_mur([P_("uni", CREME, anneau((0, 0, 0.05), 0.44, 0.06, rot(90, 0, 0)), (-0.6, -0.6, -0.05), (0.6, 0.6, 0.2), 0.045, 420), P_("verre", c, lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1]) - 0.42, np.abs(p[:, 2] - 0.04) - 0.02), (-0.5, -0.5, -0.02), (0.5, 0.5, 0.1), 0.05, 200)], a, 3.35)
    # la grande lentille de rechange, au milieu
    s.pose(solide("bois", "8a5233", tour([(0, 0.95), (0.10, 0.95), (0.18, 0.70), (0.62, 0.36), (0.74, 0.58)]), (-1.1, -0.1, -1.1), (1.1, 0.9, 1.1), 0.08, 700), 0, -0.2)
    lentille = lambda p: oeuf((0, 0.72, 0), (0.62, 0.72, 0.62))(p) + 0.03 * np.cos(p[:, 1] * 24)
    s.pose(([P_("verre", "dff2ff", lentille, (-0.8, -0.1, -0.8), (0.8, 1.6, 0.8), 0.055, 1500), P_("uni", OR, unir(anneau((0, 0.05, 0), 0.40, 0.05), anneau((0, 1.40, 0), 0.24, 0.05), *[chemin([(0.40 * math.cos(a), 0.05, 0.40 * math.sin(a)), (0.68 * math.cos(a), 0.72, 0.68 * math.sin(a)), (0.24 * math.cos(a), 1.40, 0.24 * math.sin(a))], [0.025] * 3) for a in np.arange(4) * math.pi / 2]), (-0.8, -0.1, -0.8), (0.8, 1.6, 0.8), 0.045, 700)], [maille(tour([(0, 0.55), (1.4, 0.45)]), (-0.7, -0.2, -0.7), (0.7, 1.6, 0.7), 0.16, 120)]), 0, -0.2, 0, 0.74)
    # la chambre du gardien, tout en rond
    s.contre(lit(1.05, 2.0, "4a86d8"), 0, 1.10)
    s.contre(commode(1.0, 0.8, "8fb7c9"), 26, 0.36)
    s.contre(etagere(1.5, 1.9, n=3, graine=44, c="4f7f9a"), -27, 0.42)
    s.pose(table(0.7, 0.80, c="8a4f2f"), *s.en(118, 3.5))
    s.pose(tabouret("4a86d8"), *s.en(100, 2.7))
    s.pose(([P_("uni", "4f7f9a", boite((0, 0.02, 0), (0.26, 0.02, 0.19), 0.012), (-0.3, -0.03, -0.25), (0.3, 0.08, 0.25), 0.035, 80), P_("uni", "fffaf0", boite((0, 0.05, 0), (0.23, 0.02, 0.17), 0.012), (-0.3, 0, -0.25), (0.3, 0.1, 0.25), 0.035, 80)], []), *s.en(118, 3.5), -110, 0.82)
    s.pose(rouleau_corde(), *s.en(-112, 3.9))
    s.contre(malle("4f7f9a"), -128, 0.55)
    s.ob("lumiere", 0, -0.2, 2.6, couleur="eaf6ff", portee=11.0, force=2.8)
    s.ob("curieux", 0, -0.2, 1.4, texte=["Trois portes, une seule pièce. Il y a un mot sur la lentille.", "« J'ai peint trois phares. Je n'ai peint qu'un seul dedans. Ça ira bien, personne n'ira voir. G. »"], qui="")
    x, z = s.en(118, 3.5)
    s.ob("curieux", x, z, 1.0, texte=["Le journal du gardien. « Lundi : rien. Mardi : rien, mais au loin. Mercredi : j'ai changé de fenêtre. »", "Il a trois manteaux au clou. Un pour chaque temps qu'il fait."])
    for (a, r, y) in ((0, 3.9, 1.4), (-128, 3.9, 1.5), (150, 2.6, 0.7)):
        s.ob("goutte", *s.en(a, r), y)
    q = lambda a: [round(c, 3) for c in s.en(a, s.R - 1.5)]
    s.fini("Le dedans des phares", musique="vallee", arrivees={v: [q(a)[0], 0.2, q(a)[1], -a % 360] for v, a in (("collines", -60), ("fete", 60))})


def rouleau_corde():
    return [P_("uni", "c9b48a", unir(*[anneau((0, 0.07 + 0.12 * k, 0), 0.36 - 0.02 * k, 0.07) for k in range(4)]), (-0.6, -0.05, -0.6), (0.6, 0.6, 0.6), 0.05, 700)], [maille(tour([(0, 0.42), (0.5, 0.36)]), (-0.6, -0.2, -0.6), (0.6, 0.7, 0.6), 0.13, 100)]


FAIRE = dict(fleurs=fleurs, auberge=auberge, facteur=facteur, lanternes=lanternes, serre=serre, musique=musique, freres=freres, timide=timide, cabane=cabane, theatre=theatre, moulin=moulin, vent=vent, atelier=atelier, ferme=ferme, phare=phare)
if __name__ == "__main__":
    L = [x for x in [q.replace("maison_", "") for q in sys.argv[1:]] if x in FAIRE] or list(FAIRE)
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(FAIRE[x]) for x in L]:
            f.result()
