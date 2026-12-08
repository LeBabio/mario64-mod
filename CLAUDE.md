# Château Secret (mod sm64coopdx) — notes de travail

- Répondre en français. Le joueur utilise sm64coopdx sous Windows (`%appdata%\sm64coopdx\mods\`).
- Ne jamais committer la ROM ni des fichiers tirés de la ROM.
- Esprit du mod : les étoiles sont **cachées ou se méritent** (pas trop faciles).
- Dès qu'on ajoute ou déplace des étoiles : vérifier la numérotation (sauvegarde / carnet, pas de
  doublon, bits 6 à 12 du carnet à éviter), le menu Aventure et les totaux du README.
- Les niveaux sont générés par `outils/*.py` ; ne pas modifier à la main les fichiers générés
  (`levels/`, `actors/`, `donnees_*.lua`).

## Les trois types de lieux

Les règles sont codées dans `mods/chateau-secret/types_niveaux.lua` (`TYPES_NIVEAUX`,
`type_niveau(niv, zone)`, `regle_niveau(niv, zone, nom)`, `changer_zone(niv, zone, noeud)`).
Tout nouveau lieu se range dans un type. **Quand une demande ne précise pas le type d'un nouveau
niveau, le demander.** Quand une modification touche à ces règles, demander aussi.

| Type | Lieux | Ce qu'on attend |
|---|---|---|
| **hub** | la nouvelle aile (annexes), la Grand-Route, la route du château, Bourg-Champignon (et la Grande Galerie, la salle secrète) | Lieux de passage. Une étoile ne fait pas sortir. Une chute ramène au début du lieu. Pas d'étoile des 100 pièces. |
| **niveau** (vrai niveau) | Mine de Cristal, Collines Sucrées, Fête Foraine, Galerie sans fin | Derrière un tableau, **comme le jeu d'origine** : étoile des **100 pièces** ; pièces gardées dans **tout** le niveau (changer de zone avec `changer_zone`, jamais `warp_to_warpnode` dans le même niveau : il recharge le niveau et remet les pièces à zéro) ; une étoile fait **ressortir du tableau** (Mario saute hors du tableau, menu de sauvegarde) ; une chute **tue** (une vie en moins, Mario ressort à plat ventre devant le tableau) ; « Quitter le niveau » : ressort à plat ventre, sans perdre de vie. Environ 7 étoiles (6 + les 100 pièces). |
| **bonus** (petit niveau) | les tableaux du château (Îles, Glacier...), la fontaine, le Verger Volant, la Nuit étoilée, la Mer de nuages | Un vrai niveau en miniature : une étoile fait sortir, une chute tue. Pas d'étoile des 100 pièces. **Exception : la Mer de nuages**, où une chute ramène devant le tableau sans mourir. |

Sorties des vrais niveaux de la mairie : dans le niveau, 0xF0 -> noeud 0x1E (étoile) et 0xF1 ->
0x1F (chute) ; `main.lua` (before_warp) les envoie devant le tableau de la mairie
(`VILLAGE_DONNEES.sorties_mairie` : `bhvPaintingStarCollectWarp` / `bhvPaintingDeathWarp`).
Les niveaux du ciel ressortent au 1er étage du château par 0x64 (point « mort » du tableau de
Trempe-Sèche : pas de menu de sauvegarde).

Écarts connus avec ce cadre (à aligner au cas par cas, en demandant) : dans certains petits
niveaux, une étoile ne fait pas sortir ; la Mine et les Collines n'ont pas été revues.

## Pièges du moteur

- Une seule très grande surface (plus de ~20 000 de côté) fait déborder un calcul en entiers du
  moteur : Mario se croit hors du niveau. Découper en dalles (ex. `vide_lointain`).
- `string.format("%d", x)` plante si x n'est pas entier (Lua 5.4) : utiliser `%.0f`.
- Vérifier la syntaxe Lua avec `luac5.4 -p fichier.lua`.
