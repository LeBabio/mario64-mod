# Les couleurs et les combats (en discussion, rien n'est codé)

24 décembre. L'audit (`audit_refonte.md`) est **validé en entier**, avec la première proposition pour les choix A à F, sauf ce qui est corrigé ici. **Attendre l'accord du joueur avant de coder.**

## Ce que le joueur a décidé
- **Le cercle, c'est surtout le jaune** (la lumière). Les autres couleurs ont chacune leur geste. Pour le bleu : on peint la chose elle-même.
- **Violet** : transforme en ombre n'importe quel objet, personnage ou ennemi. Du jaune le ramène. Se faire avoir la première fois est voulu.
- **Un ennemi en ombre fait toujours mal** : c'est un monstre des ombres, qu'on ne peut plus toucher. Du jaune le rend normal, et on peut de nouveau l'attaquer.
- **Un objet en ombre le reste**, même après avoir quitté le jeu, comme la peinture au sol.
- **Les taches déjà vues reviennent** dans les lieux suivants, mêlées aux nouvelles.
- **Rien de coloré au début, sauf Ocre** : ni Plume, ni les tableaux, ni les croquis, ni les menus. Tout se colore au fur et à mesure des couleurs trouvées. « Absolument tout. »
- **Vérifier les ennemis du début** : ne jamais être bloqué par un ennemi qu'on ne peut pas encore battre.
- **Pour la toute fin, pas pressé** : une super peinture qui efface facilement toute la peinture qu'on a mise dans le monde.
- Il veut d'autres idées d'ennemis, avec des façons originales de les battre.

## Ce qui reste coloré aujourd'hui dans le monde gris (vu en images le 24 décembre)
Plume (crête, bec, queue), la toile du Jardin (JAR-S1), les taches (violettes), les gommes (rose et bleu), les éclats, les noms en rouge dans les bulles, les ombres un peu violettes. Avec le jaune seul, le bois est déjà orange.
Ennemis avant le jaune : Jardin JAR-N1 à N6, bourg BOU-N1 à N6, clocher CLO-N1 et **CLO-N2, posée sur la montée** (à déplacer ou à contourner).

## Proposition : peinture fraîche, peinture sèche
Tout ce qu'on peint reste. Mais le **pouvoir** ne dure que tant que la peinture est fraîche (elle brille, une vingtaine de secondes). Sèche, elle n'est plus qu'une couleur ; repasser dessus la réveille. Sinon, après une heure, le bourg
serait couvert de barrières jaunes et plus aucun ennemi ne servirait. Exception : une ombre ne sèche pas.

## Proposition : un geste par couleur
| Couleur | Geste | Sur une chose | Sur un ennemi | Limite |
|---|---|---|---|---|
| Jaune, lumière | **entourer** | s'allume, montre ce qui est caché, ramène une ombre | les violettes ne passent pas le trait ; cercle fermé : guéries | il faut le temps de faire le tour |
| Bleu, eau | **peindre la chose** jusqu'à ce qu'elle soit toute bleue | elle flotte, monte doucement, redescend quand ça sèche ; dessus, c'est un ascenseur ; un coup de pinceau la pousse | il flotte, ventre en l'air : on le pousse où l'on veut | il faut s'approcher ; plus c'est gros, moins ça monte |
| Rouge, chaleur | **courir** : une traînée brûlante derrière soi | une pierre plate chauffe : air chaud, Plume porte Ocre ; le papier brûle | ce qui poursuit marche dedans | brûle aussi Ocre s'il revient sur ses pas |
| Vert, plantes | **rester sur place** : ça pousse tant qu'on tient | soulève ce qui est dessus, Ocre compris | on plante sur son chemin : il s'y prend | on ne bouge pas pendant que ça pousse |
| Orange, étincelle | **lancer**, ou tracer une mèche | allume et fait sauter de loin | le renverse | le bruit attire tous les autres |
| Violet, ombre | **peindre son ombre**, au pied de la chose | elle devient une ombre : on passe au travers, on marche dessus | un monstre des ombres | vide deux bocaux ; c'est pire pour un ennemi |

## Proposition : les taches
Une tache reste **grise** tant qu'on n'a pas la couleur qui la guérit ; ce jour-là, son encre apparaît. Grise : on l'évite. Colorée : on peut. Avant, on les reconnaît à leur façon de bouger.

| Tache | Arrive | Ce qu'elle fait | Comment la battre |
|---|---|---|---|
| Violette | Jardin, bourg | se cache dans l'ombre des maisons, sort quand on passe | cercle jaune ; plusieurs dans un grand cercle |
| Orange | Vallée | crépite, puis éclate en étincelles quand on est tout près | la laisser éclater, reculer, la peindre en bleu pendant qu'elle se remet ; la faire tomber dans le lac |
| Rouge | Collines | charge en laissant un trait brûlant ; vivante, elle brûle un mur de papier | planter du vert sur son chemin |
| Verte | Mine | rebondit ; vivante, on rebondit sur elle | courir en rouge : elle retombe dans la traînée (son ombre montre où) |
| Bleue | Fête | glisse trop vite pour être rattrapée | l'étincelle, ou une mèche |
| Jaune | Coulisses | éblouit, efface l'ombre d'Ocre ; vivante, elle éclaire | passer derrière, peindre son ombre en violet |

**Deux taches de couleurs contraires qui se rentrent dedans se guérissent** : violette et jaune, orange et bleue, rouge et verte. D'où l'intérêt de faire revenir les anciennes.

## Proposition : de nouveaux ennemis
- **Le Faufil** (Coulisses) : une ombre énorme, qu'on ne peut pas toucher. Un cercle jaune ou un projecteur : c'est une minuscule bestiole très timide, qui se sauve.
- **Le Pot de colle** (Fête) : il adore Ocre et se colle à ses jambes ; on court lentement, on ne saute plus. Le frapper colle le pinceau. On l'amène à quelqu'un d'autre : il s'y colle, content.
- **L'Agrafeuse** (Livre animé) : cinq agrafes, puis elle est vide. Celles qui se plantent dans un mur font une échelle.
- **Le Rouleau adhésif** (Sépia) : il file en laissant un ruban collant. On le fait tourner autour d'un poteau jusqu'à ce qu'il soit tout déroulé.
- **Le Caméléon de carton** (Rêve) : il prend la couleur du sol. On peint le sol sous lui, on le voit changer, puis on lui donne la couleur contraire.

## Les autres
Punaise : un coup de pinceau la retourne, ou du vert la soulève ; puis on lui saute dessus. Taille-crayon : l'esquiver, ou du bleu au sol. Gomme : aucune couleur ne l'arrête, elle s'use en mangeant la peinture. Buvard : la mauvaise
couleur à boire.

## Le violet sur n'importe quoi
Faisable : chaque décor est une pièce à part, avec sa collision (44 au Jardin, 65 au bourg, 122 au Grand Pays). Le sol, les falaises et ce qu'on ne peut pas contourner restent. Un habitant en ombre parle toujours. Les sorties et les éclats
ne changent pas. Une goutte jaune repousse près d'une ombre. Une chose haute donne une longue ombre : un pont. État enregistré dans la partie.

## Les grands combats
Clocher : les cloches (sans couleur). Lac de la Vallée : trois cercles jaunes. **Roi des taches** : rouge ; du bleu sur du jaune sous lui, et c'est le premier vert du jeu. Mine : le duel. Fête : la roue. Coulisses : la poursuite. Sépia : le
Grand Buvard, inchangé.
