"""
Les bâtiments : murs bombés, toits qui ondulent, portes et fenêtres arrondies, tous à la taille d'Ocre (1,50 m).
Sculptés avec les mêmes formes douces que les personnages (sculpture.py). Une maison regarde vers +z, posée en y = 0.
"""
import fast_simplification
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

from sculpture import FEUILLE, V, anneau, boite, boudin, boule, chemin, fleurir, fondre, lentilles, oeuf, rot, tour, unir


def smax(a, b, k):
    h = np.clip(0.5 - 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h + k * h * (1 - h)


def maille(f, lo, hi, pas=0.1, faces=3000):
    """Champ de distances -> triangles lisses (points, normales, triangles)."""
    lo, hi = V(*lo), V(*hi)
    n = np.ceil((hi - lo) / pas).astype(int) + 1
    axes = [lo[i] + pas * np.arange(n[i]) for i in range(3)]
    G = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    champ = np.concatenate([f(b) for b in np.array_split(G, max(1, len(G) // 150000))]).reshape(n)
    v, t, _, _ = marching_cubes(champ, 0.0, spacing=(pas,) * 3)
    v = v + lo
    if len(t) > faces:
        v0 = v
        v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=faces, agg=3)
        d, i = cKDTree(v0).query(v)
        v = np.where((d > pas * 1.2)[:, None], v0[i], v)
    v = np.asarray(v, float)
    e = pas * 0.12
    grad = lambda q: np.stack([f(q + e * np.eye(3)[i]) - f(q - e * np.eye(3)[i]) for i in range(3)], 1) / (2 * e)
    for _ in range(2):
        gr = grad(v)
        l2 = np.maximum((gr * gr).sum(1, keepdims=True), 0.05)
        v = v - gr / l2 * np.clip(f(v)[:, None], -pas, pas) * 0.8
    gr = grad(v)
    nrm = gr / np.maximum(np.linalg.norm(gr, axis=1, keepdims=True), 1e-6)
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    env = (np.cross(b - a, c - a) * nrm[t].sum(1)).sum(1) > 0
    return v, nrm, np.where(env[:, None], t[:, [0, 2, 1]], t)


class Piece:
    def __init__(self, tex, couleur, v, n, t, uv=None, mur=False):
        self.tex, self.couleur, self.v, self.n, self.t, self.mur = tex, couleur, v, n, t, mur
        self.uv = np.zeros((len(v), 2)) if uv is None else uv

    def place(self, p=(0, 0, 0), R=None, e=1.0, couleur=None):
        R = np.eye(3) if R is None else R
        return Piece(self.tex, couleur or self.couleur, (self.v * e) @ R.T + V(*p), self.n @ R.T, self.t, self.uv, self.mur)


def ry(a):
    return rot(0, a, 0)


# ------------------------------------------------------------------------------------------------ plans et toits
def plan_rond(a, b, r):
    """Distance à un rectangle aux coins très ronds, dans le plan xz."""
    def f(x, z):
        qx, qz = np.abs(x) - a + r, np.abs(z) - b + r
        return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - r
    return f


class Toit:
    """Un toit qui ondule. genre : 'pignon' (faîte selon x), 'croupe' (quatre pentes), 'cone'."""

    def __init__(self, genre, a, b, y, h, deb=0.75, creux=1.25, penche=0.0):
        self.genre, self.a, self.b, self.y, self.h, self.deb, self.creux, self.penche = genre, a, b, y, h, deb, creux, penche
        self.plan = plan_rond(a + deb, b + deb, min(a, b) + deb if genre == "cone" else 1.1 + deb * 0.5)

    def dessus(self, p):
        x, z = p[:, 0], p[:, 2]
        A, B = self.a + self.deb, self.b + self.deb
        if self.genre == "pignon":
            u = np.sqrt((z / B) ** 2 + 0.010)
            k = np.clip(1.05 - u, 0, None)
            bosse = 0.30 * (x / A) ** 2                                  # le faîte se creuse un peu au milieu
        elif self.genre == "croupe":
            q = np.sqrt((np.maximum(np.abs(x) - (A - B), 0) / B) ** 2 + (z / B) ** 2 + 0.008) if A > B else np.sqrt((x / A) ** 2 + (z / B) ** 2 + 0.008)
            k = np.clip(1.05 - q, 0, None)
            bosse = 0.0
        else:
            q = np.sqrt((x / A) ** 2 + (z / B) ** 2 + 0.0015)
            k = np.clip(1.03 - q, 0, None)
            bosse = 0.0
        return self.y + self.h * k ** self.creux + bosse + self.penche * x

    def champ(self, ep=0.30):
        def f(p):
            t = self.dessus(p)
            d = smax((p[:, 1] - t) * 0.74, (t - ep - p[:, 1]) * 0.74, 0.10)
            return smax(d, self.plan(p[:, 0], p[:, 2]), 0.16)
        return f

    def uv(self, v, pas=0.42):
        """Les tuiles suivent la pente : u le long du bord, v vers le haut."""
        x, z = v[:, 0], v[:, 2]
        if self.genre == "pignon":
            s = np.hypot(np.abs(z), (self.h / (self.b + self.deb)) * np.abs(z))
            return np.column_stack([x / (pas * 8), s / (pas * 8)])
        r = np.hypot(x, z)
        return np.column_stack([np.arctan2(x, z) * max(2, round((self.a + self.deb) * 6.28 / (pas * 8))) / 6.2832, r * np.hypot(1, self.h / (self.b + self.deb)) / (pas * 8)])


def murs(a, b, h, r=0.9, evase=0.05, toit=None, bas=0.0):
    pl = plan_rond(a, b, r)

    def f(p):
        y = np.clip(p[:, 1] / h, -0.3, 1.2)
        e = 1 + evase * y ** 2 + 0.035 * np.clip(0.25 - y, 0, 1) * 2
        d = pl(p[:, 0] / e, p[:, 2] / e) * 0.97
        haut = p[:, 1] - h if toit is None else (p[:, 1] - toit.dessus(p) + 0.17) * 0.74
        return smax(smax(d, haut, 0.06), bas - p[:, 1], 0.03)
    return f


# ------------------------------------------------------------------------------------------------ les détails, faits une seule fois
def fin(f, lo, hi, pas, faces):
    return maille(f, lo, hi, pas, int(faces * 0.42))


def arche(l, h, z0, z1, plein=0.0):
    """Une forme de porte (rectangle surmonté d'un demi-cercle), épaisse de z0 à z1."""
    def f(p):
        x, y = np.abs(p[:, 0]), p[:, 1]
        ha = h - l / 2
        bas = np.hypot(np.maximum(x - l / 2, 0), np.maximum(-y, 0)) + np.minimum(np.maximum(x - l / 2, -y), 0)
        d = np.where(y < ha, bas, np.hypot(x, y - ha) - l / 2)
        return smax(d - plein, np.maximum(p[:, 2] - z1, z0 - p[:, 2]), 0.03)
    return f


_cache = {}


def une_fois(f):
    def g(*a, **k):
        cle = (f.__name__, a, tuple(sorted(k.items())))
        if cle not in _cache:
            _cache[cle] = f(*a, **k)
        return _cache[cle]
    return g


STORE = 3.08                # la hauteur des stores, au ras du mur (la toile tendue fait rebondir : voir l'objet « store »)
PERRON = 0.34               # les portes sont surélevées : deux marches rondes y mènent


@une_fois
def porte(l=1.25, h=2.15, bois="4f8f86", cadre="f6ead0"):
    """Une porte ronde, peinte de la couleur des volets, bien en avant du mur, avec son encadrement et ses deux marches. Le seuil est à y = 0."""
    out, inn = arche(l + 0.44, h + 0.22, -0.3, 0.24), arche(l, h, -0.6, 0.6)
    fc = lambda p: smax(out(p), -inn(p), 0.05)
    P = [Piece("uni", cadre, *fin(fc, (-1.1, -0.05, -0.35), (1.1, h + 0.45, 0.35), 0.045, 1000))]
    feuille = arche(l + 0.04, h + 0.02, -0.25, 0.12)
    ronde = lambda p: np.hypot(p[:, 0], p[:, 1] - h * 0.70)
    rain = lambda p: np.min([np.abs(p[:, 0] - x) for x in (-l * 0.30, -l * 0.10, l * 0.10, l * 0.30)], axis=0)
    fl = lambda p: smax(smax(feuille(p), 0.035 - np.maximum(rain(p), 0.10 - p[:, 2]), 0.02), 0.27 - ronde(p), 0.02)
    P.append(Piece("uni", bois, *fin(fl, (-0.9, -0.05, -0.3), (0.9, h + 0.2, 0.2), 0.032, 1500)))
    P.append(Piece("uni", _fonce(bois, 0.62), *fin(lambda p: smax(feuille(p) + 0.05, 0.25 - ronde(p), 0.02), (-0.9, -0.05, -0.3), (0.9, h + 0.2, 0.15), 0.05, 260)))
    P.append(Piece("verre", "ffd98a", *fin(lambda p: np.maximum(ronde(p) - 0.27, np.abs(p[:, 2] - 0.05) - 0.03), (-0.35, h * 0.7 - 0.35, -0.05), (0.35, h * 0.7 + 0.35, 0.12), 0.035, 140)))
    P.append(Piece("uni", cadre, *fin(lambda p: np.minimum(np.maximum(np.abs(ronde(p) - 0.28) - 0.035, np.abs(p[:, 2] - 0.12) - 0.05),
                                                          np.maximum(np.maximum(np.minimum(np.abs(p[:, 0]), np.abs(p[:, 1] - h * 0.70)) - 0.022, ronde(p) - 0.28), np.abs(p[:, 2] - 0.10) - 0.03)), (-0.4, h * 0.7 - 0.4, 0.0), (0.4, h * 0.7 + 0.4, 0.22), 0.028, 420)))
    P.append(Piece("uni", "e6b23c", *fin(boule((l / 2 - 0.2, h * 0.43, 0.20), 0.075), (0.2, 0.6, 0.05), (0.7, 1.3, 0.35), 0.025, 140)))
    P.append(Piece("pierre", "e6dcc8", *fin(lambda p: marches(p), (-1.7, -PERRON - 0.3, -0.3), (1.7, 0.12, 1.75), 0.05, 700)))
    return P


def marches(p, z=0.0):
    """Le perron : deux demi-lunes de pierre (le seuil est à y = 0)."""
    d = []
    for (r, y0) in ((0.98, 0.0), (1.42, -PERRON / 2)):
        q = np.hypot(p[:, 0], np.maximum(p[:, 2] - z, 0.0) * 1.05) - r
        d.append(smax(np.maximum(q, p[:, 1] - y0), np.maximum(-PERRON - 0.25 - p[:, 1], z - 0.25 - p[:, 2]), 0.05))
    return np.minimum(*d)


@une_fois
def fenetre(l=0.95, h=1.3, cadre="f3e8d2", volet="4f8f86", fleurs=True, volets=True, teinte_fleur="e8566c"):
    out, inn = arche(l + 0.24, h + 0.12, -0.25, 0.17), arche(l, h, -0.6, 0.6)
    croix = unir(boite((0, h * 0.5, 0.09), (0.035, h * 0.52, 0.035), 0.02), boite((0, h * 0.5, 0.09), (l * 0.52, 0.035, 0.035), 0.02))
    fc = lambda p: np.minimum(smax(out(p), -inn(p), 0.03), np.maximum(croix(p), inn(p)))
    P = [Piece("uni", cadre, *fin(fc, (-l / 2 - 0.3, -0.2, -0.3), (l / 2 + 0.3, h + 0.25, 0.25), 0.04 * max(1, l), 900)),
         Piece("verre", "ffd98a", *fin(arche(l + 0.04, h + 0.02, -0.2, 0.10), (-l / 2 - 0.2, -0.05, -0.25), (l / 2 + 0.2, h + 0.1, 0.13), 0.06, 120))]
    if volets:
        def un(m):
            c = V(m * (l / 2 + 0.38), h * 0.47, 0.08)
            f = boite(c, (0.22, h * 0.47, 0.045), 0.04, rot(0, m * -9, 0))
            g = [boite(c + V(0, k * h * 0.2, 0.05), (0.15, 0.05, 0.03), 0.02, rot(0, m * -9, 0)) for k in (-1.4, -0.45, 0.45, 1.4)]
            return unir(f, *g)
        for m in (-1, 1):
            c = m * (l / 2 + 0.38)
            P.append(Piece("uni", volet, *fin(un(m), (c - 0.35, -0.1, -0.1), (c + 0.35, h + 0.1, 0.25), 0.035, 360)))
    if fleurs:
        P.append(Piece("bois", "a9683c", *fin(boite((0, -0.16, 0.24), (l * 0.6, 0.12, 0.15), 0.05), (-l * 0.6 - 0.2, -0.35, 0.0), (l * 0.6 + 0.2, 0.05, 0.5), 0.04, 200)))
        g = np.random.default_rng(int(teinte_fleur, 16) % 997)
        f = unir(*[boule((x, 0.02 + g.uniform(-0.02, 0.05), 0.26 + g.uniform(-0.05, 0.06)), g.uniform(0.09, 0.13)) for x in np.linspace(-l * 0.5, l * 0.5, int(7 * max(1, l)))])
        P.append(Piece("uni", "6fae45", *fin(f, (-l * 0.5 - 0.3, -0.15, 0.05), (l * 0.5 + 0.3, 0.25, 0.5), 0.035, 420)))
        f, c = fleurir([((x + g.uniform(-0.04, 0.04), 0.125 + 0.05 * (i % 2) + g.uniform(-0.02, 0.02), 0.36 - 0.10 * (i % 2) + g.uniform(-0.03, 0.03)), (0, 0.75, 0.9 - 0.4 * (i % 2)), g.uniform(0.075, 0.10)) for i, x in enumerate(np.linspace(-l * 0.52, l * 0.52, int(10 * max(1, l))))], g)
        P += [Piece("uni", teinte_fleur, *f), Piece("uni", "ffe08a" if teinte_fleur != "f2b63c" else "fff6dc", *c)]
    return P


@une_fois
def oculus(r=0.42, cadre="f3e8d2"):
    M = rot(90, 0, 0)
    return [Piece("uni", cadre, *fin(anneau((0, 0, 0.02), r + 0.05, 0.10, M), (-0.8, -0.8, -0.2), (0.8, 0.8, 0.2), 0.04, 420)),
            Piece("verre", "ffd98a", *fin(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1]) - r, np.abs(p[:, 2] + 0.03) - 0.05), (-0.7, -0.7, -0.15), (0.7, 0.7, 0.1), 0.05, 100))]


@une_fois
def cheminee(h=1.9, brique="c9785a"):
    corps = fondre(0.12, chemin([(0, -0.6, 0), (0.02, h * 0.5, 0), (0.09, h, 0.02)], [0.33, 0.30, 0.28]), boite((0.09, h, 0.02), (0.38, 0.13, 0.38), 0.10))
    pot = tour([(h, 0.17), (h + 0.42, 0.21), (h + 0.5, 0.17)], c=(0.09, 0, 0.02))
    return [Piece("pierre", brique, *fin(corps, (-0.6, -0.8, -0.6), (0.7, h + 0.4, 0.6), 0.06, 700)),
            Piece("uni", "b0593a", *fin(pot, (-0.3, h - 0.1, -0.4), (0.5, h + 0.7, 0.4), 0.05, 200))]


@une_fois
def lampe():
    bras = chemin([(0, 0, 0), (0, 0.10, 0.22), (0, 0.02, 0.40)], [0.03, 0.028, 0.024])
    return [Piece("uni", "4a3b3b", *fin(unir(bras, tour([(-0.10, 0.17), (0.02, 0.05)], c=(0, 0.02, 0.42))), (-0.3, -0.3, -0.1), (0.3, 0.3, 0.7), 0.025, 300)),
            Piece("verre", "ffcf5a", *fin(oeuf((0, -0.20, 0.42), (0.11, 0.14, 0.11)), (-0.2, -0.4, 0.25), (0.2, 0.0, 0.6), 0.03, 180))]


@une_fois
def store(l=3.4, prof=1.5, c1="e2564a", c2="f7ecd6", bandes=8):
    """Une toile tendue, rayée, qui retombe un peu : on peut marcher dessus."""
    P = []
    pas = l / bandes
    for i in range(bandes):
        x0 = -l / 2 + i * pas

        def f(p, x0=x0):
            u = np.clip(p[:, 2] / prof, 0, 1)
            y = -0.55 * u - 0.18 * u * (1 - u) * 2 - 0.05 * np.cos((p[:, 0] - x0) / pas * 6.2832) * u
            d = np.abs(p[:, 1] - y) * 0.85 - 0.045
            pan = np.maximum(np.abs(p[:, 2] - prof) - 0.045, np.abs(p[:, 1] - (y - 0.14)) - 0.16 + 0.10 * (np.abs(p[:, 0] - x0 - pas / 2) / pas * 2) ** 2)
            d = np.maximum(d, np.maximum(-p[:, 2] - 0.05, p[:, 2] - prof))
            return np.maximum(np.minimum(d, pan), np.abs(p[:, 0] - x0 - pas / 2) - pas / 2)
        P.append(Piece("uni", c1 if i % 2 == 0 else c2, *fin(f, (x0 - 0.06, -1.1, -0.15), (x0 + pas + 0.06, 0.15, prof + 0.15), 0.055, 240)))
    return P


@une_fois
def lierre(h=3.0, graine=1):
    g = np.random.default_rng(graine)
    f = fondre(0.12, *[oeuf((g.normal(0, 0.28) * (1.2 - i / 16), 0.15 + i / 15 * h, g.uniform(-0.02, 0.08)), (g.uniform(0.22, 0.36), g.uniform(0.2, 0.3), 0.15)) for i in range(16)])
    v, n, t = fin(f, (-1.3, -0.2, -0.3), (1.3, h + 0.6, 0.45), 0.06, 900)
    L = []
    for i in g.choice(np.flatnonzero(n[:, 2] > 0.15), int(26 * h), replace=True):      # des feuilles, la pointe en bas
        L.append((v[i] + n[i] * 0.03, n[i] + g.normal(0, 0.25, 3), V(g.normal(0, 0.6), -1, 0.2), FEUILLE * (1, g.uniform(0.07, 0.11)), 0.02))
    return [Piece("uni", "5f9c3f", v, n, t), Piece("uni", "7dbb4a", *lentilles(L))]


# ------------------------------------------------------------------------------------------------ une maison
def maison(a=2.8, b=2.5, h=3.0, toit="pignon", ht=3.0, mur="f2d9a0", tuile="d9694a", volet="4f8f86", fleur="e8566c", bois="8a5233", etages=1, colombage=False,
           boutique=None, chem=(1.2, -0.7), arrondi=0.95, lucarne=True, graine=0, porte_x=0.0):
    """Rend (pièces, champ plein pour les collisions, hauteur)."""
    g = np.random.default_rng(graine)
    rond = toit == "cone"
    r = min(a, b) if rond else arrondi
    T = Toit(toit, a, b, h, ht, 0.62 if etages > 1 else 0.72, 1.35 if rond else 1.18, g.uniform(-0.03, 0.03) if toit == "pignon" else 0.0)
    m = murs(a, b, h, r, 0.05, T, -0.8)
    ft = T.champ()
    A, B = a + 1.0, b + 1.0
    P = [Piece("crepi", mur, *maille(m, (-A, -0.85, -B), (A, h + ht + 0.2, B), 0.11, 1300), mur=True)]
    v, n, t = maille(ft, (-A - 0.2, h - 0.8, -B - 0.2), (A + 0.2, h + ht + 0.8, B + 0.2), 0.10, 2000)
    P.append(Piece("tuile", tuile, v, n, t, T.uv(v)))
    # le pied du mur, en pierre
    px = a * 0.48 if boutique else porte_x
    pied0 = murs(a + 0.10, b + 0.10, 0.62, r + 0.08, 0.0, None, -0.85)
    pied = lambda p: smax(pied0(p), -np.maximum(np.maximum(np.abs(p[:, 0] - px) - 0.80, -p[:, 2]), PERRON - 0.4 - p[:, 1]), 0.03)      # (la pierre s'arrête de chaque côté de la porte)
    P.append(Piece("pierre", "c9bda9", *maille(pied, (-A, -0.9, -B), (A, 0.8, B), 0.09, 420)))
    if not rond and toit == "pignon":                                    # la planche de rive et le faîte
        ys = lambda x: T.dessus(np.array([[x, 0, 0]]))[0]
        xs = np.linspace(-a - T.deb * 0.86, a + T.deb * 0.86, 7)
        f = chemin([(x, ys(x) + 0.0, 0) for x in xs], [0.15] * 7)
        P.append(Piece("uni", _fonce(tuile, 0.82), *maille(f, (-A - 0.2, h + ht * 0.7, -0.4), (A + 0.2, h + ht + 1.0, 0.4), 0.06, 500)))
    elif rond:
        y = T.dessus(np.zeros((1, 3)))[0]
        P.append(Piece("uni", "e6b23c", *maille(unir(boudin((0, y - 0.2, 0), (0, y + 0.5, 0), 0.05), boule((0, y + 0.12, 0), 0.13), boule((0, y + 0.52, 0), 0.09)), (-0.3, y - 0.3, -0.3), (0.3, y + 0.8, 0.3), 0.035, 260)))

    def zmur(x, y, face="z"):                                           # où est le mur, à cette hauteur ?
        lo, hi = 0.0, 8.0
        for _ in range(30):
            c = (lo + hi) / 2
            p = V(x, y, c) if face == "z" else V(c, y, x)
            if m(p[None])[0] < 0:
                lo = c
            else:
                hi = c
        return lo

    def pose(L, x, y, cote, dy=0.0):
        """cote : 0 devant (+z), 1 à droite (+x), 2 derrière, 3 à gauche."""
        d = zmur(x, y + 0.6, "z" if cote % 2 == 0 else "x")
        q = {0: (x, y, d), 1: (d, y, -x), 2: (-x, y, -d), 3: (-d, y, x)}[cote]
        for k in L:
            P.append(k.place(q, ry(90 * cote)))
    F = lambda **k: fenetre(volet=volet, teinte_fleur=fleur, **k)
    if boutique:
        pose(porte(bois=volet), px, PERRON, 0)
        pose(fenetre(l=1.9, h=1.7, volets=False, teinte_fleur=fleur), -a * 0.36, 0.75, 0)
        pose(store(l=round(a * 1.72, 2), prof=1.75, c1=boutique), 0, STORE, 0)
    else:
        pose(porte(bois=volet), px, PERRON, 0)
        if a > 2.3 and not rond:
            for x in (-a * 0.60, a * 0.60) if abs(porte_x) < 0.1 else (-np.sign(porte_x) * a * 0.42,):
                pose(F(volets=False), x, 0.95, 0)
        pose(lampe(), porte_x + 1.05, 2.15, 0)
    cotes = [1, 2, 3] if rond else [1, 3, 2]
    for c in cotes:
        L = b if c % 2 else a
        if rond or L < 2.4:
            pose(F(), 0, 1.0, c)
        else:
            pose(F(fleurs=c != 2), -L * 0.42, 1.0, c)
            pose(F(fleurs=False), L * 0.42, 1.0, c)
    for e in range(1, etages):
        y = 3.55 + (e - 1) * 2.6
        for c in range(4):
            L = b if c % 2 else a
            if rond:
                pose(F(), 0, y, c)
            else:
                for x in (-L * 0.44, L * 0.44):
                    pose(F(fleurs=c in (0, 1, 3)), x, y, c)
    if toit == "pignon":
        for c in (1, 3):
            pose(oculus(), 0, h + ht * 0.30, c)
    if colombage:                                                       # des poutres douces, posées sur le crépi
        def raye(p):
            y = p[:, 1]
            lg = np.minimum(np.abs(y - 2.95) - 0.10, np.abs(y - h + 0.12) - 0.09)
            pp = np.where(np.abs(p[:, 0]) / a > np.abs(p[:, 2]) / b, p[:, 2], p[:, 0])
            for x in (-1.0, 0.0, 1.0):
                lg = np.minimum(lg, np.maximum(np.abs(pp - x * 1.25 - 0.05 * np.sin(y * 2)) - 0.085, 2.95 - y))
            return lg
        fm = murs(a, b, h, r, 0.05, T, 2.6)
        P.append(Piece("bois", "84512f", *maille(lambda p: smax(np.abs(fm(p)) - 0.055, raye(p), 0.03), (-A, 2.6, -B), (A, h + 0.2, B), 0.065, 1500)))
    luc = None
    if lucarne and toit != "cone" and ht > 2.2 and b > 2.3:
        yl = h + ht * 0.16
        zl = b * 0.62
        tl = Toit("pignon", 0.62, 1.1, 1.02, 0.55, 0.22, 1.1)
        R90 = lambda p: np.column_stack([p[:, 2], p[:, 1], p[:, 0]])
        corps = lambda p: murs(0.62, 0.95, 1.1, 0.12, 0.0, None, -0.6)(p)
        cap = lambda p: np.maximum(np.abs(p[:, 1] - (1.62 - 1.05 * np.sqrt(p[:, 0] ** 2 + 0.03))) * 0.68 - 0.09, np.maximum(np.abs(p[:, 0]) - 0.92, np.abs(p[:, 2]) - 1.12))
        toutc = lambda p: np.maximum(corps(p), (p[:, 1] - (1.62 - 1.05 * np.sqrt(p[:, 0] ** 2 + 0.03))) * 0.68)
        P.append(Piece("crepi", mur, *maille(lambda p: np.maximum(murs(0.62, 0.95, 2.0, 0.12, 0.0, None, -0.6)(p), (p[:, 1] - (1.62 - 1.05 * np.sqrt(p[:, 0] ** 2 + 0.03))) * 0.68),
                                             (-0.9, -0.7, -1.2), (0.9, 1.8, 1.2), 0.07, 360), mur=True).place((0, yl, zl)))
        v, n, t = maille(cap, (-1.1, 0.4, -1.3), (1.1, 1.8, 1.3), 0.06, 700)
        P.append(Piece("tuile", tuile, v, n, t, np.column_stack([v[:, 2] / 3.4, np.abs(v[:, 0]) * 1.45 / 3.4])).place((0, yl, zl)))
        for k in oculus(0.30):
            P.append(k.place((0, yl + 0.62, zl + 0.95)))
        luc = lambda p: unir(cap, toutc)(p - V(0, yl, zl))
    if chem:
        y = T.dessus(np.array([[chem[0], 0, chem[1]]]))[0]
        for k in cheminee(1.7):
            P.append(k.place((chem[0], y - 0.15, chem[1]), ry(g.uniform(-25, 25))))
    if g.random() < 0.6 and not rond:
        for k in lierre(min(h - 0.2, 3.2), int(g.integers(1, 4))):
            P.append(k.place((a * 0.93, 0, b * 0.78), ry(48)))
    ch = boite((chem[0], T.dessus(np.array([[chem[0], 0, chem[1]]]))[0] + 0.85, chem[1]), (0.37, 1.35, 0.37), 0.08) if chem else None
    zpas = zmur(px, PERRON + 0.6)
    plein = lambda p: np.min([q(p) for q in (m, ft, pied, lambda p: marches(p - V(px, PERRON, 0), zpas)) + ((ch,) if ch else ()) + ((luc,) if luc else ())], axis=0)
    solides = [maille(plein, (-A - 0.2, -0.9, -B - 0.2), (A + 0.2, h + ht + 2.4, B + 0.2), 0.16, 1800)]
    return P, solides


def devanture(a=2.8, b=2.5, h=3.0, toit="pignon", ht=3.0, etages=1, boutique=None, arrondi=0.95, graine=0, porte_x=0.0, **_):
    """Où sont la porte et le store d'une maison (mêmes nombres que « maison »)."""
    rond = toit == "cone"
    T = Toit(toit, a, b, h, ht, 0.62 if etages > 1 else 0.72, 1.35 if rond else 1.18)
    m = murs(a, b, h, min(a, b) if rond else arrondi, 0.05, T, -0.8)

    def z(x, y):
        lo, hi = 0.0, 8.0
        for _ in range(30):
            c = (lo + hi) / 2
            lo, hi = (c, hi) if m(V(x, y, c)[None])[0] < 0 else (lo, c)
        return lo
    px = a * 0.48 if boutique else porte_x
    return dict(px=px, zp=z(px, PERRON + 0.6), zs=z(0, STORE + 0.6), ls=round(a * 1.72, 2))


def seuil(x, y, z, a, /, **k):
    """La porte d'une maison posée en (x, y, z), tournée de a : sa place et son angle ; et l'endroit où l'on se tient quand on en sort."""
    m = devanture(**k)
    p, q = V(x, y, z) + ry(a) @ V(m["px"], PERRON, m["zp"]), V(x, y, z) + ry(a) @ V(m["px"], 0, m["zp"] + 2.1)
    return [round(float(c), 3) for c in p], round(a % 360, 1), [round(float(c), 3) for c in q]


def _fonce(c, k):
    return "%02x%02x%02x" % tuple(int(min(255, int(c[i:i + 2], 16) * k)) for i in (0, 2, 4))
