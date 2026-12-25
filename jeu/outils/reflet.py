#!/usr/bin/env python3
"""
Le Reflet, un tableau caché au fond du lac de la Vallée : un lac plat, et deux mondes, le matin et le soir, de chaque côté de l'eau.
Ce qui porte « cote » n'existe que d'un côté ; le terrain, lui, est commun. L'eau est en y = 0. Le plan : docs/reflet.md

    python3 outils/reflet.py           # le lieu
    python3 outils/reflet.py --sol     # la peinture du sol
"""
import math
import sys

import numpy as np

import bati as B
from bati import Toit, Piece, arche, maille, ry, smax
from bourg import P_, bruit2, dist_rue, lisse, lisser_pts
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

D = 118.0
M, S = dict(cote="matin"), dict(cote="soir")
RIVE, PLONGE, CRAT, MIDI = (0.0, 50.0), (28.0, 9.5), (-33.0, 5.0), (0.0, -58.0)
#        x, z, rayon, hauteur
ILES = [(*RIVE, 14.0, 1.0), (*PLONGE, 8.0, 0.9), (*CRAT, 13.0, 0.8), (*MIDI, 5.4, 0.6), (-38.0, -27.0, 4.6, 0.8), (47.0, -12.0, 5.2, 0.9),
        (-17.0, 33.0, 4.2, 0.6), (22.0, 36.0, 3.4, 0.6), (-62.0, 14.0, 6.5, 1.8), (62.0, 14.0, 7.0, 1.6), (34.0, -56.0, 6.5, 1.5), (-36.0, -62.0, 7.0, 2.0)]
BASSIN = 5.9                                               # le trou d'eau, au milieu du cratère
BRECHE = math.degrees(math.atan2(RIVE[0] - CRAT[0], RIVE[1] - CRAT[1]))      # la brèche regarde la rive
HERBE_M, HERBE_S, ROCHE_M, ROCHE_S = "9bcf5e", "6f8fd8", "e6c39a", "a59cc4"


def _a(x, z, cx, cz):
    return np.hypot(x - cx, z - cz), np.arctan2(x - cx, z - cz)


def bord(x, z):
    """À quelle distance de l'eau (positif : sur la terre)."""
    d = np.full(np.shape(x), -99.0)
    for i, (cx, cz, r, h) in enumerate(ILES):
        q, a = _a(x, z, cx, cz)
        d = np.maximum(d, r * (1 + 0.055 * np.sin(3 * a + i) + 0.035 * np.sin(5 * a + 2 * i)) - q)
    q, a = _a(x, z, *CRAT)
    d = np.minimum(d, q - BASSIN + 0.15 * np.sin(4 * a))
    q, a = _a(x, z, 0, 0)
    return np.maximum(d, q - 93.0 - 2.2 * np.sin(5 * a) - 1.3 * np.sin(11 * a + 1))


def relief(x, z):
    d = bord(x, z)
    h = np.zeros(np.shape(x))
    for i, (cx, cz, r, k) in enumerate(ILES):
        q, a = _a(x, z, cx, cz)
        h = np.maximum(h, k * lisse(r + 2.5, r - 4.0, q) + (0.5 if k > 1.2 else 0.12) * lisse(r * 0.8, 0, q) * np.sin(x / 2.6 + i) * np.cos(z / 2.9))
    q, a = _a(x, z, 0, 0)
    loin = lisse(93, 113, q) * (8.5 + 4.5 * np.sin(a * 7) + 2.6 * np.sin(a * 13 + 1) + 1.2 * np.sin(a * 29))
    y = np.where(d > 0, np.minimum(d * 0.42, h) + 0.0 * x + loin, d * 0.75)
    return np.maximum(y, -3.0)


SENTIERS = [(lisser_pts(p), w) for (p, w) in (([(0, 60), (0.5, 53), (0, 46), (0, 36)], 1.2), ([(0.5, 52), (-4, 51), (-6.4, 49.4)], 0.9), ([(0.5, 52), (4.6, 53.5), (7.5, 54.5)], 0.9))]


def masques(x, z):
    n = 0.30 * bruit2(x, z, 2.6, 1) + 0.18 * bruit2(x, z, 1.0, 2)
    pave = np.hypot(x - MIDI[0], z - MIDI[1]) - 5.0
    terre = np.min([dist_rue(x, z, p) - w for (p, w) in SENTIERS], axis=0)
    return pave + n * 0.4, terre + n, bord(x, z) - 1.5 + n


# ------------------------------------------------------------------------------------------------ ce qu'on y a bâti
def plongeoir(h=12.0):
    """Un mât rayé, des plateaux ronds qui tournent autour, et tout en haut une longue planche vers le nord (-z)."""
    P, S_ = [], []
    mat = tour([(-1.0, 0.55), (0.0, 0.62), (0.3, 0.46), (h - 0.3, 0.36), (h, 0.36)])
    A = solide("bois", "f6ead0", mat, (-0.9, -1.0, -0.9), (0.9, h + 0.1, 0.9), 0.10, 900)
    P.append(A[0]); S_.append(A[1])
    for k in range(6):
        y = 0.9 + 1.8 * k
        P.append(P_("bois", "e2664a", lambda p, y=y: smax(mat(p) - 0.03, np.abs(p[:, 1] - y) - 0.42, 0.03), (-0.8, y - 0.6, -0.8), (0.8, y + 0.6, 0.8), 0.07, 420))
    rond = lambda p, r: smax(np.hypot(p[:, 0], p[:, 2]) - r, np.abs(p[:, 1] + 0.14) - 0.14, 0.05)
    for (a, y) in pas_plongeoir(h):
        c = V(2.95 * math.sin(math.radians(a)), y, 2.95 * math.cos(math.radians(a)))
        K = solide("bois", "c98a52", lambda p, c=c: rond(p - c, 1.15), c - V(1.4, 0.5, 1.4), c + V(1.4, 0.2, 1.4), 0.09, 420)
        bras = lambda p, c=c: boudin((0, c[1] - 1.0, 0), (c[0] * 0.95, c[1] - 0.26, c[2] * 0.95), 0.11)(p)
        P += [K[0], P_("bois", "84512f", bras, np.minimum(c, 0) - 0.3 + V(0, c[1] - 1.2 if c[1] > 0 else 0, 0) * 0 + V(0, 0, 0), np.maximum(c, 0) + 0.3, 0.09, 260)]
        S_.append(K[1])
    haut = lambda p: rond(p - V(0, h, 0), 1.9)
    plan = boite((0, h - 0.10, -4.6), (0.72, 0.09, 4.0), 0.05)
    K = solide("bois", "c98a52", unir(haut, plan), (-2.2, h - 0.6, -8.8), (2.2, h + 0.2, 2.2), 0.09, 1400)
    P.append(K[0]); S_.append(K[1])
    ramp = unir(*[boudin((1.78 * math.sin(a), h, 1.78 * math.cos(a)), (1.78 * math.sin(a), h + 0.85, 1.78 * math.cos(a)), 0.05) for a in np.radians((60, 100, 140, 180 - 360, 220, 260, 300)) if abs(math.cos(a) + 1) > 0.25])
    fil = lambda p: np.maximum(np.maximum(np.abs(np.hypot(np.hypot(p[:, 0], p[:, 2]) - 1.78, p[:, 1] - h - 0.85)) - 0.055, -p[:, 2] - 1.5), -99)
    P.append(P_("bois", "84512f", unir(ramp, fil), (-2.1, h - 0.1, -2.1), (2.1, h + 1.1, 2.1), 0.06, 1100))
    P.append(P_("uni", "e2664a", boite((0, h + 0.005, -8.0), (0.70, 0.02, 0.35), 0.01), (-0.9, h - 0.1, -8.6), (0.9, h + 0.1, -7.4), 0.05, 120))
    P.append(P_("bois", "84512f", boudin((0, h - 2.6, 0), (0, h - 0.24, -5.2), 0.13), (-0.3, h - 3.0, -5.6), (0.3, h, 0.3), 0.08, 260))
    return P, S_


def pas_plongeoir(h=12.0):                                 # (angle, hauteur) : 1,7 m à monter chaque fois
    return [(150 + 64 * k, round(1.65 + (h - 1.65) / 6 * k, 2)) for k in range(6)]


def cratere(breche=False, c=ROCHE_M, mousse=HERBE_M, corniches=False):
    """Un anneau de roche autour d'un bassin. Le soir, il est ouvert du côté de la brèche, et des corniches montent dedans."""
    r0, r1, H = 6.5, 10.6, 8.6
    ab = math.radians(BRECHE)
    crete = lambda a: H + 1.0 * np.sin(3 * a + 1.0) + 0.6 * np.sin(7 * a)
    def f(p):
        q, a = np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 0], p[:, 2])
        y = np.clip(p[:, 1] / H, 0, 1)
        ext = r1 - 2.3 * y + 0.35 * np.sin(5 * a + p[:, 1] * 0.5) + 0.18 * np.sin(11 * a - p[:, 1])
        inte = r0 + 0.20 * np.sin(4 * a + 2) * (1 - 0) - 0.35 * y + 0.10 * np.sin(9 * a + p[:, 1] * 1.2)
        d = smax(np.maximum(q - ext, inte - q) * 0.9, np.maximum(p[:, 1] - crete(a), -1.0 - p[:, 1]), 0.35)
        if breche:
            u = p[:, 0] * math.sin(ab) + p[:, 2] * math.cos(ab)
            w = p[:, 0] * math.cos(ab) - p[:, 2] * math.sin(ab)
            br = np.maximum(np.abs(w + 0.25 * np.sin(p[:, 1] * 1.3)) - 1.9 - 0.16 * np.clip(p[:, 1], 0, 9), -u)
            d = smax(d, -br, 0.35)
        return d
    A = solide("roche", c, f, (-11.6, -1.2, -11.6), (11.6, 11.0, 11.6), 0.21, 6500, 0.34)
    m = lambda p: smax(f(p) - 0.07, crete(np.arctan2(p[:, 0], p[:, 2])) - 0.42 - 0.12 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 23) - p[:, 1], 0.10)
    P, S_ = [A[0], P_("uni", mousse, m, (-10.5, 5.5, -10.5), (10.5, 11.0, 10.5), 0.19, 3200)], [A[1]]
    if corniches:
        for (a, y, r) in CORNICHES:
            ca = V((r0 - 0.55) * math.sin(math.radians(a)), y, (r0 - 0.55) * math.cos(math.radians(a)))
            g = lambda p, ca=ca, r=r: smax(np.hypot(p[:, 0] - ca[0], p[:, 2] - ca[2]) - r * (1 + 0.55 * np.clip(p[:, 1] - ca[1], -0.9, 0)), np.abs(p[:, 1] - ca[1] + 0.45) - 0.45, 0.10)
            K = solide("roche", c, g, ca - V(r + 0.3, 1.2, r + 0.3), ca + V(r + 0.3, 0.2, r + 0.3), 0.11, 700)
            P += [K[0], P_("uni", mousse, lambda p, g=g, ca=ca: smax(g(p) - 0.05, ca[1] - 0.16 - p[:, 1], 0.06), ca - V(r + 0.3, 0.4, r + 0.3), ca + V(r + 0.3, 0.25, r + 0.3), 0.09, 360)]
            S_.append(K[1])
    return P, S_


#            angle, hauteur, rayon : dans le cratère du soir (la brèche est à BRECHE)
CORNICHES = [(round(BRECHE + a, 1), y, r) for (a, y, r) in ((75, 1.7, 1.35), (125, 3.3, 1.3), (175, 4.9, 1.3), (228, 6.4, 1.5))]
H_MIDI = 20.6


def tour_midi(c="f3e0b8", toit="e8925a", liseres="fbf1dc"):
    """La tour de midi : une tour ronde, un balcon tout autour, quatre arches et une cloche. La même des deux côtés, à la couleur près."""
    h = H_MIDI
    fut = tour([(-1.0, 3.9), (0.2, 3.7), (1.0, 3.2), (h - 1.8, 2.75), (h - 0.9, 3.5), (h - 0.35, 4.5), (h - 0.05, 4.6), (h, 4.5)])
    haut = tour([(h - 0.2, 2.65), (h + 5.2, 2.75)])
    vide = unir(*[lambda p, a=a: arche(2.6, 4.0, -5, 5)((p - V(0, h, 0)) @ ry(a)) for a in (0, 90)])
    creux = tour([(h, 2.05), (h + 4.9, 2.1)])
    corps = lambda p: np.minimum(fut(p), np.maximum(np.maximum(haut(p), -vide(p)), -creux(p)))
    T = Toit("cone", 2.75, 2.75, h + 4.9, 5.4, 0.7, 1.35)
    ft = T.champ()
    P = [P_("pierre", c, corps, (-5, -1.2, -5), (5, h + 5.3, 5), 0.15, 6800)]
    v, n, t = maille(ft, (-4.0, h + 4.2, -4.0), (4.0, h + 11.5, 4.0), 0.13, 2000)
    P.append(Piece("tuile", toit, v, n, t, T.uv(v)))
    y1 = float(T.dessus(np.zeros((1, 3)))[0])
    P.append(P_("uni", "e6b23c", unir(boudin((0, y1 - 0.3, 0), (0, y1 + 1.2, 0), 0.07), boule((0, y1 + 0.4, 0), 0.22), boule((0, y1 + 1.2, 0), 0.12)), (-0.4, y1 - 0.5, -0.4), (0.4, y1 + 1.5, 0.4), 0.05, 300))
    for (y, r) in ((1.2, 3.22), (h * 0.5, 3.02), (h - 2.1, 2.84)):
        P.append(P_("uni", liseres, anneau((0, y, 0), r, 0.15), (-3.7, y - 0.3, -3.7), (3.7, y + 0.3, 3.7), 0.09, 700))
    P += [q.place(V(0, 0.0, 3.28)) for q in B.porte(bois="4f6f8f", cadre=liseres)]
    pot = unir(*[boudin((4.25 * math.sin(a), h - 0.05, 4.25 * math.cos(a)), (4.25 * math.sin(a), h + 0.62, 4.25 * math.cos(a)), 0.055) for a in np.arange(24) * math.pi / 12])
    P.append(P_("uni", liseres, unir(pot, anneau((0, h + 0.64, 0), 4.25, 0.075)), (-4.5, h - 0.2, -4.5), (4.5, h + 0.9, 4.5), 0.07, 2600))
    S_ = [maille(corps, (-5, -1.2, -5), (5, h + 5.3, 5), 0.24, 3600), maille(ft, (-4.0, h + 4.2, -4.0), (4.0, h + 11.5, 4.0), 0.3, 500)]
    return P, S_


def marche(r=1.6, c=ROCHE_M, mousse=HERBE_M, graine=0, h=1.3):
    """Une petite île qui flotte : plate dessus (y = 0), ronde dessous."""
    g = np.random.default_rng(graine)
    a, b = g.uniform(0, 6, 2)
    on = lambda p: 1 - 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + a) - 0.03 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + b)
    ec = lambda p: p * np.stack([on(p), np.ones(len(p)), on(p)], 1)
    f = lambda p: smax(tour([(-h, 0.12), (-h * 0.8, r * 0.42), (-h * 0.45, r * 0.78), (-0.2, r * 0.97), (0, r * 0.95)])(ec(p)), p[:, 1], 0.05)
    m = lambda p: smax(f(p) - 0.05, -0.20 - 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + a) - p[:, 1], 0.05)
    e = r * 1.2
    A = solide("roche", c, f, (-e, -h - 0.2, -e), (e, 0.2, e), max(0.09, r * 0.055), 700, max(0.13, r * 0.09))
    return [A[0], P_("uni", mousse, m, (-e, -0.5, -e), (e, 0.25, e), max(0.07, r * 0.045), 600)], [A[1]]


def arbre(h=4.2, couronne=2.3, feuille="f3a9c4", ecorce="8a5f4a", graine=0, lampes=False):
    """Un arbre du lac : en fleurs le matin ; le soir, le même, bleu, avec des lampions."""
    g = np.random.default_rng(graine)
    dx, dz = g.uniform(-0.5, 0.5, 2)
    t = chemin([(0, -0.6, 0), (dx * 0.4, h * 0.5, dz * 0.4), (dx, h, dz)], [0.34, 0.22, 0.14])
    br = [chemin([(dx * 0.4, h * 0.55, dz * 0.4), (couronne * 0.55 * math.sin(a), h * 0.95, couronne * 0.55 * math.cos(a))], [0.13, 0.06]) for a in (0.6, 2.7, 4.8)]
    P = [P_("bois", ecorce, unir(t, *br), (-2, -0.6, -2), (2, h + 0.3, 2), 0.09, 700)]
    for i in range(6):
        a = i * 1.257 + g.uniform(-0.2, 0.2)
        c = V(dx, h + couronne * 0.42, dz) if i == 5 else V(dx + couronne * 0.62 * math.sin(a), h + g.uniform(-0.2, 0.5), dz + couronne * 0.62 * math.cos(a))
        q = couronne * g.uniform(0.46, 0.58)
        f = fondre(0.25, *[boule(c + g.normal(0, q * 0.42, 3) * V(1, 0.6, 1), q * g.uniform(0.5, 0.72)) for _ in range(6)])
        k = "%02x%02x%02x" % tuple(int(np.clip(int(feuille[j:j + 2], 16) * g.uniform(0.90, 1.10), 0, 255)) for j in (0, 2, 4))
        P.append(P_("uni", k, f, c - q * 2.2, c + q * 2.2, max(0.13, q * 0.12), 520))
    if lampes:
        L = [V(dx + couronne * 0.75 * math.sin(a), h - 1.0 - 0.25 * (i % 2), dz + couronne * 0.75 * math.cos(a)) for i, a in enumerate((0.2, 1.9, 3.3, 5.0))]
        P.append(P_("verre", "ffd27a", unir(*[oeuf(l, (0.17, 0.21, 0.17)) for l in L]), (-3.5, h - 2, -3.5), (3.5, h, 3.5), 0.07, 420))
        P.append(P_("uni", "4a3b5b", unir(*[boudin(l + V(0, 0.2, 0), l + V(0, 1.0, 0), 0.018) for l in L], *[oeuf(l + V(0, 0.2, 0), (0.09, 0.04, 0.09)) for l in L]), (-3.5, h - 2, -3.5), (3.5, h + 0.6, 3.5), 0.05, 420))
    return P, [maille(t, (-1.5, -0.6, -1.5), (1.5, h + 0.2, 1.5), 0.16, 200)]


def roseaux(graine=0, c="7fae5a", tete="8a5a3a"):
    g = np.random.default_rng(graine)
    T, H_ = [], []
    for _ in range(9):
        x, z, h, d = g.uniform(-0.8, 0.8), g.uniform(-0.6, 0.6), g.uniform(1.0, 1.9), g.uniform(-0.3, 0.3)
        T.append(chemin([(x, -0.2, z), (x + d * 0.3, h * 0.6, z), (x + d, h, z)], [0.035, 0.03, 0.02]))
        if g.random() < 0.5:
            H_.append(oeuf((x + d, h + 0.05, z), (0.055, 0.17, 0.055)))
    return [P_("uni", c, unir(*T), (-1.4, -0.3, -0.9), (1.4, 2.1, 0.9), 0.05, 900), P_("uni", tete, unir(*H_), (-1.4, 0.8, -0.9), (1.4, 2.3, 0.9), 0.05, 300)], []


# ------------------------------------------------------------------------------------------------ le lieu
def escalier():
    """Les sept marches des deux mondes : le soir, le matin, le soir... Chacune à 1,6 m de plus."""
    pts = np.array(lisser_pts([(-37.0, -32.5), (-34.5, -40.0), (-28.0, -46.5), (-20.0, -49.0), (-12.5, -46.5)], 20))
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    L = [(float(np.interp(k / 6 * s[-1], s, pts[:, 0])), round(1.6 + 1.6 * k, 2), float(np.interp(k / 6 * s[-1], s, pts[:, 1])), "soir" if k % 2 == 0 else "matin") for k in range(7)]
    (x, y, z, c), q = L[6], L[5]                          # (la dernière est plus large : un peu plus loin)
    d = math.hypot(x - q[0], z - q[2])
    return L[:6] + [(x + (x - q[0]) / d * 1.1, y, z + (z - q[2]) / d * 1.1, c)]


PAS_ROND = 6.2                                            # d'un rond au suivant : un ricochet exactement


def anneaux():
    """Les huit ronds, de l'île de l'est vers la tour."""
    pts = np.array(lisser_pts([(46.6, -20.6), (45.0, -29.0), (38.0, -38.0), (28.0, -45.0), (12.0, -51.0)], 20))
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    return [(float(np.interp(k * PAS_ROND, s, pts[:, 0])), 3.0, float(np.interp(k * PAS_ROND, s, pts[:, 1])), "matin" if k % 2 == 0 else "soir") for k in range(8)]


def tour_pas():
    """Les pas de la tour : six le matin, jusqu'à la moitié ; six le soir, de la moitié au balcon."""
    L = []
    for k in range(6):
        L.append((150 + 52 * k, round(1.7 + 1.6 * k, 2), "matin"))
    for k in range(6):
        L.append((150 + 52 * 5 + 24 + 52 * k, round(11.0 + 1.62 * k, 2), "soir"))
    return [(MIDI[0] + 5.5 * math.sin(math.radians(a)), y, MIDI[1] + 5.5 * math.cos(math.radians(a)), c) for (a, y, c) in L]


def reflet(sol):
    W = Pays("reflet", D, relief, masques)
    if sol:
        return W.peindre(3072, lambda x, z: 0 * x)
    ob = W.ob
    pl = lambda mod, f, x, z, an=0, y=None, plus=None, /, **k: W.plan.append((mod, f, k, x, z, an, y, plus or {}))
    deux = lambda mod, f, x, z, a, y, km, ks: (pl(mod, f, x, z, a, y, M, **km), pl(mod, f, x, z, a, y, S, **ks))
    # la rive : la maison des jumelles, le ponton
    xm, zm = -7.4, 48.2
    W.socle(xm, zm, 4.2, 1.0)
    mais = dict(a=2.3, b=2.1, h=2.7, ht=2.6, graine=4, lucarne=False)
    deux("bati", "maison", xm, zm, 62, 1.0, dict(mur="fbe6b0", tuile="ef8f6a", volet="6fae9a", fleur="f4a3c0", **mais), dict(mur="9c98dc", tuile="4c4a9c", volet="e8a64a", fleur="ffd27a", **mais))
    W.sans.append((xm, zm, 4.6))
    pl("bourg", "ponton", 0, 37.2, 180, 0.42)
    W.sans.append((0, 37, 2.5))
    for (x, z, a) in ((-3.6, 41.6, 205), (4.4, 47.8, 280)):
        pl("bourg", "banc", x, z, a)
        W.sans.append((x, z, 1.4))
    # les arbres : roses le matin, bleus et pleins de lampions le soir
    for i, (x, z, h, r) in enumerate(((6.6, 43.4, 4.4, 2.4), (-9.0, 56.0, 4.8, 2.6), (9.0, 58.5, 4.0, 2.2), (-17.4, 34.0, 4.6, 2.5), (22.5, 36.4, 3.8, 2.1), (33.5, 13.5, 4.6, 2.4), (-63.0, 15.0, 5.2, 2.8), (63.5, 16.0, 5.0, 2.7),
                                         (59.5, 10.5, 3.8, 2.0), (35.5, -58.0, 4.8, 2.6), (-37.5, -64.0, 5.2, 2.8), (-33.5, -59.5, 3.8, 2.1), (49.0, -10.5, 3.8, 2.1))):
        y = W.H(x, z) - 0.05
        deux("reflet", "arbre", x, z, 40 * i, y, dict(h=h, couronne=r, graine=i % 4), dict(h=h, couronne=r, graine=i % 4, feuille="6f78cf", ecorce="5a4a72", lampes=True))
        W.sans.append((x, z, 1.0))
    for i, (x, z) in enumerate(((12.4, 45.2), (-12.4, 55.4), (4.2, 36.6), (-14.4, 36.0), (24.6, 34.2), (18.6, 13.8), (36.8, 5.4), (-21.6, 12.8), (-45.6, 1.4), (-41.8, -25.0), (51.6, -10.0), (-57.0, 18.6), (57.4, 19.2))):
        deux("reflet", "roseaux", x, z, 70 * i, W.H(x, z), dict(graine=i % 3), dict(graine=i % 3, c="5a6cb8", tete="c9a0e8"))
    # le plongeoir du matin, l'île haute du soir
    pl("reflet", "plongeoir", *PLONGE, 0, 0.9, M)
    W.sans.append((*PLONGE, 4.6))
    ih = (PLONGE[0], 10.6, PLONGE[1] - 23.0)
    pl("pays", "ilot", ih[0], ih[2], 20, ih[1], S, r=4.6, graine=3, h=2.6, herbe=HERBE_S, roche=ROCHE_S)
    pl("reflet", "arbre", ih[0] - 1.6, ih[2] - 1.8, 0, ih[1] - 0.05, S, h=3.6, couronne=2.0, graine=2, feuille="8a86e0", ecorce="5a4a72", lampes=True)
    # le premier rocher, au bout du ponton : le soir seulement
    pl("reflet", "marche", 0.0, 21.5, 0, 1.25, S, r=1.7, graine=1, h=1.9, c=ROCHE_S, mousse=HERBE_S)
    # le cratère
    deux("reflet", "cratere", *CRAT, 0, 0.0, dict(), dict(breche=True, c=ROCHE_S, mousse=HERBE_S, corniches=True))
    W.sans.append((*CRAT, 11.5))
    # l'escalier des deux mondes
    E = escalier()
    for k, (x, y, z, c) in enumerate(E):
        pl("reflet", "marche", x, z, 50 * k, y, dict(cote=c), r=1.65 if k < 6 else 2.3, graine=k % 3, **(dict(c=ROCHE_S, mousse=HERBE_S) if c == "soir" else {}))
    # la tour de midi, ses pas
    W.socle(*MIDI, 4.0, 0.6, 1.2)
    deux("reflet", "tour_midi", *MIDI, 0, 0.6, dict(), dict(c="a9a2de", toit="4f4da6", liseres="cfc6f4"))
    T = tour_pas()
    for k, (x, y, z, c) in enumerate(T):
        pl("reflet", "marche", x, z, 50 * k, y + 0.0, dict(cote=c), r=1.2, graine=k % 3, h=0.9, **(dict(c=ROCHE_S, mousse=HERBE_S) if c == "soir" else {}))
    # des pierres au bord
    for i, (x, z, r) in enumerate(((13.4, 40.4, 0.9), (-60.0, 9.8, 1.1), (56.0, 12.0, 1.0), (30.0, -51.0, 1.0), (-31.0, -57.0, 1.1), (43.0, -8.6, 0.8), (-20.5, 30.8, 0.8))):
        pl("pays", "rocher_plat", x, z, 30 * i, 0.55 + 0.25 * r, r=r, h=1.4, graine=i % 3)
    W.batir()
    W.terrain(pas=0.9, mur=88, vide=-0.7)

    ob("sortie", 6.8, 55.2, vers="vallee", angle=200)
    for c in (M, S):                                       # les deux maisons disent la même chose
        p, a, _ = B.seuil(xm, 1.0, zm, 62, **mais)
        ob("porte", p[0], p[2], y=p[1], angle=a, nu=True, texte="Une voix : « Elle est sortie. » On demande qui. « Ben, l'autre. »", **c)
        ob("porte", MIDI[0], MIDI[1] + 3.28, y=0.6, angle=0, nu=True, texte="Il n'y a pas de poignée. Un petit mot, dans la serrure : « Elle est de l'autre côté. »", **c)
    ob("eclat", 0.0, 21.5, y=1.25 + 1.4, id=0, nom="Le premier plongeon", **S)
    ob("eclat", ih[0] + 1.0, ih[2] + 0.6, y=ih[1] + 1.3, id=1, nom="L'île haute", **S)
    ob("eclat", E[6][0], E[6][2], y=E[6][1] + 1.3, id=2, nom="L'escalier des deux mondes", **S)
    R = anneaux()
    ob("ronds_eau", 0, 0, y=0, pts=[[round(q, 2) for q in p[:3]] for p in R], cotes=[p[3] for p in R], pres=[47.0, -12.0])
    ob("eclat", R[7][0] + 1.3 * (R[7][0] - R[6][0]), R[7][2] + 1.3 * (R[7][2] - R[6][2]), y=1.5, id=3, nom="Les ronds dans l'eau", condition="ronds_eau")
    ob("eclat", *CRAT, y=9.6, id=4, nom="La chambre du milieu", **M)
    for c in (M, S):
        ob("cloche_midi", *MIDI, y=0.6 + H_MIDI, **c)
    ob("eclat", MIDI[0], MIDI[1] + 3.6, y=0.6 + H_MIDI + 1.2, id=5, nom="Les deux cloches", condition="midi")
    ob("jumelle", -3.4, 45.4, qui="aube", angle=20)
    ob("jumelle", -3.4, 45.4, qui="brune", angle=20)
    # --- les perles : six le matin, six le soir ; on les voit dans l'eau avant de les trouver
    CO = [(CRAT[0] + 5.7 * math.sin(math.radians(a)), y, CRAT[1] + 5.7 * math.cos(math.radians(a))) for (a, y, r) in CORNICHES]
    for (x, y, z, c) in ((PLONGE[0], 0.9 + 12.0 + 1.0, PLONGE[1] - 4.2, M), (ih[0] + 2.6, ih[1] + 0.9, ih[2] - 2.2, S), (E[3][0], E[3][1] + 0.95, E[3][2], M), (E[4][0], E[4][1] + 0.95, E[4][2], S),
                         (T[4][0], T[4][1] + 0.95, T[4][2], M), (T[9][0], T[9][1] + 0.95, T[9][2], S), (CO[1][0], CO[1][1] + 0.9, CO[1][2], S), (12.0, 5.6, 27.0, S), (-64.6, W.H(-64.6, 15.4) + 0.9, 15.4, M),
                         (64.4, W.H(64.4, 15.2) + 0.9, 15.2, S), (-37.0, W.H(-37.0, -64.6) + 0.9, -64.6, S), (35.0, W.H(35.0, -58.4) + 0.9, -58.4, M)):
        ob("perle", x, z, y=y, **c)
    ob("eclat", -2.6, 43.0, 1.3, id=6, nom="Les perles", condition="perles")
    # --- des gouttes, des deux côtés
    W.file([(0, 53), (0.4, 47), (0, 42)], 5)
    W.file([(-4, 27), (0, 24.5), (4, 27)], 4, y=0.7)
    for (c, x, z) in ((M, -62.0, 12.5), (S, 62.0, 12.5), (S, 34.0, -55.0), (M, -36.0, -61.0)):
        W.rond(x, z, 2.6, 6, **c)
    for q in E[1:6]:
        ob("goutte", q[0], q[2] + 0.9, y=q[1] + 0.7, cote=q[3])
    for q in T[1::2]:
        ob("goutte", q[0], q[2], y=q[1] + 0.7, cote=q[3])
    for (a, y) in pas_plongeoir()[1::2]:
        ob("goutte", PLONGE[0] + 2.95 * math.sin(math.radians(a)), PLONGE[1] + 2.95 * math.cos(math.radians(a)), y=0.9 + y + 0.7, **M)
    for q in (CO[0], CO[2]):
        ob("goutte", q[0], q[2], y=q[1] + 0.7, **S)
    W.rond(MIDI[0], MIDI[1], 3.5, 6, y=0.6 + H_MIDI + 0.7, **S)
    W.rond(18.0, -8.0, 3.0, 6, y=0.7, **M)
    W.rond(-8.0, -20.0, 3.0, 6, y=0.7, **S)
    # --- des taches : les îles du fond n'ont pas été nettoyées
    for (x, z, c, e) in ((-60.0, 16.5, M, "violet"), (60.0, 16.5, M, "orange"), (60.5, 12.0, S, "bleu"), (32.5, -54.0, S, "violet"), (-34.0, -60.5, S, "jaune"), (-38.5, -60.0, M, "orange")):
        ob("tache", x, z, 0.2, encre=e, **c)
    # --- ce que chaque éclat remet en marche (scripts/reveils.gd)
    ob("nenuphars", -9.0, 25.0, y=0.12, cle="eclat:reflet:0", bond=17.6, pts=[[-9.0, 0.12, 25.0, 1.7], [9.5, 0.12, 24.0, 1.7]], vue=[2.0, 5.0, 36.0, -5.0, 0.0, 24.0], dit="Des nénuphars bien tendus : ils renvoient haut. De quoi replonger de plus haut !")
    ob("longuevue", ih[0] - 2.6, ih[2] + 2.4, y=ih[1], angle=200, cle="eclat:reflet:1", vue=[ih[0] + 5.0, ih[1] + 4.0, ih[2] + 8.0, ih[0] - 2.6, ih[1] + 1.0, ih[2] + 2.4], dit="Une longue-vue ! D'ici, on voit toutes les marches du soir", **S)
    ob("nenuphars", E[6][0] + 4.4, E[6][2] + 2.0, y=0.12, cle="eclat:reflet:2", bond=30.0, pts=[[round(E[6][0] + 4.4, 2), 0.12, round(E[6][2] + 2.0, 2), 1.9]], vue=[E[6][0] + 15.0, 7.0, E[6][2] + 14.0, E[6][0] + 3.0, 3.0, E[6][2]], dit="Un grand nénuphar : d'un seul bond, tout en haut de l'escalier")
    ob("craies", 0, 0, y=0.0, cle="eclat:reflet:3", vue=[9.0, 6.0, -42.0, 2.0, 0.6, -52.0], dit="Des flèches à la craie : elles montrent ce qui est encore caché ici")
    ob("nenuphars", CRAT[0] + 13.4, CRAT[1] - 2.0, y=0.12, cle="eclat:reflet:4", bond=28.6, pts=[[CRAT[0] + 13.4, 0.12, CRAT[1] - 2.0, 1.9]], vue=[CRAT[0] + 26.0, 8.0, CRAT[1] + 9.0, CRAT[0] + 10.0, 4.0, CRAT[1]], dit="Un grand nénuphar : on entre dans le cratère par le haut, le matin comme le soir")
    for i, (x, z) in enumerate(((-5.4, 43.5), (3.8, 50.0), (-2.0, 39.5), (0.0, 30.0))):
        ob("papillons", x, z, 0.4, cle="midi")
    ob("girouette", 5.6, 41.0, cle="eclat:reflet:6", vue=[-1.0, 4.4, 48.0, 5.6, 2.0, 41.0], dit="La girouette montre l'éclat le plus proche")
    W.chemins |= dict(escalier=[[round(q, 3) for q in p[:3]] for p in E], ronds=[[round(q, 3) for q in p[:3]] for p in R], tour=[[round(q, 3) for q in p[:3]] for p in T],
                      plongeoir=[[round(PLONGE[0] + 2.95 * math.sin(math.radians(a)), 3), round(0.9 + y, 3), round(PLONGE[1] + 2.95 * math.cos(math.radians(a)), 3)] for (a, y) in pas_plongeoir()],
                      corniches=[[round(CRAT[0] + 5.7 * math.sin(math.radians(a)), 3), y, round(CRAT[1] + 5.7 * math.cos(math.radians(a)), 3)] for (a, y, r) in CORNICHES],
                      ile=[list(ih)], breche=[[round(CRAT[0] + q * math.sin(math.radians(BRECHE)), 2), 0.8, round(CRAT[1] + q * math.cos(math.radians(BRECHE)), 2)] for q in (15.0, 9.0, 3.0)])
    W.ecrire(dict(titre="Le Reflet", arrivee=[0.0, W.H(0, 57) + 0.3, 57.0], angle=180, rayon=230, rayon_eclat=28, musique="reflet", ambiance="reflet", reflet=0.0, sans_vent=1, fond=-30, sommet=[0, 8, 0], retour="vallee"),
             (lambda x, z: (np.hypot(x, z) < 90) & (bord(x, z) > 0.7), 86, 26000))


if __name__ == "__main__":
    reflet("--sol" in sys.argv)
