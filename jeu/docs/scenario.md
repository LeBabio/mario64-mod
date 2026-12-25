# Le déroulé du jeu

Plan proposé, à ajuster en jouant. Il ne raconte pas la fin (elle est dans `histoire.md`).

**La recette d'un chapitre** : un nouveau lieu, encore en croquis ; un pigment ; une couleur de plus sur la palette ; des passages qui s'ouvrent dans les anciens lieux ;
le bourg change et l'histoire avance.

| Chapitre | L'histoire | Grands lieux | Petits lieux | Ce qu'on gagne |
|---|---|---|---|---|
| **1. La Nuit Blanche** (jouable) | Le Blanc déborde, Garance disparaît | Jardin de l'Atelier (8), Bourg-Palette (9), Vallée du Miroir (7) | Le Reflet (7), au fond du lac ; le Puits (7), au fond du puits du bourg. *Gardiens : la grosse tache du clocher, puis Marine* | **jaune** : le trait qui arrête les taches, le cercle, la lueur, saut en longueur ; **bleu** : glisser, nager ; puis le coup de pinceau, appris par Fusain |
| **2. Le vert** (jouable) | Le Roi des taches a avalé le vert ; il devient un ami | Les Collines (7), avec le grand chêne, le labyrinthe de haies et le verger volant | | **vert** : rebondir, faire pousser |
| **3. Le rouge** (jouable) | Le bourg prépare une fête, mais le Blanc revient et en efface la moitié | Mine de Cristal (7), Fête Foraine (7) | | **rouge** : brûler le papier, s'envoler en ballon |
| **4. Le violet** (jouable) | On passe derrière la toile ; Garance n'a pas été enlevée, elle se cache | Coulisses (8), Le Rêve (6) | | **violet** : se coucher dans son ombre, marcher sur les ombres, lire les mots cachés |
| **5. Les souvenirs** (jouable) | Pourquoi Garance n'arrivait pas à finir : une ville dont elle a perdu le nom | Livre animé (7), Sépia, la ville aux trois couches (7) | | le **couteau à palette** : gratter la peinture pour changer de couche, même en plein saut |
| **6. Le dernier tableau** (jouable) | De tableau en tableau, jusqu'à elle | Le Grand Essai (3), l'essai de la nuit (3), l'essai au crayon (3), la première page | | la **lanterne** et ses trois verres ; après la fin, le **stylo en relief** |

*En italique : à inventer. Les autres partent d'une idée du mod.*

## Ce qui fait durer
- Une centaine d'éclats (116 aujourd'hui, entre parenthèses dans le tableau).
- Des **tableaux voilés**, raccourcis vers les lieux trouvés à pied, ou qui s'ouvrent au fil des éclats : 8 pour le vert, 14 pour le rouge, 24 pour le violet. Ensuite, les éclats repeignent le **grand portrait** (*fait*), et chaque étape raconte un peu de Garance.
- Des **retours** : chaque couleur ouvre des passages dans les anciens lieux (treilles et bourgeons pour le vert, braséros et murs de papier pour le rouge, ombres et barreaux pour le violet).
- Le bourg vivant : des habitants réveillés à chaque couleur, avec leurs petites demandes ; des maisons à repeindre.
- **Un monde à recolorier** : chaque lieu arrive délavé et retrouve ses couleurs quand on y joue (*fait*, `regles.md`).
- **Trois difficultés** (*fait*).
- Après la fin : Garance est rentrée à l'Atelier, le tableau fini est à la Galerie, et on continue (*fait*). Idées en réserve : la Maquette (tous les éclats) et un second personnage jouable.

## Décidé
- Au chapitre 3, le Blanc efface la moitié du bourg. On ne perd **aucun éclat**, et les maisons repeintes par le joueur gardent leurs couleurs :
  c'est la première fois qu'on voit que ce qu'Ocre peint ne s'efface pas. Cinq murs de papier à brûler, et tout revient.

## La version 2 : le grand plan (demande du joueur, 23 décembre)
Sur papier : `docs/grand_plan.pdf` (source : `docs/plan/grand.html`). Il complète le tableau ci-dessus :
- **Le bourg n'est que l'acte 1.** Avec le jaune et le bleu, la porte du nord s'ouvre sur le **Grand Pays**, qu'on explore à pied : l'archipel, les Collines, la Mine,
  la Fête, les Marges. Les grands tableaux de la Galerie deviennent des raccourcis. Le vert et le rouge se font dans l'ordre qu'on veut.
  *Fait :* la porte du nord, le Grand Pays (8 éclats, six points de vue, la carte de Sienne, les taille-crayons), le passage à pied vers la Mine, l'ordre libre. Depuis le lot 6 (`nouveau_pays.md`), les Collines sont l'ouest du pays, et le pays se repeint depuis ses maquettes.
- **Trouver, mélanger, séparer, éclairer** (règles dans `regles.md`). Au début les gouttes sont grises et le pinceau ne peint pas. Les trois primaires se trouvent ; vert, orange et
  violet se fabriquent une première fois à la main (*fait*). Le couteau sépare les gouttes mélangées (*fait*). La lumière et ses trois verres, à la fin du jeu (*fait*, `lumiere.gd`).
- **Les perles sont l'argent** : uniques, invisibles tant que leur couleur manque (*fait*). Elles réparent aussi le bourg : six chantiers (*fait*, `chantiers.gd`).
- **Un éclat sert** : une chose du lieu se remet en marche, des gouttes de couleur y repoussent, les ennemis n'y reviennent plus, un passage s'ouvre.
- **Des outils** donnés par des personnages (loupe, éponge, pochoir, compas, couteau) et **dix petits tableaux cachés**, qui demandent une compétence et en donnent une.
  *Fait :* la loupe, le couteau, le compas ; les Îles du Ciel, la Cuisine et la Bibliothèque géantes, le Reflet, le Puits, la Nuit étoilée.
- **Des gens qui ont une histoire** : habitants, ennemis et grandes figures (*fait*, `recits.md`). Le rival : **Fusain**, qui dessine tout en noir et trouve la couleur brouillonne. Première rencontre : une course sur les toits du bourg, quand la porte du nord s'ouvre
  (*fait*, `course.gd`). Deuxième : un duel de pinceaux au-dessus du gouffre de la Mine, juste avant d'allumer la forge (*fait*, `duel.gd`). Troisième : une poursuite
  d'ombres dans les Coulisses, juste avant le violet, jusqu'à la loge de Garance, et un choix : des joues roses, des joues orange, ou « tu es fini comme ça » (*fait*, `poursuite.gd`). Après, on le retrouve au bourg.
