#!/usr/bin/env python3
"""
Le petit port du bourg : une jetée de pierre qui part de la plage de l'ouest, et le petit phare au bout. Le repère : y = 0 au-dessus de la pierre,
le phare au centre, la mer vers +z, la ville vers -z. Un escalier fait le tour, du pied à la lampe. Ce qui s'allume : scripts/port.gd.
"""
import math

import numpy as np

import bati as B
from bati import Piece, maille, smax
from sculpture import V, boudin, boule, oeuf, rot, tour, unir

R_ROND = 4.8                                                 # le rond-point au bout de la jetée
DEBUT, LARG = -12.4, 1.45                                    # le bout du côté de la plage, la demi-largeur
HAUT = 4.0                                                   # le sol de la lampe
A0, TOURNE = 214.0, 196.0                                    # l'escalier : d'où il part (0 : la mer), et de combien il tourne
R_MARCHE = 3.0


def jetee():
    def corps(p, lis=False):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))
        ev = 0.05 * np.clip(-p[:, 1], 0, 8)                  # le pied est un peu plus large
        dessus = -0.52 * np.clip((-10.4 - p[:, 2]) / 2.0, 0, 1)      # il descend dans le sable
        long = np.maximum(np.maximum(np.abs(p[:, 0]) - LARG - ev, DEBUT - p[:, 2]), p[:, 2] + 2.0)
        f = smax(np.minimum(long, r - R_ROND - ev), p[:, 1] - dessus, 0.05)
        par = np.maximum(np.maximum(np.abs(r - R_ROND + 0.24) - 0.24, p[:, 1] - 0.50), np.maximum(-0.4 - p[:, 1], (np.abs(a) - 122) * 0.07))
        return np.minimum(f, par)
    lo, hi = (-R_ROND - 0.7, -7.4, DEBUT - 0.2), (R_ROND + 0.7, 0.75, R_ROND + 0.7)
    P = [Piece("pierre", "ecdcbd", *maille(corps, lo, hi, 0.15, 3600))]
    # un cordon plus clair, au bord ; il s'arrête au parapet
    def cordon(p):
        r, a = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))
        l = np.maximum(np.abs(np.abs(p[:, 0]) - LARG) - 0.10, np.maximum(-10.3 - p[:, 2], np.maximum(p[:, 2] + 3.0, R_ROND - 0.2 - r)))
        o = np.maximum(np.abs(r - R_ROND) - 0.10, (122 - np.abs(a)) * 0.07)
        o = np.maximum(o, LARG - np.abs(p[:, 0]) - 0.1)
        return np.maximum(np.minimum(l, o), np.abs(p[:, 1] + 0.03) - 0.09)
    P.append(Piece("uni", "d8c39c", *maille(cordon, (-R_ROND - 0.3, -0.3, -10.6), (R_ROND + 0.3, 0.2, 0.0), 0.06, 900)))
    # les bittes d'amarrage, et un cordage lové
    bitte = lambda x, z: tour([(-0.1, 0.17), (0.02, 0.15), (0.30, 0.11), (0.38, 0.19), (0.47, 0.18), (0.52, 0.08)], c=(x, 0, z))
    B4 = [(s * 1.05, z) for z in (-8.6, -5.6) for s in (-1, 1)]
    P.append(Piece("uni", "4a4f63", *maille(unir(*[bitte(*q) for q in B4]), (-1.4, -0.1, -8.9), (1.4, 0.6, -5.3), 0.045, 900)))
    tore = lambda c, r, e: (lambda p: np.hypot(np.hypot(p[:, 0] - c[0], p[:, 2] - c[2]) - r, p[:, 1] - c[1]) - e)
    P.append(Piece("uni", "d9c08a", *maille(unir(*[tore((3.2, 0.07 + 0.10 * k, -2.5), 0.40 - 0.03 * k, 0.055) for k in range(3)]), (2.6, 0.0, -3.1), (3.8, 0.4, -1.9), 0.04, 900)))
    # une échelle, pour remonter de l'eau
    ech = unir(*[boudin((-R_ROND - 0.16, -2.2, z), (-R_ROND - 0.12, 0.62, z), 0.055) for z in (-1.75, -1.15)], *[boudin((-R_ROND - 0.15, y, -1.75), (-R_ROND - 0.15, y, -1.15), 0.04) for y in np.arange(-2.0, 0.4, 0.36)])
    P.append(Piece("bois", "84512f", *maille(ech, (-R_ROND - 0.4, -2.4, -2.0), (-R_ROND + 0.1, 0.8, -0.9), 0.05, 700)))
    S = [maille(lambda p: corps(p, True), lo, hi, 0.24, 1300), maille(unir(*[boudin((x, 0, z), (x, 0.42, z), 0.17) for (x, z) in B4]), (-1.4, -0.1, -8.9), (1.4, 0.7, -5.3), 0.12, 200)]
    return P, S


def _marches(p, lis):
    """L'escalier qui tourne : une vis de pierre, posée contre le mur."""
    r = np.hypot(p[:, 0], p[:, 2])
    a = (np.degrees(np.arctan2(p[:, 0], p[:, 2])) - A0 + 20) % 360 - 20
    k = np.clip(a / TOURNE, 0, 1)
    n = 14
    h = HAUT * (k if lis else np.clip(np.floor(k * n + 1.0), 0, n) / n)
    bas = np.maximum(HAUT * k - 0.34 - 1.15 * np.clip((R_MARCHE - r) / 1.5, 0, 1) ** 1.25, -0.3)      # (dessous, elle s'appuie au mur, comme une console)
    ang = np.maximum(-a, a - TOURNE - 24.0) * math.pi / 180 * np.maximum(r, 0.5)
    return np.maximum(np.maximum(np.maximum(r - R_MARCHE, 1.2 - r), ang), np.maximum((p[:, 1] - h) * 0.85, (bas - p[:, 1]) * 0.85))


def phare():
    fut = tour([(-0.4, 1.98), (0.0, 1.95), (0.45, 1.70), (3.45, 1.50), (3.66, 1.58), (3.84, 1.98), (HAUT, 2.00)])
    niche = lambda p: B.arche(1.70, 2.36, 1.33, 3.0)(p * V(1, 1, -1))

    def rebord(p):                                           # le muret de la lampe, ouvert là où l'escalier arrive
        r, a = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2])) % 360
        m = (A0 + TOURNE + 4) % 360
        ouvre = (26 - np.abs((a - m + 180) % 360 - 180)) * math.pi / 180 * 1.88
        return np.maximum(np.maximum(np.maximum(np.abs(r - 1.88) - 0.12, p[:, 1] - HAUT - 0.42), HAUT - 0.2 - p[:, 1]), ouvre)
    pied = tour([(HAUT - 0.1, 0.52), (HAUT + 0.10, 0.46), (HAUT + 0.70, 0.34), (HAUT + 0.84, 0.50), (HAUT + 0.90, 0.50)])
    corps = lambda p: np.minimum(np.minimum(smax(fut(p), -niche(p), 0.04), rebord(p)), pied(p))
    P = [Piece("crepi", "f8f1e2", *maille(corps, (-2.3, -0.5, -2.3), (2.3, HAUT + 1.0, 2.3), 0.085, 2400))]
    # la bande rouge, un doigt au-dessus du crépi
    bande = tour([(1.55, 1.50), (1.56, 1.655), (2.75, 1.575), (2.76, 1.45)])
    P.append(Piece("uni", "d2503f", *maille(lambda p: np.maximum(bande(p), -niche(p) + 0.02), (-1.8, 1.5, -1.8), (1.8, 2.8, 1.8), 0.075, 900)))
    P.append(Piece("pierre", "d9cbb2", *maille(lambda p: _marches(p, False), (-R_MARCHE - 0.1, -0.4, -R_MARCHE - 0.1), (R_MARCHE + 0.1, HAUT + 0.1, R_MARCHE + 0.1), 0.075, 3200)))
    # quatre montants, un anneau, le chapeau rouge
    M = [math.radians(a) for a in (8, 98, 188, 278)]
    tore = lambda y, r, e: (lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - r, p[:, 1] - y) - e)
    mont = unir(*[boudin((1.86 * math.sin(a), HAUT + 0.3, 1.86 * math.cos(a)), (1.82 * math.sin(a), HAUT + 2.42, 1.82 * math.cos(a)), 0.065) for a in M], tore(HAUT + 2.40, 1.82, 0.10), tore(HAUT + 0.44, 1.88, 0.055))
    gris = lambda p: np.maximum(mont(p), np.where((p[:, 1] < HAUT + 0.6) & (p[:, 1] > HAUT + 0.36), rebord(p - V(0, 0.12, 0)) - 0.02, -1.0))
    P.append(Piece("uni", "4a5568", *maille(gris, (-2.1, HAUT + 0.2, -2.1), (2.1, HAUT + 2.6, 2.1), 0.06, 1500)))

    def toit(p):
        r = np.hypot(p[:, 0], p[:, 2])
        t = np.clip((p[:, 1] - HAUT - 2.42) / 1.30, 0, 1.2)
        return smax((r - 2.26 * np.clip(1 - t, 0, None) ** 0.62) * 0.75, HAUT + 2.42 - p[:, 1], 0.07)
    P.append(Piece("uni", "d2503f", *maille(toit, (-2.4, HAUT + 2.3, -2.4), (2.4, HAUT + 3.9, 2.4), 0.09, 1100)))
    # la girouette : un petit poisson
    y = HAUT + 3.70
    pois = unir(boudin((0, y - 0.1, 0), (0, y + 0.72, 0), 0.035), boule((0, y + 0.10, 0), 0.13), oeuf((0.04, y + 0.92, 0), (0.36, 0.17, 0.06)), oeuf((-0.36, y + 1.00, 0), (0.15, 0.08, 0.045), rot(0, 0, 38)), oeuf((-0.36, y + 0.84, 0), (0.15, 0.08, 0.045), rot(0, 0, -38)))
    P.append(Piece("uni", "e6b23c", *maille(pois, (-0.6, y - 0.2, -0.3), (0.6, y + 1.3, 0.3), 0.04, 700)))
    # la niche de l'ardoise, du côté de la ville, avec son cadre, et un hublot au-dessus
    cadre = lambda p: smax(B.arche(1.98, 2.50, 1.40, 1.72)(p * V(1, 1, -1)), -B.arche(1.66, 2.33, 1.0, 3.0)(p * V(1, 1, -1)), 0.03)
    P.append(Piece("uni", "f6ead0", *maille(cadre, (-1.2, -0.1, -1.9), (1.2, 2.7, -1.2), 0.05, 700)))
    hub = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1] - 3.12) - 0.27) - 0.06, np.abs(p[:, 2] + 1.56) - 0.10)
    P.append(Piece("uni", "e6b23c", *maille(hub, (-0.5, 2.7, -1.8), (0.5, 3.6, -1.3), 0.04, 420)))
    P.append(Piece("verre", "ffd98a", *maille(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 3.12) - 0.27, np.abs(p[:, 2] + 1.56) - 0.04), (-0.4, 2.8, -1.7), (0.4, 3.5, -1.4), 0.05, 140)))
    tout = lambda p: np.minimum(np.minimum(fut(p), rebord(p)), np.minimum(pied(p), _marches(p, True)))
    mur = [maille(tout, (-R_MARCHE - 0.2, -0.5, -R_MARCHE - 0.2), (R_MARCHE + 0.2, HAUT + 1.0, R_MARCHE + 0.2), 0.12, 2400), maille(toit, (-2.4, HAUT + 2.3, -2.4), (2.4, HAUT + 3.9, 2.4), 0.24, 200),
           maille(unir(*[boudin((1.86 * math.sin(a), HAUT + 0.2, 1.86 * math.cos(a)), (1.82 * math.sin(a), HAUT + 2.5, 1.82 * math.cos(a)), 0.09) for a in M]), (-2.1, HAUT, -2.1), (2.1, HAUT + 2.7, 2.1), 0.13, 260)]
    return P, mur
