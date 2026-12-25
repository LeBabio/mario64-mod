#!/usr/bin/env python3
"""
Le long pont de pierre, de la porte du nord du bourg à la rive du Grand Pays. Il existe en entier dans les deux lieux, au même endroit :
on change de lieu au milieu, sous la tour, sans s'arrêter de marcher (docs/ile.md). Tout est écrit dans le repère du bourg ;
celui du Grand Pays est décalé de DEC.
"""
import math

import numpy as np

import bati as B
from bati import Piece, arche, maille, smax
from sculpture import V, boite, boudin, boule, oeuf, tour, unir

MER = -0.8                                                   # la mer, au bourg comme au Grand Pays
L, TRAVEE = 120.0, 15.0
DEBUT, CAP0 = (-32.51, -52.73), 25.0                         # devant la porte du nord ; le cap tourne doucement jusqu'au plein nord
ARRIVEE_GP = (50.0, 153.5)                                    # l'autre bout, au Grand Pays
LARG = 2.75                                                  # demi-largeur, parapets compris
TOUR = L / 2


def _axe():
    s = np.linspace(0, L, 481)
    t = np.clip(s / 52.0, 0, 1)
    c = np.radians(CAP0 * (1 - t * t * (3 - 2 * t)))
    d = np.stack([-np.sin(c), -np.cos(c)], 1)
    p = np.concatenate([[[0, 0]], np.cumsum((d[1:] + d[:-1]) / 2 * np.diff(s)[:, None], 0)]) + np.array(DEBUT)
    return s, p, d


S_, P_AXE, D_AXE = _axe()
FIN = P_AXE[-1]
DEC = (round(ARRIVEE_GP[0] - float(FIN[0]), 3), 0.0, round(ARRIVEE_GP[1] - float(FIN[1]), 3))      # bourg -> Grand Pays


def ou(s, u=0.0):
    """Le point à s mètres de la porte, u mètres à droite de l'axe (en regardant vers le Grand Pays)."""
    x, z = [float(np.interp(s, S_, P_AXE[:, i])) for i in (0, 1)]
    dx, dz = [float(np.interp(s, S_, D_AXE[:, i])) for i in (0, 1)]
    return x - dz * u, z + dx * u


def cap(s):
    dx, dz = [float(np.interp(s, S_, D_AXE[:, i])) for i in (0, 1)]
    return math.degrees(math.atan2(dx, dz))


def tablier(s):
    """La hauteur du dallage."""
    s = np.asarray(s, float)
    return 0.70 + 2.85 * np.clip(s / L, 0, 1) + 1.9 * np.sin(np.clip(s / L, 0, 1) * math.pi)


def long(x, z):
    """(s, u) : à combien de la porte, et à combien de l'axe."""
    q = np.stack([np.ravel(x), np.ravel(z)], 1)
    i = np.concatenate([np.argmin(((b[:, None, :] - P_AXE[None, ::4]) ** 2).sum(-1), 1) for b in np.array_split(q, max(1, len(q) // 20000))]) * 4
    e = q - P_AXE[i]
    d = D_AXE[i]
    s = S_[i] + (e * d).sum(1)
    return s.reshape(np.shape(x)), (e[:, 1] * d[:, 0] - e[:, 0] * d[:, 1]).reshape(np.shape(x))


def distance(x, z):
    s, u = long(x, z)
    return np.hypot(np.maximum(np.abs(u) - LARG, 0), np.maximum(np.maximum(-s, s - L), 0))


def _pile(s):
    """Distance à la pile la plus proche, le long du pont (pas de pile aux deux bouts)."""
    k = np.clip(np.round(s / TRAVEE), 1, L / TRAVEE - 1)
    return s - k * TRAVEE


def _corps(p, dur=False):
    s, u = long(p[:, 0], p[:, 2])
    y, h = p[:, 1], tablier(s)
    dp = np.abs(_pile(s))
    avance = 1.15 * np.clip(1 - np.maximum(dp - 0.75, 0) / 1.15, 0, 1)                 # le refuge, au-dessus de chaque pile
    bec = 1.15 * np.clip(1 - dp / 1.9, 0, 1) + 0.35 * np.clip((h - 1.4 - y) / 6.0, 0, 1)      # l'avant-bec, qui fend l'eau
    l = LARG + np.where(y > h - 0.75, avance, np.where(y > h - 1.7, np.maximum(avance * (y - h + 1.7) / 0.95, bec), bec))
    plein = smax(np.abs(u) - l, y - h - 0.98, 0.07)
    creux = np.maximum(np.abs(u) - (l - 0.42), h - y)                                  # entre les parapets, on marche
    creux = np.minimum(creux, np.maximum(np.abs(s - TOUR) - PT + 0.3, h - y))          # (dans la tour, pas de parapet)
    q = s - (np.floor(np.clip(s, 0, L - 1e-3) / TRAVEE) + 0.5) * TRAVEE                # l'arche de cette travée
    y0, r = MER + 0.25, 5.9
    H = np.maximum(h - 0.95 - y0, 0.6)
    bord = np.minimum(np.minimum(s, L - s), 9)
    vide = np.where(y > y0, (np.hypot(q / r, (y - y0) / H) - 1) * np.minimum(r, H) * 0.8, np.abs(q) - r)
    f = np.maximum(np.maximum(plein, -creux), -vide)
    f = np.maximum(f, -8.6 - y)
    return f if dur else f + 0.02 * np.sin(s * 2.6) * np.sin(y * 3.4)


def travee(k):
    """Une travée, de k * 15 à (k + 1) * 15 m, dans le repère du bourg."""
    a, b = k * TRAVEE, (k + 1) * TRAVEE
    pts = np.array([ou(s, u) for s in np.linspace(a - 0.3, b + 0.3, 9) for u in (-4.6, 4.6)])
    lo, hi = (pts[:, 0].min(), -8.4 if 0 < k < 7 else -4.4, pts[:, 1].min()), (pts[:, 0].max(), float(tablier((a + b) / 2)) + 1.9, pts[:, 1].max())
    bout = lambda p: np.maximum(a - 0.02 - long(p[:, 0], p[:, 2])[0], long(p[:, 0], p[:, 2])[0] - b - 0.02)
    f = lambda p: np.maximum(_corps(p), bout(p))
    P = [B.Piece("pierre", "ecdcbd", *maille(f, lo, hi, 0.19, 3400))]
    # un cordon plus clair sous le parapet, et le dallage
    cor = lambda p: _cordon(p, a, b)
    P.append(B.Piece("uni", "d8c39c", *maille(cor, lo, hi, 0.13, 1500)))
    S = [maille(lambda p: np.maximum(_corps(p, True), bout(p)), lo, hi, 0.30, 900)]
    return P, S


def _cordon(p, a, b):
    s, u = long(p[:, 0], p[:, 2])
    h, dp = tablier(s), np.abs(_pile(s))
    l = LARG + 1.15 * np.clip(1 - np.maximum(dp - 0.75, 0) / 1.15, 0, 1)
    haut = np.maximum(np.maximum(np.abs(np.abs(u) - l + 0.21) - 0.30, np.abs(p[:, 1] - h - 1.02) - 0.09), PT - 0.3 - np.abs(s - TOUR))
    bas = np.maximum(np.abs(np.abs(u) - l) - 0.10, np.abs(p[:, 1] - h + 0.10) - 0.10)
    return np.maximum(np.minimum(haut, bas), np.maximum(a - s, s - b))


def dalles():
    """Le chemin de pavés, un ruban posé sur le tablier : (points, normales, uv, triangles)."""
    n = 241
    s = np.linspace(-0.2, L + 0.2, n)
    us = np.array([-2.38, -1.2, 0.0, 1.2, 2.38])
    v, uv = [], []
    for q in s:
        for u in us:
            x, z = ou(np.clip(q, 0, L), u)
            v.append((x, float(tablier(q)) + 0.05, z))
            uv.append((u, q))
    k = np.arange(n * 5).reshape(n, 5)
    a, b, c, d = [w.ravel() for w in (k[:-1, :-1], k[:-1, 1:], k[1:, 1:], k[1:, :-1])]
    t = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
    v = np.array(v)
    if np.cross(v[t[0, 1]] - v[t[0, 0]], v[t[0, 2]] - v[t[0, 0]])[1] > 0:              # (les triangles tournent comme les autres)
        t = t[:, [0, 2, 1]]
    return v, np.tile(V(0, 1, 0), (len(v), 1)), np.array(uv), t


LT, PT = 3.95, 7.0                                            # la tour du milieu : demi-largeur, demi-profondeur
SALLE = 6.0                                                  # et la salle qu'elle abrite, d'une porte à l'autre (demi-longueur)


def tour_du_milieu():
    """La Tour du Pli, au milieu du pont : une salle voûtée, une porte à chaque bout, six vitraux. Les deux portes ne sont jamais ouvertes ensemble :
    quand la première est refermée, on est déjà de l'autre côté (scripts/sas.gd). y = 0 au dallage ; le passage suit z."""
    trou = arche(4.3, 4.35, -20, 20)
    salle = arche(5.3, 5.5, -SALLE, SALLE)
    baies = [arche(0.95, 1.75, -9, 9) for _ in (0,)][0]
    def vitre(p, marge=0.0):                                 # les fenêtres percent les murs des côtés, à 1,9 m du sol
        q = np.stack([p[:, 2] - np.clip(np.round(p[:, 2] / 3.6), -1, 1) * 3.6, p[:, 1] - 1.9, p[:, 0]], 1)
        return baies(q) - marge
    corps = lambda p: smax(np.maximum(np.abs(p[:, 0]) - LT + 0.03 * p[:, 1], np.abs(p[:, 2]) - PT + 0.03 * p[:, 1]), np.maximum(p[:, 1] - 8.6, -9.0 - p[:, 1]), 0.35)
    f = lambda p: smax(smax(corps(p), -np.maximum(np.minimum(trou(p), salle(p)), -p[:, 1]), 0.07), -vitre(p), 0.05)
    P = []
    for k in range(3):                                       # (en trois tranches : le bon nombre de triangles partout)
        z0, z1 = -PT - 0.2 + k * (2 * PT + 0.4) / 3, -PT - 0.2 + (k + 1) * (2 * PT + 0.4) / 3
        g = lambda p, z0=z0, z1=z1: np.maximum(f(p), np.maximum(z0 - 0.02 - p[:, 2], p[:, 2] - z1 - 0.02))
        P.append(B.Piece("pierre", "f0dfbd", *maille(g, (-4.4, -0.1, z0 - 0.1), (4.4, 9.0, z1 + 0.1), 0.15, 3600)))
    haut = lambda p: smax(np.maximum(np.abs(p[:, 0]) - LT - 0.2, np.abs(p[:, 2]) - PT - 0.2), np.abs(p[:, 1] - 8.55) - 0.42, 0.12)
    P.append(B.Piece("uni", "d8c39c", *maille(haut, (-4.5, 7.9, -7.6), (4.5, 9.2, 7.6), 0.13, 900)))

    def toit(p):
        q = np.clip((p[:, 1] - 8.9) / 5.0, 0, 1)
        r = 1 - (1 - q) ** 1.35                              # (les quatre pans reculent d'autant : une longue arête en haut)
        return smax(np.maximum((np.abs(p[:, 0]) - 4.5 * (1 - r) - 0.04) * 0.75, (np.abs(p[:, 2]) - 7.55 + 4.5 * r) * 0.75), 8.86 - p[:, 1], 0.14)
    v, n, t = maille(toit, (-4.9, 8.7, -7.9), (4.9, 14.2, 7.9), 0.14, 2600)
    P.append(Piece("tuile", "5474b8", v, n, t, np.column_stack([np.where(np.abs(n[:, 0]) > np.abs(n[:, 2]), v[:, 2], v[:, 0]) / 3.0, (14.0 - v[:, 1]) * 1.1 / 3.4])))
    for s in (-1, 1):
        z = s * 3.05
        P.append(B.Piece("uni", "e6b23c", *maille(unir(boudin((0, 13.3, z), (0, 15.2, z), 0.05), boule((0, 14.2, z), 0.19), boule((0, 15.2, z), 0.10)), (-0.4, 13.2, z - 0.4), (0.4, 15.5, z + 0.4), 0.045, 260)))
        cadre = lambda p: np.maximum(np.maximum(np.abs(trou(p)) - 0.24, np.abs(p[:, 2] - s * (PT + 0.02)) - 0.10), 0.02 - p[:, 1])
        P.append(B.Piece("uni", "d8c39c", *maille(cadre, (-2.8, 0, s * PT - 0.3), (2.8, 5.0, s * PT + 0.3), 0.08, 900)))
        zp = s * (PT - 0.14)
        pal = lambda p: np.maximum(np.maximum(np.hypot(p[:, 0] / 1.25, p[:, 1] - 6.15) - 0.80, 0.19 - np.hypot(p[:, 0] - 0.46, p[:, 1] - 5.93)), np.abs(p[:, 2] - zp) - 0.08)
        P.append(B.Piece("bois", "d9a566", *maille(pal, (-1.3, 5.1, zp - 0.3), (1.3, 7.2, zp + 0.3), 0.05, 600)))
    for i, c in enumerate(SIX):
        a = math.radians(38 + 34 * i)
        x, y = 0.68 * math.cos(a), 6.12 + 0.47 * math.sin(a)
        for s in (-1, 1):
            zp = s * (PT - 0.04)
            P.append(B.Piece("uni", c, *maille(oeuf((x, y, zp), (0.15, 0.15, 0.06)), (x - 0.25, y - 0.25, zp - 0.15), (x + 0.25, y + 0.25, zp + 0.15), 0.045, 90)))
    # les six vitraux, chacun de sa couleur, avec leurs plombs
    for i, c in enumerate(SIX):
        s, z = (-1, 1)[i // 3], (i % 3 - 1) * 3.6
        ve = lambda p: np.maximum(vitre(p, 0.05), np.abs(p[:, 0] - s * 3.3) - 0.05)
        P.append(B.Piece("vitre", c, *maille(ve, (s * 3.3 - 0.2, 1.7, z - 0.7), (s * 3.3 + 0.2, 3.9, z + 0.7), 0.07, 120)))
        pl = lambda p: np.maximum(np.maximum(vitre(p, 0.06), np.abs(p[:, 0] - s * 3.3) - 0.09), np.minimum(np.minimum(np.abs(p[:, 2] - z) - 0.035, np.abs(p[:, 1] - 2.6 - 0.18 * np.cos(4 * (p[:, 2] - z))) - 0.035), np.abs(vitre(p) + 0.03) - 0.05))
        P.append(B.Piece("uni", "4a4356", *maille(pl, (s * 3.3 - 0.2, 1.7, z - 0.7), (s * 3.3 + 0.2, 3.9, z + 0.7), 0.05, 320)))
        ap = lambda p: np.maximum(np.abs(p[:, 1] - 1.86) - 0.07, np.maximum(np.abs(p[:, 2] - z) - 0.68, np.abs(np.abs(p[:, 0]) - 3.3) - 0.76))
        P.append(B.Piece("uni", "d8c39c", *maille(ap, (s * 3.3 - 0.9, 1.7, z - 0.8), (s * 3.3 + 0.9, 2.05, z + 0.8), 0.07, 120)))
    # les nervures de la voûte
    for z in (-5.4, -1.8, 1.8, 5.4):
        ner = lambda p: np.maximum(np.maximum(np.abs(salle(p * V(1, 1, 0))) - 0.13, np.abs(p[:, 2] - z) - 0.16), 0.30 - p[:, 1])
        P.append(B.Piece("uni", "e2cfa6", *maille(ner, (-3.0, 0, z - 0.3), (3.0, 5.9, z + 0.3), 0.085, 700)))
    # les lanternes : une de chaque côté de chaque porte, dehors ; deux au milieu de la voûte
    lan = [(s * 2.95, 3.3, q * (PT + 0.37)) for s in (-1, 1) for q in (-1, 1)]
    pend = [(0.0, 3.95, z) for z in (-3.6, 0.0, 3.6)]
    for c in lan + pend:
        lo, hi = V(*c) - 0.45, V(*c) + 0.45
        P.append(B.Piece("verre", "ffcf5a", *maille(oeuf(c, (0.20, 0.27, 0.20)), lo, hi, 0.06, 110)))
        (x, y, z) = c
        bras = boudin((x, y + 0.26, z), (x, 5.5, z), 0.022) if x == 0 else boudin((x, y + 0.26, z), (x, y + 0.55, z - np.sign(z) * 0.44), 0.035)
        P.append(B.Piece("uni", "4a4356", *maille(unir(bras, tour([(y + 0.23, 0.17), (y + 0.36, 0.05)], c=(x, 0, z)), tour([(y - 0.34, 0.05), (y - 0.24, 0.15)], c=(x, 0, z))), lo - V(0, 0, 0.1), V(hi[0], 5.6 if x == 0 else hi[1] + 0.3, hi[2] + 0.1), 0.05, 260)))
    P += [k.place(V(s * (LT - 0.23), 6.0, z), B.ry(s * 90)) for k in B.fenetre(volets=False, fleurs=False, cadre="d8c39c") for s in (-1, 1) for z in (-3.6, 0, 3.6)]
    dur = lambda p: smax(corps(p), -np.maximum(np.minimum(trou(p), salle(p)), -p[:, 1]), 0.05)
    return P, [maille(dur, (-4.4, -0.1, -7.4), (4.4, 9.0, 7.4), 0.30, 1500), maille(toit, (-4.9, 8.7, -7.9), (4.9, 14.2, 7.9), 0.30, 320)]


LUMIERES = [((0.0, 3.2, 0.0), "ffd58a", 9.0, 2.2), ((0.0, 3.0, -4.2), "ffd08a", 6.0, 1.3), ((0.0, 3.0, 4.2), "ffd08a", 6.0, 1.3)]      # (sa place dans la tour, sa couleur, sa portée, sa force)
SIX = ("f4c12c", "f08a3c", "e23a2a", "8a5ac8", "2f7fd0", "5aa83c")


def vantail(s):
    """Un battant de la tour, sur ses gonds (x = 0)."""
    trou = arche(4.24, 4.30, -0.10, 0.10)
    v = lambda p: np.maximum(trou(p + V(s * 2.15, 0, 0)), np.maximum(s * p[:, 0] - 0.02, 0.05 - p[:, 1]))
    lo, hi = (min(0, -s * 2.2), 0, -0.2), (max(0, -s * 2.2), 4.5, 0.2)
    P = [B.Piece("bois", "8a5a36", *maille(v, lo, hi, 0.08, 700))]
    fer = lambda p: np.maximum(np.maximum(v(p * V(1, 1, 0.55)), np.minimum(np.abs(p[:, 1] - 0.9), np.abs(p[:, 1] - 2.6)) - 0.09), np.abs(p[:, 2]) - 0.15)
    P.append(B.Piece("uni", "4a4356", *maille(fer, lo, hi, 0.06, 500)))
    return P, [maille(v, lo, hi, 0.16, 120)]


def loin(n, y0, y1):
    """La suite du pont, qu'on ne fait que voir : n travées vers le nord (-z), avec leurs arches ; y0, y1 : la hauteur du dallage aux deux bouts. (points, normales, couleurs, triangles)"""
    P, N, C, T = [], [], [], []
    def quad(a, b, c, d, nor, coul):
        i = len(P)
        P.extend([a, b, c, d]); N.extend([nor] * 4); C.extend([coul] * 4)
        T.extend([(i, i + 1, i + 2), (i, i + 2, i + 3)])
    pierre, clair, sol = [np.array([int(c[k:k + 2], 16) for k in (0, 2, 4)], float) / 255 for c in ("e6d5b4", "f0dfbd", "dccaa6")]
    longueur = n * TRAVEE
    haut = lambda s: y0 + (y1 - y0) * s / longueur + 1.2 * math.sin(math.pi * s / longueur)
    m = 12
    for k in range(n):
        for i in range(m):
            a, b = (k + i / m) * TRAVEE, (k + (i + 1) / m) * TRAVEE
            def voute(s):
                q = s - (k + 0.5) * TRAVEE
                h = haut(s) - 0.95 - (MER + 0.25)
                return MER - 2.0 if abs(q) >= 5.95 else MER + 0.25 + h * math.sqrt(1 - (q / 6.0) ** 2)
            ha, hb, va, vb = haut(a), haut(b), voute(a + 1e-3), voute(b - 1e-3)
            for s in (-1, 1):
                quad((s * LARG, ha + 1.02, -a), (s * LARG, hb + 1.02, -b), (s * LARG, vb, -b), (s * LARG, va, -a), (s, 0, 0), pierre)
                quad((s * LARG, ha + 1.02, -a), (s * LARG, hb + 1.02, -b), (s * (LARG - 0.42), hb + 1.02, -b), (s * (LARG - 0.42), ha + 1.02, -a), (0, 1, 0), clair)
                quad((s * (LARG - 0.42), ha + 1.02, -a), (s * (LARG - 0.42), hb + 1.02, -b), (s * (LARG - 0.42), hb, -b), (s * (LARG - 0.42), ha, -a), (-s, 0, 0), pierre)
            quad((-LARG, ha, -a), (LARG, ha, -a), (LARG, hb, -b), (-LARG, hb, -b), (0, 1, 0), sol)
            if va > MER - 1 or vb > MER - 1:
                quad((-LARG, va, -a), (LARG, va, -a), (LARG, vb, -b), (-LARG, vb, -b), (0, -1, 0), pierre * 0.8)
    for k in range(n + 1):                                   # les becs des piles
        z, h = -k * TRAVEE, haut(k * TRAVEE)
        for s in (-1, 1):
            for q in (-1, 1):
                quad((s * LARG, h - 0.6, z + q * 1.6), (s * (LARG + 1.15), h - 0.9, z), (s * (LARG + 1.45), MER - 2, z), (s * LARG, MER - 2, z + q * 1.9), (s * 0.7, 0, q * 0.7), clair)
    return np.array(P, float), np.array(N, float), np.array(C, float), np.array(T, int)


pont_travee, pont_tour, pont_vantail = travee, tour_du_milieu, vantail                  # (leurs noms dans les lieux)


def morceaux():
    """Tout ce qui se bâtit : (modèle, réglages, x, z, y, ce qu'il a de plus), à sa place dans le bourg."""
    L = [("pont_travee", dict(k=k), 0, 0, 0, {}) for k in range(8)]
    x, z = ou(TOUR)
    y = float(tablier(TOUR))
    L.append(("pont_tour", {}, x, z, y, {}))
    for bout in (1, -1):                                     # au sud (le bourg), au nord (le Grand Pays) ; elles s'ouvrent vers dehors
        for s in (-1, 1):
            L.append(("pont_vantail", dict(s=s), x + s * 2.15, z + bout * 6.55, float(tablier(TOUR - bout * 6.0)), dict(mobile=dict(type="sas", bout=bout, angle=s * bout * 97.0))))
    return L


def pavage(N, dec=(0, 0, 0)):
    """Le dallage du pont, dans un niveau (bourg.Niveau)."""
    v, n, uv, t = dalles()
    N.batis.append(dict(nom="pont_dalles", pos=[0, 0, 0], surfaces=[N.surface("sol_pont", v + V(*dec), n, uv / 6.0, np.tile([255, 255, 255, 0], (len(v), 1)), t)]))


def peindre(taille=1024, m=6.0):
    """Un carré de pavés de m mètres, qui se raccorde sur les quatre côtés."""
    import os
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    from scipy.spatial import cKDTree
    from bourg import TEXTURES, lisse
    g = np.random.default_rng(8)
    n = 10
    P = np.array([((i + 0.5 * (j % 2) + 0.5) * m / n + g.uniform(-0.11, 0.11), (j + 0.5) * m / n + g.uniform(-0.09, 0.09)) for i in range(n) for j in range(n)]) % m
    ax = (np.arange(taille) + 0.5) / taille * m
    X, Z = np.meshgrid(ax, ax)
    d, i = cKDTree(P, boxsize=m).query(np.column_stack([X.ravel(), Z.ravel()]), k=2)
    joint = d[:, 1] - d[:, 0]
    hx = lambda c: np.array([int(c[k:k + 2], 16) for k in (0, 2, 4)], float) / 255
    b = gaussian_filter(g.normal(size=(taille, taille)), 14, mode="wrap")
    b = (b / b.std()).ravel()[:, None]
    ci = np.array([hx(c) for c in ("e8d8ba", "dcc8a6", "efe2c8", "d9c0a0", "e3d2c0")])[g.integers(0, 5, len(P))] * g.uniform(0.93, 1.05, (len(P), 1))
    c = ci[i[:, 0]] * (0.90 + 0.12 * lisse(0.04, 0.32, joint))[:, None] * (1 + 0.025 * b)
    w = lisse(0.035, 0.10, joint)[:, None]
    c = hx("a88f72") * (1 - w) + c * w
    im = np.concatenate([np.clip(c, 0, 1), (1 - lisse(0.11, 0.03, joint) * 0.8)[:, None]], 1).reshape(taille, taille, 4)
    Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(os.path.join(TEXTURES, "b_sol_pont.webp"), quality=92, method=6, exact=True)


if __name__ == "__main__":
    import sys
    if "--sol" in sys.argv:
        peindre()
    print("fin", FIN, "décalage", DEC, "milieu", ou(TOUR), "caps", cap(0), cap(60), cap(120), "tablier", [round(float(tablier(s)), 2) for s in range(0, 121, 15)])
