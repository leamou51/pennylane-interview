# recipe-suggestions Specification

## Purpose

Suggests the recipes the user can cook with their ingredients, highlighting those that need no shopping first, then those missing only one or two ingredients.

## Requirements

### Requirement: Counting missing ingredients
For a given recipe, the system SHALL count as missing the recipe's distinct canonical ingredients that are not in the user's list. Pantry basics are not counted when the user states they have them. Lines not linked to a canonical ingredient are never counted.

#### Scenario: All ingredients available
- **WHEN** the user has "egg", "milk" and "bacon" and a recipe requires "egg", "milk", "bacon" and "salt" with pantry basics on
- **THEN** the recipe has 0 missing ingredients

#### Scenario: Pantry basics off
- **WHEN** the same recipe is evaluated with pantry basics off
- **THEN** the recipe has 1 missing ingredient, "salt"

#### Scenario: Unrecognized line
- **WHEN** a recipe contains a line not linked to a canonical ingredient
- **THEN** that line does not increase the number of missing ingredients

#### Scenario: Ingredient on several lines
- **WHEN** a recipe mentions "butter" on two lines and the user does not have it, with pantry basics off
- **THEN** "butter" counts as a single missing ingredient

### Requirement: Suggested recipes
The system SHALL suggest only recipes with at most 2 missing ingredients that share at least one non-basic ingredient with the user's list.

#### Scenario: Too many missing ingredients
- **WHEN** a recipe has 3 missing ingredients
- **THEN** it is not suggested

#### Scenario: Recipe made only of basics
- **WHEN** a recipe contains only pantry basics and none of the user's ingredients
- **THEN** it is not suggested

### Requirement: Recipe ranking
Suggested recipes SHALL be ranked by increasing number of missing ingredients, then by decreasing rating.

#### Scenario: Ready to cook before missing
- **WHEN** a recipe rated 4.2 has 0 missing ingredients and a recipe rated 5.0 has 1
- **THEN** the recipe rated 4.2 appears first

#### Scenario: Same number of missing ingredients
- **WHEN** two recipes each have 1 missing ingredient, rated 4.5 and 4.8
- **THEN** the recipe rated 4.8 appears first

### Requirement: Pagination and counts
The system SHALL return suggested recipes in pages of 24 (a multiple of 1, 2, 3 and 4, so that full pages fill every row of the card grid), along with the total number of suggested recipes for each number of missing ingredients (0, 1 and 2).

#### Scenario: First page
- **WHEN** 176 recipes are suggested
- **THEN** the first page contains the first 24 ranked recipes and the per-missing-count totals add up to 176

#### Scenario: Next page
- **WHEN** the user asks to see more recipes
- **THEN** the next 24 ranked recipes are appended, with no duplicate

### Requirement: Information shown per recipe
For each suggested recipe, the interface SHALL show its image, title, rating, total time (unless unknown), raw category (unless missing), and either a "ready to cook" indication or the names of the missing ingredients.

#### Scenario: Recipe with one missing ingredient
- **WHEN** a suggested recipe's only missing ingredient is "spaghetti squash"
- **THEN** its card shows "Missing: spaghetti squash"

#### Scenario: Image unavailable
- **WHEN** a recipe's image cannot be loaded
- **THEN** a placeholder visual is shown instead

### Requirement: Unrecognized lines signal
When a suggested recipe has ingredient lines not linked to a canonical ingredient, its card SHALL show how many there are, so the user knows that the ready or missing indication may be incomplete.

#### Scenario: Recipe with an unrecognized line
- **WHEN** a suggested recipe has 0 missing ingredients and 1 unrecognized line
- **THEN** its card shows "ready to cook" together with "+1 other item"

#### Scenario: Recipe with no unrecognized line
- **WHEN** every ingredient line of a suggested recipe is linked to a canonical ingredient
- **THEN** its card shows no unrecognized-lines indication

### Requirement: Grouping by number of missing ingredients
The interface SHALL show recipes in successive sections ("ready to cook", "missing 1 ingredient", "missing 2 ingredients"), each titled with its count.

#### Scenario: Sections displayed
- **WHEN** 9 recipes have no missing ingredient and 167 have 1
- **THEN** the "ready to cook" section shows the count 9 and comes before the "missing 1 ingredient" section, which shows 167

### Requirement: No results
When no recipe is suggested, the interface SHALL say so and invite the user to add ingredients.

#### Scenario: No recipe
- **WHEN** no recipe has at most 2 missing ingredients
- **THEN** the interface shows a message saying that no recipe matches and suggests adding ingredients
