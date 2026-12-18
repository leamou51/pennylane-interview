# ingredient-catalog Specification

## Purpose

Provides the canonical ingredient vocabulary that recipes are linked to and that users pick their ingredients from, along with name search over that vocabulary.

## Requirements

### Requirement: Canonical ingredient vocabulary
The system SHALL have a canonical ingredient vocabulary defined in a versioned file. Each ingredient has a unique lowercase name, a list of aliases (spelling variants or merged substitutable ingredients) and a "pantry basic" flag.

#### Scenario: Loading the vocabulary
- **WHEN** the versioned vocabulary is loaded into the database
- **THEN** each entry of the file exists exactly once in the database, with its name and its pantry basic flag

#### Scenario: Idempotent reload
- **WHEN** the vocabulary is loaded a second time without any change to the file
- **THEN** no ingredient is duplicated and existing identifiers are kept

### Requirement: Pantry basics
The vocabulary SHALL flag as pantry basics: salt, pepper, dried spices and herbs, olive oil, vegetable oil and canola oil, butter, all-purpose flour, white sugar, brown sugar and water.

#### Scenario: Dried spice
- **WHEN** the ingredient "dried basil" is looked up
- **THEN** it is flagged as a pantry basic

#### Scenario: Fresh herb
- **WHEN** the ingredient "basil" (fresh) is looked up
- **THEN** it is not flagged as a pantry basic

#### Scenario: Non-basic variant
- **WHEN** the ingredients "sesame oil", "bread flour" or "confectioners sugar" are looked up
- **THEN** none of them is flagged as a pantry basic

### Requirement: Ingredient search by name or alias
The system SHALL expose an ingredient search that returns at most 10 ingredients (identifier, name, and the alias that matched, if any) whose name or one of whose aliases contains the search text, case-insensitively. Each ingredient appears at most once.

#### Scenario: Partial match
- **WHEN** the user searches for "chee"
- **THEN** the results include "cheddar cheese" and "cream cheese"

#### Scenario: Alias match
- **WHEN** the user searches for "spaghetti" and "spaghetti" is an alias of "pasta"
- **THEN** the results include "pasta", with "spaghetti" as the matched alias

#### Scenario: No match
- **WHEN** the user searches for "durian"
- **THEN** the search returns an empty list, without error

#### Scenario: Empty input
- **WHEN** the search is called with empty or whitespace-only text
- **THEN** it returns an empty list

### Requirement: Typo-tolerant search
From 4 typed characters on, the search SHALL also return ingredients where part of the name or of an alias is close enough to the search text (trigram similarity), so that a typo is tolerated.

#### Scenario: Extra letter
- **WHEN** the user searches for "tomatoe"
- **THEN** the results include "tomato"

#### Scenario: Missing letter
- **WHEN** the user searches for "chedar"
- **THEN** the results include "cheddar cheese"

#### Scenario: Short input
- **WHEN** the user searches for "to"
- **THEN** only ingredients whose name or an alias contains "to" are returned

### Requirement: Search result ranking
Search results SHALL be ranked on each ingredient's best matching name or alias: first by terms starting with the search text, then by terms containing it, then by decreasing closeness to the search text, then by decreasing number of recipe lines using the ingredient, then by increasing name length.

#### Scenario: Prefix first
- **WHEN** the user searches for "onion"
- **THEN** "onion" appears before "green onion" and "red onion"

#### Scenario: Exact match before approximate match
- **WHEN** the user searches for "tomato"
- **THEN** ingredients whose name contains "tomato" appear before any result found only by similarity

#### Scenario: Most used first
- **WHEN** the user searches for "chee"
- **THEN** "cheddar cheese" and "cream cheese", used in many recipes, are among the results, ahead of rarely used cheeses of the same closeness
