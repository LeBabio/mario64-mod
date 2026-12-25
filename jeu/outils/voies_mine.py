"""
Les voies de la Mine, en bois et en fer : rails, traverses, ponts, tréteaux, tremplins, butoirs. (Le tracé : reseau_mine.py ; la roche : grotte.py.)
Des boîtes, beaucoup, fabriquées d'un coup : chaque boîte = un centre, trois axes, trois demi-tailles.
"""
import math

import numpy as np

import grotte as G
import reseau_mine as R
from sculpture import V

HAUT_RAIL = 0.19                                                                  # comme RAIL, dans scripts/wagonnet.gd
_F = [(0, 1, 2, 1), (0, 1, 2, -1), (1, 2, 0, 1), (1, 2, 0, -1), (2, 0, 1, 1), (2, 0, 1, -1)]


class Boites:
    def __init__(self):
        self.L = {}

    def mets(self, tex, c, centre, axes, demi, sans=()):
        """axes : 3 vecteurs (colonnes x, y, z de la boîte)."""
        self.L.setdefault((tex, c), []).append((np.asarray(centre, float), np.asarray(axes, float), np.asarray(demi, float), tuple(sans)))

    def poutre(self, tex, c, a, b, l, h=None, droit=(0, 1, 0)):
        a, b = V(*a), V(*b)
        z = b - a
        n = np.linalg.norm(z)
        if n < 1e-6:
            return
        z = z / n
        x = np.cross(V(*droit), z)
        if np.linalg.norm(x) < 1e-3:
            x = np.cross(V(1, 0, 0.2), z)
        x = x / np.linalg.norm(x)
        self.mets(tex, c, (a + b) / 2, (x, np.cross(z, x), z), (l / 2, (h or l) / 2, n / 2))

    def pieces(self, m=24.0):
        """(texture, points, normales, couleurs, triangles), par carrés de m mètres : on ne dessine que ce qu'on voit."""
        gr = {}
        for (tex, c), L in self.L.items():
            for q in L:
                gr.setdefault((tex, int(q[0][0] // m), int(q[0][2] // m), int(q[0][1] // 16)), []).append((c, q))
        for (tex, *_), L in gr.items():
            vs, ns, cs, ts, k = [], [], [], [], 0
            for c, (p, A, d, sans) in L:
                rgb = [int(c[i:i + 2], 16) for i in (0, 2, 4)] + [0]
                for f, (i, j, l, s) in enumerate(_F):
                    if f in sans:
                        continue
                    n = A[l] * s
                    u, w = A[i] * d[i], A[j] * d[j] * s
                    o = p + A[l] * d[l] * s
                    vs += [o - u - w, o + u - w, o + u + w, o - u + w]
                    ns += [n] * 4
                    cs += [rgb] * 4
                    ts += [(k, k + 2, k + 1), (k, k + 3, k + 2)]
                    k += 4
            yield tex, np.array(vs), np.array(ns), np.array(cs), np.array(ts)


def rayon_bas(p, maxi=34.0):
    """À quelle profondeur est la roche, sous ces points ?"""
    d = np.full(len(p), maxi)
    reste = np.ones(len(p), bool)
    for h in np.arange(0.35, maxi, 0.35):
        q = p[reste] - V(0, h, 0)
        r = G.champ(q) < 0
        i = np.nonzero(reste)[0]
        d[i[r]] = h
        reste[i[r]] = False
        if not reste.any():
            break
    return d


BOIS = ("8f6038", "845630", "9a6a40")
COUL = dict(tremplin="4f86c8", trou="5faa4c")


def construire():
    B = Boites()
    ponts = []                                                                     # de quoi marcher : (a, b, latéral, demi-largeur gauche, droite)
    g = np.random.default_rng(3)
    tout = [(k, R.voie(k)) for k in R.VOIES]
    infos = {}
    for nom, P in tout:
        l = R.longueurs(P)
        T = np.gradient(P, axis=0)
        T /= np.linalg.norm(T, axis=1)[:, None]
        X = np.stack([T[:, 2], np.zeros(len(P)), -T[:, 0]], 1)                     # vers la gauche de la voie (x)
        X /= np.linalg.norm(X, axis=1)[:, None]
        Y = np.cross(T, X)
        vide = R.dans_un_trou(nom)
        bas = np.minimum(rayon_bas(P + V(0, 0.3, 0)), np.minimum(rayon_bas(P + X * 1.2 + V(0, 0.3, 0)), rayon_bas(P - X * 1.2 + V(0, 0.3, 0))) + 1.2) - 0.3
        pont = bas > 0.75
        for _ in range(3):                                                         # (un pont commence un peu avant le vide)
            pont = pont | np.roll(pont, 1) | np.roll(pont, -1)
        spirale = np.hypot(P[:, 0] - R.C_PUITS[0], P[:, 2] - R.C_PUITS[1]) < 16
        infos[nom] = dict(P=P, l=l, bas=bas, pont=pont)
        ou = lambda s: (np.array([np.interp(s, l, P[:, i]) for i in range(3)]), int(np.argmin(np.abs(l - s))))
        # --- les rails : une boîte par mètre, un peu plus longue pour qu'elles se touchent
        pas = 2
        for i in range(0, len(P) - 1, pas):
            j = min(len(P) - 1, i + pas)
            if vide[i:j + 1].any():
                if vide[i] or vide[min(i + 1, j)]:
                    continue
                j = i + 1
            for s in (-1, 1):
                a, b = P[i] + X[i] * 0.55 * s, P[j] + X[j] * 0.55 * s
                z = b - a
                n = np.linalg.norm(z)
                z = z / n
                x = np.cross(V(0, 1, 0), z)
                x /= np.linalg.norm(x)
                B.mets("uni", "8a96ac", (a + b) / 2 + V(0, 0.125, 0), (x, np.cross(z, x), z), (0.05, 0.065, n / 2 + 0.02), (1, 3) if False else ())
        # --- les traverses, ou les planches du pont
        s = 0.3
        while s < l[-1]:
            q, i = ou(s)
            if not vide[i]:
                genre = next((t[2] for t in R.trous(nom) if abs(s - t[0]) < 3.0 or abs(s - t[1]) < 3.0), None)
                if pont[i]:
                    if spirale[i]:                                                 # sur la spirale, le plancher va jusque vers la paroi
                        dehors = np.sign(np.dot(X[i], P[i] - V(R.C_PUITS[0], P[i][1], R.C_PUITS[1])))
                        c, lg = q + X[i] * dehors * 0.45, 1.85
                    else:
                        c, lg = q, 1.35
                    e = g.uniform(-0.06, 0.06)
                    B.mets("bois", COUL[genre] if genre and int(s / 0.5) % 2 else BOIS[g.integers(3)], c + X[i] * e - Y[i] * 0.05, (X[i], Y[i], T[i]), (lg, 0.05, 0.215))
                if int(s / 0.5) % 2 == 0 or not pont[i]:
                    B.mets("bois", COUL[genre] if genre and not pont[i] else "6e4a2c", q + Y[i] * 0.0, (X[i], Y[i], T[i]), (0.86, 0.065, 0.11), () if pont[i] else (3,))
            s += 0.5 if pont[i] else 0.85
        # --- les poutres sous le pont, et de quoi marcher dessus
        for i in range(0, len(P) - 1, 4):
            j = min(len(P) - 1, i + 4)
            if not pont[i:j + 1].any():
                continue
            if vide[i:j + 1].any():
                k = np.nonzero(~vide[i:j + 1])[0]
                if len(k) < 2:
                    continue
                i, j = i + int(k[0]), i + int(k[-1])
            for c in (-0.85, 0.85):
                B.poutre("bois", "6e4a2c", P[i] + X[i] * c - V(0, 0.24, 0), P[j] + X[j] * c - V(0, 0.24, 0), 0.20, 0.28)
            d = np.sign(np.dot(X[i], P[i] - V(R.C_PUITS[0], P[i][1], R.C_PUITS[1]))) if spirale[i] else 0
            ponts.append((P[i], P[j], X[i], X[j], -1.35 - (0.95 if d < 0 else 0), 1.35 + (0.95 if d > 0 else 0)))
        # --- les tréteaux, tous les cinq mètres
        s = 2.5
        while s < l[-1]:
            q, i = ou(s)
            s += 5.0
            if not pont[i] or vide[i] or bas[i] < 0.9:
                continue
            if spirale[i]:                                                         # accroché à la paroi
                d = np.sign(np.dot(X[i], P[i] - V(R.C_PUITS[0], P[i][1], R.C_PUITS[1])))
                B.poutre("bois", "6e4a2c", q - X[i] * d * 1.3 - V(0, 0.45, 0), q + X[i] * d * 5.2 - V(0, 0.45, 0), 0.24)
                B.poutre("bois", "7a5232", q - X[i] * d * 0.9 - V(0, 0.55, 0), q + X[i] * d * 4.9 - V(0, 3.4, 0), 0.20)
                continue
            pieds = []
            for c in (-1, 1):
                a = q + X[i] * c * 0.95 - V(0, 0.40, 0)
                h = 1.0
                while h < 34 and G.champ((a + X[i] * c * 0.13 * h - V(0, h, 0))[None])[0] > 0:
                    h += 0.4
                pieds.append((a, a + X[i] * c * 0.13 * h - V(0, h, 0), h))
            # une autre voie passe-t-elle dessous, là où descendent les pieds ?
            gene = False
            for n2, P2 in tout:
                for (a, b, h) in pieds:
                    for u in np.linspace(0, 1, max(2, int(h / 1.0))):
                        c = a + (b - a) * u
                        r = np.hypot(P2[:, 0] - c[0], P2[:, 2] - c[2])
                        dy = c[1] - P2[:, 1]
                        gene |= bool(((r < 2.1) & (dy > -0.6) & (dy < 4.2) & ((n2 != nom) | (np.abs(P2[:, 1] - q[1]) > 3))).any())
            if gene:
                continue
            for (a, b, h) in pieds:
                B.poutre("bois", BOIS[g.integers(3)], a, b, 0.26)
            B.poutre("bois", "6e4a2c", q - X[i] * 1.45 - V(0, 0.48, 0), q + X[i] * 1.45 - V(0, 0.48, 0), 0.26)
            h = min(pieds[0][2], pieds[1][2])
            y = 3.6
            while y < h - 0.8:
                f = lambda k, y: pieds[k][0] + (pieds[k][1] - pieds[k][0]) * (y / pieds[k][2])
                B.poutre("bois", "7a5232", f(0, y) - X[i] * 0.25, f(1, y) + X[i] * 0.25, 0.17)
                B.poutre("bois", "7a5232", f(0, y), f(1, max(0.2, y - 3.4)), 0.12)
                y += 3.8
        # --- au bout de la voie : un butoir
        for b, k in ((R.VOIES[nom][0], 0), (R.VOIES[nom][1], -1)):
            if sum(b in (v[0], v[1]) for v in R.VOIES.values()) > 1:
                continue
            t = T[k] * (1 if k else -1)
            q = P[k] + t * 1.35
            for c in (-0.6, 0.6):
                B.poutre("bois", "6e4a2c", q + X[k] * c - V(0, 0.5, 0), q + X[k] * c + V(0, 1.15, 0), 0.24)
                B.poutre("bois", "7a5232", q + X[k] * c + V(0, 0.9, 0), q + X[k] * c + t * 1.1 - V(0, 0.2, 0), 0.18)
            for e, c in enumerate((-0.84, -0.28, 0.28, 0.84)):
                B.mets("uni", "e2564a" if e % 2 else "f2ead8", q + X[k] * c + V(0, 0.92, 0) - t * 0.16, (X[k], V(0, 1, 0), T[k]), (0.28, 0.17, 0.09))
        # --- devant un trou, deux fanions de chaque côté : bleus pour l'élan, verts pour le bond
        for (a, b, genre) in R.trous(nom):
            for s0, t in ((a - 0.4, 1), (b + 0.4, -1)):
                q, i = ou(s0)
                for c in (-1.22, 1.22):
                    p = q + X[i] * c
                    B.poutre("bois", "6e4a2c", p - V(0, 0.2, 0), p + V(0, 2.1, 0), 0.10)
                    B.mets("uni", COUL[genre], p + V(0, 1.78, 0) + X[i] * np.sign(c) * 0.32, (X[i], V(0, 1, 0), T[i]), (0.30, 0.22, 0.025))
    col = []
    for (a, b, xa, xb, g_, d_) in ponts:
        h = V(0, 0.36, 0)
        A, Bb, C, D_ = a + xa * g_, a + xa * d_, b + xb * d_, b + xb * g_
        col += [A, C, Bb, A, D_, C]
        q = [p - h for p in (A, Bb, C, D_)]
        col += [q[0], q[1], q[2], q[0], q[2], q[3]]
        for (u, w) in ((A, D_), (C, Bb), (Bb, A), (D_, C)):
            col += [u, w, w - h, u, w - h, u - h]
    return B, np.array(col), infos


if __name__ == "__main__":
    B, c, i = construire()
    print(sum(len(t) for (*_, t) in B.pieces()), "triangles,", len(c) // 3, "pour marcher")
    for k, v in i.items():
        print("%-10s pont %5.1f m, plus haut %.1f" % (k, v["pont"].sum() * 0.5, v["bas"].max()))
