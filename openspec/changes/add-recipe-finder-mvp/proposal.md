# Proposal

## Why

« It's dinner time! » : un utilisateur veut savoir quelles recettes il peut cuisiner ce soir avec ce qu'il a chez lui, sans faire de courses ou en en faisant le moins possible. Le jeu de données fourni (10 013 recettes allrecipes) décrit les ingrédients en texte libre (`"1 (.25 ounce) package active dry yeast"`), ce qui rend impossible toute comparaison fiable avec les ingrédients saisis par l'utilisateur sans les normaliser au préalable.

## What Changes

- Création d'une application web : back-end API Ruby on Rails + PostgreSQL, front-end React + Mantine, dans un monorepo (`backend/`, `frontend/`).
- Constitution d'un **vocabulaire d'ingrédients canoniques** versionné (~500 entrées, avec aliases et indicateur « pantry »), amorcé par un script d'extraction de candidats puis relu à la main.
- **Import** du jeu de données : chaque ligne d'ingrédient brute est rattachée (au plus) à un ingrédient canonique ; un rapport de couverture est produit.
- **Recherche d'ingrédients** pour l'autocomplete, tolérante aux fautes de frappe (trigrammes PostgreSQL).
- **Suggestions de recettes** classées par nombre d'ingrédients manquants (0, 1, 2) puis par note, en considérant les basiques du placard comme disponibles (désactivable).
- **Détail d'une recette** indiquant pour chaque ingrédient s'il est disponible, manquant, basique du placard ou non reconnu.
- README : 2 à 3 user stories, choix techniques, limites assumées, usage des outils d'IA.
- Déploiement en ligne, réalisé en dernière étape.

Hors périmètre du MVP (bonus si le temps le permet) : filtre par temps total, choix du tri, suggestion « Got yeast? +N recettes », suggestions d'assouplissement des filtres, mémorisation locale des ingrédients. Exclu : comptes utilisateurs, hiérarchie d'ingrédients, quantités, recherche par aliases dans l'autocomplete.

## Capabilities

### New Capabilities
- `ingredient-catalog`: vocabulaire d'ingrédients canoniques (nom, aliases, basique du placard) et recherche d'ingrédients par nom, exacte et approchée.
- `recipe-catalog`: import idempotent des recettes du jeu de données et rattachement de chaque ligne d'ingrédient brute à un ingrédient canonique, avec rapport de couverture.
- `ingredient-selection`: constitution par l'utilisateur de sa liste d'ingrédients (autocomplete, ajout rapide, retrait, basiques du placard).
- `recipe-suggestions`: calcul des recettes réalisables à partir des ingrédients de l'utilisateur, classement par ingrédients manquants puis par note, pagination et compteurs par nombre de manquants.
- `recipe-details`: consultation d'une recette avec le statut de chacun de ses ingrédients au regard des ingrédients de l'utilisateur.

### Modified Capabilities
<!-- Aucune : le projet ne contient encore aucune spec. -->

## Impact

- Nouveau code : `backend/` (Rails 8 en mode API), `frontend/` (Vite, React, TypeScript, Mantine).
- Base de données : PostgreSQL avec l'extension `pg_trgm`.
- Données : `recipes-en.json.gz` (~1 Mo) et `ingredients.yml` versionnés dans le dépôt.
- API publique : `GET /api/ingredients`, `GET /api/recipes`, `GET /api/recipes/:id`.
- Déploiement : un hébergeur et un fournisseur PostgreSQL restent à choisir (configuration par variables d'environnement).
