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
| **hub** | la nouvelle aile (annexes), la Grand-Route, la route du château, Bourg-Champignon, la Vallée du Miroir (et la Grande Galerie, la salle secrète) | Lieux de passage. Une étoile ne fait pas sortir. Une chute ramène au début du lieu. Étoile des 100 pièces seulement à la Grand-Route et au Bourg. |
| **niveau** (vrai niveau) | Mine de Cristal, Collines Sucrées, Fête Foraine, Galerie sans fin, Trois Époques, Coulisses | Derrière un tableau, **comme le jeu d'origine** : étoile des **100 pièces**, qui **ne fait pas sortir** (on reste dans le niveau) ; pièces gardées dans **tout** le niveau (changer de zone avec `changer_zone`, jamais `warp_to_warpnode` dans le même niveau : il recharge le niveau et remet les pièces à zéro) ; une étoile fait **ressortir du tableau** (Mario saute hors du tableau, menu de sauvegarde) ; une chute **tue** (une vie en moins, Mario ressort à plat ventre devant le tableau) ; « Quitter le niveau » : ressort à plat ventre, sans perdre de vie. Environ 7 étoiles (6 + les 100 pièces). |
| **bonus** (petit niveau) | les tableaux du château (Îles, Glacier...), la fontaine, le Verger Volant, la Nuit étoilée, la Mer de nuages, la Cuisine et la Bibliothèque géantes (zones 2 et 3 de la Galerie, par le mini-champignon des salles normales, zones 6 et 7) | Un vrai niveau en miniature : une étoile fait sortir, une chute tue. Pas d'étoile des 100 pièces. **Exception : la Mer de nuages**, où une chute ramène devant le tableau sans mourir. |

Sorties des vrais niveaux de la mairie : dans le niveau, 0xF0 -> noeud 0x1E (étoile) et 0xF1 ->
0x1F (chute) ; `main.lua` (before_warp) les envoie devant le tableau de la mairie
(`VILLAGE_DONNEES.sorties_mairie` : `bhvPaintingStarCollectWarp` / `bhvPaintingDeathWarp`).
Les Coulisses (niveau 65, `voyage_studio.lua`) : on y entre par la toile du théâtre du Bourg (village
zone 5) ; leurs sorties vont devant cette toile (`VILLAGE_DONNEES.sorties_theatre`, avec `zone = 5`).
Les niveaux du ciel ressortent au 1er étage du château par 0x64 (point « mort » du tableau de
Trempe-Sèche : pas de menu de sauvegarde).

## Progression

- Portes à étoiles du mod (toutes étoiles comptées, chiffre sur une plaque au-dessus de la porte) :
  **1** (aile / Grande Galerie), **15** (porte de la cour vers la route du château), **30** (porte
  de la mairie du Bourg, `ETOILES_MAIRIE`). Toutes les autres portes du mod : 0. Les portes du
  château d'origine ne sont pas à nous.
- Objets de quête (pinceaux, épis d'or, mécanismes) : gardés **pour toujours** une fois pris
  (mod_storage). Les pièces, elles, repartent à chaque visite.
- Le 4ᵉ tableau de la mairie : réservé à un niveau secret, ouvert avec **toutes** les étoiles du mod.

Écarts connus avec ce cadre (à aligner au cas par cas, en demandant) : dans certains petits
niveaux, une étoile ne fait pas sortir ; la Mine et les Collines n'ont pas été revues ; dans l'aile,
les étoiles du labyrinthe et de la Tour font encore sortir (vers le hall).

## Pièges du moteur

- Une seule très grande surface (plus de ~20 000 de côté) fait déborder un calcul en entiers du
  moteur : Mario se croit hors du niveau. Découper en dalles (ex. `vide_lointain`).
- `string.format("%d", x)` plante si x n'est pas entier (Lua 5.4) : utiliser `%.0f`.
- Vérifier la syntaxe Lua avec `luac5.4 -p fichier.lua`.

## Idées de niveaux en réserve

`docs/idees_niveaux.md` : concepts gardés pour les prochains niveaux (préférés du joueur : Deux Époques,
Reflet, Rêve, Coulisses, Livre animé), et le 4ᵉ tableau de la mairie voilé qui se peint au fil des
étoiles du mod. Les Trois Époques (ex-Deux Époques, le 4ᵉ tableau) : `docs/trois_epoques_conception.md`.
Les Coulisses (fait) : `docs/coulisses_conception.md`. Carnet du mod : bits 13 à 34 pris (6 à 12 à éviter ; entiers de 64 bits, donc libre jusqu'à 62).
La Vallée du Miroir (niveau 66, `voyage_vallee.lua`, derrière la porte du nord du Bourg) et la suite proposée :
`docs/vallee_miroir_conception.md`. Son type (hub) a été choisi sans demande précise : à confirmer.

## Le jeu indépendant (`jeu/`)

**Avant de se lancer dans une demande : en faire un résumé, et attendre que le joueur le valide** (demande du 24 décembre).
**Plus de vidéo, sauf s'il la demande** (25 décembre) : à la fin de chaque livraison, lui dire par écrit où chaque chose a changé.

Jeu Godot 4.8 tiré des idées du mod (voir `jeu/README.md`), à déplacer un jour dans son propre dépôt. Les six chapitres et le Grand Pays sont jouables, jusqu'à la fin et après.
- L'histoire, les personnages et les cinq pigments : `jeu/docs/histoire.md`. S'y tenir ; ne pas révéler la fin (Ocre) dans les messages sans prévenir.
- Les personnages et objets sont sculptés par `jeu/outils/personnages.py` ; les scènes et dialogues sont dans `jeu/scripts/histoire.gd`.
- **Rien de Nintendo** : ni nom, ni personnage, ni image, ni son, ni code. `exporter_niveaux.py` refuse les textures du jeu d'origine.
- **On oublie le style et les règles de Mario 64** (demande du joueur) : bâtiments ronds, lisses, qui ressemblent à de vraies maisons, à la taille du
  personnage ; lieux bien agencés. Les niveaux du mod sont des idées, pas des plans à recopier. Règles : `jeu/docs/regles.md` ; déroulé : `jeu/docs/scenario.md`.
- Couleurs, gouttes, perles : `jeu/docs/regles.md` (trouver les primaires, fabriquer les mélanges une première fois, séparer, éclairer). Trois pastilles de vie au début, six à la fin ; petits bocaux qui s'agrandissent. Les perles se placent avec `outils/perles.py`.
- Le grand plan (demande du joueur) : `jeu/docs/grand_plan.pdf`, source `jeu/docs/plan/grand.html`. Le bourg n'est que l'acte 1 ; ensuite le **Grand Pays** à pied
  (`grandpays.py`), le vert et le rouge dans l'ordre qu'on veut, des outils donnés par des personnages, des petits tableaux cachés, des choix.
- Scripts : `histoire.gd` (scènes, objectifs, conseils), `habitants.gd` (fiches, quêtes), `menus.gd` (menus, carnet, atelier du développeur), `reveils.gd` (ce que chaque éclat
  remet en marche), `objets_caches.gd`, `objets_toiles.gd`, `objets_livre.gd` (les pages qui se déplient), `objets_oublis.gd` et `objets_pays.gd` (outils, tableaux cachés, Grand Pays, taille-crayon, punaise), `rival.gd`, `course.gd`, `duel.gd` et `poursuite.gd` (Fusain, le rival, et ses trois rencontres), `carte.gd` et `outils/peindre_cartes.py` (cartes, lointains peints).
- **Refonte validée** (24 décembre, `jeu/docs/audit_refonte.md`, en PDF : `cd jeu/docs/plan && python3 refonte.py && node refonte.js`) : tout l'audit, avec la première proposition pour les choix A à F. Ce que fait chaque
  couleur et chaque combat est validé : `jeu/docs/couleurs_combat.md` (à lire avant de toucher à la peinture ou aux ennemis). Pas de nouveau niveau, on stabilise l'existant.
- **Progression** (refonte) : un seul saut du début à la fin, jamais de double ni de triple saut ; une **plume perdue** (`ob("plume_perdue", …)`) là où il faut monter plus haut. Saut en longueur avec le jaune ; **pas de coup de pinceau avant le bleu** (`Jeu.geste("coup")`, appris par Fusain) : tout ce qui se joue
  avant doit être possible sans lui. La leçon du jaune : `lecon.gd` ; le trait, le cercle, la peinture fraîche : `trace.gd`. Les éclats repeignent le grand portrait (`grand_portrait.gd`), les perles paient les six chantiers du bourg (`chantiers.gd`, formes dans `bourg.py`, maison d'Ocre dans `maisons.py`).
- **Histoires** : chaque habitant, chaque ennemi, chaque grande figure a la sienne (demande du joueur). Textes et carnet : `recits.gd` ; dans le monde : `objets_recits.gd` ; le fil : `jeu/docs/recits.md`. Un nouveau personnage a
  un manque, un geste, et quelqu'un qui change ; pas une liste à ramasser.
- **Recolorier** : un nouveau lieu arrive délavé (`Jeu.pale`, `Jeu.part_couleurs`), ses éclats et ses coins oubliés lui rendent ses couleurs ; jamais obligatoire. **Trois difficultés** (`Jeu.NIVEAUX`, `allure()`, `large()`) : un ennemi
  multiplie sa vitesse par `Jeu.allure()`, une épreuve chronométrée son temps par `Jeu.large()`.
- Menus et boutique : `papeterie.gd` (boîtes et couleurs qui suivent les pigments trouvés ; images `outils/papeterie.py`, `outils/icones.gd`), `cabine.gd` (Ocre essaie avant d'acheter), `pinceaux.gd` (la collection).
- Ce qui attend ceux qui reviennent : `oublis.gd` (coins oubliés, grosses gouttes sèches : places et phrases) et `objets_oublis.gd` (les objets, le stylo en relief). Chercher une place libre : `godot -- --places <lieu>`.
- Les lieux sont sculptés par `jeu/outils/` : `bati.py` (les formes), `bourg.py`, `jardin.py`, `interieurs.py`, `vallee.py`, `collines.py`, `mine.py`, `fete.py`, `coulisses.py`, `reve.py`, `maisons.py` (intérieurs), `iles.py`, `cuisine.py`, `bibliotheque.py`, `livre.py`, `grandpays.py` (briques communes : `pays.py`), puis `lods.gd`. Les `.bin` ne sont pas dans le dépôt : `jeu/outils/tout.sh <godot>` les refabrique.
- **Le Grand Pays et ses Collines sont un seul lieu** (`jeu/docs/nouveau_pays.md`) : `relief_pays.py` (terrain, routes), `grandpays.py` (tout ce qui est posé), `collines.py` (des formes seulement), `croquis_carte.py`. Les Collines sont une **région** (`scripts/regions.gd` : `monde.region`, `Regions.pays/toutes/de`),
  elles gardent leurs éclats, perles, codes `COL-…` ; un objet du fichier en est s'il dit `lieu: collines`. **La carte qu'on peint** : `scripts/parcelles.gd` (jaune blé, bleu eau, vert colline, rouge air chaud) ; état d'essai `grandpays!tout+e@champ~jaune,riviere~bleu`. Une perle peut attendre une étape (`apres`) et avoir sa couleur (`teinte`).
  Essais `regions carte_peinte parcelles riviere plateau_blanc grandpays collines`. Piège : une image encore en train de s'écrire pendant `--import` reste à moitié peinte ; effacer `.godot/imported/<image>-*` et réimporter.
- Les matières (`outils/textures_bati.py`) : la roche a deux dessins, les parois (`b_roche`, des couches) et ce qui est à plat (`b_dessus`) ; `b_feuille` pour les grands arbres. Une nouvelle image de lieu : `mipmaps/generate=true` dans son `.import` (essai `regles`).
- **L'île, la mer, le pont** (`jeu/docs/ile.md`) : `mer.py` (rivage), `scripts/mer.gd` (les règles : papier qui blanchit, noyade, réveil sur la plage), `muraille.py`, `pont.py` (bâti deux fois, au bourg et au Grand Pays, au même endroit),
  `sas.gd` + `avance.gd` + `Monde.glisser` (on change de lieu DANS la tour, portes fermées), `recifs.py` (la muraille continue dans la mer : **on ne la contourne jamais**), `panorama.py` (la côte peinte vue du bourg), `lointains.py` + `lointains.gd` (les lieux voisins vus de loin, et le pays qui continue ; à relancer pour un lieu refait, après ses `lods`). Essais `mer col sas contourne`.
- **Le lieu d'à côté se prépare en marchant** (`avance.gd`) : jamais de `load()` dans `_fait` (il tourne dans un fil : le moteur lirait l'image deux fois, et planterait si l'on quitte à ce moment-là) ; les très grands terrains (plus de 25 000 triangles) sont découpés en carrés (`Avance.decoupe`), sinon l'image s'arrête ; pas les bâtiments (aux coutures, Ocre est poussé d'un centimètre, et tombe des escaliers) ; un triangle va dans tous les carrés qu'il touche, sinon les rayons passent entre deux morceaux. Essais `part part2 sols_entiers` ; mesure à la main : `TOUR=1 … --essais charge`.
- **La caméra ne sort jamais d'une pièce** (demande du joueur) : dans un lieu `interieur`, elle bute sur les murs (couche 16 comprise), monte vers le plafond et s'écarte du mur (`camera.gd`, `_sous_le_plafond`, `_ecarte`). **Plume ne traverse pas les murs** : `plume.gd`, `_se_place`, `_chemin`, `_avance`. Essais `dedans`, `plume_murs`.
- L'encre d'une tache colore tout son corps : `Corps.encrer`. Les visages (`shaders/visage.gdshader`) sont tirés vers la caméra pour ne pas s'enfoncer dans la peau simplifiée des versions allégées.
- **La place de chaque chose** (demande du joueur) : rien ne se pose au hasard. Pas d'objet dans un autre, pas de banc tourné vers un mur ni loin de tout, pas d'arbre ni de pot de fleurs au
  milieu d'un chemin ; les routes se suivent, mènent quelque part et n'ont ni creux ni bosse sans raison ; chaque chose est dans un endroit qui lui va. À vérifier pour chaque lieu nouveau ou modifié :
  `outils/placement.py [lieux…]` donne les soupçons, à regarder un par un en image ; `godot --headless -- --pose <lieu> <dossier>` puis
  `outils/pose.py` cherchent ce qui clignote, flotte ou est à moitié dans le sol ; l'essai `murs` vérifie que le pinceau ne traverse rien. Un chemin déplacé : refaire aussi l'image du sol (`python3 <lieu>.py --sol`), puis `lods.gd` et `codes.py`.
- **Le visage d'Ocre** : `scripts/mines.gd` (les expressions). Dans une scène : `hi.mine("triste")`, ou un troisième mot après une réplique, `["plume", "Oh !", "surpris"]`. Planche : captures `mines1` à `mines3`.
- **Les couleurs agissent** (lot 4, `jeu/docs/lot4.md`) : `sol.gd` (ce que la peinture fraîche fait à ce qui marche dessus : tout ce qui bouge s'en sert), `encres.gd` et `Objets.Tache` (les six encres), `ombres.gd` (le violet couche une chose dans son ombre,
  le jaune la relève ; gardé dans la partie ; perles cachées dessous : `DESSOUS` dans `perles.py`). Une couleur se mérite : des étapes, un gardien, un grand moment ; `objets_gardiens.gd` (terriers du Roi, la Mine **dans le noir** tant que la forge est éteinte),
  `objets_betes.gd` (Pot de colle, Faufil, Agrafeuse, Rouleau adhésif, Caméléon ; essais `colle faufil agrafeuse ruban cameleon`),
  le flacon qui fixe la peinture et l'eau claire qui l'enlève (`heros.gd`, `trace.gd` : `fixer`, `laver`, `effacer(p, rayon, tout)` ; essais `fixatif eau_claire`),
  `stands.gd` (les stands de la Fête, la roue en morceaux), duel **avant** le rouge, poursuite **avant** le violet. Essais `sol glisse encres chacun couche couche2 couche3 stands roue`.
- Un ennemi qui poursuit passe à côté d'un poteau ou d'un tronc : `detour.gd`, `velocity = detour.pas(dt, velocity)` juste avant `move_and_slide()` (pas pour ceux qui doivent se cogner : la tache rouge, le taille-crayon, le Rouleau adhésif). Essai `detour`.
- Le premier acte refait : `matin.gd` (du réveil au jaune, tout droit), `port.gd` et `outils/port.py` (le petit phare et ses trois pièces, après le jaune), `objets_lanterne.gd` (les pièces, la grosse tache), `galerie.gd` (les couleurs de la Galerie, une par une ; **dorée avec le jaune**, le joueur y tient), `objets_vallee.gd` (les trois aventures des miroirs), `objets_marine.gd` (Marine, la gardienne du bleu : le combat sur le lac de papier, puis l'amie qui nage), `ouverture.gd` (le début). Les encres des taches : `Objets.Tache`, `encre="orange"` ; une encre reste grise tant qu'on n'a pas sa couleur contraire.
- Couleurs : tout s'écrit en **couleurs d'écran** (le moteur affiche ALBEDO tel quel) ; jamais de `srgb_to_linear` ni de `pow(…, 2.2)`.
- Personnages **mignons et enfantins** (demande du joueur). Après un changement de `personnages.py` : `lods.gd -- persos`.
- **La veille** (`scripts/veille.gd`, `Jeu.veille()` ; plan et audit du début : `jeu/docs/debut.md`) : avant la nuit, on peint avec les couleurs des pots, puis avec toute la palette de Garance, **sans leurs pouvoirs** ; ses croquis gris se réveillent dans la
  couleur choisie (`Jeu.etat["eveilles"]`), se figent la nuit, et se réveillent chacun quand sa couleur revient. Ni ennemi, ni éclat, ni perle. **Le bourg est DANS la toile : on ne le voit jamais depuis le Jardin** (demande du joueur).
- **Lot 6, validé le 25 décembre** (`jeu/docs/refonte_pays.md`) : la mer qu'on ne contourne pas et le lointain peint, la Vallée (terrain, arrivée, observatoire ; mécaniques gardées), le Grand Pays et les Collines **refaits de zéro en un seul pays** avec la carte qu'on peint : faits. Reste la Mine autour du wagonnet. Un plan écrit de chaque lieu avant de bâtir.
- L'atelier du développeur est caché (code, ou 100 %) ; F2 reste dans les versions d'essai (`Jeu.ESSAI`). La largeur du trait se choisit en peignant (`pinceaux.gd`). L'ombre est immédiate (`heros.gd`, `ombre_possible`).
- Idées du joueur du 25 décembre (début du jeu, pinceau noir de Fusain, largeur fixe par pinceau, ombre immédiate, atelier à 100 %) : `jeu/docs/idees_25dec.md`. À coder seulement après son accord. **Le début d'abord** ; le noir, plus tard, quand il le dira.
- Vocabulaire : éclat de couleur, goutte, perle (l'argent, unique), tache, gomme, pantin.
- Après un changement : `jeu/outils/essais.sh <godot>`. **Un fichier de `shaders/` touché : `xvfb-run -a <godot> --path . -s outils/shaders.gd`** (rien ne doit dire SHADER ERROR ; les essais sans écran ne compilent pas les matières, et une version est partie un jour sans l'eau des lacs). Godot se télécharge depuis le miroir SourceForge `godot-engine.mirror`.
- Bourg-Palette est le cœur du jeu, avec la Galerie dedans. La suite : les souvenirs de Garance (chapitre 5 : le Livre animé et Sépia, la ville aux trois couches, faits), puis le dernier tableau (chapitre 6, fait). Sépia : `outils/sepia.py`, `scripts/couches.gd`, `scripts/objets_sepia.gd`, plan dans `jeu/docs/sepia.md`.
- Chapitre 6 : `outils/dernier.py` (Grand Essai, nuit, crayon), `outils/page.py` (la première page), `scripts/lumiere.gd` (lanterne, verres, lampes, phares), `scripts/finale.gd` (scènes, objectifs, fête, après la fin), `scripts/grande_toile.gd` (la toile qu'on peint), `scripts/generique.gd`, `outils/peindre_monde.py` (l'image de la grande toile). Conception : `jeu/docs/dernier_tableau.md`. **116 éclats** (`Histoire.TOTAL`), **231 perles** : à tenir à jour avec le README et `docs/regles.md`.
- Le Reflet (tableau caché au fond du lac de la Vallée) : `outils/reflet.py`, `scripts/reflet.gd`, `scripts/objets_reflet.gd`, conception `jeu/docs/reflet.md`.
- Le Grand Buvard (deuxième grand combat, place haute de Sépia) et les petits buvards qui boivent dans les pots : `scripts/objets_buvard.gd` (`ObjetsE`), scènes `tampon_*` dans `histoire.gd` ; essais `tampon` et `buvard`. Musique des combats : `m_combat`.
- Le Puits (tableau caché au fond du vieux puits du bourg) : `outils/puits.py`, `scripts/puits.gd` (le fil, les scènes), `scripts/objets_puits.gd` (conques, Outremer, huîtres...), conception `jeu/docs/puits.md`. Grosses huîtres des autres lacs : `Oublis.HUITRES`.
- Le compas (se balancer d'anneau en anneau) : `scripts/compas.gd`, constantes `COMPAS_*` dans `heros.gd` ; anneaux à 7,3-7,9 m l'un de l'autre, au plus 1,4 m plus haut. La Nuit étoilée (tableau caché dans l'observatoire de Cobalt) : `outils/nuit.py`, `scripts/nuit.gd` (le fil),
  `scripts/objets_nuit.gd`, `scripts/observatoire.gd`, conception `jeu/docs/nuit.md` ; essais `compas nuit0…nuit4 nuit_voyage tombee_* cobalt`.
- L'eau vue de dessous (tous les lacs) : `scripts/sous_eau.gd`, `sous_l_eau()` dans `shaders/couleurs.gdshaderinc`, son étouffé par le bus « Monde » (`Jeu.etouffe`).
- **Le manuel** (`jeu/docs/manuel.pdf`, demande du joueur) : chaque chose a un code (`VAL-E3`, `BOU-B7`, `T-103`, `F-201`, `J-68`, `SON-312`, `X-4`), le même qu'à l'écran avec F5 (F6 : une photo). Le joueur signale les problèmes avec ces codes :
  `grep` le code dans `assets/niveaux/*.json` ou `assets/codes.json`. Les codes ne changent jamais (`outils/codes.py`, mémoire dans `outils/codes.json`) ; phrases : `outils/manuel_textes.py` ; mise en page : `outils/manuel.py`, `docs/plan/manuel.css` ;
  photos : `scripts/catalogue.gd`. **Ne refaire le manuel (`outils/manuel.sh <godot>`) que quand le joueur le demande explicitement** (demande du 24 décembre) ; les codes de F5, eux, suivent toujours (`codes.py`).
