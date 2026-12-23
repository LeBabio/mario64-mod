#!/usr/bin/env python3
"""Les douze croquis perdus de Garance : des pages de carnet, dessinées au crayon.   python3 outils/croquis.py"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "croquis")
L, H, K = 384, 496, 2


class Page:
    def __init__(self, graine):
        self.g = np.random.default_rng(graine)
        y, x = np.mgrid[0:H * K, 0:L * K]
        n = np.asarray(Image.fromarray((self.g.random((H // 4, L // 4)) * 255).astype("uint8")).resize((L * K, H * K), Image.BICUBIC), float) / 255
        p = np.array([250, 243, 226]) + (n[..., None] - 0.5) * 9
        p -= 16 * np.clip(np.maximum(np.abs(x / (L * K) - 0.5), np.abs(y / (H * K) - 0.5)) * 2 - 0.86, 0, 1)[..., None] / 0.14 * np.array([0.6, 0.9, 1.3])
        self.im = Image.fromarray(np.clip(p, 0, 255).astype("uint8"))
        self.d = ImageDraw.Draw(self.im, "RGBA")

    def t(self, pts, c=(84, 72, 92), e=3.4, deux=True):
        """Un trait de crayon : il tremble un peu, et on repasse dessus."""
        P = np.array(pts, float)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        n = max(2, int(s[-1] / 7))
        q = np.column_stack([np.interp(np.linspace(0, s[-1], n), s, P[:, i]) for i in (0, 1)])
        for k in range(2 if deux else 1):
            u = np.cumsum(self.g.normal(0, 0.45, q.shape), axis=0)
            u -= np.linspace(0, 1, n)[:, None] * u[-1]
            r = (q + u + self.g.normal(0, 0.8, 2)) * K
            for a, b in zip(r[:-1], r[1:]):
                self.d.line([tuple(a), tuple(b)], fill=c + (int(self.g.uniform(130, 215)),), width=max(1, int(e * K * self.g.uniform(0.32, 0.55))))

    def rond(self, x, y, rx, ry=None, a0=0, a1=360, **k):
        ry = ry or rx
        self.t([(x + rx * math.cos(math.radians(a)), y + ry * math.sin(math.radians(a))) for a in np.linspace(a0, a1 + (12 if a1 - a0 >= 360 else 0), 40)], **k)

    def hachures(self, x0, y0, x1, y1, pas=9, c=(84, 72, 92), pente=0.6):
        for x in np.arange(x0 - (y1 - y0) * pente, x1, pas):
            a, b = (x, y1), (x + (y1 - y0) * pente, y0)
            u0, u1 = max(0, (x0 - a[0]) / (b[0] - a[0])), min(1, (x1 - a[0]) / (b[0] - a[0]))
            if u1 > u0:
                self.t([(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u) for u in (u0, u1)], c=c, e=2.0, deux=False)

    def fini(self, n):
        self.t([(L - 62, H - 40), (L - 74, H - 46), (L - 82, H - 32), (L - 74, H - 20), (L - 60, H - 24), (L - 60, H - 32), (L - 70, H - 32)], e=2.6)      # G
        self.im.filter(ImageFilter.GaussianBlur(0.6)).resize((L, H), Image.LANCZOS).save(os.path.join(SORTIE, "c_%d.png" % n))


def boite3(p, x, y, l, h, d=26):
    p.t([(x, y), (x + l, y), (x + l, y + h), (x, y + h), (x, y)])
    p.t([(x, y), (x + d, y - d * 0.7), (x + l + d, y - d * 0.7), (x + l, y)])
    p.t([(x + l + d, y - d * 0.7), (x + l + d, y + h - d * 0.7), (x + l, y + h)])


def maison(p, x, y, k=1.0, s=1):
    q = lambda pts: [(x + a * k, y + b * k * s) for (a, b) in pts]
    p.t(q([(-70, 0), (-66, -90), (66, -90), (70, 0), (-70, 0)]))
    p.t(q([(-86, -84), (-40, -128), (0, -166), (44, -126), (86, -84), (-86, -84)]))
    p.t(q([(-18, 0), (-18, -44), (-8, -58), (8, -58), (18, -44), (18, 0)]))
    for u in (-44, 44):
        p.t(q([(u - 13, -34), (u - 13, -62), (u + 13, -62), (u + 13, -34), (u - 13, -34)]))
        p.t(q([(u, -34), (u, -62)]), e=2)
    p.t(q([(34, -134), (34, -170), (54, -170), (54, -118)]))


def clocher(p, x, y, k=1.0, s=1):
    q = lambda pts: [(x + a * k, y + b * k * s) for (a, b) in pts]
    p.t(q([(-30, 0), (-24, -130), (24, -130), (30, 0)]))
    p.t(q([(-34, -130), (0, -190), (34, -130), (-34, -130)]))
    p.rond(x, y - 100 * k * s, 13 * k)
    p.t(q([(0, -190), (0, -206)]))
    p.t(q([(-9, 0), (-9, -26), (0, -36), (9, -26), (9, 0)]))


def bonhomme(p, x, y, k=1.0):
    q = lambda pts: [(x + a * k, y + b * k) for (a, b) in pts]
    p.rond(x, y - 46 * k, 13 * k)
    p.t(q([(0, -33), (0, -12), (-9, 0)]))
    p.t(q([(0, -12), (9, 0)]))
    p.t(q([(-15, -18), (0, -28), (16, -34)]))


def dessins():
    os.makedirs(SORTIE, exist_ok=True)
    p = Page(1)                                              # le chien à cinq pattes, barré
    p.rond(180, 250, 92, 50)
    p.rond(280, 192, 38, 34)
    p.t([(262, 166), (252, 140), (276, 160)]); p.t([(300, 162), (318, 142), (312, 172)])
    p.rond(292, 188, 3); p.t([(312, 200), (322, 198)]); p.t([(284, 206), (298, 210), (310, 204)])
    for i in range(5):
        p.t([(110 + 34 * i, 288), (108 + 35 * i, 344), (120 + 35 * i, 346)])
    p.t([(92, 236), (62, 206), (50, 170)])
    p.t([(48, 118), (190, 250), (338, 382)], c=(200, 70, 56), e=6); p.t([(342, 120), (200, 246), (46, 380)], c=(200, 70, 56), e=6)
    p.fini(0)
    p = Page(2)                                              # la chambre
    p.t([(40, 110), (344, 110)]); p.t([(40, 110), (40, 400)]); p.t([(344, 110), (344, 400)]); p.t([(24, 400), (360, 400)])
    for x in (66, 232):
        for y in (210, 310):
            p.t([(x, y), (x + 92, y), (x + 92, y + 28), (x, y + 28), (x, y)]); p.rond(x + 17, y - 8, 14, 8)
        for u in (x - 4, x + 96):
            p.t([(u, 180), (u, 398)])
    p.rond(192, 176, 32); p.t([(192, 144), (192, 208)]); p.t([(160, 176), (224, 176)])
    p.hachures(176, 366, 214, 398)
    p.fini(1)
    p = Page(3)                                              # le poisson du puits
    p.t([(96, 150), (96, 430)]); p.t([(288, 150), (288, 430)]); p.rond(192, 150, 96, 22); p.t([(96, 430), (192, 446), (288, 430)])
    p.t([(110, 134), (110, 52), (192, 26), (274, 52), (274, 134)])
    p.rond(186, 306, 76, 104); p.t([(150, 400), (122, 430), (190, 414), (250, 432), (222, 400)]); p.rond(160, 256, 10); p.rond(210, 256, 10)
    p.t([(158, 284), (184, 296), (212, 284)])
    for y in (330, 352, 374):
        p.t([(140, y), (160, y + 8), (184, y), (208, y + 8), (230, y)], e=2)
    p.fini(2)
    p = Page(4)                                              # le manteau gris
    p.t([(150, 110), (120, 128), (84, 250), (112, 262), (134, 190), (122, 390), (262, 390), (250, 190), (272, 262), (300, 250), (264, 128), (234, 110), (192, 134), (150, 110)])
    p.t([(192, 134), (192, 390)]); p.hachures(126, 200, 258, 388, 8)
    for y in (190, 240, 290):
        p.rond(204, y, 5)
    p.t([(192, 60), (192, 84), (134, 112)]); p.t([(192, 84), (250, 112)]); p.rond(196, 54, 9, a0=-200, a1=70)
    p.fini(3)
    p = Page(5)                                              # la Galerie vide
    for (x, y, l, h) in ((50, 90, 120, 90), (206, 74, 126, 150), (62, 220, 92, 130), (196, 270, 140, 92)):
        p.t([(x, y), (x + l, y), (x + l, y + h), (x, y + h), (x, y)]); p.t([(x + 11, y + 11), (x + l - 11, y + 11), (x + l - 11, y + h - 11), (x + 11, y + h - 11), (x + 11, y + 11)], e=2)
        p.t([(x + l / 2 - 22, y), (x + l / 2, y - 18), (x + l / 2 + 22, y)], e=2)
    p.t([(20, 410), (364, 410)])
    p.fini(4)
    p = Page(6)
    maison(p, 192, 380, 1.55)
    p.t([(20, 382), (364, 384)])
    p.fini(5)
    p = Page(7)                                              # le jardin vu du ciel
    a = np.linspace(0, 2 * math.pi, 60)
    p.t([(192 + 140 * (1 + 0.09 * math.sin(3 * u + 1)) * math.cos(u), 250 + 150 * (1 + 0.07 * math.sin(4 * u)) * math.sin(u)) for u in a], e=5)
    p.rond(120, 330, 46, 36); p.hachures(84, 304, 156, 356, 12)
    p.rond(246, 180, 22); p.rond(246, 180, 12); p.t([(120, 176), (160, 176), (160, 208), (120, 208), (120, 176)]); p.t([(120, 176), (160, 208)], e=2)
    p.t([(192, 392), (186, 330), (200, 270), (180, 214), (160, 208)], e=2.4)
    for (x, y) in ((280, 300), (300, 326), (268, 338), (232, 118), (92, 230)):
        p.rond(x, y, 11)
    for (x, y, r) in ((340, 420, 12), (358, 448, 9)):
        p.rond(x, y, r)
    p.fini(6)
    p = Page(8)                                              # l'arche sous l'étang
    for r in (120, 82):
        p.t([(192 - r, 400), (192 - r, 250)] + [(192 + r * math.cos(u), 250 - r * math.sin(u)) for u in np.linspace(math.pi, 0, 24)] + [(192 + r, 400)])
    for u in np.linspace(0.15, math.pi - 0.15, 8):
        p.t([(192 + 82 * math.cos(u), 250 - 82 * math.sin(u)), (192 + 120 * math.cos(u), 250 - 120 * math.sin(u))], e=2)
    for y in (66, 84):
        p.t([(24 + 24 * i, y + 7 * (i % 2)) for i in range(15)], e=2.4)
    for (x, y, r) in ((180, 330, 6), (200, 300, 9), (188, 262, 5)):
        p.rond(x, y, r)
    p.fini(7)
    p = Page(9)                                              # les heures
    p.rond(192, 230, 140); p.rond(192, 230, 126)
    for i in range(1, 12):
        u = math.radians(30 * i - 90)
        p.t([(192 + 104 * math.cos(u), 230 + 104 * math.sin(u)), (192 + 120 * math.cos(u), 230 + 120 * math.sin(u))], e=5)
    p.t([(192, 230), (192, 142)], e=5); p.t([(192, 230), (188, 124)]); p.rond(192, 230, 8)
    p.rond(192, 118, 22, 18, c=(200, 70, 56), e=2.6)
    p.fini(8)
    p = Page(10)
    clocher(p, 192, 236, 0.92); clocher(p, 192, 262, 0.92, -1); p.t([(30, 249), (354, 249)]); p.t([(50, 260), (120, 258)], e=2); p.t([(270, 262), (340, 260)], e=2)
    bonhomme(p, 270, 247, 0.55)
    p.fini(9)
    p = Page(11)                                             # le vent
    for (y, l, r) in ((180, 210, 30), (250, 250, 38), (320, 170, 26)):
        p.t([(50, y), (50 + l * 0.6, y - 6), (50 + l, y)] + [(50 + l + r * math.sin(u), y - r + r * math.cos(u)) for u in np.linspace(0, 4.6, 18)], e=5)
    p.fini(10)
    p = Page(12)                                             # la barque
    p.t([(60, 260), (88, 330), (290, 330), (326, 256), (60, 260)]); p.t([(74, 282), (314, 280)], e=2)
    p.t([(120, 200), (170, 372)]); p.rond(174, 388, 9, 18); p.t([(238, 226), (262, 350)]); p.rond(264, 360, 6, 12)
    p.t([(24 + 24 * i, 356 + 7 * (i % 2)) for i in range(15)], e=2.4)
    p.fini(11)


if __name__ == "__main__":
    dessins()
