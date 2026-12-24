"""Le papier découpé : on dessine une silhouette en mètres (y vers le haut), on en garde la distance au bord.
Rouge : la silhouette ; vert : ce qui est en papier de soie, de couleur. 0,5 = le bord, une unité = 2 × PORTEE mètres."""
import math
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt

PORTEE = 0.5
DOSSIER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "theatre")


def courbe(P, n=10, ferme=False):
    """Une courbe douce par tous les points."""
    P = [np.array(p, float) for p in P]
    if ferme:
        P = [P[-1]] + P + [P[0], P[1]]
    else:
        P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    S = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(n):
            t = k / n
            S.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return S if ferme else S + [P[-2]]


class Feuille:
    def __init__(self, x0, y0, x1, y1, ppm=32, ss=3):
        self.b, self.ppm, self.ss = (x0, y0, x1, y1), ppm, ss
        self.e = ppm * ss
        self.t = (int(math.ceil((x1 - x0) * ppm)) * ss, int(math.ceil((y1 - y0) * ppm)) * ss)
        self.im, self.so = Image.new("L", self.t, 0), None
        self.d = ImageDraw.Draw(self.im)
        self.pile = []

    def soie(self, oui=True):
        """Les traits suivants : dans le papier de soie (ou de nouveau dans la silhouette)."""
        if self.so is None:
            self.so = Image.new("L", self.t, 0)
        self.d = ImageDraw.Draw(self.so if oui else self.im)
        return self

    def p(self, q):
        return ((q[0] - self.b[0]) * self.e, (self.b[3] - q[1]) * self.e)

    def poly(self, P, v=255):
        self.d.polygon([self.p(q) for q in P], fill=v)
        return self

    def rond(self, x, y, r, v=255, ry=None, a=0.0):
        ry = ry or r
        c, s = math.cos(a), math.sin(a)
        n = max(16, int(r * 40))
        self.poly([(x + r * math.cos(t) * c - ry * math.sin(t) * s, y + r * math.cos(t) * s + ry * math.sin(t) * c) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)], v)
        return self

    def boite(self, x0, y0, x1, y1, r=0.0, v=255):
        if r <= 0:
            return self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], v)
        P = []
        for (cx, cy, a0) in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
            P += [(cx + r * math.cos(math.radians(a0 + 15 * k)), cy + r * math.sin(math.radians(a0 + 15 * k))) for k in range(7)]
        return self.poly(P, v)

    def trait(self, P, w0, w1=None, v=255, doux=True, bout=True):
        """Un trait dont l'épaisseur va de w0 à w1 (diamètres)."""
        w1 = w0 if w1 is None else w1
        P = courbe(P, 8) if doux and len(P) > 2 else [np.array(q, float) for q in P]
        n = len(P)
        W = [w0 + (w1 - w0) * i / (n - 1) for i in range(n)]
        for i in range(n - 1):
            a, b = P[i], P[i + 1]
            u = b - a
            l = float(np.hypot(*u)) or 1e-6
            m = np.array([-u[1], u[0]]) / l
            self.poly([a + m * W[i] / 2, b + m * W[i + 1] / 2, b - m * W[i + 1] / 2, a - m * W[i] / 2], v)
            if i or bout:
                r = W[i] / 2 * self.e
                if r > 0.7:
                    x, y = self.p(a)
                    self.d.ellipse([x - r, y - r, x + r, y + r], fill=v)
        if bout:
            r = W[-1] / 2 * self.e
            x, y = self.p(P[-1])
            if r > 0.7:
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=v)
        return self

    def volute(self, x, y, r, w, a0=0.0, tours=1.4, sens=1, v=255, fin=0.12):
        """Une boucle qui s'enroule vers (x, y)."""
        n = 30
        P = []
        for i in range(n + 1):
            t = i / n
            a = a0 + sens * tours * 2 * math.pi * t
            q = r * (1 - (1 - fin) * t)
            P.append((x + q * math.cos(a), y + q * math.sin(a)))
        return self.trait(P, w, w * 0.45, v, doux=False)

    def feuille(self, x, y, l, a, large=0.42, v=255, nervure=True):
        """Une feuille d'arbre, de (x, y) vers l'angle a."""
        c, s = math.cos(a), math.sin(a)
        T = np.linspace(0, 1, 9)
        g = lambda t: large * l * math.sin(math.pi * t ** 0.8) * 0.5
        P = [(t * l, g(t)) for t in T] + [(t * l, -g(t)) for t in T[::-1]]
        self.poly([(x + p * c - q * s, y + p * s + q * c) for (p, q) in P], v)
        if nervure and l > 0.45:
            self.trait([(x + 0.18 * l * c, y + 0.18 * l * s), (x + 0.86 * l * c, y + 0.86 * l * s)], 0.045, 0.02, 0 if v else 255, doux=False, bout=False)
        return self

    def herbe(self, x0, x1, y, g, h=0.42, dru=9.0):
        """Des brins le long du sol ; y : une hauteur, ou une fonction de x."""
        Y = y if callable(y) else (lambda x: y)
        for x in np.arange(x0, x1, 1 / dru):
            x += g.uniform(-0.04, 0.04)
            k = h * g.uniform(0.35, 1.0) * (0.55 + 0.45 * math.sin(x * 1.3) ** 2)
            p = g.uniform(-0.5, 0.5) * k
            self.trait([(x, Y(x) - 0.1), (x + p * 0.3, Y(x) + k * 0.55), (x + p, Y(x) + k)], 0.075, 0.015, bout=False)
        return self

    def sdf(self, im):
        a = np.asarray(im) > 127
        if not a.any():
            return np.zeros((self.t[1] // self.ss, self.t[0] // self.ss), np.float32)
        d = (edt(a) if not a.all() else np.full(a.shape, 1e3)) - edt(~a)
        d = np.where(d > 0, d - 0.5, d + 0.5) / self.e
        s = self.ss
        return d.reshape(a.shape[0] // s, s, a.shape[1] // s, s).mean((1, 3))

    def garde(self, nom):
        os.makedirs(DOSSIER, exist_ok=True)
        code = lambda d: np.clip(np.round((0.5 + d / (2 * PORTEE)) * 255), 0, 255).astype(np.uint8)
        r = code(self.sdf(self.im))
        v = code(self.sdf(self.so)) if self.so is not None else np.zeros_like(r)
        Image.fromarray(np.dstack([r, v, np.zeros_like(r)])).save(os.path.join(DOSSIER, nom + ".png"), optimize=True)
        return [round(self.b[0], 3), round(self.b[3] - self.t[1] / self.e, 3), round(self.b[0] + self.t[0] / self.e, 3), round(self.b[3], 3)]
