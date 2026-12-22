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

SORTIE = os.path.join(ICI, "..", "assets", "niveaux")
# les textures du jeu d'origine encore citées par le générateur -> les nôtres
REMPLACE = {G.TEX["encadrement"]: "pierre_blanche", G.TEX["corniche"]: "pierre_blanche", G.TEX["eau"]: None}
LISSES = {"r_herbe", "r_chemin", "r_falaise"}                # terrain : normales adoucies
TEXTURES = set()


def nom_texture(t):
    t = REMPLACE.get(t, t)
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
        octets += t.tobytes()
    s = np.array(solides, dtype="<f4") / 100
    infos["collision"] = {"debut": len(octets), "sommets": len(s)}
    octets += s.astype("<f4").tobytes()
    infos["maillages"] = tables
    infos["eaux"] = [[x0 / 100, z0 / 100, x1 / 100, z1 / 100, y / 100] for (x0, z0, x1, z1, y) in z.eaux]
    open(os.path.join(SORTIE, nom + ".bin"), "wb").write(octets)
    json.dump(infos, open(os.path.join(SORTIE, nom + ".json"), "w"), ensure_ascii=False, indent=1)
    print("%s : %d triangles, %d de collision, %d textures, %d objets" % (
        nom, sum(t["sommets"] for t in tables) // 3, len(s) // 3, len(tables), len(infos["objets"])))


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
    noms = {0: "Le clocher à l'envers", 1: "Le clocher à l'endroit", 2: "Les huit gouttes vermillon",
            3: "Les trois miroirs", 4: "Les aiguilles de l'est"}
    for o in z.objets:
        r = motif.search(o)
        if not r:
            continue
        x, y, zz, angle, param, bhv = *map(int, r.group(2, 3, 4, 5)), int(r.group(6), 16), r.group(7)
        if bhv in genres:
            objets.append(objet(genres[bhv], x, y, zz))
        elif bhv == "bhvStar":
            i = param >> 24
            objets.append(objet("eclat", x, y, zz, id=i, nom=noms[i]))
        elif bhv == "bhvHiddenRedCoinStar":
            objets.append(objet("eclat", 420, 140, 420, id=2, nom=noms[2], condition="vermillon"))   # (au pied du clocher)
        elif bhv == "bhvToadMessage":
            objets.append(objet("pantin", x, y, zz, angle=angle, texte="vallee_%d" % (param >> 24)))
    x, y, zz = VA.DONNEES["etoile_miroirs"]
    objets.append(objet("eclat", x, y, zz, id=3, nom=noms[3], condition="miroirs"))
    for k, (x, y, zz) in enumerate(VA.DONNEES["miroirs"]):
        objets.append(objet("miroir", x, y, zz, id=k))
    objets.append(objet("sortie", 0, 600, VA.Z_SUD + 250, vers="jardin"))
    objets.append(objet("gomme", 0, 1000, -8600))
    objets.append(objet("gomme", 0, 600, 8800))
    exporter("vallee", z, {"titre": "La Vallée du Miroir", "arrivee": m(*VA.ARRIVEE[:3]), "angle": 180, "fond": -60,
                           "eclats": 5, "objets": objets, "musique": "vallee"})


# ---------------------------------------------------------------------------
# Le Jardin de l'Atelier : la zone d'essai. Une île dans le ciel ; chaque coin fait travailler un geste.
# ---------------------------------------------------------------------------
BLANC = "pierre_blanche"


def h_jardin(x, z):
    r = math.hypot(x, z)
    bord = max(0.0, min(1.0, (r - 3300) / 1500))
    h = 70 * math.sin(x / 700.0 + 0.6) * math.cos(z / 830.0)
    plat = max(0.0, min(1.0, (r - 900) / 900))               # la place du milieu est plate
    for (cx, cz, rr) in ((2900, -900, 900), (-2900, -1300, 1000), (-1900, 2050, 900), (600, -3100, 900), (2100, 2500, 1100)):
        plat = min(plat, max(0.0, min(1.0, (math.hypot(x - cx, z - cz) - rr) / 500)))
    h *= plat
    d = math.hypot(x + 1900, z - 2050)                       # l'étang (sud-ouest)
    if d < 1000:
        t = max(0.0, min(1.0, (1000 - d) / 600))
        h -= 620 * t * t * (3 - 2 * t)
    return h + 160 * bord * bord


def jardin():
    z = Zone(1, spawn=(0, 0, 1200, 180), fond="CIEL")
    o = z.objets = []
    P, H, F, B, O = R("pierre"), R("herbe"), R("falaise"), R("bois"), R("or")
    # l'île : le relief, puis ses flancs qui plongent dans les nuages
    pas = 250
    garder = lambda x, zz: math.hypot(x, zz) < 4500          # noqa: E731
    xs = list(range(-4750, 4751, pas))
    q = relief(xs, xs, h_jardin, garder, H, raide=F, seuil=0.6)

    def rive(x, zz):
        """Les points du bord sont ramenés sur une rive arrondie, un peu ondulée."""
        cotes = [garder(x + i * pas / 2, zz + j * pas / 2) for i in (-1, 1) for j in (-1, 1)]
        if all(cotes) or not any(cotes):
            return x, zz
        t = math.atan2(zz, x)
        k = (4560 + 110 * math.sin(5 * t + 1) + 70 * math.sin(11 * t)) / math.hypot(x, zz)
        return int(round(x * k)), int(round(zz * k))

    for qq in q:
        nv = []
        for (x, y, zz) in qq.coins:
            a = rive(x, zz)
            nv.append((a[0], y if a == (x, zz) else int(round(h_jardin(*a))), a[1]))
        qq.coins = tuple(nv) if isinstance(qq.coins, tuple) else nv
    for qq in q:
        cx, cz = (sum(c[i] for c in qq.coins) / 4 for i in (0, 2))
        r = math.hypot(cx, cz)
        if math.hypot(cx + 1900, cz - 2050) < 850:
            qq.texture = R("chemin")
        elif r > 800 and (abs(cx) < 150 and -2300 < cz < 1900 or abs(cz + 900) < 150 and abs(cx) < 2500):
            qq.texture = R("chemin")
    z.quads += q
    for xa in xs[:-1]:
        for za in xs[:-1]:
            if not garder(xa + pas / 2, za + pas / 2):
                continue
            for (dx, dz, a, b, n) in ((pas, 0, (xa + pas, za), (xa + pas, za + pas), (1, 0, 0)), (-pas, 0, (xa, za), (xa, za + pas), (-1, 0, 0)),
                                      (0, pas, (xa, za + pas), (xa + pas, za + pas), (0, 0, 1)), (0, -pas, (xa, za), (xa + pas, za), (0, 0, -1))):
                if garder(xa + dx + pas / 2, za + dz + pas / 2):
                    continue
                a, b = rive(*a), rive(*b)
                ya, yb = int(round(h_jardin(*a))), int(round(h_jardin(*b)))
                c1, c2 = (int(a[0] * 0.72), -1500, int(a[1] * 0.72)), (int(b[0] * 0.72), -1500, int(b[1] * 0.72))
                z.quads.append(G._quad_uv([(a[0], ya, a[1]), (b[0], yb, b[1]), c2, c1], F, vers=(n[0], -0.2, n[2])))
    # la place : un grand disque pavé
    z.quads += prisme(0, 0, 780, -200, 12, R("paves"), cote=P, n=24)
    z.eaux.append((-2850, 1100, -950, 3000, -70))

    # 1. NORD : l'atelier et son chevalet (la toile mène à la Vallée)
    ax, az = 600, -3100
    z.quads += bloc(ax - 600, ax + 600, 0, 420, az - 380, az + 380, R("crepi"), tex_cote=R("crepi"))
    from aventure_route import toit_deux_pans
    z.quads += toit_deux_pans(ax - 600, ax + 600, az - 380, az + 380, 420, 330, V("ardoise"), R("crepi"))
    z.quads += non_solide(bloc(ax - 80, ax + 80, 0, 260, az + 370, az + 388, B))
    for u in (-380, 380):
        z.quads += non_solide(bloc(ax + u - 90, ax + u + 90, 130, 290, az + 370, az + 386, B))
    o.append(objet("toile", -650, 0, -2650, vers="vallee", angle=0))
    z.quads += bloc(-900, -400, -40, 25, -2900, -2350, B, tex_cote=B)

    # 2. EST : la cheminée (saut mural) entre deux murs, et son belvédère
    ex, ez = 2900, -900
    z.quads += bloc(ex - 500, ex - 180, -200, 1150, ez - 260, ez + 260, P, tex_cote=P)
    z.quads += bloc(ex + 180, ex + 500, -200, 1390, ez - 260, ez + 260, P, tex_cote=P)
    z.quads += bloc(ex - 180, ex + 180, -200, 1150, ez - 260, ez - 200, P, tex_cote=P)
    z.quads += bloc(ex - 520, ex - 180, 1150, 1180, ez - 280, ez + 280, BLANC, tex_cote=BLANC, dessous=True)
    z.quads += bloc(ex + 180, ex + 520, 1390, 1420, ez - 280, ez + 280, BLANC, tex_cote=BLANC, dessous=True)
    o.append(objet("eclat", ex + 340, 1545, ez, id=1, nom="La cheminée aux deux murs"))
    for k in range(4):
        o.append(objet("goutte", ex, 220 + 230 * k, ez))

    # 3. OUEST : la tour, à escalader (saut, double saut, triple saut, rebords à attraper)
    tx, tz = -2900, -1300
    z.quads += prisme(tx, tz, 330, -200, 1500, BLANC, cote=P, n=14)
    z.quads += prisme(tx, tz, 390, 1420, 1500, BLANC, cote=BLANC, n=14, dessous=True)
    hauteurs = [120, 330, 560, 790, 1020, 1240]
    for k, y in enumerate(hauteurs):
        a = math.radians(80 - 58 * k)
        x, zz = tx + 520 * math.cos(a), tz + 520 * math.sin(a)
        z.quads += prisme(int(x), int(zz), 165, y - 50, y, B, cote=B, n=8, dessous=True)
        if k % 2:
            o.append(objet("goutte", x, y + 60, zz))
    o.append(objet("eclat", tx, 1640, tz, id=0, nom="Le haut de la tour"))

    # 4. SUD-OUEST : l'étang, et l'éclat au fond, sous une arche
    ex, ez = -1900, 2050
    for s in (-1, 1):
        z.quads += bloc(ex + s * 220 - 60, ex + s * 220 + 60, -640, -280, ez - 70, ez + 70, P, tex_cote=P)
    z.quads += bloc(ex - 300, ex + 300, -280, -200, ez - 90, ez + 90, P, tex_cote=P, dessous=True)
    o.append(objet("eclat", ex, -450, ez, id=2, nom="Le fond de l'étang"))
    for k in range(6):
        a = k * math.pi / 3
        o.append(objet("goutte", ex + 420 * math.cos(a), -330, ez + 420 * math.sin(a)))
    z.quads += bloc(ex + 700, ex + 1300, -60, 8, ez - 90, ez + 90, B, tex_cote=B, dessous=True)

    # 5. SUD-EST : les îlots du vide (saut en longueur), au large de l'île
    for (x, zz, y, r) in ((3900, 3000, 60, 260), (4900, 3900, 90, 230), (5850, 4800, 120, 230), (6900, 5600, 160, 330)):
        z.quads += prisme(x, zz, r, y - 60, y, H, cote=F, n=10, dessous=False)
        c = G.polygone(x, zz, r, 10)
        for i in range(10):
            a, b = c[i], c[(i + 1) % 10]
            z.quads.append(G._quad_uv([(b[0], y - 60, b[1]), (a[0], y - 60, a[1]), (x, y - 420, zz), (x, y - 420, zz)], F,
                                      vers=((a[0] + b[0]) / 2 - x, -150, (a[1] + b[1]) / 2 - zz)))
        o.append(objet("goutte", x, y + 60, zz))
    o.append(objet("eclat", 6900, 320, 5600, id=3, nom="Les îlots du vide"))

    # 6. l'escalier de mesure : des marches de plus en plus hautes (régler les sauts)
    for k, y in enumerate((100, 200, 260, 340, 460, 600)):
        z.quads += bloc(1500 + 260 * k, 1760 + 260 * k, -100, y, 700, 1000, P, tex_cote=P)
    o.append(objet("caisse", 1200, 0, 500))
    o.append(objet("caisse", 1010, 0, 640))
    o.append(objet("caisse", 1200, 0, 780))

    # les huit gouttes vermillon, un peu partout ; l'éclat sort au milieu de la place
    for (x, y, zz) in ((ax, 830, az), (3000, 680, 850), (tx + 480, 60, tz - 480), (-2350, -300, 1700), (2100, 90, 2500),
                       (-650, 80, -3350), (3000, 1240, -2400), (-1300, 90, 1000)):
        o.append(objet("vermillon", x, y if y > 600 or y < 0 else h_jardin(x, zz) + y, zz))
    # (un pilier pour celle du nord-est : double ou triple saut)
    for (x, zz, y) in ((3000, -2400, 1180), (2550, -2800, 860), (2050, -2500, 560), (2050, -2000, 280)):
        z.quads += bloc(x - 130, x + 130, -300, y, zz - 130, zz + 130, P, tex_cote=P)
    o.append(objet("eclat", 0, 170, 0, id=4, nom="Les huit gouttes vermillon", condition="vermillon"))

    # les habitants, et les taches d'encre
    o.append(objet("pantin", 330, 12, 420, angle=20, texte="accueil"))
    o.append(objet("pantin", -350, h_jardin(-350, -2250), -2250, angle=0, texte="toile"))
    o.append(objet("pantin", 2350, h_jardin(2350, -450), -450, angle=330, texte="cheminee"))
    o.append(objet("pantin", 3000, h_jardin(3000, 2350), 2350, angle=330, texte="ilots"))
    for (x, zz) in ((-1500, -300), (1500, -1500), (900, 2600), (2000, 1800), (-900, 2700)):
        o.append(objet("tache", x, h_jardin(x, zz), zz))
    o.append(objet("gomme", 1700, 0, -900))
    for (x, zz) in ((-1600, 700), (1500, 2900), (-900, -1700), (2100, -1700), (-3500, 300), (-600, 3700), (3700, 1200), (1900, -3500),
                    (-1900, -2900), (300, 3000), (-3900, -900), (3900, -300)):
        o.append(objet("arbre", x, h_jardin(x, zz) - 15, zz, taille=round(0.85 + 0.35 * ((x * 7 + zz * 3) % 100) / 100, 2)))
    for k in range(5):
        o.append(objet("goutte", 0, 70, 900 + 230 * k))
        o.append(objet("goutte", -950 - 260 * k, h_jardin(-950 - 260 * k, -900) + 60, -900))
    exporter("jardin", z, {"titre": "Le Jardin de l'Atelier", "arrivee": m(0, 40, 1700), "angle": 180, "fond": -25,
                           "eclats": 5, "objets": o, "musique": "jardin"})


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    jardin()
    vallee()
    json.dump(sorted(TEXTURES), open(os.path.join(ICI, "textures.json"), "w"))
    print(sorted(TEXTURES))
