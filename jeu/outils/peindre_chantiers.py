#!/usr/bin/env python3
"""Les croquis accrochés aux panneaux des chantiers (scripts/chantiers.gd) : une photo de l'ouvrage fini, reprise au crayon, avec un peu de sa couleur.

    python3 outils/peindre_chantiers.py <dossier>      # <dossier>/<chantier>.png : une vue par chantier (godot -- --catalogue <dossier> « vue:bourg!tout=chantier_…/x,y,z/x,y,z »)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
TEINTES = dict(balancoire=(255, 203, 61), robinets=(79, 163, 224), tonnelle=(140, 192, 97), manege=(242, 85, 61), maison=(245, 138, 47), kiosque=(154, 112, 208))
W, H = 640, 454
PAPIER, MINE = np.array([251, 241, 218.0]), np.array([78, 66, 80.0])
al = np.random.default_rng(12)


def bruit(pas):
    g = (al.random((int(H / pas) + 3, int(W / pas) + 3)) * 255).astype(np.uint8)
    return np.asarray(Image.fromarray(g).resize((int((W / pas + 3) * pas), int((H / pas + 3) * pas)), Image.BICUBIC), np.float32)[:H, :W] / 255


for k, c in TEINTES.items():
    im = Image.open(os.path.join(sys.argv[1], k + ".png")).convert("RGB")
    l = int(im.height * W / H)
    im = im.crop(((im.width - l) // 2, 0, (im.width + l) // 2, im.height)).resize((W, H), Image.LANCZOS)
    a = np.asarray(im, np.float32)
    g = a @ [0.3, 0.59, 0.11]
    Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
    # une feuille de carnet : le dessin s'arrête en route sur les bords
    bord = np.hypot((X / W - 0.5) / 0.46, (Y / H - 0.52) / 0.45) + 0.26 * (bruit(60) - 0.5) + 0.10 * (bruit(14) - 0.5)
    ici = np.clip((1.0 - bord) / 0.16, 0, 1)
    dog = nd.gaussian_filter(g, 0.9) - nd.gaussian_filter(g, 2.6)
    trait = np.clip((-dog - 4.0) / 15.0, 0, 1)
    ombre = np.clip((128 - nd.gaussian_filter(g, 3)) / 90.0, 0, 1)
    hachure = np.clip(np.sin((X * 0.8 + Y * 0.62) * 1.15 + 3 * bruit(40)) * 1.4 - 0.4, 0, 1) * ombre * 0.55
    grain = 0.72 + 0.5 * bruit(2)
    t = np.clip((trait * 0.95 + hachure) * grain, 0, 0.93) * ici
    # sa couleur : ce qui la porte dans la photo, posé à grands coups
    v = np.array(c, float)
    sat = a.max(2) - a.min(2)
    proche = np.clip(1.25 - np.linalg.norm(a / np.maximum(a.max(2), 1)[..., None] - v / v.max(), axis=2) * 2.6, 0, 1) * np.clip(sat / 60, 0, 1)
    coup = nd.gaussian_filter(proche, 2.0) * (0.55 + 0.6 * bruit(9)) * np.clip((1.0 - bord) / 0.3, 0, 1)
    f = np.clip(PAPIER + (bruit(3)[..., None] - 0.5) * 7, 0, 255)
    f = f * (1 - 0.62 * np.clip(coup, 0, 1)[..., None]) + v * 0.62 * np.clip(coup, 0, 1)[..., None]
    f = f * (1 - t[..., None]) + MINE * t[..., None]
    Image.fromarray(np.clip(f, 0, 255).astype(np.uint8)).save(os.path.join(TEX, "chantier_%s.webp" % k), quality=88)
    print(k)
