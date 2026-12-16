#!/usr/bin/env python3
"""
Dessine les textures du mod (images originales, pas celles du jeu) : celles du niveau
« Les Collines Sucrées » et celles des salles du château (galerie, Tour, Arsenal...).

Chaque texture fait 64x64 et se répète sans couture. Le jeu les lit en RGBA16
(5 bits par couleur) : on évite donc les dégradés trop fins.

Usage :
    python3 outils/dessiner_textures.py            # écrit les PNG dans le mod
    python3 outils/dessiner_textures.py docs/        # + les planches d'aperçu dans docs/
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

# ---------------------------------------------------------------------------
# Le château : textures des salles du mod (galerie, salles, Tour, Arsenal...)
# ---------------------------------------------------------------------------

def voronoi(graine, nombre):
    """Cellules périodiques : (distance au centre le plus proche, à l'avant-dernier, n° de cellule)."""
    rng = np.random.default_rng(graine)
    pts = rng.random((nombre, 2)) * T
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    d = np.full((nombre, T, T), 1e9)
    for k, (px, py) in enumerate(pts):
        dx = np.abs(xs - px); dx = np.minimum(dx, T - dx)
        dy = np.abs(ys - py); dy = np.minimum(dy, T - dy)
        d[k] = np.sqrt(dx * dx + dy * dy)
    ordre = np.sort(d, axis=0)
    return ordre[0], ordre[1], np.argmin(d, axis=0)


def appareil(graine, base, joint, hauteur, largeur, variation=14, decalage=None, biseau=True):
    """Mur de pierres taillées (ou de briques) en rangées décalées."""
    n = bruit(graine, 8, 4)
    rng = np.random.default_rng(graine)
    ys, xs = np.mgrid[0:T, 0:T]
    rangee = ys // hauteur
    dec = (rangee % 2) * (decalage if decalage is not None else largeur // 2)
    u = (xs + dec) % largeur
    v = ys % hauteur
    bloc_id = rangee * 100 + ((xs + dec) % T) // largeur
    teintes = rng.normal(0, variation, (int(bloc_id.max()) + 1, 1))
    tab = teinte(base, 18, n) + teintes[bloc_id]
    if biseau:
        tab[(u == 1) | (v == 1)] += 18
        tab[(u == largeur - 2) | (v == hauteur - 2)] -= 18
    j = (u == 0) | (v == 0)
    tab[j] = teinte(joint, 8, n)[j]
    return tab


def pierre_chateau():
    """Pierre de taille claire des murs du château."""
    return image(appareil(40, (204, 194, 172), (138, 128, 112), 16, 32))


def pierre_tour():
    """Pierre bleutée de la Tour, avec un peu de mousse."""
    tab = appareil(41, (150, 156, 170), (84, 88, 98), 16, 21, variation=12, decalage=10)
    mousse = bruit(42, 4, 3)
    m = np.clip((mousse - 0.62) * 5, 0, 1)[..., None]
    tab = tab * (1 - m) + np.array([92, 128, 70.0])[None, None, :] * m
    return image(tab)


def brique():
    """Briques rouges (salle de lave)."""
    return image(appareil(43, (164, 70, 50), (190, 176, 160), 8, 16, variation=16))


def marbre():
    """Dallage de marbre en damier (crème et rose), veiné."""
    n = bruit(44, 4, 4)
    ys, xs = np.mgrid[0:T, 0:T]
    case = ((xs // 32) + (ys // 32)) % 2
    veine = np.abs(np.sin((xs * 0.25 + ys * 0.15 + 14 * n) * 0.6))
    tab = np.where(case[..., None] == 0, np.array([236, 228, 212.0]), np.array([196, 160, 158.0]))
    tab = tab - (np.clip(0.12 - veine, 0, 1) / 0.12)[..., None] * 38 + ((n - 0.5) * 22)[..., None]
    tab[(xs % 32 == 1) | (ys % 32 == 1)] += 14
    j = (xs % 32 == 0) | (ys % 32 == 0)
    tab[j] = (110, 96, 90)
    return image(tab)


def tapis():
    """Tapis royal : rouge, motifs de losanges dorés."""
    n = bruit(45, 16, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((158, 18, 34), 14, n)
    u, v = (xs % 32) - 15.5, (ys % 32) - 15.5
    los = np.abs(u) + np.abs(v)
    tab[(los > 9) & (los < 11.5)] = (214, 170, 60)
    tab[los < 3] = (230, 190, 80)
    tab[(xs + ys) % 2 == 0] *= 0.94
    return image(tab)


def boiserie():
    """Plafond de bois : lames et poutres."""
    n = bruit(46, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    fil = np.sin(ys * 0.9 + 6 * np.sin(xs * 0.4) + 10 * n)
    tab = teinte((120, 78, 44), 14, 0.5 + 0.3 * fil)
    lame = xs % 16
    tab[lame == 0] = (60, 36, 20)
    tab[lame == 1] += 14
    poutre = (xs % 64) >= 58
    tab[poutre] = teinte((82, 50, 28), 8, n)[poutre]
    return image(tab)


def planches():
    """Planches clouées (plateformes de la Tour)."""
    n = bruit(47, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    fil = np.sin(xs * 0.5 + 4 * np.sin(ys * 0.6) + 8 * n)
    tab = teinte((176, 124, 70), 16, 0.5 + 0.3 * fil)
    tab[ys % 16 == 0] = (80, 50, 26)
    tab[ys % 16 == 1] += 16
    for (cx, cy) in ((4, 8), (60, 8), (4, 24), (60, 24), (4, 40), (60, 40), (4, 56), (60, 56)):
        tab[cy - 1:cy + 1, cx - 1:cx + 1] = (60, 60, 70)
    return image(tab)


def roche_volcan():
    """Roche volcanique sombre, fissures rougeoyantes."""
    d1, d2, _ = voronoi(48, 14)
    n = bruit(49, 8, 3)
    tab = teinte((58, 46, 44), 16, n)
    fissure = np.clip(1 - (d2 - d1) / 2.5, 0, 1)[..., None]
    tab = tab * (1 - fissure) + np.array([255, 110, 30.0])[None, None, :] * fissure
    return image(tab)


def lave():
    """Lave : orange vif, croûtes sombres."""
    n = bruit(50, 4, 4)
    m = bruit(51, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    flot = 0.5 + 0.5 * np.sin((xs + ys * 0.5 + 25 * n) * 2 * math.pi / 32)
    tab = np.array([235, 70, 16.0]) * (0.7 + 0.3 * flot[..., None])
    tab[..., 1] += flot ** 3 * 120
    tab[..., 2] += flot ** 6 * 60
    croute = np.clip((m - 0.64) * 5, 0, 1)[..., None]
    tab = tab * (1 - croute) + np.array([70, 30, 20.0]) * croute
    return image(tab)


def dalles_pierre():
    """Dalles de pierre irrégulières (sols, labyrinthe, arène)."""
    d1, d2, cell = voronoi(52, 10)
    n = bruit(53, 8, 3)
    rng = np.random.default_rng(52)
    t = rng.normal(0, 10, 10)[cell]
    tab = teinte((150, 150, 158), 16, n) + t[..., None]
    joint = (d2 - d1) < 1.6
    tab[joint] = (70, 70, 76)
    return image(tab)


def haie():
    """Haie de buis taillée (murs du labyrinthe)."""
    n = bruit(54, 16, 3)
    m = bruit(55, 8, 2)
    tab = teinte((52, 112, 46), 30, 0.7 * n + 0.3 * m)
    rng = np.random.default_rng(56)
    for _ in range(90):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (120, 176, 84)
        tab[(y + 1) % T, x] = (30, 70, 28)
    return image(tab)


def sable():
    """Sable de l'arène."""
    n = bruit(57, 16, 3)
    tab = teinte((214, 186, 132), 14, n)
    rng = np.random.default_rng(58)
    for _ in range(120):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] *= rng.choice([0.85, 1.1])
    return image(tab)


def vitrail():
    """Vitrail coloré, serti de plomb (fenêtres de la Tour)."""
    d1, d2, cell = voronoi(59, 12)
    couleurs = np.array([[200, 40, 50], [40, 80, 200], [240, 190, 40], [50, 160, 80], [150, 60, 170], [40, 170, 200]], float)
    tab = couleurs[cell % len(couleurs)]
    tab = tab * (0.75 + 0.25 * bruit(60, 4, 2))[..., None]
    tab[(d2 - d1) < 1.5] = (40, 36, 40)
    return image(tab)


# ---------------------------------------------------------------------------
# La Mine de Cristal
# ---------------------------------------------------------------------------

def _fissures(d1, d2, largeur):
    return np.clip(1 - (d2 - d1) / largeur, 0, 1)[..., None]


def roche_mine():
    """Roche brune et grise des galeries, en blocs fracturés."""
    d1, d2, cell = voronoi(70, 12)
    n = bruit(71, 8, 4)
    rng = np.random.default_rng(70)
    tab = teinte((116, 98, 82), 26, n) + rng.normal(0, 9, 12)[cell][..., None]
    tab += (d1[..., None] / 12.0) * -14          # relief : les bords des blocs sont plus clairs
    f = _fissures(d1, d2, 1.8)
    return image(tab * (1 - f) + np.array([44, 36, 32.0]) * f)


def roche_sombre():
    """Roche bleu-gris des profondeurs, humide."""
    d1, d2, cell = voronoi(72, 9)
    n = bruit(73, 8, 4)
    rng = np.random.default_rng(72)
    tab = teinte((70, 74, 88), 20, n) + rng.normal(0, 7, 9)[cell][..., None]
    f = _fissures(d1, d2, 1.6)
    tab = tab * (1 - f) + np.array([26, 28, 36.0]) * f
    rng2 = np.random.default_rng(74)
    for _ in range(40):                           # reflets d'humidité
        x, y = rng2.integers(T), rng2.integers(T)
        tab[y, x] += 40
    return image(tab)


def gravier():
    """Gravier du carreau de la mine."""
    d1, d2, cell = voronoi(75, 60)
    rng = np.random.default_rng(75)
    t = rng.normal(0, 22, 60)[cell]
    n = bruit(76, 16, 2)
    tab = teinte((132, 120, 104), 10, n) + t[..., None]
    tab += (6 - np.minimum(d1, 6))[..., None] * 3
    tab[(d2 - d1) < 1.0] = (70, 62, 54)
    return image(tab)


def herbe_seche():
    """Herbe rase et sèche de montagne."""
    n = bruit(77, 16, 3)
    m = bruit(78, 4, 2)
    tab = teinte((120, 128, 60), 26, 0.6 * n + 0.4 * m)
    rng = np.random.default_rng(79)
    for _ in range(160):
        x, y = rng.integers(T), rng.integers(T)
        c = rng.choice([0, 1])
        tab[y, x] = (176, 164, 84) if c else (70, 82, 36)
        tab[(y + 1) % T, x] = tab[y, x] * 0.85
    return image(tab)


def poutre():
    """Poutre de bois brut (boisage des galeries, chevalement) : fil du bois dans la longueur."""
    n = bruit(80, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    fil = np.sin(ys * 0.5 + 2.5 * n + 0.8 * np.sin(xs * 0.4))
    tab = teinte((122, 82, 46), 14, 0.5 + 0.3 * fil + 0.3 * (bruit(97, 16, 2) - 0.5))
    tab[:, ::16] = tab[:, ::16] * 0.6             # fentes entre les madriers
    rng = np.random.default_rng(81)
    for _ in range(4):                            # noeuds du bois
        disque_periodique(tab, rng.integers(T), rng.integers(T), 2.5, (70, 44, 24))
    return image(tab)


def planches_mine():
    """Plancher de planches usées, clouées."""
    n = bruit(82, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    rng = np.random.default_rng(82)
    lame = ys // 16
    t = rng.normal(0, 12, 4)[lame]
    fil = np.sin(xs * 0.45 + 5 * np.sin(ys * 0.5) + 7 * n)
    tab = teinte((150, 108, 66), 16, 0.5 + 0.3 * fil) + t[..., None]
    tab[ys % 16 == 0] = (58, 38, 22)
    tab[ys % 16 == 1] += 12
    for k in range(4):
        for cx in (6, 38):
            x = (cx + 13 * k) % T
            tab[k * 16 + 7:k * 16 + 9, x:x + 2] = (54, 54, 60)
    return image(tab)


def rails(sens):
    """Voie ferrée : traverses de bois et deux rails d'acier (« ns » : rails selon z, « eo » : selon x)."""
    gr = gravier()
    tab = np.asarray(gr, dtype=float).copy() * 0.8
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(83, 4, 2)
    trav = (ys % 16) < 8
    tab[trav & (xs > 3) & (xs < 61)] = teinte((104, 70, 40), 14, n)[trav & (xs > 3) & (xs < 61)]
    tab[trav & ((ys % 16) == 0)] *= 1.15
    for r in (14, 48):
        tab[:, r - 2:r + 2] = (150, 150, 158)
        tab[:, r - 2] = (196, 196, 204)
        tab[:, r + 1] = (80, 80, 90)
    if sens == "eo":
        tab = np.transpose(tab, (1, 0, 2))
    return image(tab)


def tole():
    """Tôle d'acier rouillée, rivetée."""
    n = bruit(84, 8, 4)
    m = bruit(85, 4, 3)
    tab = teinte((120, 124, 128), 14, n)
    rouille = np.clip((m - 0.45) * 3, 0, 1)[..., None]
    tab = tab * (1 - rouille) + teinte((150, 76, 36), 22, n) * rouille
    ys, xs = np.mgrid[0:T, 0:T]
    tab[(xs % 32 == 0) | (ys % 32 == 0)] *= 0.6
    for cx in (4, 28, 36, 60):
        for cy in (4, 28, 36, 60):
            disque_periodique(tab, cx, cy, 1.6, (180, 180, 184))
    return image(tab)


def tole_ondulee():
    """Toit de tôle ondulée."""
    n = bruit(86, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    onde = 0.5 + 0.5 * np.sin(xs * 2 * math.pi / 8)
    tab = teinte((132, 136, 140), 10, n) * (0.7 + 0.4 * onde[..., None])
    rouille = np.clip((bruit(87, 4, 3) - 0.55) * 3, 0, 1)[..., None]
    tab = tab * (1 - rouille) + np.array([140, 74, 40.0]) * (0.7 + 0.4 * onde[..., None]) * rouille
    return image(tab)


def charbon():
    """Tas de charbon : morceaux noirs et brillants."""
    d1, d2, cell = voronoi(88, 30)
    rng = np.random.default_rng(88)
    tab = np.full((T, T, 3), 26.0) + rng.normal(0, 6, 30)[cell][..., None]
    tab += np.clip(6 - d1, 0, 6)[..., None] * 4
    reflet = (d1 < 1.5) & (rng.random(30)[cell] > 0.5)
    tab[reflet] = (120, 124, 140)
    tab[(d2 - d1) < 0.8] = (8, 8, 10)
    return image(tab)


def filon():
    """Roche traversée de filons d'or."""
    tab = np.asarray(roche_mine(), dtype=float).copy()
    n = bruit(89, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    v = np.abs(np.sin((xs + ys * 0.6) * 2 * math.pi / 64 * 2 + 5 * n))
    veine = np.clip((0.12 - v) * 12, 0, 1)[..., None]
    tab = tab * (1 - veine) + np.array([250, 200, 60.0]) * veine
    rng = np.random.default_rng(90)
    for _ in range(18):
        x, y = rng.integers(T), rng.integers(T)
        if veine[y, x, 0] > 0.3:
            tab[y, x] = (255, 250, 200)
    return image(tab)


def cristal(couleur, graine):
    """Cristal lumineux : facettes claires et sombres, éclats blancs."""
    d1, d2, cell = voronoi(graine, 7)
    rng = np.random.default_rng(graine)
    c = np.array(couleur, dtype=float)
    lum = rng.uniform(0.55, 1.15, 7)[cell]
    ys, xs = np.mgrid[0:T, 0:T]
    grad = 0.85 + 0.25 * np.sin((xs - ys) * 2 * math.pi / 64)
    tab = c[None, None, :] * (lum * grad)[..., None]
    tab += (np.clip(1 - d1 / 20, 0, 1) ** 2)[..., None] * 70      # coeur plus clair
    tab[(d2 - d1) < 1.2] = c * 0.45 + 120                          # arêtes claires
    for _ in range(10):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (255, 255, 255)
        tab[y, (x + 1) % T] = (230, 240, 255)
        tab[(y + 1) % T, x] = (230, 240, 255)
    return image(tab)


def mur_fissure():
    """Roche fendue (le mur qu'on peut faire sauter) : de grandes fissures sombres."""
    tab = np.asarray(roche_mine(), dtype=float).copy() * 1.05
    im = Image.fromarray(np.clip(tab, 0, 255).astype(np.uint8), "RGB")
    d = ImageDraw.Draw(im)
    for (pts, l) in (([(30, 0), (26, 14), (34, 26), (28, 40), (36, 52), (32, 64)], 3),
                     ([(26, 14), (12, 20), (0, 18)], 2), ([(34, 26), (50, 30), (64, 26)], 2),
                     ([(28, 40), (16, 48), (8, 62)], 2), ([(36, 52), (52, 56), (60, 64)], 2)):
        d.line(pts, fill=(18, 14, 12), width=l)
    return im


def brique_four():
    """Briques du haut fourneau, noircies par la suie."""
    tab = appareil(91, (120, 52, 40), (50, 40, 36), 8, 16, variation=12)
    suie = bruit(92, 4, 3)[..., None]
    tab = tab * (0.55 + 0.5 * suie)
    return image(tab)


def strates():
    """Paroi de la carrière : strates de terre et de roche."""
    n = bruit(93, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    couche = (ys + 6 * n * 4) % 64
    couleurs = np.array([[176, 120, 72], [150, 96, 60], [196, 150, 96], [128, 100, 84], [170, 112, 64]], float)
    k = (couche // 13).astype(int) % len(couleurs)
    tab = couleurs[k] + (n[..., None] - 0.5) * 30
    tab[(couche % 13) == 0] *= 0.75
    return image(tab)


MINE = {
    "m_roche": roche_mine,
    "m_roche_sombre": roche_sombre,
    "m_gravier": gravier,
    "m_herbe": herbe_seche,
    "m_poutre": poutre,
    "m_planches": planches_mine,
    "m_rails_ns": lambda: rails("ns"),
    "m_rails_eo": lambda: rails("eo"),
    "m_tole": tole,
    "m_tole_ondulee": tole_ondulee,
    "m_charbon": charbon,
    "m_filon": filon,
    "m_cristal_bleu": lambda: cristal((70, 150, 255), 94),
    "m_cristal_rose": lambda: cristal((250, 90, 190), 95),
    "m_cristal_vert": lambda: cristal((60, 230, 140), 96),
    "m_fissure": mur_fissure,
    "m_brique_four": brique_four,
    "m_strates": strates,
}
DOSSIER_MINE = os.path.join(RACINE, "levels", "mine")


# ---------------------------------------------------------------------------
# La Grand-Route (préfixe r_) : campagne, ferme, gorges, forêt, tour en ruine
# ---------------------------------------------------------------------------

def r_herbe():
    """Herbe grasse des prés, avec quelques fleurs."""
    n = bruit(200, 16, 3)
    m = bruit(201, 4, 2)
    tab = teinte((84, 150, 58), 26, 0.6 * n + 0.4 * m)
    rng = np.random.default_rng(202)
    for _ in range(200):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (130, 196, 86) if rng.random() < 0.5 else (50, 104, 36)
        tab[(y + 1) % T, x] = tab[y, x] * 0.85
    for _ in range(5):                                  # fleurs
        x, y = rng.integers(T), rng.integers(T)
        c = [(250, 250, 240), (250, 220, 70), (240, 120, 160)][rng.integers(3)]
        for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)):
            tab[(y + dy) % T, (x + dx) % T] = c
    return image(tab)


def r_chemin():
    """Chemin de terre battue, cailloux et ornières."""
    n = bruit(203, 8, 4)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((168, 128, 84), 18, n)
    ornieres = (np.abs(((xs + 3 * np.sin(ys * 0.2)) % 32) - 16) < 2)
    tab[ornieres] -= 16
    rng = np.random.default_rng(204)
    for _ in range(26):
        x, y = rng.integers(T), rng.integers(T)
        g = rng.integers(140, 200)
        disque_periodique(tab, x, y, 1.4 + rng.random(), (g, g - 8, g - 20))
    return image(tab)


def r_paves():
    """Pavés de pierre arrondis (cour du relais, ponts)."""
    d1, d2, cell = voronoi(205, 22)
    n = bruit(206, 8, 3)
    rng = np.random.default_rng(205)
    tab = teinte((140, 136, 128), 14, n) + rng.normal(0, 12, 22)[cell][..., None]
    tab -= (d1[..., None] / 7.0) * 10
    tab[(d2 - d1) < 1.8] = (80, 74, 66)
    return image(tab)


def r_ble():
    """Champ de blé mûr vu de près : épis dorés serrés."""
    n = bruit(207, 16, 2)
    tab = teinte((214, 172, 70), 22, n)
    rng = np.random.default_rng(208)
    for _ in range(140):
        x, y = rng.integers(T), rng.integers(T)
        for k in range(4):
            tab[(y + k) % T, x] = (240, 206, 110) if k < 2 else (170, 126, 46)
    return image(tab)


def r_chaume():
    """Toit de chaume : brins de paille en rangs."""
    n = bruit(209, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    rng = np.random.default_rng(209)
    brins = rng.random(T)[(xs + (ys // 16) * 7) % T]
    tab = teinte((176, 146, 82), 34, 0.7 * brins + 0.3 * n)
    tab -= ((ys % 16) / 16.0)[..., None] * 30     # chaque rang de paille recouvre le suivant
    tab[(ys % 16) < 1] -= 30
    return image(tab)


def r_tuiles():
    """Tuiles rouges en écailles (maisons, auberge)."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(210, 8, 3)
    tab = teinte((176, 70, 46), 18, n)
    rangee = ys // 8
    u = (xs + (rangee % 2) * 8) % 16
    v = ys % 8
    arrondi = (u - 8) ** 2 / 64.0 + (v / 8.0) ** 2
    tab[arrondi > 1.0] -= 40
    tab[v == 7] = (96, 36, 26)
    return image(tab)


def r_crepi():
    """Crépi blanc cassé des murs."""
    n = bruit(211, 16, 4)
    tab = teinte((228, 218, 196), 14, n)
    rng = np.random.default_rng(212)
    for _ in range(60):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] -= 22
    return image(tab)


def r_colombage():
    """Colombages : crépi entre des poutres sombres (cadre et croix de Saint-André)."""
    tab = np.array(r_crepi(), dtype=float)
    ys, xs = np.mgrid[0:T, 0:T]
    bois = (xs < 5) | (ys < 5) | (np.abs(xs - ys) < 3) | (np.abs(xs + ys - T) < 3)
    n = bruit(213, 4, 2)
    poutre = teinte((92, 58, 34), 10, n)
    tab[bois] = poutre[bois]
    return image(tab)


def r_grange():
    """Planches verticales peintes en rouge (grange, moulin)."""
    n = bruit(214, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    rng = np.random.default_rng(214)
    t = rng.normal(0, 10, 4)[xs // 16]
    fil = np.sin(ys * 0.4 + 5 * np.sin(xs * 0.5) + 7 * n)
    tab = teinte((166, 52, 40), 12, 0.5 + 0.25 * fil) + t[..., None]
    tab[xs % 16 == 0] = (70, 24, 20)
    tab[xs % 16 == 1] += 14
    return image(tab)


def r_bois():
    """Planches de bois brut (ponts, cabane, palissades)."""
    n = bruit(215, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    rng = np.random.default_rng(215)
    t = rng.normal(0, 12, 4)[ys // 16]
    fil = np.sin(xs * 0.45 + 5 * np.sin(ys * 0.5) + 7 * n)
    tab = teinte((146, 104, 62), 14, 0.5 + 0.3 * fil) + t[..., None]
    tab[ys % 16 == 0] = (56, 36, 20)
    tab[ys % 16 == 1] += 12
    return image(tab)


def r_ecorce():
    """Écorce des arbres géants : sillons verticaux."""
    n = bruit(216, 8, 4)
    ys, xs = np.mgrid[0:T, 0:T]
    sillon = np.abs(np.sin(xs * 0.4 + 2.2 * np.sin(ys * 0.1) + 6 * n))
    tab = teinte((110, 80, 56), 16, n) - (sillon < 0.25)[..., None] * 40
    return image(tab)


def r_feuillage():
    """Feuillage dense (couronnes des arbres, haies)."""
    d1, d2, cell = voronoi(217, 30)
    n = bruit(218, 16, 3)
    rng = np.random.default_rng(217)
    tab = teinte((56, 120, 44), 22, n) + rng.normal(0, 12, 30)[cell][..., None]
    tab -= (d1[..., None] / 6.0) * 16
    tab[(d2 - d1) < 1.2] = (26, 60, 22)
    return image(tab)


def r_champignon():
    """Chapeau de champignon rouge à pois blancs (champignons rebondissants)."""
    n = bruit(219, 8, 2)
    tab = teinte((214, 40, 40), 14, n)
    for (cx, cy, r) in ((14, 14, 7), (46, 22, 6), (30, 46, 8), (58, 54, 5), (4, 40, 4)):
        disque_periodique(tab, cx, cy, r, (248, 244, 236))
    return image(tab)


def r_pied():
    """Pied de champignon, crème."""
    n = bruit(220, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((232, 218, 188), 12, n) - (np.sin(xs * 0.6) > 0.8)[..., None] * 14
    return image(tab)


def r_falaise():
    """Falaise des gorges : strates de roche ocre et grise."""
    n = bruit(221, 8, 4)
    ys, xs = np.mgrid[0:T, 0:T]
    couche = np.sin(ys * 0.35 + 2.5 * n) * 0.5 + 0.5
    tab = teinte((150, 120, 92), 20, 0.6 * couche + 0.4 * n)
    d1, d2, _ = voronoi(222, 24)
    tab[(d2 - d1) < 1.0] -= 36
    return image(tab)


def r_pierre():
    """Vieux moellons gris moussus (tour de guet, pont de pierre, puits)."""
    tab = appareil(223, (138, 134, 124), (84, 80, 74), 16, 24, variation=14)
    m = bruit(224, 8, 3)
    mousse = (m > 0.62)[..., None]
    tab = np.where(mousse, tab * 0.55 + np.array([60, 110, 40.0]) * 0.45, tab)
    return image(tab)


def r_toile():
    """Toile des ailes du moulin, tendue sur un treillis de bois."""
    n = bruit(225, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((230, 220, 196), 12, n)
    treillis = (xs % 32 < 3) | (ys % 21 < 3)
    tab[treillis] = (110, 76, 44)
    return image(tab)


def r_foin():
    """Botte de foin."""
    n = bruit(226, 16, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    brins = np.sin(xs * 1.1 + ys * 0.3 + 9 * n) * 0.5 + 0.5
    tab = teinte((206, 176, 92), 22, 0.5 * brins + 0.5 * n)
    tab[(ys % 32) < 2] = (140, 100, 44)
    return image(tab)


def r_or():
    """Or (épis d'or, ornements)."""
    n = bruit(227, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    reflet = np.sin((xs + ys) * 0.2) * 0.5 + 0.5
    return image(teinte((236, 186, 40), 30, 0.6 * reflet + 0.4 * n))


ROUTE = {
    "r_herbe": r_herbe, "r_chemin": r_chemin, "r_paves": r_paves, "r_ble": r_ble, "r_chaume": r_chaume,
    "r_tuiles": r_tuiles, "r_crepi": r_crepi, "r_colombage": r_colombage, "r_grange": r_grange,
    "r_bois": r_bois, "r_ecorce": r_ecorce, "r_feuillage": r_feuillage, "r_champignon": r_champignon,
    "r_pied": r_pied, "r_falaise": r_falaise, "r_pierre": r_pierre, "r_toile": r_toile, "r_foin": r_foin,
    "r_or": r_or,
}
DOSSIER_ROUTE = os.path.join(RACINE, "levels", "route")


# ---------------------------------------------------------------------------
# Bourg-Champignon (le village) : préfixe v_, dossier levels/village
# ---------------------------------------------------------------------------

def _crepi_couleur(base, graine):
    n = bruit(graine, 16, 4)
    tab = teinte(base, 14, n)
    rng = np.random.default_rng(graine)
    for _ in range(50):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] -= 20
    return image(tab)


def v_ardoise():
    """Ardoises bleu-gris en écailles (mairie, clocher, beaux quartiers)."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(301, 8, 3)
    rng = np.random.default_rng(301)
    tab = teinte((84, 92, 112), 12, n)
    rangee = ys // 10
    u = (xs + (rangee % 2) * 8) % 16
    v = ys % 10
    tab += rng.normal(0, 8, (8, 4))[rangee % 8, ((xs + (rangee % 2) * 8) % T) // 16][..., None]
    tab[(u == 0) | (u == 15)] -= 26
    tab[v == 9] = (40, 44, 56)
    tab[(v == 8) & (u > 2) & (u < 13)] -= 14
    arrondi = (u - 7.5) ** 2 / 64.0 + ((v - 1) / 9.0) ** 2
    tab[(v > 6) & (arrondi > 1.0)] -= 20
    return image(tab)


def _rayures(c1, c2, graine):
    n = bruit(graine, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    clair = ((xs // 8) % 2 == 0)[..., None]
    tab = np.where(clair, teinte(c1, 10, n), teinte(c2, 10, n))
    tab -= ((ys % 16) == 15)[..., None] * 18        # les plis de la toile
    return image(tab)


def v_auvent():
    """Toile d'auvent rayée rouge et blanc (étals du marché, boutique)."""
    return _rayures((236, 232, 220), (196, 40, 44), 302)


def v_auvent_vert():
    """Toile d'auvent rayée vert et blanc."""
    return _rayures((236, 232, 220), (52, 140, 70), 303)


def v_cadran():
    """Cadran de l'horloge du clocher (image unique) : chiffres en traits, deux aiguilles."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    c = T / 2
    r = np.hypot(xs - c, ys - c)
    n = bruit(304, 8, 2)
    tab = teinte((238, 228, 200), 8, n)
    tab[r > 30] = (60, 50, 40)
    tab[(r > 27) & (r <= 30)] = (176, 140, 50)
    ang = np.arctan2(ys - c, xs - c)
    for k in range(12):
        a = k * np.pi / 6
        d = np.abs(np.angle(np.exp(1j * (ang - a))))
        tab[(r > 21) & (r < 26) & (d * r < 1.3)] = (40, 34, 30)
    for (a, l, e) in ((-np.pi / 2, 20, 1.6), (np.pi / 6, 14, 2.0)):   # 4 h : l'heure du goûter
        dx, dy = np.cos(a), np.sin(a)
        t = (xs - c) * dx + (ys - c) * dy
        perp = np.abs(-(xs - c) * dy + (ys - c) * dx)
        tab[(t > -2) & (t < l) & (perp < e)] = (30, 26, 24)
    tab[r < 2.5] = (176, 140, 50)
    return image(tab)


def v_bronze():
    """Bronze de la cloche et des engrenages."""
    n = bruit(305, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    reflet = np.sin(xs * 0.18 + 3 * n) * 0.5 + 0.5
    tab = teinte((150, 104, 46), 26, 0.6 * reflet + 0.4 * n)
    vert = (bruit(306, 8, 3) > 0.7)[..., None]
    tab = np.where(vert, tab * 0.6 + np.array([70, 130, 110.0]) * 0.4, tab)
    return image(tab)


def v_egout():
    """Briques sombres et humides des égouts."""
    tab = appareil(307, (112, 86, 70), (52, 46, 40), 8, 16, variation=10)
    m = bruit(308, 8, 3)
    tab = np.where((m > 0.6)[..., None], tab * 0.7 + np.array([40, 70, 50.0]) * 0.3, tab)
    return image(tab)


VILLAGE = {
    "v_crepi_rose": lambda: _crepi_couleur((236, 190, 186), 310),
    "v_crepi_jaune": lambda: _crepi_couleur((238, 214, 150), 311),
    "v_crepi_bleu": lambda: _crepi_couleur((176, 204, 226), 312),
    "v_crepi_vert": lambda: _crepi_couleur((190, 220, 176), 313),
    "v_ardoise": v_ardoise, "v_auvent": v_auvent, "v_auvent_vert": v_auvent_vert, "v_cadran": v_cadran,
    "v_bronze": v_bronze, "v_egout": v_egout,
}
DOSSIER_VILLAGE = os.path.join(RACINE, "levels", "village")

# ---------------------------------------------------------------------------
# La Fête Foraine (préfixe f_) et la Galerie sans fin (préfixe g_) : les tableaux de la mairie
# ---------------------------------------------------------------------------
def f_sciure():
    """Terre battue couverte de sciure (allées de la fête)."""
    n = bruit(401, 8, 3)
    tab = teinte((176, 140, 96), 18, n)
    rng = np.random.default_rng(401)
    for _ in range(220):
        x, y = rng.integers(0, T, 2)
        tab[y, x] = (226, 196, 140) if rng.random() < 0.7 else (120, 90, 60)
    return image(tab)


def f_bois_peint():
    """Planches peintes en turquoise, joints sombres (estrades, stands)."""
    n = bruit(402, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((70, 170, 170), 12, n)
    tab[ys % 16 == 0] = (30, 70, 70)
    tab[(ys % 16 == 1)] += 20
    tab[(xs % 32 == 0) & (ys % 16 > 1)] = (40, 100, 100)
    return image(tab)


def f_metal():
    """Acier peint en blanc, avec rivets (grande roue, montagnes russes)."""
    n = bruit(403, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((232, 232, 238), 8, n)
    tab[(ys % 32 < 2) | (xs % 32 < 2)] = (170, 170, 182)
    for cx in (6, 26, 38, 58):
        for cy in (6, 26, 38, 58):
            tab[(xs - cx) ** 2 + (ys - cy) ** 2 < 5] = (150, 150, 160)
    return image(tab)


def f_ampoules():
    """Une rangée d'ampoules sur fond rouge sombre (frises des attractions)."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    tab = teinte((120, 30, 40), 8, bruit(404, 8, 2))
    for cx in (8, 24, 40, 56):
        for cy in (16, 48):
            r = np.hypot(xs - cx, ys - cy)
            tab[r < 6] = (255, 236, 150)
            tab[r < 3.5] = (255, 252, 230)
    tab[(ys > 30) & (ys < 34)] = (210, 170, 60)
    return image(tab)


def f_miroir():
    """Miroir du palais des glaces : argent bleuté et reflets en biais."""
    ys, xs = np.mgrid[0:T, 0:T]
    base = 180 + 50 * np.sin((xs + ys) * np.pi / 32) ** 2
    tab = np.stack([base * 0.86, base * 0.94, base * 1.0], -1)
    tab[((xs + ys) % 64 < 5)] = (250, 252, 255)
    tab[(xs < 2) | (xs > 61)] = (160, 150, 120)
    return image(tab)


def f_rail():
    """Voie des montagnes russes vue de dessus : traverses de bois, deux rails d'acier."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((120, 84, 52), 12, bruit(405, 4, 3))
    tab[ys % 16 < 4] = (70, 48, 30)
    for r in (12, 50):
        tab[np.abs(xs - r) < 3] = (190, 190, 200)
        tab[np.abs(xs - r) == 0] = (240, 240, 250)
    return image(tab)


def f_graduation():
    """La colonne du marteau de force : bandes rouges et blanches, graduations."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = np.where(((ys // 16) % 2 == 0)[..., None], np.array([236, 230, 220.0]), np.array([200, 40, 44.0]))
    tab = tab * np.ones((T, T, 3))
    tab[(ys % 8 == 0) & (xs > 20) & (xs < 44)] = (20, 20, 20)
    tab[(ys % 16 == 0) & (xs > 10) & (xs < 54)] = (20, 20, 20)
    return image(tab)


def f_damier():
    """Damier rouge et jaune (plancher du manège)."""
    ys, xs = np.mgrid[0:T, 0:T]
    clair = (((xs // 16) + (ys // 16)) % 2 == 0)[..., None]
    n = bruit(406, 8, 2)
    return image(np.where(clair, teinte((240, 200, 70), 8, n), teinte((200, 50, 50), 8, n)))


def f_filet():
    """Le filet de sécurité du chapiteau : mailles de corde claire sur l'ombre de la piste."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((52, 40, 46), 8, bruit(407, 8, 2))
    for d in (xs + ys, xs - ys + T):
        corde = (d % 16 < 2)
        tab[corde] = (226, 214, 180)
    tab[((xs + ys) % 16 == 0) & ((xs - ys) % 16 == 0)] = (160, 130, 90)
    return image(tab)


def g_tenture():
    """Tenture rouge du musée, à motif de damas."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    tab = teinte((130, 26, 36), 8, bruit(410, 8, 2))
    u, v = (xs % 32) - 16, (ys % 32) - 16
    motif = (np.abs(u) + np.abs(v) < 11) & ~(np.abs(u) + np.abs(v) < 7)
    tab[motif] = tab[motif] * 0.6 + np.array([200, 150, 60.0]) * 0.4
    tab[(np.abs(u) < 2) & (np.abs(v) < 2)] = (190, 140, 60)
    return image(tab)


def g_parquet():
    """Parquet en point de Hongrie (sol du musée, de l'atelier)."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(411, 8, 3)
    bande = ((xs + ys) // 16 + (xs - ys) // 16 * 0) % 2
    lame = np.where(((xs // 16) % 2 == 0), (xs + ys) // 8, (xs - ys) // 8) % 4
    tab = teinte((170, 118, 70), 14, n) + (lame[..., None] * 8 - 12) + bande[..., None] * 0
    tab[((xs + ys) % 8 == 0) & ((xs // 16) % 2 == 0)] = (90, 60, 34)
    tab[((xs - ys) % 8 == 0) & ((xs // 16) % 2 == 1)] = (90, 60, 34)
    tab[xs % 16 == 0] = (90, 60, 34)
    return image(tab)


def g_dune():
    """Sable du désert, avec ses rides."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(412, 8, 3)
    rides = np.sin((ys + 4 * np.sin(xs * np.pi / 32)) * np.pi / 8)
    return image(teinte((236, 196, 128), 12, n) + rides[..., None] * 10)


def g_gres():
    """Grès en gros blocs (pyramide, obélisque, crypte)."""
    return image(appareil(413, (214, 172, 110), (150, 112, 70), 16, 32, variation=12))


def g_nuit():
    """Ciel de nuit en tourbillons, piqué d'étoiles (plateformes de la Nuit étoilée)."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    a = np.arctan2(ys - 32, xs - 32)
    r = np.hypot(xs - 32, ys - 32)
    tour = np.sin(r * 0.5 - a * 2) * 0.5 + 0.5
    tab = np.stack([30 + 50 * tour, 50 + 70 * tour, 120 + 90 * tour], -1)
    rng = np.random.default_rng(414)
    for _ in range(10):
        x, y = rng.integers(2, T - 2, 2)
        tab[y - 1:y + 2, x - 1:x + 2] = (255, 236, 140)
    return image(tab)


def g_peinture():
    """Plancher de l'atelier, constellé de taches de peinture."""
    tab = np.asarray(r_bois(), float).copy()
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    rng = np.random.default_rng(415)
    for c in ((220, 50, 50), (250, 210, 50), (50, 120, 220), (60, 170, 80), (250, 250, 250), (230, 120, 40)):
        for _ in range(2):
            cx, cy, rr = rng.uniform(0, T), rng.uniform(0, T), rng.uniform(2.5, 5)
            for dx in (-T, 0, T):
                for dy in (-T, 0, T):
                    tab[np.hypot(xs - cx - dx, ys - cy - dy) < rr] = c
    return image(tab)


def g_toile():
    """Toile de lin écrue (les grandes toiles de l'atelier)."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((238, 230, 210), 6, bruit(416, 8, 2))
    tab -= (((xs % 2) ^ (ys % 2)) * 10)[..., None]
    return image(tab)


def g_phare():
    """Bandes rouges et blanches du phare."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(417, 8, 2)
    return image(np.where(((ys // 32) % 2 == 0)[..., None], teinte((240, 238, 232), 8, n), teinte((200, 40, 44), 8, n)))


FETE = {
    "f_toile_rouge": lambda: _rayures((240, 236, 226), (204, 36, 44), 420),
    "f_toile_bleue": lambda: _rayures((250, 214, 70), (50, 90, 190), 421),
    "f_sciure": f_sciure, "f_bois_peint": f_bois_peint, "f_metal": f_metal, "f_ampoules": f_ampoules,
    "f_miroir": f_miroir, "f_rail": f_rail, "f_graduation": f_graduation, "f_damier": f_damier,
    "f_filet": f_filet,
}
DOSSIER_FETE = os.path.join(RACINE, "levels", "fete")
LABYRINTHE = {
    "g_tenture": g_tenture, "g_parquet": g_parquet, "g_dune": g_dune, "g_gres": g_gres, "g_nuit": g_nuit,
    "g_peinture": g_peinture, "g_toile": g_toile, "g_phare": g_phare,
}
DOSSIER_LABYRINTHE = os.path.join(RACINE, "levels", "labyrinthe")

# ---------------------------------------------------------------------------
# Les deux tableaux du 1er étage du château : préfixe n_, dossier levels/nuit
# (« La Nuit étoilée » et « La Mer de nuages », outils/aventure_ciel.py)
# ---------------------------------------------------------------------------

def _festons(base, clair, graine, rangs=4):
    """Nuages en festons (comme ceux du tableau) : rangées de demi-cercles, plus clairs en haut."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    n = bruit(graine, 8, 3)
    tab = teinte(base, 10, n)
    h = T / rangs
    for k in range(rangs):
        y0 = k * h
        for i in range(4):
            cx = (i * 16 + (8 if k % 2 else 0)) % T
            for dx in (-T, 0, T):
                d = np.hypot(xs - cx - dx, (ys - y0 - h) * 1.3)
                bord = (d < 10) & (d > 7.5) & (ys < y0 + h)
                tab[bord] = tab[bord] * 0.55 + np.array(clair, float) * 0.45
    return image(tab)


def n_nuage_nuit():
    """Les nuages bleu nuit du haut du tableau."""
    return _festons((40, 82, 160), (70, 120, 200), 601)


def n_nuage_bleu():
    """Les nuages bleu ciel du bas du tableau."""
    return _festons((40, 150, 220), (90, 200, 245), 602)


def n_nuage_blanc():
    """Nuage blanc, ombré de bleu (la Mer de nuages)."""
    n = bruit(603, 6, 3)
    m = bruit(604, 16, 2)
    tab = teinte((236, 242, 252), 14, 0.7 * n + 0.3 * m)
    tab[..., 0] -= (1 - n) * 26
    tab[..., 1] -= (1 - n) * 14
    return image(tab)


def n_ciel():
    """Ciel de nuit piqué d'étoiles (la voûte de la Nuit étoilée)."""
    n = bruit(605, 4, 2)
    tab = teinte((14, 24, 70), 10, n)
    rng = np.random.default_rng(606)
    for _ in range(9):
        x, y = rng.integers(2, T - 2, 2)
        tab[y, x - 1:x + 2] = (250, 236, 120)
        tab[y - 1:y + 2, x] = (250, 236, 120)
    for _ in range(14):
        x, y = rng.integers(0, T, 2)
        tab[y, x] = (200, 200, 150)
    return image(tab)


def n_etoile():
    """Or pâle et scintillant (les plateformes en étoile)."""
    n = bruit(607, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    reflet = np.sin((xs - ys) * 0.25) * 0.5 + 0.5
    tab = teinte((250, 214, 70), 26, 0.5 * reflet + 0.5 * n)
    rng = np.random.default_rng(608)
    for _ in range(6):
        x, y = rng.integers(1, T - 1, 2)
        tab[y, x] = (255, 255, 230)
    return image(tab)


def n_lune():
    """La lune : jaune pâle, avec des cratères."""
    tab = teinte((244, 236, 170), 12, bruit(609, 8, 3))
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    for (cx, cy, r) in ((14, 18, 6), (44, 12, 4), (36, 44, 7), (8, 50, 3), (56, 34, 3)):
        d = np.hypot(xs - cx, ys - cy)
        tab[d < r] *= 0.86
    return image(tab)


def n_arc():
    """L'arc-en-ciel : six bandes de couleur (dans le sens de la marche)."""
    ys, xs = np.mgrid[0:T, 0:T]
    couleurs = np.array([(228, 52, 52), (244, 150, 40), (250, 226, 60), (70, 190, 80), (60, 120, 230), (140, 80, 200)],
                        float)
    tab = couleurs[np.clip(xs * 6 // T, 0, 5)]
    return image(tab + (bruit(610, 8, 2)[..., None] - 0.5) * 14)


def n_orage():
    """Le nuage d'orage du sommet de la tour (Mer de nuages) : gris sombre, festons gris-violet."""
    return _festons((58, 58, 74), (96, 92, 118), 611)


def n_couchant():
    """Les nuages roses du couchant, qui fondent quand on reste dessus."""
    return _festons((236, 140, 120), (252, 196, 150), 612)


def n_soleil():
    """Le soleil : or et orange, avec des reflets."""
    n = bruit(613, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    reflet = np.sin((xs + ys) * 0.2) * 0.5 + 0.5
    tab = teinte((255, 176, 40), 30, 0.6 * reflet + 0.4 * n)
    return image(tab)


CIEL = {"n_nuage_nuit": n_nuage_nuit, "n_nuage_bleu": n_nuage_bleu, "n_nuage_blanc": n_nuage_blanc,
        "n_ciel": n_ciel, "n_etoile": n_etoile, "n_lune": n_lune, "n_arc": n_arc,
        "n_orage": n_orage, "n_couchant": n_couchant, "n_soleil": n_soleil}
DOSSIER_CIEL = os.path.join(RACINE, "levels", "nuit")


# --- La Cuisine et la Bibliothèque (salles de la Grande Galerie) ------------------------------

def carrelage():
    """Carrelage de cuisine : grands carreaux crème et terre cuite en damier, joints clairs."""
    n = bruit(701, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    damier = ((xs // 32) + (ys // 32)) % 2 == 0
    creme = teinte((232, 220, 192), 10, n)
    terre = teinte((178, 84, 52), 14, n)
    tab = np.where(damier[..., None], creme, terre)
    joint = (xs % 32 < 1) | (ys % 32 < 1)
    tab[joint] = (206, 200, 186)
    tab[(xs % 32 == 1) | (ys % 32 == 1)] *= 0.9
    return image(tab)


def faience():
    """Faïence blanche à petit motif bleu (murs de la cuisine)."""
    n = bruit(702, 8, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((236, 238, 242), 8, n)
    u, v = (xs % 32) - 15.5, (ys % 32) - 15.5
    los = np.abs(u) + np.abs(v)
    tab[(los < 9) & (los > 6)] = (60, 96, 170)
    tab[(np.abs(u) < 2) & (np.abs(v) < 2)] = (70, 110, 190)
    for (a, b) in ((-11, -11), (-11, 11), (11, -11), (11, 11)):
        tab[(np.abs(u - a) < 1.5) & (np.abs(v - b) < 1.5)] = (90, 130, 200)
    tab[(xs % 32 == 0) | (ys % 32 == 0)] = (170, 176, 186)
    return image(tab)


def fonte():
    """Fonte noire de la cuisinière, grenue, avec de petits rivets."""
    n = bruit(703, 16, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((52, 52, 58), 16, n)
    for (cx, cy) in ((8, 8), (40, 8), (8, 40), (40, 40)):
        disque_periodique(tab, cx, cy, 2.2, (96, 96, 104))
    tab[(ys % 32 == 31)] *= 0.7
    return image(tab)


def plaque():
    """Plaque chauffante rouge : des anneaux qui rougeoient (image posée une fois sur la plaque)."""
    ys, xs = np.mgrid[0:T, 0:T]
    d = np.sqrt((xs - 31.5) ** 2 + (ys - 31.5) ** 2)
    n = bruit(704, 8, 2)
    anneau = 0.5 + 0.5 * np.cos(d * 0.9)
    tab = teinte((214, 60, 24), 40, 0.6 * anneau + 0.4 * n)
    tab[d < 5] = (255, 170, 60)
    tab[d > 30.5] = (40, 40, 44)
    return image(tab)


def cuivre():
    """Cuivre des marmites : reflets verticaux."""
    n = bruit(705, 4, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    reflet = 0.5 + 0.5 * np.sin(xs * 2 * np.pi / 32)
    tab = teinte((190, 104, 56), 44, 0.7 * reflet + 0.3 * n)
    tab[(ys % 64) < 3] = (226, 160, 96)
    return image(tab)


def soupe():
    """Soupe de légumes qui bout (dessus des marmites)."""
    n = bruit(706, 8, 3)
    tab = teinte((214, 128, 46), 30, n)
    rng = np.random.default_rng(706)
    for _ in range(9):
        cx, cy = rng.integers(T), rng.integers(T)
        disque_periodique(tab, cx, cy, 3.5, (110, 156, 60))     # petits pois, herbes
    for _ in range(6):
        cx, cy = rng.integers(T), rng.integers(T)
        disque_periodique(tab, cx, cy, 2.5, (255, 214, 150))    # bulles
    return image(tab)


def verre():
    """Verre du bocal : bleuté, avec des reflets en biais."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(707, 4, 2)
    tab = teinte((176, 214, 226), 12, n)
    reflet = ((xs + ys) % 64)
    tab[(reflet > 6) & (reflet < 12)] = (240, 250, 255)
    tab[(reflet > 16) & (reflet < 18)] = (226, 242, 250)
    return image(tab)


def livres():
    """Rayonnage : deux rangées de dos de livres (couleurs variées, filets dorés), séparées par une planche."""
    rng = np.random.default_rng(708)
    tab = np.zeros((T, T, 3))
    ys, xs = np.mgrid[0:T, 0:T]
    couleurs = [(140, 30, 34), (34, 84, 50), (36, 56, 120), (110, 70, 36), (90, 30, 90), (160, 120, 50),
                (40, 40, 44), (176, 60, 30)]
    for rangee in range(2):
        y0 = rangee * 32
        x = 0
        while x < T:
            w = int(rng.integers(4, 9))
            w = min(w, T - x)
            haut = int(rng.integers(20, 28))
            c = np.array(couleurs[int(rng.integers(len(couleurs)))], dtype=float)
            ombre = np.linspace(0.8, 1.1, w)[None, :, None]
            tab[y0 + 28 - haut:y0 + 28, x:x + w] = c[None, None, :] * ombre
            tab[y0 + 28 - haut:y0 + 28, x + w - 1] = c * 0.55               # bord du livre
            for yb in (y0 + 28 - haut + 3, y0 + 24):                          # filets dorés
                tab[yb, x + 1:x + w - 1] = (214, 180, 80)
            tab[y0:y0 + 28 - haut, x:x + w] = (44, 26, 16)                   # le fond du rayon
            x += w
        tab[y0 + 28:y0 + 32] = (120, 76, 40)                                  # la planche
        tab[y0 + 28] = (150, 100, 56)
    return image(tab)


def parquet():
    """Parquet en lames de chêne, joints décalés."""
    n = bruit(709, 4, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    fil = np.sin(ys * 0.7 + 5 * np.sin(xs * 0.15) + 8 * n)
    tab = teinte((168, 110, 60), 16, 0.5 + 0.3 * fil)
    lame = xs // 16
    tab[(xs % 16) == 0] = (88, 54, 28)
    decal = (lame * 24) % 64
    tab[((ys + decal) % 64) == 0] = (88, 54, 28)
    rng = np.random.default_rng(709)
    teintes = rng.normal(0, 10, 4)
    tab += teintes[lame][..., None]
    return image(tab)


def pages():
    """Tranche des pages d'un gros livre : crème, fines lignes."""
    n = bruit(710, 4, 2)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((236, 226, 196), 10, n)
    tab[(ys % 4) == 0] *= 0.88
    return image(tab)


def couverture():
    """Couverture de cuir rouge d'un gros livre, avec un cadre doré."""
    n = bruit(711, 8, 3)
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((132, 30, 36), 18, n)
    cadre = ((np.abs(xs - 31.5) > 24) & (np.abs(xs - 31.5) < 27)) | ((np.abs(ys - 31.5) > 24) & (np.abs(ys - 31.5) < 27))
    dedans = (np.abs(xs - 31.5) < 27) & (np.abs(ys - 31.5) < 27)
    tab[cadre & dedans] = (214, 176, 72)
    return image(tab)


def champi():
    """Chapeau du mini-champignon : bleu vif, gros pois blancs (posé sur un petit dôme)."""
    n = bruit(712, 8, 2)
    tab = teinte((40, 96, 210), 22, n)
    for (cx, cy, r) in ((14, 14, 8), (46, 18, 6), (30, 44, 9), (56, 50, 5), (4, 40, 5)):
        disque_periodique(tab, cx, cy, r, (250, 250, 252))
    return image(tab)


def champi_pied():
    """Pied du mini-champignon : crème."""
    n = bruit(713, 8, 2)
    return image(teinte((244, 232, 200), 10, n))


CHATEAU = {
    "c_pierre": pierre_chateau,
    "c_tour": pierre_tour,
    "c_brique": brique,
    "c_marbre": marbre,
    "c_tapis": tapis,
    "c_boiserie": boiserie,
    "c_planches": planches,
    "c_roche": roche_volcan,
    "c_lave": lave,
    "c_dalles": dalles_pierre,
    "c_haie": haie,
    "c_sable": sable,
    "c_vitrail": vitrail,
    "c_carrelage": carrelage,
    "c_faience": faience,
    "c_fonte": fonte,
    "c_plaque": plaque,
    "c_cuivre": cuivre,
    "c_soupe": soupe,
    "c_verre": verre,
    "c_livres": livres,
    "c_parquet": parquet,
    "c_pages": pages,
    "c_couverture": couverture,
    "c_champi": champi,
    "c_champi_pied": champi_pied,
}
DOSSIER_CHATEAU = os.path.join(RACINE, "levels", "galerie")

# ---------------------------------------------------------------------------
# Les Deux Époques (le 4e tableau de la mairie) : préfixe e_, dossier levels/epoques
# Autrefois : des couleurs vives et neuves ; aujourd'hui : usées, fendues, envahies.
# ---------------------------------------------------------------------------
def e_pierre_neuve():
    """Pierre de taille blonde, toute neuve (la tour, le pont, autrefois)."""
    return image(appareil(500, (222, 200, 150), (170, 150, 112), 16, 32, variation=10))


def e_pierre_ruine():
    """La même pierre cent ans plus tard : grise, fendue, tachée de mousse."""
    tab = appareil(500, (150, 144, 130), (80, 76, 70), 16, 32, variation=16)
    m = bruit(501, 8, 3)
    tab = np.where((m > 0.6)[..., None], tab * 0.5 + np.array([70, 100, 50.0]) * 0.5, tab)
    d1, d2, _ = voronoi(502, 6)
    tab[(d2 - d1) < 0.8] -= 50
    return image(tab)


def e_lierre():
    """Lierre épais sur la pierre (la tour en ruine, aujourd'hui)."""
    tab = np.asarray(e_pierre_ruine(), float).copy()
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    rng = np.random.default_rng(503)
    for _ in range(70):
        cx, cy, r = rng.uniform(0, T), rng.uniform(0, T), rng.uniform(2.5, 4.5)
        c = np.array([(40, 110, 40), (60, 140, 50), (30, 90, 34)][rng.integers(3)], float)
        for dx in (-T, 0, T):
            for dy in (-T, 0, T):
                d = np.hypot(xs - cx - dx, ys - cy - dy)
                k = d < r
                tab[k] = c[None, :] * (1.1 - 0.3 * (d[k] / r))[:, None]
    return image(tab)


def e_dalles_neuves():
    """Grandes dalles claires de la place, autrefois."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(504, 8, 3)
    tab = teinte((214, 204, 178), 10, n)
    rng = np.random.default_rng(504)
    tab += rng.normal(0, 8, (2, 2))[(ys // 32), (xs // 32)][..., None]
    tab[(xs % 32 == 0) | (ys % 32 == 0)] = (150, 140, 120)
    return image(tab)


def e_dalles_fendues():
    """Les mêmes dalles, aujourd'hui : grises, fendues, de l'herbe dans les joints."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(505, 8, 3)
    tab = teinte((150, 146, 136), 12, n)
    rng = np.random.default_rng(505)
    tab += rng.normal(0, 10, (2, 2))[(ys // 32), (xs // 32)][..., None]
    joints = (xs % 32 <= 1) | (ys % 32 <= 1)
    tab[joints] = teinte((70, 120, 50), 20, bruit(506, 16, 2))[joints]
    d1, d2, _ = voronoi(507, 5)
    tab[((d2 - d1) < 0.7) & ~joints] = (70, 66, 60)
    return image(tab)


def e_herbe_fanee():
    """Herbe haute et dorée du soir (aujourd'hui)."""
    n = bruit(508, 16, 3)
    m = bruit(509, 4, 2)
    tab = teinte((150, 140, 70), 28, 0.6 * n + 0.4 * m)
    rng = np.random.default_rng(510)
    for _ in range(220):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (196, 170, 96) if rng.random() < 0.5 else (100, 96, 46)
        tab[(y + 1) % T, x] = tab[y, x] * 0.85
    return image(tab)


def e_terre_craquelee():
    """Vase séchée et craquelée (le lit de la rivière et le fond du lac, aujourd'hui)."""
    d1, d2, cell = voronoi(511, 18)
    rng = np.random.default_rng(511)
    tab = teinte((176, 150, 110), 10, bruit(512, 8, 3)) + rng.normal(0, 8, 18)[cell][..., None]
    tab[(d2 - d1) < 0.9] = (110, 90, 64)
    return image(tab)


def e_vase():
    """Fond de rivière sous l'eau, autrefois (vase verte, galets)."""
    tab = teinte((90, 100, 70), 16, bruit(513, 8, 4))
    rng = np.random.default_rng(514)
    for _ in range(20):
        x, y = rng.integers(T), rng.integers(T)
        g = int(rng.integers(110, 160))
        disque_periodique(tab, x, y, 1.5 + rng.random() * 1.5, (g, g, g - 10))
    return image(tab)


def e_potager():
    """Terre labourée en sillons (la parcelle du jardinier)."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((120, 80, 50), 14, bruit(515, 8, 3))
    sillon = np.sin(ys * np.pi / 8) * 0.5 + 0.5
    tab += (sillon[..., None] - 0.5) * 40
    return image(tab)


def e_sable():
    """Le sable doré des sabliers."""
    tab = teinte((236, 200, 110), 14, bruit(516, 16, 2))
    rng = np.random.default_rng(517)
    for _ in range(60):
        x, y = rng.integers(T), rng.integers(T)
        tab[y, x] = (255, 236, 160)
    return image(tab)


def e_verre():
    """Le verre bleuté des sabliers, avec un reflet."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((170, 210, 230), 10, bruit(518, 8, 2))
    tab[(np.abs(xs - 16) < 3)] += 50
    return image(tab)


EPOQUES = {
    "e_pierre_neuve": e_pierre_neuve, "e_pierre_ruine": e_pierre_ruine, "e_lierre": e_lierre,
    "e_dalles_neuves": e_dalles_neuves, "e_dalles_fendues": e_dalles_fendues, "e_herbe_fanee": e_herbe_fanee,
    "e_terre_craquelee": e_terre_craquelee, "e_vase": e_vase, "e_potager": e_potager, "e_sable": e_sable,
    "e_verre": e_verre,
}
DOSSIER_EPOQUES = os.path.join(RACINE, "levels", "epoques")


# ---------------------------------------------------------------------------
# Les Coulisses (le studio de cinéma) : préfixe s_, dossier levels/coulisses
# (outils/aventure_coulisses.py)
# ---------------------------------------------------------------------------
def s_plancher():
    """Le plancher des plateaux : larges lames de bois sombre, usées, avec des traces de peinture."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(701, 16, 3)
    rng = np.random.default_rng(701)
    lame = xs // 16
    tab = teinte((112, 86, 64), 12, n) + rng.normal(0, 9, 4)[lame][..., None]
    fil = bruit(702, 4, 2)
    tab += ((np.sin((ys + fil * 30) * 0.9) * 0.5 + 0.5)[..., None] - 0.5) * 10
    tab[xs % 16 == 0] = (58, 44, 34)
    tab[(ys == 40) & (lame % 2 == 0)] = (70, 54, 40)          # les bouts de lame, décalés
    tab[(ys == 8) & (lame % 2 == 1)] = (70, 54, 40)
    for _ in range(5):                                          # des gouttes de peinture
        x, y = rng.integers(T), rng.integers(T)
        disque_periodique(tab, x, y, 1.2 + rng.random(), [(220, 220, 210), (60, 120, 200), (210, 60, 50)][rng.integers(3)])
    return image(tab)


def s_tole():
    """Le bardage des hangars : tôle nervurée peinte en crème, un peu salie en bas."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(703, 8, 3)
    onde = 0.5 + 0.5 * np.cos(xs * 2 * math.pi / 16)
    tab = teinte((214, 204, 176), 8, n) * (0.82 + 0.22 * onde[..., None])
    tab[xs % 16 == 8] *= 0.8
    sale = np.clip((bruit(704, 4, 2) - 0.6) * 2, 0, 1)[..., None]
    tab = tab * (1 - 0.3 * sale)
    return image(tab)


def s_toit():
    """Le toit des hangars : tôle ondulée gris foncé."""
    ys, xs = np.mgrid[0:T, 0:T]
    onde = 0.5 + 0.5 * np.sin(xs * 2 * math.pi / 8)
    tab = teinte((92, 96, 104), 8, bruit(705, 8, 3)) * (0.75 + 0.35 * onde[..., None])
    return image(tab)


def s_asphalte():
    """Le bitume du studio, gravillonné."""
    tab = teinte((70, 70, 74), 10, bruit(706, 16, 3))
    rng = np.random.default_rng(706)
    for _ in range(260):
        x, y = rng.integers(T), rng.integers(T)
        g = int(rng.integers(40, 120))
        tab[y, x] = (g, g, g + 4)
    return image(tab)


def s_foret():
    """Un arbre de carton, peint à grands coups de pinceau : feuillage rond cerné de noir, tronc."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    tab = teinte((70, 150, 70), 18, bruit(707, 8, 3))
    rng = np.random.default_rng(707)
    for _ in range(9):                                          # les boules de feuillage
        cx, cy, r = rng.random() * T, rng.random() * T, 9 + rng.random() * 7
        dx = np.abs(xs - cx); dx = np.minimum(dx, T - dx)
        dy = np.abs(ys - cy); dy = np.minimum(dy, T - dy)
        d = np.sqrt(dx * dx + dy * dy)
        c = np.array([(60, 140, 60), (90, 170, 70), (50, 120, 56)][rng.integers(3)], float)
        tab[d < r] = c + (dy[d < r, None] - r) * -1.2
        tab[(d >= r) & (d < r + 1.3)] = (24, 50, 30)
    for x0 in (14, 46):                                         # les troncs
        m = (np.abs(xs - x0) < 3)
        tab[m] = (120, 80, 46)
        tab[np.abs(np.abs(xs - x0) - 3) < 0.8] = (40, 26, 16)
    return image(tab)


def s_envers():
    """L'envers d'un décor : contreplaqué brut, tasseaux, une flèche et un numéro à la craie."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(708, 4, 3)
    tab = teinte((196, 170, 128), 10, n)
    tab += ((np.sin((xs + bruit(709, 4, 2) * 40) * 0.6) * 0.5 + 0.5)[..., None] - 0.5) * 12
    for (a, b) in ((0, 6), (32, 38)):                           # les tasseaux
        tab[(ys >= a) & (ys < b)] = teinte((150, 112, 70), 8, n)[(ys >= a) & (ys < b)]
        tab[ys == b] = (90, 66, 40)
    tab[(xs < 5)] = teinte((150, 112, 70), 8, n)[xs < 5]
    tab[xs == 5] = (90, 66, 40)
    # « ↑ » à la craie
    tab[(np.abs(xs - 22) < 1) & (ys > 12) & (ys < 28)] = (240, 240, 236)
    tab[(np.abs((xs - 22) - (ys - 13)) < 1) & (xs >= 22) & (xs < 27)] = (240, 240, 236)
    tab[(np.abs((22 - xs) - (ys - 13)) < 1) & (xs <= 22) & (xs > 17)] = (240, 240, 236)
    return image(tab)


def s_falaise():
    """Une falaise peinte : couches ocre et brunes, contours sombres, coups de pinceau."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(710, 8, 3)
    onde = ys + 6 * np.sin(xs * 2 * math.pi / 64) + 5 * (n - 0.5) * 2
    couche = (onde // 16).astype(int) % 4
    couleurs = np.array([(196, 140, 84), (170, 110, 66), (210, 160, 100), (150, 96, 60)], float)
    tab = couleurs[couche] + (n[..., None] - 0.5) * 20
    tab[(onde % 16) < 1.5] = (80, 50, 30)
    d1, d2, _ = voronoi(711, 6)
    tab[(d2 - d1) < 0.8] = (110, 70, 40)
    return image(tab)


def s_ciel():
    """La toile du fond : un ciel bleu peint, des nuages ronds cernés de blanc crème."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    tab = teinte((92, 150, 220), 10, bruit(712, 4, 2))
    for (cx, cy, r) in ((14, 18, 8), (24, 16, 10), (34, 20, 7), (46, 48, 9), (56, 46, 7)):
        dx = np.abs(xs - cx); dx = np.minimum(dx, T - dx)
        dy = np.abs(ys - cy); dy = np.minimum(dy, T - dy)
        d = np.sqrt(dx * dx + dy * dy)
        tab[d < r] = (244, 246, 250)
        tab[(d < r) & (ys > cy + r * 0.3)] = (206, 218, 240)
    return image(tab)


def s_mousse():
    """La montagne en mousse : gris bleuté, peinte à la brosse, quelques trous dans la mousse."""
    n = bruit(713, 8, 4)
    m = bruit(714, 32, 2)
    tab = teinte((150, 146, 150), 24, 0.6 * n + 0.4 * m)
    ys, xs = np.mgrid[0:T, 0:T]
    tab += ((np.sin((xs + ys * 0.6) * 0.8 + n * 6) * 0.5 + 0.5)[..., None] - 0.5) * 16
    rng = np.random.default_rng(714)
    for _ in range(30):
        x, y = rng.integers(T), rng.integers(T)
        disque_periodique(tab, x, y, 0.9, (96, 92, 98))
    return image(tab)


def s_clap():
    """Le clap : bandes noires et blanches en biais."""
    ys, xs = np.mgrid[0:T, 0:T]
    bande = ((xs + ys) // 16) % 2
    tab = np.where(bande[..., None] == 0, np.array([236, 236, 230.0]), np.array([28, 28, 30.0]))
    tab = tab + (bruit(715, 8, 2)[..., None] - 0.5) * 10
    return image(tab)


def s_grille():
    """Le caillebotis des passerelles et des cintres : acier sombre en losanges."""
    ys, xs = np.mgrid[0:T, 0:T]
    tab = teinte((70, 74, 80), 8, bruit(716, 8, 2))
    a, b = (xs + ys) % 16, (xs - ys) % 16
    tab[(a < 2) | (b < 2)] = (140, 146, 154)
    tab[(xs % 32 < 2) | (ys % 32 < 2)] = (110, 116, 124)
    return image(tab)


def s_chateau():
    """Les pierres peintes du château de façade : grosses pierres claires, contour noir épais."""
    tab = appareil(717, (226, 214, 196), (40, 34, 30), 16, 32, variation=10)
    ys, xs = np.mgrid[0:T, 0:T]
    dec = ((ys // 16) % 2) * 16
    u, v = (xs + dec) % 32, ys % 16
    tab[(u <= 1) | (v <= 1)] = (40, 34, 30)
    tab[(u == 3) & (v > 3) & (v < 13)] += 30
    return image(tab)


def s_marque():
    """Une marque de tournage : un rond de lumière, et une croix de ruban rouge au milieu."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    d = np.sqrt((xs - 32) ** 2 + (ys - 32) ** 2)
    tab = np.zeros((T, T, 3)) + np.array([90, 84, 60.0])
    tab[d < 30] = (250, 236, 150)
    tab[d < 24] = (255, 248, 190)
    croix = ((np.abs(xs - ys) < 4) | (np.abs(xs + ys - T) < 4)) & (d < 20)
    tab[croix] = (214, 30, 36)
    return image(tab)


def s_caisse():
    """Une caisse de matériel : planches, cadre et croisillon, un pochoir."""
    ys, xs = np.mgrid[0:T, 0:T]
    n = bruit(718, 8, 3)
    tab = teinte((176, 130, 80), 12, n)
    tab[ys % 16 == 0] = (110, 76, 44)
    cadre = (xs < 6) | (xs > 57) | (ys < 6) | (ys > 57)
    diag = (np.abs(xs - ys) < 4) & ~cadre
    tab[cadre | diag] = teinte((136, 96, 56), 8, n)[cadre | diag]
    tab[(xs == 6) | (xs == 57) | (ys == 6) | (ys == 57)] = (80, 54, 30)
    return image(tab)


def s_affiche():
    """L'affiche du théâtre : les masques de la comédie et de la tragédie sur un fond rouge."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    tab = teinte((170, 30, 40), 8, bruit(719, 4, 2))
    tab[(xs < 3) | (xs > 61) | (ys < 3) | (ys > 61)] = (230, 190, 70)
    for (cx, coul, sens) in ((22, (250, 244, 220), 1), (42, (210, 200, 230), -1)):
        d = ((xs - cx) / 10) ** 2 + ((ys - 30) / 13) ** 2
        tab[d < 1] = coul
        for ox in (-4, 4):                                      # les yeux
            tab[((xs - cx - ox) ** 2 + (ys - 26) ** 2) < 4] = (30, 20, 20)
        bouche = (np.abs(ys - (37 - sens * 0.12 * (xs - cx) ** 2)) < 1.4) & (np.abs(xs - cx) < 6)
        tab[bouche] = (30, 20, 20)
    return image(tab)


def s_projecteur():
    """La face d'un projecteur : une lentille de verre qui brille, cerclée de noir."""
    ys, xs = np.mgrid[0:T, 0:T] + 0.5
    d = np.sqrt((xs - 32) ** 2 + (ys - 32) ** 2)
    tab = np.zeros((T, T, 3)) + np.array([36, 36, 40.0])
    tab[d < 28] = (255, 244, 200)
    tab[(d < 28) & (np.abs((d % 8) - 4) < 0.8)] = (230, 214, 160)
    tab[d < 10] = (255, 255, 240)
    return image(tab)


def s_velours():
    """Le velours rouge des rideaux et des fauteuils du théâtre : plis verticaux, reflets."""
    ys, xs = np.mgrid[0:T, 0:T]
    pli = 0.5 + 0.5 * np.sin(xs * 2 * math.pi / 16 + 0.6 * np.sin(ys * 2 * math.pi / 64))
    tab = teinte((150, 24, 36), 10, bruit(720, 8, 2)) * (0.65 + 0.5 * pli[..., None])
    return image(tab)


COULISSES = {
    "s_plancher": s_plancher, "s_tole": s_tole, "s_toit": s_toit, "s_asphalte": s_asphalte, "s_foret": s_foret,
    "s_envers": s_envers, "s_falaise": s_falaise, "s_ciel": s_ciel, "s_mousse": s_mousse, "s_clap": s_clap,
    "s_grille": s_grille, "s_chateau": s_chateau, "s_marque": s_marque, "s_caisse": s_caisse,
    "s_affiche": s_affiche, "s_projecteur": s_projecteur, "s_velours": s_velours,
}
DOSSIER_COULISSES = os.path.join(RACINE, "levels", "coulisses")

# Textures copiées dans le dossier d'un acteur (les plateformes mobiles en ont besoin).
ACTEURS = {"gaufrette_mobile": ["gaufrette", "genoise"], "plateau_tour": ["c_planches", "c_tour"],
           "cage_mine": ["m_tole", "m_poutre"], "wagonnet": ["m_tole", "m_charbon"],
           "roue_poulie": ["m_poutre", "m_tole"], "mur_fissure": ["m_fissure"],
           "wagon_fou": ["m_tole", "m_poutre", "m_cristal_rose", "m_charbon"]}


def planche(images, chemin):
    """Planche d'aperçu : chaque texture répétée 2 x 2, agrandie, avec son nom."""
    cote = 2 * T * 2
    img = Image.new("RGB", (4 * (cote + 8), ((len(images) + 3) // 4) * (cote + 22)), "white")
    d = ImageDraw.Draw(img)
    for i, (nom, im) in enumerate(images.items()):
        tuile = Image.new("RGB", (2 * T, 2 * T))
        for k in range(4):
            tuile.paste(im, ((k % 2) * T, (k // 2) * T))
        x, y = (i % 4) * (cote + 8), (i // 4) * (cote + 22)
        img.paste(tuile.resize((cote, cote), Image.NEAREST), (x + 4, y + 4))
        d.text((x + 4, y + cote + 6), nom, fill="black")
    img.save(chemin)


def main():
    images = {}
    for (jeu, dossier) in ((TEXTURES, DOSSIER), (CHATEAU, DOSSIER_CHATEAU), (MINE, DOSSIER_MINE), (ROUTE, DOSSIER_ROUTE),
                          (VILLAGE, DOSSIER_VILLAGE), (FETE, DOSSIER_FETE), (LABYRINTHE, DOSSIER_LABYRINTHE),
                          (CIEL, DOSSIER_CIEL), (EPOQUES, DOSSIER_EPOQUES),
                          (COULISSES, DOSSIER_COULISSES)):
        os.makedirs(dossier, exist_ok=True)
        for nom, f in jeu.items():
            im = f()
            assert im.size == (T, T)
            im.save(os.path.join(dossier, "%s.rgba16.png" % nom))
            images[nom] = im
    for acteur, noms in ACTEURS.items():
        d = os.path.join(RACINE, "actors", acteur)
        os.makedirs(d, exist_ok=True)
        for nom in noms:
            images[nom].save(os.path.join(d, "%s.rgba16.png" % nom))
    print("%d textures écrites (bonbons : levels/bonbons, château : levels/galerie)" % len(images))
    if len(sys.argv) > 1:   # dossier des planches d'aperçu
        planche({n: images[n] for n in TEXTURES}, os.path.join(sys.argv[1], "textures_bonbons.png"))
        planche({n: images[n] for n in CHATEAU}, os.path.join(sys.argv[1], "textures_chateau.png"))
        planche({n: images[n] for n in MINE}, os.path.join(sys.argv[1], "textures_mine.png"))
        planche({n: images[n] for n in ROUTE}, os.path.join(sys.argv[1], "textures_route.png"))
        planche({n: images[n] for n in VILLAGE}, os.path.join(sys.argv[1], "textures_village.png"))
        planche({n: images[n] for n in FETE}, os.path.join(sys.argv[1], "textures_fete.png"))
        planche({n: images[n] for n in LABYRINTHE}, os.path.join(sys.argv[1], "textures_labyrinthe.png"))
        planche({n: images[n] for n in CIEL}, os.path.join(sys.argv[1], "textures_ciel.png"))
        planche({n: images[n] for n in EPOQUES}, os.path.join(sys.argv[1], "textures_epoques.png"))
        planche({n: images[n] for n in COULISSES}, os.path.join(sys.argv[1], "textures_coulisses.png"))


if __name__ == "__main__":
    main()
