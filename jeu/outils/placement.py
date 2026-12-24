#!/usr/bin/env python3
"""La place de chaque chose : cherche dans un lieu déjà fabriqué ce qui n'a rien à faire là.
    placement.py [lieux...]      (sans rien : tous les lieux à ciel ouvert)
RUE    : un objet, un poteau ou un bâtiment planté au milieu d'un chemin
DANS   : deux choses l'une dans l'autre
BANC   : un banc qui regarde un mur, ou loin de tout chemin
CREUX  : un trou ou une bosse au milieu d'une route ; PENTE : une route trop raide
Ce sont des soupçons, à regarder un par un : une statue au milieu d'une place, c'est voulu."""
import importlib
import json
import math
import os
import sys
import zlib

import numpy as np
from scipy.spatial import cKDTree

ICI = os.path.dirname(os.path.abspath(__file__))
NIV = os.path.join(ICI, "..", "assets", "niveaux")
# le rayon de ce qui gêne, au ras du sol (multiplié par la taille)
RAYONS = {"arbre": 0.55, "decor:buisson": 0.85, "decor:rocher": 1.0, "decor:lanterne": 0.22, "chantier": 0.6, "caisse": 0.6, "brasero": 0.6, "longuevue": 0.5, "vue": 0.5, "craies": 0.5, "semis": 0.7, "conque": 0.5,
          "pot": 0.4, "projecteur": 0.8, "case": 0.6, "soufflet": 0.8, "bourgeon": 0.6, "geyser": 0.6, "miroir": 0.9, "lampion": 0.4, "pivot": 0.8, "mecheteinte": 0.3}
SOLS = ("terrain", "sol", "ile", "rochers", "falaise", "colline", "fond", "plage")
PASSE = ("porte_nord", "arcade", "vantail", "pont", "ponton", "passerelle", "marches", "escalier", "arche", "portail", "guirlande", "rails", "voie", "dalle", "fontaine", "kiosque", "perron", "quai", "grille", "tunnel", "etal", "galerie", "clocher")
PLACES = {"bourg": [(0, 0, 13.2), (29, 3, 7.0), (0.2, 61.2, 3.9)], "jardin": [(0, 0, 6.2)], "vallee": [(0, -64, 11.0)]}     # (les places pavées, où un banc a le droit d'être)
JOLIS = {"banc": 0.75, "massif": 0.9, "tonneau": 0.45}


def routes(lieu):
    """[(points, demi-largeur)] : les chemins, tels que le générateur les a dessinés."""
    try:
        m = importlib.import_module(lieu)
    except Exception as e:                                   # (certains générateurs travaillent dès qu'on les importe)
        print("   (pas de plan des chemins :", e, ")")
        return []
    L = getattr(m, "RUES", None) or getattr(m, "CHEMINS", None) or getattr(m, "SENTIERS", None) or []
    L = [(list(r[0]), r[1]) for r in L]
    if lieu == "sepia":
        L = [([(a, b) for (a, b, *_) in p], w) for (p, w) in ((m.ENTREE, 2.6), (m.RUE, 3.1), (m.HAUT, 3.0))]
    return L


def dist(p, pts):
    p, A = np.asarray(p, float), np.asarray(pts, float)
    a, b = A[:-1], A[1:]
    u = np.clip(((p - a) * (b - a)).sum(1) / np.maximum(((b - a) ** 2).sum(1), 1e-9), 0, 1)
    return float(np.hypot(*(a + (b - a) * u[:, None] - p).T).min())


def regarde(lieu):
    d = json.load(open(os.path.join(NIV, lieu + ".json")))
    f = np.frombuffer(zlib.decompress(open(os.path.join(NIV, lieu + ".bin"), "rb").read()), dtype=np.uint8)
    R = routes(lieu)
    rue = lambda x, z: min([dist((x, z), p) - w for (p, w) in R] or [99.0])
    dit = []
    # --- les murs : les triangles de collision des bâtiments, en points serrés
    murs, noms, sols = [], [], []
    for i, b in enumerate(d["batis"]):
        c = b.get("collision")
        if not c:
            continue
        t = f[c["debut"]:c["debut"] + c["sommets"] * 12].view("<f4").reshape(-1, 3, 3)
        if b["nom"] in SOLS or np.ptp(t.reshape(-1, 3), axis=0)[[0, 2]].max() > 70:
            sols.append(t)
            continue
        if b.get("mobile"):
            continue
        q = [t.reshape(-1, 3)]
        n = np.clip(np.ceil(np.linalg.norm(t - np.roll(t, 1, 1), axis=2).max(1) / 0.35), 1, 14).astype(int)
        for k in np.unique(n):
            s = t[n == k]
            u, v = np.meshgrid(np.arange(k + 1) / k, np.arange(k + 1) / k)
            ok = u + v <= 1.0001
            u, v = u[ok], v[ok]
            q.append((s[:, None, 0] * (1 - u - v)[None, :, None] + s[:, None, 1] * u[None, :, None] + s[:, None, 2] * v[None, :, None]).reshape(-1, 3))
        q = np.concatenate(q)
        murs.append(q)
        noms.append(np.full(len(q), i))
    M = np.concatenate(murs) if murs else np.zeros((1, 3))
    Q = np.concatenate(noms) if noms else np.zeros(1, int)
    arbre = cKDTree(M[:, [0, 2]])
    # --- le sol, pour les hauteurs
    G = np.concatenate(sols).mean(1) if sols else np.zeros((1, 3))
    nor = np.concatenate([np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) for t in sols]) if sols else np.ones((1, 3))
    G = G[np.abs(nor[:, 1]) > 0.55 * np.linalg.norm(nor, axis=1)]
    asol = cKDTree(G[:, [0, 2]])
    # --- ce qui est posé
    choses = []                                              # (nom, x, y, z, rayon, quoi)
    for o in d["objets"]:
        g = o["genre"] + (":" + o["nom"] if o["genre"] == "decor" else "")
        x, y, z = o["pos"]
        if g in RAYONS:
            choses.append((g, x, y, z, RAYONS[g] * float(o.get("taille", 1.0)), o))
        if g == "guirlande":
            v = o["vers"]
            choses += [("poteau de guirlande", x, y, z, 0.12, o)] + ([("poteau de guirlande", x + v[0], y + v[1], z + v[2], 0.12, o)] if o.get("mats", 2) == 2 else [])
        if g == "draps":
            for q in o["pts"]:
                a, e = math.radians(q[3]), (q[5] if len(q) > 5 else 2.0)
                choses += [("poteau de drap", q[0] + s * e * math.cos(a), q[4], q[2] - s * e * math.sin(a), 0.12, o) for s in (-1, 1)]
    for b in d["batis"]:
        if b["nom"] in JOLIS:
            choses.append((b["nom"], *b["pos"], JOLIS[b["nom"]] * float(b.get("l", 1.0)), b))
    P = lambda n, x, y, z: "%-20s (%6.1f, %5.1f, %6.1f)" % (n, x, y, z)
    # 1. au milieu d'un chemin
    for (n, x, y, z, r, _) in choses:
        e = rue(x, z)
        if n == "banc":
            continue
        if e - r < -0.45:
            dit.append(("RUE", P(n, x, y, z) + "  avance de %.1f m sur le chemin" % (r - e)))
    if R:
        for i, b in enumerate(d["batis"]):
            if b["nom"] in SOLS or b["nom"] in JOLIS or any(b["nom"].startswith(k) for k in PASSE) or b.get("mobile"):
                continue
            q = M[Q == i]
            if not len(q):
                continue
            y = G[asol.query(q[:, [0, 2]])[1], 1]
            q = q[(q[:, 1] > y + 0.4) & (q[:, 1] < y + 1.9)]
            if not len(q):
                continue
            q = q[np.unique(np.round(q[:, [0, 2]] / 0.5).astype(int), axis=0, return_index=True)[1]]
            e = np.array([rue(x, z) for (x, _, z) in q])
            if e.min() < -0.6:
                k = q[e.argmin()]
                dit.append(("RUE", P(b["nom"], *k) + "  avance de %.1f m sur le chemin (%d points)" % (-e.min(), (e < -0.5).sum())))
    # 2. l'une dans l'autre
    for i, (n, x, y, z, r, o) in enumerate(choses):
        for (n2, x2, y2, z2, r2, o2) in choses[i + 1:]:
            if o2 is o or abs(y - y2) > 1.6:
                continue
            m = r + r2 - math.hypot(x - x2, z - z2)
            if m > 0.25 and not (n == n2 and n.split(":")[-1] in ("buisson", "rocher", "tonneau")) and {n, n2} != {"decor:buisson", "decor:rocher"}:
                dit.append(("DANS", P(n, x, y, z) + "  dans " + P(n2, x2, y2, z2) + "  de %.1f m" % m))
        if n == "massif" or not len(M):
            continue
        k = [j for j in arbre.query_ball_point((x, z), max(0.05, r * (0.6 if n in ("decor:buisson", "decor:rocher", "banc") else 1.0))) if y + 0.35 < M[j, 1] < y + 1.5]
        k = [j for j in k if d["batis"][Q[j]] is not o and d["batis"][Q[j]]["nom"] not in ("massif",)]
        if k:
            dit.append(("DANS", P(n, x, y, z) + "  dans " + ", ".join(sorted({d["batis"][Q[j]]["nom"] for j in k}))))
    # 3. les bancs
    for b in d["batis"]:
        if "siege" not in b or b["siege"][2] == 0:
            continue
        x, y, z = b["pos"]
        a = math.radians(b["siege"][0])
        libre = 9.0
        for k in np.arange(0.9, 9.0, 0.3):                   # ce qu'on a devant les yeux, assis
            q = (x + math.sin(a) * k, z + math.cos(a) * k)
            if any(y + 0.8 < M[j, 1] < y + 1.6 for j in arbre.query_ball_point(q, 0.25)) or G[asol.query(q)[1], 1] > y + 1.0:
                libre = k
                break
        if libre < 4.0:
            dit.append(("BANC", P("banc", x, y, z) + "  regarde un mur, à %.1f m" % libre))
        if R and min([rue(x, z)] + [math.hypot(x - a, z - b) - c for (a, b, c) in PLACES.get(lieu, [])]) > 3.5:
            dit.append(("BANC", P("banc", x, y, z) + "  à %.1f m du premier chemin" % rue(x, z)))
    # 4. les routes : ni creux ni bosse sans raison
    m = sys.modules.get(lieu)
    H = getattr(m, "hauteur", None) if m else None
    for i, (p, w) in enumerate(R):
        p = np.asarray(p, float)
        l = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        u = np.arange(0, l[-1], 0.5)
        q = np.column_stack([np.interp(u, l, p[:, 0]), np.interp(u, l, p[:, 1])])
        h = np.asarray(H(q[:, 0], q[:, 1]), float) if H else G[asol.query(q)[1], 1]
        k = 8                                                # (4 m de part et d'autre)
        if len(h) > 2 * k + 2:
            c = h[k:-k] - (h[:-2 * k] + h[2 * k:]) / 2
            j = int(np.abs(c).argmax())
            if abs(c[j]) > 0.55:
                dit.append(("CREUX", "chemin %d, vers (%.1f, %.1f) : %s de %.1f m" % (i, *q[j + k], "un creux" if c[j] < 0 else "une bosse", abs(c[j]))))
        s = np.abs(np.diff(h)) / 0.5
        if len(s) and s.max() > 0.75:
            j = int(s.argmax())
            dit.append(("PENTE", "chemin %d, vers (%.1f, %.1f) : %.0f degrés" % (i, *q[j], math.degrees(math.atan(s[j])))))
    return dit


if __name__ == "__main__":
    sys.path.insert(0, ICI)
    for lieu in sys.argv[1:] or ["jardin", "bourg", "vallee", "collines", "grandpays", "mine", "fete", "coulisses", "sepia", "reflet"]:
        L = regarde(lieu)
        print("== %s : %d" % (lieu, len(L)))
        for (k, t) in sorted(L):
            print("  %-6s %s" % (k, t))
