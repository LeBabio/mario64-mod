#!/usr/bin/env python3
"""Les pages de carnet du début (et une, bien plus tard) : assets/recits/page_<nom>_t.webp (le crayon) et _c.webp (l'aquarelle ; transparence de 0,5 à 1 : Ocre).

    pour n dans toile bourg apprenti blanche :
        xvfb-run godot --path . --resolution 1600x900 -- --catalogue <dossier>/pg_<n> page:<n>        (<dossier>/grande.png : une peinture du bourg)
    python3 outils/pages.py <dossier>

Dans le jeu (shaders/page.gdshader), le crayon se dessine, puis la couleur s'étale ; et une nuit, elle s'en va."""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, median_filter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import croquis as C

C.L, C.H = L, H = 1600, 900
C.MINE = np.array([58, 50, 72], float)
SORTIE = os.path.join(C.ICI, "..", "assets", "recits")
PAPIER = np.array([246, 238, 221.0])


def modele(dossier, nom):
    im = Image.open(os.path.join(dossier, "pg_" + nom, "page_%s.png" % nom)).convert("RGB")
    c = np.asarray(im.resize((L, H), Image.LANCZOS), float) / 255
    c = np.stack([median_filter(c[..., j], 5) for j in range(3)], -1)
    return dict(lum=c @ np.array([0.3, 0.55, 0.15]), couleur=c, masque=np.ones((H, L)), bords=None)


def page(dossier, nom, graine, lavis=0.80, tons=0.75, large=(0.47, 0.45)):
    p = C.Page(graine)
    m = modele(dossier, nom)
    zone = p.tache(0.5, 0.5, 0.52, 0.53, 0.13)
    p.d_apres(m, zone, lavis, tons=tons, large=large)
    garde = np.zeros((H, L))
    if nom == "apprenti":
        o = np.asarray(Image.open(os.path.join(dossier, "pg_apprenti", "page_ocre.png")).convert("RGB").resize((L, H), Image.LANCZOS), float) / 255
        garde = gaussian_filter(((np.abs(o - np.array([0, 1, 0])).sum(-1) > 0.5)).astype(float), 1.2)
        # il est peint d'un peu plus près que le reste : c'est lui qu'on regarde
        c = np.stack([gaussian_filter(m["couleur"][..., j], 1.0) for j in range(3)], -1)
        c = np.clip(c / np.maximum(c.max(-1, keepdims=True), 1e-3) * np.clip(0.55 + 0.5 * m["lum"], 0, 1)[..., None], 0, 1)
        p.lavis = p.lavis * (1 - garde[..., None]) + c * garde[..., None]
    if nom == "blanche":                                      # le blanc coule de la toile, sur l'estrade, dans l'herbe, partout
        y, x = np.mgrid[0:H, 0:L]
        u, v = x / L, y / H
        toile = np.maximum(np.abs(u - 0.455) - 0.150, np.abs(v - 0.40) - 0.185) * 2.0
        coule = np.abs(u - 0.47 - 0.10 * np.sin((v - 0.5) * 6)) - (0.10 + 1.15 * np.clip(v - 0.52, 0, 1) ** 1.15)
        coule = np.where(v > 0.42, coule, 1.0)
        d = np.minimum(toile, coule) + C.doux(p.g, 90, 0.05) + C.doux(p.g, 30, 0.022)
        ga = np.asarray(Image.open(os.path.join(dossier, "pg_blanche", "page_seule.png")).convert("RGB").resize((L, H), Image.LANCZOS), float) / 255
        elle = gaussian_filter((np.abs(ga - np.array([0, 1, 0])).sum(-1) > 0.5).astype(float), 1.5)
        b = np.clip(-d / 0.012, 0, 1) * (1 - elle)
        p.lavis = 1 - (1 - p.lavis) * (1 - b[..., None])
        bord = np.exp(-(d / 0.0035) ** 2) * 0.75 * (1 - elle)
        p.mine = np.maximum(p.mine * (1 - b), bord * zone)
    k = np.clip(p.mine * p.dent, 0, 0.94)[..., None]
    trait = np.clip((1 - k) + C.MINE / PAPIER * k, 0, 1)
    petit = lambda a, mode: Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8"), mode).resize((1280, 720), Image.LANCZOS)
    petit(trait, "RGB").save(os.path.join(SORTIE, "page_%s_t.webp" % nom), quality=88, method=6)
    petit(np.dstack([p.lavis, 0.5 + 0.5 * garde]), "RGBA").save(os.path.join(SORTIE, "page_%s_c.webp" % nom), quality=88, method=6, exact=True)
    f = PAPIER / 255 * trait * p.lavis
    petit(f, "RGB").save(os.path.join(dossier, "apercu_%s.png" % nom))
    print(nom, end=" ", flush=True)


if __name__ == "__main__":
    for i, n in enumerate(sys.argv[2:] or ["toile", "bourg", "apprenti", "blanche"]):
        page(sys.argv[1], n, 20 + i)
    print()
