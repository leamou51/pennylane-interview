# Design

## Context

Dépôt vide (README et configuration OpenSpec seulement). Voir `proposal.md` pour la motivation et le périmètre, et les specs pour les comportements attendus.

Constats sur le jeu de données (`recipes-en.json`, 10 013 recettes) qui orientent la conception :

- Champs : `title`, `prep_time`, `cook_time`, `ingredients` (lignes en texte libre), `ratings`, `category`, `author`, `image`. `cuisine` est toujours vide (ignoré). 303 recettes ont un temps total de 0.
- 96 417 lignes d'ingrédients, 33 230 distinctes. Après un nettoyage heuristique (quantités, unités, parenthèses, descripteurs), il reste ~6 330 noms distincts ; les 500 plus fréquents couvrent ~85 % des lignes, les 1 000 plus fréquents ~91 %.
- Les images sont des URL externes (meredithcorp) dont la disponibilité n'est pas garantie.

Contraintes de l'exercice : Rails + PostgreSQL obligatoires, UX soignée, pas d'effort excessif de style, pas de sur-ingénierie, pas de fonctionnalité hors sujet.

## Goals / Non-Goals

**Goals:**
- Rendre comparables les ingrédients de l'utilisateur et ceux des recettes, grâce à un vocabulaire canonique.
- Calculer les suggestions en une seule requête SQL, sans cache ni moteur de recherche externe.
- Une API sans état : le front envoie à chaque appel la liste d'ingrédients et l'état de l'interrupteur des basiques.
- Des choix simples à expliquer en debrief.

**Non-Goals:**
- Comptes utilisateurs et persistance côté serveur.
- Hiérarchie d'ingrédients (« cheese » générique satisfait par « parmesan »).
- Prise en compte des quantités.
- Rattachement d'une ligne à plusieurs ingrédients.
- Optimisation de performance au-delà de l'indexation de base (10 000 recettes).

## Decisions

### D1. Architecture : monorepo, API Rails + SPA React

```
pennylane-interview/
  backend/    Rails 8 --api, PostgreSQL
  frontend/   Vite + React + TypeScript + Mantine
```

Le front appelle l'API en chemins relatifs (`/api/...`). En développement, Vite redirige `/api` vers Rails. En production, Rails sert aussi le build du front (`public/`) avec une route de repli vers `index.html` : une seule URL, pas de CORS. La configuration passe par des variables d'environnement (`DATABASE_URL`).

*Alternatives :* vues Rails rendues côté serveur (plus simple, mais choix d'une SPA React + Mantine pour l'UX de l'autocomplete et des listes) ; front et API déployés séparément (CORS et deux déploiements à gérer, sans bénéfice ici). Les appels relatifs gardent les deux options ouvertes jusqu'au déploiement.

### D2. Modèle de données

```
recipes                    recipe_ingredients                ingredients
-------                    ------------------                -----------
id                         id                                id
title                      recipe_id      FK, index          name    UNIQUE (btree)
prep_time    int (min)     position       int                        GIN (name gin_trgm_ops)
cook_time    int (min)     raw_text       text               pantry  bool
total_time   int (min)     ingredient_id  FK NULL, index
rating       decimal
category
author
image_url
```

- `recipe_ingredients` contient une ligne par ligne brute : elle sert à l'affichage du détail (`raw_text` ordonné par `position`) et au calcul (`ingredient_id`).
- `total_time` est stocké (somme à l'import) pour simplifier un futur filtre ou tri par temps ; 0 signifie inconnu.
- Pas de colonne de popularité sur `ingredients` (de type `recipes_count`) : elle dénormaliserait une donnée qu'il faudrait maintenir à chaque ajout ou suppression de recette et ferait dépendre les ingrédients des recettes. Le classement de l'autocomplete repose sur la pertinence textuelle (D6) et l'ajout rapide sur une liste fixe côté front.
- Les aliases ne sont pas stockés en base : ils ne servent qu'à l'import.

*Alternatives :* lignes brutes en `text[]` sur `recipes` + table de liaison distincte (deux sources pour la même information) ; table de liaison ligne ↔ ingrédients plusieurs-à-plusieurs (gère « salt and pepper », mais le cas est presque toujours fait de basiques ou d'alternatives « A or B » ; complexité non justifiée).

### D3. Vocabulaire canonique : fichier YAML versionné

`backend/db/data/ingredients.yml` :

```yaml
- name: yeast
  aliases: [active dry yeast, instant yeast]
- name: flour
  pantry: true
  aliases: [all purpose flour, unbleached all purpose flour]
- name: dried basil
  pantry: true
- name: basil
```

Il est amorcé une seule fois par une tâche `ingredients:candidates` qui nettoie chaque ligne brute (minuscules ; retrait de ®/™, des parenthèses, de ce qui suit la première virgule après retrait des descripteurs, de ce qui suit « or » / « for », des quantités, des unités et descripteurs d'une liste fermée, des mots vides ; mise au singulier) puis produit un CSV des noms triés par fréquence avec des exemples. Le haut de la liste (~500 entrées) est relu à la main, avec l'aide d'un outil d'IA, puis versionné. Le fichier fait ensuite foi.

Règles de curation (modèle « plat fusionné ») :
- Variantes d'écriture et ingrédients qu'un cuisinier amateur substitue sans réfléchir : fusionnés par alias (oignon blanc/jaune/doux → « onion » ; broth/stock ; tomato/roma tomato).
- Ingrédients différents qui partagent un mot : entrées distinctes (« cream cheese » ≠ « cheese », « onion powder » ≠ « onion », « rice vinegar » ≠ « rice »).
- « dried X » distinct de « X » : « dried » et « fresh » ne sont pas retirés par le nettoyage, car ils séparent épice séchée (basique) et herbe fraîche.
- Basiques : voir la spec `ingredient-catalog`.

*Alternatives :* `ILIKE` sur le texte brut au moment de la requête (« egg » trouve « eggplant », pas de calcul de manquants ni d'autocomplete propre) ; vocabulaire recalculé à chaque import (instable, non relisible) ; extraction par LLM (opaque, ne dispense pas de la relecture) ; hiérarchie avec `parent_id` (règle asymétrique et SQL plus complexe pour un gain faible).

### D4. Rattachement des lignes : plus long terme sur la ligne brute

À l'import, chaque ligne brute est normalisée (minuscules, ponctuation retirée, mots au singulier) puis comparée à l'ensemble des noms et aliases normalisés du vocabulaire ; on retient le plus long terme présent comme suite de mots entiers. On travaille sur la ligne brute, pas sur la version nettoyée de D3 : le vocabulaire sert de filtre, ce qui est plus robuste que d'accumuler des expressions régulières.

L'import est une tâche explicite (`recipes:import`), idempotente : vocabulaire chargé par upsert sur `name`, puis recettes et lignes recréées dans une transaction. Elle affiche le rapport de couverture (spec `recipe-catalog`).

*Alternatives :* correspondance par sous-chaîne simple (« egg » trouverait « eggplant ») ; import dans `db:seed` (mélange données de démo et import ; tâche dédiée plus explicite).

### D5. Calcul des suggestions en une requête

```sql
WITH scored AS (
  SELECT r.id,
         COUNT(DISTINCT ri.ingredient_id) FILTER (
           WHERE ri.ingredient_id <> ALL(:have)
             AND NOT (i.pantry AND :pantry_on)
         ) AS missing_count,
         COUNT(*) FILTER (
           WHERE ri.ingredient_id = ANY(:have) AND NOT i.pantry
         ) AS shared_count
  FROM recipes r
  JOIN recipe_ingredients ri ON ri.recipe_id = r.id
  JOIN ingredients i         ON i.id = ri.ingredient_id   -- lignes non rattachées exclues
  GROUP BY r.id
)
SELECT ... FROM scored JOIN recipes r USING (id)
WHERE missing_count <= 2 AND shared_count > 0
ORDER BY missing_count, r.rating DESC, r.id
LIMIT 20 OFFSET :offset;
```

Les compteurs par nombre de manquants proviennent du même CTE (`GROUP BY missing_count`). Les noms des ingrédients manquants des recettes de la page sont récupérés par une seconde requête sur les seuls identifiants de la page. `r.id` en dernier critère rend la pagination déterministe.

*Alternatives :* réponse groupée par nombre de manquants avec pagination par groupe (plusieurs requêtes ou fonctions de fenêtrage pour un rendu identique) ; colonne `missing_count` précalculée (impossible, elle dépend de l'utilisateur).

### D6. Recherche d'ingrédients : `ILIKE` + `word_similarity`

```sql
SELECT id, name FROM ingredients
WHERE name ILIKE '%' || :q || '%'
   OR (length(:q) >= 4 AND :q <% name)
ORDER BY (name ILIKE :q || '%') DESC, :q <<-> name, length(name)
LIMIT 10;
```

`word_similarity` compare la saisie à la portion la plus proche du nom (adapté à une saisie courte face à des noms de plusieurs mots), contrairement à `similarity` qui pénalise les noms longs. Seuil `pg_trgm.word_similarity_threshold = 0.5` (fixé au niveau de la base ou par `SET LOCAL`). L'index GIN trigram sert `ILIKE '%…%'` et `<%`. Un essai sur un échantillon donne : « tomatoe » → tomato (0.75), « chedar » → cheddar cheese (0.71, autres fromages à 0.43), « mozarela » → mozzarella cheese (0.55) ; « to » remonterait « potato » (0.33), d'où le seuil de 4 caractères.

*Alternatives :* `ILIKE` seul (une faute de frappe donne une liste vide) ; `similarity` / `%` (pénalise les noms de plusieurs mots) ; distance de Levenshtein (`fuzzystrmatch`, non indexable).

### D7. API

| Endpoint | Paramètres | Réponse |
|---|---|---|
| `GET /api/ingredients` | `q` | `[{id, name}]` (10 max) |
| `GET /api/recipes` | `ingredient_ids[]`, `pantry` (défaut `true`), `page` | `{recipes: [{id, title, image_url, rating, total_time, category, missing_count, missing: [names]}], counts: {"0": n, "1": n, "2": n}, total, page}` |
| `GET /api/recipes/:id` | `ingredient_ids[]`, `pantry` | recette + `ingredients: [{text, status: have|missing|pantry|other}]` + `have_count`, `known_count` ; 404 si introuvable |

Sérialisation JSON simple dans les contrôleurs (ou objets dédiés), sans bibliothèque supplémentaire.

### D8. Front-end

Une seule page : colonne « Mes ingrédients » (autocomplete Mantine, pastilles retirables, ajout rapide, interrupteur des basiques) et liste de résultats en sections titrées par nombre de manquants, avec « Voir plus ». Le détail s'ouvre en modale (plein écran sur mobile) pour conserver l'état des résultats. État dans des hooks React ; recherche d'ingrédients avec un délai de frappe (debounce) ; recalcul des suggestions à chaque modification de la liste ou de l'interrupteur. Image de remplacement si le chargement échoue. Mise en page responsive via les composants Mantine, sans thème personnalisé au-delà de la couleur principale.

*Alternatives :* routeur avec page de détail dédiée (utile pour partager un lien, non demandé) ; bibliothèque de gestion d'état ou de cache de requêtes (inutile à cette échelle).

### D9. Déploiement en dernière étape

Le déploiement est réalisé en fin de projet. Les choix D1 (appels relatifs, configuration par variables d'environnement) et D4 (import explicite et idempotent) le gardent possible sur n'importe quel hébergeur : image Docker multi-étapes (build du front copié dans `backend/public`), migrations au démarrage de la release, import lancé une fois à la main.

## Risks / Trade-offs

- [Lignes non rattachées ignorées : une recette peut être « prête » alors qu'elle demande un produit absent du vocabulaire] → ces lignes sont affichées « autre » dans le détail ; le rapport de couverture guide l'enrichissement du vocabulaire.
- [Une ligne « A and B » n'est rattachée qu'à un seul ingrédient] → cas surtout composé de basiques (« salt and pepper ») ou d'alternatives (« butter or margarine »), sans effet sur les manquants ; limite documentée.
- [Fusion d'ingrédients substituables : moins de précision] → choix assumé en faveur du « que puis-je cuisiner ce soir » ; règle de curation explicite et documentée.
- [Recherche approchée : les inversions de lettres (« onoin ») sont mal tolérées, les aliases ne sont pas recherchés] → limites documentées dans le README.
- [Seuil de similarité réglé sur un échantillon] → à valider sur le vocabulaire réel avec une série de fautes de frappe courantes avant de le figer.
- [Index trigram probablement non utilisé par le planificateur sur ~500 lignes] → assumé : il reflète l'intention et tient si le vocabulaire grossit.
- [Images externes indisponibles] → visuel de remplacement ; vérifier tôt un échantillon d'URL.
- [Déploiement en fin de projet : risque de découvrir tard des problèmes de build ou d'import distant] → garder une marge de temps ; une vidéo de démo est acceptée en dernier recours.

## Migration Plan

Pas de migration de données existantes. Mise en place : migrations Rails, puis `rails recipes:import` (charge le vocabulaire et les recettes). Retour arrière : réimport complet, l'import étant idempotent.

## Open Questions

- Hébergeur et fournisseur PostgreSQL (configuration seulement, choisis au moment du déploiement).
- Valeur finale du seuil de similarité (0.5 par défaut, à confirmer sur le vocabulaire réel).
