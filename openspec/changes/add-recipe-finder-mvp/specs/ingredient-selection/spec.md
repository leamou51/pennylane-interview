# Spec Delta

## Purpose

Permet à l'utilisateur de constituer rapidement la liste des ingrédients qu'il a chez lui, en les choisissant parmi le vocabulaire canonique, et d'indiquer s'il dispose des basiques du placard.

## ADDED Requirements

### Requirement: Ajout d'un ingrédient par autocomplete
L'interface SHALL proposer, pendant la saisie, les ingrédients renvoyés par la recherche d'ingrédients ; l'utilisateur ajoute un ingrédient à sa liste en sélectionnant une suggestion. Seuls des ingrédients du vocabulaire peuvent être ajoutés.

#### Scenario: Sélection d'une suggestion
- **WHEN** l'utilisateur tape « to » puis sélectionne « tomato »
- **THEN** « tomato » est ajouté à sa liste d'ingrédients et le champ de saisie est vidé

#### Scenario: Ingrédient déjà présent
- **WHEN** l'utilisateur sélectionne un ingrédient déjà présent dans sa liste
- **THEN** la liste reste inchangée, sans doublon

#### Scenario: Ingrédient inconnu
- **WHEN** l'utilisateur tape « durian » et que la recherche ne renvoie rien
- **THEN** l'interface affiche un message indiquant qu'aucun ingrédient ne correspond à « durian », et rien n'est ajouté

### Requirement: Ajout rapide
L'interface SHALL proposer une liste fixe d'ingrédients courants ajoutables en un clic ; un ingrédient déjà présent dans la liste de l'utilisateur n'y est plus proposé.

#### Scenario: Ajout en un clic
- **WHEN** l'utilisateur clique sur l'ingrédient courant « egg » de l'ajout rapide
- **THEN** l'ingrédient est ajouté à sa liste et disparaît de l'ajout rapide

### Requirement: Retrait d'ingrédients
L'utilisateur SHALL pouvoir retirer un ingrédient de sa liste, ou vider toute sa liste.

#### Scenario: Retrait d'un ingrédient
- **WHEN** l'utilisateur retire « bacon » de sa liste
- **THEN** « bacon » n'apparaît plus dans la liste et les suggestions de recettes sont recalculées

#### Scenario: Vider la liste
- **WHEN** l'utilisateur choisit de vider sa liste
- **THEN** la liste est vide et aucune suggestion de recette n'est affichée

### Requirement: Basiques du placard
L'interface SHALL proposer un interrupteur « J'ai les basiques du placard », activé par défaut et accompagné de la liste de ce qu'il couvre. Son état n'est pas mémorisé : il est de nouveau activé à chaque chargement de l'application.

#### Scenario: État par défaut
- **WHEN** l'utilisateur ouvre l'application
- **THEN** l'interrupteur des basiques du placard est activé

#### Scenario: Pas de mémorisation
- **WHEN** l'utilisateur désactive l'interrupteur puis recharge la page
- **THEN** l'interrupteur est de nouveau activé

### Requirement: Au moins un ingrédient requis
L'interface SHALL exiger au moins un ingrédient dans la liste avant d'afficher des suggestions de recettes.

#### Scenario: Première visite
- **WHEN** l'utilisateur n'a encore ajouté aucun ingrédient
- **THEN** aucune recette n'est affichée et l'interface l'invite à ajouter au moins un ingrédient
