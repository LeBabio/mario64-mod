# Idées du joueur, 25 décembre (à valider avant de coder)

Écrites d'après la version d'avant la fin du lot 4. **Rien n'est codé, rien n'est encore validé.**

1. **Le début** (il le dit pas prioritaire) : le jeu est austère au départ, des gens peuvent partir. Pendant le tutoriel (les trois pots, la veille), on aurait **toutes les couleurs, sans leurs pouvoirs**,
   et un petit jeu de peinture, par exemple un concours avec Garance, qui laisse deviner la suite. Refaire un petit audit du début.
   *Aujourd'hui* : la veille, on ne peut pas peindre du tout (`Jeu.a_couleur` demande `nuit`).
2. **Le pinceau de Fusain** : sa dernière récompense. Il ne peint qu'en **noir**, et change toutes les couleurs en noir. Lui trouver une utilité, un peu secrète.
   *Aujourd'hui* : son bâton arrive au duel de la Mine et peint dans la couleur choisie ; son dernier cadeau est le flacon, après Sépia.
   *Proposé* : la carte à gratter (peindre en noir, gratter au couteau, un dessin caché apparaît) ; le noir éteint le pouvoir des couleurs ; le duel donne la grosse craie à la place.
3. **L'épaisseur** : fixe pour chaque pinceau, différente d'un pinceau à l'autre. Des épreuves demandent un trait large ou un trait fin.
   *Remplace* la règle du 24 décembre (le trait qui s'élargit avec les couleurs, les croquis et les poils plus longs de Mimosa) : ces deux récompenses sont à remplacer. Prévoir de changer de pinceau sans ouvrir le carnet.
4. **Audit des épreuves** : lieu par lieu, laquelle demande une couleur ou un pinceau précis (vert pour monter à un éclat, bleu pour envoyer un objet, orange pour une cible à viser, noir, large, fin).
   *Déjà vu* : le bleu n'envoie un objet qu'aux palets de la Fête ; aucune épreuve ne demande une largeur.
5. **Le violet** : Maj couche Ocre dans son ombre **tout de suite** ; on saute depuis l'ombre ; Maj gardé, on y retombe directement ; du violet derrière soi ; **sans peinture, plus d'ombre**.
   *Aujourd'hui* : 0,2 s accroupi et il faut avoir ralenti (`heros.gd`, `_bas`) ; l'ombre ne s'arrête jamais faute de peinture (`_ombre`).
   *À prévoir* : ne jamais rester coincé sous un rideau ou dans une grille ; garder le saut en longueur (Maj + saut en courant) depuis l'ombre.
6. **L'atelier du développeur** : la récompense des 100 %. Avant, seulement par un code secret, comme dans les vieux jeux. Aujourd'hui il est dans le menu titre, la pause et F2.
