#!/usr/bin/env python3
"""
Dessine les textures du niveau « Les Collines Sucrées » (images originales, pas celles du jeu).

Chaque texture fait 64x64 et se répète sans couture. Le jeu les lit en RGBA16
(5 bits par couleur) : on évite donc les dégradés trop fins.

Usage :
    python3 outils/dessiner_textures.py            # écrit les PNG dans le mod
    python3 outils/dessiner_textures.py planche.png  # + une planche d'aperçu
"""

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "chateau-secret")
DOSSIER = os.path.join(RACINE, "levels", "bonbons")
T = 64


# ---------------------------------------------------------------------------
# Outils
# ---------------------------------------------------------------------------

def bruit(graine, cellules=8, octaves=3):
    """Bruit de valeur périodique (se répète tous les 64 pixels), entre 0 et 1."""
    rng = np.random.default_rng(graine)
    total = np.zeros((T, T))
    amp, somme = 1.0, 0.0
    for o in range(octaves):
        n = cellules * (2 ** o)
        grille = rng.random((n, n))
        ys, xs = np.mgrid[0:T, 0:T] * (n / T)
        x0, y0 = np.floor(xs).astype(int), np.floor(ys).astype(int)
        fx, fy = xs - x0, ys - y0
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        x1, y1 = (x0 + 1) % n, (y0 + 1) % n
        x0, y0 = x0 % n, y0 % n
        v = (grille[y0, x0] * (1 - fx) * (1 - fy) + grille[y0, x1] * fx * (1 - fy)
             + grille[y1, x0] * (1 - fx) * fy + grille[y1, x1] * fx * fy)
        total += amp * v
        somme += amp
        amp *= 0.5
    return total / somme


def teinte(base, variation, champ):
    """Image (T, T, 3) : couleur de base modulée par un champ entre 0 et 1."""
    b = np.array(base, dtype=float)
    return b[None, None, :] + (champ[..., None] - 0.5) * 2 * variation


def image(tab):
    return Image.fromarray(np.clip(tab, 0, 255).astype(np.uint8), "RGB")


def disque_periodique(tab, cx, cy, r, couleur, douceur=1.0):
    """Dessine un disque qui « passe de l'autre côté » sur les bords (texture répétée)."""
    ys, xs = np.mgrid[0:T, 0:T]
    dx = (xs - cx + T / 2) % T - T / 2
    dy = (ys - cy + T / 2) % T - T / 2
    d = np.sqrt(dx * dx + dy * dy)
    a = np.clip((r - d) / douceur, 0, 1)[..., None]
    tab[:] = tab * (1 - a) + np.array(couleur, dtype=float)[None, None, :] * a
    return d


def vermicelles(tab, graine, nombre, couleurs):
    """Petits bâtonnets de sucre colorés (3 à 4 pixels de long)."""
    rng = np.random.default_rng(graine)
    for _ in range(nombre):
        cx, cy = rng.random() * T, rng.random() * T
        ang = rng.random() * math.pi
        c = couleurs[rng.integers(len(couleurs))]
        for k in np.linspace(-1.6, 1.6, 7):
            x = int(round(cx + k * math.cos(ang))) % T
            y = int(round(cy + k * math.sin(ang))) % T
            tab[y, x] = c
            tab[(y + 1) % T, x] = np.array(c) * 0.75


# ---------------------------------------------------------------------------
# Les textures
# ---------------------------------------------------------------------------

def biscuit():
    """Biscuit doré avec pépites de chocolat."""
    n = bruit(1, 8, 4)
    tab = teinte((214, 158, 86), 34, n)
    rng = np.random.default_rng(11)
    for _ in range(40):                       # petits trous de cuisson
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = tab[y, x] * 0.78
    for (cx, cy, r) in ((12, 14, 4.2), (44, 9, 3.4), (30, 34, 4.6), (55, 45, 3.8), (10, 52, 3.6), (38, 58, 3.0)):
        disque_periodique(tab, cx, cy, r, (70, 38, 20))
        disque_periodique(tab, cx - 1.2, cy - 1.2, r * 0.35, (120, 72, 44))
    return image(tab)


def chocolat():
    """Tablette de chocolat au lait : 2 x 2 carrés en relief."""
    n = bruit(2, 4, 2)
    tab = teinte((108, 62, 36), 8, n)
    ys, xs = np.mgrid[0:T, 0:T]
    u, v = xs % 32, ys % 32
    clair = (u < 3) | (v < 3)
    sombre = (u > 28) | (v > 28)
    tab[clair] += 34
    tab[sombre] -= 34
    rainure = (u == 31) | (v == 31)
    tab[rainure] = (48, 24, 12)
    reflet = (u > 5) & (u < 12) & (v > 5) & (v < 8)
    tab[reflet] += 22
    return image(tab)


def glacage_rose():
    """Glaçage rose parsemé de vermicelles."""
    n = bruit(3, 4, 3)
    tab = teinte((246, 146, 186), 16, n)
    vermicelles(tab, 31, 26, [(255, 255, 255), (255, 230, 70), (90, 200, 255), (120, 230, 120), (190, 110, 255)])
    return image(tab)


def creme():
    """Crème chantilly (dessus des gâteaux, sommets « enneigés »)."""
    n = bruit(4, 6, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    vagues = 0.5 + 0.5 * np.sin((xs + 6 * np.sin(ys * 2 * math.pi / 32)) * 2 * math.pi / 16)
    tab = teinte((248, 238, 220), 18, 0.6 * n + 0.4 * vagues)
    return image(tab)


def sucre_orge():
    """Rayures de sucre d'orge, rouge et blanc, en diagonale."""
    ys, xs = np.mgrid[0:T, 0:T]
    p = (xs + ys) % 32
    tab = np.zeros((T, T, 3))
    rouge = p < 14
    tab[rouge] = (220, 30, 48)
    tab[~rouge] = (250, 246, 240)
    bord = (p == 13) | (p == 31)
    tab[bord] = tab[bord] * 0.82
    ombre = 0.88 + 0.12 * np.sin(xs * 2 * math.pi / 64)
    return image(tab * ombre[..., None])


def gelee(couleur, graine):
    """Bonbon gélifié : couleur vive, reflet et grains de sucre."""
    n = bruit(graine, 4, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte(couleur, 14, n)
    u, v = xs % 32, ys % 32
    reflet = np.exp(-(((u - 10) ** 2) + ((v - 9) ** 2)) / 18.0)
    tab += reflet[..., None] * 90
    bord = np.minimum(np.minimum(u, 31 - u), np.minimum(v, 31 - v))
    tab -= np.clip(3 - bord, 0, 3)[..., None] * 16
    rng = np.random.default_rng(graine + 100)
    for _ in range(36):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (255, 255, 255)
    return image(tab)


def gaufrette():
    """Gaufrette : quadrillage en losanges."""
    n = bruit(5, 8, 2)
    tab = teinte((232, 196, 128), 12, n)
    ys, xs = np.mgrid[0:T, 0:T]
    a, b = (xs + ys) % 16, (xs - ys) % 16
    creux = (a < 2) | (b < 2)
    tab[creux] = tab[creux] * 0.7
    haut = (a == 2) | (b == 2)
    tab[haut] = np.minimum(tab[haut] * 1.15, 255)
    return image(tab)


def caramel():
    """Caramel brûlant (sol qui brûle) : volutes dorées."""
    n = bruit(6, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    vol = np.sin((xs + 10 * np.sin(ys * 2 * math.pi / 64) + 8 * n) * 2 * math.pi / 32)
    tab = teinte((214, 120, 30), 30, 0.5 + 0.5 * vol)
    tab += (np.clip(vol - 0.85, 0, 1) * 300)[..., None] * np.array([1.0, 0.9, 0.5])[None, None, :]
    return image(tab)


def chocolat_chaud():
    """Chocolat chaud (le lac où l'on nage)."""
    n = bruit(7, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    ond = np.sin((ys + 5 * np.sin(xs * 2 * math.pi / 32) + 6 * n) * 2 * math.pi / 16)
    tab = teinte((96, 54, 30), 14, 0.5 + 0.5 * ond)
    tab += (np.clip(ond - 0.8, 0, 1) * 140)[..., None]
    return image(tab)


def genoise():
    """Tranche de gâteau : génoise, confiture, génoise, crème."""
    n = bruit(8, 8, 3)
    tab = teinte((240, 204, 118), 22, n)
    ys = np.mgrid[0:T, 0:T][0]
    confiture = (ys >= 26) & (ys < 33)
    tab[confiture] = teinte((200, 30, 60), 20, n)[confiture]
    cr = ys >= 57
    tab[cr] = teinte((252, 244, 230), 6, n)[cr]
    rng = np.random.default_rng(81)
    for _ in range(60):                       # alvéoles de la génoise
        x, y = rng.integers(T), rng.integers(T)
        if not (confiture[y, x] or cr[y, x]):
            tab[y, x] = tab[y, x] * 0.8
    return image(tab)


def barbe_a_papa():
    """Barbe à papa (nuages, feuillage des arbres)."""
    n = bruit(9, 8, 4)
    m = bruit(19, 4, 2)
    rose = np.array((250, 170, 215), dtype=float)
    bleu = np.array((175, 210, 250), dtype=float)
    melange = np.clip((m - 0.35) * 3, 0, 1)[..., None]
    tab = rose * (1 - melange) + bleu * melange
    tab += ((n - 0.5) * 60)[..., None]
    return image(tab)


def pate_amande():
    """Pâte d'amande verte (le « gazon » des collines) avec grains de sucre."""
    n = bruit(10, 8, 3)
    tab = teinte((132, 206, 120), 22, n)
    rng = np.random.default_rng(110)
    for _ in range(50):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (226, 250, 210)
    return image(tab)


def sucette():
    """Sucette en spirale (image unique, non répétée)."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    dx, dy = xs - T / 2, ys - T / 2
    r = np.sqrt(dx * dx + dy * dy)
    a = np.arctan2(dy, dx)
    s = (a / (2 * math.pi) * 4 + r / 7) % 1.0
    tab = np.zeros((T, T, 3))
    tab[s < 0.5] = (240, 40, 120)
    tab[s >= 0.5] = (255, 240, 250)
    tab *= (1.0 - np.clip(r - 28, 0, 4)[..., None] * 0.08)
    return image(tab)


def cerise():
    """Cerise confite : rouge brillant."""
    n = bruit(13, 4, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((200, 16, 30), 16, n)
    reflet = np.exp(-(((xs % 32 - 11) ** 2) + ((ys % 32 - 10) ** 2)) / 20.0)
    tab += reflet[..., None] * np.array([110.0, 90.0, 90.0])[None, None, :]
    return image(tab)


def reglisse():
    """Réglisse noire (rampes, poutres)."""
    n = bruit(12, 4, 2)
    tab = teinte((34, 30, 40), 8, n)
    ys = np.mgrid[0:T, 0:T][0]
    tab[(ys % 16) < 2] += 34
    return image(tab)


TEXTURES = {
    "biscuit": biscuit,
    "chocolat": chocolat,
    "glacage_rose": glacage_rose,
    "creme": creme,
    "sucre_orge": sucre_orge,
    "gelee_verte": lambda: gelee((60, 200, 80), 20),
    "gelee_violette": lambda: gelee((150, 60, 210), 21),
    "gelee_orange": lambda: gelee((250, 130, 30), 22),
    "gaufrette": gaufrette,
    "caramel": caramel,
    "chocolat_chaud": chocolat_chaud,
    "genoise": genoise,
    "barbe_a_papa": barbe_a_papa,
    "pate_amande": pate_amande,
    "sucette": sucette,
    "reglisse": reglisse,
    "cerise": cerise,
}

# Textures copiées dans le dossier d'un acteur (les plateformes mobiles en ont besoin).
ACTEURS = {"gaufrette_mobile": ["gaufrette", "genoise"]}


def main():
    os.makedirs(DOSSIER, exist_ok=True)
    images = {}
    for nom, f in TEXTURES.items():
        im = f()
        assert im.size == (T, T)
        im.save(os.path.join(DOSSIER, "%s.rgba16.png" % nom))
        images[nom] = im
    for acteur, noms in ACTEURS.items():
        d = os.path.join(RACINE, "actors", acteur)
        os.makedirs(d, exist_ok=True)
        for nom in noms:
            images[nom].save(os.path.join(d, "%s.rgba16.png" % nom))
    print("%d textures écrites dans %s" % (len(images), os.path.normpath(DOSSIER)))
    if len(sys.argv) > 1:
        # Planche : chaque texture répétée 2 x 2, agrandie, avec son nom.
        cote = 2 * T * 2
        planche = Image.new("RGB", (4 * (cote + 8), ((len(images) + 3) // 4) * (cote + 22)), "white")
        d = ImageDraw.Draw(planche)
        for i, (nom, im) in enumerate(images.items()):
            tuile = Image.new("RGB", (2 * T, 2 * T))
            for k in range(4):
                tuile.paste(im, ((k % 2) * T, (k // 2) * T))
            x, y = (i % 4) * (cote + 8), (i // 4) * (cote + 22)
            planche.paste(tuile.resize((cote, cote), Image.NEAREST), (x + 4, y + 4))
            d.text((x + 4, y + cote + 6), nom, fill="black")
        planche.save(sys.argv[1])


if __name__ == "__main__":
    main()
