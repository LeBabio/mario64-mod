#!/usr/bin/env python3
"""Les perles : l'argent du jeu. Chaque lieu en a une série (une couleur, un éclat à la clé), et quelques-unes d'autres couleurs.
On ne les voit que quand on connaît leur couleur. Les générateurs posent la série : ob("perle", x, z) ; semer() y ajoute les autres,
à la place de gouttes déjà posées (donc atteignables), le plus loin possible les unes des autres.
    perles.py            : remet à jour les lieux déjà fabriqués (assets/niveaux/*.json)"""
import glob
import json
import os
import sys

import numpy as np

SERIE = dict(jardin="bleu", bourg="vert", vallee="vert", collines="orange", grandpays="orange", mine="violet", fete="violet", coulisses="violet", livre="violet", sepia="jaune", reflet="orange", puits="vert", nuit="bleu")
AUTRES = dict(bourg=dict(jaune=4, orange=4, violet=4), grandpays=dict(bleu=4, rouge=4), vallee=dict(orange=4), collines=dict(vert=4), mine=dict(rouge=4), fete=dict(orange=4),
              coulisses=dict(vert=4), sepia=dict(orange=4), dernier=dict(rouge=3, vert=3, bleu=3), dernier_nuit=dict(jaune=3, violet=3), dernier_crayon=dict(orange=3, vert=3), reflet=dict(bleu=4, violet=4), reve=dict(violet=6), iles=dict(bleu=5), cuisine=dict(rouge=5), bibliotheque=dict(vert=5), galerie=dict(jaune=1, violet=1),
              maison_boulangerie=dict(jaune=1), maison_enfants=dict(jaune=1), maison_cave=dict(jaune=1), maison_pecheur=dict(bleu=1), maison_tailleur=dict(vert=1),
              maison_biblio=dict(orange=1), maison_envers=dict(violet=1))
# sous des choses qu'on peut coucher dans leur ombre (scripts/ombres.gd) : une couleur qu'on ne trouve pas ailleurs dans le lieu, pour qu'on se demande où elles sont
DESSOUS = dict(bourg=("bleu", [(-36.0, 0.198, 6.6), (-51.25, -0.341, 28.41)]),                                        # un tonneau, une barque de la plage
               collines=("violet", [(-16.184, 2.969, -63.694), (16.184, 2.998, -63.694)]),                                # deux souches du grand chêne
               vallee=("violet", [(-54.0, 1.25, 8.4), (50.02, 2.065, -20.235)]),                                  # deux aiguilles
               grandpays=("violet", [(19.0, 0.485, 124.2), (-37.0, -0.295, 127.0), (107.324, 3.819, 47.172), (66.0, 4.361, -62.0)]),    # deux barques retournées, un wagonnet, un bouchon
               mine=("bleu", [(3.6, -0.029, 53.5), (52.0, -0.118, 12.0)]),                                          # un wagonnet, un cristal
               fete=("vert", [(-33.4, -0.13, 27.2), (-27.0, 0.032, 31.0)]))                                         # un panneau d'affiches, un étal
NOMS = dict(jaune="jaunes", bleu="bleues", rouge="rouges", vert="vertes", orange="orange", violet="violettes")


def semer(lieu, objets):
    """Donne leur couleur aux perles de la série, et change quelques gouttes en perles d'autres couleurs."""
    if any(o["genre"] == "perle" and "couleur" in o for o in objets):
        return objets
    for o in objets:
        if o["genre"] == "vermillon":                       # (l'ancien nom)
            o["genre"] = "perle"
        if o["genre"] == "perle":
            o["couleur"] = SERIE[lieu]
        if o["genre"] == "eclat" and o.get("condition") in ("vermillon", "perles"):
            o["condition"], o["nom"] = "perles", "Les perles " + NOMS[SERIE[lieu]]
    P = lambda o: np.array(o["pos"], float)
    prises = [P(o) for o in objets if o["genre"] == "perle"]
    libres = [o for o in objets if o["genre"] == "goutte" and "sauf" not in o and "si" not in o and "fixe" not in o]          # (fixe : une goutte ajoutée après coup, qui ne doit pas changer les perles)
    if libres:
        moyen = np.median([P(o)[1] for o in libres])
    suite = [c for k in range(9) for c, n in AUTRES.get(lieu, {}).items() if k < n]
    for c in suite:
        def note(o):
            p = P(o)
            loin = min([np.linalg.norm(p - q) for q in prises] or [30.0])
            seule = min([np.linalg.norm(p - P(q)) for q in libres if q is not o] or [6.0])
            return min(loin, 45.0) + 0.7 * max(0.0, p[1] - moyen) + 1.5 * min(seule, 6.0)
        o = max(libres, key=note)
        libres.remove(o)
        o["genre"], o["couleur"] = "perle", c
        prises.append(P(o))
    if lieu in DESSOUS:
        objets += [dict(genre="perle", couleur=DESSOUS[lieu][0], pos=[x, round(y + 0.75, 3), z], dessous=True) for (x, y, z) in DESSOUS[lieu][1]]
    for i, o in enumerate([o for o in objets if o["genre"] == "perle"]):
        o["id"] = i
    return objets


if __name__ == "__main__":
    tout = 0
    for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "niveaux", "*.json"))):
        nom = os.path.basename(f)[:-5]
        t = open(f, encoding="utf8").read()
        d = json.loads(t)
        if "--refaire" in sys.argv:                          # (on reprend la répartition)
            for o in d["objets"]:
                if o["genre"] == "perle":
                    if o["couleur"] != SERIE.get(nom) or nom not in SERIE:
                        o["genre"] = "goutte"
                    o.pop("couleur"), o.pop("id", None)
        semer(nom, d["objets"])
        n = [o["couleur"] for o in d["objets"] if o["genre"] == "perle"]
        if n:
            json.dump(d, open(f, "w", encoding="utf8"), ensure_ascii=False)
            print("%-20s %3d  %s" % (nom, len(n), {c: n.count(c) for c in dict.fromkeys(n)}))
            tout += len(n)
    print("en tout :", tout)
