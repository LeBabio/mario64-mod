"""Les six croquis de Garance, à côté des maquettes du Grand Pays : la table telle qu'il faut la peindre, dessinée au crayon.
1. des photos des tables, dans leur bon état :  python3 croquis_carte.py photos <godot> <dossier>
2. le dessin :                                  python3 croquis_carte.py <dossier>      -> assets/textures/croquis_carte_0..5.webp
Le crayon est gris (tout est gris tant qu'on n'a pas les couleurs) ; chaque couleur attendue est un signe : des vagues, des épis, une bosse, de l'air qui monte."""
import json
import math
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as flou

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "textures")
W, H = 800, 600
K = 2                                                          # on dessine en double, puis on réduit


def etats():
    d = json.load(open(os.path.join(ICI, "..", "assets", "niveaux", "grandpays.json")))
    return {m["id"]: m["croquis"] for m in d["maquettes"]}


def photos(godot, dossier):
    os.makedirs(dossier, exist_ok=True)
    L = ["table_nue:%d:tout+e@%s" % (i, ",".join("%s=%s" % q for q in c.items())) for i, c in etats().items()]
    env = dict(os.environ)
    P = []
    for i in range(0, 6, 3):
        P = [subprocess.Popen(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", godot, "--path", os.path.join(ICI, ".."), "--resolution", "1920x1080", "--audio-driver", "Dummy", "--", "--captures", dossier, n], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for n in L[i:i + 3]]
        for p in P:
            p.wait()


class Crayon:
    """Une main qui tremble un peu, et qui repasse deux fois."""
    def __init__(self, graine):
        self.im = Image.new("L", (W * K, H * K), 0)
        self.d = ImageDraw.Draw(self.im)
        self.g = np.random.default_rng(graine)

    def trait(self, pts, ep=2.6, force=235, fois=2):
        P = np.array(pts, float) * K
        n = max(2, int(np.hypot(*np.diff(P, axis=0).T).sum() / 9))
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
        u = np.linspace(0, s[-1], n)
        Q = np.stack([np.interp(u, s, P[:, 0]), np.interp(u, s, P[:, 1])], 1)
        for _ in range(fois):
            b = np.cumsum(self.g.normal(0, 0.55, Q.shape), axis=0)
            b -= np.linspace(0, 1, n)[:, None] * b[-1]
            R = Q + b * 0.6 + self.g.normal(0, 1.4, 2)
            for a, c in zip(R[:-1], R[1:]):
                e = ep * K * self.g.uniform(0.7, 1.1)
                self.d.line([tuple(a), tuple(c)], fill=int(force * self.g.uniform(0.8, 1.0)), width=max(1, int(round(e))))


def signe(c, couleur, o, rx, ry):
    """rx : le rayon de la parcelle vers la droite ; ry : vers le haut de l'image."""
    (x, y), g = o, c.g
    if couleur == "bleu":
        for j, v in enumerate((-0.52, -0.16, 0.20, 0.56)):
            l = rx * 0.80 * math.sqrt(1 - v * v)
            u = np.linspace(-l, l, 60)
            c.trait(np.stack([x + u, y + v * ry - np.abs(np.sin(u / rx * 5.2 + j)) * ry * 0.20], 1), 2.4)
    elif couleur == "jaune":
        for _ in range(26):
            a, r = g.uniform(0, 6.283), math.sqrt(g.uniform(0, 1)) * 0.86
            px, py = x + math.cos(a) * r * rx, y + math.sin(a) * r * ry
            h, p = 25 * g.uniform(0.85, 1.15), g.uniform(-4, 4)
            c.trait([(px, py), (px + p * 0.4, py - h * 0.5), (px + p, py - h)], 1.7, fois=1)
            for k in range(4):
                q = 0.62 + 0.12 * k
                bx, by = px + p * q, py - h * q
                c.trait([(bx, by), (bx - 4.4, by - 5.0)], 1.9, fois=1)
                c.trait([(bx, by), (bx + 4.4, by - 5.0)], 1.9, fois=1)
    elif couleur == "vert":
        u = np.linspace(-1, 1, 50)
        for k, (e, h) in enumerate(((1.0, 1.55), (0.72, 1.18), (0.44, 0.80))):
            c.trait(np.stack([x + u * rx * e, y + ry * 0.45 * e - (1 - u * u) ** 1.3 * ry * h], 1), 2.8 if k == 0 else 1.7, 235 if k == 0 else 170)
        for q in (-0.45, 0.05, 0.5):                           # de l'herbe, sur la bosse
            px, py = x + q * rx, y - ry * 1.10 * (1 - q * q) + ry * 0.45
            for p in (-4, 0, 4):
                c.trait([(px, py), (px + p, py - 9)], 1.5, fois=1)
    elif couleur == "rouge":
        for q in (-0.55, 0.0, 0.55):
            v = np.linspace(0, 1, 60)
            c.trait(np.stack([x + q * rx + np.sin(v * 12 + q * 4) * rx * 0.13 * (1 - 0.3 * v), y + ry * 0.35 - v * ry * 2.3], 1), 2.4)
            a = (x + q * rx + math.sin(12 + q * 4) * rx * 0.09, y + ry * 0.35 - ry * 2.3)
            c.trait([(a[0] - 8, a[1] + 10), (a[0], a[1] - 2), (a[0] + 8, a[1] + 10)], 2.4)
        b = (x + rx * 0.28, y - ry * 2.65)                      # et quelqu'un qui plane, tout en haut
        c.trait([(b[0] - 24, b[1] - 7), (b[0] - 12, b[1] - 13), (b[0], b[1]), (b[0] + 12, b[1] - 13), (b[0] + 24, b[1] - 7)], 2.6)


def dessine(i, dossier, attendu):
    f = [x for x in os.listdir(dossier) if x.startswith("table_nue_%d_" % i) and x.endswith(".png")][0]
    P = json.load(open(os.path.join(dossier, "croquis_%d.json" % i)))
    im = Image.open(os.path.join(dossier, f)).convert("RGB")
    k = im.width / 1280.0 if max(q[0] for q in P["bord"]) < 1290 and im.width > 1290 else 1.0      # (les points sont donnés à l'échelle de l'interface)
    B = np.array(P["bord"]) * k
    (x0, y0), (x1, y1) = B.min(0), B.max(0)
    e = min((W - 70) / (x1 - x0), (H - 150) / (y1 - y0))
    o = np.array([(x0 + x1) / 2 - W / e / 2, (y0 + y1) / 2 - (H + 62) / e / 2])
    R = im.crop((int(o[0]), int(o[1]), int(o[0] + W / e), int(o[1] + H / e))).resize((W * K, H * K), Image.LANCZOS)
    a = np.asarray(R, float) / 255
    # le masque : la table, et ce qui en dépasse vers le haut
    m = Image.new("L", (W * K, H * K), 0)
    md = ImageDraw.Draw(m)
    Q = [tuple((p - o) * e * K) for p in B]
    md.polygon(Q, fill=255)
    md.polygon([(x, y - 74 * K) for (x, y) in Q], fill=255)
    xs = [q[0] for q in Q]
    ym = sum(q[1] for q in Q) / len(Q)
    md.rectangle((min(xs), ym - 74 * K, max(xs), ym), fill=255)
    m = flou(np.asarray(m, float) / 255, 12)
    # le crayon : les bords (la lumière, puis les couleurs), et des hachures dans les ombres
    y = a @ [0.35, 0.5, 0.15]
    y = flou(y, 0.7)
    t = np.clip((flou(y, 5.0) - y) * 5.2, 0, 1)
    for c in range(3):
        q = flou(a[..., c], 1.6)
        t = np.maximum(t, np.clip((np.hypot(*np.gradient(q)) - 0.012) * 13, 0, 0.75))
    yy, xx = np.mgrid[0:H * K, 0:W * K]
    ombre = np.clip((0.62 - flou(y, 7)) * 1.8, 0, 1)
    h = (np.sin((xx + yy) * 0.62 + 2.2 * np.sin(yy * 0.011)) > 0.25).astype(float)
    t = np.maximum(t, flou(h, 0.9) * ombre * 0.42)
    t *= m
    g = np.random.default_rng(90 + i)
    # les parcelles : le dessin de la photo s'efface, le signe prend sa place
    c = Crayon(i)
    for n, coul in attendu.items():
        p, d, h_ = [(np.array(v) * k - o) * e for v in P[n]]
        rx, ry = np.hypot(*(d - p)), np.hypot(*(h_ - p))
        if n != "riviere":
            r2 = ((xx / K - p[0]) / (rx * 1.02)) ** 2 + ((yy / K - p[1]) / (ry * 1.02)) ** 2
            t *= 1 - 0.92 * np.clip((1.12 - r2) * 6, 0, 1) * (1 if coul != "vert" else 0.9)
            w = np.linspace(0, 6.283, 90)
            for s in range(0, 90, 6):
                u = w[s:s + 4]
                c.trait(np.stack([p[0] + np.cos(u) * rx, p[1] + np.sin(u) * ry], 1), 1.7, 190, 1)
        else:
            rx, ry = rx * 1.7, ry * 1.25
        signe(c, coul, p, rx, ry)
    grain = np.clip(0.62 + 0.55 * flou(g.uniform(0, 1, t.shape), 0.9) + 0.5 * (flou(g.uniform(0, 1, t.shape), 2.4) - 0.5), 0, 1)
    s = flou(np.asarray(c.im, float) / 255, 0.8)
    t = 1 - (1 - np.clip(t, 0, 1) * 0.72 * grain) * (1 - s * (0.72 + 0.28 * grain))
    papier = 0.5 + (flou(g.uniform(0, 1, t.shape), 1.4) - 0.5) * 0.35 + (flou(g.uniform(0, 1, t.shape), 26) - 0.5) * 3.0
    fond = np.array([0.955, 0.915, 0.825]) + (papier[..., None] - 0.5) * 0.06
    gris = np.array([0.24, 0.235, 0.25])
    r = fond * (1 - t[..., None]) + gris * t[..., None]
    r = Image.fromarray((np.clip(r, 0, 1) * 255).astype("uint8")).resize((W, H), Image.LANCZOS)
    r.save(os.path.join(SORTIE, "croquis_carte_%d.webp" % i), quality=88)
    return r


if __name__ == "__main__":
    if sys.argv[1] == "photos":
        photos(sys.argv[2], sys.argv[3])
    else:
        E = etats()
        L = [dessine(i, sys.argv[1], E[i]) for i in range(6)]
        if len(sys.argv) > 2:
            p = Image.new("RGB", (W * 3, H * 2))
            for i, r in enumerate(L):
                p.paste(r, (W * (i % 3), H * (i // 3)))
            p.save(sys.argv[2])
