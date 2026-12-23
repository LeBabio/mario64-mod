"""
Sculpture : des formes douces décrites par des distances (SDF), fondues entre elles comme de la pâte à modeler,
puis transformées en maillages légers à normales lisses, avec les poids des os. Tout est calculé ici.
Unités : mètres. Un personnage regarde vers +z, les pieds en y = 0.
"""
import json
import os

import fast_simplification
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "persos")


def V(*a):
    return np.array(a, float)


def rot(ax=0, ay=0, az=0):
    """Matrice de rotation (degrés), dans l'ordre x, y, z."""
    a, b, c = np.radians([ax, ay, az])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X


# --- les formes : chacune rend une fonction p (N,3) -> distance (N)
def boule(c, r):
    c = V(*c)
    return lambda p: np.linalg.norm(p - c, axis=1) - r


def oeuf(c, r, R=None):
    c, r = V(*c), V(*r)

    def f(p):
        q = p - c
        if R is not None:
            q = q @ R
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / (r * r), axis=1)
        return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
    return f


def boudin(a, b, ra, rb=None):
    """Un cylindre arrondi de a à b, de rayon ra puis rb."""
    a, b = V(*a), V(*b)
    rb = ra if rb is None else rb

    def f(p):
        ba = b - a
        h = np.clip(((p - a) @ ba) / (ba @ ba), 0, 1)
        return np.linalg.norm(p - a - h[:, None] * ba, axis=1) - (ra + (rb - ra) * h)
    return f


def chemin(points, rayons):
    """Une mèche, une corde : des boudins mis bout à bout."""
    fs = [boudin(points[i], points[i + 1], rayons[i], rayons[i + 1]) for i in range(len(points) - 1)]
    return lambda p: np.min([f(p) for f in fs], axis=0)


def boite(c, e, r=0.02, R=None):
    c, e = V(*c), V(*e) - r

    def f(p):
        q = p - c
        if R is not None:
            q = q @ R
        q = np.abs(q) - e
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
    return f


def anneau(c, R1, r, M=None, plat=(1, 1, 1)):
    """Un tore autour de l'axe y."""
    c, plat = V(*c), V(*plat)

    def f(p):
        q = p - c
        if M is not None:
            q = q @ M
        q = q / plat
        return (np.hypot(np.hypot(q[:, 0], q[:, 2]) - R1, q[:, 1]) - r) * plat.min()
    return f


def tour(profil, c=(0, 0, 0), k=1.0, plis=0, creux=0.0, zplat=1.0):
    """Une forme tournée : profil = [(y, rayon)...]. Les plis ondulent vers le bas."""
    c = V(*c)
    ys, rs = np.array([a for a, _ in profil], float), np.array([b for _, b in profil], float)

    def f(p):
        q = p - c
        a = np.arctan2(q[:, 2], q[:, 0])
        d = np.hypot(q[:, 0], q[:, 2] / zplat)
        r = np.interp(q[:, 1], ys, rs)
        if plis:
            bas = np.clip((ys[-1] - q[:, 1]) / (ys[-1] - ys[0]), 0, 1)
            r = r + creux * bas ** 1.5 * np.sin(a * plis + 0.6)
        lat = (d - r) * 0.86
        haut = np.maximum(q[:, 1] - ys[-1], ys[0] - q[:, 1])
        return np.where((lat > 0) & (haut > 0), np.hypot(lat, haut), np.maximum(lat, haut))
    return f


# --- les opérations
def fondre(k, *fs):
    def f(p):
        d = fs[0](p)
        for g in fs[1:]:
            e = g(p)
            h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
            d = e * (1 - h) + d * h - k * h * (1 - h)
        return d
    return f


def caillou(c, r, graine=0, k=0.045, faces=13, etire=(1, 1, 1)):
    """Une pierre : quelques grandes facettes, aux arêtes usées. f.arete(p) : 1 sur les arêtes, 0 au milieu des facettes."""
    g = np.random.default_rng(graine)
    i = np.arange(faces) + 0.5
    ph, th = np.arccos(1 - 2 * i / faces), np.pi * (1 + 5 ** 0.5) * i
    n = np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1) + g.normal(0, 0.22, (faces, 3))
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    d = r * g.uniform(0.80, 1.0, faces)
    c, e, k = V(*c), V(*etire), k * r

    def plans(p):
        return ((p - c) / e) @ n.T - d

    def f(p):
        x = plans(p)
        m = x.max(1, keepdims=True)
        return (m[:, 0] + k * np.log(np.exp((x - m) / k).sum(1))) * e.min()

    def arete(p):
        x = np.sort(plans(p), 1)
        return np.exp(-(x[:, -1] - x[:, -2]) / (0.075 * r))
    f.arete = arete
    return f


def unir(*fs):
    return lambda p: np.min([f(p) for f in fs], axis=0)


def ronger(a, b, k=0.01):
    """a moins b, avec un bord adouci."""
    def f(p):
        d, e = a(p), -b(p)
        h = np.clip(0.5 - 0.5 * (e - d) / k, 0, 1)
        return e * (1 - h) + d * h + k * h * (1 - h) if False else np.maximum(d, e) + 0 * h
    return f


def garder(a, b):
    return lambda p: np.maximum(a(p), b(p))


def symetrique(f):
    return lambda p: f(np.column_stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]]))


def gonfler(f, r):
    return lambda p: f(p) - r


def onduler(f, amp, freq, graine=0):
    g = np.random.default_rng(graine)
    ph = g.uniform(0, 6.28, (3, 3))
    di = g.normal(0, 1, (3, 3))

    def h(p):
        s = sum(np.sin(p @ di[i] * freq + ph[i, 0]) for i in range(3)) / 3
        return f(p) + amp * s
    return h


# --- du champ de distances au maillage
# des lentilles : un tour de points, un sommet dessus, un dessous ; de quoi faire une feuille ou une fleur, avec son trait
def lentilles(L):
    v, nr, t_ = [], [], []
    for c, n, a, tour_, e in L:                                 # centre, dessus, sens, [(angle, rayon)], épaisseur
        n = n / np.linalg.norm(n)
        a = a - n * (a @ n)
        a /= np.linalg.norm(a)
        b = np.cross(n, a)
        k, d = len(tour_), len(v)
        P = [c + r * (np.cos(q) * a + np.sin(q) * b) for q, r in tour_]
        v += P + [c + e * n, c - e * n]
        nr += [(x - c) / np.linalg.norm(x - c) * 0.45 + n for x in P] + [n, -n]
        t_ += [(d + i, d + k, d + (i + 1) % k) for i in range(k)] + [(d + i, d + (i + 1) % k, d + k + 1) for i in range(k)]
    nr = np.array(nr)
    return np.array(v), nr / np.linalg.norm(nr, axis=1, keepdims=True), np.array(t_)
PETALES = np.array([(j * np.pi / 5, 1.0 if j % 2 == 0 else 0.55) for j in range(10)])
FEUILLE = np.array([(0, 1.35), (0.75, 0.72), (2.2, 0.62), (np.pi, 0.7), (-2.2, 0.62), (-0.75, 0.72)])
COEUR = np.array([(j * np.pi / 3, 0.32) for j in range(6)])


def fleurir(ou, g, penche=0.5):
    """Des fleurs à cinq pétales. ou : (place, dessus, taille). Rend les pétales, puis les cœurs."""
    L, C = [], []
    for c, n, u in ou:
        n = V(*n) + penche * g.normal(0, 0.45, 3)
        n /= np.linalg.norm(n)
        a = g.normal(0, 1, 3)
        L.append((V(*c), n, a, PETALES * (1, u), 0.16 * u))
        C.append((V(*c) + n * 0.13 * u, n, a, COEUR * (1, u), 0.24 * u))
    return lentilles(L), lentilles(C)


def mailler(f, pas=0.01, faces=2500, boite_=((-1.2, -0.1, -1.0), (1.2, 2.6, 1.0))):
    lo, hi = V(*boite_[0]), V(*boite_[1])
    g = 0.045
    axes = [np.arange(lo[i], hi[i] + g, g) for i in range(3)]
    G = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    d = f(G)
    dedans = G[d < g * 1.0]
    lo, hi = dedans.min(0) - g, dedans.max(0) + g
    n = np.ceil((hi - lo) / pas).astype(int) + 1
    axes = [lo[i] + pas * np.arange(n[i]) for i in range(3)]
    G = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    champ = np.concatenate([f(b) for b in np.array_split(G, max(1, len(G) // 200000))]).reshape(n)
    v, t, _, _ = marching_cubes(champ, 0.0, spacing=(pas,) * 3)
    v = v + lo
    if len(t) > faces:
        v0 = v
        v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=faces, agg=4)
        # (la simplification lance parfois un point très loin : on le ramène sur la surface)
        d, i = cKDTree(v0).query(v)
        v = np.where((d > pas * 1.2)[:, None], v0[i], v)
    v = np.asarray(v, float)
    # on recolle les points sur la surface, et les normales viennent du champ lui-même
    e = 0.002
    grad = lambda q: np.stack([f(q + e * np.eye(3)[i]) - f(q - e * np.eye(3)[i]) for i in range(3)], 1) / (2 * e)
    for _ in range(2):
        gr = grad(v)
        l = np.linalg.norm(gr, axis=1, keepdims=True)
        v = v - gr / np.maximum(l, 1e-6) * np.clip(f(v)[:, None], -pas, pas) * 0.8
    gr = grad(v)
    nrm = gr / np.maximum(np.linalg.norm(gr, axis=1, keepdims=True), 1e-6)
    # l'ordre des sommets : face avant dans le sens des aiguilles (Godot)
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    fn = np.cross(b - a, c - a)
    env = (fn * nrm[t[:, 0]]).sum(1) > 0
    t = np.where(env[:, None], t[:, [0, 2, 1]], t)
    return v, nrm, t


def projeter(f, x0, x1, y0, y1, nx=22, ny=22, z0=0.6, ecart=0.0035):
    """Une pièce de tissu posée sur la face avant d'une forme : le visage y est dessiné."""
    xs, ys = np.linspace(x0, x1, nx), np.linspace(y1, y0, ny)
    X, Y = np.meshgrid(xs, ys)
    p = np.column_stack([X.ravel(), Y.ravel(), np.full(X.size, z0)])
    for _ in range(70):
        p[:, 2] -= np.clip(f(p), -0.05, 0.05) * 0.8
    e = 0.004
    gr = np.stack([f(p + e * np.eye(3)[i]) - f(p - e * np.eye(3)[i]) for i in range(3)], 1)
    nrm = gr / np.maximum(np.linalg.norm(gr, axis=1, keepdims=True), 1e-6)
    bon = np.abs(f(p)) < 0.01                                # (au bord, certains rayons passent à côté de la tête)
    p = p + nrm * ecart
    U, W = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny))
    t = []
    for j in range(ny - 1):
        for i in range(nx - 1):
            k = j * nx + i
            t += [[k, k + 1, k + nx], [k + 1, k + nx + 1, k + nx]]
    p[~bon] = p[bon].mean(0)
    t = [q for q in t if all(bon[i] for i in q)]
    return p, nrm, np.array(t), np.column_stack([U.ravel(), W.ravel()])


def poids(v, os_, noms, choix, flou=0.035):
    """Quatre os au plus par point : les plus proches parmi ceux permis à la pièce."""
    d = []
    for n in choix:
        a, b = V(*os_[n][1]), V(*os_[n][2])
        ba = b - a
        h = np.clip(((v - a) @ ba) / max(ba @ ba, 1e-9), 0, 1)
        d.append(np.linalg.norm(v - a - h[:, None] * ba, axis=1))
    d = np.array(d).T
    w = np.exp(-(d - d.min(1, keepdims=True)) / flou)
    idx = np.zeros((len(v), 4), int)
    pw = np.zeros((len(v), 4))
    o = np.argsort(-w, axis=1)[:, :4]
    for k in range(o.shape[1]):
        idx[:, k] = np.array([noms.index(choix[j]) for j in o[:, k]])
        pw[:, k] = np.take_along_axis(w, o[:, k:k + 1], 1)[:, 0]
    pw[pw < 0.04] = 0
    return idx, pw / pw.sum(1, keepdims=True)


class Perso:
    """os_ : {nom: (parent, tete, bout)}."""

    def __init__(self, nom, os_, **infos):
        self.nom, self.os, self.noms, self.pieces, self.infos = nom, os_, list(os_), [], infos

    def piece(self, nom, couleur, f, os_, pas=0.01, faces=1500, flou=0.035, matiere="uni", trait=1.0, zone=None):
        z = zone or ((-1.3, -0.2, -1.2), (1.3, 3.0, 1.2))
        v, n, t = mailler(f, pas, faces, z)
        self.brut(nom, couleur, v, n, t, os_, flou, matiere, trait)

    def brut(self, nom, couleur, v, n, t, os_, flou=0.035, matiere="uni", trait=1.0, uv=None, fonce=None):
        # fonce : (couleur, part de cette couleur à chaque point) pour un dégradé, ou plusieurs, l'un après l'autre
        i, w = poids(v, self.os, self.noms, os_, flou)
        self.pieces.append(dict(nom=nom, couleur=couleur, matiere=matiere, trait=trait, v=v, n=n, t=t, i=i, w=w, fonce=fonce,
                                uv=np.zeros((len(v), 2)) if uv is None else uv))

    def ecrire(self):
        os.makedirs(SORTIE, exist_ok=True)
        octets, pieces = b"", []

        def ajoute(a, typ):
            nonlocal octets
            d = len(octets)
            octets += np.ascontiguousarray(a, dtype=typ).tobytes()
            return [d, len(octets)]
        # une surface par matière : la couleur est portée par les points, et l'épaisseur du trait par leur alpha
        for mat in dict.fromkeys(p["matiere"] for p in self.pieces):
            gr = [p for p in self.pieces if p["matiere"] == mat]
            dec = np.cumsum([0] + [len(p["v"]) for p in gr])
            col = [np.tile([int(p["couleur"][k:k + 2], 16) for k in (0, 2, 4)] + [int(255 * min(1, p["trait"]))], (len(p["v"]), 1)) for p in gr]
            for c, p in zip(col, gr):
                if p.get("fonce"):
                    for f, k in (p["fonce"] if isinstance(p["fonce"], list) else [p["fonce"]]):
                        c[:, :3] = c[:, :3] * (1 - k[:, None]) + np.array([int(f[q:q + 2], 16) for q in (0, 2, 4)]) * k[:, None]
            C = lambda k: np.concatenate([p[k] for p in gr])
            pieces.append(dict(matiere=mat, v=ajoute(C("v"), "<f4"), n=ajoute(C("n"), "<f4"), uv=ajoute(C("uv"), "<f4"), col=ajoute(np.concatenate(col), "u1"),
                               os=ajoute(C("i"), "<i4"), poids=ajoute(C("w"), "<f4"), t=ajoute(np.concatenate([p["t"] + dec[k] for k, p in enumerate(gr)]), "<i4")))
        d = dict(os=[dict(nom=n, parent=self.noms.index(o[0]) if o[0] else -1, tete=[round(float(x), 4) for x in o[1]]) for n, o in self.os.items()],
                 pieces=pieces, **self.infos)
        json.dump(d, open(os.path.join(SORTIE, self.nom + ".json"), "w"), ensure_ascii=False)
        open(os.path.join(SORTIE, self.nom + ".bin"), "wb").write(octets)
        print("%-10s %5d triangles, %d pièces, %d Ko" % (self.nom, sum(len(p["t"]) for p in self.pieces), len(pieces), len(octets) // 1024))
