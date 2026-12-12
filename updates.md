# Journal des mises à jour

Ce fichier garde la trace de ce qui a été ajouté à l'app. La dernière version est en haut.

## 12 décembre 2026

**Réglé pour l'iPhone Duo**

Sur le Duo ouvert, la barre latérale devient une bande étroite avec des icônes et leur nom, pour laisser la place au contenu. Le Barème profite de l'écran large : le total de points reste à gauche et la table complète s'affiche à droite, toutes les lignes visibles sans faire défiler. Sur iPad et sur iPhone, rien ne change.

**Icône sombre et teintée**

L'icône existe maintenant en trois versions : normale, sombre et teintée. iOS choisit celle qui correspond au réglage de l'écran d'accueil.

**Mise en page selon la taille de l'écran**

La barre latérale apparaît sur un grand écran, les onglets restent sur téléphone. C'est la taille de la fenêtre qui décide, pas le type d'appareil, donc l'app reste lisible sur un écran large et court comme un iPhone en paysage.

**Paysage sur iPhone**

L'app accepte le paysage sur iPhone, en plus du portrait. Utile sur les appareils qui se plient.

**Icône et écran de lancement**

L'icône de l'app est le logo, aux bonnes dimensions et au bon format. L'écran qui s'affiche avant l'app montre maintenant le logo sur le fond de l'app, en clair comme en sombre, au lieu d'un écran blanc. La couleur d'accent de l'app correspond au bleu du logo.

**Barre latérale sur iPad**

Elle a été refaite. Le logo et le mode en cours sont en haut, les écrans sont rangés par groupes (Accueil et Barème, puis Calculer, Classe, Bibliothèque). L'écran ouvert est rempli en bleu. En bas, séparés par un trait, se trouvent "Donner mon avis" et "Réglages". La Bibliothèque affiche le nombre de calculs enregistrés.

**Bouton pour donner son avis**

Il est en bas de la barre latérale et dans les réglages, donc aussi sur iPhone. On écrit son message, on peut laisser son adresse pour avoir une réponse, puis on envoie. Le message part par FormSubmit vers l'adresse du projet, l'adresse elle-même n'apparaît pas dans l'app. Si l'envoi échoue, un message le dit et propose de réessayer.

**Outils de classe plus lisibles**

Chaque groupe tient maintenant sur une ligne, avec son nom, sa moyenne et son nombre d'élèves. Les erreurs sont regroupées en une liste sous le tableau au lieu d'apparaître dans chaque ligne. La moyenne de classe s'affiche en grand, suivie du nombre d'élèves et de groupes.

**Nom en français**

L'outil s'appelle "Outils de classe" au lieu de "Classe".

## 11 décembre 2026

**Écran Barème**

C'est l'écran principal de l'app. On entre le total de points de l'épreuve et la table complète s'affiche : points, note et pourcentage, sur une seule colonne continue. L'option demi-points double les lignes. La note s'écrit comme sur une copie (5½) avec la valeur exacte entre parenthèses. Le seuil de suffisance est calculé à partir de la table. On peut changer d'échelle directement sur l'écran.

**Réinitialiser les réglages**

Le bouton relance toute la configuration, comme au premier lancement. L'écran des réglages recharge les valeurs après une réinitialisation, donc un ancien enregistrement ne peut plus les écraser.

**Transition après la configuration**

L'app se construit vers le bas quand la configuration se termine, avec une ligne bleue qui descend et le contenu qui se pose en place.

**Dépôt GitHub**

Le projet est public, avec un README en français pour les personnes qui veulent ouvrir ou modifier l'app.

## 10 décembre 2026

**Première version**

Création du projet Xcode et des premiers écrans : calcul de la moyenne pondérée, note à obtenir pour atteindre un objectif, import de notes depuis une photo, historique local, outils pour les enseignants, réglages et configuration guidée en quatre étapes.

**Barèmes et langues**

Onze barèmes sont disponibles : fédéral, linéaire ×6, Genève, choix du seuil, intervalles réguliers, selon les fautes, 641, pourcentages, France sur 20, lettres et échelle personnalisée. L'app parle français, allemand, suisse allemand et anglais.

**iPad**

Même contenu que sur iPhone, dans une colonne centrée, avec la barre latérale pour passer d'un écran à l'autre.

## Comment ajouter une entrée

Une nouvelle entrée se place tout en haut, sous le titre, avec la date du jour. Elle décrit ce que la personne qui utilise l'app remarque, pas la façon dont c'est codé. Les trois ou quatre lignes suffisent.
