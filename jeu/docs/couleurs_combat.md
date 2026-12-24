# Les couleurs et les combats (en discussion, rien n'est codé)

24 décembre. L'audit (`audit_refonte.md`) est **validé en entier**, avec la première proposition pour les choix A à F. Avant de coder, le joueur veut fixer ce que fait chaque couleur. Ce document note ma proposition ;
**attendre son accord avant de coder**.

## Ce que le joueur a dit
- **Jaune** : encercler les taches violettes pour les battre, et faire de la lumière.
- **Violet** : transformer en ombre **n'importe quel objet** (pas seulement ceux en pointillés, comme l'audit le proposait), les personnages et les ennemis aussi. Du jaune par-dessus les ramène. Se faire avoir la première fois est voulu.
- **Un ennemi en ombre** : on ne peut plus le toucher ; peut-être une seule sorte peut encore attaquer. Le jaune le remet debout, et on peut l'attaquer de nouveau. Ça peut faire un ennemi à part.
- Chaque couleur : ses activités (déjà là), un style de combat à elle, un pouvoir quand on peint une chose de cette couleur. Plusieurs façons de battre chaque ennemi.

## Chaque couleur
| Couleur | Dans le monde | En combat | Le cercle autour d'une chose |
|---|---|---|---|
| Jaune, la lumière | lanternes, projecteurs ; nouveau : le trait éclaire dans le noir | le piège : les taches violettes ne passent pas le trait | l'allume, montre ce qui est caché, ramène une ombre |
| Bleu, l'eau | nager, courir plus vite | la glissade : un ennemi lancé ne s'arrête plus | une flaque : ça flotte, un feu s'éteint |
| Rouge, la chaleur | papier, braséros, planer | le sol brûlant : un ennemi recule d'un bond | de l'air chaud : les ennemis sautent en l'air, Ocre plane |
| Vert, les plantes | rebondir, grimper | l'attrape : le lierre tient n'importe quel ennemi | une plante soulève la chose : une caisse devient une marche |
| Orange, l'étincelle | allumer de loin | la distance : le trait est une mèche, l'étincelle court au bout | un feu d'artifice : tout est étourdi |
| Violet, l'ombre | se coucher dans son ombre, marcher sur les ombres | la disparition | la chose devient une ombre |

## Une tache par couleur : elle a le pouvoir de son encre
On voit donc ce que fait une couleur avant de l'avoir. Une autre couleur la retient derrière le trait ; seule celle qui lui manque la guérit.

| Où, et quand | Tache | Ce qu'elle fait | Ce qui la guérit | Autres façons |
|---|---|---|---|---|
| Jardin et bourg gris | violette | se cache dans l'ombre des maisons | rien encore | la semer ; lui sauter dessus l'aplatit quelques secondes |
| Bourg, le jaune | violette | | cercle jaune | en attirer plusieurs dans un seul grand cercle |
| Vallée, le bleu | orange | éclate en étincelles quand on est tout près | cercle bleu | la faire glisser dans le lac |
| Collines, le vert | rouge | laisse un trait brûlant | cercle vert | du bleu sur du jaune ; vivante, elle brûle les murs de papier |
| Mine, le rouge | verte | rebondit par-dessus un trait | cercle rouge | la faire retomber sur un braséro ; vivante, on rebondit sur elle |
| Fête, l'orange | bleue | glisse très vite autour d'Ocre | cercle orange, ou une étincelle | la tenir avec du vert |
| Coulisses, le violet | jaune | éblouit, efface l'ombre d'Ocre | cercle violet | vivante, elle éclaire un passage noir |

**Le Faufil** (Coulisses, nouveau) : une ombre qui file au ras du sol, passe les traits et mord sans qu'on puisse la toucher. Du jaune, ou un projecteur, la remet debout ; là, on la bat comme les autres.

Les autres : la punaise (coup de pinceau, cercle vert ou bleu, puis on lui saute dessus), le taille-crayon (l'esquiver, ou une glissade bleue), la gomme (aucune couleur ne l'arrête : la faire manger jusqu'à ce qu'elle soit usée, ou la
battre après son plat), le buvard (lui donner la mauvaise couleur à boire).

## Le violet sur n'importe quoi
- **Faisable** : chaque décor est déjà une pièce à part, avec sa collision (44 au Jardin, 65 au bourg, 122 au Grand Pays). Le sol, les falaises et ce qu'on ne peut pas contourner restent.
- **Le prix fait la règle** : un tour de tonneau fait 7 m de trait, un crayon géant 14 m, une maison environ 30 m, et le violet vide deux bocaux.
- **À quoi ça sert** : passer à travers, trouver ce qui est caché dessous, et surtout **un pont** : l'ombre d'une chose haute est longue, et avec le violet on marche sur les ombres.
- **Un habitant en ombre parle toujours** : aucune quête bloquée.
- **Jamais coincé** : les sorties et les éclats ne changent pas ; une goutte jaune repousse près d'une ombre ; tout revient quand on quitte le lieu (à confirmer).
- Jaune sur violet rend déjà la vraie couleur au sol : c'est la même règle.
- Un ennemi ordinaire en ombre ne fait plus rien et revient au bout d'une dizaine de secondes, sans récompense. Exception : la tache jaune, que le violet guérit.

## Les grands combats
Clocher : les cloches (sans couleur). Lac de la Vallée : trois cercles jaunes. **Roi des taches** : il est rouge ; du bleu sur du jaune sous lui, et c'est le premier vert du jeu (à confirmer : aujourd'hui, on l'apprend au bassin aux deux
sources). Mine : le duel. Fête : la roue. Coulisses : la poursuite. Sépia : le Grand Buvard, inchangé.
