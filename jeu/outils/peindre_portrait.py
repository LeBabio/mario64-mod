"""Peint le grand portrait du bourg (scripts/grand_portrait.gd) : la photo de famille prise dans le jeu, reprise à la touche de pinceau, puis au crayon.
La place du milieu (Garance et Ocre) n'est pas dessinée au crayon : elle reste vide jusqu'au bout.

    godot --path . --resolution 1920x1080 -- --captures <dossier> portrait
    python3 outils/peindre_portrait.py <dossier>
"""
import math
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

ICI = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(ICI, "..", "assets", "textures")
GD = os.path.join(ICI, "..", "scripts", "grand_portrait.gd")
W, H = 1920, 1080
al = np.random.default_rng(4)
src = open(GD, encoding="utf-8").read()
ETAPES = [re.findall(r'"(\w+)"', m) for m in re.findall(r'"qui": \[([^\]]*)\]', src)]
POSE = {k: float(z) for k, z in re.findall(r'"(\w+)": \[-?[\d.]+, [\d.]+, (-[\d.]+), -?[\d.]+\]', src)}
ordre = sorted(POSE, key=lambda k: POSE[k])                # du fond vers nous
DOSSIER = sys.argv[1]


def lis(n):
    return Image.open(os.path.join(DOSSIER, "portrait_%s.png" % n)).convert("RGB")


def bruit(pas, graine):
    g = np.random.default_rng(graine).random((int(H / pas) + 3, int(W / pas) + 3))
    return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((int((W / pas + 3) * pas), int((H / pas + 3) * pas)), Image.BICUBIC), np.float32)[:H, :W] / 255


def decoupe(n):
    a, b = (np.asarray(lis("%s_%d" % (n, i)), np.float32) for i in (0, 1))
    t = np.clip(1 - (b - a).mean(2) / 255, 0, 1)
    t[t < 0.03] = 0
    return np.clip(a / np.maximum(t, 0.03)[..., None], 0, 255), t


fond = np.asarray(lis("fond"), np.float32)
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
entier, vide = fond.copy(), fond.copy()                    # avec tout le monde ; sans ceux du milieu
qui = np.zeros((H, W), np.uint8)                           # le souvenir de chacun (1 à 9)
places = {}
for k in ordre:
    c, t = decoupe(k)
    n = next(i for i, e in enumerate(ETAPES) if k in e) + 1
    yy, xx = np.nonzero(t > 0.5)
    pied, mil, larg = yy.max(), xx.mean(), (xx.max() - xx.min()) * 0.36
    ombre = np.clip(1.2 - np.hypot((X - mil - 8) / larg, (Y - pied + 4) / (larg * 0.24)), 0, 1)[..., None] * 0.42
    for im, ok in ((entier, True), (vide, n < 9)):
        if ok:
            im[:] = im * (1 - ombre) + np.array([54, 44, 84]) * ombre
            im[:] = im * (1 - t[..., None]) + c * t[..., None]
    qui[t > 0.4] = n
    places[k] = (round(float(mil) / W, 3), round(float(yy.min() * 0.55 + pied * 0.45) / H, 3))


# ------------------------------------------------------------------ la touche de pinceau : du plus gros au plus fin
def peins(im, seuils):
    ref = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8))
    toile = ref.filter(ImageFilter.GaussianBlur(16))
    d = ImageDraw.Draw(toile)
    for (r, pas, seuil) in seuils:
        flou = ref.filter(ImageFilter.GaussianBlur(r * 0.5))
        a = np.asarray(flou, np.float32)
        g = np.asarray(flou.convert("L").filter(ImageFilter.GaussianBlur(r * 1.2)), np.float32)
        gy, gx = np.gradient(g)
        actuel = np.asarray(toile, np.float32)
        xs, ys = np.meshgrid(np.arange(0, W, pas), np.arange(0, H, pas))
        xs = np.clip(xs.ravel() + al.uniform(-pas, pas, xs.size) * 0.6, 0, W - 1)
        ys = np.clip(ys.ravel() + al.uniform(-pas, pas, ys.size) * 0.6, 0, H - 1)
        ix, iy = xs.astype(int), ys.astype(int)
        garde = np.abs(a[iy, ix] - actuel[iy, ix]).max(1) >= seuil
        for i in al.permutation(np.nonzero(garde)[0]):
            qx, qy = gx[iy[i], ix[i]], gy[iy[i], ix[i]]
            an = (math.atan2(qx, -qy) if math.hypot(qx, qy) > 0.35 else 0.2 * math.sin(xs[i] / 130)) + al.normal(0, 0.14)
            l = r * al.uniform(1.4, 3.0)
            c = tuple(np.clip(a[iy[i], ix[i]] * al.uniform(0.96, 1.05) + al.normal(0, 3, 3), 0, 255).astype(int))
            d.line([xs[i] - l * math.cos(an), ys[i] - l * math.sin(an), xs[i] + l * math.cos(an), ys[i] + l * math.sin(an)], fill=c, width=max(1, int(r)))
    return np.asarray(toile, np.float32)


couleurs = peins(entier, ((12, 12, 0), (6, 7, 14), (3, 4.4, 16), (1.6, 2.8, 20)))
gens = nd.gaussian_filter((qui > 0).astype(np.float32), 1.5)[..., None]      # les visages restent nets
couleurs = couleurs * (1 - gens * 0.62) + entier * gens * 0.62
trame = 1 + 0.035 * (np.sin(X * 1.9) + np.sin(Y * 1.9)) * (0.4 + bruit(40, 3))
couleurs = np.clip(couleurs * trame[..., None], 0, 255)

# ------------------------------------------------------------------ au crayon : le trait, puis des hachures dans les ombres
gris = nd.gaussian_filter(vide @ np.array([0.3, 0.55, 0.15]), 0.8)
trait = np.zeros((H, W), np.float32)
for s, k in ((1.0, 1.0), (2.2, 0.7)):
    v = [nd.gaussian_filter(vide[..., i], s) for i in range(3)]
    trait = np.maximum(trait, k * np.max([np.hypot(nd.sobel(x, 0), nd.sobel(x, 1)) for x in v], 0) / 330)
trait = np.clip(trait - 0.10, 0, 1) ** 0.8
tremble = 0.62 + 0.55 * bruit(5, 7) * (0.6 + 0.8 * bruit(90, 8))
ha = (np.sin((X + Y * 0.8 + 9 * bruit(110, 9)) * 0.62) * 0.5 + 0.5) * np.clip((150 - gris) / 150, 0, 1) * 0.42 * (0.5 + bruit(4, 10))
ha += (np.sin((X - Y * 0.9 + 9 * bruit(90, 12)) * 0.55) * 0.5 + 0.5) * np.clip((88 - gris) / 88, 0, 1) * 0.4 * (0.5 + bruit(4, 11))
enc = np.clip(trait * tremble * 0.95 + ha, 0, 0.92)
papier = np.array([246, 238, 220]) * (1 + 0.035 * (bruit(3, 13) - 0.5) + 0.05 * (bruit(220, 14) - 0.5))[..., None]
crayon = papier * (1 - enc[..., None]) + np.array([72, 64, 74]) * enc[..., None]

# ------------------------------------------------------------------ à qui est chaque coin de la toile : le plus proche, avec un bord qui tremble
loin = np.stack([nd.distance_transform_edt(qui != n + 1) for n in range(9)], 0)
loin[8] *= 1.35                                            # (le milieu garde sa place juste autour d'eux)
loin += np.stack([90 * (bruit(120, 30 + n) - 0.5) for n in range(9)], 0) * (loin > 6)
coin = np.argmin(loin, 0) + 1
coin[qui > 0] = qui[qui > 0]
grain = np.zeros((H, W), np.float32)                       # dans quel ordre la couleur coule : d'abord les gens, puis autour d'eux
for n in range(1, 10):
    z = coin == n
    d = loin[n - 1] * z + (qui == n) * -40
    f = d + 70 * (bruit(26, 50 + n) - 0.5) + 26 * (bruit(7, 70 + n) - 0.5)
    v = f[z]
    grain[z] = np.interp(v, np.quantile(v, np.linspace(0, 1, 60)), np.linspace(0.02, 0.98, 60))

taille = (1600, 900)
Image.fromarray(couleurs.astype(np.uint8)).resize(taille, Image.LANCZOS).save(os.path.join(TEX, "portrait.webp"), quality=90)
Image.fromarray(np.clip(crayon, 0, 255).astype(np.uint8)).resize(taille, Image.LANCZOS).save(os.path.join(TEX, "portrait_crayon.webp"), quality=88)
m = np.dstack([coin * 25, grain * 255, grain * 0]).astype(np.uint8)
Image.fromarray(m).resize(taille, Image.NEAREST).save(os.path.join(TEX, "portrait_places.png"))
t = re.sub(r"const PLACES := \{.*\}", "const PLACES := {" + ", ".join('"%s": [%s, %s]' % (k, *places[k]) for k in POSE) + "}", src)
open(GD, "w", encoding="utf-8").write(t)
for nom, k in (("0", 0), ("4", 4), ("9", 9)):                # un aperçu
    f = np.clip(k - (coin - 1.0), 0, 1)
    a = (grain < f * 1.14 - 0.10)[..., None]
    Image.fromarray(np.clip(np.where(a, couleurs, crayon), 0, 255).astype(np.uint8)).resize((960, 540), Image.LANCZOS).save(os.path.join(DOSSIER, "apercu_%s.png" % nom))
print("portrait :", places["safran"], "…", len(places), "personnes")
