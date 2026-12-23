"""Peint les cartes des lieux, à l'aquarelle, à partir de vues du ciel (essais.gd, vues m:bourg, m:grandpays...).

    <godot> --path .. -- --captures <dossier> m:grandpays m:bourg ...
    python3 peindre_cartes.py <dossier des vues>
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy.ndimage import gaussian_filter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
for f in sorted(glob.glob(os.path.join(sys.argv[1], "m_*.png"))):
    nom = os.path.basename(f)[2:-4]
    im = Image.open(f).convert("RGB")
    k = im.height
    im = im.crop(((im.width - k) // 2, 0, (im.width + k) // 2, k)).resize((1024, 1024), Image.LANCZOS)
    lave = im.filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.ModeFilter(9)).filter(ImageFilter.GaussianBlur(1.2))      # le lavis
    a, b = np.asarray(im, float) / 255, np.asarray(ImageEnhance.Color(lave).enhance(1.05), float) / 255
    g = a.mean(-1)
    trait = np.clip((gaussian_filter(g, 3.0) - gaussian_filter(g, 0.8)) * 5.5 - 0.10, 0, 1)                                    # la plume, par-dessus
    y, x = np.mgrid[0:1024, 0:1024]
    r = np.random.default_rng(3)
    n = gaussian_filter(r.normal(size=(1024, 1024)), 22)
    n = n / n.std()
    c = b * 0.86 + 0.14                                                                                                       # le papier passe au travers
    c = c * (1 + 0.035 * n[..., None]) * (1 + r.normal(0, 0.012, (1024, 1024)))[..., None]
    c = c * (1 - 0.62 * trait[..., None]) + np.array([0.20, 0.14, 0.20]) * 0.62 * trait[..., None]
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(SORTIE, "carte_%s.webp" % nom), quality=88, method=6)
    print(nom)

# les lointains peints, derrière une porte : p_pano_<lieu>.png
for f in sorted(glob.glob(os.path.join(sys.argv[1], "p_pano_*.png"))):
    im = Image.open(f).convert("RGB")
    lave = im.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.ModeFilter(5))
    Image.blend(im, lave, 0.7).save(os.path.join(SORTIE, "panorama_%s.webp" % os.path.basename(f)[7:-4]), quality=88, method=6)
    print("panorama", f)
