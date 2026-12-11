# Spec Delta

## Purpose

Alimente la base de recettes à partir du jeu de données fourni et rattache chaque ligne d'ingrédient en texte libre à un ingrédient canonique, pour permettre la comparaison avec les ingrédients de l'utilisateur.

## ADDED Requirements

### Requirement: Import des recettes
Le système SHALL importer chaque recette du jeu de données avec son titre, son temps de préparation, son temps de cuisson, son temps total (somme des deux), sa note, sa catégorie, son auteur, l'URL de son image et ses lignes d'ingrédients brutes dans leur ordre d'origine.

#### Scenario: Recette importée
- **WHEN** l'import traite la recette « Golden Sweet Cornbread »
- **THEN** la recette existe en base avec un temps total de 35 minutes, une note de 4.74 et ses 8 lignes d'ingrédients dans l'ordre du jeu de données

#### Scenario: Temps inconnu
- **WHEN** une recette a un temps de préparation et un temps de cuisson égaux à 0
- **THEN** elle est importée avec un temps total de 0, considéré comme inconnu

### Requirement: Import idempotent
L'import SHALL être une opération explicite qui peut être relancée sans créer de doublons de recettes ni de lignes d'ingrédients.

#### Scenario: Double import
- **WHEN** l'import est exécuté deux fois sur le même jeu de données
- **THEN** le nombre de recettes et de lignes d'ingrédients en base est le même qu'après le premier import

### Requirement: Rattachement des lignes d'ingrédients
Chaque ligne d'ingrédient brute SHALL être rattachée à au plus un ingrédient canonique : celui dont le nom ou l'un des aliases est le plus long terme contenu dans la ligne, sans tenir compte de la casse ni du singulier ou du pluriel. Une ligne sans correspondance reste non rattachée et conserve son texte brut.

#### Scenario: Rattachement simple
- **WHEN** la ligne « 3 cloves garlic, minced » est importée
- **THEN** elle est rattachée à l'ingrédient « garlic »

#### Scenario: Plus long terme prioritaire
- **WHEN** la ligne « 1 (8 ounce) package cream cheese, softened » est importée
- **THEN** elle est rattachée à « cream cheese » et non à « cheese »

#### Scenario: Rattachement par alias
- **WHEN** la ligne « 1 (.25 ounce) package active dry yeast » est importée et que « active dry yeast » est un alias de « yeast »
- **THEN** elle est rattachée à l'ingrédient « yeast »

#### Scenario: Pluriel
- **WHEN** la ligne « 1 (14 ounce) can diced tomatoes » est importée
- **THEN** elle est rattachée à l'ingrédient « tomato »

#### Scenario: Ligne non reconnue
- **WHEN** une ligne ne contient aucun nom ni alias du vocabulaire
- **THEN** elle est importée sans ingrédient rattaché et son texte brut est conservé

### Requirement: Rapport de couverture
À la fin de l'import, le système SHALL afficher la proportion de lignes d'ingrédients rattachées à un ingrédient canonique et les lignes non rattachées les plus fréquentes.

#### Scenario: Rapport affiché
- **WHEN** l'import se termine
- **THEN** il affiche le pourcentage de lignes rattachées et les 50 lignes non rattachées les plus fréquentes avec leur nombre d'occurrences
