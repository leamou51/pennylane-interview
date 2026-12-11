# Spec Delta

## Purpose

Permet à l'utilisateur de consulter une recette proposée et de savoir précisément, ingrédient par ingrédient, ce qu'il a déjà et ce qu'il lui manquerait.

## ADDED Requirements

### Requirement: Consultation d'une recette
Le système SHALL permettre de consulter une recette avec son image, son titre, sa note, sa catégorie, son auteur, ses temps de préparation, de cuisson et total, et toutes ses lignes d'ingrédients brutes dans leur ordre d'origine.

#### Scenario: Ouverture du détail
- **WHEN** l'utilisateur ouvre une recette depuis les suggestions
- **THEN** le détail de la recette s'affiche avec toutes ses lignes d'ingrédients dans l'ordre d'origine

#### Scenario: Recette inexistante
- **WHEN** le détail d'une recette inexistante est demandé
- **THEN** le système répond que la recette est introuvable

#### Scenario: Retour aux suggestions
- **WHEN** l'utilisateur quitte le détail d'une recette
- **THEN** il retrouve les suggestions dans l'état où il les avait laissées

### Requirement: Statut de chaque ligne d'ingrédient
Chaque ligne d'ingrédient du détail SHALL porter un statut calculé à partir de la liste de l'utilisateur et de l'interrupteur des basiques du placard : « disponible », « manquant », « basique du placard » ou « autre » (ligne non rattachée à un ingrédient canonique).

#### Scenario: Ingrédient disponible
- **WHEN** l'utilisateur a « egg » et que la recette contient la ligne « 2 eggs »
- **THEN** la ligne « 2 eggs » a le statut « disponible »

#### Scenario: Ingrédient manquant
- **WHEN** l'utilisateur n'a pas « spaghetti squash » et que la recette en contient une ligne
- **THEN** cette ligne a le statut « manquant »

#### Scenario: Basique du placard
- **WHEN** les basiques du placard sont activés et que la recette contient « ½ teaspoon salt »
- **THEN** cette ligne a le statut « basique du placard »

#### Scenario: Basique du placard désactivé
- **WHEN** les basiques du placard sont désactivés, que l'utilisateur n'a pas « salt » et que la recette contient « ½ teaspoon salt »
- **THEN** cette ligne a le statut « manquant »

#### Scenario: Ligne non reconnue
- **WHEN** une ligne n'est rattachée à aucun ingrédient canonique
- **THEN** elle a le statut « autre »

### Requirement: Résumé de disponibilité
Le détail SHALL afficher le nombre d'ingrédients non basiques que l'utilisateur possède sur le nombre total d'ingrédients non basiques reconnus de la recette.

#### Scenario: Résumé
- **WHEN** une recette compte 5 ingrédients non basiques reconnus dont l'utilisateur en possède 4
- **THEN** le détail affiche « 4 sur 5 dans votre cuisine »
