"""Peint les toiles des tableaux à partir de vues du jeu (essais.gd, vues t_bourg et t_galerie).

    python3 peindre_toiles.py <dossier des vues>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
for nom in ("bourg", "galerie", "vallee", "collines", "mine", "fete", "coulisses", "reve", "iles", "cuisine", "maison_cave", "bibliotheque", "maison_biblio", "sepia", "reflet", "puits", "nuit", "maison_observatoire", "dernier", "dernier_nuit", "dernier_crayon", "dernier_page"):
    if not os.path.exists(os.path.join(sys.argv[1], "t_%s.png" % nom)):
        continue
    im = Image.open(os.path.join(sys.argv[1], "t_%s.png" % nom)).convert("RGB").crop((160, 0, 1120, 720)).resize((640, 480), Image.LANCZOS)
    g = im.filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.ModeFilter(7))            # des touches de pinceau
    im = ImageEnhance.Color(Image.blend(im.filter(ImageFilter.GaussianBlur(0.7)), g, 0.8)).enhance(1.12)
    a = np.asarray(im, float)
    y, x = np.mgrid[0:480, 0:640]
    trame = 1 + 0.03 * (((x // 2 + y // 2) % 2) - 0.5) + np.random.default_rng(1).normal(0, 0.012, (480, 640))      # le grain de la toile
    Image.fromarray(np.clip(a * trame[..., None], 0, 255).astype(np.uint8)).save(os.path.join(SORTIE, "toile_%s.png" % nom))
