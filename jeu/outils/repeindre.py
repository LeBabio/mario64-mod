#!/usr/bin/env python3
"""
Repeint à la gouache les textures dessinées pour le mod (64x64, outils/dessiner_textures.py) : chaque image
est agrandie en 256x256 puis recouverte de coups de pinceau, qui suivent ses formes. Elle se répète sans couture.
"""
import json
import os
import sys
import zlib

import numpy as np
from PIL import Image

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..")
sys.path.insert(0, os.path.join(RACINE, "outils"))
import dessiner_textures as D                      # noqa: E402

DOSSIERS = {"r_": "route", "v_": "village", "c_": "galerie", "s_": "coulisses"}
N = 256
# teinte (multiplicateur RVB) et contraste : une palette plus vive et plus chaude, propre au jeu
PALETTE = {"r_herbe": (0.98, 0.90, 0.72), "r_feuillage": (1.3, 1.05, 1.0), "r_falaise": (1.12, 0.97, 0.92),
           "r_chemin": (1.02, 0.98, 0.95), "r_pierre": (1.12, 1.08, 1.14), "r_paves": (1.15, 1.1, 1.08),
           "v_ardoise": (0.95, 0.95, 1.2), "r_bois": (1.12, 1.0, 0.92)}


def base(nom):
    if nom == "pierre_blanche":
        im = D.appareil(77, (226, 214, 196), (176, 158, 150), 16, 32, variation=10)
        return (im if isinstance(im, Image.Image) else D.image(im)).convert("RGB")
    d = DOSSIERS[nom[:2]]
    return Image.open(os.path.join(RACINE, "mods", "chateau-secret", "levels", d, nom + ".rgba16.png")).convert("RGB")


def pinceau(rng, long, larg, angle):
    """Un coup de pinceau : un ovale allongé, strié par les poils."""
    d = int(long * 0.75) + 2
    y, x = np.mgrid[-d:d + 1, -d:d + 1].astype(float)
    u, v = x * np.cos(angle) + y * np.sin(angle), -x * np.sin(angle) + y * np.cos(angle)
    v = v + 0.04 * u * u / long * rng.uniform(-1, 1)
    a = np.clip(1.6 * (1 - np.abs(u) / (long / 2)), 0, 1) * np.clip(1.8 * (1 - np.abs(v) / (larg / 2)), 0, 1)
    poils = np.interp(v, np.linspace(-larg / 2, larg / 2, 9), rng.uniform(0.35, 1.0, 9))
    return a * poils, d


def repeindre(nom):
    rng = np.random.default_rng(zlib.crc32(nom.encode()))
    src = base(nom)
    grand = Image.new("RGB", (192, 192))
    for i in range(3):
        for j in range(3):
            grand.paste(src, (64 * i, 64 * j))
    grand = np.asarray(grand.resize((3 * N, 3 * N), Image.BICUBIC), float)[N:2 * N, N:2 * N]
    if nom in PALETTE:
        grand = grand * np.array(PALETTE[nom])
    moy = grand.mean((0, 1))
    grand = np.clip(moy + (grand - moy) * 1.1, 0, 255)
    gris = grand.mean(2)
    gx, gy = np.roll(gris, -2, 1) - np.roll(gris, 2, 1), np.roll(gris, -2, 0) - np.roll(gris, 2, 0)
    toile = grand * 0.9 + moy * 0.1
    vertical = rng.uniform(-0.4, 0.4)
    for (nombre, long, larg, force) in ((500, 46, 15, 0.75), (1500, 26, 8, 0.8), (3000, 15, 4.5, 0.85)):
        for _ in range(nombre):
            cx, cy = rng.integers(0, N, 2)
            f = np.hypot(gx[cy, cx], gy[cy, cx])
            angle = np.arctan2(gx[cy, cx], -gy[cy, cx]) if f > 12 else vertical + rng.normal(0, 0.5)
            a, d = pinceau(rng, long * rng.uniform(0.7, 1.2), larg * rng.uniform(0.7, 1.3), angle)
            c = grand[cy, cx] * rng.normal(1, 0.045) + rng.normal(0, 3.0, 3)
            ys, xs = np.arange(cy - d, cy + d + 1) % N, np.arange(cx - d, cx + d + 1) % N
            zone = np.ix_(ys, xs)
            toile[zone] += (c - toile[zone]) * (a * force)[..., None]
    Image.fromarray(np.clip(toile, 0, 255).astype(np.uint8)).save(os.path.join(ICI, "..", "assets", "textures", nom + ".png"))


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    noms = json.load(open(os.path.join(ICI, "textures.json")))
    if "--tout" not in sys.argv:                  # (seulement ce qui manque)
        noms = [n for n in noms if not os.path.exists(os.path.join(ICI, "..", "assets", "textures", n + ".png"))]
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(repeindre, noms))
    pl = Image.new("RGB", (5 * 260, ((len(noms) + 4) // 5) * 260))
    for i, n in enumerate(noms):
        pl.paste(Image.open(os.path.join(ICI, "..", "assets", "textures", n + ".png")), (i % 5 * 260, i // 5 * 260))
    if len(sys.argv) > 1:
        pl.save(sys.argv[1])
