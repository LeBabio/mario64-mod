#!/usr/bin/env python3
"""Le manuel du jeu : docs/manuel.pdf. Tout vient des fichiers du jeu (places, codes, nombres), sauf les phrases de manuel_textes.py.

  1. python3 outils/codes.py                                  les codes à jour
  2. outils/manuel_photos.sh <godot> <dossier>                les cartes, les vues, chaque chose toute seule (scripts/catalogue.gd), les écrans
  3. python3 outils/manuel.py <dossier>                       le PDF
"""
import collections
import datetime
import html
import json
import math
import os
import re
import subprocess
import sys

from PIL import Image, ImageEnhance

import codes
import manuel_textes as T
from codes import JEU, LETTRES, LIEUX, case, cadre, lire

PHOTOS = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "/tmp/manuel")
PDF = os.path.join(PHOTOS, "pdf")                              # les images allégées
SORTIE = os.path.join(JEU, "docs", "manuel.pdf")
D = json.load(open(os.path.join(PHOTOS, "donnees.json")))
TITRES = dict((a, b) for a, b in D["titres"])
TITRES.update(dernier="Le Grand Essai", dernier_nuit="L'Essai de la nuit", dernier_crayon="L'Essai au crayon", dernier_page="La première page")
FIN = ["dernier", "dernier_nuit", "dernier_crayon", "dernier_page", "maison_atelier"]
AVANT = [n for n in LIEUX if n not in FIN]
COUL = dict(E="#b87a00", P="#c2377f", C="#6b5b3a", O="#3c8a2e", A="#2b7fa8", G="#2b7fa8", H="#c2621b", N="#c0392b", I="#4d8a3c", S="#2461b0", M="#7a3fb8", B="#4a4552")
FOND = dict(Q="#bfe3ea", E="#ffe28a", P="#ffc0e0", C="#fff6e0", O="#c5efb0", A="#cbe9ff", G="#a9d6f5", H="#ffd0a0", N="#ffb3a6", I="#dcf5cf", S="#b9dcff", M="#e0c6ff", B="#ffffff")
TEINTE = dict(jaune="#f4b81f", bleu="#2f7fd0", vert="#5fa53c", rouge="#e2492f", violet="#8a63d2", orange="#f08a2c")
NT, NF, NJ, NS = codes.numeros(codes.TEXTURES, "T"), codes.numeros(codes.FIGURES, "F"), codes.sortes(), codes.numeros(codes.SONS, "SON")
os.makedirs(PDF, exist_ok=True)
L = {n: lire(n) for n in LIEUX}
CADRE = {n: cadre(L[n]) for n in LIEUX}


def e(s):
    return html.escape(str(s), quote=False)


# ---------------------------------------------------------------- les images : allégées, sur du papier
def image(src, large, cle=None, haut=None, clair=1.0, carre=None, fond=(251, 243, 226)):
    """une copie JPEG, au plus « large » pixels de large ; rend son adresse, ou None."""
    if not os.path.exists(src):
        return None
    cle = cle or os.path.basename(src).rsplit(".", 1)[0]
    f = os.path.join(PDF, "%s_%d.jpg" % (re.sub(r"\W", "_", cle), large))
    if not os.path.exists(f) or os.path.getmtime(f) < os.path.getmtime(src):
        im = Image.open(src).convert("RGBA")
        if carre:
            im = im.crop(carre)
        r = min(1.0, large / im.width, (haut or 9e9) / im.height)
        im = im.resize((max(1, round(im.width * r)), max(1, round(im.height * r))), Image.LANCZOS)
        p = Image.new("RGB", im.size, fond)
        p.paste(im, mask=im.split()[3])
        if clair != 1.0:
            p = ImageEnhance.Brightness(p).enhance(clair)
        p.save(f, quality=78 if large > 400 else 76, optimize=True)
    return "pdf/" + os.path.basename(f)


def photo(nom, large=260, **k):
    return image(os.path.join(PHOTOS, nom + ".png"), large, **k)


def img(u, cl="", alt=""):
    return '<img class="%s" src="%s" alt="%s">' % (cl, u, e(alt)) if u else '<div class="%s rien">pas de photo</div>' % cl


# ---------------------------------------------------------------- petites phrases
ETAPES_DIT = dict(nuit="après la Nuit Blanche", blanc_bourg="au retour du Blanc (chapitre 3)", bourg_sauve="une fois les cinq murs de papier brûlés", collines="Collines trouvées à pied", mine="Mine trouvée à pied", lanterne="à la fin du jeu, avec la lanterne",
                  galerie="une fois la Galerie ouverte par Safran", gratter="une fois le nom gratté", horloge="une fois l'horloge réglée", midi="quand il est midi", mission="pendant la veille", porte_nord="une fois la porte du nord ouverte", sepia="après la dernière page du Livre",
                  rayon="une fois le rayon poussé", tilleul="une fois le petit arbre colorié", soufflets="quand les trois soufflets marchent", miroirs="quand les trois miroirs sont réveillés", facades="les sept maisons repeintes", miel="les cinq pantins trouvés",
                  perles="toutes les perles du lieu", fusain1="course gagnée", fusain3="poursuite gagnée", mots="les quatre mots lus", portraits="les quatre portraits retrouvés", q_sienne="les six points de vue, puis Sienne", ronds_eau="les huit anneaux passés",
                  coloriage="les cinq dessins coloriés", constellation="les huit étoiles reliées", moutons="les sept moutons d'affilée", cauchemar="le chemin couru jusqu'au bout", defi_ballons="les dix ballons éclatés", niche="une fois la niche ouverte", biblio_haut="une fois en haut",
                  iles="après le bouton des nuages", bouilloire="après le bouton de la bouilloire", chapitre1="après le chapitre 1", chapitre3="après la Fête", chapitre4="après le chapitre 4", chapitre5="après le chapitre 5", chapitre6="après la fin")


def cond(s):
    r = []
    for ou in str(s).split("|"):
        m = []
        for x in ou.split("&"):
            if x.startswith("pigment:"):
                m.append("quand le %s est revenu" % x[8:])
            elif x.startswith("eclats:"):
                m.append("avec %s éclats" % x[7:])
            elif x.startswith("eclat:"):
                _, n, i = x.split(":")
                m.append("après l'éclat %s-E%d" % (LIEUX[n], int(i) + 1))
            elif x.startswith("page_livre_"):
                m.append("page %s dépliée" % x[11:])
            elif x.startswith("case_livre_"):
                m.append("dessin %d colorié" % (int(x[11:]) + 1))
            else:
                m.append(ETAPES_DIT.get(x, x.replace("_", " ")))
        r.append(" et ".join(m))
    return ", ou ".join(r)


def quand(o):
    r = []
    if "si" in o:
        r.append(cond(o["si"]))
    if "cote" in o:
        r.append("côté " + o["cote"])
    if "couches" in o:
        r.append("couche : " + ", ".join(("esquisse", "peinture", "blanc")[int(c) - 1] for c in o["couches"]))
    return " · ".join(r)


def ou(n, o):
    c = case(CADRE[n], o["pos"][0], o["pos"][2])
    return c


def h(o):
    return "%.0f" % o["pos"][1] if abs(o["pos"][1]) >= 0.5 else "0"


def code(c, plein=False):
    """VAL-E3 en étiquette de couleur"""
    l = re.sub(r"\d", "", c.split("-")[1]) if "-" in c else ""
    l = l if c.split("-")[0] in LIEUX.values() else "B"
    return '<b class="k" style="background:%s">%s</b>' % (FOND.get(l, "#fff"), e(c if plein else c))


def court(c):
    return c.split("-")[1]


def lien(n, t=None):
    return '<a href="#l_%s">%s</a>' % (n, e(t or TITRES[n]))


def table(tetes, lignes, cl="", larg=None):
    if not lignes:
        return ""
    c = "<colgroup>%s</colgroup>" % "".join('<col style="width:%s">' % x for x in larg) if larg else ""
    return '<table class="%s">%s<thead><tr>%s</tr></thead><tbody>%s</tbody></table>' % (
        cl, c, "".join("<th>%s</th>" % t for t in tetes), "".join("<tr>%s</tr>" % "".join("<td>%s</td>" % x for x in l) for l in lignes))


BOITE = '<i class="boite"></i>'


# ---------------------------------------------------------------- les cartes : la photo du ciel, le quadrillage, les étiquettes écartées
def ecarte(pts, larg, haut, W, H, tours=420):
    """pts : ancres (x, y) en mm. Rend la place des étiquettes (centres), sans qu'elles se couvrent, le plus près possible de leur point."""
    p = [[x, y - haut * 0.95] for x, y in pts]
    n = len(p)
    for t in range(tours):
        bouge = False
        for i in range(n):
            for j in range(i + 1, n):
                dx, dy = p[i][0] - p[j][0], p[i][1] - p[j][1]
                rx, ry = (larg[i] + larg[j]) / 2 + 0.35 - abs(dx), haut + 0.35 - abs(dy)
                if rx > 0 and ry > 0:
                    bouge = True
                    if rx * 0.55 < ry:
                        s = rx / 2 * (1 if dx > 0 or dx == 0 and i % 2 else -1)
                        p[i][0] += s; p[j][0] -= s
                    else:
                        s = ry / 2 * (1 if dy > 0 or dy == 0 and i % 2 else -1)
                        p[i][1] += s; p[j][1] -= s
        for i in range(n):
            k = 0.05 if t < tours * 0.7 else 0.0
            p[i][0] += (pts[i][0] - p[i][0]) * k
            p[i][1] += (pts[i][1] - haut * 0.95 - p[i][1]) * k
            p[i][0] = min(max(p[i][0], larg[i] / 2 + 0.3), W - larg[i] / 2 - 0.3)
            p[i][1] = min(max(p[i][1], haut / 2 + 0.3), H - haut / 2 - 0.3)
        if not bouge and t > tours * 0.7:
            break
    return p


def carte(n, objets, fond, taille=172, repere=None, police=2.35, grille=True, clair=1.0):
    """repere : pour une vue de côté, [ouest, haut, côté]"""
    c = repere or CADRE[n]
    u = photo(fond, 1400, clair=clair)
    s = ['<svg class="carte" viewBox="0 0 %g %g" style="width:%gmm;height:%gmm">' % (taille, taille, taille, taille), '<image href="%s" width="%g" height="%g"/>' % (u, taille, taille) if u else ""]
    if grille:
        for i in range(1, 8):
            q = taille * i / 8
            s.append('<path d="M%g 0V%gM0 %gH%g" stroke="#fff" stroke-opacity=".5" stroke-width=".28"/>' % (q, taille, q, taille))
        for i in range(8):
            q = taille * (i + 0.5) / 8
            s.append('<text x="%g" y="3.6" class="g">%s</text><text x="1.2" y="%g" class="g" text-anchor="start">%d</text>' % (q, "ABCDEFGH"[i], q + 1.2, i + 1))
    pts, noms = [], []
    for k, o in objets:
        x = (o["pos"][0] - c[0]) / c[2] * taille
        y = (c[1] - o["pos"][1]) / c[2] * taille if repere else (o["pos"][2] - c[1]) / c[2] * taille
        pts.append((min(max(x, 0.8), taille - 0.8), min(max(y, 0.8), taille - 0.8)))
        noms.append(k)
    ph = police
    larg = [len(k) * ph * 0.62 + 1.3 for k in noms]
    p = ecarte(pts, larg, ph + 0.95, taille, taille)
    for (x, y), (a, b), k in zip(pts, p, noms):
        l = k[0] if k[0] in COUL else "B"
        if math.hypot(a - x, b - y) > ph * 0.9:
            s.append('<path d="M%.2f %.2fL%.2f %.2f" stroke="#20182c" stroke-width=".55" stroke-opacity=".75"/><path d="M%.2f %.2fL%.2f %.2f" stroke="%s" stroke-width=".28"/>' % (x, y, a, b, x, y, a, b, FOND[l]))
        s.append('<circle cx="%.2f" cy="%.2f" r=".85" fill="%s" stroke="#20182c" stroke-width=".3"/>' % (x, y, COUL[l]))
    for (a, b), w, k in zip(p, larg, noms):
        l = k[0] if k[0] in COUL else "B"
        s.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx=".9" fill="%s" stroke="%s" stroke-width=".25"/><text x="%.2f" y="%.2f" font-size="%g" class="e">%s</text>' % (
            a - w / 2, b - (ph + 0.95) / 2, w, ph + 0.95, FOND[l], COUL[l], a, b + ph * 0.36, ph, k))
    s.append("</svg>")
    return "".join(s)


def genre(n, *l):
    return [o for o in L[n]["objets"] if o["genre"] in l]


def lettre(n, l):
    return sorted([o for o in L[n]["objets"] if "code" in o and court(o["code"])[0] in l], key=lambda o: (l.index(court(o["code"])[0]), int(court(o["code"])[1:])))


def coins(n):
    r = []
    for l, d in (("A", D["coins"]), ("G", D["seches"]), ("Q", D["huitres"])):
        for i, c in enumerate(d.get(n, [])):
            r.append(dict(genre={"A": "coin", "G": "seche", "Q": "grosse_huitre"}[l], pos=c[:3], code="%s-%s%d" % (LIEUX[n], l, i + 1), reste=c[3:]))
    return r


def variantes(n):
    """les images d'un même lieu : [(photo, titre, filtre)]"""
    if "reflet" in L[n]:
        return [("carte_%s_%d" % (n, k), t, lambda o, k=k: "cote" not in o or o["cote"] == ("matin", "soir")[k]) for k, t in enumerate(("Le matin", "Le soir"))]
    if L[n].get("couches"):
        return [("carte_%s_%d" % (n, k), t, lambda o, k=k: "couches" not in o or k in [int(c) for c in o["couches"]]) for k, t in ((1, "L'esquisse"), (2, "La peinture"), (3, "Le blanc"))]
    return [("carte_" + n, "", lambda o: True)]


PROFIL = {}
for n in LIEUX:
    q = os.path.join(PHOTOS, "profil_%s.json" % n)
    if os.path.exists(q):
        PROFIL[n] = json.load(open(q))


def page_carte(n, titre, fond, objets, liste, repere=None, id=None, police=2.35):
    cl = 1.9 if n == "dernier_nuit" else 1.0
    return '<section class="page plan"%s><h3>%s</h3><div class="deux"><div>%s</div><div class="cote" data-fit>%s</div></div></section>' % (
        ' id="%s"' % id if id else "", e(titre), carte(n, [(court(o["code"]) if o["code"][-1].isdigit() else o["code"], o) for o in objets], fond, repere=repere, clair=cl, police=police, grille=not repere), liste)


def photo_sorte(g, large=200):
    if g in ("gomme", "jumelle"):
        return figure_de(g)
    return photo("o_" + g, large) or figure_de(g)


def groupes(objs, n, avec=None):
    """« treille à lierre : M3 (C4), M7 (E2) »"""
    g = collections.OrderedDict()
    for o in objs:
        g.setdefault(o["genre"], []).append(o)
    s = []
    for k, l in g.items():
        s.append('<p><a href="#%s"><b>%s</b></a> %s</p>' % (NJ[k], e(T.SORTES[k][0]), " ".join('<span class="n">%s<i>%s</i></span>' % (court(o["code"]), ou(n, o)) for o in l)))
    return "".join(s)


def base(nom):
    return re.sub(r"\d+$", "", nom) if re.sub(r"\d+$", "", nom) and nom not in T.DECORS else nom


def decors(n):
    g = collections.OrderedDict()
    for b in L[n]["batis"]:
        g.setdefault(base(b["nom"]), []).append(b)
    return g


def matieres(l):
    r = []
    for b in l:
        for s in b["surfaces"]:
            t = s["tex"]
            c = NT.get("b_%s.png" % t) or NT.get("b_%s.webp" % t) or NT.get("@" + t)
            if c and c not in r:
                r.append(c)
    return sorted(r)


def nom_d(k):
    return T.DECORS.get(k, k.replace("_", " "))


def eclat_de(n, i):
    """ce que l'éclat remet en marche"""
    for o in L[n]["objets"]:
        if o.get("cle") == "eclat:%s:%d" % (n, i) and "dit" in o:
            return o
    return None


def commun(l):
    return {quand(o) for o in l}


def lieu(n, num):
    x, d, pre = T.LIEUX[n], L[n], LIEUX[n]
    nb = collections.Counter(o["genre"] for o in d["objets"])
    ob = d["objets"]
    r = []
    # ---- l'ouverture
    perles = collections.Counter(o["couleur"] for o in ob if o["genre"] == "perle")
    comptes = [("Éclats", nb["eclat"]), ("Perles", nb["perle"]), ("Croquis", nb["croquis"]), ("Objets à trouver", len(lettre(n, "O"))), ("Coins oubliés", len(D["coins"].get(n, []))), ("Gouttes sèches", len(D["seches"].get(n, []))), ("Grosses huîtres", len(D["huitres"].get(n, []))), ("Habitants", len(lettre(n, "H"))),
               ("Choses à regarder", nb["curieux"]), ("Ennemis", len(lettre(n, "N"))), ("Mécanismes", len(lettre(n, "M"))), ("Sorties, portes", len(lettre(n, "S"))), ("Décors", len(d["batis"])), ("Gouttes de peinture", nb["goutte"]), ("Arbres", nb["arbre"])]
    puces = lambda l: "<ul>%s</ul>" % "".join("<li>%s</li>" % codes_dans(q) for q in l) if l else ""
    r.append('<section class="page lieu" id="l_%s"><h2><span class="pre">%s</span> %s <small>%s</small></h2>%s<div class="deux haut"><div>'
             '<p class="quoi">%s</p><h4>Comment on y entre</h4><p>%s</p>%s%s</div><div><table class="comptes">%s</table>%s</div></div></section>' % (
                 n, pre, e(TITRES[n]), e(x["chap"]), img(photo("vue_" + n, 1280, carre=None), "vue", TITRES[n]), e(x["quoi"]), codes_dans(x["entree"]),
                 ("<h4>Ce qu'on vient y faire</h4>" + puces(x["faire"])) if x["faire"] else "", ("<h4>Les secrets</h4>" + puces(x["secrets"])) if x["secrets"] else "",
                 "".join("<tr><td>%s</td><td><b>%d</b></td></tr>" % q for q in comptes if q[1]),
                 "<p class='petit'>Perles : %s.</p>" % ", ".join("%d %s" % (k, PLUR[c] if k > 1 else SING[c]) for c, k in perles.items()) if perles else ""))
    # ---- les cartes
    cherche = lettre(n, "EPCO") + coins(n)
    vit = lettre(n, "SHIMN")
    v = variantes(n)
    petit = len(cherche) + len(vit) <= 26 and len(v) == 1
    def ex(l):
        s, g = [], collections.OrderedDict()
        for o in l:
            g.setdefault(nom_de(n, o), []).append(o)
        for t, q in g.items():
            s.append("<p>%s %s %s</p>" % (code(q[0]["code"]), t, " ".join(([] if len(q) == 1 else []) + ["<i>%s</i>" % ou(n, q[0])] + ['<span class="n">· %s<i>%s</i></span>' % (court(o["code"]), ou(n, o)) for o in q[1:]])))
        return "".join(s)
    per = lambda l: '<h4>Perles</h4><p class="serre">%s</p>' % " ".join('<span class="n"><i class="pt" style="background:%s"></i>%s<i>%s</i></span>' % (TEINTE[o["couleur"]], court(o["code"]), ou(n, o)) for o in l) if l else ""

    def liste1(f):
        c = [o for o in cherche if f(o)]
        return ("<h4>Ce qu'on cherche</h4>" + ex([o for o in c if o["genre"] != "perle"]) if [o for o in c if o["genre"] != "perle"] else "") + per([o for o in c if o["genre"] == "perle"])

    def liste2(f):
        c = [o for o in vit if f(o)]
        a = [o for o in c if court(o["code"])[0] in "SHI"]
        b = [o for o in c if court(o["code"])[0] in "MN"]
        return ("<h4>Sorties, habitants, choses à regarder</h4>" + ex(a) if a else "") + ("<h4>Mécanismes et ennemis</h4>" + groupes(b, n) if b else "")
    if petit:
        r.append(page_carte(n, "%s — la carte" % TITRES[n], v[0][0], cherche + vit, liste1(v[0][2]) + liste2(v[0][2]), id="c_" + n))
    else:
        for k, (f, t, fi) in enumerate(v):
            if [o for o in cherche if fi(o)]:
                r.append(page_carte(n, "%s — ce qu'on cherche%s" % (TITRES[n], " : " + t.lower() if t else ""), f, [o for o in cherche if fi(o)], liste1(fi), id="c_" + n if k == 0 else None))
        for f, t, fi in v:
            l = [o for o in vit if fi(o)]
            if l:
                r.append(page_carte(n, "%s — ce qui bouge, ce qui parle, ce qui s'ouvre%s" % (TITRES[n], " : " + t.lower() if t else ""), f, l, liste2(fi), police=2.35 if len(l) < 60 else 2.0))
    if n in PROFIL:
        r.append(page_carte(n, "%s — vu de côté (du sud), pour les hauteurs" % TITRES[n], "profil_" + n, cherche + lettre(n, "SH"), "<p class='petit'>Le même lieu, vu de côté : les étiquettes sont à leur vraie hauteur. À gauche l'ouest, à droite l'est.</p>" + liste1(lambda o: True), repere=PROFIL[n]))
    # ---- les tableaux
    s = []
    el = lettre(n, "E")
    if el:
        lignes = []
        for o in el:
            i = o["id"]
            com, faut = T.ECLATS[n][i]
            ev = eclat_de(n, i)
            lignes.append([BOITE, code(o["code"]), "<b>%s</b>" % e(o["nom"]), e(com) + (" <i>(%s)</i>" % e(quand(o)) if quand(o) else ""), e(faut) or "—", ou(n, o), h(o), (e(ev["dit"]) + " " + code(ev["code"])) if ev else "—"])
        if all(q[-1] == "—" for q in lignes):
            s.append("<h3>Les éclats</h3>" + table(["", "Code", "Nom", "Comment l'avoir", "Il faut", "Case", "Haut."], [q[:-1] for q in lignes], larg=["4%", "8%", "18%", "46%", "14%", "5%", "5%"]))
        else:
            s.append("<h3>Les éclats</h3>" + table(["", "Code", "Nom", "Comment l'avoir", "Il faut", "Case", "Haut.", "Ce qu'il remet en marche"], lignes, larg=["4%", "8%", "15%", "35%", "12%", "5%", "5%", "16%"]))
    pe = lettre(n, "P")
    if pe:
        s.append('<h3>Les perles</h3><div class="perles">%s</div>' % "".join('<span>%s%s <i class="pt" style="background:%s"></i> %s <b>%s</b> h. %s%s</span>' % (
            BOITE, code(o["code"]), TEINTE[o["couleur"]], o["couleur"], ou(n, o), h(o), " · " + e(quand(dict(o, si="nuit") if 0 else {k: q for k, q in o.items() if k != "si"})) if "cote" in o or "couches" in o else "") for o in pe))
    au = lettre(n, "CO") + coins(n)
    if au:
        s.append("<h3>Croquis, objets, coins oubliés</h3>" + table(["", "Code", "Quoi", "Case", "Haut.", "À savoir"], [[BOITE, code(o["code"]), nom_de(n, o), ou(n, o), h(o), savoir(n, o)] for o in au], larg=["4%", "9%", "26%", "6%", "6%", "49%"]))
    so = lettre(n, "S")
    if so:
        s.append("<h3>Sorties, portes, tableaux</h3>" + table(["Code", "Quoi", "Mène à", "Case", "Haut.", "Quand, et ce qu'on y lit"], [
            [code(o["code"]), e(T.SORTES[o["genre"]][0]), lien(o["vers"]) if isinstance(o.get("vers"), str) and o["vers"] in LIEUX else "—", ou(n, o), h(o), lit_porte(o)] for o in so], larg=["9%", "15%", "17%", "6%", "6%", "47%"]))
    hi = lettre(n, "HI")
    if hi:
        s.append("<h3>Habitants et choses à regarder</h3>" + table(["Code", "Qui, quoi", "Case", "Haut.", "Ce qu'il y a à savoir, ce qu'on y lit"], [[code(o["code"]), nom_de(n, o), ou(n, o), h(o), savoir(n, o)] for o in hi], larg=["9%", "22%", "6%", "6%", "57%"]))
    mn = lettre(n, "MN")
    if mn:
        g = collections.OrderedDict()
        for o in mn:
            g.setdefault(o["genre"], []).append(o)
        s.append("<h3>Mécanismes et ennemis</h3>" + table(["", "Quoi", "Ce que ça fait", "Codes, cases, hauteurs"], [
            [img(photo_sorte(k, 160), "mini"), '<b>%s</b><br><a class="petit" href="#%s">%s</a>' % (e(T.SORTES[k][0]), NJ[k], NJ[k]), e(T.SORTES[k][1]),
             " ".join('<span class="n">%s<i>%s, %s%s</i></span>' % (court(o["code"]), ou(n, o), h(o), " · " + e(quand(o)) if quand(o) and len(commun(l)) > 1 else "") for o in l) + ("<br><i>%s</i>" % e(quand(l[0])) if len(commun(l)) == 1 and quand(l[0]) else "")] for k, l in g.items()], larg=["8%", "17%", "32%", "43%"]))
    # ---- les décors
    g = decors(n)
    lignes = []
    for k, l in g.items():
        ph = photo("d_%s_%s" % (n, l[0]["nom"]), 200)
        if l[0]["nom"] == "terrain":
            ph = photo(v[0][0], 200, cle="sol_" + n)
        trav = [b for b in l if "collision" not in b]
        lignes.append('<div class="decor">%s<div><b>%s</b>%s<p>%s</p><p class="petit">%s%s</p></div></div>' % (
            img(ph or photo("o_" + l[0]["nom"], 200), "mini2") if l[0]["nom"] != "fins" else '<div class="mini2 rien">posés partout</div>', e(nom_d(k)), " <small>× %d</small>" % len(l) if len(l) > 1 else "", " ".join('<span class="n">%s<i>%s</i></span>' % (court(b["code"]), ou(n, b)) for b in l), " ".join('<a href="#%s">%s</a>' % (c, c) for c in matieres(l)) or "de petites choses posées partout",
            " · on passe au travers" if len(trav) == len(l) else ""))
    fo = d["batis"]
    dec = []
    if not petit or len(fo) > 12:
        for f, t, fi in v:
            l = [b for b in fo if fi(b) and b["nom"] != "terrain"]
            dec.append(page_carte(n, "%s — les décors%s" % (TITRES[n], " : " + t.lower() if t else ""), f, l, "<h4>Chaque numéro est un décor : B12 = %s-B12</h4>" % pre + "".join(
                '<p><b>%s</b> %s</p>' % (e(nom_d(k)), " ".join('<span class="n">%s<i>%s</i></span>' % (court(b["code"]), ou(n, b)) for b in q if fi(b))) for k, q in g.items() if [b for b in q if fi(b)]), police=2.3 if len(l) < 60 else 1.9))
    dit_ = '<p class="petit">Les T-… sont les matières (catalogue des textures). Les arbres, buissons, rochers et lanternes posés partout ont le code de leur modèle (F-6xx).</p>'
    court_ = not dec and len(lignes) <= 9
    if court_:
        s.append('<div class="ensemble"><h3>Les décors</h3>%s<div class="decors">%s</div></div>' % (dit_, "".join(lignes)))
    if s:
        r.append('<section class="suite"><h2 class="rappel"><span class="pre">%s</span> %s <small>les listes</small></h2>%s</section>' % (pre, e(TITRES[n]), "".join(s)))
    r += dec
    if not court_:
        r.append('<section class="suite"><h2 class="rappel"><span class="pre">%s</span> %s <small>les décors, un par un</small></h2>%s<div class="decors">%s</div></section>' % (pre, e(TITRES[n]), dit_, "".join(lignes)))
    return "".join(r)


SING = dict(jaune="jaune", bleu="bleue", rouge="rouge", vert="verte", orange="orange", violet="violette")
PLUR = dict(jaune="jaunes", bleu="bleues", rouge="rouges", vert="vertes", orange="orange", violet="violettes")


def codes_dans(s):
    """VAL-S2 dans une phrase devient une étiquette"""
    return re.sub(r"\b([A-Z]{3}-[A-Z]\d+)\b", lambda m: code(m.group(1)), e(s))


def figure_de(g):
    f = dict(jumelle="pantin_aube", roi="tache").get(g, g)
    return photo("f_" + f, 160) if f in NF else None


ROLE = {n: v.split(", ")[-1] if ", " in v else "" for n, v in D["noms"].items()}


def nom_de(n, o):
    g = o["genre"]
    if g == "eclat":
        return "<b>%s</b>" % e(o["nom"])
    if g == "croquis":
        return "croquis « %s »" % e(D["croquis"][int(o["id"])][0])
    if g == "trouvaille":
        return "%s (pour %s)" % (dict(basile="lettre", azur="bouteille", olive="moineau", prune="note", cerise="semis", ambre="lanterne", sienne="point de vue").get(o["quete"], o["quete"]), e(D["noms"][o["quete"]].split(",")[0]))
    if g == "don":
        return "<b>%s</b>" % e(D["dons"][o["don"]]["nom"])
    if g == "pinceau_perdu":
        return "<b>%s</b>" % e(D["pinceaux"][o["pinceau"]]["nom"])
    if g in ("pantin", "jumelle"):
        return "<b>%s</b>" % e(D["noms"].get(o["qui"], o["qui"]))
    if g in ("pigment", "verre", "pot"):
        return "%s %s" % (e(T.SORTES[g][0]), o["couleur"])
    if g == "coin":
        return "coin oublié"
    if g == "grosse_huitre":
        return "grosse huître"
    if g == "seche":
        return "grosse goutte sèche %s" % o["reste"][0].replace("violet", "violette").replace("vert", "verte")
    if g in ("vue", "cache"):
        return "%s : %s" % (e(T.SORTES[g][0]), e(o["titre"]))
    if isinstance(o.get("vers"), str) and o["vers"] in LIEUX and g not in ("guirlande",):
        return "%s : %s" % (e(T.SORTES[g][0]), lien(o["vers"]))
    return e(T.SORTES[g][0])


def savoir(n, o):
    g, q = o["genre"], quand(o)
    q = " <i>(%s)</i>" % e(q) if q else ""
    if g == "croquis":
        return cite(D["croquis"][int(o["id"])][1]) + q
    if g == "trouvaille":
        s = cite(D["lettres"][int(o["id"])]) if o["quete"] == "basile" and int(o["id"]) < len(D["lettres"]) else dict(prune="Se voit seulement avec le violet en main.", azur="Sous l'eau : plonger, et passer dessus.",
            olive="Parler d'abord à Olive ; puis monter jusqu'à lui.", sienne="Un point de vue : s'y tenir un moment.").get(o["quete"], "")
        return s + q
    if g == "don":
        return e(D["dons"][o["don"]]["quoi"]) + q
    if g == "pinceau_perdu":
        return e(D["pinceaux"][o["pinceau"]]["quoi"]) + q
    if g == "coin":
        return "Au dos : " + cite(o["reste"][0])
    if g == "grosse_huitre":
        return "Au grand souffle : elle s'ouvre. Dedans, 3 perles."
    if g == "seche":
        return "Au couteau : elle s'ouvre. Dedans, %d perles%s." % (o["reste"][2], ", et un souffle qui monte" if o["reste"][1] == "souffle" else "")
    if g == "curieux":
        return " / ".join(cite(t) for t in o["texte"])
    if g == "pantin" and o["qui"] in D["quetes"]:
        k = D["quetes"][o["qui"]]
        return "Sa recherche : %d %s (à partir du %s). %s" % (k["nb"], k["quoi"], k["couleur"], recompense(k)) + q
    if g in ("pantin", "jumelle", "petite") and o.get("qui", g) in T.GENS:
        return e(T.GENS[o.get("qui", g)]) + q
    return e(T.SORTES[g][1]) + q


def recompense(k):
    return "Récompense : " + ", ".join(dict(pot="un pot plus grand", vie="un point de vie de plus", perles="%d perles" % v).get(a, a) for a, v in k["donne"].items()) + "."


def lit_porte(o):
    s = []
    if quand(o):
        s.append("<i>%s</i>" % e(quand(o)[0].upper() + quand(o)[1:]))
    if "cle" in o and not str(o["cle"]).startswith("eclat"):
        s.append("<i>S'ouvre %s</i>" % e(cond(o["cle"])))
    if "eclats" in o:
        s.append("<i>Voilé : %s éclats, ou le lieu trouvé autrement</i>" % o["eclats"])
    for k in ("texte", "gris"):
        if k in o:
            s.append(("Sans couleur : " if k == "gris" and "texte" in o else "") + cite(o[k]))
    return " ".join(s) or "—"


# ---------------------------------------------------------------- partie 1 : le jeu en entier
def compte(g, lieux=None):
    return sum(1 for n in (lieux or LIEUX) for o in L[n]["objets"] if o["genre"] in g)


def total_par_lieu():
    l = []
    for n in LIEUX:
        ob = L[n]["objets"]
        p = collections.Counter(o["couleur"] for o in ob if o["genre"] == "perle")
        nb = collections.Counter(court(o["code"])[0] for o in ob if "code" in o)
        l.append([lien(n), LIEUX[n], nb["E"] or "", nb["P"] or "", " ".join('<i class="pt" style="background:%s"></i>' % TEINTE[c] for c in p), nb["C"] or "", nb["O"] or "", len(D["coins"].get(n, [])) or "", len(D["seches"].get(n, [])) or "",
                  nb["H"] or "", nb["I"] or "", nb["N"] or "", nb["M"] or "", nb["S"] or "", len(L[n]["batis"])])
    s = ["<b>Total</b>", ""] + [("<b>%d</b>" % sum(x[k] or 0 for x in l)) if k != 4 else "" for k in range(2, 15)]
    return table(["Lieu", "Code", "Éclats", "Perles", "", "Croquis", "Objets", "Coins", "Sèches", "Habitants", "À regarder", "Ennemis", "Mécanismes", "Sorties", "Décors"], l + [s], "nombres")


# où chaque lieu est posé sur le schéma des chemins (en mm)
SCHEMA = dict(collines=(74, 10), mine=(150, 10), grandpays=(112, 30), fete=(28, 34), clocher=(28, 54), bourg=(88, 66), galerie=(140, 66), livre=(186, 34), sepia=(226, 34), coulisses=(186, 54), reve=(226, 54), vallee=(186, 76), reflet=(226, 76), puits=(226, 92), nuit=(226, 107), maison_observatoire=(186, 91),
              jardin=(28, 78), iles=(28, 98), maison_pecheur=(88, 134), maison_tailleur=(88, 122), maison_envers=(88, 110), maison_enfants=(140, 134), maison_boulangerie=(140, 122), maison_cave=(186, 122), cuisine=(226, 122), maison_biblio=(140, 110), maison_ocre=(88, 98), bibliotheque=(186, 106))


def schema():
    s = ['<svg class="schema" viewBox="0 0 246 150" style="width:246mm;height:150mm">']
    vus = {}
    for n in AVANT:
        for o in L[n]["objets"]:
            v = o.get("vers")
            if isinstance(v, str) and v in SCHEMA and n in SCHEMA and court(o.get("code", "?-?"))[0] == "S":
                vus.setdefault(tuple(sorted((n, v))), []).append(o)
    for (a, b), l in vus.items():
        g = {o["genre"] for o in l}
        c = "#c2377f" if g & {"cache"} else ("#2461b0" if g & {"toile", "cadre", "lutrin", "lit"} else ("#c2621b" if "ballon" in g else "#3c8a2e"))
        (x, y), (u, w) = (SCHEMA[a], SCHEMA[b]) if a == "bourg" or b != "bourg" else (SCHEMA[b], SCHEMA[a])
        if a.startswith("maison") or b.startswith("maison") and "bourg" in (a, b):       # les maisons : un trait qui descend du bourg, puis tourne
            d = "M%g %gV%gH%g" % (114, y, w, u) if "bourg" in (a, b) else "M%g %gL%g %g" % (x, y, u, w)
        else:
            d = "M%g %gL%g %g" % (x, y, u, w)
        s.append('<path d="%s" fill="none" stroke="%s" stroke-width=".9" %s/>' % (d, c, 'stroke-dasharray="2 1.4"' if "cache" in g else ""))
    for n, (x, y) in SCHEMA.items():
        t = TITRES[n].replace("Le Jardin de l'Atelier", "Le Jardin")
        w = max(26, len(t) * 1.72 + 6)
        k = T.LIEUX[n]["chap"]
        f = "#ffe28a" if n == "bourg" else ("#ffd9ea" if "caché" in k else ("#efe7da" if "Maisons" in k else "#fff"))
        s.append('<a href="#l_%s"><rect x="%g" y="%g" width="%g" height="8.6" rx="2" fill="%s" stroke="#20182c" stroke-width=".4"/><text x="%g" y="%g" font-size="3" class="e">%s</text><text x="%g" y="%g" font-size="2.1" class="e" fill="#6b5b5a">%s · %s</text></a>' % (
            n, x - w / 2, y - 4.3, w, f, x, y - 0.2, e(t), x, y + 2.9, LIEUX[n], e(k)))
    s.append("</svg>")
    return "".join(s)


def partie1():
    r = []
    nl = len(LIEUX)
    r.append('<section class="page" id="signaler"><h2>Comment me signaler un problème</h2><div class="deux egal"><div>'
             "<p class='quoi'>Chaque chose du jeu a un code court. Il est le même dans ce manuel et à l'écran, quand tu appuies sur <b>F5</b>. Écris-moi juste le code et ce qui ne va pas :</p>"
             "<div class='exemples'><p>%s le toit est trop plat</p><p>%s je n'arrive pas à l'attraper</p><p><b class='k'>T-105</b> cette roche fait trop « blocs »</p><p>%s case <b>D4</b>, je passe à travers le sol</p><p><b class='k'>SON-312</b> trop fort</p><p><b class='k'>F-201</b> pas assez mignonne</p></div>"
             "<h4>Dans le jeu</h4><ul><li><b>F5</b> : en bas à gauche, le lieu, la case de la carte, ce que tu regardes et sa texture, les derniers sons. Les étiquettes sur les choses proches sont leurs codes.</li>"
             "<li><b>F6</b> : range une photo avec les codes dans <i>Images \\ Le Monde sans Couleurs</i>, et ajoute une ligne dans <i>signalements.txt</i>. Tu peux m'envoyer les deux.</li>"
             "<li><b>F2</b> : l'atelier. « Lieux » emmène partout, « Histoire » met la partie à un moment précis, « Aller voir » emmène à l'éclat ou à la perle suivante.</li><li><b>F3</b> : voler. <b>F4</b> : l'éclat suivant.</li></ul><p class='petit'>Le début du code dit le lieu : VAL pour la Vallée, BOU pour le Bourg… <a href='#lieux'>La liste de tous les lieux</a> les donne. Un code ne change jamais, même si je déplace la chose. Une chose retirée ne rend pas son numéro.</p></div>"
             "<div>%s<table class='codes'>%s</table></div></div></section>" % (
                 code("BOU-B7"), code("VAL-E4"), "<b class='k' style='background:#fff'>COL</b>", img(image(os.path.join(PHOTOS, "ecran_reperes2.png"), 1100), "large court"),
                 "".join("<tr><td><b class='k' style='background:%s'>%s</b></td><td>%s</td></tr>" % (FOND[l], l, e(t)) for l, t in LETTRES.items())
                 + "<tr><td><b class='k'>T-…</b></td><td>une texture</td></tr><tr><td><b class='k'>F-…</b></td><td>une figure : personnage, ennemi, pinceau, arbre</td></tr><tr><td><b class='k'>J-…</b></td><td>une sorte d'objet (tous les braséros, tous les bourgeons)</td></tr><tr><td><b class='k'>SON-…</b></td><td>un son</td></tr><tr><td><b class='k'>X-…</b></td><td>un écran, un menu</td></tr>"))
    per = collections.Counter(o["couleur"] for n in LIEUX for o in L[n]["objets"] if o["genre"] == "perle")
    r.append('<section class="page" id="enbref"><h2>Le jeu en une page</h2><div class="deux egal"><div><p class="quoi">Maître Garance a peint une toile si grande qu\'on peut marcher dedans. Une nuit, sans que personne sache pourquoi, tout s\'efface. '
             "Au matin, il n'y a plus une couleur, et Garance a disparu. Tu joues <b>Ocre</b>, son apprenti, avec <b>Plume</b>, un oiseau plié dans un coin du tableau déchiré.</p>"
             "<h4>Ce qu'on fait</h4><ul><li><b>Trouver</b> trois couleurs dans le monde : le jaune, le bleu, le rouge.</li><li><b>Mélanger</b> : le vert, l'orange et le violet se fabriquent une première fois à la main.</li><li><b>Séparer</b> : au couteau à palette, une goutte violette redonne du bleu et du rouge.</li><li><b>Éclairer</b> : à la fin du jeu, avec une lanterne.</li></ul>"
             "<h4>La boucle</h4><p>On explore un lieu, on y prend des <b>éclats</b>. Chaque éclat repeint un coin du lieu et remet une chose en marche (un courant d'air, un pont, un ascenseur). Une nouvelle couleur donne de nouveaux gestes, et rend visibles des perles dans les lieux déjà vus : on y revient.</p>"
             "<h4>Ce qui bloque la suite</h4><p>À pied, rien n'est fermé par un nombre d'éclats, sauf les Coulisses (24 éclats). Les tableaux de la Galerie se dévoilent à 8, 14 et 24 éclats.</p></div><div>%s<div class='gros'>%s</div></div></div></section>" % (
                 img(photo("vue_bourg", 1280), "large"), "".join("<div><b>%s</b>%s</div>" % q for q in [
                     (nl, "lieux"), (compte(["eclat"]), "éclats"), (compte(["perle"]), "perles"), (6, "couleurs"), (compte(["croquis"]), "croquis"), (len(D["recits"]), "histoires"), (len(D["chantiers"]), "chantiers"), (sum(len(v) for v in D["coins"].values()), "coins oubliés"), (sum(len(v) for v in D["seches"].values()), "gouttes sèches"), (len(D["huitres"]), "grosses huîtres"),
                     (len(D["pinceaux"]), "pinceaux"), (compte(["pantin", "jumelle"]) , "habitants"), (compte("tache gomme punaise taillecrayon cocotte buvard".split()), "ennemis"), (len(D["quetes"]), "recherches"), (sum(len(x["batis"]) for x in L.values()), "décors")])))
    r.append('<section class="suite" id="lieux"><h2>Tous les lieux, et ce qu\'il y a dedans</h2>%s<p class="petit">Les pastilles donnent la couleur des perles du lieu. En plus des %d perles : %d dans les grosses gouttes sèches, %d dans les grosses huîtres, 2 par lieu dont tous les coins oubliés sont coloriés (%d), et 3 par lieu entièrement recolorié. Les habitants et le grand portrait en donnent encore.</p></section>' % (
        total_par_lieu(), compte(["perle"]), sum(c[5] for v in D["seches"].values() for c in v), 3 * len(D["huitres"]), 2 * len(D["coins"])))
    r.append('<section class="page" id="chemins"><h2>Les chemins entre les lieux</h2><div class="legende"><span><i style="background:#3c8a2e"></i>à pied, une porte</span><span><i style="background:#2461b0"></i>un tableau, un livre, un lit</span><span><i style="background:#c2621b"></i>la montgolfière</span><span><i style="background:#c2377f"></i>un tableau caché (avec la loupe)</span></div>%s</section>' % schema())
    et = "".join('<div class="etape"><i>%d</i><b>%s</b><span>%s</span><p>%s</p><p class="gain">%s</p>%s</div>' % (i + 1, e(a), e(b), e(c), e(g), "<p class='petit'>%d éclats pour le tableau</p>" % m if m else "") for i, (a, b, c, g, m) in enumerate(T.ETAPES))
    r.append('<section class="page" id="deroule"><h2>Le déroulé du jeu</h2><p class="petit">Les étapes A et B se font dans l\'ordre qu\'on veut. La suite (le dernier tableau, la fin) est dans la dernière partie du manuel, à part.</p><div class="etapes">%s</div></section>' % et)
    r.append('<section class="page" id="choix"><h2>Les choix, et Fusain</h2><div class="deux egal"><div><h3>Les choix</h3>%s</div><div><h3>Fusain, le rival : trois rencontres</h3>%s</div></div></section>' % (
        table(["Le choix", "Ce qu'on choisit", "Ce que ça change"], [["<b>%s</b>" % e(a), e(b), e(c) or "—"] for a, b, c in T.CHOIX if "phares" not in a and "phare" not in a], larg=["26%", "46%", "28%"]),
        table(["", "Où", "Ce qu'il faut faire", "Ce qu'on gagne"], [["<b>1. La course</b>", lien("bourg", "Bourg") + ", une fois la porte du nord ouverte", "Le suivre de planche en planche, de toit en toit : ce qu'il dessine s'efface au bout de quelques secondes.", code("BOU-E9") + " et le triple saut."],
                                                                  ["<b>2. Le duel</b>", lien("mine", "Mine") + ", après la première rencontre, avec le rouge", "91 pavés au-dessus du gouffre, 40 secondes : en colorier plus que lui.", "Il le reconnaît, et il t'attend aux Coulisses."],
                                                                  ["<b>3. La poursuite</b>", lien("coulisses", "Coulisses") + ", après le duel, avec le violet", "Suivre sa trace d'ombre, jusqu'à la loge, sans passer dans la lumière.", code("COU-E8") + " Son bâton de fusain. Il s'installe au bourg."]], larg=["20%", "25%", "33%", "22%"])))
    # les couleurs
    r.append('<section class="page" id="couleurs"><h2>Les couleurs, la peinture, la vie, les perles</h2><div class="deux egal"><div>%s<p class="petit">Une couleur posée sur une autre se mélange, si on connaît la recette. Ce qu\'on peint reste dans le décor.</p></div><div>%s</div></div></section>' % (
        table(["Couleur", "Comment on l'a", "Ce qu'elle fait"], [[pastille(c), a, b] for c, a, b in [
            ("jaune", "Primaire. La Lanterne, en haut du clocher du bourg.", "Lumière : éblouit les taches, allume lanternes et projecteurs. Débloque le saut en longueur."), ("bleu", "Primaire. La Vallée du Miroir, après les trois miroirs.", "Eau : on nage. Au sol, elle glisse : on court presque moitié plus vite. Débloque le double saut."),
            ("rouge", "Primaire. La Mine, quand la forge se rallume.", "Chaleur : brûle le papier, allume les braséros. Débloque le vol avec Plume."), ("vert", "Jaune + bleu. Collines : deux sources dans le même bassin.", "Pousse : bourgeons qui font rebondir, lierre où l'on grimpe, tapis de feuilles au sol."),
            ("orange", "Rouge + jaune. Fête : la roue des couleurs, lancée très vite.", "Une étincelle qui part devant et allume de loin."), ("violet", "Bleu + rouge. Coulisses : deux voiles, l'un sur l'autre.", "Ombre : se coucher dans la sienne, marcher sur les autres, lire les mots cachés.")]]
              + [["<b>la couleur juste</b>", "Les trois primaires l'une sur l'autre, par terre (ou du violet sur du jaune, etc.).", "Rend leurs vraies couleurs aux coins oubliés."]], larg=["18%", "38%", "44%"]),
        table(["", "Comment ça marche"], [["<b>La vie</b>", "Cinq pastilles, plus une par couleur connue. D'autres à la boutique, chez les habitants, au grand portrait. Un choc en retire une, une chute dans le vide aussi. À zéro, on repart du début du lieu, sans perdre un éclat."],
                                          ["<b>La réserve</b>", "Les soins en trop font trois petites pastilles. Elles soignent toutes seules, un peu après un choc."],
                                          ["<b>Les trois pots</b>", "Jaune, bleu, rouge. Peindre les vide, les gouttes les remplissent. Une couleur mélangée vide deux pots."],
                                          ["<b>Les gouttes</b> (%d)" % compte(["goutte"]), "Grises tant que leur couleur est inconnue. Elles reviennent à chaque visite. Mélangées, elles soignent ; avec le couteau, elles remplissent aussi leurs deux pots."],
                                          ["<b>Les perles</b> (%d)" % compte(["perle"]), "L'argent. Uniques, gardées pour toujours, invisibles tant que leur couleur manque. " + ", ".join("%d %s" % (k, PLUR[c]) for c, k in per.most_common()) + "."],
                                          ["<b>Les coins oubliés</b> (%d)" % sum(len(v) for v in D["coins"].values()), "Après le violet : on les colorie avec la couleur juste. Un lieu fini donne 2 perles ; tous finis, le pinceau de Garance."],
                                          ["<b>Les gouttes sèches</b> (%d)" % sum(len(v) for v in D["seches"].values()), "Avec le couteau : on les ouvre. Des perles, parfois un souffle qui emmène en haut."],
                                          ["<b>Les grosses huîtres</b> (%d)" % len(D["huitres"]), "Une au fond de cinq lacs. Le grand souffle d'Outremer (au Puits) les ouvre : trois perles chacune."],
                                          ["<b>Les croquis</b> (%d)" % compte(["croquis"]), "Des dessins d'enfance de Garance. Tous les quatre croquis, les pots grandissent."]], larg=["25%", "75%"])))
    # les gestes
    def condition(c):
        return "tout de suite" if c == "" else (pastille(c) if c in TEINTE else e({"don:loupe": "la loupe, prêtée par Safran", "don:avion": "l'avion de papier (Îles du Ciel)", "don:carte": "la carte, donnée par Sienne", "don:couteau": "le couteau (fin du Rêve)", "couteau_blanc": "la page 6 du Livre",
                                                                                      "don:souffle": "Outremer, quand la bonde du Puits s'ouvre", "don:couches": "en arrivant à Sépia", "fait:lanterne": "la lanterne (fin du jeu)"}.get(":".join(c.split(":")[:2]) if not c.startswith("couteau_blanc") else "couteau_blanc", c.split(":", 2)[-1])))
    r.append('<section class="page" id="gestes"><h2>Les gestes et les commandes</h2><div class="deux" style="grid-template-columns:60%% 1fr"><div data-fit><h3>Ce qu\'on sait faire, et quand</h3>%s</div><div data-fit><h3>Les commandes</h3>%s</div></div></section>' % (
        table(["", "Geste", "Clavier", "Manette", "Débloqué par"], [[BOITE, "<b>%s</b>" % e(a), e(b), e(c), condition(q)] for a, b, c, _, q in D["gestes"]] + [[BOITE, "<b>Ricochet sur un lac</b>", "saut en longueur au-dessus d'un lac", "le même", "midi, au Reflet"]], "serree", larg=["4%", "20%", "30%", "26%", "20%"]),
        table(["Action", "Manette", "Clavier et souris"], [[e(a), e(b), e(c)] for a, b, c in D["commandes"]], "serree", larg=["42%", "26%", "32%"])))
    # les outils et cadeaux
    dons = {o["don"]: o for n in LIEUX for o in L[n]["objets"] if o["genre"] == "don"}
    ou_don = dict(loupe="Safran, au bourg, quand il ouvre la Galerie", carte="Sienne, au premier carrefour du Grand Pays", couteau="la petite, à la fin du Rêve", chapeau="à la dernière page du Livre, après huit cocottes aplaties", ricochet="les deux cloches de midi, au Reflet", souffle="Outremer, au fond du Puits, quand la bonde s'ouvre", ailes="Rémige, l'Oiseau de la Nuit étoilée", compas="Carmin et Vermeil, à la Fête, une fois réconciliés", triple="Fusain, au bout de la course sur les toits du bourg")
    r.append('<section class="page" id="outils"><h2>Les outils et la boutique</h2><div class="deux egal"><div data-fit><h3>Les outils et cadeaux</h3>%s</div><div data-fit><h3>La boutique de Mimosa</h3>%s</div></div></section>' % (
        table(["Outil", "Où", "À quoi il sert"], [["<b>%s</b>" % e(v["nom"]), code(dons[k]["code"]) if k in dons else e(ou_don.get(k, "")), e(v["quoi"])] for k, v in D["dons"].items()], larg=["26%", "30%", "44%"]),
        table(["", "Objet", "Prix", "Fois", "Effet"], [[img(image(os.path.join(JEU, "assets/menu/i_%s.png" % (x[0].replace("pinceau:", "p_").replace(":", "_"))), 90), "icone"), "<b>%s</b>" % e(x[1]), prix(x), x[3], e(x[4] or D["pinceaux"].get(x[0].split(":")[-1], {}).get("quoi", ""))]
                                                               for x in D["etal"] if x[2] > 0], larg=["9%", "28%", "17%", "7%", "39%"])))
    r.append('<section class="page" id="pinceaux"><h2>La collection de pinceaux</h2><p>Chacun a son modèle et son trait au sol. La largeur est celle du trait, par rapport au pinceau du début.</p><div class="cartes">%s</div></section>' % "".join(
        "<div>%s<h4>%s <small>%s · largeur × %s</small></h4><p>%s</p><p class='gain'>%s</p></div>" % (img(photo("f_" + ("fusain_baton" if k == "fusain" else "pinceau" + ("_" + k if k else "")), 300), "bas"), e(v["nom"]), NF["fusain_baton" if k == "fusain" else "pinceau" + ("_" + k if k else "")],
                                                                                                     ("%.2f" % v["large"]).replace(".", ","), e(v["quoi"]), OU_PINCEAU[k]) for k, v in D["pinceaux"].items()))
    # les habitants
    lig = []
    for n in AVANT:
        for o in L[n]["objets"]:
            if o["genre"] in ("pantin", "petite", "jumelle", "fusain_ami") or o["genre"] == "garance" and n == "jardin" and "si" not in o:
                q = o.get("qui", o["genre"])
                q = "fusain" if q == "fusain_ami" else q
                if any(x[0] == q for x in lig):
                    [x for x in lig if x[0] == q][0][2].append((n, o))
                    continue
                lig.append([q, o, [(n, o)]])
    rang = []
    for q, o, l in lig:
        f = "f_" + (q if q in ("garance", "petite", "fusain") else "pantin_" + q)
        k = D["quetes"].get(q)
        rang.append([img(photo(f, 160), "mini"), "<b>%s</b><br><span class='petit'>%s</span>" % (e(D["noms"].get(q, q)), NF.get(f[2:], "")), " ".join("%s %s" % (code(x["code"]), "<i>%s</i>" % ou(n, x)) for n, x in l),
                     ("<b>%d %s</b>, à partir du %s. %s" % (k["nb"], k["quoi"], k["couleur"], recompense(k))) if k else e(T.GENS.get(q, "")), e(k["debut"][0]) if k else ""])
    r.append('<section class="suite" id="habitants"><h2>Les habitants et leurs recherches</h2>%s</section>' % table(["", "Qui", "Où", "Ce qu'il y a à faire", "Sa première phrase"], rang, larg=["8%", "18%", "18%", "30%", "26%"]))
    en = [("tache", "tache"), ("gomme", "gomme"), ("punaise", "punaise"), ("taillecrayon", "taillecrayon"), ("buvard", "buvard"), ("sepiole", "sepiole"), ("oursin", "oursin"), ("cocotte", None)]
    r.append('<section class="page" id="ennemis"><h2>Les ennemis</h2><div class="cartes" style="grid-template-columns: repeat(6, 1fr)">%s</div><p>Un ennemi battu dans un coin déjà repeint par un éclat ne revient plus. Ailleurs, il revient à la visite suivante. Il y a deux grands combats : le Roi des taches (%s), et le Grand Buvard (%s) à Sépia. Le cauchemar (%s) est une course.</p></section>' % ("".join(
        '<div>%s<h4>%s <small>× %d · %s</small></h4><p>%s</p><p class="petit">%s</p></div>' % (img(photo("f_" + f, 300) if f else photo("o_" + g, 300)), e(T.SORTES[g][0]), compte([g]), NF.get(f, NJ[g]) if f else NJ[g], e(T.SORTES[g][1]),
                                                                                       ", ".join("%s %d" % (lien(n, LIEUX[n]), len(genre(n, g))) for n in AVANT if genre(n, g))) for g, f in en), code(genre("collines", "roi")[0]["code"]), code(genre("sepia", "tampon")[0]["code"]), code(genre("reve", "cauchemar")[0]["code"])))
    # les histoires
    cache = {"garance_rentree", "chapitre6"}                       # (ces deux lignes racontent la fin)
    lig = []
    for f in D["recits"]:
        q = f["corps"].lstrip("@")
        lig.append([img(photo("f_" + q, 160) if os.path.exists(os.path.join(PHOTOS, "f_%s.png" % q)) else photo("o_" + q, 160), "mini"), "<b>%s</b>" % e(f["nom"]), "".join("<p>%s</p>" % e(x[1].replace("%s", "Filou, Cinq-Pattes ou Barbouille")) for x in f["l"] if x[0] not in cache)])
    r.append('<section class="suite" id="histoires"><h2>Les histoires de chacun</h2><p class="petit">Ce que le carnet écrit au fur et à mesure (page Histoires). Attention : ces pages racontent les histoires des chapitres 1 à 5. Le premier paragraphe est là quand on a rencontré la personne ; les suivants, quand son histoire avance. Comment les faire avancer : docs/recits.md, ou les fiches des lieux.</p>%s</section>' % table(["", "Qui", "Son histoire"], lig, larg=["9%", "17%", "74%"]))
    # recolorier, le grand portrait
    r.append('<section class="page" id="recolorier"><h2>Recolorier le monde, et le grand portrait</h2><div class="deux egal"><div data-fit><p class="quoi">La sixième couleur, le violet, arrive au chapitre 4 sur 6. Pour qu\'il reste toujours quelque chose à rendre au monde, un nouveau lieu arrive <b>délavé</b>.</p>'
             "<ul><li>Ses <b>éclats</b> et ses <b>coins oubliés</b> lui rendent ses couleurs, un morceau à la fois. Le carnet donne un pourcentage par lieu.</li><li>À <b>100 %%</b>, un arc-en-ciel y reste pour toujours, et on reçoit 3 perles. Au cinquième lieu fini : la blouse arc-en-ciel.</li>"
             "<li>Ce n'est <b>jamais obligatoire</b> : aucune porte ne demande un lieu fini.</li><li>On ne passe pas le pinceau partout : c'est en jouant qu'on repeint. Seuls les coins oubliés se font à la main.</li></ul><h4>Deux lieux à part</h4><p>À Sépia et dans le dernier tableau, le blanc et le crayon racontent autre chose : ils ne sont pas délavés.</p>%s</div>"
             "<div data-fit><h3>Le grand portrait %s</h3><p class='petit'>Devant la Galerie. Garance l'a laissé au crayon. Il se repeint avec les éclats, et Safran se souvient.</p>%s<p class='petit'>La neuvième étape, à %d éclats, se découvre en jouant.</p></div></div></section>" % (
        img(photo("vue_grandpays", 1000), "large court"), code(genre("bourg", "grand_portrait")[0]["code"]),
        table(["Éclats", "Le souvenir", "Qui retrouve ses couleurs", "On reçoit"], [["<b>%d</b>" % x["n"], e(x["nom"]), e(", ".join("une tache" if q == "tache" else D["noms"].get(q, q.capitalize()).split(",")[0] for q in x["qui"])), recompense(x).split(" : ")[1]] for x in D["portrait"][:-1]], larg=["12%", "34%", "30%", "24%"]), D["portrait"][-1]["n"]))
    # les chantiers
    pan = {o["quoi"]: o for o in genre("bourg", "chantier")}
    ouv = {o["quoi"]: o for o in genre("bourg", "ouvrage")}
    r.append('<section class="page" id="chantiers"><h2>Les chantiers du bourg</h2><p>Six panneaux, chacun avec le croquis d\'un habitant. On paie en perles, une fois la couleur connue, et ça se construit pour de bon. En tout : <b>%d perles</b>. Avec la boutique (%d), c\'est ce qui donne une raison de revenir chercher les perles.</p><div class="cartes">%s</div></section>' % (
        sum(x["prix"] for x in D["chantiers"]), sum(x[2] * x[3] * (x[3] + 1) // 2 for x in D["etal"]),
        "".join("<div>%s<h4>%s <small>%s</small></h4><p>%s · <b>%d perles</b> · de %s</p><p>%s</p><p class='gain'>%s le panneau, %s la chose</p></div>" % (
            img(image(os.path.join(JEU, "assets/textures/chantier_%s.webp" % x["k"]), 420), "bas"), e(x["nom"]), "", pastille(x["couleur"]), x["prix"], e(D["noms"].get(x["qui"], x["qui"]).split(",")[0]), e(x["quoi"]), code(pan[x["k"]]["code"]), code(ouv[x["k"]]["code"])) for x in D["chantiers"])))
    # la difficulté
    r.append('<section class="page" id="difficulte"><h2>La difficulté, la vie, les points de vue</h2><div class="deux egal"><div data-fit><h3>Trois difficultés</h3><p class="petit">On choisit en commençant une partie, et on change quand on veut : Réglages.</p>%s<h3>D\'où vient la vie</h3>%s</div><div data-fit><h3>Les points de vue</h3><ul><li><b>Derrière Ocre</b> : la vue normale. RB, ou R, la remet derrière lui.</li>'
             "<li><b>Par ses yeux</b> : clic du stick droit, ou V. On marche, on saute et on peint aussi comme ça.</li><li><b>À la loupe</b> : par ses yeux, une fois que Safran l'a prêtée, ce qui est caché brille. RB, ou R, pour viser.</li><li><b>Les longues-vues</b> montrent les secrets d'un lieu.</li><li><b>Les six points de vue de Sienne</b>, au Grand Pays, dessinent la carte.</li></ul>%s</div></div></section>" % (
        table(["", "La vie", "Les ennemis", "Le temps"], [["<b>%s</b>" % e(D["niveaux"][0][0]), "Tomber ne fait pas mal, Ocre se soigne tout seul.", "18 % plus lents", "moitié plus long"], ["<b>%s</b>" % e(D["niveaux"][1][0]), "La règle normale : 5 au début, 20 à la fin si on a tout.", "", ""],
                                                        ["<b>%s</b>" % e(D["niveaux"][2][0]), "Moitié moins : 3 au début, 10 à la fin.", "16 % plus vifs", "15 % plus court"]], larg=["22%", "40%", "19%", "19%"]),
        table(["", "Points"], [["Au début", "5"], ["Une par couleur connue", "6"], ["La palette de Mimosa (trois fois)", "3"], ["Deux habitants reconnaissants", "2"], ["Le petit bonhomme en biscuit (Cuisine géante)", "1"], ["Le grand portrait, à 12 et 90 éclats", "2"], ["Les six chantiers finis", "1"]], larg=["80%", "20%"]), img(photo("ecran_yeux_loupe", 900), "large")))
    # les moments, les écrans
    r.append('<section class="page" id="moments"><h2>Les moments du menu développeur (F2, Histoire)</h2><p class="petit">Chaque moment remplace la partie en cours : tout ce qui vient avant est fait. Les neuf derniers racontent la fin : ils sont dans la dernière partie du manuel.</p>%s</section>' % moments(0, len(D["moments"]) - 9))
    return "".join(r)


def moments(a, b):
    return '<div class="moments">%s</div>' % "".join("<div><b>%d</b> %s<br><i>%s · %s%s</i></div>" % (
        i + 1, e(m[0]), LIEUX[m[1]], ("couleur de plus : " + ", ".join(m[3]) + " · ") if m[3] else "", "%d éclats au moins" % m[4]) for i, m in enumerate(D["moments"]) if a <= i < b)


OU_PINCEAU = {"": "On l'a au début.", "plate": "Mimosa, 6 perles.", "craie": "Mimosa, 4 perles.", "crayon": "", "plume": "", "eventail": "", "fusain": "Fusain le prête après la poursuite.", "or": "Tous les coins oubliés coloriés.", "stylo": "À la toute fin du jeu."}


def pastille(c):
    return '<span class="pastille" style="background:%s"></span><b>%s</b>' % (TEINTE[c], c)


def prix(x):
    return "%d perles" % x[2] if x[3] == 1 else ", ".join(str(x[2] * (i + 1)) for i in range(x[3])) + " perles"


# ---------------------------------------------------------------- partie 3 : les catalogues
CACHE = lambda f: f.startswith("toile_dernier") or "monde.webp" in f                 # (ce qui raconte la fin : dans la dernière partie)


def ou_texture(f):
    t = f[2:].split(".")[0] if f.startswith("b_") else (f[1:] if f[0] == "@" else None)
    return [n for n in LIEUX if any(s["tex"] == t for b in L[n]["batis"] for s in b["surfaces"])] if t else []


MAT = {"@charbon": ("ecran_ombre_f", (440, 370, 760, 690)), "@filet": ("o_fontaine_verte", (0, 0, 480, 480)), "@visage": ("f_ocre", (150, 95, 330, 275)), "@perso": ("f_ocre", (120, 200, 360, 440)), "@encre": ("d_bourg_maison", (110, 110, 330, 330))}


def cite(t):                                                 # entre guillemets, sauf si la phrase en a déjà
    t = t.strip()
    if t.startswith("«"):
        return e(t)
    return "« %s »" % e(re.sub(r"« ([^«»]*) »", "“\\1”", t))


def petite(t):
    return t if t.split(" ")[0] in ("Ocre", "Garance", "Mimosa") else t[0].lower() + t[1:]


def vignette_t(f):
    if f[0] == "@":
        if f in MAT:
            return photo(MAT[f][0], 260, carre=MAT[f][1], cle="mat_" + f[1:])
        return photo("t_" + f[1:], 300)
    q = os.path.join(JEU, codes.image_texture(f))
    if not os.path.exists(q):                                # (retirée depuis : les anciennes Collines)
        return ""
    pale = f.startswith("menu/") and not f.startswith(("menu/i_", "menu/feuille.", "menu/perle"))       # (du blanc, que le jeu colorie : sur du bleu gris, pour le voir)
    return image(q, 300, cle=("texs_" if pale else "tex_") + f.replace("/", "_"), **({"fond": (92, 108, 134)} if pale else {}))


def cat_textures(cache=False):
    r = []
    for b, titre, l in codes.TEXTURES:
        c = []
        for f, t in l:
            if CACHE(f) != cache or f[0] != "@" and not os.path.exists(os.path.join(JEU, codes.image_texture(f))):
                continue
            p = os.path.join(JEU, codes.image_texture(f) or "")
            info = "%d × %d" % Image.open(p).size if f[0] != "@" else "calculée"
            u = ou_texture(f)
            if f.startswith("croquis/"):
                t = "« %s »" % D["croquis"][int(re.search(r"\d+", f).group())][0]
            c.append('<div id="%s">%s<b class="k">%s</b> %s<p class="petit">%s · %s%s</p></div>' % (NT[f], img(vignette_t(f)), NT[f], e(t), info, "" if f[0] == "@" else e(f), " · " + (", ".join(LIEUX[n] for n in u) if len(u) < 14 else "%d lieux" % len(u)) if u else ""))
        if c:
            r.append('<h3>T-%d et suivantes : %s</h3><div class="cata %s">%s</div>' % (b, e(petite(titre)), "grand" if b in (200, 400) else ("petit_" if b == 500 else ""), "".join(c)))
    return "".join(r)


def cat_figures():
    r = []
    for b, titre, l in codes.FIGURES:
        r.append('<h3>F-%d et suivantes : %s</h3><div class="cata petit_">%s</div>' % (b, e(petite(titre)), "".join('<div id="%s">%s<b class="k">%s</b> %s</div>' % (NF[f], img(photo("f_" + f, 240)), NF[f], e(t)) for f, t in l)))
    return "".join(r)


def cat_sortes(cache=False):
    c = []
    for g, k in NJ.items():
        l = [n for n in LIEUX if genre(n, g)]
        fin = bool(l) and all(n in FIN for n in l) or g == "tableau_fini"
        if fin != cache:
            continue
        nb = compte([g])
        c.append('<div id="%s">%s<div><b class="k">%s</b> <b>%s</b> <small>× %d</small><p>%s</p><p class="petit">%s</p></div></div>' % (k, img(photo_sorte(g), "mini2"), k, e(T.SORTES[g][0]), nb, e(T.SORTES[g][1]), ", ".join("%s %d" % (LIEUX[n], len(genre(n, g))) for n in l)))
    return '<div class="decors">%s</div>' % "".join(c)


def cat_sons():
    return '<div class="sons">%s</div>' % "".join("<div><h3>SON-%d et suivants : %s</h3>%s</div>" % (b, e(petite(t)), table(["Code", "Quand on l'entend", "Fichier"], [["<b class='k'>%s</b>" % NS[f], e(q), f] for f, q in l], larg=["24%", "52%", "24%"])) for b, t, l in codes.SONS)


def cat_ecrans():
    return '<div class="ecrans">%s</div>' % "".join('<div>%s<b class="k">X-%d</b> %s</div>' % (img(image(os.path.join(PHOTOS, "ecran_%s.png" % f), 640)), i + 1, e(t)) for i, (f, t) in enumerate(codes.ECRANS))


# ---------------------------------------------------------------- le tout
def fabrique():
    for g, o, n in [(o["genre"], o, n) for n in LIEUX for o in L[n]["objets"]]:
        if g == "pinceau_perdu":
            OU_PINCEAU[o["pinceau"]] = lien(n) + " " + code(o["code"])
        if g == "taillecrayon" and "avale" in o:
            OU_PINCEAU[o["avale"]] = "Battre le taille-crayon " + code(o["code"]) + ", qui l'a avalé."
    P1 = [("signaler", "Comment me signaler un problème"), ("enbref", "Le jeu en une page"), ("lieux", "Tous les lieux, et ce qu'il y a dedans"), ("chemins", "Les chemins entre les lieux"), ("deroule", "Le déroulé du jeu"), ("choix", "Les choix, et Fusain"), ("couleurs", "Les couleurs, la vie, les perles"),
          ("gestes", "Les gestes et les commandes"), ("outils", "Les outils et la boutique"), ("pinceaux", "La collection de pinceaux"), ("habitants", "Les habitants et leurs recherches"), ("ennemis", "Les ennemis"), ("histoires", "Les histoires de chacun"), ("recolorier", "Recolorier le monde, et le grand portrait"), ("chantiers", "Les chantiers du bourg"), ("difficulte", "La difficulté, la vie, les points de vue"), ("moments", "Les moments du menu développeur")]
    P3 = [("cat_t", "Les textures (T)"), ("cat_f", "Les figures (F)"), ("cat_j", "Les sortes d'objets (J)"), ("cat_s", "Les sons (SON)"), ("cat_x", "Les écrans et les menus (X)")]
    P4 = [("fin_d", "Le déroulé de la fin")] + [("l_" + n, TITRES[n]) for n in FIN] + [("fin_c", "Les textures et les objets de la fin")]
    P5 = [("limites", "Ce qui n'est pas fait, ce que je n'ai pas pu vérifier"), ("remarques", "Tes remarques")]
    date = datetime.date.today()
    mois = "janvier février mars avril mai juin juillet août septembre octobre novembre décembre".split()[date.month - 1]

    def corps(pages):
        som = lambda l: "".join('<p><a href="#%s">%s</a><i>%s</i></p>' % (a, e(b), pages.get(a, "")) for a, b in l)
        r = ['<section class="page couverture"><div class="fond" style="background-image:url(%s)"></div><div class="titre"><h1>Le Monde sans Couleurs</h1><p>Le manuel complet, pour jouer et pour corriger</p><small>Version du %d %s %d</small></div></section>' % (photo("vue_vallee", 1280), date.day, mois, date.year)]
        r.append('<section class="page" id="sommaire"><h2>Sommaire</h2><div class="sommaire"><div><h4>1. Le jeu en entier</h4>%s<h4>3. Les catalogues</h4>%s</div><div class="lieux_"><h4>2. Les lieux</h4><div>%s</div></div><div><h4>4. La fin du jeu <small>(attention, elle raconte tout)</small></h4>%s<h4>5. Pour finir</h4>%s</div></div></section>' % (
            som(P1), som(P3), som([("l_" + n, "%s  ·  %s" % (LIEUX[n], TITRES[n])) for n in AVANT]), som(P4), som(P5)))
        r.append(partie1())
        for i, n in enumerate(AVANT):
            r.append(lieu(n, i))
        r.append('<section class="suite" id="cat_t"><h2>Catalogue : les textures (T)</h2><p class="petit">La centaine dit la famille. Les matières des bâtiments sont grises exprès : la couleur vient du modèle, la même tuile sert aux toits rouges et aux toits bleus. Les sols peints et les cartes sont faits par programme, un par lieu.</p>%s</section>' % cat_textures())
        r.append('<section class="suite" id="cat_f"><h2>Catalogue : les figures (F)</h2>%s</section>' % cat_figures())
        r.append('<section class="suite" id="cat_j"><h2>Catalogue : les sortes d\'objets (J)</h2><p class="petit">Pour parler de tous les objets d\'une sorte à la fois : « J-%s : tous les braséros sont trop petits ».</p>%s</section>' % (NJ["brasero"].split("-")[1], cat_sortes()))
        r.append('<section class="suite" id="cat_s"><h2>Catalogue : les sons (SON)</h2>%s</section>' % cat_sons())
        r.append('<section class="suite" id="cat_x"><h2>Catalogue : les écrans et les menus (X)</h2>%s</section>' % cat_ecrans())
        r.append('<section class="page stop"><h1>Attention</h1><p>Les pages qui suivent racontent la fin du jeu. Si tu veux la découvrir en jouant, arrête-toi ici, et reviens après.</p><p class="petit">Les remarques et la liste de ce qui n\'est pas fait sont tout à la fin : <a href="#limites">page %s</a>.</p></section>' % pages.get("limites", ""))
        r.append('<section class="page" id="fin_d"><h2>Le déroulé de la fin</h2><div class="etapes">%s</div><h3>L\'histoire, jusqu\'au bout</h3>%s</section>' % ("".join('<div class="etape"><i>%d</i><b>%s</b><span>%s</span><p>%s</p><p class="gain">%s</p></div>' % (i + 1 + len(T.ETAPES), e(a), e(b), e(c), e(g)) for i, (a, b, c, g, _) in enumerate(T.FIN)),
                                                                                                                                           "".join("<p>%s</p>" % e(q) for q in T.HISTOIRE_FIN) + "<h3>Les derniers moments du menu développeur</h3>" + moments(len(D["moments"]) - 9, 99)))
        for i, n in enumerate(FIN):
            r.append(lieu(n, i))
        r.append('<section class="suite" id="fin_c"><h2>Les textures et les objets de la fin</h2>%s<h3>Les objets</h3>%s</section>' % (cat_textures(True), cat_sortes(True)))
        r.append('<section class="page" id="limites"><h2>Ce qui n\'est pas fait, ce que je n\'ai pas pu vérifier</h2><ul class="gros_">%s</ul></section>' % "".join("<li>%s</li>" % e(q) for q in T.LIMITES))
        r.append('<section class="page" id="remarques"><h2>Tes remarques</h2>%s</section>' % table(["Code", "Case", "Ce qui ne va pas, ce que tu voudrais", "Fait"], [["&nbsp;"] * 4] * 19, "vide", larg=["14%", "8%", "70%", "8%"]))
        return "".join(r)

    page = os.path.join(PHOTOS, "manuel.html")
    css = open(os.path.join(JEU, "docs", "plan", "manuel.css")).read().replace("POLICES", os.path.abspath(os.path.join(JEU, "assets", "polices")))
    pages = {}
    for tour in range(2):                                      # deux fois : les numéros de page du sommaire viennent du premier passage
        open(page, "w").write('<!doctype html><html lang="fr"><meta charset="utf-8"><title>Le Monde sans Couleurs, le manuel</title><style>%s</style><body>%s</body></html>' % (css, corps(pages)))
        q = subprocess.run(["node", os.path.join(JEU, "docs", "plan", "manuel.js"), page, SORTIE], capture_output=True, text=True)
        if tour == 1 or q.returncode:
            print(q.stdout[-3000:], q.stderr[-2000:])
        import pypdf
        d = pypdf.PdfReader(SORTIE)
        pages = {k.lstrip("/"): d.get_destination_page_number(v) + 1 for k, v in d.named_destinations.items()}
        print("passage %d : %d pages, %.1f Mo, %d repères" % (tour + 1, len(d.pages), os.path.getsize(SORTIE) / 1e6, len(pages)))


if __name__ == "__main__":
    fabrique()
