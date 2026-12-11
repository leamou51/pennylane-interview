# Spec Delta

## Purpose

Fournit le vocabulaire d'ingrédients canoniques auquel sont rattachées les recettes et parmi lequel l'utilisateur choisit ses ingrédients, ainsi que la recherche par nom dans ce vocabulaire.

## ADDED Requirements

### Requirement: Vocabulaire d'ingrédients canoniques
Le système SHALL disposer d'un vocabulaire d'ingrédients canoniques, défini dans un fichier versionné. Chaque ingrédient a un nom unique en minuscules, une liste d'aliases (variantes d'écriture ou ingrédients substituables fusionnés) et un indicateur « basique du placard ».

#### Scenario: Chargement du vocabulaire
- **WHEN** le vocabulaire versionné est chargé en base
- **THEN** chaque entrée du fichier existe une seule fois en base, avec son nom et son indicateur « basique du placard »

#### Scenario: Rechargement idempotent
- **WHEN** le vocabulaire est chargé une seconde fois sans modification du fichier
- **THEN** aucun ingrédient n'est dupliqué et les identifiants existants sont conservés

### Requirement: Basiques du placard
Le vocabulaire SHALL marquer comme « basiques du placard » le sel, le poivre, les épices et herbes séchées, l'huile d'olive, l'huile végétale et l'huile de colza, le beurre, la farine tout usage, le sucre blanc, le sucre roux et l'eau.

#### Scenario: Épice séchée
- **WHEN** on consulte l'ingrédient « dried basil »
- **THEN** il est marqué comme basique du placard

#### Scenario: Herbe fraîche
- **WHEN** on consulte l'ingrédient « basil » (frais)
- **THEN** il n'est pas marqué comme basique du placard

#### Scenario: Variante non basique
- **WHEN** on consulte les ingrédients « sesame oil », « bread flour » ou « confectioners sugar »
- **THEN** aucun d'eux n'est marqué comme basique du placard

### Requirement: Recherche d'ingrédients par nom
Le système SHALL exposer une recherche d'ingrédients par nom qui renvoie au plus 10 ingrédients (identifiant et nom) dont le nom contient le texte saisi, sans tenir compte de la casse.

#### Scenario: Correspondance partielle
- **WHEN** l'utilisateur recherche « chee »
- **THEN** les résultats contiennent « cheddar cheese » et « cream cheese »

#### Scenario: Aucune correspondance
- **WHEN** l'utilisateur recherche « durian »
- **THEN** la recherche renvoie une liste vide, sans erreur

#### Scenario: Saisie vide
- **WHEN** la recherche est appelée avec un texte vide ou composé d'espaces
- **THEN** elle renvoie une liste vide

### Requirement: Recherche tolérante aux fautes de frappe
À partir de 4 caractères saisis, la recherche SHALL aussi renvoyer les ingrédients dont une partie du nom est suffisamment proche du texte saisi (similarité par trigrammes), afin de tolérer une faute de frappe.

#### Scenario: Lettre en trop
- **WHEN** l'utilisateur recherche « tomatoe »
- **THEN** les résultats contiennent « tomato »

#### Scenario: Lettre manquante
- **WHEN** l'utilisateur recherche « chedar »
- **THEN** les résultats contiennent « cheddar cheese »

#### Scenario: Saisie courte
- **WHEN** l'utilisateur recherche « to »
- **THEN** seuls les ingrédients dont le nom contient « to » sont renvoyés

### Requirement: Classement des résultats de recherche
Les résultats de recherche SHALL être classés d'abord par les noms qui commencent par le texte saisi, puis par proximité décroissante avec le texte saisi, puis par longueur de nom croissante.

#### Scenario: Préfixe en premier
- **WHEN** l'utilisateur recherche « onion »
- **THEN** « onion » apparaît avant « green onion » et « red onion »

#### Scenario: Correspondance exacte avant approchée
- **WHEN** l'utilisateur recherche « tomato »
- **THEN** les ingrédients dont le nom contient « tomato » apparaissent avant tout résultat obtenu seulement par similarité
