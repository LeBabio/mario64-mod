#!/usr/bin/env python3
"""
Le Livre animé (chapitre 5, les souvenirs) : un livre-accordéon, ouvert sur une mer d'encre. Chaque page est debout, fermée ; on frappe la
languette dorée, elle bascule, se couche au bout de la précédente, et ses décors en papier se dressent. Six pages, un chemin de 200 mètres.

    python3 outils/livre.py [--sol]        # --sol : repeint aussi le dessin des pages
"""
import math
import os
import sys

import numpy as np

import perles

from bati import Piece, maille, ry, smax
from bourg import P_, TEXTURES, bruit2, lisse
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

PAPIER, CARTON = "f8efd8", "e9d6ae"
ROUGE, OCRE, OR, VERT, VERT2, SARCELLE, MARINE, ROSE, BLEU, LILAS = "d9553f", "e08a3c", "eab53d", "6fa552", "9cc46a", "3f9a94", "35507f", "f0a7b4", "6fa6dc", "a58ad6"
ENCRE_Y = -6.0


# ------------------------------------------------------------------------------------------------ les pages : où elles sont, dans quel sens on les lit
class Feuille:
    """u vers la droite, w vers l'avant (de 0, le pli d'où l'on vient, à L) ; a : le cap de la lecture."""
    def __init__(s, k, x, z, a, L, lar=14.0, plis=(0, 0), droite=0, gauche=0):
        s.k, s.x, s.z, s.a, s.L, s.lar, s.plis, s.droite, s.gauche = k, x, z, a, L, lar, plis, droite, gauche
        s.d = (round(math.sin(math.radians(a)), 6), round(math.cos(math.radians(a)), 6))
        s.r = (-s.d[1], s.d[0])

    def mon(s, u, w):
        return s.x + u * s.r[0] + w * s.d[0], s.z + u * s.r[1] + w * s.d[1]

    def vec(s, u, y, w):
        return [round(u * s.r[0] + w * s.d[0], 3), y, round(u * s.r[1] + w * s.d[1], 3)]

    def Y(s, u, w):
        """Le papier est plat, sauf aux plis : une bosse ou un creux."""
        g = lambda d: np.exp(-(d / 1.25) ** 2)
        return 0.55 * (s.plis[0] * g(w) + s.plis[1] * g(s.L - w) + s.droite * g(s.lar - u) + s.gauche * g(s.lar + u))


F = [Feuille(0, 0, 10, 180, 20, 14.8, (0, 1)), Feuille(1, 0, -10, 180, 32, 14, (1, -1)), Feuille(2, 0, -42, 180, 36, 14, (-1, 1)), Feuille(3, 0, -78, 180, 32, 14, (1, 0), droite=-1),
     Feuille(4, 14, -94, 90, 32, 14, (-1, 1)), Feuille(5, 46, -94, 90, 36, 14, (1, 0), gauche=-1), Feuille(6, 64, -108, 180, 36, 14, (-1, 0))]
TROU2 = (6.0, 29.0)                          # la mer : pas de papier entre ces deux lignes
ROUE = (0.0, 16.0, 12.2)                     # la roue des saisons : un trou rond
CASES = [("jaune", "soleil", -9.0, 4.4), ("bleu", "poisson", -8.0, 10.4), ("vert", "arbre", -2.5, 13.9), ("rouge", "maison", 3.2, 15.9), ("violet", "nuage", 8.8, 13.9)]
H_CASE = (2.1, 4.2, 6.3, 8.4, 10.5)


def banc_papier(c="f7ecd6", c2="e2564a"):
    """Une bande de papier pliée quatre fois : un pied, le siège, le dossier."""
    f = chemin_plat([(0.24, 0.0), (0.20, 0.47), (-0.24, 0.47), (-0.40, 1.02)], 0.026)
    p = chemin_plat([(-0.24, 0.47), (-0.16, 0.0)], 0.026)
    lar = lambda g, l: (lambda q: np.maximum(g(q), np.abs(q[:, 0]) - l))
    r = lar(chemin_plat([(0.222, 0.502), (-0.236, 0.502), (-0.372, 1.02)], 0.010), 0.30)                       # (un ruban, peint dessus)
    return [P_("uni", c, unir(lar(f, 0.92), lar(p, 0.92)), (-1.1, -0.1, -0.6), (1.1, 1.2, 0.45), 0.035, 700), P_("uni", c2, r, (-0.5, 0.4, -0.6), (0.5, 1.2, 0.4), 0.03, 400)], \
        [maille(boite((0, 0.24, -0.02), (0.92, 0.25, 0.25), 0.03), (-1.1, -0.1, -0.5), (1.1, 0.7, 0.4), 0.1, 90)]


def chemin_plat(pts, e):
    """Une bande vue de profil : une ligne brisée (z, y), épaisse de 2 e, sans fin sur les côtés."""
    def f(p):
        d = np.full(len(p), 9.0)
        q = p[:, [2, 1]]
        for a, b in zip(pts[:-1], pts[1:]):
            a, b = np.array(a), np.array(b)
            t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * (b - a), axis=1))
        return d - e
    return f


def dechire(u, w):
    """Le bord arraché de la sixième page (négatif : il reste du papier)."""
    return w - 27.5 - 0.22 * u - 1.1 * np.sin(u * 0.9 + 0.6) - 0.5 * np.sin(u * 2.3) - 0.22 * np.sin(u * 6.1 + w)


def forme_page(k):
    f = F[k]
    def d2(u, w):
        n = 0.10 * np.sin(u * 1.9 + k) * np.sin(w * 1.3) + 0.05 * np.sin(w * 4.1 + u * 3.3)
        d = np.maximum(np.abs(u) - f.lar + (n + 0.12 if k else 0), np.maximum(-w - 0.02, w - f.L - 0.02))
        if k == 2:
            d = np.maximum(d, np.minimum(w - TROU2[0], TROU2[1] - w) + 0.25 * np.sin(u * 1.1) + 0.12 * np.sin(u * 2.7 + 1))
        if k == 4:
            d = np.maximum(d, ROUE[2] - np.hypot(u - ROUE[0], w - ROUE[1]))
        if k == 6:
            d = np.maximum(d, dechire(u, w) * 0.8)
        return d
    return d2


ATLAS = 4096
def case_atlas(k):
    """Où la page k est dessinée dans l'image : coin haut gauche, pixels par mètre."""
    if k == 0:
        return 20, 3530, 27.0
    i = k - 1
    return 6 + (i % 3) * 1365, 6 + (i // 3) * 1760, 48.2


def uv_page(k, u, w):
    x0, y0, e = case_atlas(k)
    f = F[k]
    return np.column_stack([(x0 + (np.clip(u, -f.lar, f.lar) + f.lar) * e) / ATLAS, (y0 + (f.L - np.clip(w, 0, f.L)) * e) / ATLAS])


def feuille(k):
    """La page elle-même (repère : x = u, z = -w)."""
    f, d2 = F[k], forme_page(k)
    e = 0.30 if k == 0 else 0.17
    def g(p):
        u, w = p[:, 0], -p[:, 2]
        return smax(d2(u, w), np.abs(p[:, 1] + e - f.Y(u, w)) - e, 0.09)
    v, n, t = maille(g, (-f.lar - 0.5, -1.3, -f.L - 0.4), (f.lar + 0.5, 0.9, 0.4), 0.17, 9000)
    haut = n[t][:, :, 1].min(1) > 0.35
    P = []
    for (m, tex) in ((haut, "sol_livre"), (~haut, "uni")):
        i, q = np.unique(t[m], return_inverse=True)
        P.append(Piece(tex, ("ffffff" if k in (0, 6) else "efe3c8") if tex != "uni" else ("8c2f2b" if k == 0 else CARTON), v[i], n[i], q.reshape(-1, 3), uv_page(k, v[i][:, 0], -v[i][:, 2])))
    return P, [(v, n, t)]


# ------------------------------------------------------------------------------------------------ le papier découpé
def decoupe(f2, lo, hi, c, motifs=(), e=0.13, pas=0.12, faces=1600, dur=True):
    """Une silhouette en carton, dessinée des deux côtés. motifs : (couleur, forme (x, y))."""
    corps = lambda p: smax(f2(p), np.abs(p[:, 2]) - e, 0.05)
    P = [P_("uni", c, corps, (lo[0], lo[1], -e - 0.15), (hi[0], hi[1], e + 0.15), pas, faces)]
    for j, (cm, g) in enumerate(motifs):
        q = e + 0.035 + 0.02 * j
        P.append(P_("uni", cm, lambda p, g=g, q=q: np.maximum(np.maximum(f2(p) + 0.07, g(p)), np.abs(p[:, 2]) - q), (lo[0], lo[1], -q - 0.13), (hi[0], hi[1], q + 0.13), pas, max(400, int(faces * 0.7))))
    return P, ([maille(corps, (lo[0], lo[1], -e - 0.3), (hi[0], hi[1], e + 0.3), max(pas * 1.7, 0.2), max(300, faces // 2))] if dur else [])


def disque2(x, y, r):
    return lambda p: np.hypot(p[:, 0] - x, p[:, 1] - y) - r


def rect2(x0, y0, x1, y1, r=0.15):
    def f(p):
        a, b = np.abs(p[:, 0] - (x0 + x1) / 2) - (x1 - x0) / 2 + r, np.abs(p[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2 + r
        return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r
    return f


def arche2(x, l, h, y0=-1.0):
    return lambda p: np.where(p[:, 1] > h - l / 2, np.hypot(p[:, 0] - x, p[:, 1] - h + l / 2) - l / 2, np.maximum(np.abs(p[:, 0] - x) - l / 2, y0 - p[:, 1]))


def sauf2(a, b):
    return lambda p: np.maximum(a(p), -b(p))


def tablette(x0, x1, y, prof=1.6, z0=0.0, c=OCRE):
    """Une étagère de carton, devant (z0 > 0) ou derrière un décor, avec ses équerres."""
    s = 1 if z0 >= 0 else -1
    zc = z0 + s * prof / 2
    A = solide("uni", c, boite(((x0 + x1) / 2, y - 0.13, zc), ((x1 - x0) / 2, 0.13, prof / 2), 0.07), (x0 - 0.2, y - 0.5, zc - prof / 2 - 0.2), (x1 + 0.2, y + 0.2, zc + prof / 2 + 0.2), 0.10, 500, 0.16)
    n = max(2, int((x1 - x0) / 2.6) + 1)
    eq = lambda p: np.min([np.maximum(np.abs(p[:, 0] - x) - 0.07, np.maximum((p[:, 2] - z0) * s * 0.7 + (y - 0.2 - p[:, 1]) * 0.7 - 0.75, np.maximum(p[:, 1] - y + 0.15, -(p[:, 2] - z0) * s))) for x in np.linspace(x0 + 0.4, x1 - 0.4, n)], 0)
    B = P_("uni", CARTON, eq, (x0, y - 1.4, min(z0, z0 + s * 1.3) - 0.1), (x1, y, max(z0, z0 + s * 1.3) + 0.1), 0.09, 160 * n)
    return [A[0], B], [A[1]]


def boite_pop(l=3.0, h=2.0, p=3.0, c=VERT, dessus=VERT2, points=PAPIER):
    """Une marche en papier plié : un cube aux coins ronds."""
    f = boite((0, h / 2 - 0.1, 0), (l / 2, h / 2 + 0.1, p / 2), 0.12)
    A = solide("uni", c, f, (-l / 2 - 0.2, -0.4, -p / 2 - 0.2), (l / 2 + 0.2, h + 0.2, p / 2 + 0.2), 0.13, 500, 0.24)
    T = P_("uni", dessus, boite((0, h - 0.02, 0), (l / 2 + 0.07, 0.10, p / 2 + 0.07), 0.06), (-l / 2 - 0.3, h - 0.3, -p / 2 - 0.3), (l / 2 + 0.3, h + 0.2, p / 2 + 0.3), 0.09, 400)
    ro = lambda q: np.maximum(np.minimum(np.abs(q[:, 0]) - l / 2 - 0.03, np.abs(q[:, 2]) - p / 2 - 0.03) * 0 + np.maximum(np.abs(q[:, 0]) - l / 2 - 0.03, np.abs(q[:, 2]) - p / 2 - 0.03), np.minimum(np.hypot((q[:, 0] + 0.5) % 1.0 - 0.5, (q[:, 1] + 0.1) % 1.0 - 0.5), 9) - 0.13)
    ro2 = lambda q: np.maximum(np.maximum(np.abs(q[:, 2]) - p / 2 - 0.03, np.abs(q[:, 0]) - l / 2 + 0.2), np.maximum(ro(q), np.maximum(q[:, 1] - h + 0.25, 0.2 - q[:, 1])))
    R = P_("uni", points, ro2, (-l / 2, 0, -p / 2 - 0.1), (l / 2, h, p / 2 + 0.1), 0.07, 900)
    return [A[0], T, R], [A[1]]


# --------------------------------------------------------------------- 1. la forêt
def rangee(graine=0, trou=0.0, l=13.5, haut=6.0, c="5f9a4c", clair="8fbf62", etage=None, fenetre=None, tronc="8a5a3a"):
    """Une haie d'arbres en carton, d'un bord à l'autre, percée d'une porte. etage : (x0, x1, y) ; fenetre : (x, y) pour passer à l'étage."""
    g = np.random.default_rng(graine)
    X = np.linspace(-l + 1.2, l - 1.2, 11) + g.uniform(-0.3, 0.3, 11)
    f = []
    cl = []
    for i, x in enumerate(X):
        h = haut * g.uniform(0.86, 1.22)
        if (i + graine) % 3 == 0:                            # un sapin
            f.append(lambda p, x=x, h=h: np.maximum(np.min([np.maximum((np.abs(p[:, 0] - x) - (h * a - p[:, 1]) * 0.52) * 0.86, h * b - p[:, 1]) for (a, b) in ((1.12, 0.62), (0.90, 0.36), (0.68, 0.10))], 0), -p[:, 1]))
            cl.append(lambda p, x=x, h=h: np.min([np.abs(p[:, 1] - h * b - 0.35 - 0.12 * np.cos((p[:, 0] - x) * 5)) - 0.09 + 9 * (np.abs(p[:, 0] - x) > (h * a - p[:, 1]) * 0.45) for (a, b) in ((1.12, 0.62), (0.90, 0.36))], 0))
        else:
            q = g.uniform(1.25, 1.7)
            f += [disque2(x, h - q, q), disque2(x - q * 0.7, h - q * 1.7, q * 0.8), disque2(x + q * 0.75, h - q * 1.6, q * 0.75)]
            cl.append(disque2(x - q * 0.25, h - q * 0.8, q * 0.52))
            cl.append(disque2(x + q * 0.7, h - q * 1.45, q * 0.34))
    feu = unir(*f)
    bas = lambda p: np.maximum(np.abs(p[:, 0]) - l, np.maximum(p[:, 1] - haut * 0.62, -p[:, 1] - 0.3))
    porte = arche2(trou, 3.4, 3.5)
    vide = porte if fenetre is None else unir(porte, arche2(fenetre[0], 2.8, fenetre[1] + 2.9, fenetre[1] - 0.02))
    f2 = sauf2(unir(feu, bas), vide)
    fut = lambda p: np.maximum(np.min([np.abs(p[:, 0] - x - 0.12 * np.sin(p[:, 1] * 2 + x)) - 0.17 for x in X], 0), p[:, 1] - haut * 0.50)
    bord = lambda p: np.abs(porte(p)) - 0.42
    P, S = decoupe(f2, (-l - 2.2, -0.4), (l + 2.2, haut * 1.45), c, [(tronc, fut), (clair, unir(*cl)), (OR, lambda p: np.maximum(bord(p), p[:, 1] - 4.2))], 0.15, 0.13, 3600)
    if etage:
        E = tablette(etage[0], etage[1], etage[2], 1.7, 0.1)
        P, S = P + E[0], S + E[1]
    return P, S


def hibou():
    """Un hibou de papier, qui garde le nid."""
    c2 = lambda p: fondre2(p, 0.25, disque2(0, 1.35, 0.95), disque2(0, 0.75, 1.0))
    f2 = unir(c2, lambda p: np.maximum((np.abs(np.abs(p[:, 0]) - 0.62) - (2.75 - p[:, 1]) * 0.45) * 0.9, 1.9 - p[:, 1]))
    yeux = lambda p: np.hypot(np.abs(p[:, 0]) - 0.38, p[:, 1] - 1.55)
    P, S = decoupe(f2, (-1.4, -0.4), (1.4, 3.0), "9b6b48", [("d9b083", disque2(0, 0.55, 0.68)), ("fbf4e2", lambda p: yeux(p) - 0.36), ("3b3357", lambda p: np.minimum(yeux(p) - 0.20, np.maximum(np.abs(p[:, 0]) * 1.4 + np.abs(p[:, 1] - 1.12) - 0.20, -1)))], 0.16, 0.06, 1500)
    nid = anneau((0, 0.12, 0.2), 1.35, 0.30)
    return P + [P_("bois", "b88a55", nid, (-1.9, -0.3, -1.6), (1.9, 0.6, 2.0), 0.09, 900)], S


def fondre2(p, k, *fs):
    d = fs[0](p)
    for f in fs[1:]:
        d = -smax(-d, -f(p), k)
    return d


# --------------------------------------------------------------------- 2. la mer
def vague(x0=-13.0, x1=3.0, graine=0, c=BLEU, bateau=None):
    """Une bande de vagues, qui glisse d'un bord à l'autre, et le bateau de papier qu'elle porte (son pont : y = 0.45)."""
    cr = lambda x: 0.55 * np.abs(np.sin((x + graine) * 0.85)) ** 0.8
    f2 = lambda p: np.maximum((p[:, 1] + 1.15 - cr(p[:, 0])) * 0.8, np.maximum(np.maximum(x0 - p[:, 0], p[:, 0] - x1), -7.0 - p[:, 1]))
    ecume = lambda p: np.abs(p[:, 1] + 1.42 - cr(p[:, 0])) - 0.11
    lig = lambda p: np.abs((p[:, 1] + 0.18 * np.sin(p[:, 0] * 1.7 + graine)) % 1.3 - 0.65) - 0.06 + 9 * (p[:, 1] > -2.2)
    P, S = decoupe(f2, (x0 - 0.3, -7.2), (x1 + 0.3, 0.3), c, [(PAPIER, ecume), ("a9cdef", lig)], 0.12, 0.14, 1800, False)
    if bateau is not None:
        b = bateau
        co = lambda p: smax(np.hypot(p[:, 0] / 2.1, p[:, 2] / 1.45) * 1.7 - 1.7 - 0.20 * np.clip(p[:, 1] - 0.4, -2, 0) * -1, np.maximum(p[:, 1] - 0.45, -1.7 - p[:, 1]), 0.10)
        A = solide("uni", PAPIER, co, (-2.5, -1.8, -1.9), (2.5, 0.7, 1.9), 0.11, 1100, 0.2)
        ourlet = P_("uni", ROUGE, lambda p: smax(np.abs(np.hypot(p[:, 0] / 2.1, p[:, 2] / 1.45) - 1.0) * 1.6 - 0.07, np.abs(p[:, 1] - 0.42) - 0.10, 0.05), (-2.5, 0.1, -1.9), (2.5, 0.7, 1.9), 0.07, 900)
        mat = P_("bois", "8a5a3a", boudin((-1.75, 0.2, 0), (-1.75, 3.5, 0), 0.07), (-2, 0, -0.3), (-1.5, 3.7, 0.3), 0.07, 120)
        voile = P_("uni", (OR, ROSE, VERT2, ROUGE)[graine % 4], lambda p: np.maximum(np.maximum(np.maximum(-1.68 - p[:, 0], (p[:, 0] + 1.68) * 0.86 + (p[:, 1] - 3.4) * 0.5), 1.9 - p[:, 1]), np.abs(p[:, 2]) - 0.05), (-1.9, 1.7, -0.2), (1.4, 3.6, 0.2), 0.08, 260)
        P += [q.place((b, 0, 0)) for q in (A[0], ourlet, mat, voile)]
        S.append((A[1][0] + V(b, 0, 0), A[1][1], A[1][2]))
    return P, S


def _baleine():
    corps = fondre(0.9, oeuf((0, -0.7, 0), (3.7, 3.3, 6.0)), oeuf((0, -0.9, -5.5), (1.9, 1.5, 3.4)))
    gueule = fondre(0.4, oeuf((0, -0.35, 4.6), (2.75, 1.45, 4.3)), boite((0, -0.30, 6.0), (2.5, 0.12, 2.2), 0.1))
    joint = lambda p: np.maximum(-0.30 - p[:, 1], 1.3 - p[:, 2] + 0.35 * np.clip(p[:, 1], 0, 3))
    return corps, gueule, joint


def baleine():
    corps, gueule, joint = _baleine()
    f = lambda p: smax(smax(corps(p), -gueule(p), 0.12), -joint(p) + 0.04, 0.06)
    lo, hi = (-4.2, -4.4, -9.2), (4.2, 3.0, 6.4)
    ventre = lambda p: p[:, 1] + 1.75 + 0.12 * np.sin(p[:, 0] * 5.5)
    P = [P_("uni", "5b8fd0", lambda p: np.maximum(f(p), -ventre(p)), lo, hi, 0.17, 5200), P_("uni", "f3ead6", lambda p: np.maximum(f(p) - 0.01, ventre(p)), lo, (4.2, -1.2, 6.4), 0.17, 2600)]
    S = [maille(f, lo, hi, 0.28, 3400)]
    q = unir(*[oeuf((s * 1.9, 0.9, -8.6), (2.1, 0.28, 1.1), rot(0, s * 24, s * 18)) for s in (-1, 1)], boudin((0, -0.8, -7.6), (0, 0.8, -8.5), 0.7, 0.4))
    A = solide("uni", "4a7cbd", q, (-4.4, -1.6, -10.4), (4.4, 2.4, -6.8), 0.13, 1300)
    nag = P_("uni", "4a7cbd", unir(*[oeuf((s * 4.2, -1.5, 0.4), (1.7, 0.22, 0.9), rot(0, s * 25, -s * 24)) for s in (-1, 1)]), (-6.4, -3.2, -1.2), (6.4, 0, 2), 0.12, 700)
    P += [A[0], nag, P_("uni", "e88a94", lambda p: smax(gueule(p) - 0.03, np.maximum(p[:, 1] + 0.98 + 0.08 * np.cos(p[:, 0] * 1.6), -1.75 - p[:, 1]), 0.08), (-2.9, -1.9, 0.6), (2.9, -0.6, 7), 0.13, 900)]
    S.append(A[1])
    S.append(maille(lambda p: smax(gueule(p) - 0.03, np.maximum(p[:, 1] + 0.98, -1.75 - p[:, 1]), 0.08), (-2.9, -2.0, 0.6), (2.9, -0.6, 7), 0.22, 500))
    yeux = [P_("uni", c, unir(*[oeuf((s * x, y, z), r, rot(0, s * 20, 0)) for s in (-1, 1)]), (-4.2, -0.6, -2), (4.2, 2.4, 2), 0.05, 420) for (c, x, y, z, r) in
            (("fdf8ee", 3.32, 0.55, 0.3, (0.30, 0.62, 0.50)), ("3b3357", 3.50, 0.50, 0.42, (0.24, 0.44, 0.34)), ("ffffff", 3.70, 0.68, 0.52, (0.09, 0.14, 0.12)))]
    joues = P_("uni", ROSE, unir(*[oeuf((s * 3.52, -0.35, 0.9), (0.16, 0.30, 0.45), rot(0, s * 12, 0)) for s in (-1, 1)]), (-4, -1, 0), (4, 0.3, 1.8), 0.06, 260)
    evt = P_("uni", "3f6da8", anneau((0, 2.55, -1.6), 0.62, 0.13), (-1, 2.2, -2.6), (1, 2.9, -0.6), 0.06, 300)
    return P + yeux + [joues, evt], S


def machoire():
    """Le haut de la gueule, posé sur sa charnière (x = 0, y = 1.6, z = 1.3)."""
    corps, gueule, joint = _baleine()
    d = V(0, 1.6, 1.3)
    f = lambda q: (lambda p: smax(smax(corps(p), -gueule(p), 0.12), joint(p) + 0.04, 0.06))(q + d)
    lo, hi = (-4.0, -2.2, -0.6), (4.0, 1.6, 5.4)
    P = [P_("uni", "5b8fd0", f, lo, hi, 0.15, 3000)]
    fan = P_("uni", "fbf2dc", lambda q: (lambda p: np.maximum(np.maximum(np.abs(oeuf((0, -0.35, 4.6), (2.75, 1.45, 4.3))(p)) - 0.14, np.maximum(p[:, 1] - 0.45, -0.34 - p[:, 1])), np.abs((np.arctan2(p[:, 0], p[:, 2] - 1.0) * 9 + 0.5) % 1 - 0.5) - 0.32 + 9 * (p[:, 2] < 2.2)))(q + d), lo, hi, 0.09, 1500)
    return P + [fan], [maille(f, lo, hi, 0.24, 1500)]


# --------------------------------------------------------------------- 3. le coloriage
def plateau(forme="soleil", h=2.1, r=1.75):
    """Une forme de carton sur son pied : le dessus est à la hauteur h."""
    ou = {"soleil": lambda a: r - 0.05 + 0.30 * np.abs(((a * 11 / 2 / math.pi) % 1) - 0.5) * 2 - 0.12, "poisson": lambda a: r + 0.14 * np.sin(a * 6), "arbre": lambda a: r - 0.12 + 0.26 * np.abs(np.cos(a * 4)),
          "maison": lambda a: np.minimum(r * 0.90 / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a)) + 1e-6), r * 1.16), "nuage": lambda a: r - 0.15 + 0.36 * np.abs(np.cos(a * 2.5)), "carton": lambda a: r + 0 * a}[forme]
    c, c2 = {"soleil": (OR, "f7d987"), "poisson": (BLEU, "a9cdef"), "arbre": (VERT, VERT2), "maison": (ROUGE, "ef8a72"), "nuage": (LILAS, "cdbbee"), "carton": (OCRE, CARTON)}[forme]
    f = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - ou(np.arctan2(p[:, 2], p[:, 0]))) * 0.85, np.abs(p[:, 1] - h + 0.17) - 0.17, 0.08)
    e = r * 1.35
    A = solide("uni", c, f, (-e, h - 0.6, -e), (e, h + 0.2, e), 0.09, 1200, 0.16)
    rond_ = P_("uni", c2, lambda p: np.maximum((np.hypot(p[:, 0], p[:, 2]) - ou(np.arctan2(p[:, 2], p[:, 0])) + 0.38) * 0.85, np.abs(p[:, 1] - h) - 0.025), (-e, h - 0.2, -e), (e, h + 0.2, e), 0.07, 700)
    l = lambda y: 0.40 + 0.75 * np.clip(y / h, 0, 1) ** 3 + 0.5 * np.exp(-np.maximum(y, 0) / 0.5)
    pied = lambda p: np.maximum(np.minimum(np.maximum(np.abs(p[:, 0]) - l(p[:, 1]), np.abs(p[:, 2]) - 0.09), np.maximum(np.abs(p[:, 2]) - l(p[:, 1]), np.abs(p[:, 0]) - 0.09)), np.maximum(p[:, 1] - h + 0.25, -0.2 - p[:, 1]))
    B = solide("uni", CARTON, pied, (-1.6, -0.3, -1.6), (1.6, h, 1.6), 0.10, 900, 0.2)
    P = [A[0], rond_, B[0]]
    if forme in ("soleil", "nuage"):                          # il sourit, ou il dort
        yeux = unir(*[boudin((s * 0.42, h + 0.03, -0.30), (s * 0.42, h + 0.03, -0.12 if forme == "soleil" else -0.28), 0.085) for s in (-1, 1)], chemin([(-0.38, h + 0.03, 0.30), (0, h + 0.03, 0.48), (0.38, h + 0.03, 0.30)], [0.05] * 3))
        P.append(P_("uni", "6b4a4a", yeux, (-0.8, h - 0.1, -0.6), (0.8, h + 0.2, 0.8), 0.04, 420))
    return P, [A[1], B[1]]


# --------------------------------------------------------------------- 4. la roue des saisons
def etage(r, a, y, q=1.4, c=OCRE, axe=2.5):
    """Une tablette ronde, tenue par l'axe de la roue."""
    x, z = r * math.sin(math.radians(a)), r * math.cos(math.radians(a))
    f = lambda p: smax(np.hypot(p[:, 0] - x, p[:, 2] - z) - q, np.abs(p[:, 1] - y + 0.14) - 0.14, 0.07)
    A = solide("uni", c, f, (x - q - 0.2, y - 0.5, z - q - 0.2), (x + q + 0.2, y + 0.2, z + q + 0.2), 0.09, 500, 0.15)
    B = P_("uni", CARTON, boudin((x, y - 0.3, z), (x * axe / r * 0.8, y - 1.3, z * axe / r * 0.8), 0.13), (min(x, 0) - 0.3, y - 1.6, min(z, 0) - 0.3), (max(x, 0) + 0.3, y, max(z, 0) + 0.3), 0.09, 220)
    return [A[0], B], [A[1]]


SAISONS = ("f3c3d2", "f4d36c", "e59a52", "d3e4f4")
def roue_basse():
    P, S = [], []
    R = 11.75
    for k in range(4):                                        # quatre quartiers
        a0 = k * 90
        q = lambda p, a0=a0: np.maximum(-(p[:, 0] * math.cos(math.radians(a0)) - p[:, 2] * math.sin(math.radians(a0))), -(p[:, 0] * -math.cos(math.radians(a0 + 90)) + p[:, 2] * math.sin(math.radians(a0 + 90))))
        f = lambda p, q=q: smax(np.maximum(np.hypot(p[:, 0], p[:, 2]) - R, q(p) + 0.03), np.abs(p[:, 1] + 0.2) - 0.2, 0.06)
        A = solide("uni", SAISONS[k], f, (-R - 0.3, -0.6, -R - 0.3), (R + 0.3, 0.2, R + 0.3), 0.16, 1500, 0.2)
        P.append(A[0]); S.append(A[1])
    for k in range(4):                                        # les cloisons, avec une porte et des dessins de saison
        a = k * 90
        mur = sauf2(lambda p: np.maximum((p[:, 1] - 3.3 - 0.35 * np.sin(p[:, 0] * 1.3 + k) - 0.35 * np.abs(np.sin(p[:, 0] * 2.1))) * 0.8, np.maximum(np.maximum(2.2 - p[:, 0], p[:, 0] - 11.4), -0.2 - p[:, 1])), arche2(6.4, 2.9, 2.9))
        g = np.random.default_rng(k)
        mo = unir(*[disque2(g.uniform(2.8, 11), g.uniform(0.4, 3.0), g.uniform(0.12, 0.30)) for _ in range(26)])
        Q, D = decoupe(mur, (2.0, -0.4), (11.7, 4.2), (VERT2, OCRE, "c9743c", "9fbfe4")[k], [((ROSE, "fbe9a0", ROUGE, "ffffff")[k], mo)], 0.13, 0.11, 1500)
        P += [z.place((0, 0, 0), ry(a - 90)) for z in Q]
        S += [(v @ ry(a - 90).T, n @ ry(a - 90).T, t) for (v, n, t) in D]
        for (r, da, h) in ((8.6, 12 if k == 0 else 30, 3.4), (9.6, 62, 2.6)):    # des arbres de la saison
            x, z = r * math.sin(math.radians(a + da)), r * math.cos(math.radians(a + da))
            f2 = lambda p, h=h: fondre2(p, 0.2, disque2(0, h - 0.8, 0.85), disque2(-0.55, h - 1.35, 0.62), disque2(0.55, h - 1.3, 0.62))
            t2 = rect2(-0.14, -0.2, 0.14, h - 0.8, 0.05)
            Q, D = decoupe(unir(f2, t2), (-1.4, -0.3), (1.4, h + 0.3), "8a5a3a", [(("f6a9c0", "7fb552", "dd6b35", "f4f8fd")[k], f2)], 0.10, 0.08, 700)
            P += [u.place((x, 0, z), ry(a + da)) for u in Q]
            S += [(v @ ry(a + da).T + V(x, 0, z), n @ ry(a + da).T, t) for (v, n, t) in D]
    f = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 2.5, np.maximum(p[:, 1] - 7.0, -0.2 - p[:, 1]), 0.1)
    A = solide("uni", PAPIER, f, (-2.8, -0.4, -2.8), (2.8, 7.2, 2.8), 0.17, 1200, 0.3)
    B = P_("uni", ROUGE, lambda p: np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 2]) - 2.55, np.abs(np.hypot(p[:, 0], p[:, 2]) - 2.5) - 0.06), np.abs((np.arctan2(p[:, 0], p[:, 2]) * 8 / 2 / math.pi + p[:, 1] * 0.16) % 1 - 0.5) - 0.16), (-2.8, 0.2, -2.8), (2.8, 6.9, 2.8), 0.12, 2200)
    P += [A[0], B]; S.append(A[1])
    x, z = 6.2 * math.sin(math.radians(28)), 6.2 * math.cos(math.radians(28))
    Q, D = boite_pop(2.8, 2.0, 2.8, ROSE, PAPIER, "ffffff")
    P += [u.place((x, 0, z), ry(28)) for u in Q]
    S += [(v @ ry(28).T + V(x, 0, z), n @ ry(28).T, t) for (v, n, t) in D]
    for (a, y) in ((66, 3.6), (122, 5.1), (178, 6.6)):
        Q, D = etage(3.9, a, y)
        P += Q; S += D
    return P, S


def roue_haute():
    f = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 2.2, np.maximum(p[:, 1] - 11.9, 7.08 - p[:, 1]), 0.1)
    A = solide("uni", BLEU, f, (-2.5, 6.8, -2.5), (2.5, 12.4, 2.5), 0.16, 1000, 0.3)
    T = solide("uni", OR, lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 2.55 - 0.14 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 12), np.abs(p[:, 1] - 11.8) - 0.2, 0.08), (-3, 11.4, -3), (3, 12.2, 3), 0.10, 1100, 0.18)
    et = P_("uni", PAPIER, lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - 2.2) - 0.05, np.hypot(((np.arctan2(p[:, 0], p[:, 2]) * 10 / 2 / math.pi) % 1 - 0.5) * 1.4, (p[:, 1] % 1.3) - 0.65) - 0.16), (-2.4, 7.2, -2.4), (2.4, 11.8, 2.4), 0.08, 1800)
    P, S = [A[0], T[0], et], [A[1], T[1]]
    for (a, y) in ((0, 8.5), (180, 8.5), (62, 10.25), (242, 10.25)):
        Q, D = etage(3.9, a, y, c=(LILAS, ROSE)[y > 9], axe=2.2)
        P += Q; S += D
    return P, S


# --------------------------------------------------------------------- 5. le dragon
def anneau_dragon(i=0, r=1.7):
    """Un anneau du corps, sur sa tige qui coulisse dans la page. Le dessus : y = 0."""
    c, c2 = ((ROUGE, "f0a24c"), ("e8763c", OR))[i % 2]
    f = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) * (0.94 + 0.05 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 8)) - r, np.abs(p[:, 1] + 0.38) - 0.38, 0.16)
    A = solide("uni", c, f, (-r - 0.4, -1.0, -r - 0.4), (r + 0.4, 0.2, r + 0.4), 0.10, 1000, 0.17)
    v = P_("uni", "f6e2b4", lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - r * 0.80, np.abs(p[:, 1] + 0.80) - 0.14, 0.06), (-r, -1.2, -r), (r, -0.5, r), 0.10, 400)
    ec = P_("uni", c2, lambda p: np.maximum(np.abs(p[:, 1] - 0.0) - 0.035, np.abs(np.hypot(p[:, 0], p[:, 2]) - r * 0.70) - 0.13), (-r, -0.2, -r), (r, 0.2, r), 0.07, 700)
    cr = P_("uni", VERT, unir(*[lambda p, s=s: np.maximum(np.abs(p[:, 0] - s * (r + 0.02)) - 0.06, (np.abs(p[:, 2]) * 1.1 + (p[:, 1] + 0.1) * 0.7) * 0.8 - 0.42 + 9 * (p[:, 1] < -0.75)) for s in (-1, 1)]), (-r - 0.3, -0.8, -0.8), (r + 0.3, 0.8, 0.8), 0.07, 320)
    tige = P_("uni", CARTON, boite((0, -7.0, 0), (0.5, 6.4, 0.09), 0.04), (-0.7, -13.6, -0.3), (0.7, -0.5, 0.3), 0.12, 160)
    return [A[0], v, ec, cr, tige], [A[1], maille(boite((0, -7.0, 0), (0.5, 6.2, 0.14), 0.05), (-0.8, -13.4, -0.5), (0.8, -0.6, 0.5), 0.25, 60)]


def tete_dragon():
    """Le dragon : la tête (dessus plat, y = 11.6), son cou, et l'écharpe qu'on lui a offerte. Il regarde vers +z."""
    cou = chemin([(0, -0.5, -2.2), (0, 3.0, -2.6), (0, 6.5, -1.6), (0, 9.0, -0.4)], [2.0, 1.7, 1.5, 1.5])
    crane = fondre(0.7, oeuf((0, 9.9, 0.2), (2.45, 2.4, 2.4)), oeuf((0, 9.1, 2.6), (1.7, 1.15, 2.0)))
    f = lambda p: smax(fondre(0.6, cou, crane)(p), p[:, 1] - 11.6, 0.2)
    gueule = lambda p: np.maximum(np.abs(p[:, 1] - 8.75 - 0.10 * np.abs(p[:, 0])) - 0.07, 1.6 - p[:, 2])
    lo, hi = (-2.8, -0.6, -4.8), (2.8, 11.9, 5.0)
    P = [P_("uni", ROUGE, lambda p: np.maximum(f(p), -gueule(p)), lo, hi, 0.16, 5200)]
    S = [maille(f, lo, hi, 0.28, 2600)] + [maille(chemin([(q * 1.5, 11.0, -0.9), (q * 2.1, 12.4, -1.5), (q * 1.9, 13.4, -2.3)], [0.42, 0.32, 0.18]), (min(q, q * 2.8), 10.4, -3.0), (max(q, q * 2.8), 13.9, -0.2), 0.2, 140) for q in (-1.0, 1.0)]
    P.append(P_("uni", "f6e2b4", lambda p: smax(f(p) - 0.05, np.maximum(np.abs(p[:, 0]) - 1.0, np.maximum(p[:, 1] - 8.2, -(p[:, 2] + 2.3 - p[:, 1] * 0.10))), 0.1), (-1.2, 0, -3), (1.2, 8.6, 5), 0.13, 1600))
    P.append(P_("uni", "f7ecd0", unir(*[chemin([(s * 1.5, 11.0, -0.9), (s * 2.1, 12.4, -1.5), (s * 1.9, 13.6, -2.4)], [0.42, 0.30, 0.10]) for s in (-1, 1)], *[lambda p, x=x: np.maximum((np.hypot(p[:, 0] - x, p[:, 2] - 4.2 + 0.25 * abs(x)) - (p[:, 1] - 8.2) * 0.5) * 0.8, p[:, 1] - 8.72) for x in (-0.9, 0.9)]), (-2.6, 8.0, -3), (2.6, 13.9, 5), 0.09, 1300))
    P.append(P_("uni", VERT, unir(*[lambda p, y=y, z=z: np.maximum(np.abs(p[:, 0]) - 0.10, np.abs(p[:, 1] - y) * 0.8 + np.abs(p[:, 2] - z) * 0.6 - 0.75) for (y, z) in ((9.4, -2.2), (7.8, -3.0), (6.0, -3.6), (4.2, -4.2), (2.4, -4.5))]), (-0.4, 1, -6), (0.4, 11, -0.8), 0.09, 700))
    for (c, x, y, z, r) in (("fdf8ee", 1.45, 10.35, 1.75, (0.62, 0.72, 0.42)), ("3b3357", 1.50, 10.30, 2.06, (0.38, 0.48, 0.24)), ("ffffff", 1.38, 10.52, 2.26, (0.13, 0.16, 0.08))):
        P.append(P_("uni", c, unir(*[oeuf((s * x, y, z), r, rot(0, s * 26, 0)) for s in (-1, 1)]), (-2.5, 9, 0.8), (2.5, 11.4, 3), 0.06, 460))
    P.append(P_("uni", "7a2f35", unir(*[oeuf((s * 0.55, 9.75, 4.25), (0.17, 0.15, 0.2)) for s in (-1, 1)]), (-1, 9.3, 3.8), (1, 10.1, 4.7), 0.05, 200))
    P.append(P_("uni", ROSE, unir(*[oeuf((s * 1.75, 9.35, 2.1), (0.35, 0.30, 0.35)) for s in (-1, 1)]), (-2.4, 8.8, 1.4), (2.4, 9.9, 2.8), 0.07, 260))
    ech = unir(anneau((0, 6.3, -1.7), 1.72, 0.42, rot(-14, 0, 0)), boite((1.0, 4.9, 0.25), (0.42, 1.35, 0.14), 0.1, rot(-10, 0, 8)))
    P.append(P_("uni", SARCELLE, ech, (-2.6, 3.3, -4.2), (2.6, 7.4, 1.4), 0.10, 1500))
    P.append(P_("uni", PAPIER, lambda p: np.maximum(ech(p) - 0.03, np.abs((np.arctan2(p[:, 0], p[:, 2] + 1.7) * 10 / 2 / math.pi + (p[:, 1] < 5.6) * p[:, 1] * 0.9) % 1 - 0.5) - 0.14), (-2.6, 3.3, -4.2), (2.6, 7.4, 1.4), 0.09, 1500))
    return P, S


# --------------------------------------------------------------------- 6. la ville sans nom
BLANC, TRAIT = "f7f3ea", "b9bfd0"
def rue_blanche(l=9.0, graine=0, n=3):
    """Des façades sans couleur, découpées d'un seul tenant."""
    g = np.random.default_rng(graine)
    f, m = [], []
    x = -l / 2
    L = g.uniform(0.8, 1.2, n)
    L *= l / L.sum()
    for i in range(n):
        h, w = g.uniform(3.2, 5.2), L[i]
        c = x + w / 2
        f += [rect2(x, -0.4, x + w, h, 0.06), (lambda p, c=c, w=w, h=h: np.maximum((np.abs(p[:, 0] - c) * 0.95 + p[:, 1] - h - w * 0.52) * 0.72, h - 0.2 - p[:, 1]))]
        for y in np.arange(1.9, h - 0.4, 1.5):
            m += [sauf2(rect2(c + s * w * 0.24 - 0.36, y - 0.42, c + s * w * 0.24 + 0.36, y + 0.42, 0.1), rect2(c + s * w * 0.24 - 0.26, y - 0.32, c + s * w * 0.24 + 0.26, y + 0.32, 0.06)) for s in (-1, 1)]
        m.append(sauf2(arche2(c, 1.1, 1.5, -0.3), arche2(c, 0.9, 1.4, -0.3)))
        m.append(lambda p, c=c, w=w, h=h: np.abs((np.abs(p[:, 0] - c) * 0.95 + p[:, 1] - h - w * 0.52) * 0.72 + 0.32) - 0.05 + 9 * (p[:, 1] < h))
        x += w
    P, S = decoupe(unir(*f), (-l / 2 - 0.3, -0.5), (l / 2 + 0.3, 8.6), BLANC, [(TRAIT, unir(*m))], 0.14, 0.08, 2600)
    return P, S


def maison_blanche(l=4.2, p=3.6, h=3.0, graine=0):
    """Une maison en papier plié, sans couleur ; son toit est plat (y = h)."""
    Q, D = boite_pop(l, h, p, BLANC, "eeebe4", BLANC)
    g = np.random.default_rng(graine)
    m = unir(*[sauf2(rect2(x - 0.42, 1.1, x + 0.42, 2.1, 0.1), unir(rect2(x - 0.32, 1.2, x - 0.04, 2.0, 0.05), rect2(x + 0.04, 1.2, x + 0.32, 2.0, 0.05))) for x in (-l * 0.27, l * 0.27)], sauf2(arche2(0, 1.0, 2.0, 0), arche2(0, 0.84, 1.9, 0)))
    R = P_("uni", TRAIT, lambda q: np.maximum(m(q), np.abs(np.abs(q[:, 2]) - p / 2) - 0.05), (-l / 2, -0.1, -p / 2 - 0.15), (l / 2, h, p / 2 + 0.15), 0.06, 1500)
    che = P_("uni", BLANC, boite((l * 0.30, h + 0.5, -p * 0.25), (0.28, 0.7, 0.28), 0.06), (0, h - 0.3, -p), (l, h + 1.4, 0), 0.08, 160)
    return [Q[0], Q[1], R, che], D


PENTE = 0.115
def axe_tour(y):
    return PENTE * y


def tour_blanche(h=14.0):
    """La tour penchée, en papier. La terrasse est à la hauteur h."""
    R = lambda y: 2.75 - 0.045 * y
    def droit(p):
        q = p.copy()
        q[:, 0] = p[:, 0] - axe_tour(p[:, 1])
        return q
    f = lambda p: (lambda q: smax((np.hypot(q[:, 0], q[:, 2]) - R(q[:, 1])) * 0.95, np.maximum(q[:, 1] - h, -0.4 - q[:, 1]), 0.10))(droit(p))
    lo, hi = (-3.4, -0.5, -3.4), (5.4, h + 0.6, 3.4)
    A = solide("uni", BLANC, f, lo, hi, 0.17, 2600, 0.3)
    te = solide("uni", BLANC, lambda p: (lambda q: smax(np.hypot(q[:, 0], q[:, 2]) - 2.95, np.abs(q[:, 1] - h + 0.18) - 0.18, 0.07))(droit(p)), (-2.2, h - 0.7, -3.4), (5.4, h + 0.3, 3.4), 0.11, 900, 0.18)
    def dess(p):
        q = droit(p)
        a = np.arctan2(q[:, 0], q[:, 2])
        an = np.min([np.abs(q[:, 1] - y) for y in (0.5, 3.4, 6.8, 10.2)], 0) - 0.07
        fe = np.min([np.abs(np.hypot(((a * 5 / 2 / math.pi) % 1 - 0.5) * 3.2, (q[:, 1] - y) * 0.75) - 0.42) - 0.05 for y in (2.1, 5.2, 8.6, 12.0)], 0)
        return np.maximum(np.minimum(an, fe), np.abs(np.hypot(q[:, 0], q[:, 2]) - R(q[:, 1])) - 0.05)
    B = P_("uni", TRAIT, dess, lo, hi, 0.08, 5200)
    return [A[0], te[0], B], [A[1], te[1]]


def etage_tour(ang=0, c="eeebe4", bras=1.9):
    """Une tablette de la tour, à sa place (sans l'axe) : le dessus est en y = 0."""
    A = solide("uni", c, lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - 1.35, np.abs(p[:, 1] + 0.14) - 0.14, 0.07), (-1.6, -0.5, -1.6), (1.6, 0.2, 1.6), 0.09, 500, 0.15)
    x, z = -math.sin(math.radians(ang)), -math.cos(math.radians(ang))
    B = P_("uni", CARTON, boudin((0, -0.25, 0), (x * bras, -1.1, z * bras), 0.12), (-3.2, -1.4, -3.2), (3.2, 0, 3.2), 0.09, 200)
    return [A[0], B], [A[1]]


def lambeau(r=2.4, graine=0):
    """Un morceau de page arraché."""
    g = np.random.default_rng(graine)
    a, b, c = g.uniform(0, 6, 3)
    rr = lambda t: r * (1 + 0.10 * np.sin(t * 3 + a) + 0.06 * np.sin(t * 7 + b) + 0.03 * np.sin(t * 17 + c))
    f = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - rr(np.arctan2(p[:, 0], p[:, 2]))) * 0.8, np.abs(p[:, 1] + 0.12 - 0.05 * np.sin(p[:, 0] * 0.9 + a)) - 0.12, 0.05)
    e = r * 1.3
    A = solide("uni", PAPIER, f, (-e, -0.6, -e), (e, 0.3, e), 0.10, 1300, 0.18)
    lig = P_("uni", "8d8aa8", lambda p: np.maximum(np.abs(p[:, 1] - 0.05 * np.sin(p[:, 0] * 0.9 + a)) - 0.03, np.maximum(np.hypot(p[:, 0], p[:, 2]) - r * 0.72, np.abs((p[:, 2] + 0.10 * np.sin(p[:, 0] * 5)) % 0.8 - 0.4) - 0.05)), (-r, -0.2, -r), (r, 0.3, r), 0.06, 900)
    return [A[0], lig], [A[1]]


# --------------------------------------------------------------------- sur la mer d'encre : la table de travail
def encrier(r=9.0, h=11.0):
    f = smax_(tour([(-9, r * 0.95), (-8, r), (h * 0.55, r), (h * 0.72, r * 0.72), (h * 0.80, r * 0.45), (h, r * 0.45), (h + 0.8, r * 0.52), (h + 1.6, r * 0.50)]), 0)
    e = r + 1
    P = [P_("verre", "3a56a0", f, (-e, -9, -e), (e, h + 2, e), 0.5, 2600), P_("uni", "f4e9cc", lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.12, np.maximum(np.abs(p[:, 1] - 1.0) - 2.6, np.abs(np.arctan2(p[:, 0], p[:, 2])) - 0.55)), (-e, -2, 0), (e, 4, e), 0.3, 700)]
    return P, []


def smax_(f, k):
    return f


def plume_oie(h=26.0):
    tige = chemin([(0, -8, 0), (0.6, h * 0.4, 0), (3.4, h, 0)], [0.32, 0.36, 0.12])
    barbe = lambda p: np.maximum(np.abs(p[:, 2]) - 0.10, np.abs(p[:, 0] - 0.6 - (np.clip(p[:, 1] / h, 0, 1) ** 2) * 2.8 + 0.6) - 2.6 * np.sin(np.clip((p[:, 1] / h - 0.28) / 0.74, 0, 1) * math.pi) ** 0.6 - 0.15 * np.sin(p[:, 1] * 3))
    return [P_("uni", "f6e9c8", tige, (-1, -8, -0.6), (4.5, h + 0.5, 0.6), 0.25, 700), P_("uni", "efe0f4", barbe, (-3.6, h * 0.24, -0.4), (6.6, h * 1.02, 0.4), 0.24, 1500)], []


def crayon_long(l=30.0, c=ROUGE, r=1.1):
    hx = lambda p: np.max([np.abs(p[:, 1] * math.cos(a) + p[:, 2] * math.sin(a)) for a in (0, math.pi / 3, 2 * math.pi / 3)], 0)
    f = lambda p: np.maximum(hx(p) - r, np.maximum(-p[:, 0], p[:, 0] - l))
    co = lambda p: np.maximum(np.hypot(p[:, 1], p[:, 2]) - (l + 4.4 - p[:, 0]) * r * 0.225, l - 0.1 - p[:, 0])
    return [P_("uni", c, f, (-0.4, -1.5, -1.5), (l + 0.4, 1.5, 1.5), 0.25, 700), P_("bois", "ecc794", lambda p: np.maximum(co(p), p[:, 0] - l - 3.0), (l - 0.5, -1.5, -1.5), (l + 3.4, 1.5, 1.5), 0.2, 400),
            P_("uni", c, lambda p: np.maximum(co(p), l + 3.0 - p[:, 0]), (l + 2.5, -0.8, -0.8), (l + 4.6, 0.8, 0.8), 0.12, 200), P_("uni", "f3c0c8", lambda p: np.maximum(hx(p) - r * 1.02, np.abs(p[:, 0] + 0.8) - 0.9), (-2, -1.6, -1.6), (0.4, 1.6, 1.6), 0.2, 300)], []


def livres_table(graine=0):
    g = np.random.default_rng(graine)
    P, y = [], -7.0
    for i in range(5):
        l, h, p, c = g.uniform(11, 15), g.uniform(2.2, 3.4), g.uniform(8, 10.5), ("a8463c", "3f7f86", "d6a23e", "5a5a92", "6b8f4e")[(i + graine) % 5]
        a = ry(g.uniform(-16, 16))
        dos = lambda q: np.maximum(boite((0, h / 2, 0), (l, h / 2, p), 0.3)(q), -boite((1.2, h / 2, 0), (l, h / 2 - 0.35, p + 1), 0.05)(q))
        P += [P_("uni", c, dos, (-l - 0.5, -0.3, -p - 0.5), (l + 0.5, h + 0.3, p + 0.5), 0.35, 1100).place((0, y, 0), a), P_("uni", "f3e6c8", boite((0.4, h / 2, 0), (l - 0.7, h / 2 - 0.3, p - 0.35), 0.1), (-l, 0, -p), (l, h, p), 0.45, 260).place((0, y, 0), a)]
        y += h
    return P, []


def tasse(r=6.0, h=9.0):
    f = lambda p: smax(tour([(-9, r * 0.7), (-6, r * 0.8), (h, r)])(p), -tour([(-7, r * 0.6), (h + 1, r * 0.92)])(p), 0.2)
    an = anneau((r * 1.05, h * 0.45, 0), 2.6, 0.55, rot(90, 0, 0), (1, 1, 1))
    pin = [P_("bois", c, boudin((x, 0, z), (x * 2.0, 21 + k, z * 2.0), 0.35), (min(x, 2 * x) - 1, 0, min(z, 2 * z) - 1), (max(x, 2 * x) + 1, 24 + k, max(z, 2 * z) + 1), 0.25, 260) for k, (x, z, c) in enumerate(((-2.4, 1.0, "b4683c"), (1.8, 2.0, "3f7f86"), (0.6, -2.6, "d6a23e")))]
    pol_ = [P_("uni", c, oeuf((x * 2.0 + x * 0.12, 22.6 + k, z * 2.0 + z * 0.12), (0.8, 2.1, 0.8)), (2.1 * x - 1.2, 19.5 + k, 2.1 * z - 1.2), (2.1 * x + 1.2, 25.5 + k, 2.1 * z + 1.2), 0.2, 260) for k, (x, z, c) in enumerate(((-2.4, 1.0, ROUGE), (1.8, 2.0, BLEU), (0.6, -2.6, VERT)))]
    return [P_("uni", "f4efe4", f, (-r - 1, -9, -r - 1), (r + 1, h + 0.5, r + 1), 0.35, 2200), P_("uni", "f4efe4", an, (r * 0.4, h * 0.45 - 4, -1), (r * 1.05 + 4, h * 0.45 + 4, 1), 0.25, 700),
            P_("uni", BLEU, lambda p: np.maximum(np.abs(tour([(-9, r * 0.7), (-6, r * 0.8), (h, r)])(p)) - 0.12, np.abs(p[:, 1] - h * 0.72) - 0.5), (-r - 1, h * 0.5, -r - 1), (r + 1, h, r + 1), 0.25, 900)] + pin + pol_, []


# ------------------------------------------------------------------------------------------------ le dessin des pages
TEXTES = {1: ["Il était une fois", "une forêt si épaisse", "que personne n'en", "voyait le bout."], 2: ["Derrière la forêt,", "il y avait la mer."], 3: ["Sur l'autre rive, il n'y avait rien.", "Alors quelqu'un dessina une ville."],
          4: ["La ville grandit."], 5: ["Un dragon vint. On lui offrit", "une écharpe, et il resta."], 6: ["Et la ville", "s'appelait..."]}


def dessiner():
    from PIL import Image, ImageDraw, ImageFont
    from scipy.ndimage import gaussian_filter
    pol = lambda t, n="patrick-hand-latin-400-normal": ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "polices", n + ".woff2"), t)
    hexa = lambda c: tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    atlas = Image.new("RGB", (ATLAS, ATLAS), hexa(PAPIER))
    rng = np.random.default_rng(12)
    INK, PALE = hexa("4b4a6e"), hexa("b9a88a")
    for k in range(7):
        f = F[k]
        x0, y0, e = case_atlas(k)
        W, H = int(2 * f.lar * e), int(f.L * e)
        s = 2                                                 # dessiné deux fois plus grand, puis réduit
        im = Image.new("RGB", (W * s, H * s), hexa("a83a32" if k == 0 else PAPIER))
        d = ImageDraw.Draw(im)
        E = e * s
        X = lambda u, w: ((u + f.lar) * E, (f.L - w) * E)
        def trait(pts, c=INK, l=0.09, ferme=False):
            q = [X(*p) for p in pts]
            d.line(q + q[:1] if ferme else q, fill=c, width=max(1, int(l * E)), joint="curve")
        def tache(pts, c):
            d.polygon([X(*p) for p in pts], fill=c)
        def rond(u, w, r, c=None, bord=None, l=0.08):
            a, b = X(u - r, w + r), X(u + r, w - r)
            d.ellipse([a, b], fill=c, outline=bord, width=int(l * E))
        def mot(t, u, w, taille, c=INK, police="patrick-hand-latin-400-normal", ancre="mm"):
            d.text(X(u, w), t, font=pol(int(taille * E), police), fill=c, anchor=ancre)
        cercle = lambda u, w, r, n=60, a0=0, a1=2 * math.pi, on=0.0, m=0: [(u + (r + on * math.sin(m * a)) * math.cos(a), w + (r + on * math.sin(m * a)) * math.sin(a)) for a in np.linspace(a0, a1, n)]
        if k == 0:                                            # la couverture : cuir rouge et or
            or_ = hexa("e9b949")
            for m, l in ((0.9, 0.18), (1.35, 0.07)):
                trait([(-f.lar + m, m), (f.lar - m, m), (f.lar - m, f.L - m), (-f.lar + m, f.L - m)], or_, l, True)
            for (su, sw) in ((-1, 0), (1, 0), (-1, 1), (1, 1)):
                cu, cw = su * (f.lar - 2.6), 2.6 if sw == 0 else f.L - 2.6
                rond(cu, cw, 0.8, None, or_, 0.12)
                rond(cu, cw, 0.3, or_)
            mot("Il était une fois", 0, 13.0, 2.2, or_, "grandstander-latin-700-normal")
            mot("une ville", 0, 10.8, 1.9, or_, "grandstander-latin-700-normal")
            mot("de Garance", 0, 3.2, 1.2, or_)
            for a in np.arange(14) * 2 * math.pi / 14:
                trait([(1.0 * math.cos(a), 7.2 + 1.0 * math.sin(a)), (1.7 * math.cos(a), 7.2 + 1.7 * math.sin(a))], or_, 0.13)
            rond(0, 7.2, 0.8, or_)
        else:
            fr = hexa(("7a9a5a", "5c8cc0", "c78a3a", "b0705a", "b6493a", "9a9cb4")[k - 1])
            for m, l in ((0.75, 0.13), (1.12, 0.05)):         # le cadre
                trait([(-f.lar + m, m + 0.6), (f.lar - m, m + 0.6), (f.lar - m, f.L - m - 0.6), (-f.lar + m, f.L - m - 0.6)], fr, l, True)
            for (su, w) in ((-1, 1.35), (1, 1.35), (-1, f.L - 1.35), (1, f.L - 1.35)):
                t = np.linspace(0, 4.6 * math.pi, 70)
                sw = 1 if w < 5 else -1
                trait([(su * (f.lar - 1.9 - 0.07 * a * math.cos(a) * 1.2), w + sw * (1.0 + 0.07 * a * math.sin(a) * 1.2)) for a in t], fr, 0.07)
        gris = hexa("d8c7a4")
        if k == 1:
            for i, t in enumerate(TEXTES[1]):
                mot(t, 2.0, 4.6 - i * 1.15, 1.25)
            chem = [(0, 0), (-3, 3), (-9, 6), (-6, 9.5), (2, 10.5), (7, 13), (3, 16), (-5, 19.5), (-1, 23), (6, 24), (9, 26), (4, 29), (0, 32)]
            q = np.array([np.interp(np.linspace(0, len(chem) - 1, 90), range(len(chem)), [c[i] for c in chem]) for i in (0, 1)]).T
            q[:, 0] = gaussian_filter(q[:, 0], 3); q[:, 1] = gaussian_filter(q[:, 1], 3)
            for i in range(0, 89, 2):
                trait([q[i], q[i + 1]], hexa("c9683a"), 0.22)
            for _ in range(150):
                u, w, a = rng.uniform(-12.5, 12.5), rng.uniform(7, 31), rng.uniform(0, 6.3)
                c = hexa(("bcd29a", "d9c98a", "e3b48c")[rng.integers(3)])
                l = rng.uniform(0.25, 0.5)
                tache([(u + l * math.cos(a), w + l * math.sin(a)), (u + 0.45 * l * math.cos(a + 1.6), w + 0.45 * l * math.sin(a + 1.6)), (u - l * math.cos(a), w - l * math.sin(a)), (u + 0.45 * l * math.cos(a - 1.6), w + 0.45 * l * math.sin(a - 1.6))], c)
        if k == 2:
            for i, t in enumerate(TEXTES[2]):
                mot(t, 0, 4.0 - i * 1.5, 1.6)
            mot("Et dans la mer, une baleine qui boudait.", 0, 31.6, 1.25)
            for j in range(3):
                for w0 in (5.2 + j * 0.35, 33.4 + j * 0.45):
                    trait([(u, w0 + 0.18 * math.sin(u * 2 + j)) for u in np.linspace(-12.5, 12.5, 90)], hexa(("6fa6dc", "93bfe6", "b9d6ef")[j]), 0.10)
        if k == 3:
            mot(TEXTES[3][0], 1.2, 28.6, 1.15)
            mot(TEXTES[3][1], 1.2, 27.1, 1.15)
            mot("Mais elle n'avait qu'un crayon.", 1.2, 25.6, 1.15)
            for (n, (c, forme, u, w)) in enumerate(CASES):    # les cinq dessins à colorier
                w1 = w + 1.5
                if forme == "soleil":
                    trait(cercle(u, w1, 2.1), ferme=True)
                    for a in np.arange(12) * math.pi / 6:
                        trait([(u + 2.5 * math.cos(a), w1 + 2.5 * math.sin(a)), (u + 3.2 * math.cos(a), w1 + 3.2 * math.sin(a))])
                elif forme == "poisson":
                    trait([(u + 2.6 * math.cos(a), w1 + 1.7 * math.sin(a)) for a in np.linspace(0, 6.283, 60)], ferme=True)
                    trait([(u + 2.5, w1), (u + 4.0, w1 + 1.4), (u + 3.6, w1), (u + 4.0, w1 - 1.4), (u + 2.5, w1)])
                    rond(u - 1.5, w1 + 0.5, 0.2, INK)
                elif forme == "arbre":
                    trait(cercle(u, w1 + 0.7, 2.2, 90, on=0.26, m=8), ferme=True)
                    trait([(u - 0.4, w1 - 1.4), (u - 0.5, w1 - 3.2)]); trait([(u + 0.4, w1 - 1.4), (u + 0.5, w1 - 3.2)])
                elif forme == "maison":
                    trait([(u - 2.1, w1 - 2.2), (u - 2.1, w1 + 0.6), (u, w1 + 2.8), (u + 2.1, w1 + 0.6), (u + 2.1, w1 - 2.2)], ferme=True)
                    trait([(u - 2.5, w1 + 0.4), (u, w1 + 3.0), (u + 2.5, w1 + 0.4)], l=0.13)
                else:
                    trait([(u + (2.4 + 0.5 * abs(math.sin(a * 2.5))) * math.cos(a), w1 + (1.5 + 0.5 * abs(math.sin(a * 2.5))) * math.sin(a)) for a in np.linspace(0, 6.283, 90)], ferme=True)
                rond(u, w, 0.72, hexa("fffaf0"), INK, 0.07)
                mot(str(n + 1), u, w, 1.15, INK, "grandstander-latin-700-normal")
            for (u, w) in ((-9, 8), (-8, 14), (-2.5, 17.5), (3.2, 19.5), (8.8, 17.5)):   # où elles se dresseront : une fente
                trait([(u - 1.0, w), (u + 1.0, w)], gris, 0.12)
            trait([(-13, 1.9), (-6, 1.9)], fr, 0.05)
            for n, (c, _, _, _) in enumerate(CASES):          # la légende, à moitié effacée
                u = -4.6 + n * 2.3
                rond(u, 2.9, 0.55, hexa({"jaune": "f2c43c", "rouge": "e2584a"}[c]) if c in ("jaune", "rouge") else hexa("e9dcc0"), INK, 0.06)
                mot(str(n + 1), u, 4.0, 0.9, INK if c in ("jaune", "rouge") else hexa("cdbd9c"), "grandstander-latin-600-normal")
        if k == 4:
            mot(TEXTES[4][0], 0, 1.95, 1.3)
            for i in range(48):
                a = i * 2 * math.pi / 48
                l = 0.9 if i % 12 == 0 else 0.45
                trait([(12.55 * math.cos(a), 16 + 12.55 * math.sin(a)), ((12.55 + l) * math.cos(a), 16 + (12.55 + l) * math.sin(a))], fr, 0.09)
            mot("Un printemps, un été, un automne, un hiver.", 0, 30.1, 1.05)
        if k == 5:
            mot(TEXTES[5][0], 0.5, 3.6, 1.3)
            mot(TEXTES[5][1], 0.5, 2.0, 1.3)
            for i in range(26):                              # des pas de dragon
                a = i * 0.5
                u, w = 9 * math.sin(a * 0.7), 5 + i * 1.05
                for t in (-0.5, 0, 0.5):
                    rond(u + 0.5 * math.sin(t * 1.5), w + 0.5 * math.cos(t * 1.5), 0.16, gris)
                rond(u, w, 0.32, gris)
        if k == 6:
            mot(TEXTES[6][0], 0, 7.4, 2.2)
            mot(TEXTES[6][1], 0, 5.0, 2.2)
            for (u0, u1, w0, w1) in ((-12, 12, 10.2, 10.2), (-3.4, -3.4, 10.2, 27), (3.4, 3.4, 10.2, 27), (-12, -3.4, 16.4, 16.4), (3.4, 12, 17.4, 17.4), (-12, -3.4, 22.6, 22.6), (3.4, 12, 23.4, 23.4)):
                trait([(u0, w0), (u1, w1)], hexa("cfcad0"), 0.10)
            u, w = np.meshgrid(np.linspace(-f.lar, f.lar, W * s // 4), np.linspace(f.L, 0, H * s // 4))
            eff = np.clip(1 - np.abs(dechire(u, w)) / 2.6, 0, 1)
            blanc = Image.fromarray((eff * 255).astype(np.uint8)).resize(im.size)
            im.paste(Image.new("RGB", im.size, hexa("fffdf6")), (0, 0), blanc)
        im = im.resize((W, H), Image.LANCZOS)
        A = np.asarray(im, float)
        b = gaussian_filter(rng.normal(size=(H, W)), 34); b /= b.std()
        g = gaussian_filter(rng.normal(size=(H, W)), 1.1); g /= g.std()
        fib = gaussian_filter(rng.normal(size=(H, W)), (0.8, 7)); fib /= fib.std()
        yy, xx = np.mgrid[0:H, 0:W]
        bord = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / e
        A *= (1 + 0.012 * b + 0.010 * g + 0.012 * fib - (0.10 if k else 0.18) * np.exp(-bord / 0.9))[:, :, None]
        A *= np.array([1, 1, 1]) - (0.05 * np.exp(-bord / 2.0))[:, :, None] * np.array([0.3, 0.7, 1.6])
        atlas.paste(Image.fromarray(np.clip(A, 0, 255).astype(np.uint8)), (x0, y0))
    a = np.concatenate([np.asarray(atlas), np.full((ATLAS, ATLAS, 1), 255, np.uint8)], 2)
    Image.fromarray(a, "RGBA").save(os.path.join(TEXTURES, "b_sol_livre.webp"), quality=90, method=4, exact=True)
    print("pages dessinées")


# ------------------------------------------------------------------------------------------------ le livre
def livre():
    W = Pays("livre", 90.0, lambda x, z: 0.0 * x, lambda x, z: (9 + 0 * x,) * 3)
    W.O.append(dict(genre="pages", pos=[0, 0, 0], pages=[dict(k=f.k, pos=[f.x, 0, f.z], cap=f.a, L=f.L, lar=f.lar) for f in F[1:]]))

    def pose(k, f, u, w, y=0.0, a=0, delai=None, mobile=None, pop=None, mod="livre", dresse=True, **kw):
        x, z = F[k].mon(u, w)
        plus = dict(page=k, delai=round(0.05 * w + 0.02 * abs(u), 2) if delai is None else delai, cap=F[k].a, dresse=dresse) if k else {}
        if mobile:
            plus["mobile"] = mobile
        if pop:
            plus["pop"] = pop
        W.plan.append((mod, f, kw, x, z, (F[k].a + 180 + a) % 360, y, plus))

    def ob(k, genre, u, w, y=0.0, a=0, **kw):
        x, z = F[k].mon(u, w)
        if genre == "cocotte":
            kw["id"] = sum(o["genre"] == "cocotte" for o in W.O)
        if k:
            kw["si"] = "page_livre_%d" % k + ("&" + kw["si"] if "si" in kw else "")
        W.ob(genre, x, z, y=y, angle=(F[k].a + 180 + a) % 360, **kw)

    def pt(k, u, w, y):
        x, z = F[k].mon(u, w)
        return [round(x, 3), round(y, 3), round(z, 3)]

    def gouttes(k, pts, n, y=0.6):
        q = np.array(pts, float)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q[:, :2], axis=0).T))])
        for t in np.linspace(0, s[-1], n):
            ob(k, "goutte", np.interp(t, s, q[:, 0]), np.interp(t, s, q[:, 1]), y + (np.interp(t, s, q[:, 2]) if q.shape[1] > 2 else 0))

    for k in range(7):
        W.plan.append(("livre", "feuille", dict(k=k), F[k].x, F[k].z, (F[k].a + 180) % 360, 0.0, dict(page=k, panneau=1, cap=F[k].a) if k else {}))
    # --- la couverture
    ob(0, "sortie", 0, 1.6, vers="galerie")
    ob(0, "languette", 0, 17.0, 0.0, id=1)
    gouttes(0, [(-6, 6), (-9, 11), (-6, 16)], 5)
    gouttes(0, [(6, 6), (9, 11), (6, 16)], 5)
    # --- 1. la forêt
    pose(1, "rangee", 0, 7.0, graine=1, trou=-9.0, haut=5.4, c="7fb05a", clair="a9cf7c")
    pose(1, "rangee", 0, 13.5, graine=2, trou=7.0, haut=7.4, c="5f9a4c", clair="8fbf62", etage=(-6.0, 5.6, 6.0), fenetre=(-4.0, 6.0))
    pose(1, "rangee", 0, 20.0, graine=4, trou=-5.5, haut=8.2, c="4a8658", clair="78b07c", etage=(-6.5, 9.0, 6.5), fenetre=(7.2, 6.5))
    pose(1, "rangee", 0, 26.5, graine=5, trou=9.0, haut=9.4, c="3c7360", clair="6aa08a", etage=(-2.0, 9.6, 7.9))
    pose(1, "boite_pop", 11.4, 10.4, l=3.0, h=2.0, p=3.0, c=OCRE, dessus=OR)
    pose(1, "boite_pop", 7.8, 9.6, l=3.0, h=4.1, p=2.8, c=ROUGE, dessus="ef8a72")
    pose(1, "hibou", 0.0, 25.6, 7.9)
    ob(1, "eclat", 0.0, 25.2, 7.9 + 1.5, id=0, nom="Le nid du hibou")
    W.chemins["foret"] = [pt(1, 11.4, 10.4, 2.0), pt(1, 7.8, 9.6, 4.1), pt(1, 3.6, 12.5, 6.0), pt(1, -4.0, 12.6, 6.0), pt(1, -4.0, 19.0, 6.5), pt(1, 7.2, 19.0, 6.5), pt(1, 7.2, 25.5, 7.9), pt(1, 1.5, 25.5, 7.9)]
    W.chemins["foret_bas"] = [pt(1, u, w, 0) for (u, w) in ((0, 2.5), (-9, 5.2), (-9, 9), (2, 10.8), (7, 12), (7, 15.4), (-5.5, 18), (-5.5, 22), (9, 24.4), (9, 28.4), (0, 29.4))]
    ob(1, "perle", 11.6, 16.6, 0.9, id=0)
    ob(1, "perle", 8.6, 18.9, 7.4, id=1)
    gouttes(1, [(-9, 5.5), (-9, 9), (2, 10.8), (7, 12)], 9)
    gouttes(1, [(7, 15.6), (-5.5, 18), (-5.5, 22), (9, 24)], 9)
    gouttes(1, [(4, 12.5, 6.0), (-4, 12.5, 6.0)], 4)
    ob(1, "cocotte", 2.0, 16.8, 0.2)
    ob(1, "cocotte", 3.0, 23.2, 0.2)
    ob(1, "tache", -8.0, 23.4, 0.2)
    ob(1, "languette", 0, 30.0, id=2)
    # --- 2. la mer
    for i, w in enumerate((9.6, 14.8, 20.0, 25.2)):
        s = -1 if i % 2 else 1
        pose(2, "vague", 0, w, x0=-13.5, x1=1.8, graine=i, c=("7fb2e4", "6fa6dc", "5f98d2", "528ac6")[i], bateau=(-6.0, -4.5, -7.0, -5.0)[i], mobile=dict(type="va", vers=F[2].vec(3.6 * s, 0, 0), duree=(6.0, 7.0, 6.4, 7.6)[i], phase=0.17 * i))
        W.chemins.setdefault("bateaux", []).append(pt(2, (-6.0, -4.5, -7.0, -5.0)[i], w, 0.45))
        pose(2, "vague", 0, w + 2.5, x0=-13.8, x1=3.0, y=-0.9, graine=i + 5, c="9cc4ea", mobile=dict(type="va", vers=F[2].vec(-2.4 * s, 0, 0), duree=8.4, phase=0.3 * i))
    B = (8.4, 17.6)
    pose(2, "baleine", *B, -0.4)
    dz = 1.3
    pose(2, "machoire", B[0], B[1] - dz, -0.4 + 1.6, mobile=dict(type="charniere", id=2, angle=-34, vers=0, duree=18.0, garde=[pt(2, B[0], B[1] - 4.2, -0.6), 3.6]))
    pose(2, "lambeau", 8.4, 8.6, -0.7, r=1.9, graine=3)
    ob(2, "eclat", B[0], B[1] - 2.9, -0.4 - 0.95 + 1.35, id=1, nom="La baleine qui boudait")
    ob(2, "tirette", 8.4, 31.2, id=2)
    ob(2, "souffle", B[0], B[1] + 1.6, 2.1, r=1.3, h=8.0, force=15.0)
    ob(2, "perle", B[0], B[1] + 1.6, 10.4, id=2)
    ob(2, "perle", 12.4, 30.4, 0.9, id=3)
    W.chemins["baleine"] = [pt(2, 8.4, 8.6, -0.7), pt(2, 8.4, 13.6, -1.3)]
    gouttes(2, [(-6, 9.6), (-4.5, 14.8), (-7, 20), (-5, 25.2)], 4, 1.4)
    gouttes(2, [(-10, 31), (0, 33), (6, 31.4)], 6)
    ob(2, "cocotte", -6.0, 32.4, 0.2)
    ob(2, "languette", 0, 34.0, id=3)
    # --- 3. le coloriage
    P3 = [(-9.0, 8.0), (-8.0, 14.0), (-2.5, 17.5), (3.2, 19.5), (8.8, 17.5)]
    for i, ((c, forme, u, w), (pu, pw)) in enumerate(zip(CASES, P3)):
        ob(3, "case", u, w, id=i, couleur=c)
        pose(3, "plateau", pu, pw, forme=forme, h=H_CASE[i], pop="case_livre_%d" % i, delai=0.0)
        ob(3, "goutte", pu, pw, H_CASE[i] + 0.8, si="case_livre_%d" % i)
    pose(3, "plateau", 11.6, 12.2, forme="carton", h=11.6, r=1.6)
    ob(3, "eclat", 8.8, 17.5, H_CASE[4] + 1.35, id=2, nom="Le grand coloriage", condition="coloriage")
    W.chemins["coloriage"] = [pt(3, u, w, h) for ((u, w), h) in zip(P3, H_CASE)] + [pt(3, 11.6, 12.2, 11.6)]
    W.chemins["cases"] = [pt(3, u, w, 0) for (_, _, u, w) in CASES]
    ob(3, "languette", 11.6, 12.2, 11.6, id=4)
    pose(3, "plateau", -11.0, 26.5, forme="carton", h=5.6, r=1.3)
    ob(3, "perle", -11.0, 26.5, 6.6, id=4)
    ob(3, "cocotte", -7.4, 24.6, 0.2)
    ob(3, "tache", 5.0, 9.0, 0.2, encre="vert")
    gouttes(3, [(10, 4), (11.5, 9), (9, 22.5), (2, 24)], 8)
    # --- 4. la roue des saisons
    pose(4, "roue_basse", ROUE[0], ROUE[1], delai=0.5, mobile=dict(type="tour", vit=0.20))
    pose(4, "roue_haute", ROUE[0], ROUE[1], delai=0.8, mobile=dict(type="tour", vit=-0.26))
    ob(4, "eclat", ROUE[0], ROUE[1], 12.0 + 1.35, id=3, nom="Les quatre saisons")
    ob(4, "goutte", ROUE[0] + 4, ROUE[1], 9.5); ob(4, "goutte", ROUE[0] - 4, ROUE[1], 9.5); ob(4, "goutte", ROUE[0], ROUE[1] + 4, 11.2)
    for a in range(0, 360, 45):
        ob(4, "goutte", 9.4 * math.cos(math.radians(a)), 16 + 9.4 * math.sin(math.radians(a)), 0.7)
    ob(4, "perle", 12.6, 28.9, 0.9, id=5)
    ob(4, "languette", 0, 30.2, id=5)
    for i, (u, w, y) in enumerate(((18.6, 20.4, -1.7), (24.6, 25.0, -0.8), (28.4, 31.6, 0.3))):       # sous le bord de la page, trois morceaux déchirés : la plume, entre deux pages
        pose(4, "lambeau", u, w, y, r=(1.9, 1.7, 2.1)[i], graine=20 + i, mobile=dict(type="onde", amp=0.22, duree=4.6 + i, phase=0.27 * i))
    W.chemins["plume"] = [pt(4, 13.2, 17.4, 0.0), pt(4, 18.6, 20.4, -1.7), pt(4, 24.6, 25.0, -0.8), pt(4, 28.4, 31.6, 0.3)]
    ob(4, "goutte", 18.6, 20.4, -0.7)
    ob(4, "pinceau_perdu", 28.4, 31.6, 0.3 + 1.1, pinceau="plume")
    W.chemins["roue"] = [pt(4, 0, 2.6, 0.1), pt(4, 0, 16, 0), pt(4, 0, 29.6, 0.1)]
    # --- 5. le dragon
    D = [(-9.0, 7.0), (-4.6, 8.4), (-0.2, 9.0), (4.2, 9.8), (8.2, 12.0), (9.4, 16.2), (6.8, 20.0), (2.4, 21.6), (-2.2, 21.4), (-6.6, 20.4), (-7.6, 24.8), (-4.0, 28.4)]
    hs = [1.5 + 0.78 * i for i in range(10)] + [9.4, 10.4]
    for i, ((u, w), h) in enumerate(zip(D, hs)):
        v = D[min(i + 1, len(D) - 1)] if i + 1 < len(D) else (0.2, 31.0)
        cap = math.degrees(math.atan2(v[0] - u, -(v[1] - w)))
        pose(5, "anneau_dragon", u, w, h, a=cap, i=i, r=1.7 - 0.012 * i, mobile=dict(type="onde", amp=0.55, duree=3.6, phase=round(-i * 0.16, 2)))
        if i % 2:
            ob(5, "goutte", u, w, h + 1.5)
    W.chemins["dragon"] = [pt(5, u, w, h) for ((u, w), h) in zip(D, hs)] + [pt(5, 0.4, 31.4, 11.6)]
    pose(5, "tete_dragon", 0.4, 31.6, a=8)
    ob(5, "eclat", 0.4, 31.8, 11.6 + 1.35, id=4, nom="L'écharpe du dragon")
    pose(5, "plateau", -11.4, 19.0, forme="carton", h=8.6, r=1.6)
    ob(5, "languette", -11.4, 19.0, 8.6, id=6)
    W.chemins["languette6"] = [pt(5, -11.4, 19.0, 8.6)]
    ob(5, "perle", 1.0, 15.4, 0.9, id=6)
    ob(5, "agrafeuse", -5.4, 13.6, 0.2)               # près du grand carton : ses agrafes y font une échelle
    for (g, u, w) in (("tache", 3.4, 16.6), ("cocotte", 10.0, 26.0), ("cocotte", -10.5, 12.0)):
        ob(5, g, u, w, 0.2, **(dict(encre="rouge" if u < 0 else "bleu") if g == "tache" else {}))
    gouttes(5, [(-12, 27), (-9, 32), (-5.5, 34)], 4)
    gouttes(5, [(5.5, 34), (9, 32), (12, 27)], 4)
    # --- 6. la ville sans nom
    T = (0.0, 20.0)
    pose(6, "tour_blanche", *T, delai=1.4)
    monte = [(175, 2.1), (230, 4.2), (285, 6.3), (340, 8.4), (35, 10.4), (90, 12.2)]
    pts = []
    for i, (a, y) in enumerate(monte):
        r = 4.15 - 0.045 * y + 0.16 * max(0.0, y - 6.3)       # (de quoi ne pas se cogner sous la terrasse)
        x, z = axe_tour(y) + r * math.sin(math.radians(a)), r * math.cos(math.radians(a))
        m = dict(type="tirette", id=6, vers=F[6].vec(-2.7 * math.sin(math.radians(a)), 0, 2.7 * math.cos(math.radians(a))), duree=17.0) if i in (3, 4) else None
        pose(6, "etage_tour", T[0] + x, T[1] - z, y, delai=1.6 + 0.12 * i, mobile=m, c=OR if m else "eeebe4", ang=a, bras=r - 2.4 + 0.045 * y)
        pts.append(pt(6, T[0] + x, T[1] - z, y))
    haut = (T[0] + axe_tour(14.0), T[1], 14.0)
    W.chemins["tour"] = pts + [pt(6, *haut)]
    ob(6, "enseigne", haut[0] - 0.2, haut[1] + 1.05, 14.0, texte="SÉPIA", cle="gratter")
    for (l, gr, u, w, a) in ((8.4, 1, -8.8, 11.0, 0), (8.4, 2, 8.8, 11.0, 0), (8.0, 3, -9.0, 17.2, 0), (8.0, 4, 9.0, 18.2, 0), (7.6, 5, -9.2, 23.4, 0)):
        pose(6, "rue_blanche", u, w, a=a, l=l, graine=gr)
    pose(6, "maison_blanche", -7.6, 14.0, l=4.4, p=3.4, h=2.3, graine=1)
    pose(6, "maison_blanche", -10.6, 20.4, l=3.6, p=3.2, h=4.4, graine=2)
    pose(6, "maison_blanche", 8.0, 14.6, l=4.4, p=3.6, h=2.3, graine=3)
    pose(6, "maison_blanche", 10.4, 21.6, l=3.8, p=3.4, h=4.2, graine=4)
    ob(6, "tirette", 8.0, 14.6, 2.3, id=6)
    pose(6, "maison_blanche", 10.6, 27.2, l=3.6, p=2.8, h=6.0, graine=5)       # trop haute pour un saut
    ob(6, "perle", 10.6, 27.2, 7.0, id=7)
    ob(6, "agrafeuse", 2.6, 25.8, 0.2, reste=True)                                # (elle revient même quand le coin est repeint : c'est elle, l'échelle)
    ob(6, "goutte", -10.6, 20.4, 5.4)
    LAMBEAUX = ((-4.0, 31.4, -0.6, 2.4), (-9.2, 37.0, 0.4, 2.5), (-3.8, 42.4, 1.4, 2.6), (-7.4, 53.0, 1.2, 3.0))                    # le dernier : un saut en longueur
    for i, (u, w, y, r) in enumerate(LAMBEAUX):
        pose(6, "lambeau", u, w, y, r=r, graine=i, mobile=dict(type="onde", amp=0.25, duree=5.0 + i, phase=0.3 * i))
        ob(6, "goutte", u, w, y + 1.0)
    ob(6, "eclat", -7.4, 53.0, 1.2 + 1.5, id=5, nom="La page arrachée")
    W.chemins["lambeaux"] = [pt(6, u, w, y) for (u, w, y, _) in LAMBEAUX]
    ob(6, "eclat", 5.6, 8.0, 1.35, id=6, nom="Les perles", condition="perles")
    ob(6, "sortie", 0.0, 13.2, si="gratter", vers="sepia", a=180)
    ob(6, "cocotte", 5.0, 24.0, 0.2)
    ob(6, "cocotte", -4.6, 25.4, 0.2)
    gouttes(6, [(0, 3), (0, 9.4), (-3.4, 13), (-4.4, 19)], 7)
    # --- la table de travail, dans l'encre
    for (f, x, y, z, a, kw) in (("encrier", -48, -4, -38, 60, {}), ("plume_oie", -44, 0, -34, 200, {}), ("crayon_long", -30, -5.2, 18, 200, dict(c=ROUGE)), ("crayon_long", 30, -5.0, -30, -20, dict(c=BLEU, l=34.0)), ("crayon_long", 118, -5.4, -70, 100, dict(c=VERT, l=30.0)),
                                ("livres_table", -46, 0, -112, 30, dict(graine=0)), ("livres_table", 58, 0, -46, -12, dict(graine=2)), ("tasse", 34, -3, 8, 30, {}), ("tasse", 24, -3, -150, 200, {}), ("livres_table", 122, 0, -122, 70, dict(graine=3)), ("encrier", 104, -4, -40, -40, dict(r=7.0, h=9.0))):
        W.plan.append(("livre", f, kw, x, z, a, y, {}))
    W.ob("encre", 32, -70, y=ENCRE_Y, l=640.0)
    W.ob("huitplis", 4.4, -28.6, y=0.0, angle=30, si="page_livre_1")
    W.plan.append(("livre", "banc_papier", {}, -4.6, 5.6, 140, 0.0, {}))
    W.batir()
    v = lambda k, a, b: [pt(k, *a), pt(k, *b)]
    W.ecrire(dict(titre="Le Livre", arrivee=[0.0, 0.3, 3.0], rayon=330, rayon_eclat=26, musique="livre", ambiance="livre", fond=ENCRE_Y - 1.2, carte=[-50, -170, 122, 16], plouf=True,
                  vues=dict(arrivee=[[-20, 13, 26], [0, 4, -8], [7.5, 5.0, 9.5], [0, 3, -8]],
                            p1=v(1, (-20, -10, 18), (0, 16, 2)), p2=v(2, (-22, 3, 17), (0, 20, -2)), p3=v(3, (-22, -4, 19), (0, 17, 2)), p4=v(4, (-20, -8, 20), (0, 16, 3)), p5=v(5, (20, -6, 18), (0, 19, 4)), p6=v(6, (16, -8, 16), (0, 20, 5)),
                            couteau=v(6, (haut[0] + 3.2, haut[1] - 4.6, 16.6), (haut[0] - 0.6, haut[1], 15.0)))))
    # (pas de falaises dans un livre)
    import json
    from bourg import SORTIE
    c = os.path.join(SORTIE, "livre.json")
    d = json.load(open(c))
    d.pop("roche", None)
    perles.semer("livre", d["objets"])
    json.dump(d, open(c, "w"), ensure_ascii=False)


if __name__ == "__main__":
    if "--sol" in sys.argv or not os.path.exists(os.path.join(TEXTURES, "b_sol_livre.webp")):
        dessiner()
    livre()
