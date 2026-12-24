#!/usr/bin/env python3
"""
La muraille du bourg (docs/ile.md) : un mur de pierre qui suit la côte du nord, avec un chemin de ronde où l'on marche, des bastions ronds
au-dessus de la mer et des escaliers côté ville. Elle est taillée par pans d'une dizaine de mètres, posés tels quels (le repère est celui du bourg).
"""
import math

import numpy as np
from scipy.spatial import cKDTree

import bati as B
from bati import Piece, maille, smax
from sculpture import V, boite, boudin, boule, oeuf, tour, unir

EP = 1.55                                                    # la demi-épaisseur en haut ; le pied est un peu plus large
PAN = 9.0


class Ligne:
    """Un tracé vu de dessus : s le long, u vers la droite (pour la muraille : la mer)."""
    def __init__(self, pts):
        P = np.array(pts, float)
        L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
        self.l = float(L[-1])
        self.s = np.linspace(0, self.l, int(self.l / 0.12) + 2)
        self.p = np.stack([np.interp(self.s, L, P[:, i]) for i in (0, 1)], 1)
        d = np.gradient(self.p, self.s, axis=0)
        k = 13                                               # (les caps s'arrondissent un peu : pas de pli dans la pierre)
        d = np.stack([np.convolve(np.pad(d[:, i], k // 2, mode="edge"), np.ones(k) / k, "valid") for i in (0, 1)], 1)
        self.d = d / np.linalg.norm(d, axis=1, keepdims=True)
        self.arbre = cKDTree(self.p)

    def ou(self, s, u=0.0):
        x, z = [float(np.interp(s, self.s, self.p[:, i])) for i in (0, 1)]
        dx, dz = [float(np.interp(s, self.s, self.d[:, i])) for i in (0, 1)]
        return x - dz * u, z + dx * u

    def cap(self, s):
        return math.degrees(math.atan2(*[float(np.interp(s, self.s, self.d[:, i])) for i in (0, 1)]))

    def long(self, x, z):
        q = np.stack([x, z], 1)
        i = self.arbre.query(q)[1]
        e, d = q - self.p[i], self.d[i]
        return self.s[i] + (e * d).sum(1), e[:, 1] * d[:, 0] - e[:, 0] * d[:, 1]


class Mur:
    def __init__(self, pts, haut, pied, bastions=(), marches=()):
        """haut, pied : le chemin de ronde et le sol côté ville, tous les mètres ; bastions : (s, rayon) ; marches : (s du bas, s du haut)."""
        self.ligne = Ligne(pts)
        self.h, self.g = np.array(haut), np.array(pied)
        self.bastions, self.marches = bastions, marches

    def haut(self, s):
        return np.interp(s, np.arange(len(self.h)), self.h)

    def pied(self, s):
        return np.interp(s, np.arange(len(self.g)), self.g)

    def plan(self, s, u, gros=0.0):
        """L'empreinte du mur, vue de dessus."""
        a = np.abs(u) - EP - gros
        for (sb, r) in self.bastions:
            b = np.hypot(s - sb, u - 1.9) - r - gros
            k = np.clip(0.5 + 0.5 * (b - a) / 1.2, 0, 1)
            a = b * (1 - k) + a * k - 1.2 * k * (1 - k)
        return a

    def corps(self, p, dur=False):
        s, u = self.ligne.long(p[:, 0], p[:, 2])
        y, h = p[:, 1], self.haut(s)
        a = self.plan(s, u, 0.055 * np.clip(h - y, 0, 12))
        f = np.maximum(a, y - h)
        n = self.plan(s, u)
        q = (s + 1.1) % 2.2 - 1.1                            # les créneaux, ronds et bas : on voit la mer par-dessus
        cr = h + 0.55 + (0.0 if dur else 0.0) + 0.40 * np.clip((0.62 - np.abs(q)) / 0.10, 0, 1)
        par = smax(np.maximum(n - 0.06, -0.44 - n), np.maximum(y - cr, h - 0.3 - y), 0.07)
        par = np.maximum(par, -u - 0.2)
        f = np.minimum(f, par)
        for (s0, s1) in self.marches:
            t = np.clip((s - s0) / (s1 - s0), 0, 1)
            g, m = self.pied(s0), self.haut(s1)
            n_ = max(1, int(round((m - g) / 0.27)))
            z_ = g + (m - g) * (t if dur else np.ceil(t * n_ - 1e-6) / n_)
            e = np.maximum(np.maximum(-u - EP - 1.75, u + 1.0), np.maximum(s0 - s, s - s1))
            f = np.minimum(f, np.maximum(e, y - z_))
        f = np.maximum(f, -8.4 - y)
        return f if dur else f + 0.018 * np.sin(s * 2.9) * np.sin(y * 3.1)


def pan(pts, haut, pied, bastions, marches, a, b):
    M = Mur(pts, haut, pied, bastions, marches)
    L = M.ligne
    large = any(a - r - 1 < sb < b + r + 1 for (sb, r) in bastions)
    pts_ = np.array([L.ou(s, u) for s in np.linspace(max(a - 0.2, 0), min(b + 0.2, L.l), 12) for u in (-3.9, 6.6 if large else 2.4)])
    s_ = np.linspace(a, b, 9)
    lo = (pts_[:, 0].min(), -8.5, pts_[:, 1].min())
    hi = (pts_[:, 0].max(), float(M.haut(s_).max()) + 1.25, pts_[:, 1].max())

    def bout(p):
        s = L.long(p[:, 0], p[:, 2])[0]
        return np.maximum(a - 0.03 - s, s - b - 0.03)
    P = [B.Piece("pierre", "e9dcc3", *maille(lambda p: np.maximum(M.corps(p), bout(p)), lo, hi, 0.17, 2600))]
    haut_ = (lo[0], float(M.haut(s_).min()) - 0.5, lo[2])

    def cordon(p):                                           # un filet de pierre plus claire, sous les créneaux
        s, u = L.long(p[:, 0], p[:, 2])
        n = M.plan(s, u)
        return np.maximum(np.maximum(np.maximum(np.abs(n - 0.04) - 0.11, np.abs(p[:, 1] - M.haut(s) + 0.02) - 0.11), bout(p)), -u - 0.2)
    P.append(B.Piece("uni", "d8c39c", *maille(cordon, haut_, hi, 0.09, 500)))
    return P, [maille(lambda p: np.maximum(M.corps(p, True), bout(p)), lo, hi, 0.27, 800)]


def pans(L):
    n = max(1, int(round(L.l / PAN)))
    q = np.linspace(0, L.l, n + 1)
    return list(zip(q[:-1], q[1:]))


def tourelle(h=6.2, fond=-8.0, portes=()):
    """Une tour ronde au toit bleu. portes : les angles (en degrés, 0 vers +z) où le chemin de ronde la traverse, et sa hauteur."""
    fut = tour([(fond, 2.45), (-0.2, 2.18), (h - 0.6, 1.95), (h - 0.2, 2.22), (h + 0.35, 2.22), (h + 0.42, 1.9)])

    def corps(p):
        f = fut(p)
        for (a, y) in portes:
            r = math.radians(a)
            x, z = p[:, 0] * math.cos(r) - p[:, 2] * math.sin(r), p[:, 0] * math.sin(r) + p[:, 2] * math.cos(r)
            t = np.maximum(np.where(p[:, 1] > y + 1.7, np.hypot(x, p[:, 1] - y - 1.7), np.abs(x)) - 0.95, np.maximum(-z - 0.9, y - p[:, 1]))
            f = smax(f, -t, 0.06)
        return f
    toit = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - 2.75 * np.clip(1 - (p[:, 1] - h - 0.15) / 4.4, 0, None) ** 1.35 - 0.04) * 0.8, h + 0.1 - p[:, 1], 0.10)
    P = [B.Piece("pierre", "f0dfbd", *maille(corps, (-2.7, fond - 0.2, -2.7), (2.7, h + 0.7, 2.7), 0.15, 2400))]
    v, n, t = maille(toit, (-3.0, h - 0.1, -3.0), (3.0, h + 5.2, 3.0), 0.13, 1100)
    P.append(Piece("tuile", "5474b8", v, n, t, np.column_stack([np.arctan2(v[:, 0], v[:, 2]) * 4 / 6.2832, (h + 4.5 - v[:, 1]) * 1.1 / 3.4])))
    P.append(B.Piece("uni", "e6b23c", *maille(unir(boudin((0, h + 4.1, 0), (0, h + 5.4, 0), 0.05), boule((0, h + 4.8, 0), 0.17), boule((0, h + 5.4, 0), 0.09)), (-0.4, h + 3.9, -0.4), (0.4, h + 5.7, 0.4), 0.045, 260)))
    return P, [maille(corps, (-2.7, fond - 0.2, -2.7), (2.7, h + 0.7, 2.7), 0.28, 700), maille(toit, (-3.0, h - 0.1, -3.0), (3.0, h + 5.2, 3.0), 0.30, 240)]


def terrasse(r=5.3, y=0.0, fond=-3.4):
    """La terrasse ronde, au-dessus de la plage : un mur de soutènement, un parapet bas du côté de la mer, deux passages vers le sable. La ville est vers -z."""
    def corps(p, lis=False):
        d, a = np.hypot(p[:, 0], p[:, 2]), np.degrees(np.arctan2(p[:, 0], p[:, 2]))      # (0 : vers la mer)
        f = smax(d - r - 0.05 * np.clip(y - p[:, 1], 0, 5), p[:, 1] - y + 0.02, 0.05)
        ouvre = np.abs(np.abs(a) - 74) < 11                  # les deux escaliers
        par = np.maximum(np.maximum(np.abs(d - r + 0.24) - 0.24, p[:, 1] - y - 0.62), np.maximum(y - 0.3 - p[:, 1], (np.abs(a) - 108) * 0.08))
        f = np.minimum(f, np.where(ouvre, 1.0, par))
        for s in (-1, 1):
            t = math.radians(74 * s)
            q, w = p[:, 0] * math.sin(t) + p[:, 2] * math.cos(t), p[:, 0] * math.cos(t) - p[:, 2] * math.sin(t)
            m = np.clip((q - r) / 2.6, 0, 1)
            z = y - 1.05 * (m if lis else np.floor(m * 4.999) / 5 + 0.2 * (m > 0))
            f = np.minimum(f, np.maximum(np.maximum(np.abs(w) - 0.95, np.maximum(r - 1 - q, q - r - 2.6)), np.maximum(p[:, 1] - z - 0.02, y - 2.6 - p[:, 1])))
        return f
    lo, hi = (-r - 3.0, fond, -r - 0.6), (r + 3.0, y + 0.9, r + 0.6)
    P = [B.Piece("pierre", "ecdcbd", *maille(corps, lo, hi, 0.14, 4200))]
    return P, [maille(lambda p: corps(p, True), lo, hi, 0.24, 1300)]


# ------------------------------------------------------------------------------------------------ sur la plage
def barque_retournee(c="4f86a8"):
    """Une barque qui sèche, la quille en l'air. Le sable est en y = 0."""
    coque = lambda p: np.maximum(oeuf((0, 0.05, 0), (0.86, 0.78, 2.1))(p), -0.06 - p[:, 1])
    P = [B.Piece("bois", c, *maille(coque, (-1.0, -0.12, -2.3), (1.0, 1.0, 2.3), 0.08, 900)),
         B.Piece("bois", "f7ecd6", *maille(lambda p: np.maximum(np.maximum(oeuf((0, 0.05, 0), (0.90, 0.80, 2.15))(p), np.abs(p[:, 1] - 0.16) - 0.07), -oeuf((0, 0.05, 0), (0.80, 0.72, 2.0))(p)), (-1.1, 0, -2.4), (1.1, 0.4, 2.4), 0.06, 700)),
         B.Piece("bois", "8a5a36", *maille(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.05, oeuf((0, 0.05, 0), (0.98, 0.90, 2.22))(p)), 0.1 - p[:, 1]), (-0.2, 0, -2.4), (0.2, 1.1, 2.4), 0.05, 400))]
    return P, [maille(coque, (-1.0, -0.12, -2.3), (1.0, 1.0, 2.3), 0.2, 220)]


def parasol(c1="e2564a", c2="f7ecd6"):
    """Un parasol à parts, et une serviette dessous."""
    P = [B.Piece("bois", "d9a566", *maille(boudin((0, -0.3, 0), (0.28, 2.55, 0), 0.045), (-0.2, -0.4, -0.2), (0.5, 2.7, 0.2), 0.05, 160))]
    dome = lambda p: np.maximum(np.abs(oeuf((0.27, 1.75, 0), (1.55, 0.78, 1.55))(p)) - 0.035, 1.98 - p[:, 1])
    for i, c in enumerate((c1, c2)):
        part = lambda p, i=i: np.maximum(dome(p), -np.cos(4 * np.arctan2(p[:, 0] - 0.27, p[:, 2]) + math.pi * i) * np.hypot(p[:, 0] - 0.27, p[:, 2]) * 0.24)
        P.append(B.Piece("uni", c, *maille(part, (-1.5, 1.7, -1.8), (2.0, 2.7, 1.8), 0.065, 1100)))
    P.append(B.Piece("uni", "f4c12c", *maille(boule((0.285, 2.6, 0), 0.09), (0.1, 2.4, -0.2), (0.5, 2.8, 0.2), 0.05, 80)))
    P.append(B.Piece("uni", "5a90e0", *maille(boite((-0.9, 0.03, 0.2), (0.55, 0.025, 1.0), 0.02), (-1.6, -0.05, -1.0), (-0.2, 0.12, 1.4), 0.05, 200)))
    P.append(B.Piece("uni", "f7ecd6", *maille(unir(*[boite((-0.9, 0.035, 0.2 + z), (0.555, 0.028, 0.09), 0.015) for z in (-0.6, 0.0, 0.6)]), (-1.6, -0.05, -1.0), (-0.2, 0.12, 1.4), 0.045, 240)))
    return P, [maille(boudin((0, 0, 0), (0.25, 2.2, 0), 0.10), (-0.3, -0.1, -0.3), (0.6, 2.4, 0.3), 0.12, 60)]


def chateau_sable():
    """Un château de sable : quatre tours, un donjon, et son drapeau en papier."""
    tr = lambda x, z, h, r: tour([(-0.1, r * 1.15), (h, r), (h + 0.02, r * 1.18), (h + 0.14, r * 1.18), (h + 0.15, 0.02)], c=(x, 0, z))
    f = unir(tr(-0.55, -0.55, 0.42, 0.20), tr(0.55, -0.55, 0.42, 0.20), tr(-0.55, 0.55, 0.42, 0.20), tr(0.55, 0.55, 0.42, 0.20), tr(0, 0, 0.72, 0.28),
             *[boite((x, 0.13, z), (a, 0.17, b), 0.03) for (x, z, a, b) in ((0, 0.55, 0.5, 0.09), (0, -0.55, 0.5, 0.09), (0.55, 0, 0.09, 0.5), (-0.55, 0, 0.09, 0.5))], oeuf((0, -0.05, 0), (1.15, 0.14, 1.15)))
    porte = lambda p: np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.12) - 0.11, np.abs(p[:, 2] - 0.6) - 0.14), 0.02 - p[:, 1])
    P = [B.Piece("uni", "e9cf98", *maille(lambda p: np.maximum(f(p), -porte(p)), (-1.2, -0.12, -1.2), (1.2, 1.0, 1.2), 0.04, 2200)), B.Piece("bois", "8a5a36", *maille(boudin((0, 0.7, 0), (0, 1.25, 0), 0.018), (-0.1, 0.6, -0.1), (0.1, 1.3, 0.1), 0.03, 80)),
         B.Piece("uni", "e2564a", *maille(lambda p: np.maximum(np.maximum(-p[:, 0], np.abs(p[:, 1] - 1.12) - 0.12 * (1 - p[:, 0] / 0.32)), np.abs(p[:, 2]) - 0.014), (-0.05, 0.95, -0.05), (0.36, 1.3, 0.05), 0.02, 120))]
    return P, [maille(f, (-0.9, -0.12, -0.9), (0.9, 1.0, 0.9), 0.14, 200)]
