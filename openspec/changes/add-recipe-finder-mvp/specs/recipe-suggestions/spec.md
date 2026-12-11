# Spec Delta

## Purpose

Propose à l'utilisateur les recettes qu'il peut cuisiner avec ses ingrédients, en mettant en avant celles qui ne demandent aucune course, puis celles auxquelles il ne manque qu'un ou deux ingrédients.

## ADDED Requirements

### Requirement: Calcul des ingrédients manquants
Pour une recette donnée, le système SHALL compter comme manquants les ingrédients canoniques distincts de la recette qui ne figurent pas dans la liste de l'utilisateur. Les basiques du placard ne sont pas comptés quand l'utilisateur déclare les avoir. Les lignes non rattachées à un ingrédient canonique ne sont jamais comptées.

#### Scenario: Tous les ingrédients disponibles
- **WHEN** l'utilisateur a « egg », « milk » et « bacon » et qu'une recette demande « egg », « milk », « bacon » et « salt » avec les basiques du placard activés
- **THEN** la recette a 0 ingrédient manquant

#### Scenario: Basiques du placard désactivés
- **WHEN** la même recette est évaluée avec les basiques du placard désactivés
- **THEN** la recette a 1 ingrédient manquant, « salt »

#### Scenario: Ligne non reconnue
- **WHEN** une recette contient une ligne non rattachée à un ingrédient canonique
- **THEN** cette ligne n'augmente pas le nombre d'ingrédients manquants

#### Scenario: Ingrédient présent sur plusieurs lignes
- **WHEN** une recette mentionne « butter » sur deux lignes et que l'utilisateur ne l'a pas, basiques du placard désactivés
- **THEN** « butter » compte pour un seul ingrédient manquant

### Requirement: Recettes proposées
Le système SHALL proposer uniquement les recettes ayant au plus 2 ingrédients manquants et partageant au moins un ingrédient non basique avec la liste de l'utilisateur.

#### Scenario: Trop d'ingrédients manquants
- **WHEN** une recette a 3 ingrédients manquants
- **THEN** elle n'est pas proposée

#### Scenario: Recette composée uniquement de basiques
- **WHEN** une recette ne contient que des basiques du placard et aucun ingrédient de la liste de l'utilisateur
- **THEN** elle n'est pas proposée

### Requirement: Classement des recettes
Les recettes proposées SHALL être classées par nombre d'ingrédients manquants croissant, puis par note décroissante.

#### Scenario: Prête à cuisiner avant manquante
- **WHEN** une recette notée 4.2 a 0 ingrédient manquant et une recette notée 5.0 en a 1
- **THEN** la recette notée 4.2 apparaît en premier

#### Scenario: Égalité de manquants
- **WHEN** deux recettes ont chacune 1 ingrédient manquant, notées 4.5 et 4.8
- **THEN** la recette notée 4.8 apparaît en premier

### Requirement: Pagination et compteurs
Le système SHALL renvoyer les recettes proposées par pages de 20, accompagnées du nombre total de recettes proposées pour chaque nombre d'ingrédients manquants (0, 1 et 2).

#### Scenario: Première page
- **WHEN** 176 recettes sont proposées
- **THEN** la première page contient les 20 premières recettes du classement et les compteurs par nombre de manquants totalisent 176

#### Scenario: Page suivante
- **WHEN** l'utilisateur demande à voir plus de recettes
- **THEN** les 20 recettes suivantes du classement sont ajoutées à la suite, sans doublon

### Requirement: Informations affichées par recette
Pour chaque recette proposée, l'interface SHALL afficher son image, son titre, sa note, son temps total (sauf s'il est inconnu), sa catégorie, et soit l'indication « prête à cuisiner », soit le nom des ingrédients manquants.

#### Scenario: Recette avec un manquant
- **WHEN** une recette proposée a pour seul ingrédient manquant « spaghetti squash »
- **THEN** sa carte affiche « Missing: spaghetti squash »

#### Scenario: Image indisponible
- **WHEN** l'image d'une recette ne peut pas être chargée
- **THEN** un visuel de remplacement est affiché à sa place

### Requirement: Regroupement par nombre de manquants
L'interface SHALL afficher les recettes en sections successives (« prêtes à cuisiner », « 1 ingrédient manquant », « 2 ingrédients manquants »), chacune titrée avec son compteur.

#### Scenario: Sections affichées
- **WHEN** 9 recettes n'ont aucun manquant et 167 en ont 1
- **THEN** la section « prêtes à cuisiner » affiche le compteur 9 et précède la section « 1 ingrédient manquant » qui affiche 167

### Requirement: Absence de résultat
Quand aucune recette n'est proposée, l'interface SHALL l'indiquer et inviter l'utilisateur à ajouter des ingrédients.

#### Scenario: Aucune recette
- **WHEN** aucune recette n'a au plus 2 ingrédients manquants
- **THEN** l'interface affiche un message indiquant qu'aucune recette ne correspond et suggère d'ajouter des ingrédients
