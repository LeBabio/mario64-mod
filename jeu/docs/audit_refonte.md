# Audit : faire un jeu qui tienne la route

24 décembre. À partir de tes trois listes de retours. **Rien de ce qui suit n'est codé** : je propose, tu valides, puis je le fais.
Aucun niveau nouveau : on range et on renforce ce qui existe. La fin de l'histoire n'est pas racontée ici.

## Ce qui ne va pas, en une phrase
**Le pinceau est l'idée du jeu, et on peut presque s'en passer.** Tout le reste en découle.

| Ce que tu as senti | Ce que j'ai trouvé dans le jeu |
|---|---|
| « Peindre au sol n'est pas assez utile. » | Sur six couleurs, **seul le jaune fait quelque chose à un ennemi** (l'orange aussi, qui en contient). Les cinq autres ne servent qu'à se déplacer ou à ouvrir. Et un simple clic bat presque tout. |
| « J'ai récupéré le bleu en 2 secondes. » | Entre le jaune et le bleu, le jeu ne demande que **trois attaques au sol**, sur trois miroirs. Pas de recherche, pas de gardien. |
| « Beaucoup trop de vie. » | On commence à 5 et on finit vers **20**, avec 3 de plus en réserve. Entrer dans un lieu remplit tout. On ne risque jamais rien. |
| « Du hasard » quand on est touché | C'est vrai : un choc jette deux gouttes de couleurs **tirées au sort**, qui ne viennent même pas de tes pots. |
| La peinture ne manque jamais | Un pot plein fait déjà **66 mètres** de trait au début du jeu. |
| « Le double saut, j'aime pas. » | J'ai rejoué tout le jeu sans : sur 1 606 vérifications, **10 échouent**, à trois ou quatre endroits. On peut donc l'enlever sans casse. |
| « La galerie a déjà toutes les couleurs. » | Les murs et le sol suivent bien les couleurs trouvées. Mais le bois, les rideaux et le tableau de la Vallée sont colorés dès le jaune. |

---

## 1. Une seule réserve : la peinture
- **La vie : 3 pastilles** au début, **6 au maximum**. Les couleurs n'en donnent plus ; trois grands moments du jeu en donnent une. (Au crayon : 5. À l'encre : 2.)
- **Plus de réserve de soins.** Un bocal plein est plein, la goutte reste par terre.
- **Un choc : une pastille en moins, et ton bocal le plus plein se renverse d'un tiers.** Ce qui tombe par terre est **exactement** ce que tu as perdu : même couleur, même quantité. Tu as
  quelques secondes pour tout reprendre.
- **Des petits bocaux qui grandissent.** Au début, 20 mètres de trait. À la fin, 60. Huit agrandissements : les gardiens, deux habitants, deux chez Mimosa. À l'écran, le bocal grandit pour de vrai.
- **Se soigner** : les gouttes mélangées (rares), et **les bancs**. S'asseoir rend toute la vie, et c'est là qu'on se réveille si on tombe. Tu voulais qu'on puisse s'asseoir : ça donne une raison à chaque banc.

**Mon avis :** je garde quand même des pastilles à côté de la peinture. Si la peinture était la seule vie, se battre te tuerait à petit feu, et on n'oserait plus peindre.

## 2. Le cercle : un seul geste pour tout
Tu avais trois idées : enfermer un ennemi, le battre avec la bonne couleur, faire disparaître ce qu'on entoure de violet. **C'est le même geste.** J'en ferais la base du jeu.

> **Tenir le clic et courir autour de quelque chose. Quand le trait se referme, l'intérieur se remplit tout seul, et la couleur agit sur tout ce qu'il y a dedans.**

Un cercle autour d'une tache demande environ deux secondes de course et les deux tiers d'un petit bocal : ça se prépare, et ça peut rater.

| Couleur | Le trait par terre | Le cercle refermé |
|---|---|---|
| **Jaune** | une barrière de lumière | allume ; révèle ce qui est caché |
| **Bleu** | on glisse dessus, les ennemis aussi | une flaque : fait flotter, éteint, trempe |
| **Rouge** | brûle le papier | un brasier, et l'air chaud qui monte |
| **Vert** | des feuilles qui font rebondir | un lierre qui attache, une plante qui soulève |
| **Orange** | une étincelle qu'on lance | un feu d'artifice : tout saute |
| **Violet** | on se couche dans son ombre | **la chose devient une ombre**, on passe à travers ; repeindre dessus la ramène |

**Mon avis sur le violet :** oui, mais seulement sur ce qui a un contour en pointillés. Sinon, un joueur ferait disparaître un habitant ou une porte dont il a besoin.

### La bonne couleur, la mauvaise
Tu as déjà validé que les trois couleurs ensemble rendent la vraie couleur. Les ennemis suivraient **la même règle** : une tache est un dessin noyé dans une encre, **donne-lui ce qui lui manque**, et elle guérit.

| La tache est… | Il lui manque… | Si on lui redonne sa propre couleur |
|---|---|---|
| violette | du **jaune** | elle boit, elle grossit, elle accélère |
| orange | du **bleu** | pareil |
| verte | du **rouge** | pareil |
| rouge | du **vert** | pareil |
| bleue | de l'**orange** | pareil |
| jaune | du **violet** | pareil |

- Une autre couleur la retient derrière le trait, mais ne la guérit pas.
- Dans un cercle **violet**, un ennemi devient une ombre : tu ne peux plus le toucher, **lui si**. C'est ta pénalité.
- On apprend une seule paire à la fois : jaune contre violet au bourg, la deuxième dans la Vallée, etc. Chaque encre a aussi son symbole, pour ceux qui voient mal les couleurs.

### Le coup de pinceau
**Au début, il n'existe pas**, comme tu le proposes. Sans couleur, on esquive ; avec le jaune, on encercle. Plus tard, c'est **Fusain** qui te l'apprend, après la course sur les toits, à la place du triple saut.
Un clic frappe, un clic tenu peint : un seul bouton pour le pinceau. Frapper repousse et étourdit, **mais ne guérit pas** : il faut toujours finir au pinceau.

## 3. Les sauts
- **Plus de double ni de triple saut.** Ce sont les couleurs qui font monter : les feuilles, le lierre, l'air chaud, Plume.
- **La plume perdue** : une plume de papier flotte à quelques endroits. On la prend en l'air, elle donne **un** saut de plus, une seule fois, et elle repousse quelques secondes après.
- Le grand saut accroupi, le saut mural et le saut en longueur restent.

## 4. Des ennemis à leur place
Aucun nouveau modèle : on range ceux qui existent, avec leur encre.

| Lieu | Qui, et pourquoi là | Ce qui marche |
|---|---|---|
| Jardin, bourg, clocher | des taches violettes : les pots se sont renversés | le cercle jaune |
| Vallée | taches violettes et orange, qui dorment sous le papier du lac | jaune, puis bleu |
| Grand Pays | taille-crayons dans la forêt des crayons ; punaises aux panneaux | le taille-crayon glisse sur le bleu et se coince ; la punaise se retourne |
| Collines | taches rouges et orange, à la cour du Roi | vert, bleu |
| Mine | taches vertes, et des taille-crayons : c'est une mine de crayon | rouge |
| Bourg, au retour du Blanc | **les gommes n'arrivent que là** : elles effacent le bourg | aucune couleur ne leur fait peur, mais elles s'usent en mangeant le trait |
| Fête | punaises (les affiches), taches bleues | orange |
| Coulisses | taches jaunes et ombres | violet |
| Sépia | buvards et gommes | leur donner la mauvaise couleur à boire |
| Puits | sépioles et oursins, inchangés | |

## 5. Une couleur, ça se mérite
La même recette pour chacune : **découvrir le lieu → trois étapes différentes → un gardien → la couleur, dans un grand moment.**

### Le premier acte, refait
1. **Le Jardin, la veille** : on ne change presque rien.
2. **Le bourg tout gris.** Pas de peinture : on se cache, on esquive. La Lanterne est démontée. Il faut **trois choses, dans trois maisons qui existent déjà** : le verre chez Ambre, qui fait des lanternes ;
   l'huile, dans la cave de Mimosa ; la mèche, sur le toit du théâtre. Fouiller, chercher son chemin, grimper.
3. **Le clocher**, et en haut une grosse tache couchée sur la Lanterne. Sans couleur, on ne peut pas l'effacer : on la réveille avec les cloches. **Le jaune revient.**
4. **La première leçon** : les taches descendent sur la place. Plume montre le cercle.
5. **La Galerie, entièrement au crayon.** Chaque couleur trouvée n'y colorie que ses propres choses, et le dernier morceau, c'est toi qui le peins, à la fin de la dernière couleur.
6. **La Vallée** : les trois miroirs deviennent trois petites aventures. Le bois : allumer un chemin de lanternes. Le belvédère : libérer trois taches. L'observatoire : tourner les miroirs pour guider la lumière.
7. **Le gardien du bleu.** La lumière traverse le lac de papier, et on voit une énorme forme dessous. Le combat se passe **sur le lac**, puisqu'on marche dessus tant que le bleu manque. Au troisième cercle, elle rend le
   bleu : **le papier devient de l'eau sous tes pieds, et tu nages pour la première fois.**

### Les autres couleurs
Presque tout existe, c'est surtout l'ordre qui change.

| Couleur | Gardien | Ce qui change |
|---|---|---|
| Vert | le Roi des taches | il existe ; on ajoute les étapes avant |
| Rouge | le duel avec Fusain | il arrive aujourd'hui **après** le rouge : il passe avant |
| Orange | la roue des couleurs | il faut gagner les trois quarts de la roue dans la Fête |
| Violet | la poursuite de Fusain | elle passe avant le violet |

## 6. Un monde ouvert
- **Le bourg devient une île.** Une plage et une mer sans fin à l'ouest, au sud et à l'est, à la place des collines. Au nord, une muraille et la grande porte.
- **Derrière la porte, un long pont de pierre** jusqu'au Grand Pays. On voit l'autre rive au loin, et le bourg derrière soi. Pendant qu'on marche sur le pont, le jeu prépare la suite : pas d'écran, pas d'attente.
- **La mer** : sans le bleu, c'est du papier, on peut marcher dessus jusqu'à ce que tout devienne blanc, et Plume te ramène. Avec le bleu, on nage ; trop loin, les vagues grossissent, Ocre se fatigue et coule. Il se réveille sur la plage.
- À l'horizon, on voit les autres lieux. Et **la Vallée aussi se rejoint à pied**, depuis le Grand Pays. Les tableaux deviennent des raccourcis.

**Mon avis :** mettre le bourg et le Grand Pays dans une seule zone serait trop lourd pour beaucoup d'ordinateurs. Le pont donne la même impression, sans ce risque.

---

## Dans quel ordre
Une version à essayer à la fin de chaque étape, pour que tu corriges avant la suivante.

1. **Les règles** : la vie, les bocaux, ce qu'on perd, les sauts, les bancs.
2. **Le cercle**, au Jardin et au bourg seulement, avec les taches violettes. **C'est l'étape qui décide de tout** : si le geste n'est pas amusant, on le change avant d'aller plus loin.
3. **Le premier acte**, jusqu'au bleu, avec le gardien du lac et la Galerie au crayon.
4. **L'île**, la mer, la muraille, le pont.
5. **Le reste du jeu** : les autres encres, les ennemis à leur place, les autres gardiens, puis tout l'équilibre à refaire.

**Le risque :** les étapes 1 et 2 changent tous les lieux d'un coup. Les anciennes sauvegardes devront sans doute repartir de zéro.

## Ce que j'ai besoin que tu tranches
| | Ma proposition | L'autre choix |
|---|---|---|
| **A. Le cercle** | il se remplit tout seul quand il se ferme | on enferme, puis on peint soi-même l'intérieur (ton idée de départ : plus long, plus dur) |
| **B. La couleur des ennemis** | donner la couleur qui manque | chaque ennemi a peur d'une couleur, à apprendre par cœur |
| **C. Le coup de pinceau** | Fusain l'apprend, après le bleu | jamais |
| **D. La vie** | 3 pastilles, 6 à la fin | encore moins |
| **E. Les bancs** | ils soignent, et on s'y réveille | seulement pour s'asseoir |
| **F. Le gardien du bleu** | la grosse forme sous le lac | pas de gardien, des étapes plus longues |
