# Idées du joueur, 25 décembre (à valider avant de coder)

Écrites d'après la version d'avant la fin du lot 4. **Rien n'est codé.** Sa deuxième réponse, le même jour :
- **Le début passe en premier** : « c'est le plus important. Pour donner envie, sans tout dévoiler, mais savoir de quoi le jeu parle. » Le concours : oui.
- **Le noir et le pinceau de Fusain : gardés en mémoire, pour plus tard.** Il dira quand. Ne pas y toucher, ne pas le proposer à nouveau.
- **L'épaisseur** : on garde les améliorations du jeu. Chaque pinceau a sa mesure de base, et le joueur **choisit** son épaisseur ; les améliorations donnent plus de choix.

1. **Le début** (il le dit pas prioritaire) : le jeu est austère au départ, des gens peuvent partir. Pendant le tutoriel (les trois pots, la veille), on aurait **toutes les couleurs, sans leurs pouvoirs**,
   et un petit jeu de peinture, par exemple un concours avec Garance, qui laisse deviner la suite. Refaire un petit audit du début.
   *Aujourd'hui* : la veille, on ne peut pas peindre du tout (`Jeu.a_couleur` demande `nuit`).
2. **Le pinceau de Fusain** (plus tard) : sa dernière récompense. Il ne peint qu'en **noir**, et change toutes les couleurs en noir. Lui trouver une utilité, un peu secrète.
   *Aujourd'hui* : son bâton arrive au duel de la Mine et peint dans la couleur choisie ; son dernier cadeau est le flacon, après Sépia.
   *Proposé* : la carte à gratter (peindre en noir, gratter au couteau, un dessin caché apparaît) ; le noir éteint le pouvoir des couleurs ; le duel donne la grosse craie à la place.
3. **L'épaisseur** (voir plus haut : choisie par le joueur, dans les limites de chaque pinceau) : fixe pour chaque pinceau, différente d'un pinceau à l'autre. Des épreuves demandent un trait large ou un trait fin.
   *Remplace* la règle du 24 décembre (le trait qui s'élargit avec les couleurs, les croquis et les poils plus longs de Mimosa) : ces deux récompenses sont à remplacer. Prévoir de changer de pinceau sans ouvrir le carnet.
4. **Audit des épreuves** : lieu par lieu, laquelle demande une couleur ou un pinceau précis (vert pour monter à un éclat, bleu pour envoyer un objet, orange pour une cible à viser, noir, large, fin).
   *Déjà vu* : le bleu n'envoie un objet qu'aux palets de la Fête ; aucune épreuve ne demande une largeur.
5. **Le violet** : Maj couche Ocre dans son ombre **tout de suite** ; on saute depuis l'ombre ; Maj gardé, on y retombe directement ; du violet derrière soi ; **sans peinture, plus d'ombre**.
   *Aujourd'hui* : 0,2 s accroupi et il faut avoir ralenti (`heros.gd`, `_bas`) ; l'ombre ne s'arrête jamais faute de peinture (`_ombre`).
   *À prévoir* : ne jamais rester coincé sous un rideau ou dans une grille ; garder le saut en longueur (Maj + saut en courant) depuis l'ombre.
6. **L'atelier du développeur** : la récompense des 100 %. Avant, seulement par un code secret, comme dans les vieux jeux. Aujourd'hui il est dans le menu titre, la pause et F2.

## Proposé pour l'épaisseur
Un pinceau va d'un trait fin à un trait large : la plume et le crayon restent fins, la brosse et l'éventail restent larges. Les améliorations (couleurs, croquis, poils de Mimosa) poussent la limite haute.
Pinceau tenu, la molette (ou la croix, haut et bas) règle l'épaisseur : pas de touche nouvelle. Plus large, plus gourmand, comme aujourd'hui.

## Proposé pour le début
*Aujourd'hui* : trois pages de carnet, Garance, les trois pots, la nuit, le bourg, la Lanterne en morceaux ; on ne peint qu'après la Lanterne (`ouverture.gd`, `objets_lanterne.gd`).
1. On joue presque tout de suite, dans un Jardin plein de couleurs et de vie.
2. Chaque pot rapporté donne sa couleur : on peint dès le premier.
3. L'épreuve : **pas de dessin** (le joueur : « c'est difficile de dessiner, le jeu n'est pas fait pour ça »). Voir « L'épreuve du début ».
4. Ce qu'on laisse deviner, sans l'expliquer : les couleurs « de tous les jours » n'ont pas de pouvoir, la vraie peinture de Garance, si ; le bourg et sa Lanterne au loin ; quelqu'un qui regarde.
5. La nuit prend les couleurs une à une, et ce qu'Ocre a réveillé en dernier. Au matin, le pinceau ne peint plus, et la palette montre six places vides.
Ne pas dévoiler : les pouvoirs, les mélanges, qui a effacé. Le petit audit vérifie aussi que le passage gris, de la nuit à la Lanterne, n'est pas trop long.

## L'épreuve du début : idées à trancher
- **Le réveil du Jardin** (mon choix) : Garance a semé des croquis gris (grenouille, papillon, chat, moulin...). On court, on leur passe le pinceau : ils prennent la couleur choisie, s'animent, et la gardent toute la partie.
  La nuit les fige un par un ; chacun se réveille quand sa couleur revient.
- **Les bêtises de Garance** : elle a mis exprès de mauvaises couleurs (tomates bleues, arbre rose) ; on les trouve et on les corrige.
- **Chat-peinture** : des bêtes en papier blanc qui se sauvent ; on les attrape au pinceau. (Proche des moutons du Rêve.)
- La bataille de terrain contre Garance : écartée, c'est déjà le duel de Fusain à la Mine.

## La Lanterne et le petit phare (idée du joueur)
« Si jamais pour activer la tour et le jaune c'est trop long, la quête, tu la reportes ailleurs, par exemple pour allumer un phare, et rajouter un phare. »
*Mesuré sur la carte* : 286 m en ligne droite pour tout le trajet, environ 40 s de course ; mais **sept étapes** avant de peindre : l'ardoise, le verre, l'huile, la mèche, la montée, la cloche, la Lanterne.
*Proposé* : garder au clocher le verre d'Ambre (sur le chemin), la montée, la tache et la cloche ; reporter l'huile et la mèche à un petit phare sur l'île du bourg, après le jaune, facultatif.
Ne pas le confondre avec les trois phares du dernier chapitre (rouge, vert, bleu).

## Troisième réponse du joueur (même jour)
- **L'épreuve : le réveil du Jardin**, avec une ou deux bêtises de Garance pour faire rire. **Choisie.**
- **De quoi se recharger** pendant ce début, pour qui veut juste peindre par terre. Vérifier ce qui est activé et désactivé à ce moment-là.
- **Le jaune : seulement l'ascension du clocher**, sans rien aller chercher (la quête lui a paru longue). **Toute la quête (verre, huile, mèche) part au petit phare**, avec une récompense à trouver.
- **Avant le jaune, tout est guidé** : c'est encore le tutoriel. Un seul ennemi, placé exprès sur le chemin : une tache grise ; on comprend qu'on ne peut que lui sauter dessus. Pas d'autre ennemi, rien d'autre d'accessible.
  « On ne doit pas être perdu dans la ville avec des indications faibles. »

*Aujourd'hui, avant le jaune* : cinq taches au Jardin, quatre dans le bourg (BOU-N3 à N6), une au pied du clocher (CLO-N1) ; douze maisons du bourg ouvertes. Sauter sur une tache l'étourdit 3,5 s.

*Proposé, à valider*
| La veille | |
|---|---|
| Activé | les six couleurs, peindre le sol et les croquis, la grande palette de Garance dans l'herbe (marcher dessus remplit tout), les gouttes ; la nuit ne tombe que quand on dit à Garance qu'on a fini |
| Désactivé | les pouvoirs (lueur, glisse, brûlure, rebond, étincelle, ombre), les mélanges au sol, les ennemis, les éclats, les perles, les coins oubliés |

Du réveil au jaune :
1. Le Jardin : aucun ennemi. Les bêtes figées, puis la toile du bourg.
2. L'arrivée : tout en haut du clocher, un petit point jaune, seule couleur du paysage. Plume vole devant et attend.
3. La première tache, dans un passage étroit : on lui saute sur la tête, on passe. « Si seulement on avait du jaune... »
4. La place : les habitants figés, les portes fermées (la phrase « Pas un bruit » existe déjà pour six maisons).
5. Le clocher : ouvert. La montée, la grosse tache qui étouffe la Lanterne, la cloche, le jaune.
Pas de rue barrée : le joueur ne veut pas se sentir enfermé. Plume rappelle celui qui s'éloigne.

Le petit phare, après le jaune : l'ardoise d'Ambre, le verre et sa tache (cette fois, on a du jaune), l'huile, la mèche. Récompense proposée : un éclat, et un bocal plus grand.

## Quatrième réponse du joueur : validé, au travail
- Quelques maisons ouvertes avant le jaune, « pour les curieux. Mais on n'y incite pas. Et pas toutes. »
- La récompense du phare lui va : un éclat, et un bocal plus grand.
- « Tu peux faire tout ce qu'on a dit, et l'audit », puis reprendre à la toute fin ce qui était resté en plan.
- **Pas de silhouette du bourg au loin depuis l'atelier** : « c'est censé être dans la peinture ». La Lanterne brille donc sur la toile de Garance.
- Le noir et le pinceau de Fusain : plus tard, quand il le dira.
