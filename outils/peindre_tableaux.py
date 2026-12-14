#!/usr/bin/env python3
"""Peint les tableaux de la Grande Galerie (Îles du ciel, Glacier, Collines Sucrées, Mine de Cristal).

Chaque tableau est peint en 512 x 512 (formes simples + coups de pinceau), réduit en 128 x 128,
puis découpé en 4 carreaux de 64 x 64 (tableau_<nom>_0 à _3 : haut-gauche, haut-droite,
bas-gauche, bas-droite) que le générateur pose sur 4 morceaux du cadre.

Usage : python3 outils/peindre_tableaux.py [dossier_apercu]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "chateau-secret")
DOSSIER = os.path.join(RACINE, "levels", "galerie")
G = 512          # taille de travail
F = 128          # taille finale


def degrade(haut, bas):
    """Ciel : dégradé vertical de la couleur du haut à celle du bas."""
    t = np.linspace(0, 1, G)[:, None, None]
    a, b = np.array(haut, float), np.array(bas, float)
    tab = (a * (1 - t) + b * t) * np.ones((1, G, 1))
    return Image.fromarray(tab.astype(np.uint8), "RGB")


def nuage(d, cx, cy, l, couleur=(255, 255, 255), ombre=(205, 215, 235)):
    r = l // 4
    for (dx, dy, k) in ((-1.3, 0.3, 0.8), (-0.5, -0.2, 1.0), (0.4, -0.35, 1.15), (1.3, 0.25, 0.85)):
        x, y, rr = cx + dx * r, cy + dy * r + 6, r * k
        d.ellipse([x - rr, y - rr * 0.8, x + rr, y + rr * 0.8], fill=ombre)
    for (dx, dy, k) in ((-1.3, 0.3, 0.8), (-0.5, -0.2, 1.0), (0.4, -0.35, 1.15), (1.3, 0.25, 0.85)):
        x, y, rr = cx + dx * r, cy + dy * r, r * k
        d.ellipse([x - rr, y - rr * 0.8, x + rr, y + rr * 0.75], fill=couleur)


def etoile(im, cx, cy, r, couleur=(255, 222, 60), bord=(200, 140, 20)):
    # halo doux (calque flouté), puis l'étoile et ses yeux
    halo = Image.new("L", im.size, 0)
    ImageDraw.Draw(halo).ellipse([cx - r * 1.5, cy - r * 1.5, cx + r * 1.5, cy + r * 1.5], fill=170)
    halo = halo.filter(ImageFilter.GaussianBlur(r * 0.45))
    im.paste(Image.new("RGB", im.size, (255, 250, 210)), (0, 0), halo)
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d.polygon(pts, fill=bord)
    pts2 = [(cx + (x - cx) * 0.82, cy + (y - cy) * 0.82) for (x, y) in pts]
    d.polygon(pts2, fill=couleur)
    d.ellipse([cx - r * 0.12 - 6, cy - r * 0.15, cx - r * 0.12 + 2, cy + r * 0.05], fill=(40, 30, 10))
    d.ellipse([cx + r * 0.12 - 2, cy - r * 0.15, cx + r * 0.12 + 6, cy + r * 0.05], fill=(40, 30, 10))


def ile_flottante(d, cx, cy, l, h, herbe=(90, 185, 70), terre=(140, 95, 55), roche=(105, 75, 50)):
    # dessous en pointe (terre puis roche)
    d.polygon([(cx - l / 2, cy), (cx + l / 2, cy), (cx + l * 0.18, cy + h * 0.7), (cx, cy + h),
               (cx - l * 0.22, cy + h * 0.65)], fill=terre)
    d.polygon([(cx - l * 0.1, cy + h * 0.3), (cx + l * 0.3, cy + 4), (cx + l * 0.18, cy + h * 0.7), (cx, cy + h)],
              fill=roche)
    # herbe avec un liseré clair
    d.ellipse([cx - l / 2 - 4, cy - h * 0.18, cx + l / 2 + 4, cy + h * 0.18], fill=herbe)
    clair = tuple(min(255, c + 45) for c in herbe)
    d.ellipse([cx - l / 2 + 10, cy - h * 0.16, cx + l / 2 - 20, cy + h * 0.02], fill=clair)


def coups_de_pinceau(im, graine, nombre=2600, longueur=10, force=0.55):
    """Recouvre l'image de petits traits orientés qui reprennent sa couleur (effet peinture)."""
    rnd = random.Random(graine)
    src = im.copy()
    px = src.load()
    d = ImageDraw.Draw(im)
    for _ in range(nombre):
        x, y = rnd.randrange(G), rnd.randrange(G)
        r, g, b = px[x, y]
        v = rnd.randint(-14, 14)
        c = (max(0, min(255, r + v)), max(0, min(255, g + v)), max(0, min(255, b + v)))
        a = rnd.uniform(-0.6, 0.6) + (math.pi / 2 if rnd.random() < 0.3 else 0)
        l = rnd.uniform(0.5, 1.0) * longueur
        dx, dy = math.cos(a) * l, math.sin(a) * l
        d.line([(x - dx, y - dy), (x + dx, y + dy)], fill=c, width=rnd.choice((3, 4, 5)))
    return Image.blend(src, im, force)


def finir(im, graine):
    im = coups_de_pinceau(im, graine)
    im = im.filter(ImageFilter.SMOOTH)
    petit = im.resize((F, F), Image.LANCZOS)
    # léger vernis : vignettage doux
    tab = np.asarray(petit, float)
    y, x = np.mgrid[0:F, 0:F]
    r = np.hypot(x - F / 2 + 0.5, y - F / 2 + 0.5) / (F / 2)
    tab *= (1 - 0.18 * np.clip(r - 0.55, 0, 1) ** 1.5)[:, :, None]
    return Image.fromarray(np.clip(tab, 0, 255).astype(np.uint8), "RGB")


def iles():
    im = degrade((70, 140, 230), (190, 225, 255))
    d = ImageDraw.Draw(im)
    # soleil
    for k, c in ((70, (255, 245, 200)), (50, (255, 235, 150)), (36, (255, 225, 110))):
        d.ellipse([400 - k, 90 - k, 400 + k, 90 + k], fill=c)
    # mer de nuages en bas
    for i in range(9):
        nuage(d, -20 + i * 70, 470 + (i % 2) * 14, 150)
    d.rectangle([0, 480, G, G], fill=(255, 255, 255))
    nuage(d, 110, 160, 120)
    nuage(d, 300, 330, 90)
    # îles : petite à gauche, grande au centre, petite à droite, et deux îlots qui montent
    # en escalier vers l'étoile (le sommet de l'archipel, comme dans le niveau)
    ile_flottante(d, 90, 300, 130, 110)
    ile_flottante(d, 430, 250, 120, 100)
    ile_flottante(d, 255, 380, 300, 170)
    ile_flottante(d, 300, 255, 120, 90)
    ile_flottante(d, 245, 175, 80, 65)
    # blocs dorés (l'escalier secret) entre la petite île de gauche et la grande
    for (x, y) in ((150, 250), (185, 225), (215, 200)):
        d.rectangle([x - 11, y - 11, x + 11, y + 11], fill=(235, 190, 60), outline=(170, 120, 30), width=3)
    # ponts de planches
    d.line([(150, 305), (190, 340)], fill=(150, 100, 50), width=8)
    d.line([(320, 360), (330, 270)], fill=(150, 100, 50), width=7)
    # arbres
    for (x, y) in ((140, 360), (370, 355), (80, 290), (450, 240), (300, 245)):
        d.rectangle([x - 4, y - 18, x + 4, y + 4], fill=(110, 70, 40))
        d.ellipse([x - 20, y - 50, x + 20, y - 12], fill=(55, 140, 60))
        d.ellipse([x - 12, y - 46, x + 8, y - 26], fill=(95, 180, 80))
    etoile(im, 245, 95, 46)
    return finir(im, 1)


def glacier():
    im = degrade((25, 35, 90), (120, 160, 215))
    d = ImageDraw.Draw(im)
    rnd = random.Random(7)
    # aurore
    aurore = Image.new("L", im.size, 0)
    da = ImageDraw.Draw(aurore)
    for k in range(5):
        pts = [(x, 90 + k * 16 + 28 * math.sin(x / 70.0 + k * 0.6)) for x in range(-10, G + 20, 12)]
        da.line(pts, fill=200 - k * 30, width=14)
    aurore = aurore.filter(ImageFilter.GaussianBlur(6))
    im.paste(Image.new("RGB", im.size, (110, 240, 180)), (0, 0), aurore)
    d = ImageDraw.Draw(im)
    for _ in range(80):
        x, y = rnd.randrange(G), rnd.randrange(200)
        d.ellipse([x - 1, y - 1, x + 2, y + 2], fill=(240, 240, 255))
    # montagnes lointaines puis proches
    d.polygon([(0, 330), (90, 200), (160, 280), (260, 150), (360, 270), (440, 190), (512, 260), (512, 400), (0, 400)],
              fill=(130, 150, 195))
    for (sx, sy) in ((90, 200), (260, 150), (440, 190)):
        d.polygon([(sx - 28, sy + 40), (sx, sy), (sx + 28, sy + 40), (sx + 10, sy + 32), (sx - 6, sy + 44)],
                  fill=(245, 250, 255))
    d.polygon([(0, 380), (120, 270), (210, 360), (330, 260), (512, 390), (512, 420), (0, 420)], fill=(90, 115, 170))
    # lac gelé
    d.rectangle([0, 400, G, G], fill=(170, 215, 245))
    for i in range(7):
        y = 415 + i * 14
        d.line([(rnd.randrange(0, 200), y), (rnd.randrange(300, 512), y + rnd.randint(-4, 4))],
               fill=(215, 240, 255), width=2)
    # piliers de glace
    for (x, h) in ((70, 170), (160, 110), (380, 150), (460, 210)):
        d.polygon([(x - 26, 430), (x - 18, 430 - h), (x + 4, 430 - h - 22), (x + 24, 430 - h + 6), (x + 28, 430)],
                  fill=(150, 210, 245))
        d.polygon([(x - 18, 430 - h), (x + 4, 430 - h - 22), (x + 2, 430)], fill=(210, 240, 255))
    # rive enneigée
    d.ellipse([-80, 440, 300, 560], fill=(240, 245, 255))
    d.ellipse([260, 460, 620, 580], fill=(225, 235, 250))
    # pingouin
    d.ellipse([300, 420, 336, 470], fill=(30, 30, 45))
    d.ellipse([307, 432, 329, 468], fill=(245, 245, 245))
    d.ellipse([306, 404, 330, 428], fill=(30, 30, 45))
    d.polygon([(318, 416), (330, 418), (318, 422)], fill=(250, 170, 40))
    etoile(im, 256, 250, 44)
    return finir(im, 2)


def bonbons():
    im = degrade((255, 160, 205), (255, 225, 190))
    d = ImageDraw.Draw(im)
    nuage(d, 90, 110, 130, couleur=(255, 240, 250), ombre=(245, 200, 230))
    nuage(d, 410, 80, 110, couleur=(255, 240, 250), ombre=(245, 200, 230))
    # collines de glaçage
    d.ellipse([-150, 300, 260, 640], fill=(140, 90, 60))
    d.ellipse([-150, 290, 260, 600], fill=(250, 150, 190))
    d.ellipse([230, 320, 680, 680], fill=(140, 90, 60))
    d.ellipse([230, 310, 680, 640], fill=(160, 220, 140))
    rnd = random.Random(5)
    for _ in range(60):   # vermicelles
        x, y = rnd.randrange(G), rnd.randrange(330, G)
        a = rnd.uniform(0, math.pi)
        c = rnd.choice([(255, 255, 255), (255, 230, 70), (90, 200, 255), (190, 110, 255), (255, 90, 90)])
        d.line([(x, y), (x + 9 * math.cos(a), y + 9 * math.sin(a))], fill=c, width=4)
    # gâteau à étages au centre
    for (y0, y1, l, couleur, nappe) in ((330, 420, 230, (235, 190, 120), (120, 70, 40)),
                                         (260, 330, 170, (240, 200, 140), (250, 140, 185)),
                                         (205, 260, 110, (245, 210, 150), (255, 250, 250))):
        d.rectangle([256 - l / 2, y0, 256 + l / 2, y1], fill=couleur)
        d.rectangle([256 - l / 2, y0, 256 + l / 2, y0 + 16], fill=nappe)
        for i in range(int(l // 22)):
            x = 256 - l / 2 + 11 + i * 22
            d.ellipse([x - 8, y0 + 8, x + 8, y0 + 28], fill=nappe)
    d.ellipse([240, 175, 272, 207], fill=(210, 20, 40))      # cerise
    d.ellipse([247, 181, 256, 190], fill=(255, 140, 150))
    d.line([(256, 178), (268, 150)], fill=(90, 140, 50), width=3)
    # sucettes
    for (x, y, r, c1, c2) in ((70, 270, 42, (255, 80, 120), (255, 255, 255)), (450, 290, 38, (90, 190, 255), (255, 255, 255))):
        d.rectangle([x - 4, y, x + 4, y + 150], fill=(250, 250, 250))
        d.ellipse([x - r, y - r, x + r, y + r], fill=c1)
        for k in range(1, 4):
            rr = r * k / 4
            d.arc([x - rr, y - rr, x + rr, y + rr], k * 70, k * 70 + 220, fill=c2, width=5)
    # gaufrette volante
    d.rectangle([370, 175, 450, 195], fill=(230, 180, 100))
    for i in range(5):
        d.line([(374 + i * 18, 177), (374 + i * 18, 193)], fill=(190, 130, 60), width=2)
    etoile(im, 140, 170, 38)
    return finir(im, 3)


def mine():
    """La Mine de Cristal : montagne au crépuscule, chevalement, entrée de mine, wagonnet de cristaux."""
    im = degrade((70, 90, 150), (240, 170, 110))
    d = ImageDraw.Draw(im)
    nuage(d, 110, 90, 120, couleur=(250, 210, 190), ombre=(220, 160, 150))
    # montagnes
    d.polygon([(-40, 360), (130, 120), (250, 250), (360, 90), (560, 360)], fill=(110, 100, 110))
    d.polygon([(360, 90), (330, 150), (365, 140), (395, 160)], fill=(235, 235, 245))   # neige au sommet
    d.polygon([(130, 120), (110, 160), (135, 150), (155, 170)], fill=(235, 235, 245))
    d.polygon([(-40, 520), (-40, 330), (200, 280), (420, 300), (560, 340), (560, 520)], fill=(126, 104, 82))
    # entrée de la mine : trou sombre et boisage
    d.rectangle([300, 300, 400, 400], fill=(20, 16, 14))
    d.rectangle([292, 292, 408, 306], fill=(130, 86, 46))
    d.rectangle([292, 300, 306, 404], fill=(130, 86, 46))
    d.rectangle([394, 300, 408, 404], fill=(130, 86, 46))
    for (x, y, c) in ((330, 350, (90, 170, 255)), (360, 370, (250, 100, 200)), (345, 385, (80, 230, 150))):
        d.polygon([(x, y - 14), (x + 7, y), (x, y + 8), (x - 7, y)], fill=c)        # cristaux qui luisent
    # chevalement (tour en bois en treillis) à gauche
    for (x0, x1) in ((60, 92), (180, 148)):
        d.line([(x0, 420), (x1, 170)], fill=(90, 58, 30), width=7)
    for y in range(190, 420, 40):
        t = (y - 170) / 250
        xa, xb = 92 - 32 * t, 148 + 32 * t
        d.line([(xa, y), (xb, y)], fill=(90, 58, 30), width=4)
        d.line([(xa, y), (xb, y + 40)], fill=(110, 72, 38), width=2)
    d.ellipse([92, 140, 148, 196], outline=(60, 60, 70), width=6)                        # roue de la poulie
    d.line([(120, 140), (120, 196)], fill=(60, 60, 70), width=3)
    d.line([(92, 168), (148, 168)], fill=(60, 60, 70), width=3)
    # rails et wagonnet de cristaux au premier plan
    d.polygon([(150, 512), (230, 430), (260, 430), (230, 512)], fill=(96, 70, 50))
    d.line([(165, 512), (238, 430)], fill=(190, 190, 200), width=4)
    d.line([(215, 512), (254, 430)], fill=(190, 190, 200), width=4)
    d.polygon([(250, 430), (430, 430), (410, 500), (270, 500)], fill=(120, 120, 128))
    d.rectangle([250, 422, 430, 434], fill=(80, 80, 90))
    for (x, c) in ((290, (90, 170, 255)), (330, (250, 100, 200)), (370, (80, 230, 150)), (405, (90, 170, 255))):
        d.polygon([(x, 380), (x + 16, 425), (x - 16, 425)], fill=c)
        d.line([(x, 386), (x - 6, 420)], fill=(255, 255, 255), width=2)
    for x in (285, 395):
        d.ellipse([x - 16, 488, x + 16, 520], fill=(50, 50, 56))
    etoile(im, 420, 200, 40)
    return finir(im, 7)


def verger():
    """Le Verger Volant (tableau de l'auberge de la Grand-Route) : îles-pommiers dans le ciel."""
    im = degrade((110, 170, 240), (250, 225, 190))
    d = ImageDraw.Draw(im)
    for i in range(9):
        nuage(d, -20 + i * 70, 480 + (i % 2) * 12, 140)
    d.rectangle([0, 490, G, G], fill=(255, 255, 255))
    nuage(d, 380, 130, 110)
    nuage(d, 90, 230, 80)
    # îles en escalier vers le grand pommier
    ile_flottante(d, 120, 400, 170, 120)
    ile_flottante(d, 300, 330, 130, 100)
    ile_flottante(d, 420, 250, 110, 90)
    ile_flottante(d, 250, 190, 120, 95)
    # feuilles-plateformes entre les îles
    for (x, y) in ((205, 365), (365, 290), (335, 215)):
        d.ellipse([x - 22, y - 8, x + 22, y + 8], fill=(70, 150, 60), outline=(40, 100, 40))
    # pommiers (pommes rouges et dorées)
    rnd = random.Random(11)
    for (x, y, h) in ((110, 395, 60), (300, 325, 55), (420, 245, 50), (250, 185, 120)):
        d.rectangle([x - 5, y - h, x + 5, y], fill=(110, 70, 40))
        r = 30 if h < 100 else 48
        d.ellipse([x - r, y - h - r, x + r, y - h + r // 2], fill=(55, 140, 60))
        d.ellipse([x - r // 2, y - h - r + 6, x + r // 3, y - h], fill=(95, 180, 80))
        for _ in range(5):
            ax, ay = x + rnd.randint(-r + 8, r - 8), y - h + rnd.randint(-r + 10, 6)
            c = (235, 190, 50) if rnd.random() < 0.4 else (220, 50, 40)
            d.ellipse([ax - 5, ay - 5, ax + 5, ay + 5], fill=c)
    # un Fly Guy
    d.ellipse([150, 120, 178, 150], fill=(200, 40, 50))
    d.ellipse([157, 128, 171, 142], fill=(250, 250, 250))
    d.line([(164, 120), (164, 108)], fill=(90, 90, 90), width=2)
    d.line([(150, 108), (178, 108)], fill=(230, 200, 60), width=3)
    etoile(im, 250, 70, 40)
    return finir(im, 13)


# ---------------------------------------------------------------------------
# Les tableaux de la mairie de Bourg-Champignon et ceux de la Galerie sans fin
# ---------------------------------------------------------------------------
def chateau_mur(d, x0, x1, y0, y1, c=(236, 228, 214), ombre=(200, 190, 176)):
    d.rectangle([x0, y0, x1, y1], fill=c)
    d.rectangle([x1 - (x1 - x0) // 6, y0, x1, y1], fill=ombre)


def toit_pointu(d, cx, y, l, h, c=(200, 60, 55)):
    d.polygon([(cx - l // 2, y), (cx + l // 2, y), (cx, y - h)], fill=c)
    d.line([(cx, y - h), (cx + l // 2, y)], fill=(150, 40, 40), width=3)


def chateau():
    """Le château de Peach, vu depuis la pelouse, un jour de beau temps."""
    im = degrade((80, 150, 235), (200, 230, 255))
    d = ImageDraw.Draw(im)
    nuage(d, 90, 90, 110)
    nuage(d, 420, 140, 90)
    # collines et pelouse, le chemin qui monte vers la porte
    d.ellipse([-200, 330, 300, 700], fill=(90, 170, 70))
    d.ellipse([220, 340, 720, 720], fill=(80, 160, 65))
    d.rectangle([0, 440, G, G], fill=(95, 180, 75))
    d.polygon([(230, 440), (282, 440), (330, G), (180, G)], fill=(225, 205, 150))
    # les tours d'angle, le corps du château, le donjon
    for (x, h) in ((95, 190), (417, 190)):
        chateau_mur(d, x - 38, x + 38, 440 - h, 440)
        toit_pointu(d, x, 440 - h, 96, 90)
    chateau_mur(d, 120, 392, 250, 440)
    for x in range(124, 392, 34):                      # créneaux
        d.rectangle([x, 236, x + 18, 252], fill=(236, 228, 214))
    chateau_mur(d, 196, 316, 150, 252)
    toit_pointu(d, 256, 152, 150, 92)
    for (x, h) in ((176, 110), (336, 110)):
        chateau_mur(d, x - 22, x + 22, 250 - h, 252)
        toit_pointu(d, x, 250 - h, 58, 60)
    d.line([(256, 60), (256, 30)], fill=(90, 90, 90), width=3)
    d.polygon([(256, 30), (290, 38), (256, 46)], fill=(230, 60, 160))
    # le vitrail de Peach au-dessus de la porte, la porte, les fenêtres
    d.ellipse([232, 168, 280, 216], fill=(250, 200, 220), outline=(200, 150, 60), width=4)
    d.ellipse([246, 180, 266, 204], fill=(240, 160, 190))
    d.rectangle([236, 370, 276, 440], fill=(120, 70, 40))
    d.pieslice([236, 350, 276, 390], 180, 360, fill=(120, 70, 40))
    for (x, y) in ((150, 300), (350, 300), (95, 330), (417, 330), (176, 190), (336, 190), (205, 300), (300, 300)):
        d.rectangle([x - 7, y - 14, x + 7, y + 14], fill=(60, 70, 120))
    # le pont-levis et les douves
    d.rectangle([0, 444, G, 462], fill=(90, 140, 220))
    d.rectangle([228, 440, 284, 466], fill=(150, 100, 60))
    return finir(im, 21)


def fete():
    """La Fête Foraine au crépuscule : grande roue illuminée, chapiteau rayé, manège."""
    im = degrade((60, 40, 110), (250, 150, 110))
    d = ImageDraw.Draw(im)
    rnd = random.Random(23)
    for _ in range(40):
        x, y = rnd.randint(0, G), rnd.randint(0, 200)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 250, 220))
    d.rectangle([0, 430, G, G], fill=(120, 90, 60))
    # la grande roue à gauche
    cx, cy, r = 150, 250, 120
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(240, 240, 245), width=6)
    for k in range(12):
        a = 2 * math.pi * k / 12
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        d.line([(cx, cy), (x, y)], fill=(230, 230, 240), width=3)
        d.rectangle([x - 13, y + 2, x + 13, y + 22], fill=((230, 70, 70), (70, 130, 230), (250, 200, 60))[k % 3])
        d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(255, 240, 150))
    d.line([(cx, cy), (cx - 70, 430)], fill=(220, 220, 230), width=8)
    d.line([(cx, cy), (cx + 70, 430)], fill=(220, 220, 230), width=8)
    # le chapiteau rayé à droite
    for k in range(8):
        x0 = 300 + k * 24
        d.polygon([(x0, 430), (x0 + 24, 430), (390, 230)], fill=(220, 50, 50) if k % 2 == 0 else (245, 240, 230))
    d.line([(390, 230), (390, 200)], fill=(90, 70, 50), width=4)
    d.polygon([(390, 200), (420, 208), (390, 216)], fill=(250, 210, 60))
    # le manège au centre : toit, chevaux
    d.polygon([(220, 380), (300, 380), (260, 330)], fill=(70, 130, 230))
    d.rectangle([222, 380, 298, 392], fill=(250, 210, 60))
    for k, x in enumerate((232, 252, 272, 290)):
        d.line([(x, 392), (x, 430)], fill=(220, 190, 80), width=2)
        d.ellipse([x - 8, 405 + (k % 2) * 8, x + 8, 415 + (k % 2) * 8], fill=(250, 250, 250))
    # guirlandes d'ampoules
    for x in range(0, G, 16):
        y = 440 + 10 * math.sin(x / 40)
        d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(255, 230, 120))
    etoile(im, cx, cy - r - 40, 28)
    return finir(im, 23)


def cadre_dessin(d, x0, y0, x1, y1, fond, bord=(200, 160, 50)):
    d.rectangle([x0 - 8, y0 - 8, x1 + 8, y1 + 8], fill=bord)
    d.rectangle([x0, y0, x1, y1], fill=fond)


def labyrinthe():
    """La Galerie sans fin : des tableaux dans des tableaux, jusqu'à l'infini (mise en abyme)."""
    im = degrade((120, 30, 40), (60, 15, 25))
    d = ImageDraw.Draw(im)
    couleurs = [(70, 140, 220), (235, 200, 110), (220, 235, 250), (40, 40, 110), (230, 150, 70)]
    x0, y0, x1, y1 = 40, 40, 472, 472
    for k in range(9):
        cadre_dessin(d, x0, y0, x1, y1, couleurs[k % 5], bord=(210, 170, 60) if k % 2 == 0 else (160, 110, 40))
        # un petit tableau de côté, à chaque étage
        if x1 - x0 > 120:
            w = (x1 - x0) // 5
            cadre_dessin(d, x0 + 14, y1 - w - 14, x0 + 14 + w, y1 - 14, couleurs[(k + 2) % 5])
            cadre_dessin(d, x1 - w - 14, y0 + 14, x1 - 14, y0 + 14 + w, couleurs[(k + 3) % 5])
        m = (x1 - x0) // 7
        x0, y0, x1, y1 = x0 + m, y0 + m, x1 - m, y1 - m
        if x1 - x0 < 20:
            break
    etoile(im, 256, 256, 26)
    return finir(im, 25)


def l_vestibule():
    """Le Vestibule du musée : colonnes, tapis rouge, tableaux aux murs."""
    im = degrade((150, 30, 40), (90, 20, 30))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 512), (512, 512), (330, 300), (182, 300)], fill=(225, 215, 200))
    d.polygon([(200, 512), (312, 512), (276, 300), (236, 300)], fill=(190, 30, 40))
    for x in (60, 452):
        d.rectangle([x - 22, 60, x + 22, 470], fill=(235, 230, 220))
        d.rectangle([x - 32, 40, x + 32, 62], fill=(215, 205, 190))
    for (x, c) in ((150, (70, 140, 220)), (256, (235, 200, 110)), (362, (220, 235, 250))):
        cadre_dessin(d, x - 38, 150, x + 38, 240, c)
    d.rectangle([0, 0, G, 30], fill=(200, 170, 70))
    return finir(im, 31)


def l_marine():
    """La Marine : la mer, une île, le phare rayé."""
    im = degrade((110, 170, 235), (225, 235, 250))
    d = ImageDraw.Draw(im)
    nuage(d, 120, 100, 100)
    d.rectangle([0, 300, G, G], fill=(40, 110, 190))
    for y in range(310, G, 18):
        for x in range((y * 7) % 40, G, 60):
            d.arc([x, y, x + 30, y + 10], 200, 340, fill=(200, 230, 250), width=2)
    d.ellipse([220, 270, 470, 340], fill=(230, 210, 150))
    for k in range(6):
        c = (220, 50, 50) if k % 2 == 0 else (245, 245, 245)
        d.rectangle([330 - 18 + k, 120 + k * 28, 330 + 18 - k, 148 + k * 28], fill=c)
    d.rectangle([316, 96, 344, 120], fill=(255, 230, 120))
    d.polygon([(310, 96), (350, 96), (330, 72)], fill=(60, 60, 70))
    d.polygon([(330, 108), (512, 60), (512, 150)], fill=(255, 245, 190))
    # un voilier
    d.polygon([(80, 330), (160, 330), (145, 350), (95, 350)], fill=(130, 80, 50))
    d.polygon([(120, 325), (120, 230), (165, 325)], fill=(250, 250, 250))
    return finir(im, 32)


def l_dunes():
    """Les Dunes : soleil, pyramide, obélisque."""
    im = degrade((240, 170, 80), (255, 230, 170))
    d = ImageDraw.Draw(im)
    d.ellipse([360, 60, 460, 160], fill=(255, 250, 210))
    d.ellipse([-100, 330, 300, 620], fill=(225, 175, 95))
    d.ellipse([200, 350, 700, 640], fill=(235, 190, 110))
    d.polygon([(130, 390), (370, 390), (250, 200)], fill=(215, 170, 95))
    d.polygon([(250, 200), (370, 390), (300, 390)], fill=(180, 135, 75))
    d.rectangle([420, 230, 440, 400], fill=(200, 160, 100))
    d.polygon([(420, 230), (440, 230), (430, 210)], fill=(200, 160, 100))
    for (x, y) in ((80, 420), (470, 440)):
        d.rectangle([x - 6, y - 50, x + 6, y], fill=(70, 140, 70))
        d.rectangle([x - 22, y - 38, x - 6, y - 32], fill=(70, 140, 70))
        d.rectangle([x - 22, y - 52, x - 16, y - 32], fill=(70, 140, 70))
    return finir(im, 33)


def l_cimes():
    """Les Cimes : montagnes enneigées, sapins, ciel froid."""
    im = degrade((90, 130, 200), (215, 230, 250))
    d = ImageDraw.Draw(im)
    for (cx, w, h, c) in ((140, 300, 330, (130, 140, 170)), (360, 360, 380, (110, 120, 155)), (250, 260, 250, (150, 160, 190))):
        d.polygon([(cx - w // 2, 470), (cx + w // 2, 470), (cx, 470 - h)], fill=c)
        d.polygon([(cx - w // 7, 470 - h + h // 3), (cx + w // 7, 470 - h + h // 3), (cx, 470 - h)], fill=(250, 252, 255))
    d.rectangle([0, 450, G, G], fill=(240, 245, 252))
    for x in range(20, G, 70):
        d.polygon([(x - 20, 470), (x + 20, 470), (x, 410)], fill=(40, 100, 70))
    rnd = random.Random(34)
    for _ in range(60):
        x, y = rnd.randint(0, G), rnd.randint(0, G)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 255, 255))
    return finir(im, 34)


def l_nuit():
    """La Nuit étoilée : un ciel de tourbillons, une lune, un cyprès."""
    im = degrade((15, 25, 80), (50, 80, 150))
    d = ImageDraw.Draw(im)
    for (cx, cy, r) in ((180, 170, 90), (340, 230, 60), (90, 300, 50)):
        for k in range(5):
            rr = max(6, r - k * 15)
            d.arc([cx - rr, cy - rr, cx + rr, cy + rr], 20 * k, 20 * k + 280, fill=(120 + k * 20, 160 + k * 15, 230), width=6)
    for (x, y) in ((60, 80), (420, 90), (300, 120), (460, 330), (250, 330), (130, 420)):
        d.ellipse([x - 14, y - 14, x + 14, y + 14], fill=(250, 230, 120))
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 250, 210))
    d.ellipse([400, 30, 480, 110], fill=(255, 230, 110))
    d.ellipse([420, 30, 490, 100], fill=(15, 25, 80))
    d.polygon([(40, 512), (110, 512), (75, 200)], fill=(20, 40, 30))
    d.rectangle([0, 460, G, G], fill=(25, 35, 70))
    return finir(im, 35)


def l_atelier():
    """L'Atelier du peintre : chevalet, palette, pinceaux géants, taches de couleur."""
    im = degrade((200, 170, 130), (150, 110, 75))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 400, G, G], fill=(130, 90, 55))
    for y in range(400, G, 22):
        d.line([(0, y), (G, y)], fill=(105, 70, 40), width=2)
    d.line([(200, 420), (250, 90)], fill=(110, 70, 40), width=10)
    d.line([(330, 420), (270, 90)], fill=(110, 70, 40), width=10)
    cadre_dessin(d, 170, 140, 350, 300, (245, 242, 230))
    d.ellipse([210, 180, 260, 230], fill=(220, 60, 60))
    d.ellipse([260, 210, 320, 270], fill=(60, 120, 220))
    d.ellipse([60, 360, 190, 440], fill=(225, 190, 130))
    for k, c in enumerate(((220, 50, 50), (250, 210, 50), (50, 140, 220), (60, 170, 80), (250, 250, 250))):
        d.ellipse([80 + k * 20, 378, 94 + k * 20, 392], fill=c)
    d.line([(380, 450), (480, 300)], fill=(180, 130, 70), width=12)
    d.polygon([(470, 300), (495, 280), (500, 310)], fill=(220, 50, 50))
    return finir(im, 36)


def l_chef():
    """Le Chef-d'œuvre : un cadre d'or où brille une grande étoile."""
    im = degrade((60, 20, 60), (180, 120, 40))
    d = ImageDraw.Draw(im)
    for k in range(14):
        a = 2 * math.pi * k / 14
        d.polygon([(256, 256), (256 + 400 * math.cos(a), 256 + 400 * math.sin(a)),
                   (256 + 400 * math.cos(a + 0.18), 256 + 400 * math.sin(a + 0.18))], fill=(240, 200, 90))
    etoile(im, 256, 256, 150)
    return finir(im, 37)


def l_crypte():
    """La Crypte : un tombeau sous le sable, à la lueur des torches."""
    im = degrade((30, 20, 15), (90, 60, 35))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 380, G, G], fill=(120, 90, 55))
    d.rectangle([150, 280, 362, 400], fill=(200, 160, 90))
    d.rectangle([160, 260, 352, 290], fill=(220, 180, 100))
    for x in (60, 452):
        d.rectangle([x - 6, 180, x + 6, 260], fill=(90, 60, 30))
        d.ellipse([x - 22, 140, x + 22, 190], fill=(255, 170, 60))
        d.ellipse([x - 12, 155, x + 12, 185], fill=(255, 230, 140))
    etoile(im, 256, 190, 40)
    return finir(im, 38)


def l_mairie():
    """La mairie de Bourg-Champignon (le tableau qui ramène au village)."""
    im = degrade((90, 160, 235), (210, 235, 255))
    d = ImageDraw.Draw(im)
    nuage(d, 400, 100, 90)
    d.rectangle([0, 430, G, G], fill=(160, 150, 140))
    d.rectangle([110, 220, 400, 430], fill=(240, 238, 232))
    d.polygon([(90, 222), (420, 222), (256, 130)], fill=(70, 80, 110))
    d.rectangle([230, 340, 282, 430], fill=(130, 80, 45))
    for x in (150, 200, 312, 362):
        d.rectangle([x - 12, 260, x + 12, 300], fill=(70, 90, 140))
    d.rectangle([160, 320, 352, 330], fill=(210, 200, 190))
    d.rectangle([440, 90, 490, 430], fill=(150, 150, 160))
    d.ellipse([445, 110, 485, 150], fill=(240, 230, 200))
    d.line([(256, 130), (256, 90)], fill=(80, 80, 80), width=3)
    d.polygon([(256, 90), (290, 98), (256, 106)], fill=(220, 50, 50))
    return finir(im, 39)


def village():
    """Bourg-Champignon vu du lac : les remparts, les maisons colorées, le clocher, le moulin à eau
    (le tableau du Salon des Voyageurs, au château, qui ramène à la mairie du village)."""
    im = degrade((95, 165, 240), (215, 238, 255))
    d = ImageDraw.Draw(im)
    nuage(d, 110, 80, 100)
    nuage(d, 390, 120, 80)
    # les collines, puis le lac au premier plan
    d.ellipse([-220, 250, 320, 560], fill=(100, 175, 80))
    d.ellipse([200, 240, 760, 560], fill=(85, 160, 70))
    # les remparts et la porte
    d.rectangle([20, 300, 492, 400], fill=(205, 195, 175))
    for x in range(24, 492, 30):
        d.rectangle([x, 288, x + 16, 302], fill=(205, 195, 175))
    d.rectangle([20, 380, 492, 400], fill=(175, 165, 148))
    # les maisons (crépi rose, jaune, bleu, vert ; toits d'ardoise et de tuiles)
    maisons = ((60, 250, (235, 170, 170), (80, 90, 120)), (120, 240, (240, 215, 130), (190, 80, 60)),
               (300, 245, (160, 190, 230), (80, 90, 120)), (360, 235, (170, 215, 160), (190, 80, 60)),
               (420, 250, (240, 215, 130), (80, 90, 120)))
    for (x, y, mur, toit) in maisons:
        d.rectangle([x - 26, y, x + 26, 300], fill=mur)
        d.polygon([(x - 34, y + 2), (x + 34, y + 2), (x, y - 34)], fill=toit)
        d.rectangle([x - 8, y + 18, x + 8, y + 34], fill=(70, 90, 140))
    # le clocher (et son cadran), la mairie
    d.rectangle([210, 110, 262, 300], fill=(225, 215, 195))
    d.rectangle([250, 110, 262, 300], fill=(195, 185, 165))
    d.polygon([(200, 112), (272, 112), (236, 30)], fill=(80, 90, 120))
    d.ellipse([220, 140, 252, 172], fill=(250, 245, 230), outline=(120, 100, 60), width=3)
    d.line([(236, 156), (236, 144)], fill=(40, 40, 40), width=2)
    d.line([(236, 156), (246, 156)], fill=(40, 40, 40), width=2)
    d.line([(236, 30), (236, 10)], fill=(90, 90, 90), width=2)
    d.polygon([(236, 10), (262, 16), (236, 22)], fill=(220, 50, 50))
    # le lac, le moulin à eau et sa roue
    d.rectangle([0, 400, G, G], fill=(70, 130, 210))
    for y in range(415, G, 22):
        d.line([(30 + (y * 7) % 60, y), (120 + (y * 7) % 60, y)], fill=(150, 195, 245), width=2)
        d.line([(300 + (y * 5) % 80, y), (400 + (y * 5) % 80, y)], fill=(150, 195, 245), width=2)
    d.rectangle([420, 330, 500, 410], fill=(150, 100, 60))
    d.polygon([(412, 332), (508, 332), (460, 290)], fill=(190, 80, 60))
    d.ellipse([370, 340, 450, 420], outline=(110, 70, 40), width=8)
    for k in range(8):
        a = k * math.pi / 4
        d.line([(410, 380), (410 + 40 * math.cos(a), 380 + 40 * math.sin(a))], fill=(110, 70, 40), width=4)
    # une barque
    d.polygon([(130, 460), (220, 460), (205, 478), (145, 478)], fill=(140, 90, 50))
    return finir(im, 40)


def epoques():
    """Les Trois Époques : la même tour, en trois bandes séparées par deux sabliers. À gauche le
    Chantier (matin, la tour à moitié bâtie, ses échafaudages, la grue, la rivière pleine) ; au milieu
    l'Âge d'or (soleil doré, la tour finie, son toit pointu et son horloge, le pont, les fleurs) ; à
    droite les Ruines (soir, la tour en ruine couverte de lierre, le lit à sec, l'arbre géant)."""
    t = G // 3
    im = degrade((70, 140, 230), (190, 225, 255))
    im.paste(degrade((235, 160, 60), (255, 230, 150)).crop((t, 0, 2 * t, G)), (t, 0))
    im.paste(degrade((70, 50, 120), (245, 160, 100)).crop((2 * t, 0, G, G)), (2 * t, 0))
    d = ImageDraw.Draw(im)
    nuage(d, 60, 80, 70)
    d.ellipse([t + 110, 50, t + 160, 100], fill=(255, 245, 180))              # le soleil de l'âge d'or
    d.ellipse([G - 80, 70, G - 40, 110], fill=(255, 210, 120))              # le soleil couchant
    # le sol, la rivière (pleine, pleine, à sec)
    for (x0, x1, herbe, riv) in ((0, t, (95, 180, 75), (70, 130, 220)), (t, 2 * t, (110, 175, 60), (80, 150, 225)),
                                 (2 * t, G, (150, 140, 70), (170, 140, 100))):
        d.rectangle([x0, 390, x1, G], fill=herbe)
        d.rectangle([x0, 445, x1, 478], fill=riv)
    # Chantier : la tour à moitié bâtie, les échafaudages, la grue
    cx = t // 2 + 10
    d.rectangle([cx - 35, 270, cx + 35, 390], fill=(230, 205, 150))
    for y in range(170, 390, 40):
        d.line([(cx - 60, y), (cx + 60, y)], fill=(140, 90, 50), width=4)
    for x in (cx - 60, cx + 60):
        d.line([(x, 160), (x, 390)], fill=(140, 90, 50), width=4)
    d.line([(30, 110), (30, 390)], fill=(140, 90, 50), width=6)
    d.line([(10, 115), (cx + 40, 100)], fill=(140, 90, 50), width=5)
    # Âge d'or : la tour finie, son toit pointu, l'horloge, le pont de pierre, des fleurs
    cx = t + t // 2
    d.rectangle([cx - 35, 150, cx + 35, 390], fill=(225, 200, 150))
    d.polygon([(cx - 48, 150), (cx + 48, 150), (cx, 60)], fill=(170, 70, 50))
    d.ellipse([cx - 22, 175, cx + 22, 219], fill=(245, 235, 200), outline=(160, 120, 40), width=3)
    d.line([(cx, 197), (cx, 182)], fill=(60, 40, 20), width=2)
    d.line([(cx, 197), (cx + 11, 197)], fill=(60, 40, 20), width=2)
    d.rectangle([cx + 35, 280, cx + 60, 288], fill=(225, 200, 150))         # le balcon
    d.arc([t + 20, 420, 2 * t - 20, 500], 180, 360, fill=(200, 180, 140), width=10)
    for i in range(7):
        x = t + 15 + i * 24
        d.ellipse([x, 395, x + 12, 407], fill=(255, 210, 60) if i % 2 else (240, 90, 120))
    # Ruines : la tour en ruine, le lierre, l'arbre géant
    cx = 2 * t + t // 2 - 20
    d.polygon([(cx - 35, 390), (cx - 35, 130), (cx - 10, 115), (cx + 5, 140), (cx + 20, 120), (cx + 35, 150),
               (cx + 35, 390)], fill=(140, 136, 124))
    for (y0, y1) in ((160, 250), (290, 380)):
        d.rectangle([cx + 5, y0, cx + 35, y1], fill=(50, 120, 50))
    d.rectangle([G - 50, 220, G - 32, 440], fill=(110, 75, 45))
    d.ellipse([G - 110, 120, G + 10, 240], fill=(60, 120, 50))
    # les deux sabliers, à cheval sur les bandes
    for sx in (t, 2 * t):
        d.polygon([(sx - 26, 310), (sx + 26, 310), (sx, 345)], fill=(200, 230, 245))
        d.polygon([(sx - 26, 380), (sx + 26, 380), (sx, 345)], fill=(200, 230, 245))
        d.polygon([(sx - 17, 380), (sx + 17, 380), (sx, 360)], fill=(240, 200, 100))
        d.rectangle([sx - 34, 302, sx + 34, 311], fill=(220, 170, 50))
        d.rectangle([sx - 34, 379, sx + 34, 388], fill=(220, 170, 50))
    return finir(im, 41)


def coulisses():
    """La toile du théâtre : le studio de cinéma, la nuit. Les hangars sous les étoiles, le faisceau d'un
    projecteur, la montagne en mousse qui dépasse d'un toit, une grue de caméra, et un clap au premier plan,
    le tout entre deux pans de rideau rouge."""
    im = degrade((20, 20, 60), (90, 60, 120))
    d = ImageDraw.Draw(im)
    rnd = random.Random(65)
    for _ in range(60):
        x, y = rnd.randint(0, G), rnd.randint(0, 260)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 250, 220))
    # le faisceau du projecteur
    d.polygon([(250, 430), (120, 0), (210, 0)], fill=(120, 110, 150))
    # les hangars (toits arrondis), la montagne qui dépasse
    d.polygon([(300, 300), (360, 150), (420, 300)], fill=(150, 146, 160))
    for (x0, x1, y0, c) in ((10, 200, 250, (214, 204, 176)), (180, 330, 290, (196, 186, 160)),
                            (300, 500, 270, (220, 210, 184))):
        d.rectangle([x0, y0, x1, 440], fill=c)
        d.pieslice([x0, y0 - 50, x1, y0 + 50], 180, 360, fill=(92, 96, 104))
        d.rectangle([(x0 + x1) // 2 - 30, 360, (x0 + x1) // 2 + 30, 440], fill=(60, 50, 40))
    d.rectangle([0, 430, G, G], fill=(70, 70, 74))
    # la grue de caméra
    d.line([(90, 430), (90, 330)], fill=(40, 40, 46), width=8)
    d.line([(90, 330), (230, 250)], fill=(40, 40, 46), width=6)
    d.rectangle([218, 232, 252, 256], fill=(30, 30, 34))
    # le clap, au premier plan
    d.rectangle([330, 380, 450, 470], fill=(30, 30, 32))
    for k in range(5):
        d.polygon([(330 + k * 24, 360), (342 + k * 24, 360), (330 + k * 24 + 24, 380), (330 + k * 24 + 12, 380)],
                  fill=(240, 240, 236))
    d.line([(345, 410), (435, 410)], fill=(240, 240, 236), width=3)
    d.line([(345, 440), (435, 440)], fill=(240, 240, 236), width=3)
    # les rideaux rouges, sur les bords
    for (x0, x1) in ((0, 40), (G - 40, G)):
        d.rectangle([x0, 0, x1, G], fill=(150, 24, 36))
        for x in range(x0 + 6, x1, 12):
            d.line([(x, 0), (x, G)], fill=(110, 16, 26), width=3)
    d.rectangle([0, 0, G, 26], fill=(150, 24, 36))
    etoile(im, 140, 110, 30)
    return finir(im, 65)


TABLEAUX = {"iles": iles, "glacier": glacier, "bonbons": bonbons, "mine": mine, "verger": verger,
            "chateau": chateau, "fete": fete, "labyrinthe": labyrinthe, "epoques": epoques,
            "coulisses": coulisses, "l_vestibule": l_vestibule, "l_marine": l_marine, "l_dunes": l_dunes, "l_cimes": l_cimes, "l_nuit": l_nuit,
            "l_atelier": l_atelier, "l_chef": l_chef, "l_crypte": l_crypte, "l_mairie": l_mairie, "village": village}
DOSSIERS = {"verger": os.path.join(RACINE, "levels", "route")}
for _n in ("chateau", "fete", "labyrinthe", "epoques", "coulisses"):
    DOSSIERS[_n] = os.path.join(RACINE, "levels", "village")
for _n in TABLEAUX:
    if _n.startswith("l_"):
        DOSSIERS[_n] = os.path.join(RACINE, "levels", "labyrinthe")


def main():
    apercus = []
    for nom, f in TABLEAUX.items():
        im = f()
        for i, (x, y) in enumerate(((0, 0), (64, 0), (0, 64), (64, 64))):
            dossier = DOSSIERS.get(nom, DOSSIER)
            os.makedirs(dossier, exist_ok=True)
            im.crop((x, y, x + 64, y + 64)).save(os.path.join(dossier, "tableau_%s_%d.rgba16.png" % (nom, i)))
        apercus.append(im)
    print("%d tableaux peints (4 carreaux chacun)" % len(apercus))
    if len(sys.argv) > 1:
        par_ligne = 6
        lignes = (len(apercus) + par_ligne - 1) // par_ligne
        planche = Image.new("RGB", (par_ligne * 272 + 16, lignes * 272 + 16), (40, 30, 25))
        for i, im in enumerate(apercus):
            planche.paste(im.resize((256, 256), Image.NEAREST), (16 + (i % par_ligne) * 272, 16 + (i // par_ligne) * 272))
        planche.save(os.path.join(sys.argv[1], "tableaux.png"))


if __name__ == "__main__":
    main()
