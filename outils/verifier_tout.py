#!/usr/bin/env python3
"""Vérification complète du mod, en une commande :  python3 outils/verifier_tout.py

1. Régénère tous les niveaux (outils/generer_salle.py). Pendant la génération, les défauts qu'on
   sait réparer le sont tout seuls :
   - murs à une seule face (paroi d'épaisseur nulle entre deux salles, encadrement de passage) :
     épaissis en vrai mur plein, avec une face arrière et des tranches ;
   - faces superposées : en décalque si l'autre face la recouvre entièrement, sinon décollées de 2 ;
   - ordre des sommets des sols (le moteur prend le premier sol de sa liste, pas le plus haut) ;
   - objets posés au sol.
2. Relit les rapports (outils/rapports/*.txt) et affiche ce qui reste, zone par zone.
3. Rappelle les tests en jeu (robots, monstres) : outils/tests/testeur.lua et monstres.lua.

Code de sortie : 0 si plus rien n'est signalé, 1 sinon.
Option --sans-generer : ne relit que les rapports existants.
"""
import os
import re
import subprocess
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
RE_LIGNE = re.compile(r"Vérification : (.+?) : (.*)$")


def main():
    if "--sans-generer" not in sys.argv:
        print("Génération de tous les niveaux (avec corrections automatiques)...")
        r = subprocess.run([sys.executable, "generer_salle.py"], cwd=ICI, capture_output=True, text=True)
        sortie = r.stdout + r.stderr
        if r.returncode != 0:
            print(sortie[-3000:])
            print("ÉCHEC de la génération")
            return 2
    else:
        sortie = ""
    lignes = [l for l in sortie.splitlines() if "Vérification :" in l]
    # les lignes « Zone N : ... » viennent avant la ligne « Niveau 'nom' : ... » de leur niveau
    corrige, attention, attente = [], [], []
    for l in sortie.splitlines():
        if l.startswith("Niveau '"):
            nom = l.split("'")[1]
            for (liste, x) in attente:
                liste.append(nom + ", " + x[0].lower() + x[1:])
            attente = []
        elif "ATTENTION" in l:
            attente.append((attention, l.strip()))
        elif "épaissi" in l or "décalque" in l or "décollée" in l or "fermé" in l:
            attente.append((corrige, l.strip()))
    if not lignes:              # --sans-generer : on relit les rapports
        for f in sorted(os.listdir(os.path.join(ICI, "rapports"))):
            with open(os.path.join(ICI, "rapports", f), encoding="utf-8") as h:
                zone, comptes = None, []
                for l in list(h) + ["== fin"]:
                    if l.startswith("== "):
                        if zone:
                            lignes.append("Vérification : %s : %s" % (zone, ", ".join(comptes)))
                        zone, comptes = l[3:].split(" :")[0].strip(), []
                    elif l.startswith("-- ") and l[3:4].isdigit():
                        comptes.append(l[3:].split(" (")[0].strip())
    restes = 0
    print()
    print("Corrections automatiques :")
    for l in corrige or ["(aucune)"]:
        print("  " + l)
    print()
    print("Défauts restants :")
    for l in lignes:
        m = RE_LIGNE.search(l)
        if not m:
            continue
        zone, detail = m.group(1), m.group(2)
        nonzero = [p.strip() for p in detail.split(",") if not p.strip().startswith("0 ")]
        if nonzero:
            restes += 1
            print("  %-22s %s" % (zone, ", ".join(nonzero)))
    if restes == 0:
        print("  aucun")
    for l in attention:
        print("  " + l)
    print()
    print("Détail de chaque défaut (avec coordonnées) : outils/rapports/<niveau>.txt")
    print("Tests en jeu : outils/tests/testeur.lua (parcours, robots qui suivent les rampes, boss)")
    print("               outils/tests/monstres.lua (chaque monstre apparaît, au sol, hors des murs)")
    return 0 if restes == 0 and not attention else 1


if __name__ == "__main__":
    sys.exit(main())
