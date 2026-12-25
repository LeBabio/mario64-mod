#!/usr/bin/env python3
"""
Les récifs du bourg (docs/ile.md) : deux bras de rochers qui prolongent la muraille dans la mer. Hauts contre elle, puis de plus en plus bas, puis quelques têtes
dans l'écume. On ne la contourne pas : un mur qu'on ne voit pas et un courant (scripts/mer.gd) les suivent jusqu'au large.
"""
import math

import numpy as np

from bati import Piece, maille, smax

MER = -0.8
P_ = lambda tex, c, f, lo, hi, pas, faces: Piece(tex, c, *maille(f, lo, hi, pas, faces))
ANGLES = dict(est=(115.5, 126.0), ouest=(250.5, 240.0))      # du bout de la muraille au large : ils s'en vont un peu vers le nord
R0, R1, R2 = 71.5, 113.0, 152.0                              # le bras de rochers ; puis les têtes, jusque-là


def ou(cote, r):
    a0, a1 = ANGLES[cote]
    k = (r - 70.0) / (R2 - 70.0)
    a = math.radians(a0 + (a1 - a0) * k ** 1.3 if k > 0 else a0)
    return math.sin(a) * r, math.cos(a) * r


def ligne(cote, bout=R2):
    return [ou(cote, r) for r in np.linspace(69.0, bout, 14)]


def pierres(cote):
    """(x, z, rayon, hauteur au-dessus de l'eau, graine)"""
    g = np.random.default_rng(5 if cote == "est" else 11)
    L, r = [], R0
    while r < R1:
        k = (r - R0) / (R1 - R0)
        h = 5.6 * (1 - k) ** 0.8 + 0.9
        h *= g.uniform(0.62, 1.12)
        ray = 1.7 + 0.24 * h + g.uniform(-0.25, 0.35)
        x, z = ou(cote, r)
        a = math.atan2(x, z) + math.pi / 2
        e = g.uniform(-0.8, 0.8)
        L.append((x + math.sin(a) * e, z + math.cos(a) * e, ray, h, int(g.integers(1000))))
        if g.uniform() < 0.55:                               # un plus petit, à côté
            e = g.choice([-1, 1]) * (ray + g.uniform(0.6, 1.8))
            L.append((x + math.sin(a) * e, z + math.cos(a) * e, ray * g.uniform(0.40, 0.62), h * g.uniform(0.15, 0.45), int(g.integers(1000))))
        r += ray * 1.12
    r += 3.0
    while r < R2:
        x, z = ou(cote, r)
        L.append((x + g.uniform(-1.4, 1.4), z + g.uniform(-1.4, 1.4), g.uniform(1.0, 1.9), g.uniform(0.15, 1.1), int(g.integers(1000))))
        r += g.uniform(4.0, 7.5)
    return L


def pierre(r, h, graine):
    """Un rocher de mer, y = 0 à la surface : des bancs un peu penchés, un pied mouillé, une calotte d'herbe s'il est haut."""
    g = np.random.default_rng(graine)
    a, b, c, d = g.uniform(0, 6.28, 4)
    pen = g.uniform(-0.16, 0.16, 2)
    fond = 7.4
    def f(p):
        y = p[:, 1] - pen[0] * p[:, 0] - pen[1] * p[:, 2]
        t = np.arctan2(p[:, 0], p[:, 2])
        k = np.clip(y / h, -1, 1)
        R = r * (1.0 - 0.34 * np.clip(k, 0, 1) ** 1.6) + 0.16 * np.clip(-y, 0, 8)
        R = R + r * (0.11 * np.sin(3 * t + a) + 0.07 * np.sin(5 * t + b + 0.5 * y)) + 0.10 * np.sign(np.sin(y * 2.7 + c)) * np.abs(np.sin(y * 2.7 + c)) ** 0.4
        return smax((np.hypot(p[:, 0], p[:, 2]) - R) * 0.72, np.maximum(y - h, -fond - p[:, 1]), 0.35)
    e = r * 1.35 + 1.3
    lo, hi = (-e, -fond - 0.2, -e), (e, h + 0.35 * r + 0.4, e)
    gros = r > 2.2
    P = [P_("roche", ("d6bd94", "cdb28a", "dcc49e")[graine % 3], f, lo, hi, 0.20 if gros else 0.15, 1500 if gros else 620)]
    if h > 2.6:
        m = lambda p: smax(f(p) - 0.06, h - 0.42 - 0.10 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 6 + d) - (p[:, 1] - pen[0] * p[:, 0] - pen[1] * p[:, 2]), 0.10)
        P.append(P_("uni", "8fc24e", m, (-e, h - 1.4, -e), hi, 0.12, 420))
    return P, [maille(f, lo, hi, 0.36, 260)]


def morceaux():
    return [(dict(r=round(r, 2), h=round(h, 2), graine=k), round(x, 2), round(z, 2)) for cote in ANGLES for (x, z, r, h, k) in pierres(cote)]


def fond(x, z):
    """La hauteur du fond autour d'eux, vue de loin (pour l'écume) : jamais de la terre."""
    y = np.full(np.shape(x), -7.0)
    for (_, a, b) in (m for m in morceaux()):
        y = np.maximum(y, MER - 0.12 - 0.75 * np.clip(np.hypot(x - a, z - b) - _["r"] - 0.3, 0, 9))
    return y


def nord(est, ouest):
    """Ce qui est derrière la muraille : du bout des récifs de l'ouest à celui de l'est, en passant par elle, et tout le nord. est, ouest : ses deux tracés."""
    P = [ou("ouest", r) for r in (300.0, 152.0, 120.0, 90.0)] + [tuple(p) for p in ouest[::-1][::6]] + [tuple(ouest[0])] + [tuple(est[-1])] + [tuple(p) for p in est[::-1][6::6]]
    P += [ou("est", r) for r in (72.0, 90.0, 120.0, 152.0, 300.0)]
    k = [math.degrees(math.atan2(*ou(c, 300.0))) % 360 for c in ("est", "ouest")]
    P += [(math.sin(math.radians(a)) * 420.0, math.cos(math.radians(a)) * 420.0) for a in np.linspace(k[0], k[1], 7)]
    return [[round(float(a), 2), round(float(b), 2)] for (a, b) in P]
