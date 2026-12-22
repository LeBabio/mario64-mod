"""
Des escaliers qui tournent, avec la place de sauter dessous. Angles en degrés (0 = sud, comme bourg.pol).
On marche sur une rampe lisse ; les marches ne sont que pour les yeux.
"""
import math

import numpy as np

from bati import maille, ry, smax
from bourg import P_, pol
from sculpture import V, boudin, boule, chemin, unir


def _polaire(p):
    return np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))


def rampe(a0, a1, y0, y1, r0, r1, ep=0.35, pas=0.17):
    """La collision : un ruban en hélice, déjà placé."""
    am, sp = (a0 + a1) / 2, (a1 - a0) / 2 + 0.2

    def dur(p):
        r, a = _polaire(p)
        y = y0 + (y1 - y0) * (a + (a1 - a0) / 2) / (a1 - a0)
        d = np.maximum((np.abs(a) - sp) * r * math.pi / 180, np.maximum(r0 - r, r - r1))
        return smax(d, np.maximum(p[:, 1] - y, y - ep - p[:, 1]) * 0.98, 0.05)
    e = r1 + 0.4
    v, n, t = maille(dur, (-e, min(y0, y1) - ep - 0.3, -e), (e, max(y0, y1) + 0.3, e), pas, 500 * max(1, math.ceil((a1 - a0) / 90)))
    return v @ ry(am).T, n @ ry(am).T, t


def colimacon(P, S, a0, a1, y0, y1, r0, r1, planche="c08650", limon="8a5233", main=None, trous=(0, 0), mur=None):
    """Des marches de bois sur deux limons, une rambarde du côté du vide. trous : degrés sans rambarde au début et à la fin ; mur : rayon du mur qui le porte."""
    n = max(1, round((a1 - a0) / 7.4))
    l, h = (a1 - a0) / n, (y1 - y0) / n
    yy = lambda a: y0 + (y1 - y0) * (a - a0) / (a1 - a0)

    def marche(p):
        r, a = _polaire(p)
        d = np.maximum((np.abs(a) - l / 2 - 0.5) * r * math.pi / 180, np.maximum(r0 - r, r - r1))
        return smax(d, np.abs(p[:, 1] + 0.08) - 0.08, 0.05)
    w = r1 * math.sin(math.radians(l / 2 + 1)) + 0.15
    m = P_("bois", planche, marche, (-w, -0.3, r0 - 0.2), (w, 0.15, r1 + 0.2), 0.06, 300)
    for i in range(n):
        a = a0 + l * (i + 0.5)
        P.append(m.place((0, y0 + h * (i + 0.5) + 0.02, 0), ry(a), couleur=(planche, "b9794a", "c98f5a")[i % 3]))
    A = np.linspace(a0 + 1, a1 - 1, max(3, int((a1 - a0) / 9)))
    for r in (r0 + 0.12, r1 - 0.1):                          # les limons
        q = [(pol(a, r)[0], yy(a) - 0.30, pol(a, r)[1]) for a in A]
        L = V(*q)
        P.append(P_("bois", limon, chemin(q, [0.12] * len(q)), tuple(L.min(0) - 0.3), tuple(L.max(0) + 0.3), 0.09, 90 * len(q)))
    if mur:                                                  # des jambes de force, prises dans le mur
        k = P_("bois", limon, boudin((0, -1.7, mur - 0.1), (0, -0.35, r1 - 0.35), 0.12), (-0.25, -2.0, mur - 0.3), (0.25, 0, r1), 0.08, 160)
        for a in np.arange(a0 + 7, a1 - 3, 26):
            P.append(k.place((0, yy(a), 0), ry(a)))
    if main:
        rambarde(P, S, a0 + trous[0], a1 - trous[1], yy, r1 - 0.14, main, limon)
    S.append(rampe(a0, a1, y0, y1, r0 - 0.05, r1 + 0.05))
    return y1


def rambarde(P, S, a0, a1, yy, r, main="d98f62", poteau="8a5233", h=0.85):
    if a1 - a0 < 8:
        return
    n = max(1, round((a1 - a0) * r * math.pi / 180 / 1.4))
    A = np.linspace(a0, a1, n + 1)
    q = [(pol(a, r)[0], yy(a), pol(a, r)[1]) for a in A]
    pot = P_("bois", poteau, unir(boudin((0, -0.1, 0), (0, h + 0.05, 0), 0.08), boule((0, h + 0.14, 0), 0.13)), (-0.25, -0.2, -0.25), (0.25, h + 0.4, 0.25), 0.05, 160)
    P += [pot.place(c) for c in q]
    li = chemin([(c[0], c[1] + h - 0.06, c[2]) for c in q], [0.065] * len(q))
    L = V(*q)
    P.append(P_("uni", main, li, tuple(L.min(0) + V(-0.3, 0.4, -0.3)), tuple(L.max(0) + V(0.3, h + 0.3, 0.3)), 0.07, 150 * n))

    def dur(p):
        rr, a = _polaire(p @ ry((a0 + a1) / 2))
        y = yy(a + (a0 + a1) / 2)
        return np.maximum(np.maximum((np.abs(a) - (a1 - a0) / 2) * r * math.pi / 180, np.abs(rr - r) - 0.09), np.abs(p[:, 1] - y - h / 2) - h / 2 - 0.05)
    S.append(maille(dur, tuple(L.min(0) + V(-1.2, -0.3, -1.2)), tuple(L.max(0) + V(1.2, h + 0.4, 1.2)), 0.14, 170 * n))


def palier(P, S, a0, a1, y, r0, r1, planche="c08650", bord="f9efdb", console="8a5233", mur=None):
    """Un balcon de bois, en morceau d'anneau."""
    am, sp = (a0 + a1) / 2, (a1 - a0) / 2

    def plan(p, m=0.0):
        r, a = _polaire(p)
        return smax((np.abs(a) - sp) * np.maximum(r, 1) * math.pi / 180 - m, np.maximum(r0 - r, r - r1) - m, 0.35)
    f = lambda p: smax(plan(p), np.abs(p[:, 1] + 0.15) - 0.15, 0.06)
    e = r1 + 0.4
    lo, hi = (-e, -0.5, -e), (e, 0.2, e)
    P += [k.place((0, y, 0), ry(am)) for k in (P_("bois", planche, f, lo, hi, 0.09, 1500), P_("uni", bord, lambda p: smax(np.abs(plan(p, 0.02)) - 0.10, np.abs(p[:, 1] + 0.17) - 0.21, 0.06), lo, hi, 0.08, 1500))]
    k = maille(f, lo, hi, 0.16, 400)
    S.append((k[0] @ ry(am).T + V(0, y, 0), k[1] @ ry(am).T, k[2]))
    if mur:
        k = P_("bois", console, boudin((0, -1.7, mur - 0.1), (0, -0.35, r1 - 0.45), 0.13), (-0.25, -2.0, mur - 0.3), (0.25, 0, r1), 0.08, 160)
        for a in np.linspace(a0 + 6, a1 - 6, max(2, int((a1 - a0) / 22))):
            P.append(k.place((0, y, 0), ry(a)))
