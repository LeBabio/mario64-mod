#!/usr/bin/env python3
"""
Le Jardin de l'Atelier : une île ronde dans le ciel, l'atelier de Garance, et un parcours par geste. Sculpté comme le bourg.

    python3 outils/jardin.py [--sol]   # puis : godot --headless --path jeu -s outils/lods.gd
"""
import json
import math
import os
import sys
import zlib

import numpy as np

import perles

import bati as B
import bourg as BG
import escaliers as E
from bati import maille, plan_rond, ry, smax
from bourg import SORTIE, Niveau, P_, banc, dist_rue, bruit2, lisse, massif, tonneau
from sculpture import V, anneau, boite, boudin, boule, chemin, oeuf, rot, tour, unir

D = 50.0
ETANG = (-19.0, 20.5)
CHEMINS = [([(0, 19), (0.6, 13), (0, 6)], 1.6), ([(0, -6), (-0.8, -13), (0, -18), (-3.0, -22.6)], 1.6), ([(0, -18), (3.5, -23), (6, -27)], 1.3), ([(6, -8.6), (15, -9.6), (25, -8.6)], 1.4), ([(-6, -8.6), (-15, -9.4), (-24, -10.5)], 1.4)]


def rebord(a):
    """Le rayon de l'île, un peu ondulé."""
    return 45.6 + 1.1 * np.sin(5 * a + 1) + 0.7 * np.sin(11 * a)


def haut(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    r = np.hypot(x, z)
    h = 0.7 * np.sin(x / 7.0 + 0.6) * np.cos(z / 8.3)
    plat = np.clip((r - 9) / 9, 0, 1)
    for (cx, cz, rr) in ((29, -9, 9), (-29, -13, 10), (-19, 20.5, 9), (6, -31, 9), (21, 25, 11), (-6.5, -26.2, 4.4)):
        plat = np.minimum(plat, np.clip((np.hypot(x - cx, z - cz) - rr) / 5, 0, 1))
    h = h * plat
    d = np.hypot(x - ETANG[0], z - ETANG[1])
    t = np.clip((10 - d) / 6, 0, 1)
    return h - 6.2 * t * t * (3 - 2 * t) + 1.6 * np.clip((r - 33) / 15, 0, 1) ** 2


def masques(x, z):
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    terre = np.full(np.shape(x), 99.0)
    for (pts, w) in CHEMINS:
        terre = np.minimum(terre, dist_rue(x, z, pts) - w)
    return np.hypot(x, z) - 7.8 + n * 0.3, terre + n, np.hypot(x - ETANG[0], z - ETANG[1]) - 9.4 + n


def ile(N):
    na, nr = 144, 44
    A = np.linspace(0, 2 * math.pi, na + 1)
    s = np.concatenate([np.linspace(0, 0.9, nr - 8), np.linspace(0.9, 1.0, 9)[1:]])
    AA, SS = np.meshgrid(A, s)
    X, Z = np.cos(AA) * SS * rebord(AA), np.sin(AA) * SS * rebord(AA)
    e = 0.05
    n = np.stack([-(haut(X + e, Z) - haut(X - e, Z)) / (2 * e), np.ones_like(X), -(haut(X, Z + e) - haut(X, Z - e)) / (2 * e)], -1)
    surf, coll = [], []

    def tuiles(tex, P, Nn, uv, col, pas):
        h, l = P.shape[:2]
        for i0 in range(0, l - 1, pas):
            si = slice(i0, min(i0 + pas, l - 1) + 1)
            p, m = P[:, si].reshape(-1, 3), Nn[:, si].reshape(-1, 3)
            m = m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-6)
            w = P[:, si].shape[1]
            k = np.arange(h * w).reshape(h, w)
            a, b, c, d = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, 1:].ravel(), k[1:, :-1].ravel()
            t = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
            f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
            t = t[np.linalg.norm(f, axis=1) > 1e-7]
            f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
            t = np.where(((f * m[t].sum(1)).sum(1) > 0)[:, None], t[:, [0, 2, 1]], t)
            surf.append(N.surface(tex, p, m, uv[:, si].reshape(-1, 2), col[:, si].reshape(-1, 4), t))
            coll.append(p[t].reshape(-1, 3))
    P = np.stack([X, haut(X, Z), Z], -1)
    tuiles("sol_jardin", P, n, np.stack([(X + D) / (2 * D), (Z + D) / (2 * D)], -1), np.full(X.shape + (4,), 255.0) * [1, 1, 1, 0], 24)
    # les flancs : la terre s'arrondit, puis la roche plonge dans les nuages
    u = np.linspace(0, 1, 15)
    AA, U = np.meshgrid(A, u)
    R = rebord(AA) * (1 + 0.012 * np.sin(np.minimum(U * 14, math.pi))) * (1 - 0.86 * U ** 1.9) + 1.3 * np.sin(AA * 9 + U * 5) * np.sin(U * math.pi) + 0.7 * np.sin(AA * 23 - U * 9) * np.sin(U * math.pi)
    X, Z = np.cos(AA) * R, np.sin(AA) * R
    Y = haut(np.cos(AA) * rebord(AA), np.sin(AA) * rebord(AA)) - 24 * U ** 1.25
    P = np.stack([X, Y, Z], -1)
    du, da = np.gradient(P, axis=0), np.gradient(P, axis=1)
    da[:, 0] = da[:, -1] = (P[:, 1] - P[:, -2]) / 2
    m = np.cross(du, da)
    m *= np.sign((m * np.stack([X, -0.5 * R, Z], -1)).sum(-1, keepdims=True) + 1e-9)
    m[0] = m[0] / np.maximum(np.linalg.norm(m[0], axis=-1, keepdims=True), 1e-6) + V(0, 0.9, 0)
    g = lisse(0.03, 0.12, U)[..., None]
    col = V(118, 168, 66) * (1 - g) + (V(222, 178, 128) * (1 - U[..., None] * 0.35)) * g
    tuiles("pierre", P, m, np.zeros(X.shape + (2,)), np.concatenate([col, np.zeros(X.shape + (1,))], -1), 24)
    return surf, np.concatenate(coll)


# ------------------------------------------------------------------------------------------------ ce qu'on escalade
def solide(tex, c, f, lo, hi, pas, faces, gros=None):
    return P_(tex, c, f, lo, hi, pas, faces), maille(f, lo, hi, gros or pas * 1.8, max(200, faces // 3))


def cheminee():
    """Deux vieilles tours de guet, juste assez proches pour rebondir de l'une à l'autre."""
    P, S = [], []
    for (cx, top) in ((-3.4, 11.8), (3.4, 13.4)):
        pl = plan_rond(1.6, 2.6, 0.8)
        f = lambda p: np.maximum(pl(p[:, 0] - cx, p[:, 2]), np.maximum(p[:, 1] - top + 0.3, -1.5 - p[:, 1]))
        a = solide("pierre", "e6d3ae", f, (cx - 1.9, -1.5, -2.9), (cx + 1.9, top, 2.9), 0.16, 1500)
        s = -1 if cx < 0 else 1
        pc = plan_rond(1.72, 2.82, 0.9)
        g = lambda p: B.smax(pc(p[:, 0] - cx - s * 0.12, p[:, 2]), np.abs(p[:, 1] - top + 0.2) - 0.2, 0.08)
        b = solide("uni", "f9efdb", g, (cx - 2.2, top - 0.6, -3.1), (cx + 2.2, top + 0.2, 3.1), 0.09, 900)
        P += [a[0], b[0]]
        S += [a[1], b[1]]
        P += [k.place((cx, 0.6 + q, 2.6)) for q in (2.4, 6.6) for k in B.fenetre(volets=q < 5, fleurs=q > 5)]
        P += [k.place((cx + s * 1.62, 0, 0.6), ry(90 * s)) for k in B.lierre(top * 0.7, 3)]
    dos = lambda p: boite((0, 5.0, -2.25), (2.0, 6.4, 0.32), 0.1)(p)
    a = solide("pierre", "d9c29a", dos, (-2.2, -1.6, -2.7), (2.2, 11.6, -1.8), 0.13, 500)
    return P + [a[0]], S + [a[1]]


TOUR = (-29.0, -13.0)
PORTE_TOUR = 318                         # de quel côté est sa porte
CHEMIN_TOUR = []                         # (angle, hauteur, saut ?) : la montée, pour les essais


def tour_du_vent():
    """La tour du vent : un escalier de bois en fait le tour. Il a perdu des morceaux, il faut sauter ; il y a toujours la place."""
    f = tour([(-2, 3.95), (0, 3.85), (0.9, 3.4), (7, 3.2), (13.9, 3.15), (14.3, 3.38), (15.0, 3.40)])
    # la porte : une niche bien plate taillée dans le pied du mur ; le bandeau de brique s'arrête de chaque côté
    Rp, zp, yp = ry(PORTE_TOUR), 3.30, B.PERRON
    dans = lambda p: p @ Rp                                 # (dans le repère de la porte)
    niche = lambda p: np.maximum(np.maximum(np.abs(dans(p)[:, 0]) - 0.86, zp - dans(p)[:, 2]), np.maximum(p[:, 1] - 2.6, -2.5 - p[:, 1]))
    mur = lambda p: B.smax(f(p), -niche(p), 0.06)
    a = solide("pierre", "f0dfbd", mur, (-4.3, -2, -4.3), (4.3, 15.2, 4.3), 0.17, 3000)
    P, S = [a[0]], [a[1]]
    for (y, r) in ((1.0, 3.42), (8.0, 3.2), (13.6, 3.2)):
        an = anneau((0, y, 0), r, 0.16)
        P.append(P_("uni", "d98f62", (lambda p, an=an: B.smax(an(p), np.minimum(0.98 - np.abs(dans(p)[:, 0]), dans(p)[:, 2]), 0.08)) if y < 2 else an, (-4, y - 0.3, -4), (4, y + 0.3, 4), 0.09, 1000))
    P.append(P_("uni", "f9efdb", anneau((0, 14.86, 0), 3.36, 0.15), (-4.2, 14.6, -4.2), (4.2, 15.1, 4.2), 0.09, 1100))
    r0, r1, R = 3.36, 5.7, dict(main="d98f62", mur=3.2)
    C = CHEMIN_TOUR
    C.clear()
    E.colimacon(P, S, 4, 150, 0.0, 4.5, r0, r1, trous=(10, 9), **R)
    C += [(8, 0.1, 0), (60, 1.7, 0), (110, 3.3, 0), (145, 4.35, 0)]
    E.colimacon(P, S, 176, 254, 4.95, 7.3, r0, r1, trous=(9, 9), **R)
    C += [(182, 5.1, 1), (215, 6.1, 0), (249, 7.15, 0)]
    for (q, y) in ((282, 7.75), (308, 8.35)):                # deux planches qui tiennent encore
        E.palier(P, S, q - 9.5, q + 9.5, y, r0 + 0.1, r1, mur=3.2)
        C.append((q, y, 1))
    E.colimacon(P, S, 330, 424, 8.8, 11.7, r0, r1, trous=(9, 9), **R)
    C += [(336, 8.95, 1), (380, 10.3, 0), (419, 11.55, 0)]
    E.palier(P, S, 446, 500, 12.25, r0, r1 + 0.5, mur=3.15)
    C += [(454, 12.25, 1), (480, 12.25, 0)]
    E.palier(P, S, 516, 552, 13.4, r0, r1 + 0.2, mur=3.15)
    C += [(530, 13.4, 1)]
    for (b, y) in ((20, 5.6), (75, 7.4), (130, 9.4), (232, 10.4), (300, 3.2), (345, 5.4), (180, 2.0), (262, 12.0), (40, 12.6)):
        P += [q.place((3.2 * math.sin(math.radians(b)), y, 3.2 * math.cos(math.radians(b))), ry(b)) for q in B.fenetre(volets=False, fleurs=y < 6)]
    ou = Rp @ V(0, yp, zp)
    P += [q.place(ou, Rp) for q in B.porte(l=1.15, h=2.1)]
    P += [q.place(Rp @ V(1.12, yp + 2.0, zp + 0.05), Rp) for q in B.lampe()]
    S.append(maille(lambda p: B.marches(dans(p) - V(0, yp, zp)), (ou[0] - 2.0, -0.6, ou[2] - 2.0), (ou[0] + 2.0, yp + 0.2, ou[2] + 2.0), 0.12, 500))
    mat = unir(boudin((0, 15, 0), (0, 19.2, 0), 0.13), boule((0, 19.3, 0), 0.22))      # le mât de l'hélice, au bord
    P.append(P_("bois", "8a5233", mat, (-0.4, 14.8, -0.4), (0.4, 19.7, 0.4), 0.08, 300).place((-2.3, 0, -1.2)))
    S.append(maille(lambda p: mat(p - V(-2.3, 0, -1.2)), (-2.8, 14.8, -1.7), (-1.8, 19.7, -0.7), 0.1, 160))
    return P, S


def helice():
    """Elle tourne en haut de la tour du vent (axe : z)."""
    P = [P_("uni", "f2c43c", oeuf((0, 0, 0), (0.3, 0.3, 0.36)), (-0.4, -0.4, -0.5), (0.4, 0.4, 0.5), 0.06, 260)]
    pale = lambda p: B.smax(B.smax(np.abs(p[:, 0] - 0.34 * np.clip(p[:, 1] / 2.0, 0, 1)) - 0.12 - 0.40 * np.clip(p[:, 1] / 2.0, 0, 1), np.maximum(p[:, 1] - 2.0, 0.2 - p[:, 1]), 0.2), np.abs(p[:, 2] - 0.18 * p[:, 0]) - 0.04, 0.03)
    for i, c in enumerate(("e8566c", "f7ecd6", "4f8fc8", "f7ecd6")):
        k = P_("uni", c, pale, (-0.8, 0, -0.4), (1.1, 2.3, 0.4), 0.05, 420)
        P.append(k.place((0, 0, 0), rot(0, 0, 90 * i)))
    return P, []


def colonne(h, r=1.65):
    f = tour([(-3, r + 0.15), (0.3, r + 0.12), (0.6, r - 0.3), (h - 0.9, r - 0.38), (h - 0.5, r - 0.05), (h, r)])
    a = solide("pierre", "e6d3ae", f, (-2.1, -1.5, -2.1), (2.1, h + 0.2, 2.1), 0.13, 1100)
    b = P_("uni", "f9efdb", anneau((0, h - 0.17, 0), r - 0.03, 0.13), (-2.0, h - 0.4, -2.0), (2.0, h + 0.1, 2.0), 0.08, 500)
    return [a[0], b], [a[1]]


def terrasse(h, graine):
    """Une marche du potager : un mur de pierre arrondi, l'herbe dessus."""
    pl = plan_rond(1.32, 1.55, 0.45)
    a = solide("pierre", "e0c8a0", lambda p: B.smax(pl(p[:, 0], p[:, 2]), np.maximum(p[:, 1] - h + 0.12, -1 - p[:, 1]), 0.1), (-1.6, -1, -1.8), (1.6, h, 1.8), 0.11, 700)
    b = solide("uni", "8fc24e", lambda p: B.smax(pl(p[:, 0], p[:, 2]) - 0.05, np.abs(p[:, 1] - h + 0.13) - 0.13, 0.1), (-1.6, h - 0.4, -1.8), (1.6, h + 0.1, 1.8), 0.09, 600)
    return [a[0], b[0]], [a[1], b[1]]


def ilot(r):
    h = tour([(-0.75, r * 0.93), (-0.45, r + 0.05), (-0.12, r + 0.02), (0.0, r - 0.12)])
    g = tour([(-6.2, 0.1), (-4.6, r * 0.24), (-2.8, r * 0.55), (-1.3, r * 0.82), (-0.45, r * 0.95)])
    a = solide("uni", "8fc24e", h, (-r - 0.3, -1.1, -r - 0.3), (r + 0.3, 0.2, r + 0.3), 0.13, 900)
    roc = lambda p: g(p) + 0.12 * np.sin(p[:, 0] * 2.1 + p[:, 1]) * np.sin(p[:, 2] * 2.3 - p[:, 1] * 1.4)
    b = solide("pierre", "deb280", roc, (-r - 0.3, -6.6, -r - 0.3), (r + 0.3, -0.3, r + 0.3), 0.17, 1200)
    return [a[0], b[0]], [a[1], b[1]]


def ponton():
    pl = unir(*[boite((-2.7 + 0.6 * i, -0.02, 0), (0.27, 0.10, 0.95), 0.06) for i in range(10)])
    f = unir(boite((0, -0.22, 0.6), (3.0, 0.10, 0.10), 0.04), boite((0, -0.22, -0.6), (3.0, 0.10, 0.10), 0.04), *[boudin((x, -4, s * 0.92), (x, 0.55, s * 0.92), 0.13) for x in (-2.7, 0.4) for s in (-1, 1)])
    return [P_("bois", "b9794a", pl, (-3.1, -0.3, -1.1), (3.1, 0.2, 1.1), 0.06, 1600), P_("bois", "8a5233", f, (-3.2, -4.1, -1.2), (3.2, 0.8, 1.2), 0.09, 900)], [maille(unir(boite((0, -0.1, 0), (3.0, 0.18, 0.95), 0.05), f), (-3.2, -4.1, -1.2), (3.2, 0.8, 1.2), 0.12, 700)]


def estrade():
    """Le plancher où Garance peint, dehors, face à la lumière."""
    pl = unir(*[boite((-2.25 + 0.5 * i, 0.05, 0), (0.235, 0.20, 2.75), 0.05) for i in range(10)])
    return [P_("bois", "b9794a", pl, (-2.7, -0.3, -2.9), (2.7, 0.4, 2.9), 0.07, 2600)], [maille(boite((0, -0.1, 0), (2.5, 0.35, 2.75), 0.05), (-2.7, -0.6, -2.9), (2.7, 0.4, 2.9), 0.15, 300)]


def arche_noyee():
    f = unir(chemin([(-2.3, -6.8, 0), (-2.25, -4.6, 0), (-1.7, -3.0, 0), (0, -2.35, 0), (1.7, -3.0, 0), (2.25, -4.6, 0), (2.3, -6.8, 0)], [0.75, 0.55, 0.5, 0.52, 0.5, 0.55, 0.75]))
    a = solide("pierre", "cfd8c0", f, (-3.2, -7, -0.9), (3.2, -1.6, 0.9), 0.12, 1500)
    return [a[0]], [a[1]]


def dalle_pont(l, dy, suit=None):
    """Une grande dalle de pierre d'ouest en est, qui monte de dy : un morceau du pont des îlots. suit : elle épouse cette ligne (x, y)."""
    # elle se pose à plat sur l'herbe, à chaque bout, un peu au-dessus ; entre les deux, elle monte, avec un léger dos
    y = lambda x: dy * (lisse(-l / 2 + 1.0, l / 2 - 1.0, x) - 0.5) + 0.12 * np.cos(np.clip(x / (l / 2 - 0.9), -1, 1) * math.pi / 2)
    if suit:
        X, Y = np.array(suit, float).T
        y = lambda x: sum(np.interp(x + d, X, Y) for d in (-0.3, -0.15, 0.0, 0.15, 0.3)) / 5
    bout = lambda p: np.hypot(np.maximum(np.abs(p[:, 0]) - l / 2 + 0.55, 0), np.maximum(np.abs(p[:, 2]) - 0.50 - 0.05 * np.cos(4.0 * p[:, 0]), 0)) - 0.55
    f = lambda p: smax(np.abs(p[:, 1] - y(p[:, 0]) + 0.15) - 0.20, bout(p), 0.09)
    a = solide("pierre", "f0dfbd", f, (-l / 2 - 0.3, -1.2, -1.4), (l / 2 + 0.3, 1.0, 1.4), 0.09, 900)
    return [a[0]], [a[1]]


ILOTS = ((39, 30, 0.6, 2.6), (45.1, 35.5, 0.9, 2.4), (51.4, 41.3, 1.4, 2.4), (58.8, 47.8, 1.9, 3.3), (69.0, 56.6, 1.7, 2.6))      # (le dernier : avec le grand élan)
COLONNES = ((20.5, -20, 1.9), (20.5, -24.6, 3.8), (24.2, -28.0, 6.0), (28.8, -25.6, 8.4))


def jardin(peindre):
    N = Niveau()
    surf, coll = ile(N)
    d = dict(nom="ile", pos=[0, 0, 0], surfaces=surf)
    d["collision"] = dict(debut=N.ajoute(coll, "<f4"), sommets=len(coll))
    N.batis.append(d)
    H = lambda x, z: float(haut(x, z))
    sans = [(0, 0, 8.2)]

    def pose(nom, PS, x, z, a=0.0, y=None, r=0.0):
        N.bati(nom, PS[0], PS[1], (x, H(x, z) if y is None else y, z), a)
        if r:
            sans.append((x, z, r))
    # l'atelier : une grande maison à colombages et sa tourelle
    MA, MT = dict(a=3.7, b=2.9, h=3.3, ht=3.5, graine=3), dict(a=2.1, b=2.1, h=5.4, ht=4.0, toit="cone", etages=2, graine=4)
    pose("atelier", B.maison(colombage=True, mur="f6ead2", tuile="d9694a", volet="4f8f86", fleur="f2b63c", **MA), 5.2, -31.0, 0, 0.0, 4.6)
    pose("tourelle", B.maison(mur="f4c4a2", tuile="6f7fc0", volet="5a78b8", fleur="e8566c", chem=None, **MT), 10.3, -31.6, 0, 0.0, 2.9)
    pose("estrade", estrade(), -6.5, -26.25, 0, 0.0, 3.6)
    pose("cheminee", cheminee(), 29, -9, 0, 0.0, 5.0)
    pose("tour", tour_du_vent(), *TOUR, 0, 0.0, 6.2)
    N.bati("helice", *helice(), (TOUR[0] - 2.3, 19.0, TOUR[1] - 0.75), 0, mobile=dict(type="tour", vit=1.5, axe="z"))
    pose("arche", arche_noyee(), *ETANG, 0, 0.0)
    pose("ponton", ponton(), -9.0, 20.5, 0, 0.13)
    for i, (x, z, y, r) in enumerate(ILOTS):
        pose("ilot%d" % i, ilot(r), x, z, 40 * i, y)
    # le pont des îlots : quand on a trouvé leur éclat, il se lève du vide
    # (le premier bout se pose sur la berge : à la hauteur du point le plus haut sous ses deux premiers mètres)
    sans.extend([(35.0, 26.45, 1.1), (36.2, 27.5, 1.1)])      # (pas de fleur au travers)
    pas = [(34.6, 26.1, max(H(34.6 + 0.75 * s - 0.66 * t, 26.1 + 0.66 * s + 0.75 * t) for s in (0.0, 0.5, 1.0, 1.5, 2.0) for t in (-0.9, 0.0, 0.9)), 0.0)] + [tuple(q) for q in ILOTS[:4]]
    for k in range(4):
        (xa, za, ya, ra), (xb, zb, yb, rb) = pas[k], pas[k + 1]
        n = math.hypot(xb - xa, zb - za)
        ux, uz = (xb - xa) / n, (zb - za) / n
        s0, s1 = max(0.0, ra - 0.7), n - rb + (0.7 if k else 1.8)
        m, l = (s0 + s1) / 2, s1 - s0
        berge = None
        if k == 0:                                           # la berge monte jusqu'au bord : la dalle la suit, puis descend sur l'îlot
            sol = lambda s: max(H(xa + ux * s - uz * t, za + uz * s + ux * t) for t in (-1.0, -0.5, 0.0, 0.5, 1.0)) + 0.04
            berge = [(s - m, sol(s) - (ya + yb) / 2) for s in (0.0, 1.0, 2.0, 2.8, 3.1)] + [(s1 - 0.8 - m, yb + 0.03 - (ya + yb) / 2), (s1 - m, yb + 0.03 - (ya + yb) / 2)]
        N.bati("pont%d" % k, *dalle_pont(l, (yb - ya), berge), (xa + ux * m, (ya + yb) / 2 + 0.035, za + uz * m), math.degrees(math.atan2(-uz, ux)), mobile=dict(type="leve", cle="eclat:jardin:3", bas=6.0 + 2.0 * k, duree=1.8 + 0.5 * k, **(dict(
            vue=[30.0, 9.0, 47.0, 47.0, 0.0, 37.0], dit="Le pont des îlots se relève") if k == 0 else {})))
    for k, y in enumerate((1.0, 2.0, 2.6, 3.4, 4.6, 6.0)):
        x = 16.3 + 2.6 * k
        pose("terrasse%d" % k, terrasse(y, k), x, 8.5, 0, 0.0, 2.3)
    for (x, z, y) in COLONNES:
        pose("colonne", colonne(y), x, z, 0, 0.0, 1.9)
    for i, (x, z, a) in enumerate(((7.0, 3.6, 243), (-7.0, 3.6, 117), (-5.2, -5.6, 43))):
        pose("banc", banc(), x, z, a, 0.0)
    for i, (x, z, l) in enumerate(((2.6, 10.0, 1.0), (-2.6, 10.0, 1.0), (1.9, -27.2, 1.0), (8.0, -27.6, 0.9), (-10.2, -24.6, 1.0), (3.2, -11.5, 1.0), (-3.6, -11.5, 1.0))):
        pose("massif", massif(c=("e8566c", "f2b63c", "9a70d0", "e88ab0")[i % 4], graine=i, l=l), x, z, 0, None, 1.6)
    for (x, z) in ((10.4, -27.0), (0.4, -30.2)):
        pose("tonneau", tonneau(), x, z, x * 40)

    # les retours, avec le vert puis le rouge : un rocher à treille, une île où l'on n'arrive qu'en planant
    from vallee import roche_lierre
    pose("rocher", roche_lierre(6.0, 9.0, 4.5, fond=3.0, graine=7), -36.0, 15.5, 100, 0.0, 5.0)
    # plus loin que le dernier îlot : une toile blanche, qui n'est pas vide (outils/iles.py)
    CACHE = (79.4, 65.8, 2.0)
    pose("ilot_cache", ilot(3.1), CACHE[0], CACHE[1], 15, CACHE[2])
    pose("ilot_haut", ilot(3.0), 49.0, -33.0, 20, 15.5)

    # puis avec le violet : de la tour du vent, un chemin d'ombres jusqu'à une île qu'on voyait sans pouvoir y aller
    ile_o = (-57.0, 20.0, -27.0)
    pose("ilot_ombre", ilot(2.8), ile_o[0], ile_o[2], 70, ile_o[1])

    sans.append((35.0, -20.0, 3.0))
    PALETTE = (8.6, H(8.6, -16.6) + 0.02, -16.6)
    sans.append((8.6, -16.6, 3.3))
    # les croquis : chacun chez soi, tourné vers qui arrive
    CROQUIS = [("grenouille", -9.6, 12.6, 60, {}), ("canard", -5.6, 14.6, 40, dict(nuit=[5.3, 0.0, 5.6])), ("papillon", -6.0, -12.4, 60, {}), ("escargot", 12.5, -6.2, 200, {}), ("moulinet", -13.5, -13.2, 60, {}),
               ("cerfvolant", 20.5, -24.6, 300, {}), ("g_papillon", -11.6, -21.6, 60, {}), ("g_moulinet", 0.6, -24.6, 340, {}), ("g_grenouille", -9.4, -28.6, 60, {}), ("tomates", -0.6, -27.6, 20, {}), ("mouton", 8.4, 15.4, 250, {})]
    for (q, x, z, a, plus) in CROQUIS:
        if q != "cerfvolant":
            sans.append((x, z, 1.0 if q != "mouton" else 1.6))
    O = []

    def ob(genre, x, y, z, **k):
        O.append(dict(genre=genre, pos=[round(float(x), 3), round(float(y), 3), round(float(z), 3)], **k))
    ob("toile", -6.5, 0.0, -26.5, vers="bourg", angle=0, si="nuit")
    ob("chevalet", -6.5, 0.0, -26.5, sauf="nuit")
    ob("dernier", 25.0, H(25.0, 23.0) - 0.05, 23.0, angle=227, si="chapitre5")            # le dernier tableau, sur son grand chevalet
    ob("pantin", -5.4, 0.25, -24.3, angle=205, qui="garance", sauf="nuit")
    ob("pantin", -5.4, 0.25, -24.3, angle=205, qui="garance", si="chapitre6")      # (elle est rentrée)
    ob("pot", 29.3, 6.02, 8.5, couleur="rouge", si="mission", sauf="pot_rouge")
    ob("pot", 0.0, 0.02, 0.0, couleur="jaune", si="mission", sauf="pot_jaune")      # au milieu de la grande pierre blanche : la meilleure feuille du jardin
    ob("pot", -19, H(-19, 23.5), 23.5, couleur="bleu", si="mission", sauf="pot_bleu")
    # la veille (scripts/veille.gd) : les croquis à réveiller, les siens, ses bêtises, sa grande palette
    ob("veille", 0, 0, 0, sauf="nuit")
    ob("palette_garance", *PALETTE, angle=20)
    ob("guet", 0, 0, 0, sauf="nuit")
    for (q, x, z, a, plus) in CROQUIS:
        ob("eveille", x, 3.82 if q == "cerfvolant" else H(x, z), z, angle=a, qui=q.replace("g_", ""), **({} if not q.startswith("g_") else dict(cle=q)), **plus)
    ob("croquis", 69.0, 2.9, 56.6, id=6, si="nuit")                                   # sur le tout dernier îlot
    ob("croquis", -14.8, -4.2, 24.0, id=7, si="nuit")                                 # au fond de l'étang, derrière l'arche
    ob("trouvaille", 10.5, 1.2, -37.5, quete="basile", id=1, si="pigment:jaune")
    ob("eclat", -29, 16.4, -13, id=0, nom="Le haut de la tour", si="nuit")
    ob("eclat", 32.4, 14.8, -9, id=1, nom="La cheminée aux deux murs", si="nuit")
    ob("eclat", *(ETANG[0], -4.5, ETANG[1]), id=2, nom="Le fond de l'étang", si="nuit")
    ob("eclat", 58.8, 3.5, 47.8, id=3, nom="Les îlots du vide", si="nuit")
    ob("eclat", 0, 1.7, 0, id=4, nom="Les perles", condition="perles", si="nuit")
    c, q = math.cos(math.radians(100)), math.sin(math.radians(100))
    ob("lierre", -36.0 + 0.05 * q, 0.0, 15.5 + 0.05 * c, id=0, l=4.4, h=9.0, angle=100, si="nuit")
    ob("eclat", -36.0 - 2.3 * q, 10.4, 15.5 - 2.3 * c, id=5, nom="Le rocher aux lierres", si="nuit")
    ob("brasero", 35.0, H(35.0, -20.0), -20.0, id=0, haut=25.0, r=2.4, si="nuit")
    ob("eclat", 49.0, 17.0, -33.0, id=6, nom="L'île du vent chaud", si="nuit")
    depart, om = (-29.0, 15.1, -13.0), []
    for k in range(1, 7):
        u = k / 7
        q = 1.7 * math.sin(k * 2.1)
        om.append((depart[0] + (ile_o[0] - depart[0]) * u - q * 0.68, depart[1] + 0.35 + (ile_o[1] - depart[1] - 0.35) * u, depart[2] + (ile_o[2] - depart[2]) * u + q * 0.73))
        ob("ombre", *om[-1], r=1.45, si="nuit")
    ob("eclat", ile_o[0], ile_o[1] + 1.35, ile_o[2], id=7, nom="L'île aux ombres", si="nuit")
    ob("cache", CACHE[0] + 0.95, CACHE[2], CACHE[1] + 0.85, vers="iles", titre="Les Îles du Ciel", angle=228, si="nuit")
    # --- ce que chaque éclat remet en marche (scripts/reveils.gd)
    ob("courant", 0, 0, 0, cle="eclat:jardin:0", v=13.0, pts=[[-26.4, 17.0, -10.8], [-14, 20.5, 1.5], [6, 18.5, 14.5], [25, 10.5, 24.5], [36.2, 4.2, 28.6]], vue=[2.0, 24.0, -20.0, -4.0, 14.0, 8.0],
       dit="La tour du vent souffle de nouveau : saute dans le courant !", si="nuit")
    ob("geyser", 29, 0.1, -9, cle="eclat:jardin:1", haut=13.8, r=1.7, vue=[29.0, 3.0, 4.0, 29.0, 7.5, -9.0], dit="La cheminée tire de nouveau : elle emporte jusqu'en haut", si="nuit")
    ob("nenuphars", ETANG[0], -0.62, ETANG[1], cle="eclat:jardin:2", pts=[[-14.7, -0.6, 19.2, 1.3], [-17.8, -0.6, 21.2, 1.45], [-21.0, -0.6, 19.6, 1.25], [-24.0, -0.6, 21.4, 1.4], [-26.6, -0.6, 19.9, 1.2]], vue=[-8.0, 6.0, 30.0, -20.0, -0.6, 20.0],
       dit="Les nénuphars géants refleurissent sur l'étang", si="nuit")
    ob("craies", 0, 0, 0, cle="eclat:jardin:4", vue=[7.0, 7.0, 12.0, 0.0, 0.5, 0.0], dit="Des flèches à la craie : elles montrent ce qui est encore caché ici", si="nuit")
    ob("courant", 0, 0, 0, cle="eclat:jardin:5", v=12.0, pts=[[-35.4, 11.6, 13.0], [-34.6, 15.5, 6.0], [-32.6, 19.0, -3.0], [-29.8, 19.2, -9.5]], vue=[-18.0, 12.0, 16.0, -33.0, 14.0, 2.0], dit="Un courant d'air relie le rocher à la tour du vent", si="nuit")
    ob("courant", 0, 0, 0, cle="eclat:jardin:6", v=14.0, pts=[[46.0, 17.6, -31.0], [32.0, 20.0, -20.0], [16.0, 15.0, -8.0], [5.5, 5.0, -1.0]], vue=[30.0, 24.0, 2.0, 30.0, 16.0, -18.0], dit="Le vent chaud ramène au milieu du jardin", si="nuit")
    ob("courant", 0, 0, 0, cle="eclat:jardin:7", v=14.0, pts=[[-54.6, 22.0, -24.0], [-47.0, 24.0, -10.0], [-36.0, 17.0, 6.0], [-24.5, 6.0, 17.5]], vue=[-20.0, 13.0, 34.0, -42.0, 18.0, -6.0], dit="Un courant d'air redescend de l'île vers l'étang", si="nuit")
    chemins_ombres = [[round(c, 3) for c in p] for p in om + [ile_o]]
    for k in range(4):
        ob("goutte", 29, 2.2 + 2.3 * k, -9)
    for (a, y, _) in [CHEMIN_TOUR[i] for i in (1, 2, 5, 7, 8, 10, 13)]:
        ob("goutte", TOUR[0] + 4.6 * math.sin(math.radians(a)), y + 0.7, TOUR[1] + 4.6 * math.cos(math.radians(a)))
    for k in range(6):
        a = k * math.pi / 3
        ob("goutte", ETANG[0] + 4.2 * math.cos(a), -3.3, ETANG[1] + 4.2 * math.sin(a))
    for (x, z, y, _) in ILOTS[:4]:
        ob("goutte", x, y + 0.6, z)
    for k in range(5):
        ob("goutte", 0, 0.7, 9 + 2.3 * k)
        ob("goutte", -9.5 - 2.6 * k, H(-9.5 - 2.6 * k, -9.2) + 0.6, -9.2)
    for (x, y, z) in ((5.2, 8.6, -31), (30, 6.8, 8.5), (-24.2, H(-24.2, -17.8) + 0.6, -17.8), (-23.5, -3.0, 17), (21, H(21, 25) + 0.9, 25), (-6.5, 0.8, -33.5), (28.8, 9.0, -25.6), (-13, H(-13, 10) + 0.9, 10)):
        ob("perle", x, y, z, si="nuit")
    for (x, z) in ((-15, -3), (15, -20), (9, 26), (20, 18), (-9, 27)):      # (aucune avant le jaune : le Jardin est à nous)
        ob("tache", x, H(x, z), z, si="pigment:jaune")
    ob("gomme", 17, 0, -9, si="blanc_bourg")          # (personne n'a vu de gomme avant le retour du Blanc)
    for (x, z) in ((12, 5), (10.1, 6.4), (12, 7.8)):
        ob("caisse", x, H(x, z), z)
    for (x, z) in ((-16, 7), (15, 29), (-9, -17), (26.5, -16), (-35, 3), (-6, 37), (37, 12), (18, -35), (-19, -29), (3, 30), (-39, -5), (39, -3), (-12.5, -32), (-31, 27)):
        ob("arbre", x, H(x, z) - 0.15, z, taille=round(0.85 + 0.35 * ((x * 700 + z * 300) % 100) / 100, 2))
        sans.append((x, z, 0.7))
    g = np.random.default_rng(4)
    n = 0
    while n < 30:                                            # buissons et rochers
        a, r = g.uniform(0, 6.283), g.uniform(13, 43)
        x, z = r * math.cos(a), r * math.sin(a)
        p, t, s = (float(q[0]) for q in masques(np.array([x]), np.array([z])))
        if min(p, t) < 1.6 or s < 2 or any(math.hypot(x - cx, z - cz) < cr + 1.2 for (cx, cz, cr) in sans) or math.hypot(x - 33, z - 26) < 6:
            continue
        ob("decor", x, H(x, z) - 0.06, z, nom="buisson" if n % 3 else "rocher", taille=round(g.uniform(0.8, 1.5), 2))
        n += 1
    CH = dict(ombres=chemins_ombres, tour=[[round(TOUR[0] + 4.5 * math.sin(math.radians(a)), 3), y, round(TOUR[1] + 4.5 * math.cos(math.radians(a)), 3), q] for (a, y, q) in CHEMIN_TOUR] + [[TOUR[0], 15.0, TOUR[1], 1]],
              ilots=[[x, y, z] for (x, z, y, _) in ILOTS], colonnes=[[x, y, z] for (x, z, y) in COLONNES], terrasses=[[16.3 + 2.6 * k, y, 8.5] for k, y in enumerate((1.0, 2.0, 2.6, 3.4, 4.6, 6.0))])
    # les portes : la tour du vent s'ouvre après la Nuit Blanche ; l'atelier, seulement quand Garance est rentrée
    arr = {}
    for k, (x, z, m, txt) in enumerate(((5.2, -31.0, MA, "Fermé à clé. La clé est dans la poche de Garance. Et Garance... on ne sait pas."), (10.3, -31.6, MT, "La porte de la tourelle. Fermée, elle aussi. Garance disait : « Un atelier, c'est comme un brouillon : on ne montre pas. »"))):
        p, a, q = B.seuil(x, 0.0, z, 0, **m)
        O.append(dict(genre="porte", pos=p, angle=a, nu=True, vers="maison_atelier", cle="chapitre6", serrure="cle_garance", qui="plume", texte=txt))
        if k == 0:
            arr["maison_atelier"] = [q[0], q[1] + 0.35, q[2], a]
    s_, c_ = math.sin(math.radians(PORTE_TOUR)), math.cos(math.radians(PORTE_TOUR))
    O.append(dict(genre="porte", pos=[round(TOUR[0] + 3.30 * s_, 3), B.PERRON, round(TOUR[1] + 3.30 * c_, 3)], angle=PORTE_TOUR, nu=True, vers="maison_vent", cle="nuit", texte="La tour du vent. Il y a un mot sur la porte : « Plus tard, Ocre. D'abord les pots ! » Garance écrit ses mots à l'avance."))
    arr["maison_vent"] = [round(TOUR[0] + 5.4 * s_, 3), round(H(TOUR[0] + 5.4 * s_, TOUR[1] + 5.4 * c_) + 0.35, 3), round(TOUR[1] + 5.4 * c_, 3), PORTE_TOUR]
    infos = dict(titre="Le Jardin de l'Atelier", arrivee=[0.0, 0.4, 17.0], angle=180, fond=-25, rayon=160, rayon_eclat=24, arrivees=arr | dict(bourg=[-6.5, 0.6, -23.3, 0], dernier=[22.4, H(22.4, 20.6) + 0.5, 20.6, 227], iles=[CACHE[0] - 0.95, CACHE[2] + 0.4, CACHE[1] - 0.85, 228]), chemins=CH, musique="jardin", maillages=[],
                 eaux=[[-28.5, 11, -9.5, 30, -0.7]], ambiance_eau=True, carte=[-D, -D, D, D], objets=O, eclats=len({o["id"] for o in O if o["genre"] == "eclat"}))
    infos["herbes"] = BG.herbes(N, sans, haut, masques, lambda x, z: np.hypot(x, z) < rebord(np.arctan2(z, x)) - 0.7, 47, 13000)
    infos |= dict(batis=N.batis, taille=N.n)
    open(os.path.join(SORTIE, "jardin.bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
    perles.semer("jardin", infos["objets"])
    json.dump(infos, open(os.path.join(SORTIE, "jardin.json"), "w"), ensure_ascii=False)
    print("jardin : %d bâtis, %dk triangles, %.1f Mo" % (len(N.batis), sum(s["nt"] for b in N.batis for s in b["surfaces"]) // 1000, N.n / 1e6))
    if peindre:
        BG.sol(2560, "jardin", D, masques, lambda x, z: lisse(36, 45, np.hypot(x, z)), 7.8, False)


if __name__ == "__main__":
    jardin("--sol" in sys.argv)
