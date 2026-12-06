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


TABLEAUX = {"iles": iles, "glacier": glacier, "bonbons": bonbons, "mine": mine, "verger": verger}
DOSSIERS = {"verger": os.path.join(RACINE, "levels", "route")}


def main():
    apercus = []
    for nom, f in TABLEAUX.items():
        im = f()
        for i, (x, y) in enumerate(((0, 0), (64, 0), (0, 64), (64, 64))):
            dossier = DOSSIERS.get(nom, DOSSIER)
            os.makedirs(dossier, exist_ok=True)
            im.crop((x, y, x + 64, y + 64)).save(os.path.join(dossier, "tableau_%s_%d.rgba16.png" % (nom, i)))
        apercus.append(im)
    print("%d tableaux peints (4 carreaux chacun) dans levels/galerie" % len(apercus))
    if len(sys.argv) > 1:
        planche = Image.new("RGB", (len(apercus) * 272 + 16, 256 + 32), (40, 30, 25))
        for i, im in enumerate(apercus):
            planche.paste(im.resize((256, 256), Image.NEAREST), (16 + i * 272, 16))
        planche.save(os.path.join(sys.argv[1], "tableaux.png"))


if __name__ == "__main__":
    main()
