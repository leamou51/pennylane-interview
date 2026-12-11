# Tasks

## 1. Mise en place du monorepo

- [ ] 1.1 Créer `backend/` en Rails 8 mode API avec PostgreSQL, RSpec (ou Minitest) et la configuration par `DATABASE_URL` ; vérifier que `bin/rails db:create` et la suite de tests vide passent
- [ ] 1.2 Créer `frontend/` avec Vite, React, TypeScript et Mantine, et le proxy `/api` vers Rails ; vérifier que `npm run dev` affiche une page Mantine et qu'un appel `/api/health` du front atteint Rails
- [ ] 1.3 Versionner le jeu de données `backend/db/data/recipes-en.json.gz` et documenter dans le README l'installation locale (prérequis, commandes de démarrage) ; vérifier que les commandes documentées fonctionnent sur un clone propre

## 2. Modèle de données

- [ ] 2.1 Écrire les migrations `ingredients` (nom unique, `pantry`, extension `pg_trgm`, index GIN trigram), `recipes` et `recipe_ingredients` (index sur `recipe_id` et `ingredient_id`) selon design D2 ; vérifier `bin/rails db:migrate` et le schéma généré
- [ ] 2.2 Créer les modèles `Ingredient`, `Recipe`, `RecipeIngredient` avec associations et validations ; vérifier par des tests de modèle (unicité du nom, ordre des lignes par `position`)

## 3. Vocabulaire d'ingrédients

- [ ] 3.1 Implémenter le nettoyage heuristique des lignes brutes (design D3) ; vérifier par des tests unitaires sur une table d'exemples réels (yeast, cheddar, tomatoes, chicken breast, red pepper flakes, « dried basil » conservé)
- [ ] 3.2 Implémenter la tâche `ingredients:candidates` qui produit un CSV des noms nettoyés triés par fréquence avec exemples ; vérifier que le CSV est généré et que le top 500 couvre environ 85 % des lignes
- [ ] 3.3 Curer `backend/db/data/ingredients.yml` (~500 entrées, aliases, basiques du placard) selon les règles de design D3 et la spec `ingredient-catalog` ; vérifier par un test que les basiques attendus sont marqués et que « basil », « sesame oil », « bread flour » ne le sont pas
- [ ] 3.4 Documenter dans le README la démarche du vocabulaire (nettoyage, curation, règle de fusion, usage de l'IA et validation) ; vérifier que la section décrit les commandes réellement utilisées

## 4. Import des recettes

- [ ] 4.1 Implémenter le rattachement d'une ligne brute au plus long nom ou alias du vocabulaire (design D4) ; vérifier par des tests unitaires les scénarios de la spec `recipe-catalog` (garlic, cream cheese vs cheese, alias yeast, pluriel tomatoes, ligne non reconnue, « eggplant » non rattaché à « egg »)
- [ ] 4.2 Implémenter la tâche idempotente `recipes:import` (chargement du vocabulaire par upsert, import des recettes et lignes, temps total) ; vérifier par un test qu'un double import ne crée pas de doublon et que « Golden Sweet Cornbread » a un temps total de 35 et 8 lignes ordonnées
- [ ] 4.3 Ajouter le rapport de couverture en fin d'import ; lancer l'import complet, vérifier que le taux de rattachement est affiché et, s'il est trop bas, enrichir le vocabulaire (retour à 3.3)

## 5. Recherche d'ingrédients

- [ ] 5.1 Implémenter `GET /api/ingredients?q=` avec `ILIKE`, `word_similarity` (seuil 0.5, à partir de 4 caractères) et le classement de design D6 ; vérifier par des tests de requête les scénarios de la spec `ingredient-catalog` (chee, durian, saisie vide, tomatoe, chedar, to, onion en premier)
- [ ] 5.2 Valider le seuil sur le vocabulaire réel avec une vingtaine de fautes de frappe courantes et ajuster si besoin ; vérifier que les tests de 5.1 passent toujours et consigner le seuil retenu dans design.md

## 6. Suggestions de recettes

- [ ] 6.1 Implémenter la requête de suggestions (design D5) : manquants, basiques du placard, lignes non rattachées ignorées, au moins un ingrédient partagé, au plus 2 manquants, classement, pagination par 20, compteurs ; vérifier par des tests sur un jeu de données réduit chaque scénario de la spec `recipe-suggestions`
- [ ] 6.2 Exposer `GET /api/recipes` avec les noms des ingrédients manquants par recette ; vérifier par un test de requête la forme de la réponse (recipes, counts, total, page) et le cas sans ingrédient

## 7. Détail d'une recette

- [ ] 7.1 Implémenter `GET /api/recipes/:id` avec le statut de chaque ligne (have, missing, pantry, other) et le résumé de disponibilité ; vérifier par des tests de requête les scénarios de la spec `recipe-details`, dont le 404

## 8. Interface : sélection des ingrédients

- [ ] 8.1 Construire le panneau « Mes ingrédients » : autocomplete branché sur l'API avec délai de frappe, pastilles retirables, « tout effacer », message « aucun ingrédient ne correspond » ; vérifier par des tests de composant (ou manuellement) les scénarios de la spec `ingredient-selection`
- [ ] 8.2 Ajouter l'ajout rapide (liste fixe) et l'interrupteur des basiques du placard, activé par défaut et non mémorisé ; vérifier qu'un ingrédient ajouté disparaît de l'ajout rapide et qu'un rechargement réactive l'interrupteur
- [ ] 8.3 Afficher l'état de première visite (aucun ingrédient) ; vérifier qu'aucune recette n'est demandée tant que la liste est vide

## 9. Interface : suggestions et détail

- [ ] 9.1 Afficher les suggestions en sections titrées par nombre de manquants avec compteurs, cartes (image avec visuel de remplacement, titre, note, temps, catégorie, « Missing: … » ou « prête à cuisiner ») et « Voir plus » ; vérifier manuellement avec « egg, milk, cheddar cheese, bacon, onion » que l'ordre et les compteurs correspondent à l'API
- [ ] 9.2 Afficher l'état « aucune recette » ; vérifier avec une liste d'ingrédients improbable
- [ ] 9.3 Afficher le détail en modale (plein écran sur mobile) avec les statuts de lignes et le résumé ; vérifier que la fermeture conserve la liste et la position des résultats
- [ ] 9.4 Vérifier l'affichage à largeur mobile (390 px) et bureau sur les trois écrans

## 10. README et livrables

- [ ] 10.1 Rédiger dans le README les 3 user stories, les choix techniques et leurs alternatives (renvoi à design.md), les limites assumées (lignes non reconnues, une ligne = un ingrédient, inversions de lettres, aliases non recherchés) et l'usage des outils d'IA ; vérifier que chaque décision de design.md y est résumée

## 11. Déploiement

- [ ] 11.1 Choisir l'hébergeur et le fournisseur PostgreSQL ; écrire le Dockerfile multi-étapes (build du front copié dans `backend/public`, route de repli vers `index.html`) ; vérifier que l'image se construit et sert le front et l'API en local
- [ ] 11.2 Déployer, exécuter les migrations puis `recipes:import` sur la base distante ; vérifier le parcours complet sur l'URL publique (ajout d'ingrédients, suggestions, détail) et ajouter l'URL au README

## Workflow follow-up

- Archiver le change une fois l'application livrée et relue.
