#!/usr/bin/env python3
"""Ce qui est à moitié dans le sol. D'abord le jeu sort sa géométrie :  godot --headless --path . -- --pose <lieu> <dossier>
puis :  pose.py <dossier> [lieux...]        (pip install embreex numpy)
CLIGNOTE : deux faces au même endroit, qui se battent à l'image
TRAVERSE : un dessus plat qui rentre dans le sol d'un côté et en sort de l'autre
HERBE    : de l'herbe qui pousse au travers d'une chose
FLOTTE   : une chose posée dont un bord (ou tout) est en l'air ;  ENFONCE : une chose dont le pied est loin sous le sol
Ce sont des soupçons, à regarder un par un."""
import json
import math
import os
import re
import sys
import zlib
from collections import defaultdict

import numpy as np
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh

SOLS = {"terrain", "sol", "ile", "rochers", "falaise", "colline", "fond", "plage", "ilots", "iles"}
SOUPLE = re.compile(r"arbre|buisson|massif|fleur|lierre|herbe|plante|haie|nenuphar|roseau|pot_|feuill|vigne|chene|lointain|foin|semis")      # (des feuilles qui se touchent : normal)
GENS = re.compile(r"^(pantin|enfant|fusain|fusain_ami|pate|tache|gomme|rival|petite|moineaux)$")
AIR = re.compile(r"goutte|trouvaille|ouvrage|deche|bourgeon|helice|ruban|perle|eclat|papier|ballon|croquis|moineau|guirlande|draps|drapeau|store|lanterne|lumiere|nuage|plume|curieux|ombre|store|girouette|monte|nacelle|anneau|enseigne|toile|cadre|affiche|sortie|vitrail|rouleau|bulle|courant|roue|chaine|corde|lustre|horloge|cloche|etoile|page|poisson|arbre|fil$|oiseau|papillon|feu|projecteur|echo|tache|gomme|pantin|enfant|fusain")
rng = np.random.default_rng(3)


def lance(sc, o, d, loin):
    r = sc.run(o.astype(np.float32), d.astype(np.float32), dists=np.full(len(o), loin, np.float32), output=1)
    return r["primID"].astype(np.int64), r["tfar"]


def suites(sc, o, d, loin, n=5):
    """Les n premières faces rencontrées : [(indices des rayons, face, distance depuis l'origine)]"""
    r, idx, o0, fait = [], np.arange(len(o)), o.astype(float).copy(), np.zeros(len(o))
    for _ in range(n):
        if not len(idx):
            break
        p, t = lance(sc, o0[idx] + d[idx] * fait[idx][:, None], d[idx], loin)
        ok = (p >= 0) & (fait[idx] + t <= loin)
        idx, p, t = idx[ok], p[ok], t[ok]
        r.append((idx.copy(), p, fait[idx] + t))
        fait[idx] += t + 0.0004
    return r


def lit(dossier, lieu):
    j = json.load(open(os.path.join(dossier, lieu + ".pose.json")))
    f = open(os.path.join(dossier, lieu + ".pose"), "rb").read()
    T, Q, K = [], [], []
    for k, c in enumerate(j["choses"]):
        v = np.frombuffer(f, "<f4", c["nv"] * 3, c["v"]).reshape(-1, 3)
        i = np.frombuffer(f, "<i4", c["ni"], c["v"] + c["nv"] * 12) if c["ni"] else np.arange(c["nv"])
        t = v[i[: len(i) // 3 * 3]].reshape(-1, 3, 3)
        T.append(t)
        k3 = i[: len(i) // 3 * 3].reshape(-1, 3)
        K.append(np.frombuffer(f, "<f4", c["nc"] * 4, c["v"] + c["nv"] * 12 + c["ni"] * 4).reshape(-1, 4)[k3, :3].mean(1) if c["nc"] else np.full((len(t), 3), 0.5))
        Q.append(np.full(len(t), k))
    T, Q, K = np.concatenate(T).astype(float), np.concatenate(Q), np.concatenate(K)
    n = np.cross(T[:, 2] - T[:, 0], T[:, 1] - T[:, 0])             # (dans Godot, les faces tournent dans l'autre sens)
    a = np.linalg.norm(n, axis=1) / 2
    ok = a > 1e-7
    T, Q, n, a, K = T[ok], Q[ok], n[ok], a[ok], K[ok]
    H = [np.frombuffer(f, "<f4", c * 16, d).reshape(-1, 16)[:, [3, 7, 11]] for (d, c) in j["herbe"]]
    return j["choses"], T, Q, n / (2 * a)[:, None], a, np.concatenate(H).astype(float) if H else np.zeros((0, 3)), K


def points(T, a, dens, maxi):
    """Des points au hasard dans des triangles, à l'écart des bords."""
    k = np.minimum(rng.poisson(np.maximum(a * dens, 0.0)), 4000)
    k = np.maximum(k, (a > 0.0004).astype(int))
    if k.sum() > maxi:
        k = rng.binomial(k, maxi / k.sum())
    i = np.repeat(np.arange(len(T)), k)
    u, v = rng.random(len(i)), rng.random(len(i))
    s = u + v > 1
    u[s], v[s] = 1 - u[s], 1 - v[s]
    u, v = 0.03 + 0.91 * u, 0.03 + 0.91 * v
    t = T[i]
    return i, t[:, 0] * (1 - u - v)[:, None] + t[:, 1] * u[:, None] + t[:, 2] * v[:, None], a[i] / np.maximum(k[i], 1)


DIRS = np.array([[math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)] for e in (0.25, 0.7, 1.2) for a in np.arange(5) * 1.2566 + e])


def visible(sc, N, p, n):
    """Peut-on voir ce point ? Depuis lui, un regard part-il un peu loin sans buter sur l'envers de quelque chose ?"""
    r = np.zeros(len(p), bool)
    for d in DIRS:
        for s in (1, -1):
            dd = np.tile(d * [1, s, 1], (len(p), 1))
            ok = ~r & ((dd * n).sum(1) > 0.15)
            if not ok.any():
                continue
            q, t = lance(sc, (p + n * 0.02)[ok], dd[ok], 60.0)
            r[np.nonzero(ok)[0][((q < 0) & (dd[ok][:, 1] > -0.02)) | ((q >= 0) & (t > 1.3) & ((N[q] * dd[ok]).sum(1) < 0))]] = True
    return r


def regarde(dossier, lieu):
    C, T, Q, N, A, H, K = lit(dossier, lieu)
    sc = rtcs.EmbreeScene()
    TriangleMesh(sc, T.astype(np.float32))
    C = [dict(c, quoi=c["quoi"] + ("." + c["cote"] if c.get("cote") else "")) for c in C]
    qui = ["%s %s" % (c["code"] or lieu, c["quoi"]) for c in C]
    # une « chose » : un code (ou un morceau du décor sans code)
    noms = sorted(set(qui)); ch = np.array([noms.index(q) for q in qui])[Q]
    quoi = [n.split(" ", 1)[1] for n in noms]
    sol = np.array([q in SOLS for q in quoi]); mou = np.array([bool(SOUPLE.search(q)) for q in quoi])
    mat = np.array([hash((c["tex"], c["shader"])) for c in C])[Q]
    tex = np.array([zlib.crc32(c["tex"].encode()) for c in C])[Q]
    dit = []
    # 1. deux faces au même endroit
    gens = np.array([bool(GENS.match(q)) for q in quoi])
    libre = ~sol[ch] & ~mou[ch] & ~gens[ch]
    L = np.nonzero(libre)[0]
    i, p, w = points(T[L], A[L], 45, 900000)
    i = L[i]
    n = N[i]
    r = defaultdict(lambda: [0.0, np.zeros(3)])
    for (idx, q, t) in suites(sc, p + n * 0.012, -n, 0.016, 3):
        bon = (q != i[idx]) & (np.abs(t - 0.012) < 0.0035) & ((N[q] * n[idx]).sum(1) > 0.985) & ~mou[ch[q]]
        bon &= (tex[q] != tex[i[idx]]) | (np.abs(K[q] - K[i[idx]]).max(1) > 0.05)
        bon[bon] = visible(sc, N, p[idx[bon]], n[idx[bon]])
        bon &= ~((ch[q] == ch[i[idx]]) & (mat[q] == mat[i[idx]]) & (Q[q] == Q[i[idx]]))
        for a, b, s, x in zip(ch[i[idx[bon]]], ch[q[bon]], w[idx[bon]], p[idx[bon]]):
            c = r[(min(a, b), max(a, b), tuple(np.round(x / 6).astype(int)))]
            c[0] += s; c[1] += x * s
    for (a, b, _), (s, x) in r.items():
        if s > 0.04:
            dit.append(("CLIGNOTE", s, noms[a], noms[b] if b != a else "(lui-même)", x / s))
    # 2. un dessus plat à moitié dans autre chose
    plat = np.nonzero(libre & (N[:, 1] > 0.985))[0]
    i, p, w = points(T[plat], A[plat], 60, 700000)
    i = plat[i]
    cle = np.unique(np.stack([ch[i], np.round(p[:, 1] / 0.03).astype(int), np.round(p[:, 0] / 5).astype(int), np.round(p[:, 2] / 5).astype(int)], 1), axis=0, return_inverse=True)[1].ravel()
    ecart, sur = np.full(len(p), np.nan), np.full(len(p), -1)
    for (idx, q, t) in suites(sc, p + [0, 0.30, 0], np.tile([0.0, -1.0, 0.0], (len(p), 1)), 0.60, 5):
        bon = (ch[q] != ch[i[idx]]) & (N[q][:, 1] > 0.75) & ~mou[ch[q]]
        g = t[bon] - 0.30                                          # > 0 : le sol est dessous
        k = idx[bon]
        mieux = np.isnan(ecart[k]) | (np.abs(g) < np.abs(ecart[k]))
        ecart[k[mieux]], sur[k[mieux]] = g[mieux], ch[q[bon]][mieux]
    for k in np.unique(cle[~np.isnan(ecart)]):
        m = (cle == k)
        s = w[m].sum(); e = ecart[m]
        if min(w[m][e < -0.004].sum(), w[m][(e > 0.004) & (e < 0.28)].sum()) < 0.10 or visible(sc, N, p[m] + [0, 0.3, 0], np.tile([0.0, 1.0, 0.0], (m.sum(), 1))).mean() < 0.3:
            continue
        dessous = w[m][e < -0.004].sum(); dessus = w[m][(e > 0.004) & (e < 0.28)].sum()
        if min(dessous, dessus) > 0.10 and min(dessous, dessus) > 0.12 * s:
            v = np.bincount(sur[m][sur[m] >= 0]).argmax()
            dit.append(("TRAVERSE", min(dessous, dessus), noms[ch[i[m][0]]], noms[v], p[m].mean(0)))
    # 3. l'herbe au travers
    if len(H):
        r = defaultdict(list)
        for (idx, q, t) in suites(sc, H + [0, 0.02, 0], np.tile([0.0, 1.0, 0.0], (len(H), 1)), 0.24, 2):
            for h, c in zip(idx[~mou[ch[q]] & ~sol[ch[q]]], ch[q][~mou[ch[q]] & ~sol[ch[q]]]):
                r[c].append(h)
        for c, l in r.items():
            l = sorted(set(l))
            if len(l) >= 3:
                dit.append(("HERBE", len(l), noms[c], "", H[l].mean(0)))
    # 4. ce qui flotte
    for c in range(len(noms)):
        if sol[c] or AIR.search(quoi[c]):
            continue
        V = T[ch == c].reshape(-1, 3)
        if not len(V) or np.ptp(V[:, 0]) > 9 or np.ptp(V[:, 2]) > 9:
            continue
        b = V[V[:, 1] < V[:, 1].min() + 0.12]
        m = b.mean(0)
        a = np.round((np.arctan2(b[:, 2] - m[2], b[:, 0] - m[0]) / (2 * np.pi) + 1) * 8).astype(int) % 8
        rr = np.hypot(b[:, 0] - m[0], b[:, 2] - m[2])
        g = []
        for s in np.unique(a):
            u = b[a == s]; x = u[np.argmax(rr[a == s] - 3 * (u[:, 1] - V[:, 1].min()))]
            t0 = 9.0
            for (idx, q, t) in suites(sc, (x + [0, 0.8, 0])[None] * 0.98 + m * [0.02, 0, 0.02] + [0, 0.02 * x[1] + 0.016, 0], np.array([[0.0, -1.0, 0.0]]), 3.0, 8):
                if len(q) and ch[q[0]] != c and N[q[0], 1] > 0.3 and t[0] - 0.8 > -0.35:
                    t0 = t[0] - 0.8; break
            g.append(t0)
        g = np.array(g)
        if g.min() > 0.045 and g.min() < 8:
            dit.append(("FLOTTE", g.min(), noms[c], "tout entier, de %.2f à %.2f m" % (g.min(), min(g.max(), 9)), m))
        elif g.max() > 0.11 and g.max() < 8:
            dit.append(("FLOTTE", g.max(), noms[c], "un bord, jusqu'à %.2f m" % g.max(), m))
    dit.sort(key=lambda d: (d[0], -d[1]))
    print("== %s : %d triangles, %s" % (lieu, len(T), ", ".join("%d %s" % (sum(d[0] == k for d in dit), k) for k in ("CLIGNOTE", "TRAVERSE", "HERBE", "FLOTTE"))))
    return dit


if __name__ == "__main__":
    dossier = sys.argv[1]
    for lieu in sys.argv[2:] or sorted(x[:-10] for x in os.listdir(dossier) if x.endswith(".pose.json")):
        for (k, s, a, b, x) in regarde(dossier, lieu):
            print("%-9s %7.2f  %-30s %-38s (%.1f, %.2f, %.1f)" % (k, s, a, b, *x))
