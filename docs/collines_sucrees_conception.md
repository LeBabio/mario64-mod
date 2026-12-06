# Les Collines Sucrées : conception du niveau (version 2, revue après tes retours)

## Ce qui n'allait pas dans la version 1
- **Trop petit et trop linéaire** : on voyait tout depuis le départ. Les 5 étoiles étaient « posées »
  au bout de chemins évidents (le sommet du gâteau, le fond du lac, la sucette…), sans rien à chercher.
- **Pas un vrai niveau** : pas de sélecteur d'étoiles, pas de nom de mission, pas d'étoile des 100 pièces.
- **Défauts** : le pont du départ se superposait au biscuit et à la prairie (deux surfaces à la même
  hauteur : la texture clignotait) ; le toit de la maison ne suivait pas les pignons (trous).
- **Ce qui marchait** : le Grand Gâteau à escalader, les gelées rebondissantes, les gaufrettes mobiles,
  les textures dessinées.

## Principes (inspirés des niveaux de Mario 64)
1. **Un repère central visible de partout**, comme la montagne de Bob-omb ou le Mont Froid : le
   Grand Gâteau, plus grand (5 étages, 3 000 de haut), qu'on escalade **en spirale** : chaque étage
   s'atteint d'un côté différent, avec une mécanique différente (marches, gelée, Thwomp,
   ascenseur, bougies). On fait le tour du gâteau en montant, et on voit tout le niveau.
2. **Des régions qui ont chacune leur ambiance et leur mécanique**, autour du gâteau : la prairie et
   le village (au centre), le lac de chocolat (ouest, nage), la fosse de caramel (est, plateformes
   mobiles et boss), le ciel de barbe à papa (en hauteur), et l'intérieur de la maison (une zone à part,
   comme la glissade de la princesse).
3. **Une étoile par région**, et chaque étoile demande de **chercher** : un passage caché, un indice
   sur un panneau, une gelée secrète, une épave sous l'eau. On apprend le niveau en jouant les 6 missions.
4. **Le vrai sélecteur d'étoiles** du jeu, avec le nom des 6 missions, plus une **7e étoile** pour
   les 100 pièces (comme les 15 niveaux du jeu).
5. **La taille** : tout l'espace utilisable (±7 800), et surtout **la hauteur** (le gâteau à 3 000,
   les nuages à 2 300–3 000, le lac à −1 600), plus une zone intérieure pour la glissade.

## Le plan
```
                 nord (z −7 800)
        ┌───────────────────────────────────┐
        │ lac de      │ GRAND  │  fosse de   │
        │ chocolat    │ GÂTEAU │  caramel    │   ciel : nuages de barbe à papa
        │ (épave)     │        │ (île du     │   au-dessus de l'est, jusqu'à la
        │             │        │  Gros Bully)│   Sucette céleste
        │             │prairie │             │
        │             │village │ forêt de    │
        │             │maison  │ sucettes    │
        └─────────────┴───┬────┴─────────────┘
                          │ pont de gaufrette (rampe)
                   biscuit de départ (sud, z +7 600)
```

## Les 7 étoiles
| # | Mission | Où, et ce qu'il faut chercher |
|---|---|---|
| 1 | **La cerise sur le gâteau** | Escalader le Grand Gâteau en spirale : marches de chocolat (sud), gelée (est), Thwomp sur les blocs (nord), ascenseur de gaufrette (ouest), bougies (sud). |
| 2 | **Le Gros Bully du caramel** | Rejoindre l'île au milieu du caramel (gaufrettes mobiles, ou piliers par le sud) et pousser le Gros Bully dans le caramel brûlant. L'étoile apparaît sur l'île. |
| 3 | **L'épave du lac de chocolat** | Le mât et la voile dépassent de l'eau : dessous, un vrai bateau en biscuit coulé (coque effilée, pont de gaufrette, château arrière, hublots, mâts de réglisse, nid-de-pie). La brèche de la poupe mène à **la cale** (une zone à part) : on remonte à la surface, on traverse au-dessus de l'eau (passerelle, caisses, on grimpe au grand mât, on suit la vergue) jusqu'à la cabine du capitaine, où attend une **casquette de métal**. Un courant de chocolat empêche de nager jusqu'au fond : seul **Mario de métal**, assez lourd, y descend. L'étoile est au fond, dans un enclos de caisses. Un trou au bas de la poupe ramène dans le lac. |
| 4 | **La sucette dans les nuages** | Un panneau du village parle d'une « gelée violette cachée parmi les sucettes ». Dans la forêt de sucettes, une super-gelée envoie très haut, sur les nuages de barbe à papa. On suit les nuages jusqu'à la Sucette céleste. |
| 5 | **Les 8 pièces rouges** | Dispersées dans tout le niveau, souvent dans des recoins : faîte du toit, sous le pont, sommet de la fontaine de chocolat, sommet de sucette, nuage, île de guimauve, derrière le gâteau, derrière le biscuit. L'étoile apparaît sur le biscuit de départ. Le panneau du départ dit combien il en reste, et quand il en reste 1 ou 2, un message dit où les chercher. |
| 6 | **Le toboggan de la maison** | On entre dans la maison en pain d'épices : un grenier tout en haut, puis un **long toboggan** (environ 6 000 de dénivelé) : virages relevés, un passage étroit sans bords, deux **trous à sauter**, une chicane, des blocs de sucre d'orge à éviter. Si on tombe, retour en haut. Les pièces suivent la bonne trajectoire. L'étoile est dans la salle d'arrivée ; une porte ramène devant la maison. |
| 7 | **100 pièces** | Pièces jaunes, rouges, ennemis, et un interrupteur bleu caché qui fait apparaître des pièces bleues. |

Les missions ne changent pas le niveau (comme beaucoup de niveaux du jeu, toutes les étoiles sont
prenables quelle que soit la mission choisie) ; le sélecteur sert à choisir son objectif et à voir
les étoiles déjà trouvées.

## Ennemis (répartis par région, jamais sur un point d'arrivée)
- Prairie : Goombas, Bob-ombs, un Chuckya près de la maison.
- Gâteau : Goombas (étage 1), un petit Bully (étage 2, à la place du Pokey qui s'affichait mal), un Thwomp (étage 3), un Maskass volant (étage 4).
- Lac : Bubs autour de l'épave, Skeeters à la surface ; dans la cale, deux Swoops.
- Caramel : petits Bullies sur les rives, le Gros Bully sur l'île.
- Ciel : Maskass volants autour des nuages.

## Détails techniques
- Cours : « The End » (n°25), dont l'emplacement de sauvegarde n'est utilisé par aucune étoile du jeu :
  7 étoiles libres (6 missions + 100 pièces). Les anciennes étoiles des Collines (cours « Tour de la
  casquette ailée », n°1 à 5) correspondent à l'ancien niveau ; elles sont retirées une fois de la sauvegarde.
- Sélecteur : `HOOK_USE_ACT_SELECT` ; noms : `smlua_text_utils_act_name_replace`.
- Étoile du Gros Bully : le Gros Bully seul utilise `gLevelValues.starPositions.BigBullyTrioStarPos`
  (la version « avec sbires » utilise `BigBullyStarPos`) : on change les deux le temps d'être dans les
  Collines, et on remet les valeurs d'origine en sortant.
- Lac : agrandi (x −7 700 à −3 000), falaises de biscuit, une **fontaine de chocolat** à étages
  (pièces, pièce rouge au sommet) et deux gaufrettes mobiles sur l'eau.
- Cale (zone 3) : le courant est fait dans `main.lua` (tant que Mario n'est pas en métal, il remonte) ;
  la casquette de métal réapparaît sur la table si on la perd.
- Toboggan : le tracé est une courbe (Catmull-Rom) passant par des points de contrôle dans
  `outils/generer_salle.py` ; le générateur vérifie que les virages ne sont pas trop serrés et écrit
  `outils/tests/chemin_toboggan.lua`, que le testeur utilise pour faire descendre Mario tout seul.
- Étoile des 100 pièces : `bhv_spawn_star_no_level_exit(m.marioObj, 6, true)` quand on dépasse 100 pièces.
- Toboggan : zone 2 au terrain `TERRAIN_SLIDE` (comme la glissade de la princesse).

## Retours corrigés (après la version 2)
- Bateau refait (il était mal fait, avec des textures cassées autour de la porte).
- Étoile de l'épave plus difficile : la cale et Mario de métal (voir l'étoile 3).
- Toboggan refait : beaucoup plus long, plus difficile, pièces mieux placées.
- Nuage sous la Sucette céleste (elle ne flotte plus dans le vide).
- Le Pokey du gâteau (affichage tout rouge) remplacé par un petit Bully.
- La pièce jaune fusionnée avec une pièce rouge sur le gâteau retirée.
- Aide pour la dernière pièce rouge (panneau du départ et messages).
- Étoile qui « n'apparaît pas » : c'était le mode première personne du pistolet à portails, qui
  empêchait la cinématique de l'étoile. Corrigé dans `pistolet-portails` (la première personne se
  coupe le temps de la cinématique).
