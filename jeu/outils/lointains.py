#!/usr/bin/env python3
"""
Les lieux vus de loin (docs/ile.md) : de l'île on voit le Grand Pays, du Grand Pays on voit l'île, les Collines, la Vallée...
Chaque lieu déjà sculpté est réduit à une petite maquette (quelques milliers de triangles, une couleur par sommet), sans collision.
« arriere » est à part : le pays qui continue au-delà du carré du Grand Pays, jusqu'à ce que la peinture s'arrête.

  python3 lointains.py [grandpays collines vallee fete iles bourg arriere]   puis   godot --headless --path .. --import n'est pas utile (des .bin)

Écrit assets/niveaux/loin/<nom>.bin et loin/index.json ; lu par scripts/lointains.gd.
"""
import json
import math
import os
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

import fast_simplification
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

import pont

ICI = os.path.dirname(os.path.abspath(__file__))
NIVEAUX = os.path.join(ICI, "..", "assets", "niveaux")
TEXTURES = os.path.join(ICI, "..", "assets", "textures")
SORTIE = os.path.join(NIVEAUX, "loin")
# où est chaque maquette, dans le repère du Grand Pays : x, y, z, angle (degrés, autour de y)
DEC = pont.DEC
VALLEE = (357.0, 116.0, 100.0)                               # x, z, rayon du pied
N_NORD, N_SUD = 35, 23                                       # la suite du pont, qu'on ne fait que voir : du bourg vers la côte peinte (panorama.py) ; du Grand Pays vers l'île, qui est loin
_S = (-float(pont.D_AXE[0][0]), -float(pont.D_AXE[0][1]))                    # la direction de l'île, vue du Grand Pays
_L = N_SUD * pont.TRAVEE
PLACES = dict(grandpays=(0, 0, 0, 0), arriere=(0, 0, 0, 0), bourg=(DEC[0] + _S[0] * _L, 0, DEC[2] + _S[1] * _L, 0),
              pont_nord=(DEC[0] + float(pont.FIN[0]), 0, DEC[2] + float(pont.FIN[1]), 0),
              pont_sud=(DEC[0] + pont.DEBUT[0], 0, DEC[2] + pont.DEBUT[1], math.degrees(math.atan2(-_S[0], -_S[1]))),
              vallee=(VALLEE[0], 0.2, VALLEE[1], 214.0),
              fete=(DEC[0] - 250.0, 42.0, DEC[2] + 120.0, 70.0), iles=(DEC[0] + 210.0, 74.0, DEC[2] + 40.0, 30.0))
# ce qu'on voit de chaque lieu
VUES = dict(bourg=["pont_nord"], grandpays=["arriere", "vallee", "bourg", "pont_sud"])
SANS = {"pont_travee", "pont_tour", "pont_vantail", "guirlande", "banc", "barque", "chateau_sable", "massif", "eau"}
PIED = dict(vallee=(100, 130))                # (la Fête, elle, est vraiment posée dans le ciel)
ROCHE = dict(grandpays="dcc09a", vallee="e2b98c", fete="e8b890")
VERTS = ("6ea83f", "82b84a", "5d9838", "93c052")


def hexa(c):
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def soude(v, t, p=0.02):
    k, i, r = np.unique(np.round(v / p).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    t = r.reshape(-1)[t]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    return v[i], t


def reduit(v, n, c, t, faces, deja=None):
    """Moins de triangles ; la normale et la couleur de chaque point viennent du modèle entier."""
    w, u = deja or soude(v, t)
    if len(u) > faces and len(u) > 12:
        w2, u = fast_simplification.simplify(w.astype(np.float32), u.astype(np.int32), target_count=max(8, int(faces)), agg=7)
        d, i = cKDTree(w).query(w2)
        w = np.where((d > 1.5)[:, None], w[i], w2)
    if len(u) == 0:
        return None
    # une normale par coin quand l'arête est vive : on découpe selon la face
    a, b, g = w[u[:, 0]], w[u[:, 1]], w[u[:, 2]]
    nf = np.cross(b - a, g - a)
    l = np.linalg.norm(nf, axis=1, keepdims=True)
    ok = l[:, 0] > 1e-9
    u, nf = u[ok], (nf / np.maximum(l, 1e-9))[ok]
    lisse_ = np.zeros_like(w)
    for k in range(3):
        np.add.at(lisse_, u[:, k], nf * l[ok])
    lisse_ /= np.maximum(np.linalg.norm(lisse_, axis=1, keepdims=True), 1e-9)
    coins = u.reshape(-1)
    nc = lisse_[coins]
    fc = np.repeat(nf, 3, axis=0)
    dur = (nc * fc).sum(1) < 0.80
    nc[dur] = fc[dur]
    vc = w[coins]
    _, i = cKDTree(v).query(vc - fc * 0.02)
    cc = c[i]
    cle = np.concatenate([np.round(vc * 50), np.round(nc * 20), np.round(cc * 60)], 1).astype(np.int64)
    _, i, r = np.unique(cle, axis=0, return_index=True, return_inverse=True)
    return vc[i], nc[i], cc[i], r.reshape(-1, 3)


def gros_morceaux(v, t, mini):
    """Les morceaux d'un seul tenant plus grands que mini : les boutons de porte et les fleurs ne se voient pas de si loin."""
    w, u = soude(v, t)
    if len(u) == 0:
        return v, t[:0]
    g = connected_components(coo_matrix((np.ones(2 * len(u)), (np.r_[u[:, 0], u[:, 1]], np.r_[u[:, 1], u[:, 2]])), (len(w), len(w))), directed=False)[1]
    lo, hi = np.full((g.max() + 1, 3), 1e9), np.full((g.max() + 1, 3), -1e9)
    np.minimum.at(lo, g, w)
    np.maximum.at(hi, g, w)
    return w, u[(hi - lo).max(1)[g[u[:, 0]]] > mini]


def normales(v, t):
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, t[:, k], f)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    return n * np.where(n[:, 1:2] < 0, -1, 1)


def moyenne(tex):
    im = np.asarray(Image.open(os.path.join(TEXTURES, "b_%s.png" % tex)).convert("RGBA"), float) / 255
    return im[..., :3].mean((0, 1)) * (1 - 0.30 * (1 - im[..., 3].mean()))


def boule(n=1):
    a = (1 + 5 ** 0.5) / 2
    v = np.array([(-1, a, 0), (1, a, 0), (-1, -a, 0), (1, -a, 0), (0, -1, a), (0, 1, a), (0, -1, -a), (0, 1, -a), (a, 0, -1), (a, 0, 1), (-a, 0, -1), (-a, 0, 1)], float)
    t = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    v /= np.linalg.norm(v, axis=1, keepdims=True)
    for _ in range(n):
        m, L, T = {}, list(v), []
        def mi(i, j):
            k = (min(i, j), max(i, j))
            if k not in m:
                p = L[i] + L[j]
                m[k] = len(L)
                L.append(p / np.linalg.norm(p))
            return m[k]
        for (i, j, k) in t:
            a_, b_, c_ = mi(i, j), mi(j, k), mi(k, i)
            T += [(i, a_, c_), (j, b_, a_), (k, c_, b_), (a_, b_, c_)]
        v, t = np.array(L), np.array(T)
    return v, t


def arbres(objets):
    """Les arbres et les gros buissons : des boules de feuillage, un tronc."""
    bv, bt = boule(1)
    M = []
    r = np.random.default_rng(4)
    def met(p, ray, c, haut=(1, 1, 1)):
        v = bv * np.array(haut) * ray
        n = bv / np.array(haut)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        M.append((v + p, n, np.tile(c, (len(v), 1)) * (0.86 + 0.20 * (bv[:, 1:2] * 0.5 + 0.5)), bt))
    bosquets = [dict(genre="arbre", nom=o["nom"], pos=q[:3], taille=q[3]) for o in objets if o["genre"] == "foret" for q in o["pts"]]
    for o in list(objets) + bosquets:
        if o["genre"] not in ("arbre", "decor"):
            continue
        p, s = np.array(o["pos"], float), float(o.get("taille", 1.0))
        if o["genre"] == "arbre":
            c = hexa(VERTS[int(r.integers(4))])
            if o.get("nom") in ("arbre_c", "arbre_d"):         # un sapin : un cône
                q = np.arange(8) * math.pi / 4
                b = np.stack([np.cos(q) * 1.7 * s, 0 * q + 1.1 * s, np.sin(q) * 1.7 * s], 1)
                v = np.concatenate([b, np.tile([[0, 6.6 * s, 0]], (8, 1))]) + p
                n = np.stack([np.cos(q), 0 * q + 0.35, np.sin(q)], 1) / 1.06
                M.append((v, np.concatenate([n, n]), np.concatenate([np.tile(hexa("2f6f55"), (8, 1)), np.tile(hexa("59ad79"), (8, 1))]), np.array([(i, i + 8, (i + 1) % 8) for i in range(8)])))
            else:
              for k in range(3):
                a = k * 2.1 + p[0]
                met(p + np.array([math.cos(a) * 0.95, 3.6 + 0.55 * k, math.sin(a) * 0.95]) * s, 1.55 * s, c, (1, 0.86, 1))
            q = np.arange(6) * math.pi / 3
            tr = np.stack([np.cos(q) * 0.24 * s, 0 * q, np.sin(q) * 0.24 * s], 1)
            v = np.concatenate([tr, tr + [0, 3.1 * s, 0]]) + p
            t = np.array([x for i in range(6) for x in ((i, i + 6, (i + 1) % 6), ((i + 1) % 6, i + 6, (i + 1) % 6 + 6))])
            M.append((v, np.concatenate([tr, tr]) / (0.24 * s), np.tile(hexa("8a6a4c"), (12, 1)), t))
        elif o["genre"] == "decor" and o["nom"] == "buisson" and s > 0.8:
            met(p + [0, 0.45 * s, 0], 0.95 * s, hexa(VERTS[int(r.integers(4))]), (1, 0.75, 1))
    return M


def ensemble(M):
    M = [m for m in M if m is not None and len(m[3])]
    d = np.cumsum([0] + [len(m[0]) for m in M])
    return tuple(np.concatenate([m[k] for m in M]) for k in range(3)) + (np.concatenate([m[3] + d[i] for i, m in enumerate(M)]),)


def lieu(nom, faces_sol, grain, mini):
    """grain : combien de mètres carrés par triangle, pour ce qui est bâti."""
    d = json.load(open(os.path.join(NIVEAUX, nom + ".json")))
    o = zlib.decompress(open(os.path.join(NIVEAUX, nom + ".bin"), "rb").read())
    lit = lambda k, n, c, t="<f4": np.frombuffer(o, t, n * c, int(k)).reshape(n, c).astype(float if t == "<f4" else np.int64)
    moy = {}
    M = []
    sols = []
    for b in d["batis"]:
        if b["nom"] in SANS or b.get("si") or b.get("sauf"):
            continue
        for s in b["surfaces"]:
            tex = s["tex"]
            if tex == "eau":
                continue
            v, n, c, t = lit(s["v"], s["ns"], 3), lit(s["n"], s["ns"], 3), lit(s["col"], s["ns"], 4)[:, :3], lit(s["i"], s["nt"], 3, "<i4")
            if np.ptp(v, axis=0).max() < 0.8:
                continue
            if tex.startswith("sol"):
                im = Image.open(os.path.join(TEXTURES, "b_%s.webp" % tex)).convert("RGB").resize((640, 640), Image.BOX)
                im = np.asarray(im, float) / 255
                uv = np.clip((lit(s["uv"], s["ns"], 2) * 640).astype(int), 0, 639)
                c = c * im[uv[:, 1], uv[:, 0]]
                if nom in PIED:                               # le bord du lieu descend jusque sous l'eau : une vraie côte, pas une assiette
                    (r0, r1) = PIED[nom]
                    r = np.hypot(v[:, 0], v[:, 2])
                    w = lisse(r0, r1, r)
                    v = v.copy()
                    v[:, 1] = v[:, 1] * (1 - w) - 7.0 * w
                    n = normales(v, t)
                if nom in ROCHE:                              # les pentes raides : de la roche, comme dans shaders/bati.gdshader
                    if "roche" not in moy:
                        moy["roche"] = moyenne("roche")
                    r = (1 - lisse(0.60, 0.72, n[:, 1]))[:, None]
                    c = c * (1 - r) + moy["roche"] * hexa(ROCHE[nom]) * (0.86 + 0.22 * lisse(-6, 16, v[:, 1]))[:, None] * r
                v = v + [0, -0.05, 0]
                fond = v[t][:, :, 1].max(1) > pont.MER - 2.5
                sols.append((v, n, c, t[fond]))                 # (les dalles du terrain se réduisent ensemble : pas de fente entre elles)
                continue
            if tex not in moy:
                moy[tex] = moyenne("uni" if tex in ("verre", "vitre") else tex)
            c = c * moy[tex]
            # une couleur à la fois : les arêtes entre deux couleurs restent nettes
            g = np.unique(np.round(c * 40).astype(int), axis=0, return_inverse=True)[1].reshape(-1)
            for k in np.unique(g):
                tk = t[g[t[:, 0]] == k]
                if len(tk) == 0:
                    continue
                w, u = gros_morceaux(v, tk, mini)
                if len(u) == 0:
                    continue
                q = w[u]
                aire = np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1).sum() / 2
                M.append(reduit(v, n, c, tk, min(max(12, aire / grain), 2200 if mini < 1.5 else 900), (w, u)))
    if sols:
        M.append(reduit(*ensemble(sols), faces_sol))
    # l'eau des lacs : une nappe
    for w in d["eaux"] + (d.get("mer", {}).get("sources", []) if nom != "bourg" else []):
        if nom == "grandpays":
            break
        x0, z0, x1, z1, y = w[:5]
        r = min(x1 - x0, z1 - z0) / 2
        a = np.arange(28) * 2 * math.pi / 28
        v = np.concatenate([[[(x0 + x1) / 2, y, (z0 + z1) / 2]], np.stack([(x0 + x1) / 2 + np.cos(a) * r, 0 * a + y, (z0 + z1) / 2 + np.sin(a) * r], 1)])
        t = np.array([(0, 1 + (i + 1) % 28, 1 + i) for i in range(28)])
        M.append((v, np.tile([0, 1.0, 0], (29, 1)), np.tile(hexa("3f97b8"), (29, 1)), t))
    O = d["objets"]
    if nom in PIED:                                          # les arbres descendent avec le bord ; ceux qui finiraient dans l'eau restent chez eux
        def pose(p):
            w = float(lisse(*PIED[nom], math.hypot(p[0], p[2])))
            return [p[0], p[1] * (1 - w) - 7.0 * w] + list(p[2:]) if w < 0.55 else None
        O = [dict(o, pos=pose(o["pos"])) if o["genre"] != "foret" else dict(o, pts=[q for q in map(pose, o["pts"]) if q]) for o in O]
        O = [o for o in O if o["pos"]]
    return ensemble(M + arbres(O))


def maquette(i):
    """La carte qu'on peint (scripts/parcelles.gd) : ce qui dépasse du sol autour d'un point de vue, réduit à ce qu'on en voit sur une table."""
    d = json.load(open(os.path.join(NIVEAUX, "grandpays.json")))
    o = zlib.decompress(open(os.path.join(NIVEAUX, "grandpays.bin"), "rb").read())
    lit = lambda k, n, c, t="<f4": np.frombuffer(o, t, n * c, int(k)).reshape(n, c).astype(float if t == "<f4" else np.int64)
    q = d["maquettes"][i]
    (cx, cz), r = q["centre"], q["r"]
    mini, grain = 0.045 * r, (r / 62) ** 2 * 2.6
    moy, M = {}, []
    for b in d["batis"]:
        if b["nom"] in SANS or b["nom"] in ("haie", "banc", "copeau") or b.get("mobile") or b["nom"].startswith("lampadaire"):
            continue
        for s in b["surfaces"]:
            tex = s["tex"]
            if tex == "eau" or tex.startswith("sol"):
                continue
            v, n, c, t = lit(s["v"], s["ns"], 3), lit(s["n"], s["ns"], 3), lit(s["col"], s["ns"], 4)[:, :3], lit(s["i"], s["nt"], 3, "<i4")
            g = v[t].mean(1)
            t = t[np.hypot(g[:, 0] - cx, g[:, 2] - cz) < r * 0.985]
            if len(t) == 0 or np.ptp(v[t].reshape(-1, 3), axis=0).max() < mini:
                continue
            if tex not in moy:
                moy[tex] = moyenne("uni" if tex in ("verre", "vitre") else tex)
            c = c * moy[tex]
            g = np.unique(np.round(c * 14).astype(int), axis=0, return_inverse=True)[1].reshape(-1)
            for k in np.unique(g):
                w, u = gros_morceaux(v, t[g[t[:, 0]] == k], mini * 0.55)
                if len(u):
                    a = np.linalg.norm(np.cross(w[u[:, 1]] - w[u[:, 0]], w[u[:, 2]] - w[u[:, 0]]), axis=1).sum() / 2
                    M.append(reduit(v, n, c, t, min(max(14, a / grain), 700), (w, u)))
    pres = lambda p: math.hypot(p[0] - cx, p[2] - cz) < r * 0.96
    M += arbres([x for x in d["objets"] if x["genre"] == "arbre" and pres(x["pos"])] + [dict(x, pts=[p for p in x["pts"] if pres(p)]) for x in d["objets"] if x["genre"] == "foret"])
    v, n, c, t = ensemble(M)
    return "maquette_%d" % i, ecrit("maquette_%d" % i, (v - [cx, 0, cz], n, c, t))


def ecrit(nom, m, voile=None):
    """voile : 0 à 1 par sommet, combien la peinture s'arrête là (l'horizon)."""
    v, n, c, t = m
    voile = np.zeros(len(v)) if voile is None else voile
    os.makedirs(SORTIE, exist_ok=True)
    o = np.asarray(v, "<f4").tobytes() + np.asarray(n, "<f4").tobytes() + np.clip(np.concatenate([c, (1 - voile)[:, None]], 1), 0, 1).astype("<f4").tobytes() + np.asarray(t, "<i4").tobytes()
    open(os.path.join(SORTIE, nom + ".bin"), "wb").write(zlib.compress(o, 9))
    print("%s : %d sommets, %d triangles, %.1f Mo" % (nom, len(v), len(t), len(o) / 1e6), flush=True)
    return dict(ns=len(v), nt=len(t), taille=len(o))


# ---------------------------------------------------------------- le pays qui continue
def disque(x, z, d):
    return np.hypot(x - d[0], z - d[1]) - d[2]


def haut_arriere(x, z):
    """La hauteur du pays, au-delà du carré du Grand Pays. Au bord du carré : exactement celle du Grand Pays."""
    import relief_pays as G
    from bourg import bruit2
    dehors = np.maximum(np.abs(x), np.abs(z)) - G.D
    y0 = G.relief(x, z)
    coll = 9 + 5.5 * bruit2(x, z, 95, 21) + 2.5 * bruit2(x, z, 38, 22)
    nord = lisse(10, 90, G.dechire(x, z))
    coll = coll * (1 - nord) + (21 + 9 * bruit2(x, z, 80, 23) + 26 * lisse(-230, -420, z) * (0.6 + 0.4 * bruit2(x, z, 120, 26)) ** 2) * nord       # au nord : du papier froissé, que personne n'a peint
    coll = coll + 13 * lisse(205, 260, x) * lisse(70, -10, z) * (1 - nord) * (0.6 + 0.4 * bruit2(x, z, 70, 27))                                    # derrière la montagne pliée, d'autres montagnes
    dv = disque(x, z, VALLEE)
    w = lisse(26, 0, dv)
    coll = coll * (1 - w) - 1.2 * w                                                    # (la maquette se pose là)
    # la terre : la côte sud continue vers la Vallée ; à l'ouest, rien que la mer
    cs = G.cote_sud(x, z) + 0.10 * np.maximum(x - 220, 0) + 5 * bruit2(x, z, 60, 24) * lisse(200, 240, x)
    co = G.cote_ouest(x, z) + 9 * bruit2(x, z, 60, 25) * lisse(-200, -240, z) - 0.45 * np.maximum(-230 - z, 0)
    terre = np.minimum(cs, co)
    fondu = lambda a, b, k: np.maximum(a, b) + k * np.maximum(0, 1 - np.abs(a - b) / k) ** 2 / 4
    terre = fondu(terre, -dv - 4, 18)
    y = coll * lisse(-1, 26, terre) + np.interp(terre, (-22, -8, 0, 6), (-7.0, -3.4, -0.9, 0.6)) * (1 - lisse(4, 16, terre))
    w = lisse(0, 34, dehors)
    y = y0 * (1 - w) + y * w
    # le col : le chemin continue au creux des collines, jusqu'à la porte de la Vallée
    d = au_col(x, z)
    k = lisse(17, 4, d) * lisse(-1, 5, dehors)
    return y * (1 - k) + (y0 * (1 - w) + 3.5 * w) * k


def au_col(x, z):
    import relief_pays as G
    from bourg import dist_rue
    return np.min([dist_rue(x, z, p) for p in G.COLS], axis=0)


def chemins(ax, y):
    """Le ruban du chemin, posé sur le maillage (ax, y : la grille d'arriere())."""
    import relief_pays as G
    n = len(ax)
    Y = y.reshape(n, n)
    G_ = np.sign(ax) * np.where(np.abs(np.abs(ax) - G.D) < 2.51, G.D - 0.6, np.abs(ax))

    def haut(x, z):                                       # exactement sur les triangles
        i, j = np.clip(np.searchsorted(G_, x) - 1, 0, n - 2), np.clip(np.searchsorted(G_, z) - 1, 0, n - 2)
        u, v = (x - G_[i]) / (G_[i + 1] - G_[i]), (z - G_[j]) / (G_[j + 1] - G_[j])
        a, b, c, d = Y[j, i], Y[j, i + 1], Y[j + 1, i], Y[j + 1, i + 1]
        return np.where(u + v <= 1, a + (b - a) * u + (c - a) * v, d + (c - d) * (1 - u) + (b - d) * (1 - v))
    M = []
    for (p, large) in ((G.COLS[0], 1.8),):
        P = np.array(p, float)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        q = np.arange(0, s[-1], 1.0)
        P = np.stack([np.interp(q, s, P[:, 0]), np.interp(q, s, P[:, 1])], 1)
        T = np.gradient(P, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True)
        k = np.max(np.abs(P), axis=1) > G.D - 0.7
        P, T = P[k], T[k]
        N = np.stack([-T[:, 1], T[:, 0]], 1)
        bord = 0.22 * np.sin(np.arange(len(P)) * 0.9) + 0.14 * np.sin(np.arange(len(P)) * 2.3)
        ran = [(-large - 0.22, "6f6a3a"), (-large + 0.05, "e9d3a4"), (-large * 0.5, "e3c994"), (0, "ecd7ab"), (large * 0.5, "e3c994"), (large - 0.05, "e9d3a4"), (large + 0.22, "6f6a3a")]
        v, c = [], []
        for (d, t) in ran:
            X = P + N * (d + bord)[:, None]
            v.append(np.stack([X[:, 0], haut(X[:, 0], X[:, 1]) + 0.05, X[:, 1]], 1))
            c.append(np.tile(hexa(t), (len(P), 1)))
        m, l = len(ran), len(P)
        a = (np.arange(m - 1)[:, None] * l + np.arange(l - 1)[None]).ravel()
        t = np.concatenate([np.stack([a, a + 1, a + l], 1), np.stack([a + 1, a + l + 1, a + l], 1)])
        v = np.concatenate(v)
        q = v[t]
        if np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, 1].mean() > 0:          # (le même sens que le reste)
            t = t[:, ::-1]
        M.append((v, np.tile([0.0, 1.0, 0.0], (len(v), 1)), np.concatenate(c), t))
    return M


def arriere():
    import relief_pays as G
    from bourg import bruit2
    E, p = 560.0, 5.0
    ax = np.arange(-E, E + 0.1, p)
    n = len(ax)
    X, Z = np.meshgrid(ax, ax)
    # au bord du carré, les points se posent pile dessus
    for A in (X, Z):
        A[np.abs(np.abs(A) - G.D) < p / 2 + 0.01] = np.sign(A[np.abs(np.abs(A) - G.D) < p / 2 + 0.01]) * (G.D - 0.6)
    x, z = X.ravel(), Z.ravel()
    y = haut_arriere(x, z)
    e = 1.5
    nx = haut_arriere(x + e, z) - haut_arriere(x - e, z)
    nz = haut_arriere(x, z + e) - haut_arriere(x, z - e)
    N = np.stack([-nx, 0 * x + 2 * e, -nz], 1)
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1))
    a = (j * n + i).ravel()
    T = np.concatenate([np.stack([a, a + 1, a + n], 1), np.stack([a + 1, a + n + 1, a + n], 1)])
    cx, cz = x[T].mean(1), z[T].mean(1)
    garde = (np.maximum(np.abs(cx), np.abs(cz)) > G.D - 0.7) & (y[T].max(1) > pont.MER - 1.5)
    T = T[garde]
    b = bruit2(x, z, 46, 31) * 0.5 + bruit2(x, z, 17, 32) * 0.35
    k = np.clip(0.5 + 0.5 * b, 0, 1)[:, None]
    C = hexa("6fa43e") * (1 - k) + hexa("9cc65a") * k
    champ = lisse(0.42, 0.55, bruit2(x, z, 70, 33) * 0.5 + 0.5)[:, None] * 0.55                         # quelques champs, plus blonds
    C = C * (1 - champ) + hexa("c9c46a") * champ
    s = lisse(2.4, 1.0, y)[:, None]
    C = C * (1 - s) + hexa("efd9a8") * s
    r = (1 - lisse(0.72, 0.86, N[:, 1]))[:, None]
    C = C * (1 - r) + hexa("d9c2a0") * r
    pap = lisse(-0.6, 0.6, G.dechire(x, z))[:, None]                                    # au nord du bord déchiré, la feuille est blanche
    C = C * (1 - pap) + hexa("f3ecdc") * (0.90 + 0.10 * lisse(0.6, 0.95, N[:, 1]))[:, None] * pap
    v = np.stack([x, y, z], 1)
    # de petits bois
    g = np.random.default_rng(8)
    bv, bt = boule(0)
    M = [(v, N, C, T)] + chemins(ax, y)
    bois = 0
    while bois < 420:
        a, c = g.uniform(-470, 470, 2)
        if max(abs(a), abs(c)) < G.D + 12 or G.dechire(np.array(a), np.array(c)) > -6 or bruit2(np.array(a), np.array(c), 60, 34) < 0.12:
            continue
        if disque(a, c, VALLEE) < 10 or au_col(np.array(a), np.array(c)) < 10:
            continue
        h = float(haut_arriere(np.array(a), np.array(c)))
        if h < 2.5:
            continue
        ray = g.uniform(2.0, 3.4)
        col = hexa(VERTS[int(g.integers(4))]) * g.uniform(0.86, 1.02)
        M.append((bv * [ray, ray * 0.95, ray] + [a, h + ray * 0.8, c], bv, np.tile(col, (len(bv), 1)) * (0.84 + 0.2 * (bv[:, 1:2] * 0.5 + 0.5)), bt))
        bois += 1
    m = ensemble(M)
    v = m[0]
    # la peinture s'arrête : au nord, et tout au bout à l'est et à l'ouest
    q = np.maximum(np.maximum(lisse(-290, -450, v[:, 2]), lisse(440, 550, np.abs(v[:, 0]))), lisse(370, 500, np.hypot(v[:, 0], np.minimum(v[:, 2], 0))))
    return ecrit("arriere", m, q)


def murs():
    """On ne marche pas dans le pays qui continue : des murs invisibles, là où l'on pourrait y aborder à la nage."""
    import relief_pays as G
    c = 5.0
    ax = np.arange(-G.D - 95 + c / 2, G.D + 95, c)
    X, Z = np.meshgrid(ax, ax)
    dedans = np.maximum(np.abs(X), np.abs(Z)) < G.D
    t = (haut_arriere(X.ravel(), Z.ravel()).reshape(X.shape) > pont.MER - 1.0) & ~dedans
    L = []
    for a in range(len(ax)):
        b = 0
        while b < len(ax):
            if t[a, b]:
                e = b
                while e < len(ax) and t[a, e]:
                    e += 1
                L.append([round(float(ax[b] - c / 2), 1), round(float(ax[a] - c / 2), 1), round(float(ax[e - 1] + c / 2), 1), round(float(ax[a] + c / 2), 1)])
                b = e
            else:
                b += 1
    return L


# (le nombre de triangles du sol, les mètres carrés par triangle, la taille des plus petites choses qu'on garde)
REGLAGES = dict(grandpays=(24000, 1.6, 1.3), bourg=(9000, 0.9, 1.0), vallee=(8000, 4.0, 2.6), fete=(3000, 3.0, 2.0), iles=(3000, 3.0, 1.6), pont_nord=None, pont_sud=None)


def un(nom):
    os.makedirs(SORTIE, exist_ok=True)
    if nom.startswith("pont_"):
        return nom, ecrit(nom, pont.loin(N_NORD, 3.55, 6.0) if nom == "pont_nord" else pont.loin(N_SUD, 0.70, 0.70))
    return nom, arriere() if nom == "arriere" else ecrit(nom, lieu(nom, *REGLAGES[nom]))


if __name__ == "__main__":
    L = sys.argv[1:] or list(REGLAGES) + ["arriere", "maquettes"]
    maq = "maquettes" in L
    L = [n for n in L if n != "maquettes"]
    ch = os.path.join(SORTIE, "index.json")
    index = json.load(open(ch))["maquettes"] if os.path.exists(ch) else {}
    with ProcessPoolExecutor(3) as ex:
        index.update(dict(ex.map(un, L)))
        if maq:
            index.update(dict(ex.map(maquette, range(6))))
    vues = {}
    for (n, ns) in VUES.items():
        o = PLACES[n] if n != "bourg" else (DEC[0], 0, DEC[2], 0)
        assert o[3] == 0
        vues[n] = [[m, round(PLACES[m][0] - o[0], 2), round(PLACES[m][1] - o[1], 2), round(PLACES[m][2] - o[2], 2), PLACES[m][3]] for m in ns]
    json.dump(dict(maquettes=index, vues=vues), open(ch, "w"), indent=1)
