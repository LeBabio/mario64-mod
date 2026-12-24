#!/usr/bin/env python3
"""Les douze croquis perdus de Garance : des pages de carnet au crayon, rehaussées d'aquarelle.

    python3 outils/croquis.py <dossier des modèles>          # chambre, maison, ciel, horloge, clochers, lac, galerie .png

Garance dessine d'après nature : la moitié des modèles sont des vues du jeu (sans rien à ramasser), prises en 900 x 1200 avec
    VUE_NUE=1 godot --resolution 900x1200 -- --catalogue <dossier> "vue:lieu/d'où/vers où"      (les places : VUES, plus bas)
L'autre moitié est sculptée ici, dans de petites scènes. Le crayon est le même pour toutes : contours, hachures, lavis, papier."""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates, median_filter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpture import V, boite, boudin, boule, chemin, fondre, garder, oeuf, rot, unir

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "croquis")
VUES = {"chambre": "maison_enfants!tout/3.2,2.4,3.6/-1.6,1.0,-2.6", "maison": "bourg!tout/-8.6,2.6,28.4/-11.6,3.5,37.5", "ciel": "jardin!tout/2,118,40/2,0,2", "horloge": "bourg!tout/23,17,-20/31,18.6,-33",
        "clochers": "vallee!tout/14,5.5,42/0,9,0", "lac": "vallee!tout/-26,2.6,30/2,8,-6", "galerie": "galerie!tout/5.5,2.6,7.5/-8,3.2,-6"}
L, H = 864, 1116                                             # on dessine en grand ; la page finie fait 576 x 744
MINE = np.array([62, 54, 74], float)                         # la mine de plomb, un peu violette


def police(t):
    from fontTools.ttLib import TTFont
    import tempfile
    p = os.path.join(tempfile.gettempdir(), "patrick.ttf")
    if not os.path.exists(p):
        f = TTFont(os.path.join(ICI, "..", "assets", "polices", "patrick-hand-latin-400-normal.woff2"))
        f.flavor = None
        f.save(p)
    return ImageFont.truetype(p, t)


def doux(g, pas, force):
    """Un bruit tout doux, de la taille de la page."""
    n = g.random((H // pas + 3, L // pas + 3)).astype("float32")
    a = np.asarray(Image.fromarray(n).resize((L, H), Image.BICUBIC), float)
    return (a - 0.5) * 2 * force


# ------------------------------------------------------------------------------------------------ les modèles sculptés
def scene(objets, oeil, vers, champ=34.0, soleil=(-0.55, 0.75, 0.55), sol=None, loin=30.0, ombre=True):
    """objets : (forme, couleur). Rend la lumière, la couleur, la profondeur et le masque (ce qui n'est pas le vide)."""
    oeil, vers = V(*oeil), V(*vers)
    av = (vers - oeil) / np.linalg.norm(vers - oeil)
    dr = np.cross(av, V(0, 1, 0)); dr /= np.linalg.norm(dr)
    ha = np.cross(dr, av)
    n = 2
    h, l = H // n, L // n
    y, x = np.mgrid[0:h, 0:l]
    t_ = math.tan(math.radians(champ / 2))
    D = av + dr * ((x + 0.5) / l * 2 - 1)[..., None] * t_ * l / h + ha * (1 - (y + 0.5) / h * 2)[..., None] * t_
    D = (D / np.linalg.norm(D, axis=-1, keepdims=True)).reshape(-1, 3)

    def champ_(p):
        q = np.stack([f(p) for f, _ in objets], 1)
        return q.min(1), q.argmin(1)

    def marche(o, d, tmax, pas=70):
        t = np.zeros(len(d)); vit = np.ones(len(d), bool)
        for _ in range(pas):
            i = np.flatnonzero(vit)
            if not len(i):
                break
            q = champ_(o[i] + d[i] * t[i, None])[0]
            t[i] += q * 0.9
            vit[i[(q < 0.002) | (t[i] > tmax)]] = False
        return t
    O = np.repeat(oeil[None], len(D), 0)
    t = marche(O, D, loin)
    touche = t < loin
    P = O + D * t[:, None]
    c = np.ones((len(D), 3)); lum = np.ones(len(D)); i = np.flatnonzero(touche)
    qui = champ_(P[i])[1]
    e = 0.004
    N = np.stack([champ_(P[i] + V(*k) * e)[0] - champ_(P[i] - V(*k) * e)[0] for k in ((1, 0, 0), (0, 1, 0), (0, 0, 1))], 1)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    s = V(*soleil) / np.linalg.norm(soleil)
    k = np.clip(N @ s, 0, 1)
    if ombre:
        ts = marche(P[i] + N * 0.02, np.repeat(s[None], len(i), 0), 6.0, 40)
        k *= np.where(ts < 6.0, 0.15, 1.0)
    ao = np.clip(champ_(P[i] + N * 0.12)[0] / 0.12, 0, 1)
    lum[i] = (0.30 + 0.70 * k) * (0.55 + 0.45 * ao)
    C = np.array([[int(h_[j:j + 2], 16) / 255 for j in (0, 2, 4)] for _, h_ in objets])
    c[i] = C[qui]
    ident = np.zeros(len(D)); ident[i] = qui + 1
    prof = np.where(touche, t, loin)
    nx = np.zeros((len(D), 3)); nx[i] = N
    g = lambda a: np.asarray(Image.fromarray(a.reshape(h, l).astype("float32")).resize((L, H), Image.BILINEAR), float)
    return dict(lum=g(lum), couleur=np.stack([g(c[:, j]) for j in range(3)], -1), masque=g(touche.astype(float)),
                bords=[g(prof), g(nx[:, 0]), g(nx[:, 1]), g(nx[:, 2]), np.asarray(Image.fromarray(ident.reshape(h, l).astype("float32")).resize((L, H), Image.NEAREST), float)])


def vue(dossier, nom, cadre=None):
    """Une vue du jeu ; cadre : x0, y0, x1, y1, de 0 à 1."""
    im = Image.open(os.path.join(dossier, nom + ".png")).convert("RGB")
    if cadre:
        im = im.crop([int(a * b) for a, b in zip(cadre, im.size * 2)])
    r = max(L / im.width, H / im.height)
    im = im.resize((round(im.width * r), round(im.height * r)), Image.LANCZOS)
    a = (im.width - L) // 2, (im.height - H) // 2
    c = np.asarray(im.crop((a[0], a[1], a[0] + L, a[1] + H)), float) / 255
    c = np.stack([median_filter(c[..., j], 7) for j in range(3)], -1)
    return dict(lum=c @ V(0.3, 0.55, 0.15), couleur=c, masque=np.ones((H, L)), bords=None)


# ------------------------------------------------------------------------------------------------ la page et le crayon
class Page:
    def __init__(self, graine):
        self.g = g = np.random.default_rng(graine)
        grain = gaussian_filter(g.normal(0, 1, (H, L)), 0.8) * 3.4 + doux(g, 5, 2.2) + doux(g, 60, 3.0)
        y, x = np.mgrid[0:H, 0:L]
        bord = np.clip(np.maximum(np.abs(x / L - 0.5), np.abs(y / H - 0.5)) * 2 - 0.88, 0, 1) / 0.12
        self.papier = np.array([251, 245, 230.0]) + grain[..., None] - 15 * bord[..., None] ** 1.6 * np.array([0.6, 0.9, 1.4])
        self.dent = np.clip(0.80 + gaussian_filter(g.normal(0, 1, (H, L)), 0.9) * 0.55, 0.25, 1.15)      # (le creux du papier, où la mine ne va pas)
        self.mine = np.zeros((H, L)); self.lavis = np.ones((H, L, 3)); self.traits = []

    def tache(self, cx=0.5, cy=0.5, rx=0.46, ry=0.45, flou=0.10):
        """Le dessin ne va pas jusqu'au bord : il s'arrête en une tache irrégulière."""
        y, x = np.mgrid[0:H, 0:L]
        a = np.arctan2(y / H - cy, x / L - cx)
        f = self.g.uniform(0, 6.28, 4)
        r = np.hypot((x / L - cx) / rx, (y / H - cy) / ry) * (1 + 0.05 * np.sin(3 * a + f[0]) + 0.035 * np.sin(7 * a + f[1]) + 0.02 * np.sin(17 * a + f[2]))
        return np.clip((1 - r) / flou, 0, 1)

    def d_apres(self, m, zone, lavis=0.62, contours=1.0, tons=1.0, teinte=None, base=54.0, large=(0.42, 0.40)):
        """Dessine le modèle : des contours repassés deux fois, des hachures dans les ombres, un lavis par-dessus."""
        g = self.g
        lum = np.clip(m["lum"] ** (0.9 if m["bords"] is None else 1.0), 0, 1)
        # les contours
        c = [lum] if m["bords"] is None else []
        trait = np.zeros((H, L))
        for passe in range(2):
            dx, dy = doux(g, 70, 2.6), doux(g, 70, 2.6)
            y, x = np.mgrid[0:H, 0:L].astype(float)
            tire = lambda a: map_coordinates(a, [y + dy, x + dx], order=1, mode="nearest")
            if m["bords"] is None:
                q = tire(lum); s = 1.5
                e = gaussian_filter(q, s) - gaussian_filter(q, s * 1.7)
                t = np.clip((-e - 0.006) * 34, 0, 1)
            else:
                t = np.zeros((H, L))
                for k, (b, w) in enumerate(zip(m["bords"], (0.9, 0.75, 0.75, 0.75, 1.0))):
                    q = gaussian_filter(tire(b), 1.0)
                    v = np.hypot(*np.gradient(q))
                    t = np.maximum(t, np.clip(v * (7.0 if k == 0 else 2.6 if k < 4 else 2.0) - 0.35, 0, 1) * w)
                t = gaussian_filter(t, 0.8)
            trait = np.maximum(trait, t * (0.95 if passe == 0 else 0.6))
        appui = np.clip(0.78 + doux(g, 90, 0.5) + doux(g, 24, 0.25), 0.25, 1.15)
        self.mine = np.maximum(self.mine, trait * appui * contours * np.clip(zone * 1.6, 0, 1))
        # les hachures : de vrais traits, qui appuient là où c'est sombre
        ton = gaussian_filter(1 - lum, 3.0)
        ton = np.clip((ton - np.percentile(ton[zone > 0.5], 12)) / max(0.25, np.percentile(ton[zone > 0.5], 97) - np.percentile(ton[zone > 0.5], 12)), 0, 1) * tons * m["masque"]
        for (seuil, angle, pas, force) in ((0.22, base, 7.0, 0.42), (0.46, base + 9, 6.0, 0.46), (0.66, base - 38, 6.5, 0.46), (0.84, base + 4, 4.6, 0.5)):
            im = Image.new("L", (L, H), 0)
            d = ImageDraw.Draw(im)
            a = math.radians(angle)
            u, v = np.array([math.cos(a), -math.sin(a)]), np.array([math.sin(a), math.cos(a)])
            R = int(math.hypot(L, H) / 2) + 20
            for k in np.arange(-R, R, pas):
                s0 = -R + g.uniform(0, 60)
                while s0 < R:
                    long_ = g.uniform(46, 120)
                    s = np.linspace(s0, s0 + long_, 9)
                    p = np.array([L / 2, H / 2]) + s[:, None] * u + (k + g.normal(0, 0.9) + np.sin(np.linspace(0, math.pi, 9)) * g.uniform(-2.2, 2.2))[:, None] * v
                    f = np.sin(np.linspace(0.25, math.pi * 0.94, 9)) ** 0.5 * g.uniform(0.75, 1.1)
                    for j in range(8):
                        X, Y = int(p[j][0]), int(p[j][1])
                        if 0 <= X < L and 0 <= Y < H:
                            w = min(1.0, max(0.0, (ton[Y, X] - seuil) * 5.0)) * zone[Y, X] * f[j]
                            if w > 0.04:
                                d.line([tuple(p[j]), tuple(p[j + 1])], fill=int(255 * w), width=2)
                    s0 += long_ * g.uniform(0.86, 1.02)
            self.mine = 1 - (1 - self.mine) * (1 - gaussian_filter(np.asarray(im, float) / 255, 0.6) * force)
        # le lavis : la couleur du modèle, délavée, qui déborde un peu et fait un bord plus foncé en séchant
        if lavis > 0:
            z = np.clip(self.tache(0.5, 0.5, *large, 0.05), 0, 1) * zone * (m["masque"] if m["bords"] is not None else 1)
            z = gaussian_filter((z + doux(g, 40, 0.28) > 0.5).astype(float), 2.0)
            net = [median_filter(m["couleur"][..., j], 17) if m["bords"] is None else m["couleur"][..., j] for j in range(3)]      # (sans les contours noirs du modèle)
            col = np.stack([gaussian_filter(map_coordinates(net[j], [np.mgrid[0:H, 0:L][0] + doux(g, 50, 5), np.mgrid[0:H, 0:L][1] + doux(g, 50, 5)], order=1, mode="nearest"), 3.0) for j in range(3)], -1)
            gris = col.mean(-1, keepdims=True)
            col = np.clip(gris + (col - gris) * 0.92, 0, 1)
            col = col / np.maximum(col.max(-1, keepdims=True), 1e-3) * np.clip(0.80 + 0.20 * lum, 0, 1)[..., None]
            if teinte is not None:
                col = col * 0.35 + np.array(teinte) / 255 * 0.65
            seche = np.clip(1 - distance_transform_edt(z > 0.5) / 5.0, 0, 1) * (z > 0.5) * 0.10
            force = np.clip(lavis + doux(g, 110, 0.20) + doux(g, 30, 0.06), 0, 1) * z
            self.lavis *= 1 - (1 - col * (1 - seche[..., None])) * force[..., None]

    def t(self, pts, c=None, e=2.6, deux=True):
        """Un trait à main levée, en points sur mille de la page."""
        P = np.array(pts, float) / 1000 * np.array([L, H])
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        n = max(3, int(s[-1] / 9))
        q = np.column_stack([np.interp(np.linspace(0, s[-1], n), s, P[:, i]) for i in (0, 1)])
        for k in range(2 if deux else 1):
            u = np.cumsum(self.g.normal(0, 0.5, q.shape), axis=0)
            u -= np.linspace(0, 1, n)[:, None] * u[-1]
            self.traits.append((q + u + self.g.normal(0, 1.0, 2) * k, c, e * (1 if k == 0 else 0.7)))

    def ecrit(self, x, y, texte, t=40, angle=-4, c=None):
        im = Image.new("L", (L, H), 0)
        ImageDraw.Draw(im).text((x * L / 1000, y * H / 1000), texte, font=police(t), fill=255, anchor="mm")
        im = im.rotate(-angle, center=(x * L / 1000, y * H / 1000), resample=Image.BICUBIC)
        a = np.asarray(im, float) / 255
        if c is None:
            self.mine = 1 - (1 - self.mine) * (1 - a * 0.8)
        else:
            self.lavis *= 1 - (1 - np.array(c) / 255) * (a * 0.9)[..., None]

    def fini(self, n):
        self.ecrit(890, 955, "G.", 54, -8)
        for (q, c, e) in self.traits:
            im = Image.new("L", (L, H), 0)
            d = ImageDraw.Draw(im)
            f = np.sin(np.linspace(0.3, math.pi * 0.95, len(q))) ** 0.4
            for j in range(len(q) - 1):
                d.line([tuple(q[j]), tuple(q[j + 1])], fill=int(235 * f[j]), width=max(1, round(e * (0.7 + 0.5 * f[j]))), joint="curve")
            a = gaussian_filter(np.asarray(im, float) / 255, 0.7) * np.clip(self.dent * 1.15, 0, 1)
            if c is None:
                self.mine = 1 - (1 - self.mine) * (1 - a * 0.85)
            else:
                self.lavis *= 1 - (1 - np.array(c) / 255) * a[..., None]
        p = self.papier * self.lavis
        k = np.clip(self.mine * self.dent, 0, 0.94)[..., None]
        p = p * (1 - k) + MINE * k
        im = Image.fromarray(np.clip(p, 0, 255).astype("uint8")).resize((576, 744), Image.LANCZOS)
        im.save(os.path.join(SORTIE, "c_%d.png" % n), optimize=True)
        print("c_%d" % n, end=" ", flush=True)


ROUGE = (206, 74, 58)
MINUIT = (424, 316)                                          # où est le douze, sur la page du clocher


# ------------------------------------------------------------------------------------------------ les douze pages
def chien(_):
    """Le tout premier : elle était toute petite. Des crayons gras, une maison, un soleil... et cinq pattes."""
    p = Page(1)
    brun, noir, jaune, vert, bleu = (176, 112, 62), (84, 66, 78), (238, 186, 52), (116, 170, 82), (108, 158, 210)

    def remplit(f, c, pas=9, a=0.5, e=6.5):
        y, x = np.mgrid[0:H:4, 0:L:4]
        m = f(x / L * 1000, y / H * 1000) < 0
        u, v = math.cos(a), math.sin(a)
        for k in np.arange(-1500, 1500, pas):
            s = np.arange(-1500, 1500, 6.0)
            X, Y = L / 2 + s * u - k * v, H / 2 + s * v + k * u
            i = ((X > 0) & (X < L) & (Y > 0) & (Y < H)).nonzero()[0]
            dedans = np.zeros(len(s), bool); dedans[i] = m[(Y[i] // 4).astype(int), (X[i] // 4).astype(int)]
            d = np.flatnonzero(np.diff(np.concatenate([[0], dedans.astype(int), [0]])))
            for (b, z) in zip(d[::2], d[1::2]):
                if z - b > 2:
                    r = p.g.normal(0, 7, 2)
                    p.t([((X[b] + r[0]) / L * 1000, (Y[b]) / H * 1000), ((X[z - 1] + r[1]) / L * 1000, Y[z - 1] / H * 1000)], c, e, False)
    ell = lambda cx, cy, rx, ry: (lambda x, y: np.hypot((x - cx) / rx, (y - cy) / ry) - 1)
    rond = lambda cx, cy, rx, ry, a0=0, a1=380: [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in range(a0, a1, 9)]
    remplit(lambda x, y: np.abs(y - 760 - 8 * np.sin(x / 40)) - 26, vert, 10, 1.3)
    remplit(lambda x, y: np.maximum(np.abs(y - 90) - 26, np.abs(x - 500) - 430), bleu, 12, 0.05)
    p.t(rond(842, 176, 66, 52), jaune, 9)
    remplit(ell(842, 176, 60, 47), jaune, 9, 0.9)
    for a in range(0, 360, 30):
        k = math.radians(a)
        p.t([(842 + 86 * math.cos(k), 176 + 67 * math.sin(k)), (842 + 132 * math.cos(k), 176 + 102 * math.sin(k))], jaune, 8)
    remplit(ell(440, 510, 232, 118), brun, 9, 0.35)
    remplit(ell(706, 380, 118, 92), brun, 9, -0.3)
    p.t(rond(440, 510, 238, 122), noir, 9)
    p.t(rond(706, 380, 122, 96), noir, 9)
    for (x, s) in ((632, -1), (790, 1)):                      # deux grandes oreilles qui tombent
        p.t([(x, 312), (x + 44 * s, 316), (x + 74 * s, 372), (x + 58 * s, 428), (x + 26 * s, 408), (x + 6 * s, 350), (x, 312)], noir, 9)
        remplit(ell(x + 42 * s, 370, 30, 50), noir, 9, 1.2)
    for x in (672, 742):
        p.t(rond(x, 366, 11, 9), noir, 11)
    p.t(rond(708, 402, 18, 11), noir, 12)
    p.t([(668, 424), (690, 440), (708, 424), (728, 440), (750, 424)], noir, 8)
    p.t([(700, 436), (704, 462), (720, 462), (724, 436)], (226, 110, 120), 9)
    for i in range(5):                                        # une, deux, trois, quatre... cinq !
        x = 262 + 88 * i
        p.t([(x, 606), (x - 6, 720), (x + 34, 724), (x + 36, 706)], noir, 10)
    p.t([(208, 480), (150, 430), (132, 350), (168, 330)], noir, 11)
    p.t([(150, 330), (120, 296)], noir, 6); p.t([(196, 312), (190, 274)], noir, 6)      # (elle remue)
    p.ecrit(420, 868, "chien", 92, -5, (108, 92, 128))
    p.t([(110, 250), (420, 470), (880, 800)], ROUGE, 12)
    p.t([(872, 262), (520, 500), (96, 810)], ROUGE, 12)
    p.fini(0)


def chambre(d):
    p = Page(2)
    p.d_apres(vue(d, "chambre", (0.0, 0.05, 1.0, 1.0)), p.tache(0.5, 0.48, 0.50, 0.45, 0.16))
    p.ecrit(300, 958, "deux lits. pour qui ?", 42)
    p.fini(1)


def poisson(_):
    p = Page(3)
    puits = lambda q: np.maximum(np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - 1.42) - 0.16, np.maximum(q[:, 1] - 2.0, -3.4 - q[:, 1])), q[:, 2] - 0.15 * np.sin(q[:, 1] * 4) - 0.05)       # (coupé en deux, pour voir dedans)
    pierres = lambda q: puits(q) + 0.05 * np.clip(np.maximum(np.cos(q[:, 1] * 9.4), np.cos(np.arctan2(q[:, 0], q[:, 2]) * 9 + np.floor(q[:, 1] * 9.4 / 6.283 + 0.5) * math.pi)) - 0.86, 0, 1) * 5
    marge = lambda q: np.maximum(np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - 1.45) - 0.27, np.abs(q[:, 1] - 2.02) - 0.13), q[:, 2] - 0.05)
    toit = lambda q: np.maximum(np.maximum(np.abs(np.abs(q[:, 0]) * 0.62 + q[:, 1] - 4.72) * 0.85 - 0.07, np.abs(q[:, 2]) - 0.72), 3.75 - q[:, 1] )
    bois = unir(*[boite((s * 1.38, 3.0, 0), (0.09, 1.0, 0.09), 0.03) for s in (-1, 1)], boudin((-1.5, 3.45, 0), (1.5, 3.45, 0), 0.09), chemin([(0.1, 3.4, 0.05), (0.12, 2.6, 0.05), (0.08, 2.32, 0.05)], [0.022] * 3))
    seau = lambda q: np.maximum(np.abs(np.hypot(q[:, 0] - 0.08, q[:, 2]) - 0.20 - 0.05 * (q[:, 1] - 2.15)) - 0.03, np.abs(q[:, 1] - 2.15) - 0.17)
    # il est debout dans le puits, de profil, la tête en haut : il tient tout juste
    corps = fondre(0.22, oeuf((0.05, -0.55, 0.25), (0.80, 1.05, 0.42)), oeuf((-0.10, 0.42, 0.25), (0.62, 0.62, 0.38)), oeuf((0.22, -1.65, 0.22), (0.30, 0.55, 0.20)))
    ec = lambda q: np.abs(((q[:, 0] * 4.6 + (np.floor(q[:, 1] * 5.4) % 2) * 0.5) % 1 - 0.5) ** 2 * 3.0 + (q[:, 1] * 5.4 % 1) * 0.9 - 0.62) < 0.13
    ecailles = lambda q: corps(q) + 0.024 * (ec(q) & (q[:, 1] < 0.02) & (q[:, 1] > -1.75))
    ouie = lambda q: np.maximum(np.abs(np.hypot(q[:, 0] + 0.62, q[:, 1] - 0.62) - 0.86) - 0.022, np.maximum(np.abs(corps(q)) - 0.035, np.maximum(0.10 - q[:, 0] * 0.3 - q[:, 1] * 0.8 - 0.28, 0.3 - q[:, 2])))
    oeil = boule((-0.30, 0.52, 0.56), 0.155)
    pup = boule((-0.32, 0.55, 0.675), 0.075)
    bouche = unir(oeuf((-0.44, 1.00, 0.27), (0.20, 0.10, 0.19), rot(0, 0, 38)), oeuf((-0.62, 0.80, 0.27), (0.17, 0.10, 0.18), rot(0, 0, 62)))

    def nageoire(c, l, h, a, n=7):                            # un éventail, avec ses rayons
        co, si = math.cos(math.radians(a)), math.sin(math.radians(a))
        def f(q):
            x, y = (q[:, 0] - c[0]) * co + (q[:, 1] - c[1]) * si, -(q[:, 0] - c[0]) * si + (q[:, 1] - c[1]) * co
            b = np.arctan2(x, np.maximum(y, 1e-3) + 0.12)
            r = np.hypot(x, y)
            return np.maximum(np.maximum(r - h * (1 + 0.07 * np.cos(b * n * 2)), (np.abs(b) - l) * 0.4), np.abs(q[:, 2] - c[2]) - 0.045 + 0.022 * (np.cos(b * n * 2) < -0.7)) * 0.7
        return f
    nag = unir(nageoire((0.62, -0.55, 0.20), 0.85, 0.72, -96), nageoire((0.05, -0.42, 0.66), 0.55, 0.62, 152), nageoire((-0.62, -0.75, 0.20), 0.55, 0.50, 112))
    queue = unir(nageoire((0.30, -2.02, 0.22), 0.50, 0.95, 148), nageoire((0.30, -2.02, 0.22), 0.50, 0.95, 212))
    m = scene([(pierres, "cfc0a6"), (marge, "ddd0b8"), (toit, "c8684c"), (bois, "a5764c"), (seau, "b98a58"), (ecailles, "f0a24e"), (ouie, "c9703a"), (oeil, "fffaf0"), (pup, "3a3040"), (bouche, "e8806a"), (nag, "ea7f45"), (queue, "ea7f45")],
              (1.1, 1.8, 11.8), (0, 0.80, 0), 43)
    p.d_apres(m, p.tache(0.5, 0.48, 0.60, 0.54, 0.06), 0.72, tons=0.95, large=(0.5, 0.48))
    y = 585                                                   # l'eau, jusqu'où elle monte
    for k in range(3):
        p.t([(322 + 6 * k, y - 170 + 12 * k), (420, y - 178 + 12 * k), (520, y - 170 + 12 * k), (610, y - 178 + 12 * k), (676 - 6 * k, y - 170 + 12 * k)], None, 1.6, False)
    p.ecrit(170, 640, "trop grand ?", 40, -80)
    p.fini(2)


def manteau(_):
    p = Page(4)
    pan = lambda q, s: None
    # un manteau pendu : les épaules, le corps qui s'évase, les plis qui tombent, deux manches vides
    a = lambda q: np.arctan2(q[:, 0], q[:, 2])
    large = lambda y: np.interp(y, [-1.9, -0.6, 0.35, 0.75, 1.02], [0.98, 0.70, 0.52, 0.56, 0.16])
    plis = lambda q: 0.055 * np.sin(a(q) * 9 + 0.5 * np.sin(q[:, 1] * 2)) * np.clip((0.5 - q[:, 1]) / 1.6, 0, 1)
    corps = lambda q: np.maximum((np.hypot(q[:, 0], q[:, 2] * 1.9) - large(q[:, 1]) - plis(q)) * 0.55, np.maximum(q[:, 1] - 1.03, -1.9 - 0.03 * np.sin(a(q) * 9) - q[:, 1]))
    creux = lambda q: np.maximum(corps(q), -np.maximum(np.abs(q[:, 0] - 0.02) - 0.010 - 0.035 * np.clip((0.6 - q[:, 1]) / 2.4, 0, 1), 0.05 - q[:, 2]))      # (la fente, devant)
    manches = unir(*[chemin([(s * 0.44, 0.76, 0), (s * 0.72, 0.36, 0.02), (s * 0.86, -0.25, 0.10), (s * 0.92, -0.80, 0.16)], [0.17, 0.17, 0.155, 0.165]) for s in (-1, 1)])
    manches_ = garder(manches, lambda q: -0.78 - q[:, 1])
    rev = unir(*[boite((s * 0.92, -0.70, 0.155), (0.19, 0.09, 0.18), 0.05, rot(0, 0, s * 5)) for s in (-1, 1)])
    col = unir(*[oeuf((s * 0.22, 0.83, 0.20), (0.115, 0.30, 0.055), rot(-18, s * 16, s * 34)) for s in (-1, 1)], chemin([(-0.26, 0.98, -0.02), (0, 1.09, -0.16), (0.26, 0.98, -0.02)], [0.085] * 3))
    poche = unir(*[boite((s * 0.44, -0.62, 0.33), (0.17, 0.045, 0.03), 0.02, rot(-8, s * 36, s * 7)) for s in (-1, 1)])
    boutons = unir(*[oeuf((0.13, y, 0.31 + 0.055 * (0.5 - y)), (0.05, 0.05, 0.028)) for y in (0.38, 0.0, -0.40)])
    cintre = unir(chemin([(0, 1.0, 0), (0, 1.30, 0), (0.10, 1.42, 0), (0.09, 1.55, 0), (-0.02, 1.60, 0), (-0.10, 1.52, 0)], [0.026] * 6), chemin([(-0.4, 0.92, 0), (0, 1.10, 0), (0.4, 0.92, 0)], [0.035] * 3))
    g = "b4b2b8"
    m = scene([(creux, g), (manches_, g), (rev, "9c9aa4"), (col, "9c9aa4"), (poche, "9c9aa4"), (boutons, "77747f"), (cintre, "8d7a68")], (0.75, 0.25, 8.6), (0, -0.26, 0), 30)
    p.d_apres(m, p.tache(0.5, 0.46, 0.60, 0.54, 0.06), 0.5, teinte=(196, 192, 200), tons=1.1, large=(0.50, 0.48))
    p.t([(330, 112), (470, 96), (640, 102)], None, 2.2)          # (le clou, la planche)
    p.ecrit(300, 952, "aucune couleur.", 42, -4)
    p.t([(196, 978), (300, 972), (410, 966)], None, 1.8)
    p.fini(3)


def galerie(_):
    p = Page(5)
    mur = lambda q: -(np.hypot(q[:, 0], q[:, 2]) - 6.0)      # (la salle est ronde : on est dedans)
    sol = lambda q: q[:, 1] + 1.9
    plinthe = lambda q: np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - 5.95) - 0.10, np.maximum(np.abs(q[:, 1] + 1.70) - 0.22, -np.inf))
    cimaise = lambda q: np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - 5.95) - 0.10, np.abs(q[:, 1] - 2.55) - 0.09)

    def cadre(a, y, l, h, e=0.13, pend=0.0):
        """Un cadre doré, vide, pendu par deux ficelles ; on voit le mur au travers."""
        R = rot(0, a, 0) @ rot(-5, 0, pend)
        c = rot(0, a, 0) @ V(0, y, -5.72)
        loc = lambda q: (q - c) @ R

        def f(q):
            u = loc(q)
            d = np.maximum(np.abs(u[:, 0]) - l, np.abs(u[:, 1]) - h)
            return np.maximum(np.maximum(d, -(np.maximum(np.abs(u[:, 0]) - l + 2 * e, np.abs(u[:, 1]) - h + 2 * e))), np.abs(u[:, 2]) - 0.06 - 0.035 * np.cos((d + e) / e * 3.1)) * 0.85
        clou = rot(0, a, 0) @ V(0, y + h + 0.42, -5.86)
        coins = [c + R @ V(s * l * 0.62, h, 0) for s in (-1, 1)]
        return [(f, "e2b24a"), (unir(*[boudin(clou, k, 0.018) for k in coins], boule(clou, 0.05)), "8d7a68")]
    O = []
    for (a, y, l, h, t) in ((34, 0.92, 0.66, 0.84, 1.5), (13, 0.52, 0.80, 0.56, 0), (-11, 0.86, 0.62, 0.92, -1), (-34, 0.55, 0.86, 0.62, 3.5), (17, 1.92, 0.42, 0.32, 0), (-31, 1.80, 0.36, 0.30, 0)):
        O += cadre(a, y, l, h, pend=t)
    banc = unir(boite((0.1, -1.32, -3.2), (1.15, 0.06, 0.30), 0.03), *[chemin([(0.1 + s * 0.92, -1.36, -3.2 + z * 0.2), (0.1 + s * 1.0, -1.88, -3.2 + z * 0.26)], [0.055, 0.045]) for s in (-1, 1) for z in (-1, 1)])
    # et un cadre qui attend par terre, contre le mur
    O += cadre(-52, -1.02, 0.60, 0.74, pend=4)[:1]
    m = scene([(mur, "a9b89a"), (sol, "c9955f"), (plinthe, "b98452"), (cimaise, "efe2c4"), (banc, "a5764c")] + O, (0.5, 0.45, 3.4), (-0.12, 0.22, -5), 47, soleil=(0.5, 0.85, 0.75), ombre=False)
    p.d_apres(m, p.tache(0.5, 0.48, 0.52, 0.45, 0.14), 0.62)
    p.ecrit(420, 950, "vide. pour l'instant.", 42)
    p.fini(4)


def maison(d):
    p = Page(6)
    p.d_apres(vue(d, "maison"), p.tache(0.5, 0.47, 0.50, 0.45, 0.16))
    p.t([(140, 950), (140, 890)], None, 2.6); p.t([(122, 912), (140, 888), (158, 912)], None, 2.6)
    p.ecrit(330, 925, "le haut, c'est ici !", 40)
    p.fini(5)


def ciel(d):
    p = Page(7)
    m = vue(d, "ciel", (0.04, 0.17, 1.0, 0.86))
    # le ciel reste du papier : on ne garde que l'île (tout ce qui n'est pas bleu ou blanc de nuage)
    c = m["couleur"]
    ile = gaussian_filter(median_filter((c[..., 1] > c[..., 2] + 0.05).astype(float), 25), 2.0)
    trou = gaussian_filter((distance_transform_edt(ile < 0.5) < 3).astype(float), 1.5)
    y, x = np.mgrid[0:H, 0:L]
    etang = np.exp(-(((x / L - 0.20) / 0.145) ** 2 + ((y / H - 0.655) / 0.115) ** 2) ** 3)
    ile = np.clip(np.maximum(np.maximum(ile, trou), etang), 0, 1)
    m["masque"] = ile
    p.d_apres(m, p.tache(0.5, 0.48, 0.62, 0.52, 0.05) * ile, 0.85, tons=0.8, large=(0.56, 0.50))
    # l'île a une épaisseur : quelques hachures dessous, et des nuages en trois traits
    for (cx, cy, k) in ((130, 86, 0.9), (875, 96, 0.8), (110, 880, 0.9), (640, 948, 0.8)):
        q = [(cx - 90 * k, cy), (cx - 82 * k, cy - 22 * k), (cx - 50 * k, cy - 26 * k), (cx - 30 * k, cy - 48 * k), (cx + 12 * k, cy - 48 * k), (cx + 34 * k, cy - 26 * k), (cx + 74 * k, cy - 24 * k), (cx + 92 * k, cy)]
        p.t(q, None, 2.4); p.t([(cx - 60 * k, cy + 10 * k), (cx + 66 * k, cy + 10 * k)], None, 1.6)
    p.ecrit(330, 962, "d'ici, tout paraît simple", 38)
    p.fini(6)


def arche(_):
    p = Page(8)
    f = unir(chemin([(-1.75, -2.2, 0), *[(-1.68 * math.cos(math.radians(a)), -0.35 + 1.75 * math.sin(math.radians(a)), 0) for a in range(0, 181, 15)], (1.75, -2.2, 0)], [0.50] + [0.38] * 13 + [0.50]))

    def pierre(q):
        a = np.arctan2(q[:, 1] + 0.4, q[:, 0])
        s = np.where(q[:, 1] > -0.4, a * 1.9, np.where(q[:, 0] > 0, q[:, 1] + 0.4, math.pi * 1.9 - q[:, 1] - 0.4))
        joint = np.abs((s / 0.62) % 1 - 0.5)
        return f(q) + 0.045 * np.clip((joint - 0.43) / 0.05, 0, 1) + 0.02 * np.sin(q[:, 0] * 5 + 1) * np.sin(q[:, 1] * 4) * np.sin(q[:, 2] * 5)
    fond = lambda q: q[:, 1] + 2.0 - 0.16 * np.sin(q[:, 0] * 0.9 + 1) * np.cos(q[:, 2] * 0.8) - 0.03 * np.sin(q[:, 0] * 7 + 1.3 * np.sin(q[:, 2] * 2))
    alg = []
    g = np.random.default_rng(4)
    for (x, z, n) in ((-2.5, 0.9, 5), (2.45, 0.5, 4), (-1.0, 1.7, 3), (1.4, -1.2, 4)):
        for i in range(n):
            a, h = g.uniform(0, 6.28), g.uniform(0.8, 1.7)
            alg.append(chemin([(x + 0.12 * i, -2.1, z), (x + 0.12 * i + 0.10 * math.cos(a), -2.0 + h * 0.4, z), (x + 0.12 * i - 0.10 * math.cos(a), -2.0 + h * 0.75, z), (x + 0.12 * i + 0.16 * math.cos(a), -2.0 + h, z)], [0.06, 0.055, 0.045, 0.015]))
    cail = unir(oeuf((-0.7, -1.95, 1.3), (0.34, 0.20, 0.28)), oeuf((0.75, -1.98, 1.6), (0.22, 0.15, 0.2)), oeuf((2.9, -1.95, 1.3), (0.4, 0.26, 0.3)))
    eclat = lambda q: (np.abs(q[:, 0] - 0.02) * 1.6 + np.abs(q[:, 1] + 0.35) * 0.95 + np.abs(q[:, 2]) * 1.6 - 0.46) * 0.5
    poi = []
    for (x, y, z, s) in ((-0.55, 0.45, 0.8, 1), (0.75, 0.05, 0.9, -1), (0.35, 0.85, 0.7, 1)):
        poi += [oeuf((x, y, z), (0.17, 0.085, 0.05)), oeuf((x - s * 0.21, y, z), (0.07, 0.09, 0.02), rot(0, 0, 0))]
    m = scene([(pierre, "d6cfae"), (fond, "e6d6b0"), (unir(*alg), "7fae6a"), (cail, "b9b2a4"), (eclat, "f2c84a"), (unir(*poi), "e98a5c")], (1.5, 0.1, 9.6), (0, -0.05, 0), 36, soleil=(-0.3, 0.9, 0.45), loin=16)
    m["masque"][:] = np.where(m["bords"][0] > 15.5, 0, m["masque"])
    p.d_apres(m, p.tache(0.5, 0.52, 0.48, 0.43, 0.10), 0.75)
    y, x = np.mgrid[0:H, 0:L]                                 # l'eau : un lavis bleu, plus pâle en haut, et des rayons
    z = gaussian_filter((p.tache(0.5, 0.50, 0.47, 0.42, 0.05) + doux(p.g, 40, 0.3) > 0.5).astype(float), 2)
    ray = 0.5 + 0.5 * np.sin((x / L * 1.0 + (y / H) * 0.35) * 26 + 2 * np.sin((x / L + y / H * 0.35) * 9))
    b = (0.24 + 0.30 * y / H - 0.12 * ray * np.clip(1.1 - y / H * 1.3, 0, 1)) * z
    p.lavis *= 1 - (1 - np.array([104, 160, 196]) / 255) * b[..., None] * 0.95
    for k, yy in enumerate((92, 108, 122)):
        p.t([(120 + 30 * k + u * 44, yy + 7 * math.sin(u * 1.4 + k)) for u in range(0, 17 - k)], None, 2.0)
    p.ecrit(300, 948, "personne n'ira la chercher là", 38)
    p.fini(7)


def horloge(d):
    p = Page(9)
    p.d_apres(vue(d, "horloge", (0.04, 0.0, 0.96, 0.90)), p.tache(0.5, 0.46, 0.48, 0.44, 0.16))
    p.ecrit(330, 948, "toutes les heures, sauf une", 40)
    for k in range(2):
        p.t([(MINUIT[0] + (40 + 3 * k) * math.cos(a), MINUIT[1] + (30 + 2 * k) * math.sin(a)) for a in np.linspace(0.4 + k, 7.0 + k, 24)], ROUGE, 4.5, False)
    p.fini(8)


def clochers(d):
    p = Page(10)
    m = vue(d, "clochers", (0.02, 0.03, 0.98, 0.80))
    k = int(H * 0.545)                                        # en haut, le vrai ; en bas, l'autre, à l'envers, un peu plus long
    for c in ("lum", "couleur"):
        a = m[c]
        haut = np.asarray(Image.fromarray((np.clip(a[int(H * 0.0):int(H * 0.86)], 0, 1) * 255).astype("uint8")).resize((L, k), Image.LANCZOS), float) / 255
        b = haut.copy()
        b[:] = haut
        bas = haut[::-1][:H - k]
        s = np.concatenate([haut, bas], 0)
        yy, xx = np.mgrid[0:H, 0:L].astype(float)
        o = np.where(yy > k, 5.0 * np.sin((yy - k) / 13.0) * np.clip((yy - k) / 60, 0, 1), 0)
        m[c] = np.stack([map_coordinates(s[..., j], [yy, xx + o], order=1, mode="nearest") for j in range(3)], -1) if s.ndim == 3 else map_coordinates(s, [yy, xx + o], order=1, mode="nearest")
    p.d_apres(m, p.tache(0.5, 0.49, 0.46, 0.46, 0.14), 0.6)
    y, x = np.mgrid[0:H, 0:L]
    z = p.tache(0.5, 0.62, 0.44, 0.34, 0.1) * (y > k)
    p.lavis *= 1 - (1 - np.array([120, 166, 206]) / 255) * (z * 0.42)[..., None]
    X, Y = 705, 548                                           # et un petit bonhomme, entre les deux
    p.t([(X + 13 * math.cos(a / 5), Y - 62 + 10 * math.sin(a / 5)) for a in range(0, 34)], None, 3.2)
    p.t([(X, Y - 51), (X, Y - 24), (X - 12, Y)], None, 3.4); p.t([(X, Y - 24), (X + 12, Y)], None, 3.4); p.t([(X - 20, Y - 48), (X, Y - 42), (X + 22, Y - 56)], None, 3.4)
    p.fini(9)


def vent(d):
    p = Page(11)
    p.d_apres(vue(d, "lac", (0.0, 0.10, 1.0, 0.86)), p.tache(0.5, 0.54, 0.50, 0.40, 0.18), 0.55, contours=0.8, tons=0.8)
    def boucle(x, y, l, r, s=1):
        P = [(x + l * u, y + 10 * math.sin(u * 5) * s) for u in np.linspace(0, 1, 14)]
        x1, y1 = P[-1]
        return P + [(x1 + r * math.sin(a) * (1 - a / 9), y1 - r * 0.78 * (1 - math.cos(a)) * (1 - a / 14)) for a in np.linspace(0.2, 5.2, 26)]
    for (x, y, l, r) in ((70, 262, 600, 74), (150, 330, 640, 88), (90, 400, 470, 58)):
        p.t(boucle(x, y, l, r), (96, 132, 178), 6.5)
        p.t(boucle(x + 6, y + 7, l, r), None, 1.8, False)
    for (x, y, a) in ((560, 200, 20), (820, 420, -30), (300, 300, 50), (690, 470, 10)):       # trois feuilles qui passent
        u, v = math.cos(math.radians(a)) * 20, math.sin(math.radians(a)) * 16
        p.t([(x - u, y - v), (x - v * 0.5, y + u * 0.36), (x + u, y + v), (x + v * 0.5, y - u * 0.36), (x - u, y - v)], (110, 150, 78), 4)
    p.ecrit(300, 948, "le vent, en trois traits", 42)
    p.fini(10)


def barque(_):
    p = Page(12)
    lar = lambda x: 0.62 * np.sqrt(np.clip(1 - (np.abs(x) / 1.75) ** 2.6, 0, 1))
    pont = lambda x: 0.36 + 0.30 * (np.abs(x) / 1.75) ** 2.2

    def coque(q):
        y = np.clip((q[:, 1] + 0.30) / (pont(q[:, 0]) + 0.30), 0, 1)
        w = lar(q[:, 0]) * (0.45 + 0.55 * y ** 0.6)
        return np.maximum((np.abs(q[:, 2]) - w) * 0.55, np.maximum(q[:, 1] - pont(q[:, 0]), -0.30 - q[:, 1]) * 0.8)
    vide = lambda q: np.maximum(coque(q), -np.maximum(np.maximum((np.abs(q[:, 2]) - lar(q[:, 0]) * 0.86) * 0.55, np.abs(q[:, 0]) - 1.60), -0.12 - q[:, 1]))
    clins = lambda q: vide(q) - 0.016 * np.clip(((q[:, 1] - 0.3 * (np.abs(q[:, 0]) / 1.75) ** 2.2 + 0.3) * 5.2) % 1 - 0.1, 0, 1)
    liston = lambda q: np.maximum(np.abs(q[:, 1] - pont(q[:, 0]) - 0.01) - 0.045, (np.abs(np.abs(q[:, 2]) - lar(q[:, 0]) * 0.965) - 0.055) * 0.55) * 0.9
    bancs = unir(boite((-0.75, 0.22, 0), (0.16, 0.035, 0.50), 0.02), boite((0.45, 0.22, 0), (0.17, 0.035, 0.55), 0.02))
    grande = unir(boudin((-0.10, 0.62, 0.20), (-1.55, -0.32, 1.55), 0.040), oeuf((-1.78, -0.46, 1.77), (0.30, 0.035, 0.12), rot(0, 43, 25)))
    petite = unir(boudin((0.62, 0.55, 0.28), (1.10, 0.06, 1.10), 0.026), oeuf((1.19, -0.02, 1.24), (0.15, 0.022, 0.07), rot(0, -58, 22)))
    eau = lambda q: q[:, 1] + 0.12 - 0.018 * np.sin(q[:, 0] * 5 + 2 * np.sin(q[:, 2] * 1.4)) * np.sin(q[:, 2] * 6 + q[:, 0])
    corde = chemin([(1.72, 0.62, 0), (2.05, 0.30, 0.15), (2.45, 0.02, 0.30), (2.9, -0.08, 0.35)], [0.022] * 4)
    m = scene([(clins, "d08a56"), (liston, "f3e3c4"), (bancs, "b9794a"), (grande, "e8c690"), (petite, "e2655a"), (eau, "9cc6e0"), (corde, "e0cda0")], (-2.6, 3.1, 8.0), (0.25, 0.0, 0.35), 42, loin=24)
    p.d_apres(m, p.tache(0.5, 0.49, 0.48, 0.36, 0.16), 0.75, tons=0.9, large=(0.47, 0.34))
    p.ecrit(250, 800, "une grande", 40, -6)
    p.ecrit(750, 760, "une petite", 40, 5)
    p.fini(11)


TOUT = [chien, chambre, poisson, manteau, galerie, maison, ciel, arche, horloge, clochers, vent, barque]
if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    noms = sys.argv[2:]
    for f in TOUT:
        if not noms or f.__name__ in noms:
            f(sys.argv[1])
    print()
