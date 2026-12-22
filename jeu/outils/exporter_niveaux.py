#!/usr/bin/env python3
"""
Fabrique les niveaux du jeu : assets/niveaux/<nom>.json (objets, repères) et <nom>.bin (triangles).

La géométrie vient des mêmes briques que le mod (outils/generer_salle.py : bloc, prisme, relief...), sans
rien prendre au jeu d'origine : aucune texture, aucun modèle, aucun comportement. 100 unités = 1 mètre.

    python3 jeu/outils/exporter_niveaux.py
"""
import json
import math
import os
import re
import sys

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "..", "outils"))
import generer_salle as G                                    # noqa: E402
import verifier_niveau                                       # noqa: E402
from generer_salle import Quad, Zone, bloc, prisme, rect, relief, rampe   # noqa: E402
from aventure_route import R, non_solide, decouper           # noqa: E402
from aventure_village import V                               # noqa: E402
import aventure_vallee as VA                                 # noqa: E402
import aventure_village as VI                                # noqa: E402

SORTIE = os.path.join(ICI, "..", "assets", "niveaux")
# les textures du jeu d'origine encore citées par le générateur -> les nôtres
REMPLACE = {G.TEX["encadrement"]: "pierre_blanche", G.TEX["corniche"]: "pierre_blanche", G.TEX["eau"]: None,
            G.TEX["cadre"]: "r_bois", G.TEX["roche_jeu"]: "r_falaise", "r_champignon": "r_or", "s_affiche": None, "f_ampoules": "r_or"}
CACHEES = ("tableau_",)                                      # les tableaux sont des objets du jeu (toiles, cadres voilés)
LISSES = {"r_herbe", "r_chemin", "r_falaise"}                # terrain : normales adoucies
TEXTURES = set()


def nom_texture(t):
    t = REMPLACE.get(t, t)
    if t is not None and t.startswith(CACHEES):
        return None
    if t is not None and re.search(r"_0[0-9A-F]{7}$", t):
        raise ValueError("texture du jeu d'origine : %s" % t)
    return t


def exporter(nom, z, infos):
    verifier_niveau.epaissir_murs(z.quads, Quad)
    verifier_niveau.fermer_dessous(z.quads, Quad)
    verifier_niveau.decalques_auto(z.quads)
    groupes, solides = {}, []
    # normales adoucies du terrain : moyenne des faces qui partagent un point
    somme = {}
    for q in z.quads:
        if q.visible and q.texture in LISSES and q.uv is not None:
            for p in q.coins:
                somme[p] = somme.get(p, np.zeros(3)) + np.array(q.normale, float)
    for q in z.quads:
        a, b, c, d = q.ordonnes()
        if q.solide:
            solides += [a, c, b, a, d, c]                    # (Godot : la face avant tourne dans l'autre sens)
        tex = nom_texture(q.texture) if q.visible else None
        if tex is None:
            continue
        TEXTURES.add(tex)
        n = np.array(q.normale, float)
        dec = n * 1.5 if q.decal else n * 0
        l, h = G.taille_tex(q.texture)
        uvs = [(s / (32.0 * l), t / (32.0 * h)) for (s, t) in q.uvs()]
        g = groupes.setdefault(tex, [])
        pts = (a, b, c, d)
        for i in (0, 2, 1, 0, 3, 2):
            p = pts[i]
            m = n
            if tex in LISSES and q.uv is not None and p in somme:
                s = somme[p] / (np.linalg.norm(somme[p]) or 1)
                if s @ (n / (np.linalg.norm(n) or 1)) > 0.55:
                    m = s
            m = m / (np.linalg.norm(m) or 1)
            g.append([(p[0] + dec[0]) / 100, (p[1] + dec[1]) / 100, (p[2] + dec[2]) / 100, *m, *uvs[i]])
    octets, tables = b"", []
    for tex in sorted(groupes):
        t = np.array(groupes[tex], dtype="<f4")
        tables.append({"texture": tex, "debut": len(octets), "sommets": len(t)})
        octets += t[:, 0:3].tobytes() + t[:, 3:6].tobytes() + t[:, 6:8].tobytes()
    s = np.array(solides, dtype="<f4") / 100
    infos["collision"] = {"debut": len(octets), "sommets": len(s)}
    octets += s.astype("<f4").tobytes()
    infos["maillages"] = tables
    infos["herbes"], h = semer(z.quads, len(octets), infos.pop("sans_herbe", None))
    octets += h
    infos["eclats"] = len({o["id"] for o in infos["objets"] if o["genre"] == "eclat"})
    infos["eaux"] = [[x0 / 100, z0 / 100, x1 / 100, z1 / 100, y / 100] for (x0, z0, x1, z1, y) in z.eaux]
    open(os.path.join(SORTIE, nom + ".bin"), "wb").write(octets)
    json.dump(infos, open(os.path.join(SORTIE, nom + ".json"), "w"), ensure_ascii=False, indent=1)
    print("%s : %d triangles, %d de collision, %d textures, %d objets" % (
        nom, sum(t["sommets"] for t in tables) // 3, len(s) // 3, len(tables), len(infos["objets"])))


def _lin(c):
    """Couleur #rrggbb -> valeurs linéaires (le jeu ne convertit pas les couleurs des touffes)."""
    v = np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


def semer(quads, base, sans=None):
    """Sème l'herbe et les fleurs sur les prés : des tampons prêts à l'emploi pour des MultiMesh, par carrés de 24 m."""
    rng = np.random.default_rng(3)
    pts = []
    haut = [q for q in quads if q.solide and q.normale[1] > 0.9 and q.texture not in LISSES]      # planchers, dalles, toits
    cases = {}
    for q in haut:
        xs, zs = [c[0] for c in q.coins], [c[2] for c in q.coins]
        if (max(xs) - min(xs)) * (max(zs) - min(zs)) > 9e7:
            continue
        b = (min(xs), max(xs), min(zs), max(zs), min(c[1] for c in q.coins), max(c[1] for c in q.coins))
        for i in range(int(b[0] // 400), int(b[1] // 400) + 1):
            for j in range(int(b[2] // 400), int(b[3] // 400) + 1):
                cases.setdefault((i, j), []).append(b)
    for q in quads:
        n = np.array(q.normale, float)
        n = n / (np.linalg.norm(n) or 1)
        if not q.visible or q.texture != "r_herbe" or n[1] < 0.8:
            continue
        a, b, c, d = (np.array(p, float) for p in q.ordonnes())
        for (u, v, w) in ((a, b, c), (a, c, d)):
            aire = np.linalg.norm(np.cross(v - u, w - u)) / 2 / 1e4
            k = rng.poisson(aire * 2.1)
            if k == 0:
                continue
            r = rng.random((k, 2))
            r[r.sum(1) > 1] = 1 - r[r.sum(1) > 1]
            pts += [(p, n) for p in u + r[:, :1] * (v - u) + r[:, 1:] * (w - u)]
    fleurs = [_lin(c) for c in ("fff6e0", "f7c52e", "f0705a", "8f7be0", "5fa8e8")]
    verts = [_lin(c) for c in ("7fb53a", "94c545", "6aa53c", "a6c94e")]
    carres = {}
    for (p, n) in pts:
        if sans and sans(p):
            continue
        if any(b[0] - 12 < p[0] < b[1] + 12 and b[2] - 12 < p[2] < b[3] + 12 and b[4] - 30 <= p[1] + 4 and b[5] > p[1] - 4 and b[5] < p[1] + 400
               for b in cases.get((int(p[0] // 400), int(p[2] // 400)), [])):
            continue
        # les fleurs poussent par taches
        t = math.sin(p[0] / 310.0 + 1.3 * math.sin(p[2] / 270.0)) * math.sin(p[2] / 350.0 + 0.7)
        fl = rng.random() < (0.30 if t > 0.55 else 0.012)
        e = rng.uniform(0.75, 1.35) * (1.0 if fl else 0.95)
        a = rng.uniform(0, 6.283)
        x = np.array([math.cos(a), 0, math.sin(a)])
        x = x - n * (x @ n)
        x /= np.linalg.norm(x)
        zz = np.cross(x, n)
        k = int(abs(math.sin(p[0] / 900.0) * 2.5 + math.cos(p[2] / 800.0) * 2.5)) if fl else rng.integers(0, 4)
        col = (fleurs[k % 5] if fl else verts[k]) * rng.uniform(0.85, 1.12)
        m_ = np.column_stack([x * e, n * e, zz * e, p / 100])
        carres.setdefault((bool(fl), int(p[0] // 2400), int(p[2] // 2400)), []).append(np.concatenate([m_.ravel(), np.clip(col, 0, 1), [1.0]]))
    listes, octets = [], b""
    for (fl, _i, _j), l in sorted(carres.items()):
        listes.append({"fleur": fl, "n": len(l), "debut": base + len(octets)})
        octets += np.array(l, dtype="<f4").tobytes()
    print("   %d touffes et fleurs" % sum(l["n"] for l in listes))
    return listes, octets


def m(*p):
    return [round(c / 100, 3) for c in p]


def objet(genre, x, y, z, **plus):
    return dict(genre=genre, pos=m(x, y, z), **plus)


# ---------------------------------------------------------------------------
# La Vallée du Miroir, reprise du mod : la géométrie telle quelle, les objets remplacés par les nôtres
# ---------------------------------------------------------------------------
def vallee():
    VA.ETOILES.clear()
    VA.DONNEES.clear()
    z = VA.zone()
    z.quads = decouper(z.quads)
    verifier_niveau.poser_au_sol(z)
    objets = []
    motif = re.compile(r"OBJECT\((\w+), (-?\d+), (-?\d+), (-?\d+), 0, (-?\d+), 0, 0x([0-9A-F]+), (\w+)\)")
    genres = {"bhvYellowCoin": "goutte", "bhvRedCoin": "vermillon", "bhvGoomba": "tache"}
    noms = {0: "Le clocher à l'envers", 1: "Le clocher à l'endroit", 2: "Les huit gouttes vermillon", 4: "Les aiguilles de l'est"}
    for o in z.objets:
        r = motif.search(o)
        if not r:
            continue
        x, y, zz, angle, param, bhv = *map(int, r.group(2, 3, 4, 5)), int(r.group(6), 16), r.group(7)
        if bhv in genres:
            objets.append(objet(genres[bhv], x, y, zz))
        elif bhv == "bhvStar" and (param >> 24) in noms:
            i = param >> 24
            objets.append(objet("eclat", x, y, zz, id=i, nom=noms[i]))
        elif bhv == "bhvHiddenRedCoinStar":
            objets.append(objet("eclat", 420, 140, 420, id=2, nom=noms[2], condition="vermillon"))   # (au pied du clocher)
        elif bhv == "bhvToadMessage":
            objets.append(objet("pantin", x, y, zz, angle=angle, qui="pistache" if param >> 24 == 123 else "carmin"))
    x, y, zz = VA.DONNEES["etoile_miroirs"]
    objets.append(objet("pigment", x, y - 100, zz, couleur="bleu", condition="miroirs", sauf="pigment:bleu"))
    for k, (x, y, zz) in enumerate(VA.DONNEES["miroirs"]):
        objets.append(objet("miroir", x, y, zz, id=k))
    objets.append(objet("sortie", 0, 600, VA.Z_SUD + 250, vers="galerie"))
    objets.append(objet("gomme", 0, 1000, -8600))
    objets.append(objet("gomme", 0, 600, 8800))
    exporter("vallee", z, {"titre": "La Vallée du Miroir", "arrivee": m(*VA.ARRIVEE[:3]), "angle": 180, "fond": -60, "rayon": 330,
                           "rayon_eclat": 42, "objets": objets, "musique": "vallee"})


# ---------------------------------------------------------------------------
# Bourg-Palette : le bourg du mod, son clocher et sa Galerie (l'ancienne mairie)
# ---------------------------------------------------------------------------
def _depouille(f):
    """Remplace les arbres et les réverbères faits de blocs par nos modèles sculptés ; ôte le chapeau de la fontaine."""
    pris = []
    VI.arbre = lambda x, zz, r, h, rc, y=0: pris.append(objet("arbre", x, y, zz, taille=round(h / 330, 2))) or []
    VI.lanterne = lambda x, zz, y=0: pris.append(objet("decor", x, y, zz, nom="lanterne", taille=1.0, solide=0.2)) or []
    z = f()
    return z, pris


def _un(nom):
    TEXTURES.clear()
    globals()[nom]()
    return set(TEXTURES)


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    os.makedirs(SORTIE, exist_ok=True)
    noms = sys.argv[1:] or ["vallee"]
    ancien = set(json.load(open(os.path.join(ICI, "textures.json")))) if sys.argv[1:] else set()
    with ProcessPoolExecutor(4) as ex:                       # (un processus par niveau)
        toutes = sorted(ancien.union(*ex.map(_un, noms)))
    json.dump(toutes, open(os.path.join(ICI, "textures.json"), "w"))
    print(toutes)
