"""
La roche de la Mine : les salles, les galeries creusées le long des voies, et le sol. (Les voies : reseau_mine.py ; ce qu'on pose dedans : mine.py.)
Un seul champ : négatif dans la roche, positif dans l'air. Chaque salle a son sol à elle : on peut donc passer les unes au-dessus des autres.
"""
import math

import fast_simplification
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

import reseau_mine as R
from bourg import bruit2, lisse
from sculpture import V

# x, z, demi-largeurs, sol, hauteur, rondeur (2 : un oeuf ; 6 : presque un cylindre), teinte
SALLES = dict(
    gare=(0, 92, 25, 21, 0.0, 16, 3.0, (166, 184, 230)),
    salle=(0, 0, 47, 39, 0.0, 34, 2.8, (150, 198, 236)),
    croix=(-60, -4, 10, 10, 1.0, 9, 2.6, (172, 214, 164)),
    noire=(-92, -34, 28, 26, 2.5, 17, 2.8, (204, 176, 238)),
    lac=(-97, 47, 31, 25, 1.4, 20, 2.8, (140, 214, 214)),
    puits=(100, 6, 17.5, 17.5, 2.6, 52, 7.0, (240, 206, 140)),
    lune=(93.5, -17, 7.5, 7.5, 24.7, 8, 2.6, (240, 206, 140)),
    forge=(0, -91, 35, 31, 8.0, 27, 3.2, (238, 172, 140)),
    reserve=(60, 80, 11, 10, 0.0, 9, 2.6, (190, 160, 236)),
    muree=(88, -66, 11, 10, 8.0, 9, 2.6, (172, 214, 164)))
FOSSE = (6.0, -2.0, 27.0, 19.0)                                                   # le gouffre : x, z, demi-largeurs
LAC = (-97.0, 46.0, 13.5, 13.0)
ANSE = (-98.0, 62.0, 6.5, 6.5)                                                    # une petite anse, sous le deuxième tremplin
EAU = 0.2
# les passages à pied : des points (x, z, y), et une demi-largeur
SENTIERS = dict(entree=([(0, 108, 0), (0, 124, 0)], 3.0), sortie_haut=([(90.0, -18, 24.7), (87.7, -34, 24.7)], 2.4))
LARGE, HAUT = 3.1, 5.4                                                            # les galeries : demi-largeur, hauteur


def _axes():
    """Toutes les voies et tous les passages : un point tous les 50 cm, sa largeur, sa pente, s'il est au-dessus d'un trou."""
    P, L, T, vide = [], [], [], []
    for k in R.VOIES:
        p = R.voie(k)
        P.append(p)
        L.append(np.full(len(p), LARGE))
        vide.append(R.dans_un_trou(k, 0.6))
        t = np.gradient(p, axis=0)
        T.append(t / np.hypot(t[:, 0], t[:, 2])[:, None])
    for (pts, l) in SENTIERS.values():
        q = np.array([(x, y, z) for (x, z, y) in pts], float)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        u = np.linspace(0, s[-1], int(s[-1] * 2) + 1)
        p = np.stack([np.interp(u, s, q[:, i]) for i in range(3)], 1)
        P.append(p)
        L.append(np.full(len(p), l))
        vide.append(np.zeros(len(p), bool))
        t = np.gradient(p, axis=0)
        T.append(t / np.hypot(t[:, 0], t[:, 2])[:, None])
    return np.concatenate(P), np.concatenate(L), np.concatenate(T), np.concatenate(vide)


AXE, LARGEUR, TANGENTE, VIDE = _axes()
_arbre3 = cKDTree(AXE + V(0, 2.2, 0))
_sol = np.nonzero(~VIDE)[0]
_arbre2 = {k: None for k in SALLES}


def _dome(p, s, sol):
    x, z, rx, rz, y, h, e, _ = s
    d = np.hypot((p[:, 0] - x) / rx, (p[:, 2] - z) / rz)
    v = np.maximum(p[:, 1] - y, 0) / h
    k = np.power(np.power(d, e) + np.power(v, e), 1 / e)
    return (k - 1) * min(rx, rz, h) * 0.9


def base(nom, x, z):
    """Le sol d'une salle, sans les voies."""
    s = SALLES[nom]
    y = s[4] + 0.10 * np.sin(x * 0.7 + 1) * np.cos(z * 0.6)
    if nom == "salle":
        a = np.arctan2(z - FOSSE[1], x - FOSSE[0])
        d = np.hypot((x - FOSSE[0]) / FOSSE[2], (z - FOSSE[1]) / FOSSE[3]) - 1 - 0.045 * np.sin(a * 5 + 0.6)
        y = y - 26 * lisse(0.02, -0.11, d)
    elif nom == "lac":
        for (cx, cz, rx, rz), prof in ((LAC, 8.2), (ANSE, 5.0)):
            a = np.arctan2(z - cz, x - cx)
            r = (np.hypot((x - cx) / rx, (z - cz) / rz) - 1) * min(rx, rz) - 0.5 * np.sin(a * 4)
            y = np.minimum(y, s[4] - prof * lisse(1.4, -3.6, r))
    elif nom == "noire":                                                          # la voie y monte : le sol la suit, tout doucement
        m = _pres(nom)
        d, i = m[0].query(np.stack([x, z], -1), k=min(60, m[0].n))
        w = 1 / (d * d + 9.0)
        y = (AXE[m[1][i], 1] * w).sum(-1) / w.sum(-1) - 0.25 + 0.14 * np.sin(x * 0.5 + 1) * np.cos(z * 0.43)
    return y


def _pres(nom):
    """Les points de voie qui touchent le sol de cette salle."""
    if _arbre2[nom] is None:
        x, z, rx, rz, y, h, e, _ = SALLES[nom]
        q = AXE[_sol]
        m = (np.hypot((q[:, 0] - x) / (rx + 8), (q[:, 2] - z) / (rz + 8)) < 1) & (np.abs(q[:, 1] - y) < (5.0 if nom == "noire" else 3.6))
        i = _sol[m]
        _arbre2[nom] = (cKDTree(AXE[i][:, [0, 2]]), i)
    return _arbre2[nom]


def sol(nom, x, z):
    """Le sol d'une salle : plat sous les voies qui y roulent, et une pente douce de chaque côté."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    y = base(nom, x, z)
    a, i = _pres(nom)
    d, j = a.query(np.stack([x, z], -1), k=min(16, a.n))
    w = np.exp(-(d / 1.3) ** 2) + 1e-9 / (d + 0.01)
    yt = (AXE[i[j], 1] * w).sum(-1) / w.sum(-1)
    k = lisse(5.4, 1.9, d[..., 0]) * lisse(3.4, 1.9, np.abs(yt - y))              # (trop haut au-dessus du sol : c'est un pont, le sol ne monte pas)
    return y * (1 - k) + yt * k


def salle_de(x, z, y=None):
    """Dans quelle salle est ce point ?"""
    o, m = None, 9.0
    for k, s in SALLES.items():
        d = math.hypot((x - s[0]) / s[2], (z - s[1]) / s[3])
        if y is not None and not (s[4] - 30 < y < s[4] + s[5]):
            d += 5
        if d < m:
            o, m = k, d
    return o, m


def hauteur(x, z, y=None):
    """Le sol, là où l'on est (dans une galerie : celui de la voie)."""
    k, m = salle_de(x, z, y)
    if m < 1.0:
        return float(sol(k, x, z))
    d = np.hypot(AXE[:, 0] - x, AXE[:, 2] - z) + (0 if y is None else np.abs(AXE[:, 1] - y))
    return float(AXE[int(np.argmin(d)), 1])


def _union(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def _galerie(p):
    d, i = _arbre3.query(p, k=1, distance_upper_bound=9.0)
    f = np.full(len(p), 6.0)
    m = np.isfinite(d)
    q, i = p[m], i[m]
    u = q - AXE[i]
    t = TANGENTE[i]
    s = np.clip(u[:, 0] * t[:, 0] + u[:, 2] * t[:, 2], -0.35, 0.35)
    v = u - t * s[:, None]
    c = np.hypot(v[:, 0], v[:, 2])
    l = LARGEUR[i]
    arc = np.power(np.power(c / l, 3.0) + np.power(np.maximum(v[:, 1], 0) / (HAUT * l / LARGE), 3.0), 1 / 3.0)
    f[m] = np.maximum((arc - 1) * 2.6, -v[:, 1] * 0.95)
    return f


def _crevasse(p):
    """Sous le premier tremplin, dans le quai : une crevasse pas bien profonde, où l'on peut passer à pied."""
    a, b, _ = R.trous("quai")[0]
    P, l = R.voie("quai"), R.longueurs(R.voie("quai"))
    m = P[(l > a - 1.0) & (l < b + 1.0)]
    z0, z1, x = m[:, 2].min(), m[:, 2].max(), m[:, 0].mean()
    fond = -2.3 * lisse(z0, z0 + 3.4, p[:, 2]) * lisse(z1, z1 - 3.4, p[:, 2])
    return np.maximum(np.maximum(np.abs(p[:, 0] - x) - 3.6 - 0.4 * np.sin(p[:, 2] * 1.3), np.maximum(z0 - p[:, 2], p[:, 2] - z1)), np.maximum(fond - p[:, 1], p[:, 1] - 2.0)) * 0.6


def champ(p):
    n = 0.55 * np.sin(p[:, 0] * 0.45 + 1) * np.sin(p[:, 1] * 0.5) * np.sin(p[:, 2] * 0.42) + 0.22 * np.sin(p[:, 0] * 1.1) * np.sin(p[:, 1] * 1.3 + 2) * np.sin(p[:, 2] * 1.0 + 1)
    haut = np.full(len(p), 6.0)                                                   # l'air, au-dessus du sol
    for nom, s in SALLES.items():
        m = (np.abs(p[:, 0] - s[0]) < s[2] + 6) & (np.abs(p[:, 2] - s[1]) < s[3] + 6) & (p[:, 1] > s[4] - 32) & (p[:, 1] < s[4] + s[5] + 6)
        if not m.any():
            continue
        q = p[m]
        y = sol(nom, q[:, 0], q[:, 2])
        d = _dome(q, s, y) + n[m] * (0.35 + 0.65 * np.clip((q[:, 1] - s[4]) / 4.0, 0, 1))
        k = 0.5
        b = y - q[:, 1]
        h = np.clip(0.5 + 0.5 * (d - b) / k, 0, 1)
        d = d * h + b * (1 - h) + k * h * (1 - h)
        haut[m] = _union(haut[m], d, 1.4)
    g = _galerie(p)
    g = g + np.where(np.abs(g) < 5, n * 0.45 * np.clip((p[:, 1] - 0.0) * 0 + 1, 0, 1) * np.clip(_au_dessus(p), 0, 1), 0)
    f = _union(haut, g, 1.0)
    return -_union(f, _crevasse(p), 0.5)


def _au_dessus(p):
    d, i = _arbre3.query(p, k=1, distance_upper_bound=9.0)
    o = np.zeros(len(p))
    m = np.isfinite(d)
    o[m] = (p[m][:, 1] - AXE[i[m]][:, 1] - 0.6) / 2.0
    return o


def creuse(pas=0.75, faces=120000):
    """Les parois : on ne calcule finement que là où passe la roche."""
    lo, hi = V(-131, -30, -125), V(121, 58, 127)
    n = np.ceil((hi - lo) / pas).astype(int) + 1
    G = 4                                                                         # un bloc : 4 cases
    N = np.ceil((n - 1) / G).astype(int) + 1
    n = (N - 1) * G + 1
    ax = [lo[i] + pas * np.arange(n[i]) for i in range(3)]
    gros = np.stack(np.meshgrid(*[a[::G] for a in ax], indexing="ij"), -1).reshape(-1, 3)
    c = np.concatenate([champ(b) for b in np.array_split(gros, max(1, len(gros) // 60000))]).reshape(N)
    # les blocs à regarder de près : ceux où la roche commence, et leurs voisins
    from scipy.ndimage import binary_dilation, maximum_filter, minimum_filter, zoom
    pres = (minimum_filter(c, 2) < 0) & (maximum_filter(c, 2) > 0) | (np.abs(c) < 1.2)
    pres = binary_dilation(pres, np.ones((3, 3, 3)))
    F = np.repeat(np.repeat(np.repeat(c, G, 0), G, 1), G, 2)[:n[0], :n[1], :n[2]].astype(np.float32)
    M = np.repeat(np.repeat(np.repeat(pres, G, 0), G, 1), G, 2)[:n[0], :n[1], :n[2]]
    i = np.argwhere(M)
    pts = lo + pas * i
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(4) as ex:
        F[M] = np.concatenate(list(ex.map(champ, np.array_split(pts, max(1, len(pts) // 80000)))))
    v, t, _, _ = marching_cubes(F, 0.0, spacing=(pas,) * 3)
    v = v + lo
    print("%d points calculés, %dk triangles" % (len(pts), len(t) // 1000))
    v0 = v
    v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=faces, agg=5)
    d, i = cKDTree(v0).query(v)
    v = np.where((d > pas * 1.2)[:, None], v0[i], v).astype(float)
    e = pas * 0.12
    grad = lambda q: np.stack([champ(q + e * np.eye(3)[i]) - champ(q - e * np.eye(3)[i]) for i in range(3)], 1) / (2 * e)
    for _ in range(2):
        gr = grad(v)
        v = v - gr / np.maximum((gr * gr).sum(1, keepdims=True), 0.05) * np.clip(champ(v)[:, None], -pas, pas) * 0.8
    gr = grad(v)
    nrm = gr / np.maximum(np.linalg.norm(gr, axis=1, keepdims=True), 1e-6)
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    env = (np.cross(b - a, c - a) * nrm[t].sum(1)).sum(1) > 0
    return v, nrm, np.where(env[:, None], t[:, [0, 2, 1]], t)


def couleurs(v, n):
    haut = np.clip((n[:, 1] - 0.55) / 0.35, 0, 1)[:, None]
    g = 0.5 + 0.5 * bruit2(v[:, 0], v[:, 2] + v[:, 1], 14.0, 3)[:, None]
    poids = np.stack([np.exp(-(np.hypot((v[:, 0] - s[0]) / s[2], (v[:, 2] - s[1]) / s[3]) ** 2) * 1.8) * (1.0 if k != "lune" else 0.0) for k, s in SALLES.items()], 1) + 1e-7
    poids /= poids.sum(1, keepdims=True)
    mur = (poids @ np.array([s[7] for s in SALLES.values()], float)) * (0.88 + 0.24 * g)
    couche = 0.5 + 0.5 * np.sin(v[:, 1] * 1.1 + 0.8 * bruit2(v[:, 0], v[:, 2], 9.0, 4))[:, None]        # des strates claires
    mur = mur * (0.90 + 0.18 * couche)
    c = mur * (1 - haut) + V(232, 196, 148) * haut
    return np.concatenate([np.clip(c, 0, 255), np.zeros((len(v), 1))], 1)
