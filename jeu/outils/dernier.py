#!/usr/bin/env python3
"""
Le dernier tableau (chapitre 6) : quatre lieux, l'un dans l'autre. Le grand essai (blanc sur blanc), l'essai de la nuit (les lampes),
l'essai au crayon (les lieux du voyage, empilés) et la première page (un dessin d'enfant). Le plan : docs/dernier_tableau.md

    python3 outils/dernier.py [dernier] [dernier_nuit] [dernier_crayon] [dernier_page]
"""
import math
import sys

import numpy as np

import bati as B
from bati import Piece, maille, ry, smax
from bourg import P_, lisse
from coulisses import nappe, pave
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

R, G, B_ = 1, 2, 4                                          # les verres ; J = R + G, T = G + B_, P = R + B_, W : les trois
J, T, P, W_ = 3, 6, 5, 7
PIERRE, OMBRE, BORD = "efe9dc", "cfc8c0", "ddd5c6"


# ------------------------------------------------------------------------------------------------ une architecture parfaite, et vide
def place(r=8.0, fond=5.0, marches=2, dessin=True):
    """Une place ronde qui flotte : le dallage en y = 0, un bord mouluré, et une longue pointe tournée dessous."""
    prof = [(-fond, 0.12), (-fond * 0.92, r * 0.10), (-fond * 0.62, r * 0.20), (-fond * 0.55, r * 0.34), (-fond * 0.50, r * 0.36), (-fond * 0.28, r * 0.60), (-1.25, r * 0.84), (-0.95, r * 0.86), (-0.80, r - 0.15), (-0.42, r - 0.10),
            (-0.32, r + 0.06), (-0.06, r + 0.06), (0.0, r - 0.02)]
    f = lambda p: tour(prof)(p) * 0.92
    e = r + 0.4
    A = solide("crepi", PIERRE, f, (-e, -fond - 0.2, -e), (e, 0.25, e), max(0.16, r * 0.030), 3200, max(0.3, r * 0.06))
    Q = [A[0]]
    if dessin:                                              # des cercles gravés, à peine
        for (k, l) in ((0.86, 0.05), (0.52, 0.05), (0.18, 0.05)):
            Q.append(P_("uni", OMBRE, anneau((0, -0.02, 0), r * k, 0.045), (-r, -0.12, -r), (r, 0.08, r), 0.10, 900))
    return Q, [A[1]]


def dalle(l=6.0, p=6.0, h=1.1):
    """Une grande dalle rectangulaire, avec sa moulure."""
    f = unir(boite((0, -0.22, 0), (l / 2, 0.22, p / 2), 0.05), boite((0, -h * 0.55, 0), (l / 2 - 0.22, h * 0.45, p / 2 - 0.22), 0.08))
    e = (l / 2 + 0.3, 0.2, p / 2 + 0.3)
    pas = max(0.09, min(l, p) * 0.020)
    return [P_("crepi", PIERRE, f, (-e[0], -h - 0.3, -e[2]), e, pas, 900)], \
        [(k.v, k.n, k.t) for k in (pave("crepi", PIERRE, (-l / 2, -h, -p / 2), (l / 2, 0, p / 2)),)]


def colonne(h=6.0, r=0.42):
    """Une colonne cannelée, son socle et son chapiteau. Rien dessus."""
    def fut(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        q = np.hypot(p[:, 0], p[:, 2]) - r * (1.0 - 0.14 * np.clip(p[:, 1] / h, 0, 1)) + 0.028 * np.abs(np.cos(a * 6))
        return smax(q * 0.9, np.maximum(p[:, 1] - h + 0.3, 0.2 - p[:, 1]), 0.03)
    f = unir(fut, tour([(-0.1, r * 1.62), (0.16, r * 1.62), (0.20, r * 1.45), (0.34, r * 1.40), (0.42, r * 1.05)]), tour([(h - 0.62, r * 0.86), (h - 0.50, r * 1.0), (h - 0.30, r * 1.35), (h - 0.24, r * 1.55), (h, r * 1.55)]))
    e = r * 1.8
    return [P_("crepi", PIERRE, f, (-e, -0.2, -e), (e, h + 0.1, e), 0.07, 1500)], [maille(tour([(0, r * 1.5), (0.35, r * 1.4), (0.5, r), (h - 0.5, r), (h - 0.25, r * 1.5), (h, r * 1.5)]), (-e, -0.2, -e), (e, h + 0.1, e), 0.2, 260)]


def arcade(n=3, l=4.0, h=5.2, ep=0.45, dur_=True):
    """Une suite d'arches, le long de x ; le dessus est plat, on peut y marcher."""
    L = n * l
    def f(p):
        x = (p[:, 0] + L / 2) % l - l / 2
        trou = np.where(p[:, 1] < h * 0.58, np.abs(x) - l * 0.36, np.hypot(x, p[:, 1] - h * 0.58) - l * 0.36)
        mur = np.maximum(np.maximum(np.abs(p[:, 0]) - L / 2, np.abs(p[:, 2]) - ep), np.maximum(p[:, 1] - h, -0.3 - p[:, 1]))
        corps = smax(mur, -trou, 0.05)
        corn = np.maximum(np.maximum(np.abs(p[:, 0]) - L / 2 - 0.12, np.abs(p[:, 2]) - ep - 0.16), np.abs(p[:, 1] - h + 0.16) - 0.16)
        imp = np.maximum(np.maximum(np.abs(np.abs(x) - l / 2) - l * 0.17, np.abs(p[:, 2]) - ep - 0.08), np.abs(p[:, 1] - h * 0.58) - 0.09)
        return np.minimum(np.minimum(corps, corn), np.where(np.abs(p[:, 0]) < L / 2 + 0.1, imp, 9))
    e = (L / 2 + 0.4, h + 0.3, ep + 0.4)
    A = P_("crepi", PIERRE, f, (-e[0], -0.5, -e[2]), e, 0.13, 1200 * n)
    return [A], [maille(f, (-e[0], -0.5, -e[2]), e, 0.22, 500 * n)] if dur_ else []


def escalier(n=12, larg=4.0, giron=0.62, haut=0.33, parois=True):
    """Des marches qui montent vers -z : la première en z = 0, la dernière en z = -n x giron. On marche sur une pente lisse."""
    fs = [boite((0, haut * (k + 1) - 0.30, -giron * (k + 0.5)), (larg / 2, 0.30, giron / 2 + 0.03), 0.035) for k in range(n)]
    L, H = n * giron, n * haut
    sous = lambda p: np.maximum(np.maximum((np.abs(p[:, 1] + p[:, 2] * haut / giron + 0.42) - 0.35) * 0.85, np.abs(p[:, 0]) - larg / 2 + 0.25), np.maximum(p[:, 2] - 0.0, -L - p[:, 2]))
    P = [P_("crepi", PIERRE, unir(*fs, sous), (-larg / 2 - 0.2, -1.2, -L - 0.3), (larg / 2 + 0.2, H + 0.3, 0.3), 0.09, 260 * n)]
    u = np.array([[-larg / 2, 0.02, 0.10], [larg / 2, 0.02, 0.10], [larg / 2, H, -L], [-larg / 2, H, -L]])
    b = u - V(0, 0.8, 0)
    pts = np.concatenate([u, b])
    t = np.array([[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 4, 5], [0, 5, 1], [2, 6, 7], [2, 7, 3], [1, 5, 6], [1, 6, 2], [3, 7, 4], [3, 4, 0]])
    return P, [(pts, np.tile(V(0, 1, 0), (8, 1)), t)]


def coupole(r=7.0, h=5.4, n=8):
    """Un petit temple rond : des colonnes, un anneau, un dôme percé d'un oeil."""
    A = colonne(h, 0.46)
    Q, S = [], []
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        o = V(r * math.sin(a), 0, r * math.cos(a))
        Q.append(A[0][0].place(o))
        S.append((A[1][0][0] + o, A[1][0][1], A[1][0][2]))
    an = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r) - 0.75, np.abs(p[:, 1] - h - 0.35) - 0.35)
    do = lambda p: np.maximum(np.maximum(np.abs(np.linalg.norm(p * V(1, 1.18, 1) - V(0, (h + 0.6) * 1.18, 0), axis=1) - r + 0.1) - 0.24, h + 0.5 - p[:, 1]), 1.5 - np.hypot(p[:, 0], p[:, 2]))
    oe = anneau((0, h + 0.6 + math.sqrt((r - 0.1) ** 2 - 2.2) / 1.18, 0), 1.55, 0.26)
    f = unir(an, do, oe)
    e = r + 1.2
    D = solide("crepi", PIERRE, f, (-e, h - 0.3, -e), (e, h + r + 0.6, e), 0.17, 6500, 0.4)
    return Q + [D[0]], S + [D[1]]


def cadre_vide(l=5.0, h=6.5, ep=0.5):
    """Un cadre de tableau, grand comme une porte. Il n'y a rien dedans : on passe au travers (le bas du cadre est dans la pierre : pas de marche)."""
    m = h / 2 - ep + 0.05
    def f(p):
        a, b = np.abs(p[:, 0]), np.abs(p[:, 1] - m)
        d = np.maximum(a - l / 2, b - h / 2)                 # la distance au bord, en dehors
        i = np.maximum(a - l / 2 + ep, b - h / 2 + ep)
        prof = 0.20 + 0.10 * np.cos(np.clip((d + ep) / ep, 0, 1) * 9.0)
        return smax(np.maximum(d, -i), np.abs(p[:, 2]) - prof, 0.05)
    e = (l / 2 + 0.3, h + 0.3, 0.6)
    A = P_("uni", BORD, f, (-e[0], -0.2 - ep, -0.6), e, 0.08, 2600)
    g = lambda p: np.maximum(np.maximum(np.maximum(np.abs(p[:, 0]) - l / 2, np.abs(p[:, 1] - m) - h / 2), -np.maximum(np.abs(p[:, 0]) - l / 2 + ep, np.abs(p[:, 1] - m) - h / 2 + ep)), np.abs(p[:, 2]) - 0.24)
    return [A], [maille(g, (-e[0], -0.2 - ep, -0.6), e, 0.18, 400)]


def banc_musee():
    """Un banc de musée : pour s'asseoir devant une toile."""
    f = unir(boite((0, 0.43, 0), (1.0, 0.065, 0.26), 0.03), *[boite((x, 0.2, 0), (0.07, 0.2, 0.22), 0.02) for x in (-0.72, 0.72)])
    return [P_("crepi", PIERRE, f, (-1.2, -0.05, -0.4), (1.2, 0.6, 0.4), 0.045, 700)], [maille(boite((0, 0.24, 0), (1.0, 0.25, 0.26), 0.03), (-1.2, -0.1, -0.4), (1.2, 0.6, 0.4), 0.1, 90)]


def piedestal(h=1.3, r=0.55, plaque=True):
    """Un socle de statue. Il attend."""
    f = unir(boite((0, 0.12, 0), (r + 0.2, 0.12, r + 0.2), 0.04), boite((0, h / 2, 0), (r, h / 2, r), 0.05), boite((0, h - 0.10, 0), (r + 0.14, 0.10, r + 0.14), 0.04))
    e = r + 0.35
    Q = [P_("crepi", PIERRE, f, (-e, -0.1, -e), (e, h + 0.1, e), 0.06, 700)]
    if plaque:
        Q.append(P_("uni", OMBRE, boite((0, h * 0.5, r), (r * 0.6, 0.14, 0.03), 0.02), (-r, 0.2, r - 0.1), (r, h, r + 0.1), 0.05, 120))
    return Q, [(k.v, k.n, k.t) for k in (pave("crepi", PIERRE, (-r - 0.12, 0, -r - 0.12), (r + 0.12, h, r + 0.12)),)]


def lointain(genre="colonnes", graine=0):
    """Ce qui flotte au loin : on n'y va pas."""
    g = np.random.default_rng(graine)
    if genre == "colonnes":
        fs = [boudin((g.uniform(-9, 9), -6, g.uniform(-9, 9)), (0, 0, 0), 0.1) for _ in range(0)]
        for _ in range(5):
            x, z, h, r = g.uniform(-9, 9), g.uniform(-9, 9), g.uniform(9, 20), g.uniform(0.9, 1.3)
            fs.append(tour([(-4, r * 1.6), (-3.2, r * 1.6), (-3.0, r), (h - 1, r * 0.86), (h - 0.4, r * 1.6), (h, r * 1.6)], (x, 0, z)))
        fs.append(boite((0, -4.6, 0), (12, 0.6, 12), 0.1))
        lo, hi = (-13, -6, -13), (13, 21, 13)
    elif genre == "escalier":                              # un escalier qui ne va nulle part
        fs = [boite((-14 + 1.4 * k, -7 + 0.75 * k, 0), (0.75, 0.6, 3.0), 0.05) for k in range(21)]
        lo, hi = (-16, -9, -4), (17, 10, 4)
    else:                                                    # des arches, l'une derrière l'autre
        def ar(p, x0):
            q = p - V(x0, 0, 0)
            m = np.maximum(np.maximum(np.abs(q[:, 0]) - 3.4, np.abs(q[:, 2]) - 1.0), np.abs(q[:, 1] - 4) - 8)
            t = np.where(q[:, 1] < 5, np.abs(q[:, 0]) - 2.3, np.hypot(q[:, 0], q[:, 1] - 5) - 2.3)
            return np.maximum(m, -t)
        fs = [lambda p, x0=x0: ar(p, x0) for x0 in (-10.2, -3.4, 3.4, 10.2)] + [boite((0, 12.4, 0), (14, 0.5, 1.4), 0.1)]
        lo, hi = (-15, -5, -2), (15, 13.5, 2)
    return [P_("crepi", PIERRE, unir(*fs), lo, hi, 0.36, 2600)], []


# ------------------------------------------------------------------------------------------------ 1. le grand essai
class Essai(Pays):
    """Un pays sans sol : tout est posé à la main."""
    def __init__(self, nom):
        super().__init__(nom, 100.0, lambda x, z: 0.0 * x, lambda x, z: (9 + 0 * x,) * 3)

    def pose(self, f, x, y, z, a=0, plus=None, **k):
        self.plan.append(("dernier", f, k, x, z, a, y, plus or {}))

    def emprunte(self, mod, f, x, y, z, an=0, plus=None, /, **k):
        self.plan.append((mod, f, k, x, z, an, y, plus or {}))

    def verre(self, x, y, z, c, r=1.4, **k):                # une dalle ronde : le dessus est en y
        self.ob("vitrail", x, z, y=y - 0.16, c=c, taille=[r, 0.16, r], rond=True, **k)
        return [round(float(x), 2), round(float(y), 2), round(float(z), 2), c]

    def carreau(self, x, y, z, c, l, p, a=0, **k):           # une dalle rectangulaire
        self.ob("vitrail", x, z, y=y - 0.16, c=c, taille=[l / 2, 0.16, p / 2], angle=a, **k)
        return [round(float(x), 2), round(float(y), 2), round(float(z), 2), c]

    def vitre(self, x, y, z, c, l, h, a=0, **k):             # un mur : le bas en y
        self.ob("vitrail", x, z, y=y + h / 2, c=c, taille=[l / 2, h / 2, 0.12], angle=a, **k)


def dernier():
    W = Essai("dernier")
    ob, pose = W.ob, W.pose
    ch = W.chemins
    # --- l'arrivée : une place parfaite
    pose("place", 0, 0, 60, r=9.0, fond=9.0)
    for k in range(10):
        a = math.radians(36 * k + 18)
        if k not in (4, 5):
            pose("colonne", 7.7 * math.sin(a), 0, 60 + 7.7 * math.cos(a), h=(6.0, 6.0, 3.4)[k % 3])
    pose("piedestal", -3.8, 0, 57.0, 25)
    pose("piedestal", 3.8, 0, 57.0, -25)
    ob("toile", 0, 66.6, y=0.0, vers="jardin", angle=180, retour=1)
    # --- trois pierres rouges
    ch["rouge"] = [W.verre(0, 0.4, 47.2, R, 1.5), W.verre(0, 1.0, 42.6, R, 1.5), W.verre(0, 1.6, 38.0, R, 1.5)]
    P1 = (0.0, 2.0, 29.0)
    pose("place", 0, 2.0, 29.0, r=6.5, fond=6.0)
    pose("cadre_vide", 0, 2.0, 34.2, l=4.6, h=5.6)
    pose("piedestal", -4.4, 2.0, 27.0, 60)
    # --- rouge, vert, bleu : un verre par saut
    P2 = (31.0, 8.0, 7.0)
    d = V(P2[0] - P1[0], 0, P2[2] - P1[2])
    L = float(np.hypot(d[0], d[2]))
    u, n = d / L, V(-d[2], 0, d[0]) / L
    pts = []
    for k, s in enumerate((9.7, 14.4, 19.1, 23.8, 28.4)):
        t = (s - 9.7) / (L - 17.7)
        q = V(*P1) + u * s + n * (-2.6 * math.sin(math.pi * s / L))
        pts.append(W.verre(q[0], 2.9 + 1.0 * k, q[2], (R, G, B_, R, G)[k], 1.5))
    ch["tour"] = pts + [[31.0, 8.0, 7.0]]
    pose("place", P2[0], P2[1], P2[2], r=8.0, fond=8.0)
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        if k not in (3, 4, 6):
            pose("colonne", P2[0] + 6.9 * math.sin(a), P2[1], P2[2] + 6.9 * math.cos(a), h=5.0)
    pose("piedestal", P2[0], P2[1], P2[2], 0)
    # --- la galerie vide : des portes de verre, des trous
    X, Y = 31.0, 8.0
    pose("dalle", X, Y, -7.0, l=7.0, p=14.0)                 # z : 0 à -14
    pose("dalle", X, Y, -26.0, l=7.0, p=10.0)                # -21 à -31
    pose("dalle", X, Y, -45.5, l=11.0, p=11.0)               # -40 à -51
    for s in (-1, 1):
        for (z, nb) in ((-7.0, 3), (-26.0, 2)):
            pose("arcade", X + s * 3.3, Y, z, 90, n=nb, l=4.4, h=5.4, ep=0.32)
    W.vitre(X, Y, -5.6, R, 6.0, 5.2)
    W.vitre(X, Y, -11.0, B_, 6.0, 5.2)
    ch["galerie"] = [[X, Y, -13.0], W.carreau(X, Y, -17.5, G, 2.6, 2.6), [X, Y, -23.6]]
    W.vitre(X, Y, -21.2, G, 6.0, 5.2)
    W.vitre(X, Y, -27.6, B_, 6.0, 5.2)
    ch["galerie2"] = [[X, Y, -29.8], W.carreau(X, Y, -33.4, R, 2.4, 2.4), W.carreau(X, Y, -37.4, G, 2.4, 2.4), [X, Y, -42.0]]
    # --- la cage bleue
    pose("dalle", 21.4, Y + 0.4, -45.5, l=3.4, p=3.4, h=0.7)
    CX, CY, CZ = 13.6, Y + 0.4, -45.5
    W.carreau(CX, CY, CZ, B_, 4.4, 4.4)
    for (dx, dz, a) in ((2.2, 0, 90), (-2.2, 0, 90), (0, 2.2, 0), (0, -2.2, 0)):
        W.vitre(CX + dx, CY, CZ + dz, B_, 4.4, 4.4, a)
    W.carreau(CX, CY + 4.56, CZ, B_, 4.6, 4.6)
    ob("eclat", CX - 0.9, CZ, y=CY + 1.0, id=0, nom="La cage de verre bleu")
    ch["cage"] = [[21.4, CY, CZ], [CX + 0.4, CY, CZ]]
    # --- le grand escalier, et deux pierres qui se croisent
    pose("escalier", X, Y, -50.6, n=13, larg=4.4)            # monte de 4,29 sur 8,06
    P4 = (X, Y + 4.25, -61.6)
    pose("dalle", X, P4[1], -61.6, l=6.4, p=6.4)
    pose("cadre_vide", X - 3.0, P4[1], -61.6, 90, l=4.4, h=5.2)
    P5 = (9.0, 17.0, -61.6)
    a1 = W.verre(24.6, P4[1] + 0.2, -61.6, G, 1.6, va=[-4.6, 0, 0], duree=6.0)
    a2 = W.verre(15.8, P4[1] + 0.3, -61.6, B_, 1.6, va=[0, 4.2, 0], duree=6.0, phase=0.5)
    ch["croisees"] = [a1, a2, list(P5)]
    pose("place", *P5, r=5.2, fond=5.0)
    # --- le puits de verre : d'une vitre à l'autre, un verre par rebond
    SX, SZ = -1.2, -61.6
    pose("dalle", SX, 17.0, SZ, l=5.4, p=4.0, h=0.7)
    for k in range(5):
        s = 1 if k % 2 == 0 else -1
        W.vitre(SX + s * 1.85, 17.6 + 3.3 * k, SZ, (R, G, B_)[k % 3], 3.4, 4.8, 90)
    W.chemins["puits"] = [[SX, 17.0, SZ], [SX - 5.6, 34.6, SZ]]
    pose("dalle", SX - 5.6, 34.6, SZ, l=5.0, p=5.0)
    pose("piedestal", SX - 6.8, 34.6, SZ, 90, h=1.0)
    ob("eclat", SX - 5.6, SZ, y=36.0, id=1, nom="Le puits de verre")
    # --- le temple, et la toile de la nuit
    pose("escalier", P5[0], 17.0, -66.2, n=12, larg=4.0)     # + 3,96 sur 7,44
    P6 = (9.0, 20.9, -84.0)
    pose("place", *P6, r=10.6, fond=10.0)
    pose("coupole", *P6, r=7.6, h=5.6)
    ob("toile", P6[0], P6[2] - 2.0, y=P6[1], vers="dernier_nuit", angle=0)
    ch["temple"] = [[P5[0], 17.0, -65.0], [P5[0], P6[1], -75.0], [P6[0], P6[1], P6[2] + 2.5]]
    # --- loin du chemin : une place oubliée, où rien n'est fini
    Q = [(-7.6, 28.0), (-13.4, 25.2), (-19.4, 23.8), (-25.4, 24.6), (-31.0, 27.4)]
    ch["oubliee"] = [W.verre(x, 2.6 + 0.85 * k, z, (B_, G, R, B_, G)[k], 1.35) for k, (x, z) in enumerate(Q)] + [[-37.6, 7.4, 31.0]]
    pose("place", -39.0, 7.4, 31.6, r=5.4, fond=5.0)
    pose("cadre_vide", -41.0, 7.4, 33.4, 130, l=3.6, h=4.6)
    pose("piedestal", -39.0, 7.4, 31.6, 40, h=1.5)
    pose("colonne", -42.6, 7.4, 29.4, h=2.2)
    ob("eclat", -39.0, 31.6, y=10.2, id=2, nom="La place oubliée")
    # --- ce qu'elle écrivait dans la marge
    ecrit(W, -3.4, 0, 55.4, 24, "« Vingt-deuxième essai. Les colonnes sont droites. Les ombres sont justes. »", "« Et pourtant, ça ne vit pas. »")
    ecrit(W, X - 2.4, Y, -29.6, 14, "« J'ai enlevé les arbres : trop ronds. J'ai enlevé les gens : ils bougeaient. »", "« Maintenant, il ne reste plus rien à rater. »")
    ecrit(W, -36.6, 7.4, 34.2, 40, "« Ici, j'ai oublié de finir. »", "« C'est bête, c'est le seul coin que j'aime bien. »")
    # --- des gommes : ce sont ses doutes
    for (x, y, z) in ((3.0, 2.0, 26.0), (P2[0] + 3.5, 8.0, 3.0), (X + 2.0, Y, -24.5), (X - 2.5, Y, -48.0), (P5[0] + 1.5, 17.0, -58.6), (P6[0] - 4.0, P6[1], P6[2] + 7.5), (-36.0, 7.4, 29.0)):
        ob("gomme", x, z, y=y + 0.8)
    # --- et deux buvards, qui attendent qu'on peigne enfin quelque chose
    for (x, y, z) in ((P2[0] - 3.4, 8.0, 9.6), (P6[0] + 4.6, P6[1], P6[2] + 6.4)):
        ob("buvard", x, z, y=y + 0.2)
    # --- des gouttes
    for (x, y, z, r, nb) in ((0, 0, 60, 3.6, 8), (P2[0], 8.0, 7.0, 4.6, 8), (P6[0], P6[1], P6[2], 5.6, 10), (-39.0, 7.4, 31.6, 3.4, 5)):
        W.rond(x, z, r, nb, y=y)
    W.file([(X, -1), (X, -13)], 5, y=Y)
    W.file([(X, -22.5), (X, -30)], 4, y=Y)
    W.file([(X + 3.5, -42), (X + 3.5, -50)], 4, y=Y)
    for q in ch["rouge"] + ch["tour"][:-1] + ch["oubliee"][:-1]:
        ob("goutte", q[0], q[2], y=q[1] + 1.0)
    # --- au loin
    g = np.random.default_rng(11)
    for k in range(20):
        a, d = 2 * math.pi * k / 20 + g.uniform(-0.12, 0.12), g.uniform(72, 135)
        pose("lointain", 5 + d * math.sin(a), g.uniform(-26, 26), -12 + d * 1.15 * math.cos(a), g.uniform(0, 360), genre=("colonnes", "arches", "escalier")[k % 3], graine=k % 4 if k % 3 == 0 else 0)
    for (x, y, z, a) in ((-34, 14, 2, 70), (62, 16, 34, 215), (66, 22, -40, 300), (-40, 30, -40, 40), (40, 34, -92, 330), (-30, -8, 62, 120)):
        pose("cadre_vide", x, y, z, a, l=7.0, h=9.0)
    pose("banc_musee", -5.0, 0.0, 60.0, 90)
    W.batir()
    W.ecrire(dict(titre="Le Grand Essai", arrivee=[0, 0.4, 60.6], arrivees=dict(dernier_nuit=[P6[0], P6[1] + 0.4, P6[2] + 3.0, 0]), rayon=330, rayon_eclat=24, musique="dernier", ambiance="blanc", aspect=3, lumiere=1,
                  fond=-22, sans_vent=1, retour="jardin",
                  vues=dict(arrivee=[[-22.0, 26.0, 82.0], [16.0, 8.0, 0.0], [5.0, 3.4, 70.5], [0.0, 2.2, 40.0]])))


def nid(r=1.75):
    """Un nid de brindilles, et trois oeufs. Quelqu'un doit revenir."""
    g = np.random.default_rng(8)
    br = []
    for k in range(20):
        a0, q, y, l = g.uniform(0, 6.283), r * g.uniform(0.84, 1.06), g.uniform(-0.16, 0.40), g.uniform(1.0, 1.9)
        br.append(chemin([(q * (1 + 0.03 * j) * math.sin(a0 + l * j / 4), y + 0.05 * math.sin(j * 2.1 + k), q * (1 + 0.03 * j) * math.cos(a0 + l * j / 4)) for j in range(5)], [0.07, 0.08, 0.08, 0.07, 0.04]))
    e = r * 1.35
    bol = lambda p: smax(tour([(-0.55, 0.3), (-0.35, r * 0.80), (0.0, r * 1.0), (0.36, r * 1.04), (0.42, r * 0.98)])(p) * 0.9, -tour([(0.06, 0.1), (0.10, r * 0.70), (0.30, r * 0.84), (0.60, r * 0.92)])(p), 0.05)
    P = [P_("bois", "a9793f", unir(*br), (-e, -0.5, -e), (e, 0.8, e), 0.07, 3400), P_("bois", "8a6236", bol, (-e, -0.7, -e), (e, 0.6, e), 0.10, 900)]
    for (x, z, a) in ((0.42, -0.62, 20), (0.80, -0.25, 70), (0.30, -0.10, -30)):
        P.append(P_("uni", "f4ecd8", oeuf((x, 0.32, z), (0.22, 0.29, 0.22)), (x - 0.4, 0, z - 0.4), (x + 0.4, 0.8, z + 0.4), 0.05, 220))
    return P, [maille(bol, (-e, -0.7, -e), (e, 0.6, e), 0.16, 420)]


def mot(l=0.95, h=0.70):
    """Une feuille piquée sur un bâton : Garance écrit dans la marge."""
    f = lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - l / 2, np.abs(p[:, 1] - 1.05) - h / 2), np.abs(p[:, 2] - 0.06 - 0.05 * np.sin(p[:, 0] * 4.0)) - 0.022)
    li = unir(*[chemin([(x, y + 0.012 * math.sin(x * 40 + y * 9), 0.092 + 0.05 * math.sin(x * 4.0)) for x in np.linspace(-l * 0.38, l * (0.36 if k < 3 else 0.05), 14)], [0.012] * 14) for k, y in enumerate((1.26, 1.13, 1.00, 0.87))])
    return [P_("bois", "8a6236", boudin((0, -0.3, 0), (0, 1.35, 0), 0.05), (-0.1, -0.3, -0.1), (0.1, 1.45, 0.1), 0.05, 120), P_("crepi", "fffaf0", f, (-l, 0.6, -0.1), (l, 1.5, 0.2), 0.035, 500),
            P_("uni", "4a4560", li, (-l / 2, 0.7, 0.0), (l / 2, 1.4, 0.2), 0.022, 700), P_("uni", "d8574a", boule((0, 1.34, 0.12), 0.05), (-0.1, 1.2, 0), (0.1, 1.5, 0.2), 0.03, 60)], []


def ecrit(W, x, y, z, a, *texte):
    """Un mot de Garance, et de quoi le lire."""
    W.pose("mot", x, y, z, a)
    W.ob("curieux", x, z, y=y + 0.6, texte=list(texte), portee=1.9)


# ------------------------------------------------------------------------------------------------ 2. l'essai de la nuit
def dernier_nuit():
    W = Essai("dernier_nuit")
    ob, pose, emp = W.ob, W.pose, W.emprunte
    ch = W.chemins
    n = [0]
    def lampe(x, y, z, portee, **k):                        # chaque lampe a son numéro : elle garde son verre
        n[0] += 1
        ob("lampe", x, z, y=y, id=n[0], portee=portee, **k)
    def maison(x, y, z, a, k):
        m = (dict(a=2.3, b=2.1, h=3.0, ht=2.8, mur="f3d9a8", tuile="d9584a", volet="3f7f9f", fleur="e8566c"), dict(a=2.0, b=2.0, h=3.6, ht=3.0, toit="cone", mur="e9b8c8", tuile="4f6fc0", volet="5f9c3f", chem=None),
             dict(a=2.5, b=2.1, h=3.2, ht=3.0, mur="bfe0c4", tuile="c87a3a", volet="8a4f8f", fleur="f2b63c"), dict(a=2.2, b=2.0, h=4.6, ht=2.8, etages=2, mur="f0e2b0", tuile="8a5fc0", volet="d9694a", fleur="6fb0e8"))[k]
        emp("bati", "maison", x, y, z, a, graine=20 + k, **m)
    # --- la place de la nuit
    pose("place", 0, 0, 0, r=11.0, fond=9.0)
    ob("toile", 0, 9.3, y=0.0, vers="dernier", angle=180, retour=1)
    maison(-7.0, 0, 5.8, 135, 0)
    maison(7.0, 0, 5.8, 225, 1)
    lampe(0, 0, 0.5, 11.0)
    ecrit(W, 3.2, 0, -4.6, -18, "« J'ai vingt ans. Si je ne sais pas peindre le jour, je peindrai la nuit. »", "« Dans le noir, on voit moins les erreurs. »")
    ecrit(W, -33.4, 3.0, -2.8, 40, "« J'ai laissé les fenêtres allumées. »", "« Comme ça, on peut croire qu'il y a quelqu'un. »")
    # --- à l'ouest, le jaune : rouge et vert
    lampe(-8.8, 0, -3.0, 17.0)
    ch["jaune"] = [W.verre(-13.8, 0.7, 0, J), W.verre(-18.4, 1.5, 0, J), W.verre(-23.0, 2.3, 0, J), [-28.5, 3.0, 0]]
    O1 = (-31.6, 3.0, 0.0)
    emp("pays", "ilot", *O1, 20, r=6.0, graine=2)
    maison(O1[0] - 1.8, 3.0, 2.6, 125, 2)
    ob("arbre", O1[0] - 3.6, -2.8, y=2.9, taille=0.9)
    lampe(O1[0] + 2.4, 3.0, -3.4, 27.0)
    ch["deux"] = [W.verre(-31.6, 3.8, -10.0, T, 1.5), W.verre(-31.6, 4.8, -14.8, J, 1.5), W.verre(-31.6, 5.8, -19.6, T, 1.5), W.verre(-31.6, 6.8, -24.4, J, 1.5), [-31.6, 7.6, -30.6]]
    emp("pays", "ilot", -31.6, 7.6, -31.2, 70, r=3.6, graine=5)
    ob("eclat", -31.6, -31.8, y=9.0, id=0, nom="Le jaune et le turquoise")
    # --- à l'est, le rose : rouge et bleu. Les pierres s'en vont, et la lampe reste
    lampe(8.8, 0, -3.0, 10.6)
    a = W.verre(13.8, 0.6, 0, P, 1.6, va=[8.6, 0, 0], duree=7.0)
    b = W.verre(24.2, 1.4, -3.4, P, 1.6, va=[0, 0, 6.8], duree=5.0)
    O3 = (34.4, 2.2, 0.0)
    ch["rose"] = [a, b, [30.0, 2.2, 0.0]]
    emp("pays", "ilot", *O3, 130, r=6.2, graine=7)
    maison(O3[0] + 1.6, 2.2, 2.6, 235, 3)
    lampe(O3[0] - 3.4, 2.2, 2.6, 21.0, fixe=R)
    c = W.verre(O3[0] - 1.0, 3.0, -8.4, P, 1.5, va=[0, 5.0, 0], duree=6.0)
    d = W.verre(O3[0] + 3.4, 8.8, -8.4, P, 1.5, va=[0, 5.0, 0], duree=6.0, phase=0.5)
    ch["monte"] = [c, d, [O3[0] + 4.0, 14.4, -12.6]]
    pose("place", O3[0] + 4.2, 14.4, -13.6, r=3.2, fond=5.0, dessin=False)
    ob("eclat", O3[0] + 4.2, -13.8, y=15.8, id=1, nom="Les pierres roses")
    # --- au nord, le blanc : les trois ensemble
    lampe(-4.4, 0, -8.0, 20.0)
    lampe(4.4, 0, -8.0, 20.0)
    ch["blanc"] = [W.verre(0, 0.8, -14.8, W_, 1.5), W.verre(0, 1.7, -19.4, W_, 1.5), W.verre(0, 2.6, -24.0, W_, 1.5), [0, 3.4, -30.0]]
    O4 = (0.0, 3.4, -33.6)
    emp("pays", "ilot", *O4, 0, r=7.0, graine=9)
    ob("arbre", 4.6, -30.6, y=3.3, taille=1.0)
    maison(4.2, 3.4, -35.8, -40, 0)
    # --- les trois lampes : quelle couleur laisser derrière soi ?
    lampe(-4.2, 3.4, -36.0, 12.5)
    ch["trois1"] = [W.verre(-10.6, 4.1, -36.0, J), W.verre(-14.8, 4.8, -38.0, P), [-19.4, 5.4, -40.4]]
    pose("dalle", -19.4, 5.4, -40.4, 30, l=3.8, p=3.8)
    lampe(-20.4, 5.4, -41.4, 11.0)
    ch["trois2"] = [W.verre(-23.2, 6.0, -44.0, T), W.verre(-27.0, 6.8, -47.2, J), [-31.4, 7.4, -50.4]]
    pose("dalle", -31.4, 7.4, -50.4, 30, l=3.8, p=3.8)
    lampe(-32.4, 7.4, -51.4, 11.0)
    ch["trois3"] = [W.verre(-35.0, 8.0, -54.2, P), W.verre(-38.8, 8.8, -57.4, T), [-43.4, 9.4, -61.0]]
    pose("place", -44.0, 9.4, -61.6, r=3.8, fond=5.0)
    pose("cadre_vide", -45.4, 9.4, -63.4, 38, l=3.8, h=4.8)
    ob("eclat", -44.0, -61.6, y=10.8, id=2, nom="Les trois lampes")
    # --- vers la dernière place : une lampe verte qui ne change pas
    lampe(2.8, 3.4, -39.2, 17.0, fixe=G)
    ch["verte"] = [W.verre(0, 4.2, -45.0, T, 1.5), W.verre(0, 5.1, -49.6, J, 1.5), [0, 6.0, -56.0]]
    O5 = (0.0, 6.0, -62.0)
    pose("place", *O5, r=9.5, fond=9.0)
    lampe(-3.4, 6.0, -60.0, 10.0, fixe=W_)
    maison(-6.0, 6.0, -65.6, 45, 2)
    maison(6.0, 6.0, -65.6, -45, 3)
    ob("arbre", 6.8, -59.0, y=5.9, taille=0.9)
    ob("toile", 0, -65.2, y=6.0, vers="dernier_crayon", angle=0)
    emp("reve", "lune", 4.0, 26.0, -96.0, 0)
    # --- des taches, qui aiment bien le noir : une de chaque encre
    k_t = 0
    for (x, y, z) in ((-3.4, 0, -3.6), (-29.0, 3.0, -0.5), (32.0, 2.2, -2.5), (-1.0, 3.4, -31.0), (1.5, 3.4, -38.1), (4.0, 6.0, -61.0)):
        ob("tache", x, z, y=y + 0.2, encre=("violet", "orange", "rouge", "vert", "bleu", "jaune")[k_t]); k_t += 1
    for (x, y, z, r, nb) in ((0, 0, 0.5, 4.0, 8), (O1[0], 3.0, 0, 4.2, 6), (O3[0], 2.2, 0, 4.2, 6), (0, 3.4, -33.6, 3.4, 6), (0, 6.0, -62.0, 5.4, 8), (-44.0, 9.4, -61.6, 2.4, 5)):
        W.rond(x, z, r, nb, y=y)
    for q in ch["jaune"][:-1] + ch["deux"][:-1] + ch["blanc"][:-1] + ch["trois1"][:-1] + ch["trois2"][:-1] + ch["trois3"][:-1] + ch["verte"][:-1]:
        ob("goutte", q[0], q[2], y=q[1] + 1.0)
    # --- d'autres fenêtres, au loin
    g = np.random.default_rng(3)
    for k in range(13):
        t, r = 2 * math.pi * k / 13 + g.uniform(-0.15, 0.15), g.uniform(62, 112)
        x, y, z = r * math.sin(t), g.uniform(-16, 14), -24 + r * 1.1 * math.cos(t)
        emp("pays", "ilot", x, y, z, g.uniform(0, 360), r=4.4, graine=k % 3)
        maison(x, y, z, math.degrees(t) + 180 + g.uniform(-40, 40), k % 4)
    emp("bourg", "banc", -7.6, 0.0, -0.8, 84)
    W.batir()
    W.ecrire(dict(titre="L'Essai de la nuit", arrivee=[0, 0.4, 4.4], arrivees=dict(dernier_crayon=[0, 6.4, -61.6, 0]), rayon=330, rayon_eclat=24, musique="dernier", ambiance="noir", lumiere=2,
                  fond=-20, sans_vent=1, retour="dernier",
                  vues=dict(arrivee=[[20.0, 16.0, 24.0], [0.0, 2.0, -20.0], [4.4, 3.2, 12.0], [-1.0, 2.0, -10.0]])))


# ------------------------------------------------------------------------------------------------ 3. l'essai au crayon : tout le voyage, empilé
def dernier_crayon():
    from pays import monte, points_plateaux
    from sepia import MARCHES_TOUR, H_TOUR, R_TOUR, axe
    W = Essai("dernier_crayon")
    ob, pose, emp = W.ob, W.pose, W.emprunte
    ch = W.chemins
    def maison(x, y, z, a, k):
        m = (dict(a=2.3, b=2.1, h=3.0, ht=2.8), dict(a=2.0, b=2.0, h=3.6, ht=3.0, toit="cone", chem=None), dict(a=2.5, b=2.1, h=3.2, ht=3.0), dict(a=2.2, b=2.0, h=4.6, ht=2.8, etages=2))[k]
        emp("bati", "maison", x, y, z, a, graine=20 + k, **m)
    # --- en bas, le Jardin
    emp("pays", "ilot", 0, 0, 34, 15, r=9.0, graine=2)
    maison(-5.2, 0, 35.5, 70, 1)
    ob("toile", 0, 42.0, y=0.0, vers="dernier_nuit", angle=180, retour=1)
    ob("arbre", 6.4, 36.6, y=-0.1, taille=0.9)
    ob("decor", -4.2, 29.4, y=-0.05, nom="buisson", taille=1.0)
    ob("decor", 6.9, 31.6, y=-0.05, nom="rocher", taille=0.9)
    ecrit(W, 3.0, 0, 30.6, -30, "« J'ai onze ans. Je veux mettre le monde entier sur une feuille. »", "« Il n'y a déjà plus de place, alors j'empile. »")
    # --- le grand chêne des Collines, sans ses feuilles, et le nid
    XC, YC, ZC = 0.0, -0.6, 15.5
    pl = monte(17.0, 1.7, 7, 1.4, 1.68, 1.3, 1.9, 104)
    emp("pays", "ilot", XC, YC, ZC, 60, r=6.5, graine=4)
    emp("pays", "grand_arbre", XC, YC, ZC, 0, h=17.0, r=1.7, plateaux=pl, couronne=5.4, feuillu=False)
    ch["chene"] = points_plateaux(17.0, 1.7, pl, XC, YC, ZC)
    xn = XC + 0.35 * 1.7 * math.sin(4.0)
    pose("nid", xn, YC + 17.45, ZC, 0)
    ob("eclat", xn, ZC, y=YC + 18.9, id=0, nom="Le nid du grand chêne")
    # --- le rocher aux lierres de la Vallée
    YR = 10.4
    emp("pays", "ilot", 0, YR, 1.6, 100, r=6.0, graine=6)
    emp("vallee", "roche_lierre", 0, YR, 1.0, 0, l=6.4, h=9.0, prof=4.8, fond=1.6, graine=4)
    ob("lierre", 0, 1.05, y=YR, id=0, l=4.6, h=9.0, angle=0)
    YH = YR + 9.0
    ch["lierre"] = [[0, YR, 1.0], [0, YH, -1.4]]
    ob("brasero", -1.3, -2.3, y=YH, id=0, haut=14.0, r=2.2)
    ecrit(W, 4.0, YR, 4.6, 20, "« Le lierre, je l'ai dessiné feuille par feuille. Il y en a quatre cent douze. »", "« Personne ne les comptera. »")
    # --- à l'est : les grands crayons
    emp("pays", "ilot", 9.2, YH - 1.0, -2.0, 30, r=3.2, graine=1)
    ob("bourgeon", 10.6, -3.0, y=YH - 1.0, id=0, force=27.0)
    C = [(13.8, 26.6, -5.4), (21.2, 28.3, -10.8), (27.8, 30.0, -3.8)]
    for k, (x, y, z) in enumerate(C):
        emp("grandpays", "crayon", x, y - 9.0, z, 20 * k, h=9.0, r=1.35, c=("e2503c", "4f7fd0", "f2b63c")[k], tete="gomme" if k == 2 else "plat")
    ch["crayons"] = [[*C[0]], W.verre(17.4, 27.4, -8.3, R), [*C[1]], W.verre(24.6, 29.1, -7.4, B_, va=[0, 1.6, 0], duree=5.0), [*C[2]]]
    ob("eclat", C[2][0], C[2][2], y=C[2][1] + 1.4, id=1, nom="Au bout des crayons")
    # --- la montgolfière de la Fête, puis les ombres des Coulisses
    BA = (-13.6, 25.2, -11.4)
    emp("fete", "montgolfiere", *BA, 0)
    om = [(-14.8, 26.0, -16.6), (-10.4, 27.9, -24.2)]
    for q in om:
        ob("ombre", q[0], q[2], y=q[1], r=1.4)
    ch["ombres"] = [[*om[0]], W.verre(-13.6, 27.0, -20.7, R), [*om[1]], W.verre(-6.6, 28.7, -27.2, G)]
    # --- la tour qui penche : une marche de bois, une marche de verre
    TX, TY, TZ = 4.0, 29.4, -34.0
    emp("pays", "ilot", TX, TY, TZ, 200, r=8.2, graine=8)
    emp("sepia", "tour_penchee", TX, TY, TZ, 0)
    pts = []
    for k, (a, y, _) in enumerate(MARCHES_TOUR):
        r = float(R_TOUR(y)) + (1.35 if y < 11 else 2.45)
        x, z = TX + float(axe(y)) + r * math.sin(math.radians(a)), TZ + r * math.cos(math.radians(a))
        if k in (2, 4, 6):
            pts.append(W.verre(x, TY + y, z, {2: R, 4: G, 6: B_}[k], 1.2))
        else:
            emp("sepia", "marche_tour", x, TY + y, z, 0, couche=1, ang=a, bras=round(r - float(R_TOUR(y)) + 0.2, 2))
            pts.append([round(x, 3), round(TY + y, 3), round(z, 3)])
    YT = TY + H_TOUR
    xg = TX + float(axe(H_TOUR))
    ch["tour"] = pts + [[round(xg + 2.6, 3), round(YT, 3), TZ]]
    ob("lampe", xg - 0.9, TZ, y=YT, id=1, portee=19.0)
    ecrit(W, TX - 4.4, TY, TZ + 5.4, -20, "« La tour penche. Tout le monde a ri. »", "« Je ne l'ai pas gommée. Elle a l'air de regarder quelque chose. »")
    # --- à l'ouest : la lune, en planant
    emp("pays", "ilot", -8.6, TY + 1.4, -40.4, 0, r=3.2, graine=3)
    ob("brasero", -9.0, -40.8, y=TY + 1.4, id=1, haut=22.0, r=2.3)
    L = (-36.0, 40.0, -56.0)
    emp("reve", "nuage", *L, 40, r=4.6, graine=2)
    emp("reve", "lune", L[0] - 2.5, L[1] + 9.0, L[2] - 5.5, 28)
    ob("eclat", L[0] - 0.6, L[2] - 0.6, y=L[1] + 1.4, id=2, nom="La lune de papier")
    ob("mouton", L[0] + 2.4, L[2] + 1.6, y=L[1], id=0, angle=60, force=16.0)
    # --- et tout en haut, le Bourg : une lampe, deux verres
    BO = (35.8, 50.0, -36.0)
    ch["bourg"] = [W.verre(13.8, 46.9, -37.0, J), W.verre(18.0, 47.9, -38.6, T), W.verre(22.0, 48.9, -36.8, J), [27.6, 50.0, -36.0]]
    emp("pays", "ilot", *BO, 40, r=9.5, graine=5)
    maison(BO[0] - 4.4, 50, BO[2] - 5.6, 35, 0)
    maison(BO[0] + 5.0, 50, BO[2] - 5.0, -40, 2)
    maison(BO[0] + 6.4, 50, BO[2] + 2.6, -100, 3)
    maison(BO[0] - 1.4, 50, BO[2] + 6.6, 185, 1)
    emp("pays", "ilot", BO[0] + 9.0, 46.0, BO[2] - 17.0, 0, r=6.4, graine=7)
    emp("bourg", "clocher", BO[0] + 9.0, 46.0, BO[2] - 17.0, 0)
    ob("toile", BO[0] + 0.3, BO[2] - 6.6, y=50.0, vers="dernier_page", angle=0)
    ecrit(W, BO[0] - 3.6, 50, BO[2] + 1.8, -70, "« Chez nous, tout en haut. C'est de là qu'on voit le mieux. »", "« Il y a des maisons, une place, un clocher. Mais personne dedans. Je ne sais pas dessiner les gens. »", "« Si. J'en ai fait un, une fois. Le tout premier. »")
    # --- des taille-crayons, bien sûr
    ob("taillecrayon", BO[0], BO[2] + 1.5, y=50.1)
    ob("buvard", 3.0, 17.6, y=YC + 0.2)
    ob("tache", TX - 5.6, TZ + 1.0, y=TY + 0.2)
    # --- quand un éclat est pris, un courant d'air dessine un raccourci
    E = "eclat:dernier_crayon:%d"
    ob("courant", 0, 0, y=0.0, cle=E % 0, v=14.0, pts=[[4.6, 1.8, 27.6], [9.0, 10.0, 20.0], [8.0, 19.0, 9.0], [4.4, 23.0, 2.0], [1.4, YH + 2.0, -1.6]], vue=[16.0, 14.0, 34.0, 4.0, 12.0, 12.0], dit="Un courant d'air monte du Jardin jusqu'au rocher aux lierres")
    ob("courant", 0, 0, y=0.0, cle=E % 1, v=14.0, pts=[[2.4, YH + 1.7, -3.0], [9.0, 27.0, -10.0], [13.0, 33.0, -20.0], [11.4, TY + 3.4, -28.6]], vue=[26.0, 32.0, 6.0, 8.0, 27.0, -16.0], dit="Un courant d'air monte du rocher jusqu'à la tour qui penche")
    ob("courant", 0, 0, y=0.0, cle=E % 2, v=16.0, pts=[[L[0] + 3.0, L[1] + 1.8, L[2] + 3.0], [-22.0, 50.0, -50.0], [-2.0, 60.0, -46.0], [18.0, 58.0, -40.0], [31.4, 52.4, -35.0]], vue=[-20.0, 58.0, -20.0, -2.0, 52.0, -44.0], dit="Un courant d'air descend de la lune jusqu'au Bourg")
    for (x, y, z, r, nb) in ((0, 0, 33, 4.2, 8), (0, YR, 5.2, 1.4, 4), (TX, TY, TZ, 7.4, 10), (BO[0], 50, BO[2], 3.2, 8), (L[0], L[1], L[2], 2.8, 6)):
        W.rond(x, z, r, nb, y=y)
    for q in ch["chene"][1:-1] + ch["ombres"] + ch["crayons"][:-1] + ch["bourg"][:-1] + pts[1::2]:
        ob("goutte", q[0], q[2], y=q[1] + 1.0)
    # --- au loin, ce qu'elle n'a pas eu la place d'empiler
    g = np.random.default_rng(12)
    for k in range(9):
        t, r = 2 * math.pi * k / 9 + g.uniform(-0.2, 0.2), g.uniform(66, 104)
        x, y, z = r * math.sin(t), g.uniform(-12, 62), -14 + r * math.cos(t)
        emp("pays", "ilot", x, y, z, g.uniform(0, 360), r=4.4, graine=k % 3)
        maison(x, y, z, math.degrees(t) + 180 + g.uniform(-40, 40), k % 4)
    emp("bourg", "banc", 5.0, 0.0, 34.0, 268)
    W.batir()
    W.ecrire(dict(titre="L'Essai au crayon", arrivee=[0, 0.4, 37.6], arrivees=dict(dernier_page=[BO[0], 50.4, BO[2] - 3.2, 0]), rayon=330, rayon_eclat=26, musique="dernier", ambiance="crayon", aspect=1, lumiere=1,
                  fond=-18, retour="dernier_nuit", vues=dict(arrivee=[[44.0, 34.0, 40.0], [4.0, 26.0, -14.0], [5.0, 3.6, 45.0], [0.0, 6.0, 10.0]])))


if __name__ == "__main__":
    for nom in sys.argv[1:] or ("dernier",):
        globals()[nom]()
