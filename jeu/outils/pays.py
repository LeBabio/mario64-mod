"""
De quoi fabriquer un pays : un terrain (avec ses falaises de roche), des objets sculptés posés dessus, et le fichier du lieu.
Les lieux : vallee.py, collines.py, mine.py, fete.py. Unités : mètres ; +z = sud, -z = nord.
"""
import importlib
import json
import math
import os
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import perles

import bati as B
import bourg as BG
from bati import Piece, maille, plan_rond, ry, smax
from bourg import SORTIE, Niveau, P_, bruit2, dist_rue, lisse, lisser_pts, pol
from sculpture import FEUILLE, V, anneau, boite, boudin, boule, chemin, fondre, lentilles, oeuf, onduler, rot, tour, unir


def solide(tex, c, f, lo, hi, pas, faces, gros=None):
    """Une pièce et sa collision."""
    return P_(tex, c, f, lo, hi, pas, faces), maille(f, lo, hi, gros or pas * 1.8, max(160, faces // 3))


def cube(c="fbf7ee", points=None):
    """De quoi s'asseoir chez les géants : un morceau de sucre, ou un dé (points : leur couleur)."""
    f = boite((0, 0.26, 0), (0.27, 0.27, 0.27), 0.06)
    P = [P_("crepi" if points is None else "uni", c, f, (-0.4, -0.1, -0.4), (0.4, 0.65, 0.4), 0.05, 420)]
    if points:
        q = [oeuf((x, 0.53, z), (0.045, 0.012, 0.045)) for (x, z) in ((-0.12, -0.12), (0.12, 0.12), (0, 0), (-0.12, 0.12), (0.12, -0.12))]
        q += [oeuf((x, 0.26 + y, s * 0.27), (0.045, 0.045, 0.012)) for s, l in ((1, ((-0.1, 0.1), (0.1, -0.1))), (-1, ((-0.1, 0.1), (0.1, -0.1), (0, 0)))) for (x, y) in l]
        q += [oeuf((s * 0.27, 0.26 + y, z), (0.012, 0.045, 0.045)) for s, l in ((1, ((0, 0),)), (-1, ((-0.11, -0.11), (-0.11, 0.11), (0.11, -0.11), (0.11, 0.11)))) for (y, z) in l]
        P.append(P_("uni", points, unir(*q), (-0.35, -0.05, -0.35), (0.35, 0.6, 0.35), 0.022, 1000))
    return P, [maille(f, (-0.4, -0.1, -0.4), (0.4, 0.65, 0.4), 0.09, 90)]


def _fab(a):
    mod, f, k = a
    return getattr(importlib.import_module(mod), f)(**k)


class Pays:
    def __init__(self, nom, D, relief, masques):
        self.nom, self.D, self.relief, self.masques = nom, D, relief, masques
        self.N, self.O, self.plan, self.sans, self.socles, self.chemins = Niveau(), [], [], [], [], {}

    # ---------------------------------------------------------------- le sol
    def haut(self, x, z):
        y = self.relief(np.asarray(x, float), np.asarray(z, float))
        for (px, pz, r, h, fl) in self.socles:
            w = 1 - lisse(r, r + fl, np.hypot(np.asarray(x) - px, np.asarray(z) - pz))
            y = y * (1 - w) + h * w
        return y

    def H(self, x, z):
        return round(float(self.haut(x, z)), 3)

    def socle(self, x, z, r, h=None, flou=3.0):
        h = self.H(x, z) if h is None else h
        self.socles.append((x, z, r, h, flou))
        return h

    def terrain(self, pas=1.0, mur=None, vide=-40, fin=None, bord=None, eau=-0.8):
        """fin = (x0, x1, z0, z1, pas), ou une liste : là, la grille est plus serrée (un col étroit, un talus raide).
        bord = b : le mur invisible suit le carré de demi-côté b, et seulement là où il y a de la terre (la mer reste ouverte)."""
        D, N = self.D, self.N
        n = int(2 * D / pas) + 1
        ax = az = np.linspace(-D, D, n)
        if fin:
            serre = lambda q, a, b, p: np.unique(np.round(np.concatenate([q[(q < a) | (q > b)], np.arange(a, b + 0.01, p)]), 3))
            for f in fin if isinstance(fin, list) else [fin]:
                ax, az = serre(ax, f[0], f[1], f[4]), serre(az, f[2], f[3], f[4])
        X, Z = np.meshgrid(ax, az)
        Y = self.haut(X, Z)
        e = 0.05
        Nn = np.stack([-(self.haut(X + e, Z) - self.haut(X - e, Z)) / (2 * e), np.ones_like(X), -(self.haut(X, Z + e) - self.haut(X, Z - e)) / (2 * e)], -1)
        Nn /= np.linalg.norm(Nn, axis=-1, keepdims=True)
        v, uv = np.stack([X, Y, Z], -1), np.stack([(X + D) / (2 * D), (Z + D) / (2 * D)], -1)
        surf, coll, m = [], [], 40
        for j0 in range(0, len(az) - 1, m):
            for i0 in range(0, len(ax) - 1, m):
                sj, si = slice(j0, min(j0 + m, len(az) - 1) + 1), slice(i0, min(i0 + m, len(ax) - 1) + 1)
                h, l = v[sj, si].shape[:2]
                k = np.arange(h * l).reshape(h, l)
                a, b, c, d = k[:-1, :-1].ravel(), k[:-1, 1:].ravel(), k[1:, 1:].ravel(), k[1:, :-1].ravel()
                t = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
                t = t[v[sj, si].reshape(-1, 3)[t][:, :, 1].max(1) > vide]        # (un pays perché s'arrête dans les nuages)
                if not len(t):
                    continue
                w, nn = v[sj, si].reshape(-1, 3), Nn[sj, si].reshape(-1, 3)      # (les pentes raides : en roche, dans bati.gdshader)
                surf.append(N.surface("sol_" + self.nom, w, nn, uv[sj, si].reshape(-1, 2), np.tile((255, 255, 255, 0), (len(w), 1)), t))
                coll.append(w[t].reshape(-1, 3))
        if mur is not None:                                    # au bord du monde, un mur qu'on ne voit pas : un rayon, ou un contour fermé [(x, z)...]
            C = [V(math.sin(u) * mur, 0, math.cos(u) * mur) for u in np.linspace(0, 2 * math.pi, 65)] if isinstance(mur, (int, float)) else [V(x, 0, z) for (x, z) in list(mur) + [mur[0]]]
            for p, q in zip(C[:-1], C[1:]):
                coll.append(np.array([p + V(0, -40, 0), q + V(0, -40, 0), q + V(0, 90, 0), p + V(0, -40, 0), q + V(0, 90, 0), p + V(0, 90, 0)]))
        if bord:
            coll += self.murs_du_bord(bord, eau)
        self.pose_terrain(surf, np.concatenate(coll))

    def murs_du_bord(self, bord, eau=-0.8):
        q, coll = np.arange(-bord, bord + 0.01, 3.0), []
        for f in (lambda u: (u, 0 * u - bord), lambda u: (u, 0 * u + bord), lambda u: (0 * u - bord, u), lambda u: (0 * u + bord, u)):
            X, Z = f(q)
            sec = self.haut(X, Z) > eau - 0.3
            for i in range(len(q) - 1):
                if sec[max(0, i - 3):i + 5].any():
                    p, r = V(X[i], 0, Z[i]), V(X[i + 1], 0, Z[i + 1])
                    coll.append(np.array([p + V(0, -40, 0), r + V(0, -40, 0), r + V(0, 90, 0), p + V(0, -40, 0), r + V(0, 90, 0), p + V(0, 90, 0)]))
        return coll

    def terrain_fin(self, creux=None, ronds=(), bord=None, eau=-0.8, ecart=0.07, gros=8, case=40.0, fond=None):
        """Un très grand terrain : des petits triangles là où le sol tourne (falaises, berges, chemins), de grands là où il est plat.
        creux(x, z) : de combien le vrai sol est creusé (les bassins des parcelles) ; ronds = [(x, z, rayon)...] : là, des anneaux de points ;
        fond : sous cette hauteur (le fond de la mer), on se contente de grands triangles."""
        from scipy.spatial import Delaunay
        D, N = self.D, self.N
        f = (lambda x, z: self.haut(x, z) - creux(x, z)) if creux else self.haut
        p = 0.5                                                # la grille la plus fine
        n = int(round(2 * D / p))
        ax = np.linspace(-D, D, n + 1)
        Y = np.concatenate([f(*np.meshgrid(ax, q)) for q in np.array_split(ax, 12)])
        dedans = np.zeros(Y.shape, bool)                       # (dans les ronds, les points sont posés à part)
        for (x, z, r) in ronds:
            dedans |= (ax[None, :] - x) ** 2 + (ax[:, None] - z) ** 2 < (r + 0.45) ** 2
        def faute(k):                                          # par case de k pas : de combien quatre coins se trompent
            m = n // k
            a, b, c, d = Y[:-1:k, :-1:k][:m, :m], Y[:-1:k, k::k][:m, :m], Y[k::k, :-1:k][:m, :m], Y[k::k, k::k][:m, :m]
            e, pente = np.zeros((m, m)), np.maximum.reduce([np.abs(b - a), np.abs(c - a), np.abs(d - b), np.abs(d - c)]) / (k * p)
            u = np.arange(0, k + 1, max(1, k // 4)) / k
            for i in u:
                for j in u:
                    e = np.maximum(e, np.abs(Y[int(j * k)::k, int(i * k)::k][:m, :m] - (a * (1 - i) * (1 - j) + b * i * (1 - j) + c * (1 - i) * j + d * i * j)))
            if fond is not None:
                e = np.where(np.maximum.reduce([a, b, c, d]) < fond, e * 0.12, e)
            return e / (1 + 1.6 * np.minimum(pente, 2.5))
        k = int(gros / p)
        ok = np.ones((n // k, n // k), bool)
        pts = np.zeros((n + 1, n + 1), bool)
        while True:
            j, i = np.nonzero(ok)
            for (dj, di) in ((0, 0), (0, 1), (1, 0), (1, 1)):
                pts[(j + dj) * k, (i + di) * k] = True
            if k == 1:
                break
            casse = ok & (faute(k) > ecart)
            casse |= ok & (np.pad(casse, 1)[1:-1, :-2] & np.pad(casse, 1)[1:-1, 2:] | np.pad(casse, 1)[:-2, 1:-1] & np.pad(casse, 1)[2:, 1:-1])
            k //= 2
            ok = np.repeat(np.repeat(casse, 2, 0), 2, 1)
        pts &= ~dedans
        j, i = np.nonzero(pts)
        P = [np.stack([ax[i], ax[j]], 1)]
        for (x, z, r) in ronds:
            for q in (r, r - 0.6, r - 1.2, r - 1.9, r - 2.7, r - 3.5, r - 4.3, r - 6.5, r - 9.5):
                if q > 1.5:
                    m = max(8, int(round(6.2832 * q / (1.5 if q > r - 5 else 2.4))))
                    a = (np.arange(m) + 0.5 * (int(q * 10) % 2)) * 2 * math.pi / m
                    P.append(np.stack([x + q * np.cos(a), z + q * np.sin(a)], 1))
            P.append(np.array([[x, z]]))
        P = np.concatenate(P)
        T = Delaunay(P).simplices
        a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
        s = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
        T = np.where((s > 0)[:, None], T[:, [0, 2, 1]], T)[np.abs(s) > 1e-4]                     # (le même sens que terrain())
        x, z, e = P[:, 0], P[:, 1], 0.12
        y = f(x, z)
        nn = np.stack([-(f(x + e, z) - f(x - e, z)) / (2 * e), np.ones(len(x)), -(f(x, z + e) - f(x, z - e)) / (2 * e)], 1)
        nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        v, uv = np.stack([x, y, z], 1), np.stack([(x + D) / (2 * D), (z + D) / (2 * D)], 1)
        g = v[T].mean(1)
        cle = np.floor((g[:, 0] + D) / case).astype(int) * 1000 + np.floor((g[:, 2] + D) / case).astype(int)
        surf, coll = [], [v[T].reshape(-1, 3)]
        for q in np.unique(cle):
            t = T[cle == q]
            u, r = np.unique(t, return_inverse=True)
            surf.append(N.surface("sol_" + self.nom, v[u], nn[u], uv[u], np.tile((255, 255, 255, 0), (len(u), 1)), r.reshape(-1, 3)))
        print("%s : terrain, %d points, %d triangles, %d carrés" % (self.nom, len(P), len(T), len(surf)), flush=True)
        if bord:
            coll += self.murs_du_bord(bord, eau)
        self.pose_terrain(surf, np.concatenate(coll))

    def pose_terrain(self, surf, coll):
        self.N.batis.append(dict(nom="terrain", pos=[0, 0, 0], surfaces=surf, collision=dict(debut=self.N.ajoute(coll, "<f4"), sommets=len(coll))))

    # ---------------------------------------------------------------- ce qu'on pose dessus
    def mets(self, mod, f, x, z, a=0.0, y=None, r=0.0, plus=None, **k):
        self.plan.append((mod, f, k, x, z, a, y, plus or {}))
        if r:
            self.sans.append((x, z, r))

    def batir(self):
        cles = {}
        for (mod, f, k, *_) in self.plan:
            cles.setdefault((mod, f, repr(k)), (mod, f, k))
        with ProcessPoolExecutor(4) as ex:
            faits = dict(zip(cles, ex.map(_fab, cles.values())))
        for (mod, f, k, x, z, a, y, plus) in self.plan:
            P, S = faits[(mod, f, repr(k))]
            plus = dict(plus)
            if "_penche" in plus:                              # (un morceau posé de biais : l'axe z se relève)
                Q = rot(plus.pop("_penche"), 0, 0)
                P, S = [q.place((0, 0, 0), Q) for q in P], [(v @ Q.T, n @ Q.T, t) for (v, n, t) in S]
            self.N.bati(f, P, S, (x, self.H(x, z) if y is None else y, z), a, **plus)

    lieu = None                                                # un ancien lieu fondu dans celui-ci (les Collines) : ses éclats, ses perles et ses coins restent les siens

    def ob(self, genre, x, z, dy=0.0, y=None, **k):
        self.O.append(dict(genre=genre, pos=[round(float(x), 3), round((self.H(x, z) if y is None else y) + dy, 3), round(float(z), 3)], **(dict(lieu=self.lieu) if self.lieu else {}), **k))

    def file(self, pts, nb, dy=0.6, y=None, **k):
        """Des gouttes, en file le long d'un chemin."""
        P = np.array(lisser_pts(pts, 12))
        for i in np.linspace(0, len(P) - 1, nb).astype(int):
            self.ob("goutte", P[i][0], P[i][1], dy, y, **k)

    def rond(self, x, z, r, nb, dy=0.6, y=None, **k):
        for a in np.arange(nb) * 2 * math.pi / nb:
            self.ob("goutte", x + r * math.cos(a), z + r * math.sin(a), dy, y, **k)

    def bois(self, n, R0, R1, graine, libre=1.2, raide=0.75):
        """Des arbres, des buissons et des rochers, là où il n'y a rien."""
        g = np.random.default_rng(graine)
        fait = essais = 0
        while fait < n and essais < n * 60:
            essais += 1
            a, r = g.uniform(0, 6.283), g.uniform(R0, R1)
            x, z = r * math.cos(a), r * math.sin(a)
            y = self.H(x, z)
            p, t, s = (float(q[0]) for q in getattr(self, "masques_bois", self.masques)(np.array([x]), np.array([z])))      # (masques_bois : sans les chemins venus après, pour que les arbres ne bougent pas)
            if min(p, t, s) < 1.6 or abs(self.H(x + 0.6, z) - y) > raide or abs(self.H(x, z + 0.6) - y) > raide or any(math.hypot(x - cx, z - cz) < cr + libre for (cx, cz, cr) in self.sans):
                continue
            k = fait % 5
            if k < 2:
                self.ob("arbre", x, z, -0.12, taille=round(g.uniform(0.8, 1.35), 2))
                self.sans.append((x, z, 1.2))
            else:
                self.ob("decor", x, z, -0.06, nom="buisson" if k < 4 else "rocher", taille=round(g.uniform(0.8, 1.5), 2))
                self.sans.append((x, z, 0.5))
            fait += 1

    def foret(self, nom, pts, solide=None):
        """Beaucoup d'arbres d'un coup (scripts/foret.gd) : pts = [(x, z, taille)...]. solide : le rayon du tronc, là où l'on peut marcher."""
        g = np.random.default_rng(len(pts))
        L = [[round(float(x), 2), round(self.H(x, z) - 0.15 * t, 2), round(float(z), 2), round(float(t), 2), round(float(g.uniform(0, 6.28)), 2)] for (x, z, t) in pts]
        if L:
            self.O.append(dict(genre="foret", pos=[0, 0, 0], nom=nom, pts=L, **({} if solide is None else dict(solide=solide))))

    def ote(self, x, z, r):
        """Ôte les arbres, buissons et rochers semés au hasard autour d'un point (sans déplacer les autres)."""
        self.O[:] = [o for o in self.O if not (o["genre"] in ("arbre", "decor") and o.get("nom", "") in ("", "buisson", "rocher") and math.hypot(o["pos"][0] - x, o["pos"][2] - z) < r)]

    def ecrire(self, infos, herbe=None):
        N = self.N
        infos = dict(fond=-60, angle=180, roche="e2b98c", maillages=[], eaux=[], herbes=[], carte=[-self.D, -self.D, self.D, self.D], chemins=self.chemins) | infos
        if getattr(self, "arr", None):
            infos["arrivees"] = self.arr | infos.get("arrivees", {})
        if herbe:
            infos["herbes"] = BG.herbes(N, self.sans, self.haut, self.masques, *herbe)
        infos |= dict(objets=self.O, batis=N.batis, taille=N.n, eclats=len({o["id"] for o in self.O if o["genre"] == "eclat" and "lieu" not in o}))
        open(os.path.join(SORTIE, self.nom + ".bin"), "wb").write(zlib.compress(b"".join(N.octets), 9))
        if any("lieu" in o for o in self.O):                     # chaque région a sa série de perles, à elle
            infos["objets"] = perles.semer(self.nom, [o for o in self.O if "lieu" not in o])
            for l in sorted({o["lieu"] for o in self.O if "lieu" in o}):
                infos["objets"] += [o | dict(lieu=l) for o in perles.semer(l, [o for o in self.O if o.get("lieu") == l])]
        else:
            perles.semer(self.nom, infos["objets"])
        json.dump(infos, open(os.path.join(SORTIE, self.nom + ".json"), "w"), ensure_ascii=False)
        print("%s : %d bâtis, %dk triangles, %d objets, %.1f Mo" % (self.nom, len(N.batis), sum(s["nt"] for b in N.batis for s in b["surfaces"]) // 1000, len(self.O), N.n / 1e6))

    def peindre(self, taille, pente):
        BG.sol(taille, self.nom, self.D, self.masques, pente, 1.5, False)


# ------------------------------------------------------------------------------------------------ des formes de paysage
def rocher_plat(r=1.6, h=1.0, c="d9c29a", mousse="8fc24e", graine=0):
    """Une pierre ronde au dessus plat et moussu, pour sauter dessus. Le dessus est en y = 0."""
    g = np.random.default_rng(graine)
    a, b, q = g.uniform(0, 6, 3)
    f = lambda p: smax(tour([(-h, r * 0.62), (-h * 0.5, r * 0.95), (-0.15, r), (0, r * 0.94)])(p) + 0.10 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + a) + 0.05 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + b), p[:, 1], 0.10)
    m = lambda p: smax(f(p) - 0.05, np.maximum(p[:, 1] - 0.03, -0.23 - 0.04 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + q) - p[:, 1]), 0.08)
    e = r * 1.25
    A = solide("roche", c, f, (-e, -h - 0.2, -e), (e, 0.2, e), max(0.09, r * 0.06), 700, max(0.14, r * 0.10))
    A = P_("roche", c, lambda p: smax(f(p), p[:, 1] + 0.07, 0.04), (-e, -h - 0.2, -e), (e, 0.2, e), max(0.09, r * 0.06), 700), A[1]      # (sous la mousse, la pierre s'arrête un peu plus bas : elles ne se touchent pas)
    return [A[0], P_("uni", mousse, m, (-e, -0.5, -e), (e, 0.25, e), max(0.07, r * 0.045), 700)], [A[1]]


def aiguille(h=8.0, r=1.5, c="d6bd94", mousse="8fc24e", graine=0):
    """Un pilier de roche, étroit, au sommet plat (y = h)."""
    g = np.random.default_rng(graine)
    a, b, d = g.uniform(0, 6, 3)
    def f(p):
        y = np.clip(p[:, 1] / h, 0, 1)
        R = r * (1.42 - 0.52 * np.sin(np.clip(y * 1.05, 0, 1) * 3.0)) + 0.13 * r * np.sin(p[:, 1] * 1.7 + a) + 0.12 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + b + p[:, 1] * 0.5)
        R = np.where(p[:, 1] > h - 0.9, np.maximum(R, r * lisse(h - 0.9, h - 0.3, p[:, 1]) * 1.02), R)
        return smax((np.hypot(p[:, 0], p[:, 2]) - R) * 0.8, np.maximum(p[:, 1] - h, -2 - p[:, 1]), 0.12)
    m = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - r * 1.10 - 0.08 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + d), np.abs(p[:, 1] - h + 0.12) - 0.16, 0.10)
    e = r * 2.0
    A = solide("roche", c, f, (-e, -2, -e), (e, h + 0.2, e), 0.16, 1500, 0.26)
    M = solide("uni", mousse, m, (-e, h - 0.5, -e), (e, h + 0.2, e), 0.08, 700, 0.15)
    return [A[0], M[0]], [A[1], M[1]]


def ilot(r=3.0, graine=0, h=None, herbe="8fc24e", roche="deb280"):
    """Une île qui flotte : l'herbe dessus (y = 0), la roche en pointe dessous."""
    g = np.random.default_rng(graine)
    a, b = g.uniform(0, 6, 2)
    h = h or 1.6 + r * 1.1
    on = lambda p: 0.06 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + a) + 0.04 * r * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + b)
    def ec(p):                                               # le contour ondule ; le dessus, lui, reste bien plat jusqu'au milieu
        return p / np.stack([1 - on(p) / r, np.ones(len(p)), 1 - on(p) / r], 1)
    dessus = lambda p: smax(tour([(-0.75, r * 0.93), (-0.45, r + 0.05), (-0.12, r + 0.02), (0.0, r - 0.12)])(ec(p)), p[:, 1], 0.06)
    roc = lambda p: tour([(-h, 0.1), (-h * 0.72, r * 0.26), (-h * 0.42, r * 0.58), (-h * 0.2, r * 0.84), (-0.45, r * 0.95)])(ec(p)) + 0.05 * r * np.sin(p[:, 0] * 2.1 + p[:, 1]) * np.sin(p[:, 2] * 2.3 - p[:, 1] * 1.4)
    e = r * 1.2 + 0.2
    pas = max(0.12, r * 0.05)
    A = solide("uni", herbe, dessus, (-e, -1.1, -e), (e, 0.2, e), pas, 1000)
    R = solide("roche", roche, roc, (-e, -h - 0.4, -e), (e, -0.3, e), pas * 1.4, 1300)
    return [A[0], R[0]], [A[1], R[1]]


SAILLIE = 0.86             # les champignons dépassent presque entiers du tronc : on saute de l'un à l'autre sans se cogner au suivant


def rayon_tronc(q, h, r):
    return float(r * (0.72 + 0.28 * np.cos(np.clip(q / h, 0, 1) * 2.2)) + r * 1.1 * np.exp(-max(q, -1) / (r * 0.8)))


def monte(h, r, n, y0, pas, q, fin, a0, ecart=0.55):
    """Des champignons en spirale autour d'un tronc, du bas vers le haut. Entre deux bords, il y a toujours « ecart » mètres de vide,
    et jamais plus de « pas » à monter (un saut simple monte de 2,3 m : rester sous 1,8)."""
    L, a = [], a0
    for k in range(n):
        y, k1 = y0 + pas * k, (q if k < n - 1 else fin)
        if k:
            (_, yb, qb) = L[-1]
            d1, d2, c = rayon_tronc(yb, h, r) + qb * SAILLIE, rayon_tronc(y, h, r) + k1 * SAILLIE, qb + k1 + ecart
            a += math.degrees(math.acos(max(-1.0, min(1.0, (d1 * d1 + d2 * d2 - c * c) / (2 * d1 * d2)))))
        L.append((round(a, 1), round(y, 2), k1))
    return tuple(L)


def grand_arbre(h=16.0, r=1.6, plateaux=(), couronne=6.0, ecorce="9a6a45", feuille="6fae45", feuillu=True, champignon="e8a05a", evite=()):
    """Un arbre géant. plateaux : (angle, hauteur, rayon) de gros champignons plats qui poussent sur le tronc.
    evite : des plateaux qu'on ne construit pas, mais auxquels on laisse la place (le même arbre, dans une autre couche)."""
    R = lambda y: r * (0.72 + 0.28 * np.cos(np.clip(y / h, 0, 1) * 2.2)) + r * 1.1 * np.exp(-np.maximum(y, -1) / (r * 0.8))
    cx = lambda y: 0.35 * r * np.sin(y / h * 4.0)
    def tronc(p):
        x = p[:, 0] - cx(p[:, 1])
        a = np.arctan2(x, p[:, 2])
        q = np.hypot(x, p[:, 2]) - R(p[:, 1]) - 0.10 * r * np.sin(a * 5 + p[:, 1] * 0.25) - 0.05 * r * np.sin(a * 9 - p[:, 1] * 0.4)
        return smax(q * 0.72, np.maximum(p[:, 1] - h, -1.5 - p[:, 1]), 0.3)
    g = np.random.default_rng(int(h * 10))
    br, bouts = [], []
    for i in range(6):
        a, y = 1.05 * i + g.uniform(-0.2, 0.2), h * g.uniform(0.80, 0.94)
        L = couronne * g.uniform(0.7, 0.95)
        def gene(a):                                       # une branche ne passe pas devant quelqu'un qui saute sur un champignon
            for u in np.linspace(0.15, 1.0, 12):
                q = V(L * u * math.sin(a), y + L * 0.55 * u, L * u * math.cos(a))
                for (b_, yb, k) in plateaux or evite:
                    d = float(R(yb)) + k * SAILLIE
                    c = V(math.sin(math.radians(b_)) * d, yb, math.cos(math.radians(b_)) * d)
                    if math.hypot(q[0] - c[0], q[2] - c[2]) < k + 1.0 and -1.2 < q[1] - yb < 4.2: return True
            return False
        a = next((a + e for e in (0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6, 0.8, -0.8, 1.0, -1.0) if not gene(a + e)), None)
        if a is None: continue
        br.append(chemin([(0, y, 0), (L * 0.45 * math.sin(a), y + L * 0.22, L * 0.45 * math.cos(a)), (L * math.sin(a), y + L * 0.55, L * math.cos(a))], [r * 0.42, r * 0.26, r * 0.12]))
        bouts.append((L * math.sin(a), y + L * 0.55, L * math.cos(a)))
    e = couronne + 1.0
    A = solide("bois", ecorce, tronc, (-r * 2.8, -1.4, -r * 2.8), (r * 2.8, h + 0.2, r * 2.8), 0.18, 3600, 0.34)
    P, S = [A[0]], [A[1]]
    if br:
        P.append(P_("bois", ecorce, unir(*br), (-e, h * 0.72, -e), (e, h + couronne, e), 0.18, 2200))
        S.append(maille(unir(*br), (-e, h * 0.72, -e), (e, h + couronne, e), 0.24, 1300))
    for (a, y, q) in plateaux:
        d = float(R(y)) + q * SAILLIE
        c = V(math.sin(math.radians(a)) * d + float(cx(y)), y, math.cos(math.radians(a)) * d)
        ch = lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - q * (1 + 0.42 * np.clip(p[:, 1], -0.6, 0)), np.abs(p[:, 1] + 0.24) - 0.24, 0.12)
        K = solide("uni", champignon, ch, (-q - 0.2, -0.7, -q - 0.2), (q + 0.2, 0.2, q + 0.2), 0.09, 700, 0.17)
        B_ = P_("uni", "f6e6c8", lambda p: smax(np.hypot(p[:, 0], p[:, 2]) - q * 0.80, np.abs(p[:, 1] + 0.42) - 0.14, 0.08), (-q, -0.7, -q), (q, -0.2, q), 0.10, 260)
        P += [K[0].place(c), B_.place(c)]
        S.append((K[1][0] + c, K[1][1], K[1][2]))
    if feuillu:
        P += feuillage(h, couronne, feuille, bouts=bouts)
    return P, S


def feuillage(h, R, feuille="6fae45", graine=3, bouts=()):
    """La couronne : trois étages fondus, comme les petits arbres (l'ombre en bas, le soleil en haut), et des feuilles qui dépassent.
    bouts : le bout des branches, à couvrir."""
    g = np.random.default_rng(graine)
    P = []
    for k, (y0, nb, d0, r0, m_) in enumerate(((0.12, 7, 0.60, 0.36, (1.00, 1.08, 1.00)), (0.46, 6, 0.46, 0.37, (1.26, 1.26, 1.06)), (0.84, 4, 0.24, 0.33, (1.58, 1.44, 1.16)))):
        b = [oeuf((0, h + R * y0, 0), (R * (d0 + 0.10), R * 0.33, R * (d0 + 0.10)))]
        for i in range(nb):
            a = 6.283 * i / nb + graine + 0.7 * k + g.uniform(-0.18, 0.18)
            d, r = R * (d0 + g.uniform(-0.07, 0.07)), R * r0 * g.uniform(0.90, 1.10)
            b.append(oeuf((d * math.sin(a), h + R * (y0 + g.uniform(-0.07, 0.09)), d * math.cos(a)), (r, r * 0.80, r)))
        for q in bouts:
            if abs((q[1] - h) / R - y0) < 0.19 or (k == 0 and q[1] < h): b.append(oeuf(q, (R * 0.27, R * 0.22, R * 0.27)))
        u0 = R / 2.2                                                        # (l'échelle, par rapport à un petit arbre)
        f = onduler(onduler(fondre(0.12 * u0, *b), 0.040 * u0, 5.5 / u0, k), 0.022 * u0, 13.0 / u0, k + 5)
        teinte = lambda e: "%02x%02x%02x" % tuple(int(np.clip(int(feuille[j:j + 2], 16) * m * e, 0, 255)) for j, m in zip((0, 2, 4), m_))
        A = P_("feuille", teinte(1.0), f, (-R * 1.35, h - R * 0.45, -R * 1.35), (R * 1.35, h + R * 1.45, R * 1.35), 0.048 * R, 4600)
        P.append(A)
        ou = np.flatnonzero((A.n[:, 1] > -0.35) & (np.hypot(A.v[:, 0], A.v[:, 2]) > R * (0.30 if k < 2 else 0.0)))
        F_ = []
        for j in g.choice(ou, min(len(ou), (110, 90, 60)[k]), replace=False):
            sens = V(0, 1.0, 0) + 0.9 * A.n[j] + g.normal(0, 0.55, 3)
            u = g.uniform(0.32, 0.50) * (R / 5.6) ** 0.6
            F_.append((A.v[j] + (A.n[j] * 0.33 + sens * 0.18) * u, A.n[j] + 0.25 * g.normal(0, 1, 3), sens, FEUILLE * (1, u), 0.2 * u))
        P.append(Piece("uni", teinte(1.16), *lentilles(F_)))
    return P


def points_plateaux(h, r, plateaux, x, y, z):
    """Où se poser sur les champignons d'un grand arbre (pour les objets et les essais)."""
    R = lambda q: r * (0.72 + 0.28 * np.cos(np.clip(q / h, 0, 1) * 2.2)) + r * 1.1 * np.exp(-max(q, -1) / (r * 0.8))
    out = []
    for (a, q, k) in plateaux:
        d = float(R(q)) + k * (SAILLIE + 0.05)
        out.append([round(x + math.sin(math.radians(a)) * d + 0.35 * r * math.sin(q / h * 4.0), 3), round(y + q, 3), round(z + math.cos(math.radians(a)) * d, 3)])
    return out


def pont(l=12.0, larg=1.5):
    """Un pont de bois bombé, d'ouest en est (x), le milieu en (0, 0)."""
    n = int(l / 0.5)
    ar = lambda x: 0.9 * (1 - (2 * x / l) ** 2)
    pl = unir(*[boite((x, ar(x) - 0.08, 0), (0.22, 0.08, larg), 0.05, rot(0, 0, math.degrees(math.atan(-7.2 * x / l / l)))) for x in np.linspace(-l / 2 + 0.25, l / 2 - 0.25, n)])
    xs = np.linspace(-l / 2, l / 2, 9)
    rampe = unir(*[chemin([(x, ar(x) + 0.95, s * (larg + 0.05)) for x in xs], [0.08] * 9) for s in (-1, 1)], *[boudin((x, ar(x) - 0.4, s * (larg + 0.05)), (x, ar(x) + 1.0, s * (larg + 0.05)), 0.09) for x in xs for s in (-1, 1)])
    e = (l / 2 + 0.4, 2.2, larg + 0.4)
    dur = lambda p: smax(np.maximum(np.abs(p[:, 1] - 0.9 * (1 - np.clip(2 * p[:, 0] / l, -1, 1) ** 2) + 0.12) - 0.12, np.abs(p[:, 0]) - l / 2), np.abs(p[:, 2]) - larg, 0.03)
    bord = unir(*[chemin([(x, ar(x) + 0.5, s * (larg + 0.05)) for x in xs], [0.28] * 9) for s in (-1, 1)])
    return [P_("bois", "b9794a", pl, (-e[0], -0.6, -e[2]), e, 0.07, 3200), P_("bois", "84512f", rampe, (-e[0], -0.9, -e[2]), e, 0.07, 2600)], \
        [maille(dur, (-e[0], -0.8, -e[2]), (e[0], 1.4, e[2]), 0.14, 500), maille(bord, (-e[0], -0.6, -e[2]), e, 0.2, 500)]


def barriere(l=4.0):
    f = unir(*[boudin((x, -0.3, 0), (x, 1.0, 0), 0.09) for x in np.linspace(-l / 2, l / 2, max(2, int(l / 1.6) + 1))], *[boudin((-l / 2 - 0.2, y, 0), (l / 2 + 0.2, y + 0.04, 0), 0.065) for y in (0.38, 0.78)])
    return [P_("bois", "a8683c", f, (-l / 2 - 0.4, -0.4, -0.3), (l / 2 + 0.4, 1.3, 0.3), 0.06, 700)], [maille(boite((0, 0.45, 0), (l / 2 + 0.2, 0.5, 0.10), 0.04), (-l / 2 - 0.4, -0.2, -0.3), (l / 2 + 0.4, 1.2, 0.3), 0.12, 80)]


def arche_pierre(l=5.0, h=5.5, c="e6d3ae"):
    f = chemin([(-l / 2, -1, 0), (-l / 2, h * 0.55, 0), (-l * 0.36, h * 0.85, 0), (0, h, 0), (l * 0.36, h * 0.85, 0), (l / 2, h * 0.55, 0), (l / 2, -1, 0)], [0.75, 0.6, 0.55, 0.6, 0.55, 0.6, 0.75])
    A = solide("roche", c, f, (-l / 2 - 1, -1.2, -1), (l / 2 + 1, h + 1, 1), 0.13, 1500)
    return [A[0]], [A[1]]


def battant_bois(s=1, l=2.55, h=3.7):
    """Un battant de barrière : des planches, deux traverses et une écharpe. Ses gonds sont en x = 0 ; il s'étend vers -s."""
    bord = lambda p: smax(np.abs(p[:, 0] + s * l / 2) - l / 2, np.maximum(p[:, 1] - h - 0.28 * np.sin(np.clip(-s * p[:, 0] / l, 0, 1) * 1.57), 0.12 - p[:, 1]), 0.05)
    pl = lambda p: smax(np.maximum(bord(p), np.abs(p[:, 2]) - 0.055), 0.028 - np.abs((p[:, 0] / 0.32 + 0.5) % 1 - 0.5) * 0.32, 0.02)
    tr = unir(*[lambda p, y=y: np.maximum(np.maximum(np.abs(p[:, 1] - y) - 0.13, np.abs(p[:, 0] + s * l / 2) - l / 2 + 0.05), np.abs(p[:, 2] - 0.09) - 0.05) for y in (0.75, 2.9)], boudin((-s * 0.18, 0.85, 0.09), (-s * (l - 0.18), 2.8, 0.09), 0.09))
    fer = unir(*[boudin((0, y, 0.10), (-s * 0.75, y, 0.16), 0.055) for y in (0.75, 2.9)])
    lo, hi = (min(0, -s * l) - 0.1, 0.0, -0.2), (max(0, -s * l) + 0.1, h + 0.5, 0.3)
    return [P_("bois", "b07a4a", pl, lo, hi, 0.05, 1500), P_("bois", "8a5a36", tr, lo, hi, 0.05, 700), P_("uni", "4a4356", fer, lo, hi, 0.04, 260)], [maille(lambda p: np.maximum(bord(p), np.abs(p[:, 2]) - 0.12), lo, hi, 0.14, 120)]


def phare(h=12.0, c="e2564a"):
    """Un vieux phare rayé, avec son balcon rond tout en haut (y = h). La lampe est un objet du jeu (lumiere.gd)."""
    R = lambda y: np.interp(y, [-2, 0, 0.7, h * 0.45, h - 1.5, h - 0.75, h - 0.30, h], [3.3, 3.1, 2.55, 2.05, 1.85, 2.2, 3.55, 3.6])
    f = lambda p: smax((np.hypot(p[:, 0], p[:, 2]) - R(p[:, 1])) * 0.85, np.maximum(p[:, 1] - h, -2 - p[:, 1]), 0.08)
    A = solide("crepi", "f6efe0", f, (-4, -2.2, -4), (4, h + 0.2, 4), 0.16, 2600, 0.26)
    P, S = [A[0]], [A[1]]
    n = 3
    for k in range(n):                                           # les rayures
        y0 = 1.9 + (h - 4.0) * k / n
        g = lambda p, y0=y0: smax(np.hypot(p[:, 0], p[:, 2]) - R(p[:, 1]) - 0.05, np.abs(p[:, 1] - y0 - (h - 4.0) / n * 0.25) - (h - 4.0) / n * 0.25, 0.05)
        P.append(P_("crepi", c, g, (-3, y0 - 0.3, -3), (3, y0 + (h - 4.0) / n * 0.5 + 0.3, 3), 0.12, 1100))
    P.append(P_("uni", c, lambda p: smax(np.abs(np.hypot(p[:, 0], p[:, 2]) - 3.45) - 0.16, np.abs(p[:, 1] - h - 0.02) - 0.13, 0.06), (-4, h - 0.3, -4), (4, h + 0.3, 4), 0.09, 1200))
    P += [q.place(V(0, 0.0, 2.72)) for q in B.porte(bois="4f6f8f", cadre="d8c39c")]
    for (y, a) in ((h * 0.30, 70), (h * 0.48, 190), (h * 0.66, 310), (h * 0.30, 250)):
        r = float(R(y + 0.6)) - 0.02
        P += [q.place(V(*ry(a) @ V(0, y, r)), ry(a)) for q in B.fenetre(volets=False, fleurs=False, cadre="d8c39c")]
    return P, S


VERRES = {"rouge": (1, "e2564a"), "vert": (2, "4fae5a"), "bleu": (4, "4a86d8")}


def porte(W, x, z, y, a, recul=2.0, **k):
    """Une porte sculptée avec son mur ; si elle mène quelque part, l'endroit où l'on se retrouve en ressortant."""
    W.ob("porte", x, z, y=y, angle=round(a % 360, 1), nu=True, **k)
    if "vers" in k:
        W.arr = getattr(W, "arr", None) or {}
        qx, qz = x + recul * math.sin(math.radians(a)), z + recul * math.cos(math.radians(a))
        W.arr[k["vers"]] = [round(float(qx), 3), round(float(W.H(qx, qz)) + 0.35, 3), round(float(qz), 3), round(a % 360, 1)]


def tour_phare(W, couleur, x, z, a0, h=12.0):                     # (avant W.batir)
    W.plan.append(("pays", "phare", dict(h=h, c=VERRES[couleur][1]), x, z, a0, W.H(x, z) - 0.1, {}))


def poser_phare(W, couleur, x, z, a0, h=12.0):                    # (après W.bois : ça ne déplace aucun arbre)
    """Le phare, sa grosse lampe, le verre à son pied, et les vitraux qui montent (il faut avoir allumé la lanterne). a0 : l'angle (degrés, 0 = sud) où ça commence."""
    bit, c = VERRES[couleur]
    y0 = W.H(x, z)
    si = dict(si="lanterne")
    P = lambda a, r: (x + r * math.sin(math.radians(a)), z + r * math.cos(math.radians(a)))
    W.ob("phare", x, z, y=y0 + h - 0.1, couleur=couleur)
    porte(W, *P(a0, 2.72), y0 - 0.1, a0, vers="maison_phare", cle="phare_" + couleur, texte="Le vieux phare. Tant que sa lampe dort, sa porte dort aussi.")
    vx, vz = P(a0, 6.6)
    W.ob("verre", vx, vz, couleur=couleur, **si)
    V_ = lambda a, r, y, t=(1.2, 0.16, 1.2), rond=True, tour_=0.0, **k: W.ob("vitrail", *P(a, r), y=y0 + y, c=bit, taille=[round(float(q), 3) for q in t], rond=rond, angle=round(a + tour_, 1), **(si | k))
    chemin = []
    if couleur == "bleu":                                        # un escalier rond
        for k in range(7):
            a, y = a0 + 42 + 37 * k, 1.35 + 1.55 * k
            V_(a, 5.6, y)
            chemin.append(P(a, 5.6) + (y0 + y + 0.16,))
    elif couleur == "rouge":                                     # des marches qui montent et qui descendent
        for k, (a, y, dy) in enumerate(((44, 1.3, 0), (84, 2.6, 0), (126, 2.4, 3.6), (168, 6.3, 0), (210, 6.0, 3.6), (252, 9.8, 0), (290, 11.0, 0))):
            q = dict(va=[0, dy, 0], duree=5.0, phase=0.5 if k == 4 else 0.0) if dy else {}
            V_(a0 + a, 5.7, y, (1.3, 0.16, 1.3), **q)
            chemin.append(P(a0 + a, 5.7) + (y0 + y + 0.16, dy))
    else:                                                        # deux vitres face à face, où l'on rebondit, puis des marches
        a = a0 + 60
        cx, cz = P(a, 6.4)
        ex, ez = math.sin(math.radians(a)), math.cos(math.radians(a))       # vers le dehors
        for s in (-1, 1):
            W.ob("vitrail", cx + ex * 1.75 * s, cz + ez * 1.75 * s, y=y0 + 4.2, c=bit, taille=[1.9, 3.9, 0.14], angle=round(a, 1), **si)
        chemin += [(cx, cz, y0, "mur", ex, ez), ]
        for k, (b, y) in enumerate(((a + 38, 7.2), (a + 76, 8.7), (a + 114, 10.2), (a + 150, 11.3))):
            V_(b, 6.0 if k == 0 else 5.6, y, (1.45 if k == 0 else 1.2, 0.16, 1.45 if k == 0 else 1.2))
            chemin.append(P(b, 6.0 if k == 0 else 5.6) + (y0 + y + 0.16,))
    chemin.append((x, z, y0 + h - 0.1))
    W.chemins["phare"] = [[q if isinstance(q, str) else round(float(q), 3) for q in p] for p in chemin]
    W.sans.append((x, z, 7.5))


def affichage(graine=0):
    """Un panneau d'affichage au bord d'un chemin : trois feuilles, chacune avec sa punaise. La face est en +z."""
    g = np.random.default_rng(graine)
    P = [P_("bois", "8a5a38", unir(*[boudin((s * 1.02, -0.6, 0), (s * 1.0, 2.35, 0), 0.10, 0.085) for s in (-1, 1)], *[boule((s * 1.0, 2.42, 0), 0.13) for s in (-1, 1)]), (-1.3, -0.8, -0.3), (1.3, 2.7, 0.3), 0.05, 420),
         P_("bois", "c98f58", boite((0, 1.5, 0), (0.98, 0.62, 0.045), 0.04), (-1.1, 0.8, -0.15), (1.1, 2.2, 0.15), 0.06, 220),
         P_("bois", "a8553a", lambda p: np.maximum(np.abs(p[:, 1] - 2.44 + 0.10 * p[:, 0] ** 2 + 0.55 * np.abs(p[:, 2])) - 0.045, np.maximum(np.abs(p[:, 0]) - 1.28, np.abs(p[:, 2]) - 0.34)), (-1.4, 1.9, -0.45), (1.4, 2.6, 0.45), 0.05, 420)]
    for k, x in enumerate((-0.62, 0.02, 0.64)):
        l, h, y, a = g.uniform(0.21, 0.27), g.uniform(0.27, 0.38), 1.5 + g.uniform(-0.10, 0.12), g.uniform(-9, 9)
        M = rot(0, 0, a)
        P.append(P_("uni", ("fdf6e6", "f6dfa6", "e4eef6", "f8dcd2")[(k + graine) % 4], boite((x, y, 0.062), (l, h, 0.012), 0.008, M), (x - 0.5, y - 0.55, 0.0), (x + 0.5, y + 0.55, 0.12), 0.035, 140))
        P.append(P_("uni", "6b5a72", unir(*[boudin(tuple(M @ V(x0, y0, 0) + V(x, y, 0.078)), tuple(M @ V(x1, y0 - 0.01, 0) + V(x, y, 0.078)), 0.013) for (x0, x1, y0) in ((-l * 0.7, l * 0.6, h * 0.35), (-l * 0.7, l * 0.35, h * 0.0), (-l * 0.7, l * 0.55, -h * 0.35))]), (x - 0.5, y - 0.5, 0.03), (x + 0.5, y + 0.5, 0.13), 0.018, 150))
        P.append(P_("uni", ("e2503c", "4f7fd0", "f2b63c")[(k + graine) % 3], boule(tuple(M @ V(0, h * 0.82, 0) + V(x, y, 0.10)), 0.052), (x - 0.4, y, 0.0), (x + 0.4, y + 0.55, 0.2), 0.022, 90))
    return P, [maille(boite((0, 1.1, 0), (1.05, 1.35, 0.09), 0.04), (-1.3, -0.6, -0.3), (1.3, 2.7, 0.3), 0.14, 120)]


def cristal(h=2.5, c="8fd6f0", graine=0, n=5):
    """Un bouquet de cristaux, qui luisent."""
    g = np.random.default_rng(graine)
    fs = []
    for i in range(n):
        a, q = 6.283 * i / max(1, n - 1), 0 if i == 0 else h * 0.22
        k = h * (1 if i == 0 else g.uniform(0.45, 0.75))
        R = rot(0, 0, 0) if i == 0 else rot(28 * math.cos(a), 0, -28 * math.sin(a))
        def f(p, a=a, q=q, k=k, R=R):
            w = (p - V(q * math.sin(a), 0, q * math.cos(a))) @ R
            t = np.arctan2(w[:, 0], w[:, 2])
            d = np.hypot(w[:, 0], w[:, 2]) * np.cos((t + math.pi / 6) % (math.pi / 3) - math.pi / 6)
            rr = k * 0.20
            return np.maximum(np.maximum(d - rr, (d + (w[:, 1] - k) * 0.42) * 0.9), -0.5 - w[:, 1])
        fs.append(f)
    A = solide("verre", c, unir(*fs), (-h * 0.8, -0.4, -h * 0.8), (h * 0.8, h * 1.1, h * 0.8), h * 0.045, 900, h * 0.08)
    return [A[0]], [A[1]]
