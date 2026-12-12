# iBaremes

If you want to edit this project with AI, follow the instructions in [AI_README.md](AI_README.md).

Calcul de moyenne, objectif de note et barèmes suisses, pour iPhone et iPad.

Tout se passe sur l'appareil : pas de compte, pas de serveur, pas de publicité.

![Aperçu](docs/apercu.png)

Ce qui a changé au fil des versions : [updates.md](updates.md).

## Ce que fait l'app

- **Moyenne pondérée** : on entre les notes et les coefficients, la moyenne se refait à chaque frappe.
- **Objectif** : on dit la moyenne visée, l'app calcule la note qu'il faut sur les évaluations qui arrivent, et la meilleure moyenne possible.
- **Barème** : on entre le total de points d'une épreuve, la table complète s'affiche (points, note, pourcentage), en points entiers ou en demi-points.
- **Barèmes suisses** : fédéral (×5 + 1), Genève (×4,5 + 1,5), seuil de réussite, intervalles réguliers, trois repères 6-4-1, selon les fautes. Plus la France sur 20, les lettres A-F et une échelle libre.
- **Import par photo** : les notes sont lues sur l'appareil, affichées pour vérification, puis ajoutées au calcul.
- **Historique local** : on garde une moyenne ou un plan d'objectif, on le renomme, on le rouvre.
- **Outils classe** : moyenne de classe par groupes, comparaison de deux notes, moyenne annuelle.
- **Trois langues** : français, allemand, suisse allemand.

## Ouvrir le projet

Il faut un Mac avec Xcode installé. Le projet a été créé avec Xcode 27, donc prends une version récente.

1. Cloner le dépôt :

   ```
   git clone https://github.com/github-VS-user/iBaremes.git
   ```

2. Ouvrir le dossier, puis double-cliquer sur `iBaremes.xcodeproj`. Ça ouvre Xcode.
3. En haut de la fenêtre, choisir un simulateur à côté du bouton Play (par exemple iPhone 17).
4. Appuyer sur Play. L'app se lance dans le simulateur.

Un compte développeur Apple n'est pas nécessaire pour travailler dans le simulateur.

## Où se trouve quoi

```
iBaremes/
  Calculator/   le calcul de moyenne et l'écran de saisie
  Features/     accueil, objectif, scan, historique, outils classe
  Settings/     réglages, onboarding, préférences
  Design/       couleurs, composants, traductions, méthodes de barème
iBaremesTests/  les tests du moteur de calcul
```

Les trois fichiers à connaître :

- `Calculator/GradeCalculator.swift` : le calcul de moyenne et l'objectif. C'est du calcul pur, sans interface.
- `Design/GradingMethod.swift` : les barèmes, avec la conversion points vers note.
- `Design/Localization.swift` : tous les textes, en anglais comme clé, avec les trois traductions.

## Modifier quelque chose

Le plus simple est de travailler sur une branche, puis de proposer le changement.

### Méthode 1 : Directement dans Xcode (avec la souris)

1. **Récupérer les dernières nouveautés :** Dans la barre de menu tout en haut de l'écran, cliquer sur **Integrate > Pull...** puis valider.
2. **Créer sa branche :**
   - Ouvrir le panneau de gauche en cliquant sur l'icône **Source Control** (le petit arbre avec des branches, ou raccourci `Cmd + 2`).
   - Cliquer sur l'onglet **Repositories** en haut de ce panneau.
   - Dérouler `iBaremes` > **Branches**, faire un clic droit sur `main` et choisir **New Branch from "main"...**.
   - Donner un nom court (ex: `ajout-bareme`) et cliquer sur **Create**.
3. **Faire ses modifications** dans le code et tester que l'app tourne bien.
4. **Sauvegarder (Commit) :**
   - Cliquer en haut sur **Integrate > Commit...**.
   - Cocher les fichiers modifiés à gauche, écrire un court message en bas décrivant le changement (ex: *"Correction calcul objectif"*), puis cliquer sur **Commit**.
5. **Envoyer sur GitHub (Push) :**
   - Cliquer en haut sur **Integrate > Push...** et valider.
6. **Proposer la fusion :** Aller sur la page GitHub du projet dans ton navigateur, cliquer sur le bouton vert **Compare & pull request**, puis **Create pull request**. On la relit ensemble et on la fusionne.

### Méthode 2 : Directement dans Terminal (ou via une IA):

```
git checkout -b ma-modification
# on modifie les fichiers
git add -A
git commit -m "ce que j'ai changé"
git push origin ma-modification
```

Ensuite, sur GitHub, une Pull Request apparaît. On la relit ensemble et on la fusionne.

## Quelques règles

- Ne pas modifier `iBaremes.xcodeproj/project.pbxproj` à la main. Les fichiers Swift sont ajoutés automatiquement au projet.
- Ne pas committer `DerivedData` ni les dossiers `xcuserdata`. Ils sont déjà ignorés par `.gitignore`.
- Lancer les tests avant de proposer un changement : menu **Product > Test**, ou Cmd+U.
- Un changement de texte se fait dans `Localization.swift`, jamais directement dans les écrans.

## Limites connues

- Le scan par photo demande un vrai appareil photo. Dans le simulateur, on passe par « Choisir une image ».
- Les tests se lancent depuis Xcode. La version du simulateur installée ici ne les exécute pas correctement.
- L'app n'est pas encore publiée sur l'App Store.
