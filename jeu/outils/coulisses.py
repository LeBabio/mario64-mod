#!/usr/bin/env python3
"""
Les Coulisses (chapitre 4, le violet) : l'envers du monde. Une grande scène ronde, des décors en carton vus de derrière, des passerelles,
des dessous. Tout est au sol ou suspendu : pas de vide. Le sud est l'entrée ; le nord, la montagne en carton.

    python3 outils/coulisses.py
"""
import math

import numpy as np

import bati as B
from bati import Piece, maille, ry, smax
from bourg import P_, bruit2, lisse, pol
from pays import Pays, solide
from sculpture import V, anneau, boite, boudin, boule, chemin, fondre, oeuf, rot, tour, unir

R, HAUT, R_S, Y_S, Y_D = 44.0, 25.0, 12.0, 1.0, -7.0      # le hall, le plafond, la scène, sa hauteur, les dessous
CARTON, BOIS = "d2a877", ("b47d50", "a8714a", "bd8a5c", "9f6a45")
TRAPPE, MONTE = (-1.35, 4.5, 1.35, 7.2), (-1.8, -10.8, 1.8, -7.2)      # les deux trous de la scène (x0, z0, x1, z1)


# ------------------------------------------------------------------------------------------------ des surfaces sans volume
def nappe(tex, c, f, nu, nv, envers=False):
    """f(u, v) -> points, sur une grille ; regarde du côté de du x dv (ou de l'autre)."""
    u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1), indexing="ij")
    F = lambda a, b: np.stack(np.broadcast_arrays(*f(a, b)), -1).astype(float)
    p, e = F(u, v), 1e-4
    n = np.cross(F(u + e, v) - F(u - e, v), F(u, v + e) - F(u, v - e))
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    k = np.arange((nu + 1) * (nv + 1)).reshape(nu + 1, nv + 1)
    a, b, d, g = k[:-1, :-1].ravel(), k[1:, :-1].ravel(), k[1:, 1:].ravel(), k[:-1, 1:].ravel()
    t = np.concatenate([np.stack([a, d, b], 1), np.stack([a, g, d], 1)])
    if envers:
        n, t = -n, t[:, [0, 2, 1]]
    return Piece(tex, c, p.reshape(-1, 3), n.reshape(-1, 3), t)


def dur(*P):
    return [(k.v, k.n, k.t) for k in P]


def rangs(r, trous, larg, r0=0.0):
    """Un disque (percé) en rangées : (z0, z1, gauche à z0, gauche à z1, droite à z0, droite à z1)."""
    n = int(math.ceil(r / larg))
    out = []
    for i in range(-n, n):
        z0, z1 = i * larg, (i + 1) * larg
        w = [math.sqrt(max(0.0, r * r - z * z)) for z in (z0, z1)]
        if max(w) <= 0:
            continue
        L = [(-w[0], -w[1], w[0], w[1])]
        if r0 > 0 and min(abs(z0), abs(z1)) < r0 - 1e-6:
            c = [math.sqrt(max(0.0, r0 * r0 - z * z)) for z in (z0, z1)]
            L = [(-w[0], -w[1], -c[0], -c[1]), (c[0], c[1], w[0], w[1])]
        for (x0, a, x1, b) in trous:
            if z0 > a - 1e-6 and z1 < b + 1e-6:
                L = [q for (p0, p1, q0, q1) in L for q in ([(p0, p1, x0, x0), (x1, x1, q0, q1)] if p0 < x0 and q0 > x1 else [(p0, p1, q0, q1)])]
        out += [(z0, z1) + q for q in L]
    return out


def plancher(r, y, teintes, trous=(), larg=0.9, r0=0.0, jeu=0.03, graine=0, dessous=False, case=None):
    """Des planches, coupées à des longueurs différentes ; et la même chose en plein, pour les collisions."""
    g = np.random.default_rng(graine)
    par = {c: ([], []) for c in teintes}
    plein = ([], [])
    def pose(L, q):
        k = len(L[0]) * 4
        L[0].append(q)
        L[1].extend([(k, k + 2, k + 1), (k, k + 3, k + 2)])
    for (z0, z1, a0, a1, b0, b1) in rangs(r, trous, larg, r0):
        pose(plein, [(a0, y, z0), (a1, y, z1), (b1, y, z1), (b0, y, z0)])
        xs = [0.0]
        l = max(b0 - a0, b1 - a1, 0.1)
        while xs[-1] < 1:
            xs.append(min(1.0, xs[-1] + g.uniform(3.5, 7.5) / l))
        for u, v in zip(xs[:-1], xs[1:]):
            e = jeu / l
            u, v = u + e, v - e
            c = teintes[int(g.integers(len(teintes)))]        # (tiré avant de trier : chaque morceau du sol voit les mêmes planches)
            if v <= u:
                continue
            m = lambda p, q, k: p + (q - p) * k
            if case and tuple(int(np.clip(round(w / 28), -1, 1)) for w in (m(a0, b0, (u + v) / 2), z0)) != case:
                continue
            pose(par[c], [(m(a0, b0, u), y, z0 + jeu / 2), (m(a1, b1, u), y, z1 - jeu / 2), (m(a1, b1, v), y, z1 - jeu / 2), (m(a0, b0, v), y, z0 + jeu / 2)])
    def piece(c, L, dy=0.0):
        v = np.array(L[0], float).reshape(-1, 3) + V(0, dy, 0)
        t = np.array(L[1])
        return Piece("bois", c, v, np.tile(V(0, -1 if dessous else 1, 0), (len(v), 1)), t if not dessous else t[:, [0, 2, 1]])
    P = [piece(c, L) for c, L in par.items() if L[0]]
    if case:                                                 # (un morceau du sol : les planches seulement)
        return P, []
    fond = piece("4a3040", plein, 0.05 if dessous else -0.05)
    return P + [fond], dur(piece("ffffff", plein))


def cylindre(tex, c, r, y0, y1, dedans, n=72, a0=0.0, a1=360.0):
    A = lambda u: np.radians(a0 + (a1 - a0) * u)
    return nappe(tex, c, lambda u, v: (r * np.sin(A(u)), y0 + (y1 - y0) * v, r * np.cos(A(u))), n, 1, envers=dedans)


def tenture(r, y0, y1, c, a0, a1, plis, ourlet=None):
    """Un pan de velours, suspendu tout autour du hall."""
    A = lambda u: np.radians(a0 + (a1 - a0) * u)
    def f(u, v):
        q = r + (0.30 + 0.35 * (1 - v)) * np.sin(u * plis * 2 * np.pi) + 0.25 * np.sin(u * plis * 1.13 + 4 * v)
        return q * np.sin(A(u)), y0 + (y1 - y0) * v, q * np.cos(A(u))
    P = [nappe("uni", c, f, int(plis * 7), 4, envers=True)]
    if ourlet:
        P.append(nappe("uni", ourlet, lambda u, v: tuple(a * (1 if i == 1 else 0.996) for i, a in enumerate(f(u, v * 0.028))), int(plis * 7), 1, envers=True))
    return P


def pave(tex, c, lo, hi):
    lo, hi = V(*lo), V(*hi)
    v, n, t = [], [], []
    for ax in range(3):
        for s in (0, 1):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            k = len(v)
            for (a, b) in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = np.zeros(3)
                p[ax], p[u], p[w] = (lo, hi)[s][ax], (lo, hi)[a][u], (lo, hi)[b][w]
                v.append(p)
                q = np.zeros(3)
                q[ax] = 2 * s - 1
                n.append(q)
            t += [(k, k + 2, k + 1), (k, k + 3, k + 2)] if s else [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    return Piece(tex, c, np.array(v), np.array(n), np.array(t))


# ------------------------------------------------------------------------------------------------ le hall, la scène, les dessous
def sol(i, j):
    """Un neuvième du plancher : chaque morceau reçoit ses propres lumières."""
    return plancher(R + 0.8, 0.0, BOIS, larg=0.9, r0=R_S - 0.6, graine=1, case=(i, j))


def velours(i, n=12):
    a = 360.0 * i / n
    return tenture(R, 0.0, HAUT, ("8c4a9c", "7d428f", "9a55a6")[i % 3], a - 0.6, a + 360 / n + 0.6, 11, "e0a838"), []


def hall():
    P, S = plancher(R + 0.8, 0.0, BOIS, larg=0.9, r0=R_S - 0.6, graine=1)
    P = P[-1:]
    S += dur(cylindre("uni", "ffffff", R - 0.95, -1, HAUT + 6, True, 64))
    # le ciel, vu de derrière : des toiles cousues, tenues par des poutres
    for i in range(-4, 5):
        for j in range(-4, 5):
            if math.hypot(i, j) * 11.0 < R + 8:
                g = (i * 7 + j * 3) % 4
                P.append(pave("crepi", ("e9d9b6", "f0e3c4", "e2d0ab", "ecdcc0")[g], (11 * i - 5.42, HAUT, 11 * j - 5.42), (11 * i + 5.42, HAUT + 0.1, 11 * j + 5.42)))
    for i in range(-4, 4):
        x = 11 * i + 5.5
        w = math.sqrt(max(0, (R + 1) ** 2 - x * x))
        P += [pave("bois", "8a5c3c", (x - 0.22, HAUT - 0.7, -w), (x + 0.22, HAUT - 0.05, w)), pave("bois", "94643f", (-w, HAUT - 0.45, x - 0.16), (w, HAUT - 0.05, x + 0.16))]
    S += dur(pave("uni", "ffffff", (-R, HAUT, -R), (R, HAUT + 0.1, R)))
    return P, S


def scene():
    P, S = plancher(R_S, Y_S, ("cf9a62", "c48d57", "d8a56d", "bb8450"), (TRAPPE, MONTE), graine=2)
    P += [cylindre("uni", "7a3f86", R_S, 0.0, Y_S - 0.14, False), P_("uni", "e0a838", anneau((0, Y_S - 0.07, 0), R_S, 0.10), (-R_S - 0.3, Y_S - 0.3, -R_S - 0.3), (R_S + 0.3, Y_S + 0.2, R_S + 0.3), 0.12, 2600)]
    S += dur(cylindre("uni", "ffffff", R_S, -0.2, Y_S, False))
    for a in (0, 90, 270):                                   # trois petits escaliers
        for k in range(2):
            m = solide("bois", "a9714a", boite((0, 0.33 * (2 - k) / 2, 0.40 + 0.75 * k), (2.1, 0.33 * (2 - k) / 2 + 0.17, 0.42), 0.08), (-2.4, -0.5, -0.4), (2.4, 1.1, 1.9), 0.10, 260)
            P.append(m[0].place(ry(a) @ V(0, 0, R_S - 0.1), ry(a)))
            S.append((m[1][0] @ ry(a).T + ry(a) @ V(0, 0, R_S - 0.1), m[1][1] @ ry(a).T, m[1][2]))
    # la rampe : des coquilles qui éclairent, au bord sud
    f = lambda p: np.maximum(np.abs(np.linalg.norm(p - V(0, 0, 0.10), axis=1) - 0.42) - 0.045, np.maximum(-p[:, 2] - 0.02 + 0.10, -0.03 - p[:, 1]))
    coq, verre = P_("uni", "e0a838", f, (-0.5, -0.1, -0.1), (0.5, 0.6, 0.6), 0.05, 260), P_("verre", "ffe6a0", boule((0, 0.13, 0.16), 0.17), (-0.3, -0.1, -0.1), (0.3, 0.4, 0.4), 0.06, 120)
    for a in (-52, -40, -28, 28, 40, 52, 130, 145, 215, 230):
        x, z = pol(a, R_S - 0.75)
        P += [k.place((x, Y_S, z), ry(a)) for k in (coq, verre)]
    # des cadres autour des trous
    for (x0, z0, x1, z1) in (TRAPPE, MONTE):
        e = 0.13
        for (lo, hi) in (((x0 - e, z0 - e), (x1 + e, z0 + 0.02)), ((x0 - e, z1 - 0.02), (x1 + e, z1 + e)), ((x0 - e, z0), (x0 + 0.02, z1)), ((x1 - 0.02, z0), (x1 + e, z1))):
            P.append(pave("uni", "e0a838", (lo[0], Y_S - 0.42, lo[1]), (hi[0], Y_S + 0.03, hi[1])))
    # les dessous
    r = R_S - 0.7
    P += [cylindre("pierre", "9a8cae", r, Y_D, Y_S - 0.3, True)]
    Q, T = plancher(r + 0.05, Y_D, ("8f7f9e", "857694", "9988a6"), larg=0.9, graine=5)
    U, W_ = plancher(r + 0.3, Y_S - 0.35, ("7d5540", "74503c"), (TRAPPE, MONTE), graine=6, dessous=True)
    P += [Piece("pierre" if k.couleur != "4a3040" else "uni", k.couleur, k.v, k.n, k.t) for k in Q] + U
    S += T + dur(cylindre("uni", "ffffff", r, Y_D - 0.2, Y_S, True))
    return P, S


def pilier(h):
    f = tour([(-0.2, 0.55), (0.35, 0.5), (0.5, 0.33), (h - 0.6, 0.30), (h - 0.35, 0.5), (h, 0.55)])
    A = solide("uni", "c9b8dc", f, (-0.8, -0.3, -0.8), (0.8, h + 0.1, 0.8), 0.09, 700)
    return [A[0]], [A[1]]


def socle(h=3.6, r=1.3):
    A = solide("pierre", "b8a6cc", tour([(-0.1, r + 0.25), (0.25, r + 0.2), (0.45, r * 0.85), (h - 0.4, r * 0.85), (h - 0.2, r + 0.1), (h, r)]), (-r - 0.5, -0.2, -r - 0.5), (r + 0.5, h + 0.1, r + 0.5), 0.11, 800)
    return [A[0]], [A[1]]


# ------------------------------------------------------------------------------------------------ les décors en carton : le devant peint regarde vers -z, le derrière est nu
def panneau(f2, lo, hi, couches, pas=0.12, faces=1400):
    """Des tranches de carton : (couleur, forme en (x, y) ou None pour la forme entière, z0, z1)."""
    P = []
    for (c, g, z0, z1) in couches:
        h = f2 if g is None else (lambda p, g=g: np.maximum(f2(p) + 0.05, g(p)))
        f = lambda p, h=h, m=(z0 + z1) / 2, e=(z1 - z0) / 2: np.maximum(h(p), np.abs(p[:, 2] - m) - e)
        P.append(P_("uni", c, f, (lo[0], lo[1], z0 - 0.12), (hi[0], hi[1], z1 + 0.12), pas, faces))
    return P


def etais(xs, h, z=0.1, l=None):
    """Des béquilles de bois derrière un décor (côté +z)."""
    l = l or h * 0.36
    f = unir(*[u for x in xs for u in (boudin((x, 0, z + 0.05), (x, h, z + 0.05), 0.085), boudin((x, h * 0.82, z + 0.05), (x, 0.0, z + l), 0.085), boudin((x, 0.12, z), (x, 0.12, z + l), 0.085), boudin((x, h * 0.40, z), (x, h * 0.40, z + l * 0.5), 0.06))])
    return P_("bois", "a06c44", f, (min(xs) - 0.3, -0.2, z - 0.2), (max(xs) + 0.3, h + 0.2, z + l + 0.3), 0.09, 500 * len(xs))


def arbre_carton(h=9.0, l=5.0, graine=0, marches=(), c="5fa046"):
    g = np.random.default_rng(graine)
    L = [(g.uniform(-0.28, 0.28) * l, h * g.uniform(0.52, 0.86), l * g.uniform(0.22, 0.32)) for _ in range(7)] + [(0, h - l * 0.26, l * 0.26), (-l * 0.30, h * 0.55, l * 0.22), (l * 0.30, h * 0.58, l * 0.22)]
    disque = lambda x, y, r: (lambda p: np.hypot(p[:, 0] - x, p[:, 1] - y) - r)
    feuilles = unir(*[disque(*k) for k in L])
    tronc = lambda p: np.maximum(np.abs(p[:, 0]) - 0.42 - 0.5 * np.exp(-np.maximum(p[:, 1], 0) / 0.7), np.maximum(p[:, 1] - h * 0.7, -p[:, 1] - 0.1))
    tout = unir(feuilles, tronc)
    lo, hi = (-l * 0.72, -0.3), (l * 0.72, h + 0.4)
    clair = unir(*[disque(x - r * 0.2, y + r * 0.2, r * 0.62) for (x, y, r) in L[:8]])
    P = panneau(tout, lo, hi, [(CARTON, None, -0.03, 0.12)], 0.12, 1500)
    P += panneau(feuilles, lo, hi, [(c, None, -0.16, -0.03)], 0.12, 1200) + panneau(clair, lo, hi, [("86c257", None, -0.22, -0.15)], 0.12, 1000)
    P += panneau(lambda p: np.maximum(tronc(p), -feuilles(p)), lo, hi, [("8a5a3a", None, -0.14, -0.03)], 0.10, 300)
    P.append(etais([0.0], h * 0.62))
    S = [maille(lambda p: np.maximum(tout(p), np.abs(p[:, 2]) - 0.17), (lo[0], lo[1], -0.4), (hi[0], hi[1], 0.4), 0.2, 700)]
    for (x, y) in marches:                                   # des tasseaux où monter, derrière
        A = solide("bois", "c08a58", boite((x, y - 0.11, 0.95), (1.05, 0.11, 0.85), 0.06), (x - 1.3, y - 0.4, -0.1), (x + 1.3, y + 0.2, 2.1), 0.08, 300)
        eq = P_("bois", "8a5c3c", unir(*[boudin((x + s * 0.7, y - 0.2, 1.6), (x + s * 0.7, y - 1.0, 0.1), 0.06) for s in (-1, 1)]), (x - 1, y - 1.2, 0), (x + 1, y, 1.9), 0.07, 200)
        P += [A[0], eq]
        S.append(A[1])
    return P, S


def crete(l=11.0, h=4.8, creux=0.0, graine=0, c="7f9ad6"):
    """Une chaîne de montagnes en carton ; derrière (vers +z), une passerelle à la hauteur h, qu'on atteint par le creux."""
    g = np.random.default_rng(graine)
    a, b, k = g.uniform(0, 6, 3)
    def prof(x):
        pic = 1.7 + 1.5 * np.abs(np.sin(x * 0.62 + a)) + 0.6 * np.sin(x * 1.5 + b)
        return h + np.maximum(0.4, pic) * lisse(1.7, 3.0, np.abs(x - creux)) - 0.02
    f2 = lambda p: np.maximum((p[:, 1] - prof(p[:, 0])) * 0.62, np.maximum(np.abs(p[:, 0]) - l, -0.1 - p[:, 1]))
    lo, hi = (-l - 0.3, -0.3), (l + 0.3, h + 4.6)
    neige = lambda p: prof(p[:, 0]) - 1.15 - 0.35 * np.sin(p[:, 0] * 3.1 + k) - p[:, 1] + 99 * (np.abs(p[:, 0] - creux) < 2.4)
    strie = lambda p: np.abs(((p[:, 1] + 0.8 * np.abs(((p[:, 0] + a) % 3.4) - 1.7)) % 2.4) - 1.2) - 0.16
    P = panneau(f2, lo, hi, [(CARTON, None, -0.03, 0.12), (c, None, -0.16, -0.03), ("%02x%02x%02x" % tuple(int(int(c[i:i + 2], 16) * 0.86) for i in (0, 2, 4)), strie, -0.20, -0.14), ("f6f3fb", neige, -0.23, -0.14)], 0.13, 2000)
    deck = boite((0, h - 0.12, 1.25), (l, 0.12, 1.05), 0.05)
    A = solide("bois", "bd8a5c", deck, (-l - 0.2, h - 0.5, 0), (l + 0.2, h + 0.2, 2.5), 0.10, 700)
    P += [A[0], P_("bois", "94643f", unir(*[u for x in np.linspace(-l + 0.5, l - 0.5, max(3, int(l / 2.4))) for u in (boudin((x, 0, 2.1), (x, h - 0.2, 2.1), 0.11), boudin((x, h - 0.25, 0.2), (x, h - 0.25, 2.2), 0.09), boudin((x, 0.3, 2.1), (x, h - 0.6, 0.25), 0.07))]), (-l, -0.1, 0), (l, h + 0.1, 2.4), 0.10, 1600)]
    return P, [maille(lambda p: np.maximum(f2(p), np.abs(p[:, 2]) - 0.17), (lo[0], lo[1], -0.4), (hi[0], hi[1], 0.4), 0.24, 900), A[1]]


def chateau():
    """Une façade de château ; derrière, une tour de bois à grimper, haute de 8 m."""
    rect = lambda x, y, a, b: (lambda p: np.maximum(np.abs(p[:, 0] - x) - a, np.abs(p[:, 1] - y) - b))
    cren = lambda p: np.maximum(p[:, 1] - 8.9 + 0.9 * (((p[:, 0] + 0.6) % 2.4) > 1.2), np.maximum(np.abs(p[:, 0]) - 6.5, -0.1 - p[:, 1]))
    pointe = lambda x, y, l, h: (lambda p: np.maximum((np.abs(p[:, 0] - x) - l * (1 - (p[:, 1] - y) / h)) * 0.8, y - p[:, 1]))
    murs = unir(lambda p: np.maximum(cren(p), -np.maximum(np.abs(p[:, 0]) - 1.9, 8.1 - p[:, 1])), rect(-6.8, 5.6, 1.7, 5.7), rect(6.8, 5.0, 1.7, 5.1))
    toits = unir(pointe(-6.8, 11.2, 2.3, 3.6), pointe(6.8, 10.0, 2.3, 3.4))
    tout = unir(murs, toits)
    lo, hi = (-9.4, -0.3), (9.4, 15.2)
    arc = lambda x, y, a, h: (lambda p: np.maximum(np.where(p[:, 1] > y + h, np.hypot(p[:, 0] - x, p[:, 1] - y - h), np.abs(p[:, 0] - x)) - a, y - p[:, 1]))
    P = panneau(tout, lo, hi, [(CARTON, None, -0.03, 0.12)], 0.13, 2200) + panneau(murs, lo, hi, [("e9dcc4", None, -0.16, -0.03), ("6b4a3a", unir(arc(0, 0, 1.5, 2.0), arc(-6.8, 7.4, 0.5, 0.8), arc(6.8, 6.6, 0.5, 0.8), arc(-3.6, 4.6, 0.45, 0.8), arc(3.6, 4.6, 0.45, 0.8)), -0.22, -0.14),
                                                                                                    ("cdbda2", lambda p: np.maximum(np.abs((p[:, 1] % 1.5) - 0.75) - 0.09, np.sin(p[:, 0] * 2.2 + np.floor(p[:, 1] / 1.5) * 2) * 0.5), -0.19, -0.14)], 0.13, 2400)
    P += panneau(toits, lo, hi, [("6f7fc8", None, -0.18, -0.03)], 0.13, 500)
    P += [etais([-6.8, 6.8], 8.0)]
    t = solide("bois", "a9744c", boite((0, 3.9, 1.9), (2.3, 4.1, 1.55), 0.12), (-2.6, -0.4, 0.2), (2.6, 8.2, 3.7), 0.16, 900)
    P += [t[0], P_("bois", "7d5236", unir(*[boite((s * 2.2, 3.9, z), (0.16, 4.15, 0.16), 0.05) for s in (-1, 1) for z in (0.45, 3.4)], *[boite((0, y, 3.4), (2.3, 0.13, 0.14), 0.05) for y in (0.3, 7.7)]), (-2.6, -0.4, 0.1), (2.6, 8.3, 3.8), 0.09, 1200)]
    return P, [maille(lambda p: np.maximum(tout(p), np.abs(p[:, 2]) - 0.17), (lo[0], lo[1], -0.4), (hi[0], hi[1], 0.4), 0.26, 900), t[1]]


def toile_de_fond(l=9.0, h=11.0):
    """La grande toile derrière la scène, où l'on verra l'ombre. Le devant est vers +z."""
    T = [nappe("crepi", c, lambda u, v, d=d: ((2 * u - 1) * l, 0.7 + h * v, 0.10 * np.sin((2 * u - 1) * l * 1.4) * (1 - 0.6 * v) + d), 60, 6, envers=e) for (c, d, e) in (("f4ead2", 0.03, False), ("d8c39c", -0.03, True))]
    f = boite((0, h / 2 + 0.7, 0), (l, h / 2, 0.14), 0.04)
    A = [None, maille(f, (-l - 0.2, 0.4, -0.45), (l + 0.2, h + 1.0, 0.45), 0.24, 400)]
    bois = unir(*[boudin((s * (l + 0.35), 0, 0), (s * (l + 0.35), h + 1.6, 0), 0.17) for s in (-1, 1)], boudin((-l - 0.9, h + 1.35, 0), (l + 0.9, h + 1.35, 0), 0.20), *[boudin((s * (l + 0.35), h * 0.7, 0), (s * (l + 0.35), 0, -2.2), 0.12) for s in (-1, 1)],
                *[boudin((x, 0.8, -0.22), (x, h + 1.2, -0.22), 0.07) for x in (-l * 0.5, 0, l * 0.5)], boudin((-l, h * 0.55, -0.24), (l, h * 0.55, -0.24), 0.07))
    B_ = solide("bois", "8a5a38", bois, (-l - 1.2, -0.1, -2.5), (l + 1.2, h + 2, 0.4), 0.13, 3200, 0.24)
    return T + [B_[0]], [A[1], B_[1]]


def passerelle(pts):
    """Une passerelle suspendue : des planches, des cordes. Les points sont au milieu du plancher."""
    P, S = [], []
    for a, b in zip([V(*p) for p in pts[:-1]], [V(*p) for p in pts[1:]]):
        d = b - a
        l = float(np.linalg.norm(d))
        an = math.degrees(math.atan2(d[0], d[2]))
        M = ry(an)
        f = boite((0, -0.12, l / 2), (1.15, 0.12, l / 2 + 0.5), 0.06)
        A = solide("bois", "bd8a5c", f, (-1.4, -0.4, -0.7), (1.4, 0.2, l + 0.7), 0.12, 300)
        n = max(2, int(l / 2.4))
        c = unir(*[boudin((s * 1.1, 0, z), (s * 1.1, 1.05, z), 0.06) for s in (-1, 1) for z in np.linspace(0, l, n)], *[chemin([(s * 1.1, 1.05 - 0.10 * (k % 2), z) for k, z in enumerate(np.linspace(0, l, 2 * n - 1))], [0.045] * (2 * n - 1)) for s in (-1, 1)])
        h = unir(*[boudin((s * 1.1, 1.0, z), (s * 1.1, HAUT - a[1], z), 0.035) for s in (-1, 1) for z in np.linspace(l * 0.12, l * 0.88, 2)])
        P += [k.place(a, M) for k in (A[0], P_("bois", "8a5c3c", c, (-1.4, -0.1, -0.3), (1.4, 1.3, l + 0.3), 0.08, 1100), P_("uni", "d8b98a", h, (-1.3, 0.8, 0), (1.3, HAUT - a[1] + 0.2, l), 0.08, 420))]
        S.append((A[1][0] @ M.T + a, A[1][1] @ M.T, A[1][2]))
    return P, S


def suspendu(r=1.8, h=12.0, c="c08a58"):
    """Un plateau pendu par trois cordes."""
    A = solide("bois", c, smaxdisque(r), (-r - 0.2, -0.5, -r - 0.2), (r + 0.2, 0.2, r + 0.2), 0.10, 500)
    k = unir(*[boudin((r * 0.85 * math.cos(a), 0, r * 0.85 * math.sin(a)), (r * 0.5 * math.cos(a), h, r * 0.5 * math.sin(a)), 0.035) for a in (0.3, 2.4, 4.5)])
    return [A[0], P_("uni", "d8b98a", k, (-r, -0.1, -r), (r, h, r), 0.08, 420), P_("uni", "e0a838", anneau((0, -0.13, 0), r, 0.09), (-r - 0.2, -0.4, -r - 0.2), (r + 0.2, 0.2, r + 0.2), 0.08, 700)], [A[1]]


def smaxdisque(r, e=0.14):
    return lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - r, np.abs(p[:, 1] + e) - e, 0.06)


def nuage_carton(h=14.0):
    """Le grand nuage : on marche dessus (y = 0)."""
    bl = unir(*[oeuf((x, -0.75, z), (r, 0.85, r)) for (x, z, r) in ((0, 0, 2.3), (-2.2, 0.4, 1.6), (2.2, -0.3, 1.7), (0.6, 1.5, 1.6), (-0.7, -1.5, 1.6))])
    f = lambda p: smax(bl(p), p[:, 1], 0.12)
    A = solide("uni", "f7f0e2", f, (-4.4, -1.8, -3.6), (4.4, 0.2, 3.6), 0.14, 1600)
    k = unir(*[boudin((x, -0.1, z), (x, h, z), 0.04) for (x, z) in ((-2.6, 0.4), (2.7, -0.3), (0.4, 1.9))])
    return [A[0], P_("uni", "d8b98a", k, (-3, -0.2, -1), (3, h, 2.3), 0.09, 420)], [A[1]]


def lustre(h=9.0):
    """Le grand lustre, au-dessus de la scène : un plateau au milieu."""
    f = unir(anneau((0, 0.4, 0), 3.3, 0.13), anneau((0, 1.6, 0), 1.9, 0.10), *[boudin((3.3 * math.cos(a), 0.4, 3.3 * math.sin(a)), (0.9 * math.cos(a), -0.12, 0.9 * math.sin(a)), 0.09) for a in np.arange(6) * math.pi / 3],
              *[boudin((3.3 * math.cos(a), 0.4, 3.3 * math.sin(a)), (1.9 * math.cos(a), 1.6, 1.9 * math.sin(a)), 0.05) for a in np.arange(6) * math.pi / 3], *[boudin((1.9 * math.cos(a), 1.6, 1.9 * math.sin(a)), (0.1 * math.cos(a), h, 0.1 * math.sin(a)), 0.05) for a in np.arange(3) * 2.0944])
    A = solide("uni", "e8bf55", smaxdisque(1.7), (-2, -0.5, -2), (2, 0.2, 2), 0.09, 500)
    P = [P_("uni", "e0a838", f, (-3.6, -0.4, -3.6), (3.6, h, 3.6), 0.085, 5200), A[0]]
    fl, bo = P_("verre", "ffe08a", tour([(0.0, 0.02), (0.12, 0.10), (0.24, 0.07), (0.44, 0.01)]), (-0.2, -0.1, -0.2), (0.2, 0.5, 0.2), 0.05, 120), P_("uni", "f7ecd6", boudin((0, 0, 0), (0, 0.42, 0), 0.09), (-0.2, -0.1, -0.2), (0.2, 0.6, 0.2), 0.06, 80)
    for i in range(12):
        a = i * math.pi / 6
        q = V(3.3 * math.cos(a), 0.5, 3.3 * math.sin(a))
        P += [bo.place(q), fl.place(q + V(0, 0.45, 0))]
    return P, [A[1]]


def loge(r=5.2):
    """La loge de Garance : une petite tente ronde, la porte vers +z."""
    porte = lambda p: np.maximum(np.where(p[:, 1] > 2.4, np.hypot(p[:, 0], p[:, 1] - 2.4), np.abs(p[:, 0])) - 1.6, -p[:, 2])
    mur = lambda p: np.maximum(np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - r - 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 24)) - 0.15, np.maximum(p[:, 1] - 4.4, -0.3 - p[:, 1])), -porte(p))
    prof = lambda q: 4.3 + 4.0 * np.power(np.clip(1 - q / (r + 0.7), 0, 1), 1.4)
    toit = lambda p: np.maximum(np.abs(p[:, 1] - prof(np.hypot(p[:, 0], p[:, 2]))) * 0.6 - 0.11, np.hypot(p[:, 0], p[:, 2]) - r - 0.7)
    e = r + 1.0
    from fete import raies
    P = raies(mur, 12, "8d5fb0", "f1e4cf", (-e, -0.4, -e), (e, 4.6, e), 0.17, 6400) + raies(toit, 12, "f1e4cf", "8d5fb0", (-e, 4.0, -e), (e, 8.7, e), 0.18, 4200)
    P += [P_("uni", "e0a838", unir(boule((0, 8.5, 0), 0.3), lambda p: np.maximum(np.maximum(np.abs(np.where(p[:, 1] > 2.4, np.hypot(p[:, 0], p[:, 1] - 2.4), np.abs(p[:, 0])) - 1.68) - 0.10, np.abs(p[:, 2] - r) - 0.28), -0.1 - p[:, 1])), (-2.1, -0.2, -0.5), (2.1, 9.0, r + 0.5), 0.09, 1800)]
    # dedans : un lit, une table et ses pinceaux, un tapis, une bougie
    lit = unir(boite((0, 0.38, 0), (0.95, 0.30, 1.6), 0.14), boite((0, 0.85, -1.62), (1.05, 0.85, 0.12), 0.10), boite((0, 0.55, 1.62), (1.05, 0.50, 0.10), 0.08))
    L = solide("bois", "9a5f3c", lit, (-1.3, -0.1, -1.9), (1.3, 1.9, 1.9), 0.09, 1000)
    couv = lambda p: np.maximum(oeuf((0, 0.66, 0.32), (1.05, 0.46, 1.42))(p), 0.45 - p[:, 1])
    Q = [L[0], P_("uni", "8f6bc8", couv, (-1.2, 0.3, -1.3), (1.2, 1.3, 1.9), 0.08, 900), P_("uni", "fbf4e6", oeuf((0, 0.80, -1.18), (0.62, 0.17, 0.34)), (-0.8, 0.5, -1.6), (0.8, 1.1, -0.8), 0.06, 300)]
    M = ry(35)
    c = V(-1.6, 0, -2.4)
    P += [k.place(c, M) for k in Q]
    tb = solide("bois", "a8683c", unir(boite((0, 1.0, 0), (1.0, 0.07, 0.6), 0.05), *[boudin((s * 0.85, 0, t * 0.45), (s * 0.85, 1.0, t * 0.45), 0.07) for s in (-1, 1) for t in (-1, 1)]), (-1.2, -0.1, -0.8), (1.2, 1.2, 0.8), 0.07, 600)
    pa = [P_("uni", "f7f0e0", boite((-0.3, 1.09, 0.05), (0.34, 0.015, 0.26), 0.01, rot(0, 14, 0)), (-0.8, 1.0, -0.4), (0.2, 1.2, 0.5), 0.05, 60), P_("uni", "4f86c8", tour([(1.07, 0.13), (1.36, 0.15), (1.38, 0.12)], c=(0.55, 0, -0.1)), (0.3, 1.0, -0.4), (0.8, 1.5, 0.2), 0.05, 160),
          P_("bois", "d8a86a", unir(*[boudin((0.55, 1.2, -0.1), (0.55 + 0.18 * math.cos(a), 1.75, -0.1 + 0.18 * math.sin(a)), 0.022) for a in (0, 1.7, 3.6, 5)]), (0.2, 1.1, -0.5), (0.9, 1.9, 0.3), 0.05, 200)]
    Mt = ry(-70)
    ct = V(2.9, 0, -1.4)
    P += [k.place(ct, Mt) for k in [tb[0]] + pa]
    P.append(P_("uni", "d8c0e8", lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 2.6, np.abs(p[:, 1] - 0.03) - 0.05), (-2.8, -0.1, -2.8), (2.8, 0.2, 2.8), 0.12, 400))
    S = [maille(mur, (-e, -0.4, -e), (e, 4.6, e), 0.26, 2600), maille(toit, (-e, 4.0, -e), (e, 8.7, e), 0.30, 1500), (L[1][0] @ M.T + c, L[1][1] @ M.T, L[1][2]), (tb[1][0] @ Mt.T + ct, tb[1][1] @ Mt.T, tb[1][2])]
    return P, S


def echafaudage(h=8.0, l=2.2):
    f = unir(*[boudin((s * l, 0, t * l * 0.8), (s * l, h, t * l * 0.8), 0.10) for s in (-1, 1) for t in (-1, 1)], *[boudin((s * l, y, -l * 0.8), (s * l, y + 2.2, l * 0.8), 0.07) for s in (-1, 1) for y in np.arange(0.4, h - 2.2, 2.4)],
             *[boudin((-l, y + 2.2, t * l * 0.8), (l, y, t * l * 0.8), 0.07) for t in (-1, 1) for y in np.arange(0.4, h - 2.2, 2.4)])
    d = solide("bois", "bd8a5c", boite((0, h - 0.13, 0), (l + 0.35, 0.13, l * 0.8 + 0.35), 0.06), (-l - 0.6, h - 0.5, -l - 0.3), (l + 0.6, h + 0.2, l + 0.3), 0.10, 400)
    c = maille(unir(*[boudin((s * l, 0, t * l * 0.8), (s * l, h - 0.3, t * l * 0.8), 0.16) for s in (-1, 1) for t in (-1, 1)]), (-l - 0.3, -0.2, -l), (l + 0.3, h, l), 0.2, 260)
    return [d[0], P_("bois", "8a5c3c", f, (-l - 0.3, -0.2, -l), (l + 0.3, h + 0.1, l), 0.09, 2200)], [d[1], c]


def malle(l=1.0, h=0.7, c="a8583c"):
    """Une malle de théâtre, bombée, cerclée d'or."""
    f = fondre(0.05, boite((0, h * 0.5, 0), (l, h * 0.5, l * 0.62), 0.08), lambda p: np.maximum(np.hypot((p[:, 1] - h * 0.92) * 1.5, p[:, 2]) - l * 0.62, np.abs(p[:, 0]) - l))
    A = solide("bois", c, f, (-l - 0.2, -0.1, -l), (l + 0.2, h * 1.7, l), 0.08, 700)
    o = lambda p: np.maximum(f(p) - 0.035, np.minimum(np.abs(np.abs(p[:, 0]) - l * 0.6) - 0.07, np.abs(p[:, 1] - h * 0.95) - 0.05))
    return [A[0], P_("uni", "e0a838", o, (-l - 0.2, -0.1, -l), (l + 0.2, h * 1.7, l), 0.06, 900)], [A[1]]


def mannequin(c="c05a72", graine=0):
    """Un buste de couturière, avec un costume."""
    f = tour([(0.72, 0.05), (0.80, 0.30), (1.05, 0.24), (1.35, 0.32), (1.55, 0.20), (1.66, 0.09), (1.78, 0.08)], zplat=0.75)
    j = tour([(0.18, 0.62), (0.24, 0.63), (0.6, 0.45), (0.92, 0.27), (1.0, 0.2)], plis=9, creux=0.05)
    P = [P_("uni", c, fondre(0.03, f, j), (-0.8, 0, -0.8), (0.8, 1.8, 0.8), 0.06, 1000), P_("bois", "7d5236", unir(boudin((0, 0, 0), (0, 0.4, 0), 0.05), boule((0, 1.86, 0), 0.10), tour([(0, 0.32), (0.06, 0.3)])), (-0.4, -0.05, -0.4), (0.4, 2.1, 0.4), 0.06, 260)]
    if graine % 2:
        P.append(P_("uni", "f2b63c", unir(tour([(1.96, 0.34), (1.99, 0.34)]), tour([(1.97, 0.19), (2.20, 0.16), (2.22, 0.1)])), (-0.5, 1.9, -0.5), (0.5, 2.4, 0.5), 0.05, 400))
    return P, [maille(boudin((0, 0.2, 0), (0, 1.7, 0), 0.34), (-0.5, -0.3, -0.5), (0.5, 2.2, 0.5), 0.16, 120)]


def sac_de_sable(h=10.0, c="c9a77a"):
    f = fondre(0.05, oeuf((0, 0.45, 0), (0.34, 0.5, 0.34)), boudin((0, 0.85, 0), (0, 1.05, 0), 0.10, 0.14))
    return [P_("crepi", c, f, (-0.5, -0.2, -0.5), (0.5, 1.3, 0.5), 0.07, 420), P_("uni", "d8b98a", boudin((0, 0.9, 0), (0, h, 0), 0.04), (-0.15, 0.8, -0.15), (0.15, h, 0.15), 0.07, 120)], []


def lune_decor():
    """Une grande lune en carton, oubliée contre un mur."""
    d = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 3.0) - 3.0, 2.55 - np.hypot(p[:, 0] - 1.5, p[:, 1] - 3.5))
    P = panneau(d, (-3.3, -0.2), (3.3, 6.3), [(CARTON, None, -0.03, 0.14), ("f3d77c", None, -0.18, -0.03)], 0.11, 1200) + [etais([-1.9], 4.0)]
    return P, [maille(lambda p: np.maximum(d(p), np.abs(p[:, 2]) - 0.18), (-3.3, -0.2, -0.4), (3.3, 6.3, 0.4), 0.2, 500)]


def coulisses():
    W = Pays("coulisses", R + 2, lambda x, z: 0.0 * x, lambda x, z: (9 + 0 * x,) * 3)
    ob = W.ob
    def pose(f, x, z, a=0, y=0.0, mod="coulisses", **k):
        W.plan.append((mod, f, k, x, z, a, y, {}))
    pose("hall", 0, 0)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            pose("sol", 0, 0, i=i, j=j)
    for i in range(12):
        pose("velours", 0, 0, i=i)
        a = math.radians(30 * i + 15)
        ob("lumiere", 38.0 * math.sin(a), 38.0 * math.cos(a), y=3.0, couleur=("ffb27a", "ff9ac0")[i % 2], portee=20.0, force=7.0)
    pose("scene", 0, 0)
    pose("toile_de_fond", 0, -14.2)
    ob("silhouette", 0, -13.95, y=1.3)
    ob("sortie", 0, 42.2, vers="galerie")
    # la forêt de carton : les devants sont pour la scène, nous on arrive par-derrière
    arbres = [(-6.6, 31.5, 8.0, 5.0, "5fa046"), (6.8, 32.0, 9.0, 5.4, "79ae48"), (-14.5, 30.0, 7.0, 4.6, "4f9250"), (14.5, 28.5, 8.0, 5.0, "5fa046"), (-11.8, 25.0, 9.5, 5.4, "79ae48"), (5.6, 25.5, 8.5, 5.0, "4f9250"), (12.6, 21.5, 9.0, 5.2, "79ae48")]
    for k, (x, z, h, l, c) in enumerate(arbres):
        pose("arbre_carton", x, z, (6, -5, 14, -14, 8, -4, -10)[k], h=h, l=l, graine=k, c=c)
    G = (-6.6, 20.0)
    marches = ((1.7, 2.3), (-1.7, 4.6), (1.7, 6.9), (-1.7, 9.2), (0.9, 11.5))
    pose("arbre_carton", *G, 0, h=12.6, l=7.2, graine=11, marches=marches, c="5fa046")
    W.chemins["arbre"] = [[G[0] + x, y, G[1] + 0.95] for (x, y) in marches]
    ob("eclat", G[0] + 0.9, G[1] + 0.95, y=11.5 + 1.35, id=0, nom="La cime de carton")
    for (x, y) in marches[:-1]:
        ob("goutte", G[0] + x, G[1] + 0.95, y=y + 0.7)
    # la montagne de carton, crête après crête
    cretes = [(-20.0, 11.0, 2.4, 4.0), (-23.4, 9.5, 4.8, -4.0), (-26.8, 8.2, 7.2, 3.2), (-30.2, 6.8, 9.6, -2.6), (-33.6, 5.6, 12.0, 0.4)]
    for k, (z, l, h, c) in enumerate(cretes):                # (retournées : le devant est vers le sud)
        pose("crete", 0, z, 180, l=l, h=h, creux=-c, graine=k + 2, c=("8fb0e0", "7f9ad6", "7487c8", "6b78ba", "6169ab")[k])
    mt, sol = [], 0.0                                          # une malle au pied de chaque crête : sans elle, c'est trop haut d'un saut
    for (z, l, h, c), z0 in zip(cretes, [-18.4] + [q[0] - 1.25 for q in cretes]):
        pose("malle", c, z0, (z * 7) % 20 - 10, sol, l=1.2, h=0.8, c=("a8583c", "5f7fb8", "6f9a58", "c08a3c", "8d5fb0")[len(mt) // 2])
        mt += [[c, sol + 1.2, z0], [c - (1.5 if h > 11 else 0), h, z - 1.25]]          # (en haut, à côté du projecteur)
        sol = h
    W.chemins["montagne"] = mt
    for (z, l, h, c) in cretes[:-1]:
        W.file([(c, z - 1.25), (0, z - 1.25), (-c, z - 1.25)], 3, y=h)
    ob("projecteur", 0.2, -34.9, y=12.0, id=2, vise=[0, 1.0, 0])
    # la passerelle, jusqu'au bout des cintres
    pas = [(6.2, 12.2, -34.9), (19.0, 12.4, -31.0), (30.0, 12.4, -19.0)]
    pose("passerelle", 0, 0, pts=tuple(pas))
    W.chemins["passerelle"] = [list(p) for p in pas]
    W.file([(8, -34.4), (19, -31), (29, -20)], 6, y=12.4)
    ob("levier", 30.35, -19.6, y=12.4, id=2)
    # d'ombre en ombre, jusqu'au lustre
    LU, n = (0.0, 14.6, 0.0), 6
    om = []
    for k in range(1, n):
        u = k / n
        q = 1.6 * math.sin(k * 2.0)
        om.append([round(30 * (1 - u) + q * 0.53, 2), round(12.4 + (LU[1] - 12.4) * u + 0.3, 2), round(-19 * (1 - u) + q * 0.84, 2)])
    for p in om:
        ob("ombre", p[0], p[2], y=p[1], r=1.5)
    W.chemins["ombres"] = [list(pas[-1])] + om + [list(LU)]
    pose("lustre", LU[0], LU[2], 0, LU[1], h=HAUT - LU[1])
    ob("eclat", LU[0], LU[2], y=LU[1] + 1.4, id=2, nom="Le grand lustre")
    # le château, à l'ouest de la montagne
    C, ca = (-27.0, -17.0), 57.8 + 180
    pose("chateau", *C, ca)
    loc = lambda x, z: (C[0] + x * math.cos(math.radians(ca)) + z * math.sin(math.radians(ca)), C[1] - x * math.sin(math.radians(ca)) + z * math.cos(math.radians(ca)))
    x, z = loc(0, 3.5)
    ob("lierre", x, z, y=0.0, id=0, l=3.6, h=8.0, angle=ca)
    x, z = loc(-0.7, 1.3)
    ob("projecteur", x, z, y=8.0, id=0, vise=[0, 1.0, 0])
    x, z = loc(1.55, 2.4)
    ob("levier", x, z, y=8.0, id=1)
    W.chemins["chateau"] = [[*np.round(loc(0, 3.9), 2).tolist()], [*np.round(loc(0, 2.2), 2).tolist()], [*np.round(loc(1.0, 2.5), 2).tolist()]]
    # le magasin des décors, à l'est : le poêle, et ce qu'on atteint en planant
    ob("brasero", 30.0, 9.0, y=0.0, id=0, haut=17.0, r=2.4)
    pose("echafaudage", 25.5, -9.0, 20, h=8.0)
    ob("projecteur", 25.2, -9.4, y=8.0, id=1, vise=[0, 1.0, 0])
    pose("suspendu", 21.5, 27.0, 0, 7.0, h=HAUT - 7.0)
    ob("eclat", 21.5, 27.0, y=8.4, id=6, nom="La nacelle du décorateur")
    W.chemins["vol"] = [[30.0, 0.0, 9.0], [25.5, 8.0, -9.0], [21.5, 7.0, 27.0]]
    # trois décors dans les cintres, et le grand nuage
    ci = [(-17.8, 1.7, 13.0, "soleil"), (-21.2, 3.4, 16.4, "lune"), (-25.4, 5.1, 14.6, "nuage")]
    for k, (x, y, z, f) in enumerate(ci):
        ob("cintre", x, z, y=y, id=k, forme=f, haut=11.5, r=1.8)
    pose("nuage_carton", -29.6, 19.0, 20, 6.8, h=HAUT - 6.8)
    ob("eclat", -29.6, 19.0, y=8.2, id=1, nom="Le nuage en carton")
    W.chemins["cintres"] = [[x, y, z] for (x, y, z, f) in ci] + [[-29.6, 6.8, 19.0]]
    ob("levier", 11.6, 23.4, id=0)
    # la loge
    L = (-35.0, 2.0)
    pose("loge", *L, 90)
    ob("rideau", L[0] + 5.2, L[1], id=0, l=3.4, h=4.0, angle=90, teinte="8a4fae")
    ob("lit", L[0] - 2.4, L[1] + 1.6, y=0.0, vers="reve", verbe="écouter Garance dormir", portee=2.8)
    ob("lumiere", L[0], L[1], y=3.2, couleur="ffce90", portee=9.0, force=7.0)
    # les dessous de la scène
    ob("grille", 0, 5.85, y=Y_S, plat=True, l=2.7, h=2.7)
    ob("grille", 0, 0.9, y=Y_D, l=22.4, h=7.7)
    ob("rideau", 0, -5.4, y=Y_D, id=1, l=19.8, h=7.4, teinte="7d4aa0")
    ob("nacelle", 0, -9.0, y=Y_S, vers=[0, Y_D - Y_S + 0.05, 0], duree=11.0, r=1.62, teinte="8d5fb0")
    for (x, z) in ((-6, 4.5), (6, 4.5), (-4.2, 8.6), (4.2, 8.6), (-7.5, -2.2), (7.5, -2.2)):
        pose("pilier", x, z, 0, Y_D, h=7.6)
    pose("socle", 0, -2.2, 0, Y_D, h=4.2)
    for s in (-1, 1):
        ob("ombre", s * 5.9, -0.8, y=Y_D + 1.5, r=1.3)          # (derrière la grille, qui est à z = 0,9)
        ob("ombre", s * 3.4, -3.3, y=Y_D + 3.0, r=1.2)
    W.chemins["socle"] = [[-5.9, Y_D + 1.5, -0.8], [-3.4, Y_D + 3.0, -3.3], [0, Y_D + 4.2, -2.2]]
    ob("eclat", 0, -2.2, y=Y_D + 4.2 + 1.35, id=3, nom="Les dessous de la scène")
    for (x, z, c) in ((0, 6, "c9a6ff"), (-5, -2, "ffc890"), (5, -2, "ffc890"), (0, -8.6, "c9a6ff")):
        ob("lumiere", x, z, y=Y_D + 3.6, couleur=c, portee=12.0, force=7.0)
    for (x, z, e) in ((-5, 2.8, "violet"), (5.5, 2.4, "jaune")):
        ob("tache", x, z, y=Y_D + 0.2, encre=e)
    # le violet, les mots, les gouttes
    ob("voiles", 0, -3.6, y=Y_S)                                # le violet : un voile bleu, un voile rouge, l'un sur l'autre
    ob("mot", 3.8, 41.2, id=0, angle=185)
    ob("mot", 0, -14.75, id=1, angle=180)
    ob("mot", -9.6, 4.6, y=Y_D, id=2, angle=115)
    ob("mot", L[0] - 0.6, L[1] - 4.6, id=3, angle=8)
    ob("eclat", -24.5, 5.5, y=1.5, id=4, nom="Les mots cachés", condition="mots")
    ob("eclat", L[0] + 10.0, L[1] - 4.8, y=1.4, id=7, nom="À finir plus tard", condition="fusain3")
    ob("poursuite", 0.8, 32.6, y=0.0, angle=30)
    ob("eclat", 0, 16.0, y=1.5, id=5, nom="Les perles", condition="perles")
    for (x, y, z) in ((-14.0, 1.0, 32.6), (6.5, 1.0, -16.4), (-8.6, 5.8, -24.6), (19.0, 13.5, -31.0), (36.5, 2.9, -3.0), (-8.2, Y_D + 1.0, 6.4), (-39.0, 1.0, 16.0), (25.5, 1.0, -9.0)):
        ob("perle", x, z, y=y)
    # du désordre : malles, costumes, sacs de sable, une lune oubliée
    pose("malle", 36.5, -3.0, 20, l=1.5, h=1.1)
    for k, (x, z, a, l) in enumerate(((34.0, 1.0, 60, 1.1), (38.5, 3.5, 100, 1.2), (24.0, 14.0, 15, 1.0), (36.0, 16.5, 200, 1.3), (33.0, 19.0, 130, 0.9), (-20.5, 27.5, 30, 1.1), (-34.5, 11.8, 80, 1.0), (-30.0, -4.8, 140, 1.1), (16.5, -14.5, 50, 1.0), (10.0, 37.5, 200, 1.0), (-10.5, 37.0, 160, 1.1))):
        pose("malle", x, z, a, l=l, h=l * 0.75, c=("a8583c", "5f7fb8", "6f9a58", "c08a3c")[k % 4])
    for k, (x, z, a) in enumerate(((38.0, 9.5, 250), (39.0, 11.8, 230), (37.5, 13.6, 215), (-32.0, 10.0, 30), (-29.6, 10.8, 20), (-37.5, -6.0, 60), (-35.4, -7.6, 50))):
        pose("mannequin", x, z, a, c=("c05a72", "4f86c8", "e0a838", "6fa058", "8d5fb0")[k % 5], graine=k)
    for k, (x, y, z) in enumerate(((-10, 9, 12), (12, 11, 10), (17, 8, 2), (-19, 10, -4), (-13, 13, -10), (14, 15, -16), (30, 13, 24), (-24, 14, 30), (4, 14, 24), (-3, 16, 33), (36, 12, -14), (-38, 12, -14))):
        pose("sac_de_sable", x, z, k * 40, y, h=HAUT - y)
    pose("lune_decor", 36.0, 24.0, 235)
    for (x, z) in ((-2.9, 36), (2.9, 36), (-3.0, 27.5), (3.0, 20.5), (-14.5, 5.5), (14.5, 5.5), (-14.5, -7.5), (14.5, -7.5), (-27.0, 4.6), (-27.0, -0.6), (27.0, 4.0), (34, 12), (-20.5, -25), (13.5, -24), (-12, 14)):
        ob("decor", x, z, nom="lanterne", taille=0.95, solide=0.2)
        ob("lumiere", x, z, 2.6, couleur="ffc98a", portee=12.0, force=5.5)
    for (x, y, z) in ((0, 14, 0), (0, 15, 25), (-26, 14, 10), (27, 14, 8), (0, 15, -27), (26, 15, -24), (-27, 13, -18)):
        ob("lumiere", x, z, y=y, couleur="d9c0ff", portee=24.0, force=6.0)
    # derrière la toile : les jaunes, tombées des projecteurs ; une bleue et une violette, venues d'ailleurs
    for (x, z, e) in ((-13, 9.5, "jaune"), (13, 13, "jaune"), (19, -4, "jaune"), (-20, -2, "violet"), (8, 28, "bleu")):
        ob("tache", x, z, 0.2, encre=e)
    ob("gomme", 0, 23.0, 1.0)
    for (x, z) in ((-22.4, -15.6), (29.0, 18.4)):                                    # les Faufils : dans les coins, loin des lanternes
        ob("faufil", x, z, 0.3)
    for (pts, nb) in (([(0, 38), (0, 30), (0, 17)], 7), ([(14, 0), (20, 4), (28, 8)], 5), ([(-14, 0), (-21, 1), (-28, 2)], 5), ([(-14, -8), (-18, -17), (-10, -18.5)], 5)):
        W.file(pts, nb, y=0.0)
    W.rond(0, 0, 9.0, 12, y=Y_S)
    W.rond(30, 9, 3.4, 6, y=0.0)
    for (x, z) in ((23, 18), (24.4, 18.6), (-24, 24), (18, -18), (-16, -11), (32, -9)):
        ob("caisse", x, z)
    for (x, z, a) in ((6.0, 37.4, 258), (5.4, 18.8, 196), (-5.4, 18.8, 164)):            # près de l'entrée ; et deux au premier rang
        pose("banc", x, z, a, 0.0, "bourg")
    W.batir()
    W.ecrire(dict(titre="Les Coulisses", arrivee=[0, 0.4, 39.0], rayon=120, rayon_eclat=22, musique="coulisses", ambiance="coulisses", fond=-30))


if __name__ == "__main__":
    coulisses()
