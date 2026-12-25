#!/usr/bin/env python3
"""Un code court pour chaque chose du jeu : le manuel (outils/manuel.py) et l'écran F5 / F6 (scripts/reperes.gd) parlent la même langue.

  VAL-E3    Vallée, éclat 3          VAL-B12   Vallée, bâtiment ou décor 12
  T-103     une texture              F-102     une figure (personnage, ennemi, pinceau...)     J-21   une sorte d'objet de jeu
  SON-312   un son                   X-4       un écran, un menu

Les codes des choses sont écrits dans les fichiers des lieux (clé « code »). Le registre (outils/codes.json) garde les numéros d'une version à l'autre :
une chose déplacée garde le sien, une chose retirée ne rend pas le sien. À relancer après avoir refait un lieu :   python3 outils/codes.py
Un lieu refait de zéro : python3 outils/codes.py --refaits grandpays collines   (une seule fois : chaque chose reprend le numéro d'une ancienne de la même sorte, où qu'elle soit)
Une région (les Collines, dans le Grand Pays : clé « regions » du lieu) garde ses codes à elle.
"""
import json
import math
import os
import re
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
JEU = os.path.join(ICI, "..")
NIVEAUX = os.path.join(JEU, "assets", "niveaux")
REGISTRE = os.path.join(ICI, "codes.json")

# le lieu -> son préfixe, dans l'ordre du manuel
LIEUX = dict(jardin="JAR", bourg="BOU", clocher="CLO", galerie="GAL", maison_boulangerie="MBO", maison_cave="MCA", maison_pecheur="MPE", maison_tailleur="MTA", maison_biblio="MBI",
             maison_enfants="MEN", maison_envers="MEV", maison_ocre="MOC", maison_fleurs="MFL", maison_auberge="MAU", maison_facteur="MFA", maison_lanternes="MLA", maison_serre="MSE", maison_musique="MMU", maison_freres="MFR", maison_timide="MTI", maison_cabane="MCB",
             maison_theatre="THE", maison_moulin="MOU", maison_vent="VEN", maison_atelier="ATE", maison_ferme="FER", maison_phare="PHA", vallee="VAL", maison_observatoire="OBS", reflet="REF", puits="PUI", nuit="ETO", grandpays="PAY", collines="COL", mine="MIN", fete="FET", coulisses="COU", reve="REV", livre="LIV", sepia="SEP",
             iles="ILE", cuisine="CUI", bibliotheque="BIB", dernier="DER", dernier_nuit="NUI", dernier_crayon="CRA", dernier_page="PAG")

# la lettre -> ce que c'est
LETTRES = dict(E="Éclat", P="Perle", C="Croquis", O="Objet à trouver", A="Coin oublié (à colorier)", G="Grosse goutte sèche", Q="Grosse huître", H="Habitant", N="Ennemi", I="Chose à regarder", S="Sortie, porte, tableau",
               M="Mécanisme", B="Bâtiment ou décor")
GENRES = dict(
    E="eclat", P="perle", C="croquis",
    O="trouvaille semis moineaux mecheteinte don pot verre pigment pinceau_perdu flamme",
    H="pantin petite garance fusain fusain_ami jumelle enfant silhouette roi",
    N="tache gomme punaise taillecrayon cocotte cauchemar",
    I="curieux",
    S="sortie porte passage toile cache trappe lit lutrin chevalet ballon dernier cadre tableau_fini",
    M="gardelivres livre page bourgeon roue papier store nenuphars monte geyser draps craies girouette longuevue courant lierre phare vitrail projecteur levier ombre brasero cintre rideau grille nacelle "
      "voiles mot poursuite caisse grillepain plaque appel vapeur lampe mouton place_vide grande_toile grande_roue manege roue_couleurs meche wagon defi vue cerfvolant nuage pages languette tirette souffle "
      "case enseigne encre rayon soufflet duel ronds_eau cloche_midi papillons coussin constellation pousse horloge manivelle chambre bosse portrait miroir fontaine_verte panorama guirlande")
# arrivés après la première édition du manuel : leur numéro de sorte (J-...) vient après tous les autres, pour ne rien décaler
NOUVEAUX = dict(H="outremer tampon", N="oursin sepiole buvard", S="dechiree grand_portrait", M="conque niveau_eau chaine bonde bouchon benitier huitre courant_eau")
PLUS = dict(H="pate mie copeau pique huitplis doute ombre_lilas cachette indigo_lac", M="colline ciel_fete")      # les histoires (scripts/recits.gd), arrivées encore après
CHANTIERS = dict(H="visite", M="chantier ouvrage rangement mur_croquis lit_ocre miroir_ocre")         # les chantiers du bourg (scripts/chantiers.gd)
NUIT = dict(O="etoile_tombee", S="tableau_tourne", I="oculaire", M="anneau figure_ciel riviere_lait lampes_cobalt plafond_etoiles lit_mouchette")      # le compas et la Nuit étoilée (scripts/compas.gd, objets_nuit.gd, observatoire.gd)
REFONTE = dict(M="cadenas plume_perdue rond ardoise piece_lanterne robinet dormeuse corde lanterne_haut lampion lampions_arbre copieuse pivot gardienne verrou terrier empreintes lampe_mine foyer stand colle faufil agrafeuse adhesif cameleon")      # la refonte : toujours après les autres, un code ne change jamais
DEBUT = dict(H="eveille", N="premiere", M="palette_garance phare_lampe flottille")                 # la veille refaite (scripts/veille.gd), le petit phare (scripts/port.gd)
PAYS = dict(M="foret cascade corbeille wagonnet barrage aiguillage cloche_voie ciel_puits ardoise_mine fissure lanternes_voie", H="grenat")                                                                      # la Vallée et les pays refaits (scripts/foret.gd, cascade.gd)
TOUS_GENRES = (GENRES, NOUVEAUX, PLUS, CHANTIERS, NUIT, REFONTE, DEBUT, PAYS)
LETTRE = {g: l for d in TOUS_GENRES for l, s in d.items() for g in s.split()}
SANS = {"goutte", "lumiere", "arbre", "decor", "veille", "guet", "guide", "point_jaune", "foret"}                 # trop nombreux : ils ont le code de leur sorte (J-..., F-...)


REGIONS = dict(collines="grandpays")                       # la région -> le lieu où elle est


def brut(n):
    return json.load(open(os.path.join(NIVEAUX, REGIONS.get(n, n) + ".json")))


def dedans(bord, x, z):
    r = False
    for (a, b), (c, d) in zip(bord, bord[1:] + bord[:1]):
        if (b > z) != (d > z) and x < (c - a) * (z - b) / (d - b) + a:
            r = not r
    return r


def region(d, n, o, bati):
    """À quel lieu du manuel cette chose appartient : le sien, ou la région où elle est."""
    if not bati:
        return o.get("lieu", n)
    for r, q in d.get("regions", {}).items():
        if dedans(q["bord"], o["pos"][0], o["pos"][2]):
            return r
    return n


def lire(n):
    """Ce qui est dans ce lieu du manuel : une région n'a que ses choses, et le lieu qui l'entoure ne les a plus. La carte reste celle du lieu entier."""
    d = brut(n)
    if "regions" in d:
        d["objets"] = [o for o in d["objets"] if region(d, REGIONS.get(n, n), o, False) == n]
        d["batis"] = [b for b in d.get("batis", []) if region(d, REGIONS.get(n, n), b, True) == n]
        d["titre"] = d["regions"][n]["titre"] if n in REGIONS else d["titre"]
    return d


def cle(o):
    if o["genre"] in ("chantier", "ouvrage", "rangement"):
        return o["quoi"]
    return o.get("quete", o.get("qui", o.get("vers", o.get("pinceau", o.get("don", "")))))


def numerote(anciens, choses, refait=False):
    """choses : [(sorte, position, numéro voulu ou None)]. Rend leurs numéros ; anciens : [[sorte, x, y, z, numéro]], mis à jour."""
    r = [None] * len(choses)
    libres = [list(a) for a in anciens]
    for tour in (0.02, 8.0) + ((1e9,) if refait else ()):                                   # d'abord celles qui n'ont pas bougé, puis les plus proches de la même sorte
        for i, (s, p, _) in enumerate(choses):
            if r[i] is not None:
                continue
            l = [(math.dist(p, a[1:4]), k) for k, a in enumerate(libres) if a[0] == s]
            if l and min(l)[0] <= tour:
                a = libres.pop(min(l)[1])
                r[i] = a[4]
    pris = {a[4] for a in anciens}
    k = 1
    for i, (s, p, v) in enumerate(choses):
        if v is not None:
            r[i] = v
        if r[i] is None:
            while k in pris:
                k += 1
            r[i] = k
            pris.add(k)
    return r, libres


def tout():
    reg = json.load(open(REGISTRE)) if os.path.exists(REGISTRE) else {}
    refaits = sys.argv[2:] if "--refaits" in sys.argv else []
    bilan = {}
    for n in LIEUX:
        if n in REGIONS:
            continue
        d = brut(n)
        avant = json.dumps(d, ensure_ascii=False)
        par = {}
        for o in d["objets"]:
            o.pop("code", None)
            g = o["genre"]
            if g in SANS:
                continue
            par.setdefault((region(d, n, o, False), LETTRE[g]), []).append((o, "%s/%s" % (g, cle(o)), o["pos"], int(o["id"]) + 1 if g in ("eclat", "perle", "croquis") else None))
        for b in d.get("batis", []):
            b.pop("code", None)
            par.setdefault((region(d, n, b, True), "B"), []).append((b, b["nom"], b["pos"], None))
        for (lieu, l), choses in par.items():
            R = reg.setdefault(lieu, {})
            nums, perdus = numerote(R.get(l, []), [c[1:] for c in choses], lieu in refaits)
            R[l] = [[c[1], *[round(float(q), 2) for q in c[2]], k] for c, k in zip(choses, nums)] + perdus
            for c, k in zip(choses, nums):
                c[0]["code"] = "%s-%s%d" % (LIEUX[lieu], l, k)
            bilan[l] = bilan.get(l, 0) + len(choses)
        apres = json.dumps(d, ensure_ascii=False)
        if apres != avant:
            open(os.path.join(NIVEAUX, n + ".json"), "w").write(apres)
    texte = json.dumps(reg, ensure_ascii=False, separators=(",", ":"))
    open(REGISTRE, "w").write(re.sub(r'("(?:%s)":\{)' % "|".join(LIEUX), r"\n\1", texte) + "\n")
    return bilan


# ---------------------------------------------------------------- les catalogues : textures, figures, sortes d'objets (la centaine dit la famille)
TEXTURES = [
    (100, "Matières des bâtiments et des rochers", [("b_crepi.png", "crépi"), ("b_pierre.png", "pierre"), ("b_bois.png", "bois"), ("b_tuile.png", "tuile"), ("b_roche.png", "roche"), ("b_uni.png", "uni : la couleur du modèle, sans motif"), ("b_touches.png", "touches de pinceau (la Nuit étoilée)"), ("b_lune.png", "la lune"), ("b_dessus.png", "le dessus des rochers et le sol de la Mine"), ("b_feuille.png", "le feuillage des grands arbres")]),
    (200, "Sols peints", [("b_sol_%s.webp" % n, t) for n, t in (("jardin", "sol du Jardin"), ("bourg", "sol du Bourg"), ("vallee", "sol de la Vallée"), ("reflet", "sol du Reflet"), ("grandpays", "sol du Grand Pays"),
                                                                 ("collines", "sol des Collines (avant le nouveau pays)"), ("fete", "sol de la Fête"), ("livre", "pages du Livre"), ("sepia", "sol de Sépia"), ("pont", "les dalles du grand pont"))]),
    (300, "Tableaux où l'on entre", [("toile_%s" % n, t) for n, t in (("jardin.png", "le Jardin"), ("bourg.png", "le Bourg"), ("galerie.png", "la Galerie"), ("vallee.png", "la Vallée"), ("reflet.png", "le Reflet"), ("collines.png", "les Collines"),
                                                                       ("mine.png", "la Mine"), ("fete.png", "la Fête"), ("coulisses.png", "les Coulisses"), ("sepia.png", "Sépia"), ("iles.png", "les Îles du Ciel"), ("cuisine.png", "la Cuisine géante"),
                                                                       ("bibliotheque.png", "la Bibliothèque géante"), ("maison_cave.png", "la cave"), ("maison_biblio.png", "chez Safran"), ("dernier.png", "le Grand Essai"), ("dernier_nuit.png", "l'Essai de la nuit"),
                                                                       ("dernier_crayon.png", "l'Essai au crayon"), ("dernier_page.png", "la première page"), ("dernier.webp", "le dernier tableau, sur le chevalet"), ("monde.webp", "la grande toile finie"),
                                                                       ("vide.png", "la toile blanche"), ("voile.png", "la toile voilée"), ("puits.png", "le Puits"), ("nuit.png", "la Nuit étoilée"), ("maison_observatoire.png", "l'observatoire"))]),
    (400, "Cartes et lointains", [("carte_%s" % n, "carte : " + t) for n, t in (("jardin.webp", "le Jardin"), ("bourg.webp", "le Bourg"), ("vallee.webp", "la Vallée"), ("grandpays.webp", "le Grand Pays"), ("collines.webp", "les Collines"), ("mine.webp", "la Mine"),
                                                                                 ("fete.webp", "la Fête"), ("coulisses.webp", "les Coulisses"), ("reve.webp", "le Rêve"), ("livre.webp", "le Livre"), ("sepia.webp", "Sépia"), ("vide.png", "papier vierge"))]
     + [("panorama_%s.webp" % n, "lointain : " + t) for n, t in (("bourg", "le Bourg"), ("grandpays", "le Grand Pays"), ("collines", "les Collines"), ("montagne", "la montagne"), ("crayons", "les crayons"))]),
    (500, "Menus et boutique", [("menu/" + n, t) for n, t in (("feuille.png", "feuille des menus"), ("hachure.png", "hachures au crayon"), ("bouton0_fond.png", "bouton 1"), ("bouton1_fond.png", "bouton 2"), ("bouton2_fond.png", "bouton 3"), ("carte_fond.png", "carton d'un objet"),
                                                               ("feuillage.png", "feuillage du titre"), ("feuillage_crayon.png", "feuillage au crayon"), ("tache0.png", "tache de peinture 1"), ("tache1.png", "tache de peinture 2"), ("tache2.png", "tache de peinture 3"),
                                                               ("touche0.png", "coup de pinceau 1"), ("touche1.png", "coup de pinceau 2"), ("touche2.png", "coup de pinceau 3"), ("i_perle.png", "icône : perle"), ("i_palette.png", "icône : une vie de plus"),
                                                               ("i_pot.png", "icône : un pot plus grand"), ("i_brosse.png", "icône : la brosse"), ("i_aimant.png", "icône : l'aimant"), ("i_grelot.png", "icône : le grelot"), ("i_chapeau_papier.png", "icône : chapeau de papier"),
                                                               ("i_beret_.png", "icône : béret rouge"), ("i_beret_2f5fb8.png", "icône : béret bleu"), ("i_beret_4f8f3a.png", "icône : béret vert"), ("i_beret_3a3540.png", "icône : béret noir"), ("i_blouse_.png", "icône : blouse bleue"),
                                                               ("i_blouse_7a4fb0.png", "icône : blouse violette"), ("i_blouse_e08a2c.png", "icône : blouse orange"), ("i_p_.png", "icône : le pinceau d'apprenti"), ("i_p_plate.png", "icône : la brosse plate"),
                                                               ("i_p_craie.png", "icône : la grosse craie"), ("i_p_crayon.png", "icône : le crayon de couleur"), ("i_p_plume.png", "icône : la plume"), ("i_p_eventail.png", "icône : l'éventail"), ("i_p_fusain.png", "icône : le bâton de Fusain"),
                                                               ("i_p_or.png", "icône : le pinceau de Garance"), ("i_p_stylo.png", "icône : le stylo en relief"))]),
    (600, "Croquis de Garance", [("croquis/c_%d.png" % i, "croquis %d" % (i + 1)) for i in range(12)]),
    (700, "Matières calculées (pas d'image : c'est un programme qui les dessine)",
     [("@eau", "l'eau"), ("@papier", "l'eau en papier (avant le bleu)"), ("@herbe", "l'herbe"), ("@ciel", "le ciel"), ("@verre", "les vitres et les lampes"), ("@miroir", "l'eau du Reflet"), ("@vitrail", "le verre coloré"), ("@encre_mer", "la mer d'encre du Livre"),
      ("@voile", "les voiles et rideaux"), ("@ombre", "les ombres où l'on marche"), ("@filet", "la couleur qui coule dans une rigole"), ("@charbon", "la trace de Fusain"), ("@mots", "les mots cachés"), ("@seche", "les grosses gouttes sèches"), ("@encre", "le trait de crayon autour des formes"),
      ("@visage", "les visages"), ("@perso", "la peau et les habits des personnages"), ("@blanc", "le Blanc : ce qui n'est pas encore repeint"), ("@vitre", "les vitres éclairées du pont")]),
]
FIGURES = [
    (100, "Personnages", [("ocre", "Ocre"), ("plume", "Plume"), ("garance", "Garance"), ("petite", "la petite (au Rêve)"), ("fusain", "Fusain, le rival")]
     + [("pantin_" + n, t) for n, t in (("mimosa", "Mimosa, la boulangère"), ("safran", "Safran, le gardien"), ("miel", "Miel, l'enfant du cache-cache"), ("indigo", "Indigo, le pêcheur"), ("pistache", "Pistache, le jardinier"), ("carmin", "Carmin, le mineur"),
                                        ("lilas", "Lilas, le tailleur"), ("basile", "Basile, le facteur"), ("ambre", "Ambre, l'allumeuse de lanternes"), ("azur", "Azur"), ("olive", "Olive"), ("cerise", "Cerise"), ("prune", "Prune, musique"), ("sienne", "Sienne, cartographe"),
                                        ("vermeil", "Vermeil, le forain"), ("muscade", "Muscade, boulangère de Sépia"), ("noisette", "Noisette, l'enfant à la craie"), ("cannelle", "Cannelle, du lavoir"), ("bistre", "Bistre, l'horloger"), ("aube", "Aube, du matin"), ("brune", "Brune, du soir"))] + [("outremer", "Outremer, le poisson du puits"), ("pantin_cobalt", "Cobalt, l'astronome")]),
    (200, "Ennemis", [("tache", "la tache"), ("gomme", "la gomme"), ("punaise", "la punaise"), ("taillecrayon", "le taille-crayon")] + [("sepiole", "la sépiole"), ("oursin", "l'oursin")] + [("buvard", "le buvard"), ("tampon", "le Grand Buvard")] + [("colle", "le pot de colle"), ("faufil", "le Faufil"), ("agrafeuse", "l'agrafeuse"), ("adhesif", "le rouleau adhésif"), ("cameleon", "le caméléon de carton")]),
    (300, "Pinceaux", [("pinceau", "l'apprenti"), ("pinceau_plate", "la brosse plate"), ("pinceau_craie", "la grosse craie"), ("pinceau_crayon", "le crayon de couleur"), ("pinceau_plume", "la plume"), ("pinceau_eventail", "l'éventail"), ("fusain_baton", "le bâton de Fusain"),
                       ("pinceau_or", "le pinceau de Garance"), ("pinceau_stylo", "le stylo en relief"), ("lanterne", "la lanterne")]),
    (400, "Outils des habitants", [("outil_" + n, t) for n, t in (("accordeon", "accordéon"), ("arrosoir", "arrosoir"), ("balai", "balai"), ("battoir", "battoir"), ("canne", "canne à pêche"), ("carte", "carte"), ("ciseaux", "ciseaux"), ("cle", "clé"), ("craie", "craie"), ("lettre", "lettre"),
                                                                    ("marteau", "marteau"), ("panier", "panier"), ("pelle", "pelle à pain"), ("perche", "perche"), ("plateau", "plateau"), ("plumeau", "plumeau"))]),
    (500, "Étal de Mimosa", [("etal_" + n, t) for n, t in (("palette", "une vie de plus"), ("pot", "un pot plus grand"), ("brosse", "la brosse"), ("aimant", "l'aimant"), ("grelot", "le grelot"), ("beret", "un béret"), ("chapeau", "le chapeau de papier"), ("blouse", "une blouse"), ("perle", "une perle"))] + [("chapeau_chat", "les oreilles de chat"), ("chapeau_copeau", "le copeau enroulé"), ("chapeau_casquette", "la casquette du père d'Indigo")]),
    (600, "Nature et petites choses", [("arbre_a", "arbre rond"), ("arbre_b", "arbre haut"), ("arbre_c", "sapin"), ("arbre_d", "grand sapin"), ("buisson", "buisson"), ("rocher", "rocher"), ("porte", "porte"), ("pot", "pot de peinture"), ("engrenage", "engrenage")] + [("conque", "la conque"), ("huitre", "l'huître"), ("benitier", "le grand bénitier"), ("rocher_b", "rocher à deux têtes"), ("rocher_c", "rocher plat, sans mousse"), ("buisson_b", "buisson à fleurs roses"), ("buisson_c", "buisson bas"), ("bateau", "le bateau d'Indigo")]),
]


L_ = (("jardin", "le Jardin"), ("bourg", "le Bourg"), ("vallee", "la Vallée"), ("reflet", "le Reflet"), ("grandpays", "le Grand Pays"), ("collines", "les Collines"), ("mine", "la Mine"), ("fete", "la Fête"), ("coulisses", "les Coulisses"),
      ("reve", "le Rêve"), ("livre", "le Livre"), ("sepia", "Sépia"), ("iles", "les Îles du Ciel"), ("cuisine", "la Cuisine géante"), ("biblio", "la Bibliothèque géante"))
SONS = [
    (100, "Musiques", [("m_" + n, t) for n, t in L_] + [("m_nuit", "la Nuit Blanche"), ("m_gris", "un lieu sans couleur"), ("m_dernier", "le dernier tableau"), ("m_page", "la première page"), ("m_fin", "la fin"), ("m_puits", "le Puits")] + [("m_combat", "les combats"), ("m_nuit_etoilee", "la Nuit étoilée")]),
    (200, "Fonds sonores", [("a_" + n, t) for n, t in L_] + [("a_blanc", "un lieu sans couleur"), ("a_dedans", "dans une maison"), ("a_puits", "le Puits"), ("a_sous", "sous l'eau, partout"), ("a_nuit_etoilee", "la Nuit étoilée")]),
    (300, "Ocre", [("saut", "saut"), ("saut2", "deuxième saut"), ("saut3", "triple saut"), ("mur", "saut mural"), ("elan", "prendre son élan"), ("chute", "retombée"), ("pilon", "attaque au sol"), ("pas", "pas sur la terre"), ("pas_herbe", "pas dans l'herbe"),
                   ("pas_pierre", "pas sur la pierre"), ("pas_bois", "pas sur le bois"), ("pas_papier", "pas sur le papier"), ("pinceau", "coup de pinceau"), ("peinture", "peindre le sol"), ("mal", "prendre un coup"), ("plouf", "tomber dans l'eau"), ("nage", "nager"),
                   ("plane", "planer avec Plume"), ("avion", "l'avion de papier"), ("ombre", "se coucher dans son ombre"), ("traverse", "traverser l'eau du Reflet"), ("gratte", "gratter au couteau"), ("souffle", "le grand souffle"), ("compas", "le compas se plante dans un anneau"), ("froisse", "traverser un buisson, des fleurs"), ("assis", "s'asseoir"), ("sangle", "la sangle de Plume"), ("pouf", "s'asseoir d'un coup (l'attaque au sol)")]),
    (400, "Ce qu'on ramasse, ce qui se passe", [("goutte", "goutte"), ("vermillon", "perle"), ("eclat", "éclat"), ("pigment", "un pigment revient"), ("cadeau", "un cadeau"), ("grelot", "le grelot à perles"), ("loupe", "la loupe a trouvé"), ("revele", "un dessin caché apparaît"),
                                                ("murmure", "un mot caché"), ("carte", "ouvrir la carte"), ("vue", "un point de vue"), ("toile", "plonger dans un tableau"), ("rond", "un anneau du Reflet"), ("feuille", "rebondir sur un bourgeon"), ("pousse", "une plante pousse"),
                                                ("feu", "un braséro s'allume"), ("papier", "le papier brûle"), ("remous", "les couleurs se mélangent"), ("source", "une source coule"), ("miroir", "un miroir, un lieu qui change"), ("vent", "le grand vent blanc"), ("etoile", "une étoile s'allume"), ("trait_or", "un trait d'or"), ("constellation", "la constellation est reliée"), ("petite_etoile", "une étoile tombée, dans la poche"), ("flaque", "une flaque de peinture"), ("retrouve", "trois couleurs mêlées : la vraie couleur revient")]),
    (500, "Les créatures et les gens", [("splotch", "une tache éclate"), ("gomme", "la gomme tombe à plat"), ("boing", "rebondir sur la gomme"), ("frotte", "la gomme efface"), ("taille", "le taille-crayon charge"), ("taille_vu", "le taille-crayon t'a vu"), ("coince", "il se coince"),
                                        ("copeaux", "il éclate en copeaux"), ("toupie", "la punaise tourne"), ("mouton", "un mouton"), ("parle", "un habitant parle"), ("outremer", "Outremer chante"), ("outremer_dort", "Outremer dort"), ("outremer_a", "Outremer va éternuer"), ("atchoum", "Outremer éternue"), ("encre", "la sépiole lâche son encre"), ("chien", "le Roi aboie"), ("miaou", "Pâté miaule"), ("ronron", "Pâté ronronne"), ("gorgee", "un buvard boit"), ("hoquet", "le Grand Buvard a le hoquet"), ("beurk", "il recrache la mauvaise couleur"), ("grince", "le Grand Buvard roule"), ("mouchette", "Mouchette, vexée"), ("grande_aile", "Rémige bat des ailes")]),
    (600, "Les objets et les machines", [("porte", "une porte"), ("trappe", "la trappe"), ("toc", "se cogner la tête"), ("engrenage", "un engrenage"), ("carillon", "le carillon du bourg"), ("cloche", "la cloche du Reflet"), ("tic", "une horloge"), ("manivelle", "une manivelle"),
                                         ("soufflet", "un soufflet de la forge"), ("ballon", "un ballon éclate"), ("fusee", "une fusée"), ("roue", "la roue des couleurs"), ("projecteur", "un projecteur"), ("levier", "un levier"), ("voile", "un voile glisse"),
                                         ("nuage", "un nuage arrive"), ("ping", "le grille-pain"), ("gresille", "se brûler"), ("chauffe", "une plaque chauffe"), ("bouilloire", "la bouilloire"), ("livre", "un livre sort"), ("pages", "la page qui claque"),
                                         ("depliage", "un décor se déplie"), ("grande_page", "une page se tourne"), ("verre", "changer de verre"), ("vitrail", "un vitrail tient"), ("lampe", "une lampe"), ("phare", "un phare"), ("conque", "une conque"), ("conque_felee", "la conque fêlée"), ("eau_monte", "l'eau monte"), ("eau_descend", "l'eau descend"), ("coquille", "une coquille se ferme"), ("chaine", "tirer une chaîne"), ("bonde", "la bonde s'ouvre"), ("pli", "une constellation se plie"), ("embarque", "monter dans le bateau du ciel"), ("lampe_souffle", "une lampe s'éteint"), ("retourne", "Cobalt retourne le tableau"), ("seche", "taper une goutte sèche"), ("cle", "une clé tourne"), ("crayon", "le crayon dessine une page"), ("neige", "un flocon de blanc"), ("papier_vole", "un papier dans le vent"), ("ting", "la clochette de l'auberge"), ("applaudit", "quelqu'un applaudit, au théâtre"), ("accordeon", "l'accordéon de Prune"), ("note", "une touche de piano")]),
    (700, "Les menus", [("menu", "un bouton")]),
]
ECRANS = [("titre0", "l'écran titre, au début"), ("titre1", "l'écran titre, avec deux couleurs"), ("pause", "la pause"), ("hud_gris", "l'écran de jeu, sans couleur"), ("hud_bleu", "l'écran de jeu, avec le jaune et le bleu"), ("hud_tout", "l'écran de jeu, avec tout"),
          ("dialogue", "un dialogue"), ("cadeau", "un cadeau reçu"), ("yeux_loupe", "la vue par ses yeux, avec la loupe"), ("carnet0", "le carnet : les éclats"), ("carnet1", "le carnet : les croquis"), ("carnet2", "le carnet : les gestes"),
          ("carnet3", "le carnet : les promesses"), ("carte1", "le carnet : la carte"), ("carnet_perles", "le carnet : les perles"), ("affaires", "le carnet : les affaires"), ("boutique", "la boutique : utile"), ("boutique1", "la boutique : les pinceaux"), ("boutique2", "la boutique : les tenues"),
          ("reglages", "les réglages"), ("commandes", "les commandes"), ("atelier0", "l'atelier (F2) : les lieux"), ("atelier1", "l'atelier (F2) : l'histoire"), ("atelier2", "l'atelier (F2) : donner"), ("atelier3", "l'atelier (F2) : pouvoirs"), ("atelier4", "l'atelier (F2) : aller voir"),
          ("carnet_histoires", "le carnet : les histoires"), ("ch_panneau", "le panneau d'un chantier")]


def image_texture(f):
    return None if f[0] == "@" else os.path.join("assets", f if "/" in f else "textures/" + f)


def numeros(cat, lettre):
    """fichier -> code."""
    return {f: "%s-%d" % (lettre, base + i + 1) for base, _, l in cat for i, (f, _) in enumerate(l)}


def sortes():
    """genre d'objet -> code J-... : dans l'ordre des lettres, puis des genres ci-dessus."""
    r, k = {}, 0
    for g in ["goutte", "lumiere", "arbre", "decor"] + [g for d in TOUS_GENRES for l in d.values() for g in l.split()]:
        k += 1
        r[g] = "J-%d" % k
    return r


def pour_le_jeu():
    """assets/codes.json : ce que F5 affiche."""
    from manuel_textes import DECORS, SORTES
    tex = {}
    noms = {f: t for _, _, l in TEXTURES for f, t in l}
    for f, c in numeros(TEXTURES, "T").items():
        c = [c, noms[f].split(" :")[0] if f.startswith("b_") else noms[f]]
        if f.startswith("b_"):
            tex[f[2:].split(".")[0]] = c
        elif f[0] == "@":
            tex[f[1:]] = c
    fig = {f: [c, t] for (f, c), t in zip(numeros(FIGURES, "F").items(), [t for _, _, l in FIGURES for _, t in l])}
    noms_d = {b["nom"] for n in LIEUX for b in lire(n).get("batis", [])}
    json.dump(dict(lieux=LIEUX, cadres={n: cadre(brut(n)) for n in LIEUX}, textures=tex, figures=fig, sortes={g: [c, SORTES[g][0]] for g, c in sortes().items()}, sons=numeros(SONS, "SON"), decors={n: nom_decor(n, DECORS) for n in sorted(noms_d)}),
              open(os.path.join(JEU, "assets", "codes.json"), "w"), ensure_ascii=False, indent=0, separators=(",", ":"))


def cadre(d):
    """La carte du manuel : un carré [ouest, nord, côté], découpé en 8 x 8 cases (A à H, 1 à 8). La carte du jeu, agrandie pour que rien de ce qui a un code ne soit dehors."""
    p = [o["pos"] for o in d["objets"] + d["batis"] if "code" in o or "carte" not in d]
    c = list(d.get("carte") or [1e9, 1e9, -1e9, -1e9])
    m = 9 if "carte" not in d else 3
    for i, s in ((0, -1), (1, -1), (2, 1), (3, 1)):
        k = [q[(i % 2) * 2] for q in p]
        c[i] = min([c[i]] + [x - m for x in k]) if s < 0 else max([c[i]] + [x + m for x in k])
    l = max(c[2] - c[0], c[3] - c[1])
    return [round((c[0] + c[2] - l) / 2, 2), round((c[1] + c[3] - l) / 2, 2), round(l, 2)]


def case(c, x, z):
    i, j = math.floor((x - c[0]) / c[2] * 8), math.floor((z - c[1]) / c[2] * 8)
    return "ABCDEFGH"[i] + str(j + 1) if 0 <= i < 8 and 0 <= j < 8 else "—"


def nom_decor(n, D):
    if n in D:
        return D[n]
    m = re.match(r"^(.*?)(\d+)$", n)
    if m:
        return "%s, morceau %d" % (D.get(m.group(1), m.group(1).replace("_", " ").strip()), int(m.group(2)) + 1)
    return n.replace("_", " ")


if __name__ == "__main__":
    b = tout()
    pour_le_jeu()
    print("%d choses numérotées : " % sum(b.values()) + ", ".join("%s %d" % (LETTRES[l], k) for l, k in sorted(b.items())))
